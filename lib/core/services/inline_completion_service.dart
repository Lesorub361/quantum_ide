import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/core/services/talker_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_provider_factory.dart';
import 'package:quantum_ide/features/providers/domain/ai_provider.dart';

/// Инлайн-подсказки кода (ghost text) через те же провайдеры, что и AI-чат.
class InlineCompletionService {
  const InlineCompletionService._();

  static const String _instruction =
      'You are a code completion engine inside an IDE. The cursor position is '
      'marked with <|CURSOR|>. Reply with ONLY the code that should be inserted '
      'at the cursor: no explanations, no markdown fences, do not repeat the '
      'surrounding code. Keep it short (usually one statement or block). If '
      'nothing sensible can be added, reply with an empty message.';

  /// Предпочитаем быстрые облачные модели: подсказка нужна за секунды, а не минуты.
  /// Локальные GGUF-модели никогда не подгружаются автоматически для ghost text,
  /// чтобы открытие/редактирование проекта не забивало RAM и CPU телефона.
  static RoxumModelOption? pickModel(
    List<RoxumModelOption> models,
    String? selectedId,
  ) {
    final candidates = models
        .where((m) => m.method != RoxumToolCallingMethod.localGguf)
        .toList();
    if (candidates.isEmpty) return null;
    const fast = ['mini', 'haiku', 'flash', 'coder', 'deepseek-chat', 'llama-3'];
    for (final hint in fast) {
      for (final m in candidates) {
        if (m.model.toLowerCase().contains(hint)) return m;
      }
    }
    return candidates.firstWhere(
      (m) => m.id == selectedId,
      orElse: () => candidates.first,
    );
  }

  static Future<String?> complete({
    required String text,
    required int cursorOffset,
    required List<RoxumModelOption> models,
    String? selectedModelId,
    String? filePath,
    CancelToken? cancelToken,
  }) async {
    final model = pickModel(models, selectedModelId);
    if (model == null) return null;

    final offset = cursorOffset.clamp(0, text.length);
    final before = text.substring((offset - 2500).clamp(0, offset), offset);
    final after = text.substring(offset, (offset + 1000).clamp(offset, text.length));
    final header = filePath != null ? '// File: $filePath\n' : '';

    final provider = buildProviderForModel(model);
    final buffer = StringBuffer();
    try {
      final stream = provider.streamMessage(
        ChatRequest(
          messages: [
            const ChatMessage(
              id: 'sys',
              role: MessageRole.system,
              content: _instruction,
            ),
            ChatMessage(
              id: 'usr',
              role: MessageRole.user,
              content: '$header$before<|CURSOR|>$after',
            ),
          ],
          model: model.model,
          params: const GenerationParams(
            temperature: 0.1,
            maxTokens: 200,
            systemPrompt: _instruction,
          ),
          cancelToken: cancelToken,
        ),
      );
      await for (final event in stream.timeout(const Duration(seconds: 12))) {
        if (event is TextDeltaEvent) {
          buffer.write(event.text);
        } else if (event is StreamErrorEvent) {
          return null;
        }
      }
    } catch (e) {
      TalkerService.warning('[InlineCompletion] skipped: $e');
      return null;
    }

    var result = buffer.toString();
    result = result.replaceAll(RegExp(r'^```[a-zA-Z]*\n?'), '').replaceAll(RegExp(r'\n?```\s*$'), '');
    result = result.replaceAll('<|CURSOR|>', '').trimRight();
    return result.isEmpty ? null : result;
  }
}

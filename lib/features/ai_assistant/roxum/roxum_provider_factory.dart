import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/local_models/data/local_model_engine.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';
import 'package:quantum_ide/features/providers/data/anthropic_provider.dart';
import 'package:quantum_ide/features/providers/data/gemini_provider.dart';
import 'package:quantum_ide/features/providers/data/openai_compatible_provider.dart';
import 'package:quantum_ide/features/providers/data/openai_responses_provider.dart';
import 'package:quantum_ide/features/providers/domain/ai_provider.dart';
import 'package:quantum_ide/features/providers/domain/provider_types.dart';

String _stripSuffix(String url, String suffix) {
  final clean = url.trim().replaceAll(RegExp(r'/+$'), '');
  final at = clean.indexOf(suffix);
  if (at > 0) return clean.substring(0, at);
  return clean;
}

/// Создаёт клиент провайдера под выбранную модель (общий для чата-агента и
/// инлайн-автодополнения).
AIProvider buildProviderForModel(RoxumModelOption model) {
  switch (model.method) {
    case RoxumToolCallingMethod.openAiResponses:
      return OpenAiResponsesProvider(
        configId: model.id,
        baseUrl: model.url,
        apiKey: model.apiKey,
      );
    case RoxumToolCallingMethod.anthropicMessages:
      final base = _stripSuffix(model.url, '/v1/messages');
      return AnthropicProvider(
        configId: model.id,
        baseUrl: base.isEmpty ? 'https://api.anthropic.com' : base,
        apiKey: model.apiKey,
      );
    case RoxumToolCallingMethod.geminiFunctionCalling:
      var base = model.url.trim();
      final modelsAt = base.indexOf('/models/');
      if (modelsAt > 0) base = base.substring(0, modelsAt);
      base = base.replaceAll(RegExp(r'/v1beta/?$'), '').replaceAll(RegExp(r'/+$'), '');
      return GeminiProvider(
        configId: model.id,
        baseUrl: base.isEmpty ? 'https://generativelanguage.googleapis.com' : base,
        apiKey: model.apiKey,
      );
    case RoxumToolCallingMethod.localGguf:
      return LocalAIProvider(
        activeModel: LocalModelInfo(
          id: model.id,
          name: model.model,
          filePath: model.url,
          fileSizeBytes: 0,
          type: LocalModelType.chatGguf,
          quantization: 'GGUF',
          contextSize: model.metadata?.contextLength ?? 2048,
          threads: 4,
          importedAt: DateTime.now(),
        ),
      );
    case RoxumToolCallingMethod.openAiCompatible:
      final p = model.provider.toLowerCase();
      final ProviderType providerType;
      if (p.contains('openrouter') || model.url.contains('openrouter.ai')) {
        providerType = ProviderType.openrouter;
      } else if (p == 'openai') {
        providerType = ProviderType.openai;
      } else if (p == 'groq') {
        providerType = ProviderType.groq;
      } else if (p.contains('nvidia')) {
        providerType = ProviderType.nvidia;
      } else if (p.contains('ollama')) {
        providerType = ProviderType.ollama;
      } else {
        providerType = ProviderType.custom;
      }
      return OpenAiCompatibleProvider(
        configId: model.id,
        type: providerType,
        baseUrl: RoxumModelOption.normalizeOpenAiBaseUrl(model.url),
        apiKey: model.apiKey,
      );
  }
}

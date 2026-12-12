import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/diff_hunk_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_provider_factory.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/features/editor/utils/forge_controller_ext.dart';
import 'package:quantum_ide/features/providers/domain/ai_provider.dart';

/// Cursor-style Inline AI Edit sheet (`Ctrl+K` / Editor bar ✨ button).
///
/// Edits the currently selected snippet (or a smart window around the cursor)
/// with live streaming diff preview and 1-tap Apply directly into the editor.
class InlineAiEditSheet extends ConsumerStatefulWidget {
  final EditorFile activeFile;

  const InlineAiEditSheet({super.key, required this.activeFile});

  static Future<void> show(BuildContext context, EditorFile activeFile) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => InlineAiEditSheet(activeFile: activeFile),
    );
  }

  @override
  ConsumerState<InlineAiEditSheet> createState() => _InlineAiEditSheetState();
}

class _InlineAiEditSheetState extends ConsumerState<InlineAiEditSheet> {
  final TextEditingController _promptController = TextEditingController();
  late final int _rangeStart;
  late final int _rangeEnd;
  late final int _startLineOneBased;
  late final int _endLineOneBased;
  late final String _originalSnippet;
  late final bool _hadSelection;

  bool _isGenerating = false;
  String? _proposedSnippet;
  String? _errorText;
  CancelToken? _cancelToken;

  static const _quickPrompts = [
    'Добавь shimmer-загрузку и обработку ошибки',
    'Исправь возможные баги и null-safety',
    'Оптимизируй и сделай код чище',
    'Добавь краткие комментарии',
  ];

  @override
  void initState() {
    super.initState();
    final ctrl = widget.activeFile.controller;
    final fullText = ctrl.text;
    final sel = ctrl.selection;

    if (!sel.isCollapsed && sel.isValid) {
      _hadSelection = true;
      _rangeStart = math.min(sel.baseOffset, sel.extentOffset).clamp(0, fullText.length);
      _rangeEnd = math.max(sel.baseOffset, sel.extentOffset).clamp(_rangeStart, fullText.length);
      _startLineOneBased = ctrl.getLineAtOffset(_rangeStart) + 1;
      _endLineOneBased =
          ctrl.getLineAtOffset(math.max(_rangeStart, _rangeEnd - 1)) + 1;
    } else {
      _hadSelection = false;
      final totalLines = ctrl.lineCount;
      if (totalLines <= 80) {
        _rangeStart = 0;
        _rangeEnd = fullText.length;
        _startLineOneBased = 1;
        _endLineOneBased = math.max(1, totalLines);
      } else {
        final curLine = ctrl.cursorLine;
        final fromLine = math.max(0, curLine - 20);
        final toLine = math.min(totalLines - 1, curLine + 25);
        _rangeStart = ctrl.getLineStartOffset(fromLine);
        final lastLineStart = ctrl.getLineStartOffset(toLine);
        _rangeEnd = (lastLineStart + ctrl.getLineText(toLine).length)
            .clamp(_rangeStart, fullText.length);
        _startLineOneBased = fromLine + 1;
        _endLineOneBased = toLine + 1;
      }
    }
    _originalSnippet = fullText.substring(_rangeStart, _rangeEnd);
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _promptController.dispose();
    super.dispose();
  }

  RoxumModelOption? _resolveModel() {
    final settings = ref.read(settingsProvider);
    final chatState = ref.read(roxumChatProvider);
    final models = ref.read(roxumChatProvider.notifier).availableModels(settings);
    if (models.isEmpty) return null;
    if (chatState.selectedModelId != null) {
      for (final m in models) {
        if (m.id == chatState.selectedModelId) return m;
      }
    }
    return models.first;
  }

  static String _stripCodeFences(String raw) {
    final trimmed = raw.trim();
    final fence = RegExp(r'^```[a-zA-Z0-9_-]*\r?\n([\s\S]*?)\r?\n?```$');
    final match = fence.firstMatch(trimmed);
    if (match != null) {
      return match.group(1) ?? trimmed;
    }
    if (trimmed.startsWith('```')) {
      final firstNl = trimmed.indexOf('\n');
      if (firstNl != -1) {
        var inner = trimmed.substring(firstNl + 1);
        if (inner.endsWith('```')) {
          inner = inner.substring(0, inner.length - 3);
        }
        return inner.trimRight();
      }
    }
    return raw;
  }

  Future<void> _generate() async {
    final instruction = _promptController.text.trim();
    if (instruction.isEmpty) return;

    final model = _resolveModel();
    if (model == null) {
      setState(() {
        _errorText =
            'Не настроена AI-модель. Добавьте API-ключ в настройках Roxum.';
      });
      return;
    }

    _cancelToken?.cancel();
    final token = CancelToken();
    _cancelToken = token;

    setState(() {
      _isGenerating = true;
      _errorText = null;
      _proposedSnippet = '';
    });

    final fullText = widget.activeFile.controller.text;
    final prefixStart = math.max(0, _rangeStart - 600);
    final suffixEnd = math.min(fullText.length, _rangeEnd + 600);
    final contextBefore = fullText.substring(prefixStart, _rangeStart);
    final contextAfter = fullText.substring(_rangeEnd, suffixEnd);

    const systemPrompt =
        'You are an inline code editor inside QuantumIDE. '
        'Rewrite ONLY the target snippet according to the user instruction.\n'
        'RULES:\n'
        '1. Output ONLY the exact replacement code for the target snippet.\n'
        '2. Do NOT wrap output in markdown fences (no ```), do NOT add explanations.\n'
        '3. Preserve original indentation style and surrounding symbols/imports.';

    final userPrompt =
        'File: ${widget.activeFile.name} (L$_startLineOneBased–L$_endLineOneBased)\n'
        'Instruction: $instruction\n\n'
        '${contextBefore.trim().isNotEmpty ? '<before_context>\n$contextBefore\n</before_context>\n\n' : ''}'
        '<target_snippet>\n$_originalSnippet\n</target_snippet>\n'
        '${contextAfter.trim().isNotEmpty ? '\n<after_context>\n$contextAfter\n</after_context>' : ''}';

    try {
      final provider = buildProviderForModel(model);
      final buf = StringBuffer();
      final stream = provider.streamMessage(
        ChatRequest(
          model: model.model,
          messages: [
            ChatMessage(
              id: 'inline_user',
              role: MessageRole.user,
              content: userPrompt,
              createdAt: DateTime.now(),
            ),
          ],
          params: const GenerationParams(
            systemPrompt: systemPrompt,
            temperature: 0.15,
            maxTokens: 4096,
          ),
          cancelToken: token,
        ),
      );

      await for (final ev in stream) {
        if (!mounted || token.isCancelled) break;
        if (ev is TextDeltaEvent) {
          buf.write(ev.text);
          setState(() {
            _proposedSnippet = _stripCodeFences(buf.toString());
          });
        } else if (ev is StreamErrorEvent) {
          setState(() {
            _errorText = ev.message;
          });
        }
      }

      if (mounted && !token.isCancelled) {
        final finalText = _stripCodeFences(buf.toString());
        setState(() {
          _isGenerating = false;
          if (finalText.isNotEmpty) {
            _proposedSnippet = finalText;
          } else if (_errorText == null) {
            _errorText = 'Модель вернула пустой ответ.';
          }
        });
      }
    } catch (e) {
      if (mounted && !token.isCancelled) {
        setState(() {
          _isGenerating = false;
          _errorText = e.toString();
        });
      }
    }
  }

  void _applyEdit() {
    final proposed = _proposedSnippet;
    if (proposed == null) return;
    final ctrl = widget.activeFile.controller;
    final safeStart = _rangeStart.clamp(0, ctrl.length);
    final safeEnd = _rangeEnd.clamp(safeStart, ctrl.length);
    ctrl.replaceRange(safeStart, safeEnd, proposed);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Inline AI Edit применён к ${widget.activeFile.name} (L$_startLineOneBased–L$_endLineOneBased)',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final model = _resolveModel();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final hunks = (_proposedSnippet != null && _proposedSnippet!.isNotEmpty)
        ? DiffHunkService.computeHunks(_originalSnippet, _proposedSnippet!)
        : const <DiffHunk>[];
    final insertFg = isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D);
    final deleteFg = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
    const insertAccent = Color(0xFF22C55E);
    const deleteAccent = Color(0xFFEF4444);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 24, 10, 10),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
        ),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: scheme.primary.withValues(alpha: 0.38),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 8),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      LucideIcons.sparkles,
                      size: 15,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Inline AI Edit',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        Text(
                          '${widget.activeFile.name} · '
                          '${_hadSelection ? 'выделено' : 'блок'} '
                          'L$_startLineOneBased–L$_endLineOneBased'
                          '${model != null ? ' · ${model.name}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.x, size: 17),
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      _cancelToken?.cancel();
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.5)),

            // Prompt input + quick chips
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _promptController,
                          autofocus: true,
                          minLines: 1,
                          maxLines: 3,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _generate(),
                          style: TextStyle(fontSize: 13, color: scheme.onSurface),
                          decoration: const InputDecoration(
                            hintText: 'Опишите правку для этого фрагмента…',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: _isGenerating
                            ? () {
                                _cancelToken?.cancel();
                                setState(() => _isGenerating = false);
                              }
                            : _generate,
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              _isGenerating ? Colors.redAccent : scheme.primary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        icon: Icon(
                          _isGenerating ? Icons.stop_rounded : LucideIcons.wand_sparkles,
                          size: 15,
                        ),
                        label: Text(
                          _isGenerating ? 'Стоп' : 'Правка',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final chip in _quickPrompts) ...[
                          ActionChip(
                            label: Text(chip, style: const TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            onPressed: _isGenerating
                                ? null
                                : () {
                                    _promptController.text = chip;
                                    _generate();
                                  },
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (_errorText != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: deleteAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: deleteAccent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    _errorText!,
                    style: const TextStyle(fontSize: 11.5, color: deleteAccent),
                  ),
                ),
              ),

            if (_isGenerating && (_proposedSnippet == null || _proposedSnippet!.isEmpty))
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Генерирую diff прямо по коду…',
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),

            // Live red/green diff preview
            if (_proposedSnippet != null && _proposedSnippet!.isNotEmpty) ...[
              Flexible(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: hunks.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            'Изменений не обнаружено (код совпадает с исходным).',
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final h in hunks) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  color: scheme.surfaceContainerHighest
                                      .withValues(alpha: 0.5),
                                  child: Text(
                                    '@@ ${h.rangeLabel} (+${h.addedCount} / -${h.removedCount}) @@',
                                    style: GoogleFonts.jetBrainsMono(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ),
                                for (final dl in h.lines)
                                  Container(
                                    decoration: BoxDecoration(
                                      color: switch (dl.op) {
                                        1 => insertAccent.withValues(
                                          alpha: isDark ? 0.16 : 0.12,
                                        ),
                                        -1 => deleteAccent.withValues(
                                          alpha: isDark ? 0.16 : 0.12,
                                        ),
                                        _ => Colors.transparent,
                                      },
                                      border: Border(
                                        left: BorderSide(
                                          color: switch (dl.op) {
                                            1 => insertAccent,
                                            -1 => deleteAccent,
                                            _ => Colors.transparent,
                                          },
                                          width: 2.5,
                                        ),
                                      ),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 1.5,
                                    ),
                                    child: Text(
                                      '${dl.op == 1 ? '+' : (dl.op == -1 ? '-' : ' ')} ${dl.text}',
                                      style: GoogleFonts.jetBrainsMono(
                                        fontSize: 10.5,
                                        height: 1.38,
                                        color: switch (dl.op) {
                                          1 => insertFg,
                                          -1 => deleteFg,
                                          _ => scheme.onSurface.withValues(
                                            alpha: 0.7,
                                          ),
                                        },
                                      ),
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        _cancelToken?.cancel();
                        Navigator.of(context).pop();
                      },
                      child: const Text('Отмена'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _isGenerating ? null : _applyEdit,
                      style: FilledButton.styleFrom(
                        backgroundColor: insertAccent,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(LucideIcons.check, size: 15),
                      label: const Text('Применить в редактор'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/app/theme/glass_tokens.dart';
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/features/local_models/data/edge_ai_service.dart';
import 'package:quantum_ide/features/local_models/data/local_model_engine.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';
import 'package:quantum_ide/features/local_models/data/local_model_store.dart';
import 'package:quantum_ide/features/local_models/data/system_prompt_repository.dart';
import 'package:quantum_ide/features/providers/domain/ai_provider.dart';
import 'package:quantum_ide/shared/widgets/app_icons.dart';

/// Single-turn Prompt Lab + per-task system prompt editor modeled on
/// Edge Gallery's `ui/llmsingleturn` + `SystemPromptRepository.kt`.
Future<void> showPromptLabSheet(
  BuildContext context, {
  LocalModelInfo? initialModel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.92,
      child: PromptLabSheet(initialModelId: initialModel?.id),
    ),
  );
}

class PromptLabSheet extends ConsumerStatefulWidget {
  const PromptLabSheet({super.key, this.initialModelId});

  final String? initialModelId;

  @override
  ConsumerState<PromptLabSheet> createState() => _PromptLabSheetState();
}

class _PromptLabSheetState extends ConsumerState<PromptLabSheet> {
  static const _templates = <({String label, String prompt})>[
    (
      label: 'Функция Dart',
      prompt: 'Напиши короткую функцию Dart для дебаунса вызовов (Timer) и пример использования.',
    ),
    (
      label: 'Найти баг',
      prompt: 'Почему в StatefulWidget падает setState() called after dispose() после await? Дай 2 строки исправления.',
    ),
    (
      label: 'JSON-схема',
      prompt: 'Верни только JSON со списком 3 шагов сборки Flutter APK: [{"step":1,"cmd":"..."}].',
    ),
    (
      label: 'Кратко',
      prompt: 'Объясни разницу между LiteRT-LM и GGUF в 3 коротких пунктах.',
    ),
  ];

  AiTaskProfile _profile = AiTaskProfile.coding;
  String? _selectedModelId;
  late TextEditingController _sysCtrl;
  late TextEditingController _promptCtrl;
  double _temperature = 0.25;
  int _topK = 40;
  double _topP = 0.9;
  int _maxTokens = 1024;
  bool _enableThinking = false;
  bool _running = false;
  String _output = '';
  String _reasoning = '';
  double? _ttftMs;
  double? _tps;
  String? _error;
  CancelToken? _cancelToken;

  @override
  void initState() {
    super.initState();
    _selectedModelId = widget.initialModelId;
    _sysCtrl = TextEditingController();
    _promptCtrl = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProfile(_profile));
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _sysCtrl.dispose();
    _promptCtrl.dispose();
    super.dispose();
  }

  void _loadProfile(AiTaskProfile p) {
    final cfg = ref.read(systemPromptRepositoryProvider.notifier).configFor(p);
    setState(() {
      _profile = p;
      _sysCtrl.text = cfg.systemPrompt;
      _temperature = cfg.temperature;
      _topK = cfg.topK;
      _topP = cfg.topP;
      _maxTokens = cfg.maxTokens;
      _enableThinking = cfg.enableThinking;
    });
  }

  Future<void> _saveProfile() async {
    await ref.read(systemPromptRepositoryProvider.notifier).saveConfig(
          _profile,
          TaskPromptConfig(
            systemPrompt: _sysCtrl.text.trim(),
            temperature: _temperature,
            topK: _topK,
            topP: _topP,
            maxTokens: _maxTokens,
            enableThinking: _enableThinking,
          ),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Промпт и параметры для «${_profile.label}» сохранены'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _runPrompt(List<LocalModelInfo> models) async {
    final model = models.where((m) => m.id == _selectedModelId).firstOrNull ??
        models.firstOrNull;
    final text = _promptCtrl.text.trim();
    if (model == null || text.isEmpty || _running) return;

    final token = CancelToken();
    final sw = Stopwatch()..start();
    var chunks = 0;

    setState(() {
      _running = true;
      _cancelToken = token;
      _output = '';
      _reasoning = '';
      _error = null;
      _ttftMs = null;
      _tps = null;
    });

    try {
      final req = ChatRequest(
        model: model.name,
        messages: [
          ChatMessage(
            id: 'lab_${DateTime.now().microsecondsSinceEpoch}',
            role: MessageRole.user,
            content: text,
          ),
        ],
        params: GenerationParams(
          temperature: _temperature,
          topP: _topP,
          topK: _topK,
          maxTokens: _maxTokens,
          systemPrompt: _sysCtrl.text.trim().isEmpty ? null : _sysCtrl.text.trim(),
          enableThinking: _enableThinking,
        ),
        cancelToken: token,
      );

      if (!model.isLiteRtLm && !model.isBuiltInAi) {
        final native = LocalLlamaNativeService.instance;
        if (native.loadedModelPath != model.effectiveFilePath) {
          final ok = await native.loadModel(
            model.copyWith(maxOutputTokens: _maxTokens),
          );
          if (!ok) {
            if (mounted) {
              setState(() {
                _error = native.lastLoadError ??
                    'Не удалось загрузить GGUF в llama.cpp.';
              });
            }
            return;
          }
        }
      }

      final stream = (model.isLiteRtLm || model.isBuiltInAi)
          ? EdgeAiService.instance.streamChat(
              model.copyWith(
                maxOutputTokens: _maxTokens,
                topK: _topK,
                temperature: _temperature,
                topP: _topP,
                enableThinking: _enableThinking,
              ),
              req,
              allowAutoLoad: true,
            )
          : LocalAIProvider(
              activeModel: model.copyWith(maxOutputTokens: _maxTokens),
            ).streamMessage(req);

      await for (final ev in stream) {
        if (!mounted || token.isCancelled) break;
        if (ev is TextDeltaEvent) {
          _ttftMs ??= sw.elapsedMilliseconds.toDouble();
          chunks++;
          setState(() => _output += ev.text);
        } else if (ev is ReasoningDeltaEvent) {
          setState(() => _reasoning += ev.text);
        } else if (ev is SpeedMetricsEvent) {
          setState(() => _tps = ev.tokensPerSecond);
        } else if (ev is StreamErrorEvent) {
          setState(() => _error = ev.message);
        }
      }
      sw.stop();
      if (mounted && _tps == null && chunks > 1 && sw.elapsedMilliseconds > 0) {
        setState(() => _tps = chunks / (sw.elapsedMilliseconds / 1000.0));
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      sw.stop();
      if (mounted) {
        setState(() {
          _running = false;
          _cancelToken = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final scheme = Theme.of(context).colorScheme;
    final store = ref.watch(localModelStoreProvider);
    final models = store.models
        .where((m) =>
            m.type != LocalModelType.imageModel &&
            !m.isEmbeddingModel &&
            (m.isBuiltInAi || m.isDownloaded))
        .toList();
    final selected = models.where((m) => m.id == _selectedModelId).firstOrNull ??
        models.firstOrNull;
    if (selected != null && _selectedModelId != selected.id) {
      _selectedModelId = selected.id;
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Row(
            children: [
              Icon(AppIcons.code, size: 18, color: tokens.accent),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Prompt Lab и системные промпты',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Сохранить профиль',
                icon: const Icon(AppIcons.save, size: 18),
                onPressed: _saveProfile,
              ),
              IconButton(
                icon: const Icon(AppIcons.close, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final p in AiTaskProfile.values) ...[
                      ChoiceChip(
                        label: Text(p.label, style: const TextStyle(fontSize: 11.5)),
                        selected: _profile == p,
                        onSelected: _running ? null : (_) => _loadProfile(p),
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (models.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: selected?.id,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Локальная модель',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  items: [
                    for (final m in models)
                      DropdownMenuItem(
                        value: m.id,
                        child: Text(
                          '${m.name} (${m.engineBadge})',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                  ],
                  onChanged: _running
                      ? null
                      : (v) => setState(() => _selectedModelId = v),
                ),
              const SizedBox(height: 10),
              TextField(
                controller: _sysCtrl,
                maxLines: 3,
                minLines: 2,
                style: const TextStyle(fontSize: 12),
                decoration: InputDecoration(
                  labelText: 'System Prompt (${_profile.label})',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final t in _templates)
                    ActionChip(
                      label: Text(t.label, style: const TextStyle(fontSize: 10.5)),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => _promptCtrl.text = t.prompt),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _promptCtrl,
                maxLines: 4,
                minLines: 2,
                style: const TextStyle(fontSize: 12.5),
                decoration: InputDecoration(
                  labelText: 'Промпт для проверки',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    _sliderRow(
                      label: 'Temperature: ${_temperature.toStringAsFixed(2)}',
                      value: _temperature,
                      min: 0.0,
                      max: 1.5,
                      divisions: 30,
                      onChanged: (v) => setState(() => _temperature = v),
                    ),
                    _sliderRow(
                      label: 'Top-K: $_topK${_topK == 1 ? ' (greedy / tools)' : ''}',
                      value: _topK.toDouble(),
                      min: 1,
                      max: 64,
                      divisions: 63,
                      onChanged: (v) => setState(() => _topK = v.round()),
                    ),
                    _sliderRow(
                      label: 'Top-P: ${_topP.toStringAsFixed(2)}',
                      value: _topP,
                      min: 0.1,
                      max: 1.0,
                      divisions: 18,
                      onChanged: (v) => setState(() => _topP = v),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: SwitchListTile.adaptive(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Thinking mode',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            value: _enableThinking,
                            onChanged: (v) => setState(() => _enableThinking = v),
                          ),
                        ),
                        DropdownButton<int>(
                          value: const [256, 512, 1024, 2048].contains(_maxTokens)
                              ? _maxTokens
                              : 1024,
                          isDense: true,
                          underline: const SizedBox.shrink(),
                          items: const [
                            DropdownMenuItem(value: 256, child: Text('256 tok')),
                            DropdownMenuItem(value: 512, child: Text('512 tok')),
                            DropdownMenuItem(value: 1024, child: Text('1024 tok')),
                            DropdownMenuItem(value: 2048, child: Text('2048 tok')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _maxTokens = v);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _running
                        ? OutlinedButton.icon(
                            icon: const Icon(AppIcons.stop, size: 15),
                            label: const Text('Остановить'),
                            onPressed: () => _cancelToken?.cancel(),
                          )
                        : FilledButton.icon(
                            icon: const Icon(AppIcons.play, size: 15),
                            label: const Text('Запустить'),
                            onPressed: models.isEmpty
                                ? null
                                : () {
                                    HapticFeedback.mediumImpact();
                                    _runPrompt(models);
                                  },
                          ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    icon: const Icon(AppIcons.save, size: 14),
                    label: const Text('Сохранить'),
                    onPressed: _saveProfile,
                  ),
                ],
              ),
              if (_ttftMs != null || _tps != null) ...[
                const SizedBox(height: 8),
                Text(
                  'TTFT: ${_ttftMs?.toStringAsFixed(0) ?? '—'} мс  ·  Скорость: ${_tps?.toStringAsFixed(1) ?? '—'} tok/s',
                  style: TextStyle(fontSize: 11, color: tokens.accent, fontWeight: FontWeight.w600),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(fontSize: 12, color: Colors.redAccent),
                ),
              ],
              if (_reasoning.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFA78BFA).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: SelectableText(
                    '💭 $_reasoning',
                    style: TextStyle(fontSize: 11, color: tokens.textSecondary),
                  ),
                ),
              ],
              if (_output.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'ОТВЕТ МОДЕЛИ',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(AppIcons.copy, size: 15),
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: _output));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Ответ скопирован'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      SelectableText(
                        _output,
                        style: const TextStyle(
                          fontSize: 12,
                          fontFamily: 'JetBrainsMono',
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _sliderRow({
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11)),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

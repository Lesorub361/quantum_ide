import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_brand_icon.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_connection.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';

Future<void> showAiConnectionsSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => const AiConnectionsSheet(),
  );
}

class AiConnectionsSheet extends ConsumerStatefulWidget {
  const AiConnectionsSheet({super.key});

  @override
  ConsumerState<AiConnectionsSheet> createState() => _AiConnectionsSheetState();
}

class _AiConnectionsSheetState extends ConsumerState<AiConnectionsSheet> {
  final _name = TextEditingController();
  final _base = TextEditingController(text: 'https://openrouter.ai/api/v1');
  final _key = TextEditingController();
  final _modelSearch = TextEditingController();
  String _kind = 'openai';
  String _selectedPresetLabel = 'OpenRouter';
  List<({String id, RoxumModelMetadata metadata})> _found = const [];
  final Set<String> _picked = {};
  bool _loading = false;
  String? _error;
  bool _adding = false;
  bool _images = true;
  bool _tools = true;
  bool _reasoning = false;
  String _effort = 'auto';

  static const _presets = <({String kind, String label, String url})>[
    (
      kind: 'openai',
      label: 'OpenAI Compatible',
      url: 'https://api.openai.com/v1',
    ),
    (
      kind: 'anthropic',
      label: 'Claude Compatible',
      url: 'https://api.anthropic.com',
    ),
    (kind: 'openai', label: 'OpenRouter', url: 'https://openrouter.ai/api/v1'),
    (kind: 'openai', label: 'OpenAI', url: 'https://api.openai.com/v1'),
    (kind: 'responses', label: 'Responses', url: 'https://api.openai.com/v1'),
    (kind: 'anthropic', label: 'Claude', url: 'https://api.anthropic.com'),
    (
      kind: 'gemini',
      label: 'Gemini',
      url: 'https://generativelanguage.googleapis.com',
    ),
    (kind: 'openai', label: 'DeepSeek', url: 'https://api.deepseek.com'),
    (kind: 'openai', label: 'Groq', url: 'https://api.groq.com/openai/v1'),
    (kind: 'openai', label: 'xAI', url: 'https://api.x.ai/v1'),
    (kind: 'openai', label: 'Mistral', url: 'https://api.mistral.ai/v1'),
    (kind: 'openai', label: 'Ollama', url: 'http://127.0.0.1:11434/v1'),
  ];

  static const _protocolOptions = <({String kind, String label})>[
    (kind: 'openai', label: 'OpenAI Compatible'),
    (kind: 'anthropic', label: 'Claude Compatible'),
    (kind: 'responses', label: 'OpenAI Responses'),
    (kind: 'gemini', label: 'Gemini'),
  ];

  @override
  void dispose() {
    _name.dispose();
    _base.dispose();
    _key.dispose();
    _modelSearch.dispose();
    super.dispose();
  }

  List<AiConnection> get _saved =>
      AiConnection.decode(ref.watch(settingsProvider).aiConnectionsJson);

  Future<void> _persist(List<AiConnection> next) async {
    await ref
        .read(settingsProvider.notifier)
        .setAiConnectionsJson(AiConnection.encode(next));
    unawaited(ref.read(roxumChatProvider.notifier).refreshAllModels());
  }

  Future<void> _loadModels() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ModelMetadataCatalog.instance.ensureLoaded().timeout(
        const Duration(seconds: 5),
        onTimeout: () => false,
      );
      final catalog = await RoxumAiClient.fetchEndpointCatalog(
        kind: _kind,
        baseUrl: _base.text.trim(),
        apiKey: _key.text.trim(),
        providerHint: _name.text.trim().isNotEmpty
            ? _name.text.trim()
            : _selectedPresetLabel,
      );
      if (!mounted) return;
      setState(() {
        _found = catalog;
        _picked
          ..clear()
          ..addAll(catalog.take(1).map((e) => e.id));
        _loading = false;
        if (catalog.isEmpty) {
          _error = 'Сервер не вернул список моделей';
        } else {
          final first = catalog.first;
          final facts = AiConnection.infer(
            _kind,
            first.id,
            metadata: first.metadata,
          );
          _images = facts.images;
          _tools = facts.tools;
          _reasoning = facts.reasoning;
          _effort = facts.reasoning ? 'auto' : 'off';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  Future<void> _patch(AiConnection item, AiConnection next) {
    final saved = _saved;
    return _persist([
      for (final current in saved)
        if (current.id == item.id) next else current,
    ]);
  }

  Future<void> _saveNew() async {
    final models = _picked.where((m) => m.trim().isNotEmpty).toList();
    if (_base.text.trim().isEmpty || models.isEmpty) {
      setState(() => _error = 'Нужны адрес и хотя бы одна модель');
      return;
    }
    final metaById = <String, RoxumModelMetadata>{
      for (final item in _found)
        if (_picked.contains(item.id) && item.metadata.hasAnyData)
          item.id: item.metadata,
    };
    final firstId = models.first;
    final facts = AiConnection.infer(
      _kind,
      firstId,
      metadata: metaById[firstId],
    );
    final next = [
      ..._saved,
      AiConnection(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: _name.text.trim().isEmpty
            ? _selectedPresetLabel
            : _name.text.trim(),
        kind: _kind,
        baseUrl: _base.text.trim(),
        apiKey: _key.text.trim(),
        models: models,
        images: _picked.isEmpty ? facts.images : _images,
        tools: _picked.isEmpty ? facts.tools : _tools,
        reasoning: _picked.isEmpty ? facts.reasoning : _reasoning,
        effort: _effort,
        modelMetadata: metaById,
      ),
    ];
    await _persist(next);
    if (!mounted) return;
    setState(() {
      _adding = false;
      _found = const [];
      _picked.clear();
      _modelSearch.clear();
      _error = null;
      _key.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final saved = _saved;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final query = _modelSearch.text.trim().toLowerCase();
    final filteredFound = query.isEmpty
        ? _found
        : _found
              .where(
                (e) =>
                    e.id.toLowerCase().contains(query) ||
                    (e.metadata.displayName?.toLowerCase().contains(query) ??
                        false),
              )
              .toList();

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.82,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  const Icon(LucideIcons.plug, size: 16),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Провайдеры',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(LucideIcons.x, size: 18),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'OpenRouter, OpenAI, Claude, Gemini, DeepSeek, Groq, xAI, Mistral или локальный сервер. Автозагрузка окна контекста и возможностей моделей.',
                style: TextStyle(fontSize: 12),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                children: [
                  if (saved.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Нет подключённых API',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  for (final item in saved) _connectionCard(item),
                  const SizedBox(height: 8),
                  if (!_adding)
                    FilledButton.icon(
                      onPressed: () => setState(() => _adding = true),
                      icon: const Icon(LucideIcons.plus, size: 16),
                      label: const Text('Добавить'),
                    )
                  else ...[
                    Text(
                      'Быстрый шаблон',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final preset in _presets)
                          ChoiceChip(
                            avatar: AiProviderIcon(
                              provider: preset.label,
                              url: preset.url,
                              kind: preset.kind,
                              size: 16,
                              circularFrame: false,
                            ),
                            label: Text(
                              preset.label,
                              style: const TextStyle(fontSize: 12),
                            ),
                            selected:
                                _selectedPresetLabel == preset.label &&
                                _kind == preset.kind,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => setState(() {
                              _selectedPresetLabel = preset.label;
                              _kind = preset.kind;
                              _base.text = preset.url;
                              if (_name.text.trim().isEmpty ||
                                  _presets.any(
                                    (p) => p.label == _name.text.trim(),
                                  )) {
                                _name.text = preset.label;
                              }
                              _found = const [];
                              _picked.clear();
                              _modelSearch.clear();
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Формат API (протокол)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final opt in _protocolOptions)
                          ChoiceChip(
                            label: Text(
                              opt.label,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            selected: _kind == opt.kind,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => setState(() {
                              _kind = opt.kind;
                              _found = const [];
                              _picked.clear();
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Название подключения',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 5),
                    TextField(
                      controller: _name,
                      decoration: const InputDecoration(
                        hintText: 'Например: OpenAI Compatible / Claude Proxy',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Базовый URL (Endpoint)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 5),
                    TextField(
                      controller: _base,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        hintText: _kind == 'anthropic'
                            ? 'https://api.anthropic.com'
                            : 'https://api.openai.com/v1',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'API-ключ',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 5),
                    TextField(
                      controller: _key,
                      obscureText: true,
                      decoration: const InputDecoration(
                        hintText: 'sk-...',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _loading ? null : _loadModels,
                          icon: _loading
                              ? const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.8,
                                  ),
                                )
                              : const Icon(LucideIcons.download, size: 14),
                          label: Text(
                            _loading ? 'Загрузка...' : 'Загрузить модели',
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _saveNew,
                          child: const Text('Сохранить'),
                        ),
                      ],
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: theme.colorScheme.error,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _capabilityEditor(
                        images: _images,
                        tools: _tools,
                        reasoning: _reasoning,
                        effort: _effort,
                        onImages: (v) => setState(() => _images = v),
                        onTools: (v) => setState(() => _tools = v),
                        onReasoning: (v) => setState(() {
                          _reasoning = v;
                          if (!v) _effort = 'off';
                          if (v && _effort == 'off') _effort = 'auto';
                        }),
                        onEffort: (v) => setState(() {
                          _effort = v;
                          _reasoning = v != 'off';
                        }),
                      ),
                    ),
                    if (_found.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _modelSearch,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText:
                              'Поиск среди ${_found.length} моделей (выбрано ${_picked.length})...',
                          prefixIcon: const Icon(LucideIcons.search, size: 15),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 240),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: filteredFound.length.clamp(0, 80),
                          itemBuilder: (context, idx) {
                            final item = filteredFound[idx];
                            final selected = _picked.contains(item.id);
                            final meta = item.metadata.mergeWith(
                              RoxumModelMetadata.fallbackHeuristics(
                                item.id,
                                provider: _selectedPresetLabel,
                              ),
                            );
                            final ctxLabel = RoxumModelOption.formatTokenCount(
                              meta.contextLength ?? 131072,
                            );
                            final caps = <String>[
                              ctxLabel,
                              if (meta.supportsCoding == true) 'Code',
                              if (meta.supportsVision == true) 'Vision',
                              if (meta.supportsReasoning == true) 'Thinking',
                              if (meta.supportsTools == true) 'Tools',
                              if (meta.isFree == true) 'Free',
                            ].join(' · ');
                            final spec = AiBrandResolver.resolveModel(
                              modelId: item.id,
                              name: meta.displayName ?? item.id,
                              provider: _selectedPresetLabel,
                              url: _base.text.trim(),
                            );
                            return CheckboxListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              value: selected,
                              secondary: AiBrandLogo(spec: spec, size: 24),
                              title: Text(
                                meta.displayName ?? item.id,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12.5),
                              ),
                              subtitle: Text(
                                caps,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.65),
                                ),
                              ),
                              onChanged: (on) => setState(() {
                                if (on == true) {
                                  _picked.add(item.id);
                                  final facts = AiConnection.infer(
                                    _kind,
                                    item.id,
                                    metadata: item.metadata,
                                  );
                                  _images = facts.images;
                                  _tools = facts.tools;
                                  _reasoning = facts.reasoning;
                                  _effort = facts.reasoning ? 'auto' : 'off';
                                } else {
                                  _picked.remove(item.id);
                                }
                              }),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _connectionCard(AiConnection item) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AiProviderIcon(
                provider: item.name,
                url: item.baseUrl,
                kind: item.kind,
                size: 26,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: scheme.primary.withValues(alpha: 0.32),
                            ),
                          ),
                          child: Text(
                            item.kindLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.baseUrl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(LucideIcons.trash_2, size: 16),
                onPressed: () =>
                    _persist(_saved.where((c) => c.id != item.id).toList()),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            item.models.join(', '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              color: scheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 6),
          _capabilityEditor(
            images: item.images,
            tools: item.tools,
            reasoning: item.reasoning,
            effort: item.effort,
            onImages: (v) => _patch(item, item.copyWith(images: v)),
            onTools: (v) => _patch(item, item.copyWith(tools: v)),
            onReasoning: (v) => _patch(
              item,
              item.copyWith(
                reasoning: v,
                effort: v
                    ? (item.effort == 'off' ? 'auto' : item.effort)
                    : 'off',
              ),
            ),
            onEffort: (v) => _patch(
              item,
              item.copyWith(effort: v, reasoning: v != 'off'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _capabilityEditor({
    required bool images,
    required bool tools,
    required bool reasoning,
    required String effort,
    required ValueChanged<bool> onImages,
    required ValueChanged<bool> onTools,
    required ValueChanged<bool> onReasoning,
    required ValueChanged<String> onEffort,
  }) {
    Widget cap(String label, bool on, ValueChanged<bool> toggle) {
      return FilterChip(
        label: Text(label, style: const TextStyle(fontSize: 11)),
        selected: on,
        visualDensity: VisualDensity.compact,
        onSelected: toggle,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            cap('Картинки', images, onImages),
            cap('Инструменты', tools, onTools),
            cap('Мышление', reasoning, onReasoning),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Мышление', style: TextStyle(fontSize: 11)),
            for (final level in AiConnection.efforts)
              ChoiceChip(
                label: Text(
                  AiConnection.effortLabel(level),
                  style: const TextStyle(fontSize: 11),
                ),
                selected: effort == level,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onEffort(level),
              ),
          ],
        ),
      ],
    );
  }
}

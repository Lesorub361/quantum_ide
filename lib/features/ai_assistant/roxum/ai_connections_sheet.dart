import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_brand_icon.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_connection.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/gemini_status_sheet.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/features/local_models/data/local_cluster_service.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';
import 'package:quantum_ide/features/local_models/data/local_model_store.dart';
import 'package:quantum_ide/features/local_models/ui/ai_cluster_screen.dart';
import 'package:quantum_ide/features/settings/ui/local_models_screen.dart';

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
  String? _editingId;
  bool _discoverAll = false;
  bool _obscureKey = true;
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

  List<AiConnection> get _allConnections =>
      AiConnection.allFromSettings(ref.watch(settingsProvider));

  List<AiConnection> get _explicitConnections =>
      AiConnection.decode(ref.read(settingsProvider).aiConnectionsJson);

  Future<void> _persistExplicit(
    List<AiConnection> next, {
    String? clearLegacyId,
  }) async {
    final notifier = ref.read(settingsProvider.notifier);
    await notifier.setAiConnectionsJson(AiConnection.encode(next));
    if (clearLegacyId != null && clearLegacyId.startsWith('legacy-')) {
      await notifier.clearLegacyConnection(clearLegacyId);
    }
    unawaited(ref.read(roxumChatProvider.notifier).refreshAllModels());
  }

  void _resetForm() {
    _adding = false;
    _editingId = null;
    _discoverAll = false;
    _obscureKey = true;
    _found = const [];
    _picked.clear();
    _modelSearch.clear();
    _error = null;
    _name.clear();
    _base.text = 'https://openrouter.ai/api/v1';
    _key.clear();
    _kind = 'openai';
    _selectedPresetLabel = 'OpenRouter';
    _images = true;
    _tools = true;
    _reasoning = false;
    _effort = 'auto';
  }

  void _startAdd() {
    setState(() {
      _resetForm();
      _adding = true;
    });
  }

  void _startEdit(AiConnection item) {
    setState(() {
      _adding = true;
      _editingId = item.id;
      _name.text = item.name;
      _base.text = item.baseUrl;
      _key.text = item.apiKey;
      _kind = item.kind;
      _selectedPresetLabel = item.name;
      _discoverAll = item.discoverAllModels;
      _obscureKey = true;
      _images = item.images;
      _tools = item.tools;
      _reasoning = item.reasoning;
      _effort = item.effort;
      _found = const [];
      _picked
        ..clear()
        ..addAll(item.models);
      _modelSearch.clear();
      _error = null;
    });
  }

  Future<void> _deleteConnection(AiConnection item) async {
    final explicit = _explicitConnections;
    final next = explicit.where((c) => c.id != item.id).toList();
    if (_editingId == item.id && mounted) {
      setState(_resetForm);
    }
    await _persistExplicit(
      next,
      clearLegacyId: item.isLegacy ? item.id : null,
    );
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
        if (_picked.isEmpty) {
          _picked.addAll(catalog.take(1).map((e) => e.id));
        }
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
    final explicit = _explicitConnections;
    final existsInExplicit = explicit.any((c) => c.id == item.id);
    final updated = existsInExplicit
        ? [
            for (final current in explicit)
              if (current.id == item.id) next else current,
          ]
        : [...explicit, next];
    return _persistExplicit(
      updated,
      clearLegacyId: item.isLegacy ? item.id : null,
    );
  }

  Future<void> _saveConnection() async {
    final trimmedBase = _base.text.trim();
    final models = _picked.where((m) => m.trim().isNotEmpty).toList();
    if (trimmedBase.isEmpty) {
      setState(() => _error = 'Укажите базовый URL сервера');
      return;
    }
    if (!_discoverAll && models.isEmpty) {
      setState(
        () => _error =
            'Нажмите «Загрузить модели» и выберите хотя бы одну модель или включите «Все модели сервера»',
      );
      return;
    }

    final existing = _editingId == null
        ? null
        : _allConnections.cast<AiConnection?>().firstWhere(
            (c) => c?.id == _editingId,
            orElse: () => null,
          );
    final metaById = <String, RoxumModelMetadata>{
      if (existing != null) ...existing.modelMetadata,
      for (final item in _found)
        if (_picked.contains(item.id) && item.metadata.hasAnyData)
          item.id: item.metadata,
    };
    final effectiveModels = models.isNotEmpty
        ? models
        : (existing != null && existing.models.isNotEmpty
              ? existing.models
              : const <String>[]);
    final firstId = effectiveModels.isEmpty ? '' : effectiveModels.first;
    final facts = AiConnection.infer(
      _kind,
      firstId,
      metadata: metaById[firstId],
    );
    final savedConnection = AiConnection(
      id: _editingId ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: _name.text.trim().isEmpty
          ? _selectedPresetLabel
          : _name.text.trim(),
      kind: _kind,
      baseUrl: trimmedBase,
      apiKey: _key.text.trim(),
      models: effectiveModels,
      images: effectiveModels.isEmpty && !_discoverAll ? facts.images : _images,
      tools: effectiveModels.isEmpty && !_discoverAll ? facts.tools : _tools,
      reasoning: effectiveModels.isEmpty && !_discoverAll
          ? facts.reasoning
          : _reasoning,
      effort: _effort,
      modelMetadata: metaById,
      discoverAllModels: _discoverAll,
    );

    final explicit = _explicitConnections;
    final existsInExplicit = explicit.any((c) => c.id == savedConnection.id);
    final next = existsInExplicit
        ? [
            for (final c in explicit)
              if (c.id == savedConnection.id) savedConnection else c,
          ]
        : [...explicit, savedConnection];

    await _persistExplicit(
      next,
      clearLegacyId: savedConnection.isLegacy ? savedConnection.id : null,
    );
    if (!mounted) return;
    setState(_resetForm);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final saved = AiConnection.allFromSettings(settings);
    final explicitIds = AiConnection.decode(
      settings.aiConnectionsJson,
    ).map((c) => c.id).toSet();
    final discoveredModels = ref.watch(
      roxumChatProvider.select((s) => s.discoveredCustomModels),
    );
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
        height: MediaQuery.sizeOf(context).height * 0.84,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  const Icon(LucideIcons.plug, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      saved.isEmpty
                          ? 'Провайдеры'
                          : 'Провайдеры (${saved.length})',
                      style: const TextStyle(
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
                  Builder(
                    builder: (context) {
                      final localState = ref.watch(localModelStoreProvider);
                      final cluster = ref.watch(localClusterProvider);
                      final downloadedCount = localState.models
                          .where(
                            (m) =>
                                m.type != LocalModelType.imageModel &&
                                m.isDownloaded,
                          )
                          .length;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer.withValues(
                            alpha: 0.25,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.35,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  LucideIcons.cpu,
                                  size: 18,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Локальные GGUF & AI-Кластер',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        cluster.masterServerRunning
                                            ? 'Кластер активен (${cluster.masterModelName ?? 'llama-server'}) · узлов: ${1 + cluster.activeRpcPeers.length}'
                                            : (downloadedCount > 0
                                                ? 'Скачано: $downloadedCount • Qwen2.5-Coder (до 32B) & Vision'
                                                : 'Qwen2.5-Coder 0.5B–32B, Qwen2.5-VL (Vision), кластер телефонов по Wi-Fi'),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.tonalIcon(
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              const LocalModelsScreen(),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      LucideIcons.download,
                                      size: 14,
                                    ),
                                    label: const Text(
                                      'Модели',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              const AiClusterScreen(),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      LucideIcons.network,
                                      size: 14,
                                    ),
                                    label: const Text(
                                      'AI-Кластер',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  if (saved.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Нет подключённых API',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  for (final item in saved)
                    _connectionCard(
                      item,
                      discoveredModels
                          .where((m) => item.matchesModelId(m.id))
                          .length,
                      isFromLegacySlot: !explicitIds.contains(item.id),
                    ),
                  const SizedBox(height: 8),
                  if (!_adding)
                    FilledButton.icon(
                      onPressed: _startAdd,
                      icon: const Icon(LucideIcons.plus, size: 16),
                      label: const Text('Добавить'),
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _editingId == null
                                ? 'Новое подключение'
                                : 'Редактирование: ${_name.text.trim().isEmpty ? _selectedPresetLabel : _name.text.trim()}',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(_resetForm),
                          child: const Text('Отмена'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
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
                              if (_editingId == null &&
                                  preset.label == 'OpenRouter') {
                                _discoverAll = true;
                              }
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
                      obscureText: _obscureKey,
                      decoration: InputDecoration(
                        hintText: 'sk-...',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _obscureKey = !_obscureKey),
                          icon: Icon(
                            _obscureKey ? LucideIcons.eye : LucideIcons.eye_off,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile.adaptive(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: _discoverAll,
                      onChanged: (v) => setState(() => _discoverAll = v),
                      title: const Text(
                        'Все модели сервера (авто-каталог)',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        'Удобно для OpenRouter и прокси: подгружает весь каталог моделей автоматически',
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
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
                          onPressed: _saveConnection,
                          child: Text(
                            _editingId == null ? 'Сохранить' : 'Обновить',
                          ),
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

  Widget _connectionCard(
    AiConnection item,
    int liveModelCount, {
    required bool isFromLegacySlot,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isEditing = _editingId == item.id;
    final modelsSummary = item.discoverAllModels
        ? (liveModelCount > 0
              ? 'Все модели сервера · $liveModelCount активно'
              : 'Все модели сервера (авто-каталог)')
        : (item.models.isNotEmpty
              ? item.models.join(', ')
              : 'Модели не выбраны');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isEditing ? scheme.primary : scheme.outlineVariant,
          width: isEditing ? 1.5 : 1,
        ),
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
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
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
                        if (isFromLegacySlot)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.secondaryContainer.withValues(
                                alpha: 0.55,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Из настроек',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.baseUrl} · ${item.maskedApiKey}',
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
                tooltip: 'Редактировать',
                visualDensity: VisualDensity.compact,
                icon: const Icon(LucideIcons.pencil, size: 15),
                onPressed: () => _startEdit(item),
              ),
              if (item.kind == 'gemini' ||
                  item.baseUrl.toLowerCase().contains(
                    'generativelanguage.googleapis.com',
                  ))
                IconButton(
                  tooltip: 'Лимиты и доступные модели Gemini',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    LucideIcons.gauge,
                    size: 16,
                    color: scheme.primary,
                  ),
                  onPressed: () =>
                      showGeminiQuotaSheet(context, ref, connection: item),
                ),
              IconButton(
                tooltip: 'Удалить',
                visualDensity: VisualDensity.compact,
                icon: const Icon(LucideIcons.trash_2, size: 16),
                onPressed: () => _deleteConnection(item),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            modelsSummary,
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

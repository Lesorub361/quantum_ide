import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/app/theme/glass_tokens.dart';
import 'package:flutter_edge_ai_builtin_ai/flutter_edge_ai_builtin_ai.dart';
import 'package:quantum_ide/core/services/system_stats_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_brand_icon.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/skill_import_tester_sheet.dart';
import 'package:quantum_ide/features/local_models/data/edge_ai_service.dart';
import 'package:quantum_ide/features/local_models/data/local_cluster_service.dart';
import 'package:quantum_ide/features/local_models/data/local_model_engine.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';
import 'package:quantum_ide/features/local_models/data/local_model_store.dart';
import 'package:quantum_ide/features/local_models/data/local_openai_server.dart';
import 'package:quantum_ide/features/local_models/data/model_backend_spec.dart';
import 'package:quantum_ide/features/local_models/ui/ai_cluster_screen.dart';
import 'package:quantum_ide/features/mcp/data/mcp_permission_service.dart';
import 'package:quantum_ide/features/settings/ui/model_benchmark_sheet.dart';
import 'package:quantum_ide/features/settings/ui/prompt_lab_sheet.dart';
import 'package:quantum_ide/shared/widgets/app_icons.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

class LocalModelsScreen extends ConsumerStatefulWidget {
  const LocalModelsScreen({super.key});

  @override
  ConsumerState<LocalModelsScreen> createState() => _LocalModelsScreenState();
}

class _LocalModelsScreenState extends ConsumerState<LocalModelsScreen> {
  String? _expandedModelId;
  int _selectedFilterIndex = 2; // Default: Для кода (llama.cpp GGUF)
  bool _showServerAndGuide = false;
  BuiltInAiAvailability? _builtInAvailability;
  bool _probingBuiltIn = false;
  bool _localServerRunning = false;
  int _localServerPort = 8089;
  bool _localServerBindAll = false;
  String _localServerUrl = '';
  String? _localServerApiKey;
  bool _localServerBusy = false;

  Widget _ideCard({
    required BuildContext context,
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(14),
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: child,
    );
  }

  @override
  void initState() {
    super.initState();
    final st = LocalOpenAiServer.instance.status;
    _localServerRunning = st.running;
    _localServerPort = st.port > 0 ? st.port : 8089;
    _localServerBindAll = st.bindAll;
    _localServerUrl = st.baseUrl;
    _localServerApiKey = st.apiKey;
    _builtInAvailability = EdgeAiService.instance.lastBuiltInAvailability;
    if (_builtInAvailability == null) {
      _refreshBuiltInStatus();
    }
  }

  Future<void> _refreshBuiltInStatus() async {
    if (_probingBuiltIn) return;
    setState(() => _probingBuiltIn = true);
    final res = await EdgeAiService.instance.probeBuiltInAi();
    if (!mounted) return;
    setState(() {
      _builtInAvailability = res;
      _probingBuiltIn = false;
    });
  }

  Future<void> _toggleLocalOpenAiServer() async {
    if (_localServerBusy) return;
    setState(() => _localServerBusy = true);
    try {
      final server = LocalOpenAiServer.instance;
      final res = _localServerRunning
          ? await server.stop()
          : await server.start(
              port: _localServerPort,
              bindAll: _localServerBindAll,
              apiKey: _localServerApiKey,
            );
      if (!mounted) return;
      if (res.ok) {
        setState(() {
          _localServerRunning = res.running;
          _localServerPort = res.port > 0 ? res.port : 8089;
          _localServerBindAll = res.bindAll;
          _localServerUrl = res.baseUrl;
          _localServerApiKey = res.apiKey;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res.running
                  ? '⚡ OpenAI-сервер запущен: ${res.baseUrl}'
                  : '⏹️ Локальный OpenAI-сервер остановлен',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('⚠️ ${res.error ?? 'Не удалось запустить сервер'}'),
            backgroundColor: Colors.redAccent.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _localServerBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final state = ref.watch(localModelStoreProvider);
    final notifier = ref.read(localModelStoreProvider.notifier);

    final sysStats = ref.watch(systemStatsProvider);
    final liveLoadedId = LocalLlamaNativeService.instance.loadedModelId ??
        EdgeAiService.instance.loadedModelId;
    final liveLoadedModel = liveLoadedId != null
        ? state.models.where((m) => m.id == liveLoadedId).firstOrNull
        : null;
    final hasAnyLoaded =
        liveLoadedId != null || state.models.any((m) => m.isLoadedInRam);
    final totalRamGb =
        sysStats.ramTotalGB > 1.0 ? sysStats.ramTotalGB : state.totalDeviceRamGb;
    final allocatedRamGb = (liveLoadedModel != null
            ? liveLoadedModel.ramUsageMb
            : state.totalAllocatedRamMb) /
        1024.0;
    final ramUsagePercent = (allocatedRamGb / totalRamGb).clamp(0.0, 1.0);

    final edgeAiModels = state.models
        .where((m) => m.isBuiltInAi || m.isLiteRtLm)
        .toList();
    final clusterAndVisionModels = state.models
        .where((m) =>
            !m.isLiteRtLm &&
            !m.isBuiltInAi &&
            (m.type == LocalModelType.visionGguf ||
                (m.isClusterModel && m.type != LocalModelType.imageModel)))
        .toList();
    final uncensoredModels = state.models
        .where((m) =>
            !m.isLiteRtLm &&
            !m.isBuiltInAi &&
            m.isUncensored &&
            !m.isClusterModel)
        .toList();
    final standardChatModels = state.models
        .where((m) =>
            !m.isLiteRtLm &&
            !m.isBuiltInAi &&
            m.type == LocalModelType.chatGguf &&
            !m.isUncensored &&
            !m.isClusterModel)
        .toList();
    final imageModels = state.models
        .where((m) => m.type == LocalModelType.imageModel)
        .toList();
    final clusterState = ref.watch(localClusterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Локальные модели',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.plus, size: 20),
            tooltip: 'Импортировать .GGUF',
            onPressed: () async {
              HapticFeedback.lightImpact();
              final imported = await notifier.importModelFromFile();
              if (imported != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Импортирована «${imported.name}»'),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // 1. Device RAM Memory Gauge
          if (state.errorMessage != null && state.errorMessage!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.redAccent.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    AppIcons.alertCircle,
                    size: 16,
                    color: Colors.redAccent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      state.errorMessage!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.redAccent,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          _ideCard(
            context: context,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(AppIcons.cpu, size: 17, color: tokens.accent),
                    const SizedBox(width: 8),
                    Text(
                      'ПАМЯТЬ УСТРОЙСТВА',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.7,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${allocatedRamGb.toStringAsFixed(2)} / ${totalRamGb.toStringAsFixed(1)} ГБ',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: tokens.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: ramUsagePercent,
                    minHeight: 7,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .outlineVariant
                        .withValues(alpha: 0.4),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      ramUsagePercent > 0.85
                          ? Colors.orangeAccent
                          : tokens.accent,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  hasAnyLoaded
                      ? 'В ОЗУ: ${liveLoadedModel?.name ?? LocalLlamaNativeService.instance.loadedModelName ?? 'модель загружена'}'
                      : 'В ОЗУ ничего не загружено. Для кода на телефоне рекомендуем Qwen2.5-Coder 1.5B (1.04 ГБ).',
                  style: TextStyle(
                    fontSize: 11,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 1B. Edge Gallery-style AI Suite Bar (Benchmark, Prompt Lab, Agent Skills, MCP Guard)
          _ideCard(
            context: context,
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      avatar: Icon(AppIcons.zap, size: 14, color: tokens.accent),
                      label: const Text(
                        'Бенчмарк',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => showModelBenchmarkSheet(context),
                    ),
                    ActionChip(
                      avatar: Icon(AppIcons.code, size: 14, color: tokens.accent),
                      label: const Text(
                        'Prompt Lab',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => showPromptLabSheet(context),
                    ),
                    ActionChip(
                      avatar: Icon(AppIcons.layers, size: 14, color: tokens.accent),
                      label: const Text(
                        'Agent Skills',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => showSkillImportTesterSheet(context),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Consumer(
                  builder: (context, cRef, _) {
                    final perm = cRef.watch(mcpPermissionProvider);
                    return SwitchListTile.adaptive(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Подтверждать вызовы MCP-инструментов',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        perm.requireApproval
                            ? 'Разрешённых: ${perm.allowedTools.length} инстр. / ${perm.allowedServers.length} серв.'
                            : 'Автовыполнение включено (рекомендуется вкл. для внешних серверов)',
                        style: TextStyle(fontSize: 10, color: tokens.textSecondary),
                      ),
                      value: perm.requireApproval,
                      onChanged: (v) => cRef
                          .read(mcpPermissionProvider.notifier)
                          .setRequireApproval(v),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 1C. Multi-threaded parallel model download selector
          _ideCard(
            context: context,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Icon(AppIcons.download, size: 15, color: tokens.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'МНОГОПОТОЧНОЕ СКАЧИВАНИЕ',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.6,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        'HTTP Range · автодокачка частей при обрыве',
                        style: TextStyle(
                          fontSize: 10,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Wrap(
                  spacing: 4,
                  children: [
                    for (final n in const [1, 4, 6, 8])
                      ChoiceChip(
                        label: Text(
                          '${n}x',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: state.downloadThreads == n
                                ? tokens.accent
                                : tokens.textSecondary,
                          ),
                        ),
                        selected: state.downloadThreads == n,
                        onSelected: state.downloadingModelId != null
                            ? null
                            : (_) {
                                HapticFeedback.selectionClick();
                                notifier.setDownloadThreads(n);
                              },
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        selectedColor: tokens.accent.withValues(alpha: 0.2),
                        backgroundColor: Colors.transparent,
                        side: BorderSide(
                          color: state.downloadThreads == n
                              ? tokens.accent
                              : tokens.glassBorder,
                          width: 0.9,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          const SizedBox(height: 12),

          // 3. Import Button + clean category tabs (coding models first!)
          OutlinedButton.icon(
            icon: Icon(AppIcons.upload, size: 16, color: tokens.accent),
            label: const Text(
              'Импортировать .GGUF / .LITERTLM с устройства',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
              foregroundColor: Theme.of(context).colorScheme.onSurface,
              side: BorderSide(
                color: Theme.of(context)
                    .colorScheme
                    .outlineVariant
                    .withValues(alpha: 0.55),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () async {
              HapticFeedback.lightImpact();
              final imported = await notifier.importModelFromFile();
              if (imported != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Импортирована «${imported.name}»'),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 12),

          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context)
                    .colorScheme
                    .outlineVariant
                    .withValues(alpha: 0.45),
              ),
            ),
            padding: const EdgeInsets.all(4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterTab(
                    index: 2,
                    label: 'Для кода (${standardChatModels.length})',
                    icon: AppIcons.code,
                    tokens: tokens,
                  ),
                  const SizedBox(width: 4),
                  _buildFilterTab(
                    index: 5,
                    label: 'Google AI Edge (${edgeAiModels.length})',
                    icon: AppIcons.zap,
                    tokens: tokens,
                  ),
                  const SizedBox(width: 4),
                  _buildFilterTab(
                    index: 0,
                    label: 'Все (${state.models.length})',
                    icon: AppIcons.layers,
                    tokens: tokens,
                  ),
                  const SizedBox(width: 4),
                  _buildFilterTab(
                    index: 4,
                    label: 'Vision / Большие (${clusterAndVisionModels.length})',
                    icon: AppIcons.globe,
                    tokens: tokens,
                  ),
                  const SizedBox(width: 4),
                  _buildFilterTab(
                    index: 1,
                    label: 'Без цензуры (${uncensoredModels.length})',
                    icon: AppIcons.zap,
                    tokens: tokens,
                  ),
                  const SizedBox(width: 4),
                  _buildFilterTab(
                    index: 3,
                    label: 'Картинки (${imageModels.length})',
                    icon: AppIcons.image,
                    tokens: tokens,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Google AI Edge (LiteRT-LM + Gemini Nano) Section
          if (_selectedFilterIndex == 0 || _selectedFilterIndex == 5) ...[
            _buildSectionHeader(
              title: 'GOOGLE AI EDGE: LITERT-LM И GEMINI NANO (${edgeAiModels.length})',
              subtitle: 'Gemma 4 E2B (Vision + Thinking + Tool Calling), Qwen3 и встроенный Gemini Nano (AICore).',
              icon: AppIcons.zap,
              color: const Color(0xFF34D399),
              tokens: tokens,
            ),
            _ideCard(
              context: context,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(AppIcons.cpu, size: 16, color: Color(0xFF34D399)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _probingBuiltIn
                          ? 'Проверяю встроенный Gemini Nano (AICore)…'
                          : 'Gemini Nano / OS AI: ${EdgeAiService.instance.describeBuiltInAvailability(_builtInAvailability)}',
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.35,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(AppIcons.zap, size: 16),
                    tooltip: 'Проверить снова',
                    visualDensity: VisualDensity.compact,
                    onPressed: _probingBuiltIn ? null : _refreshBuiltInStatus,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ...edgeAiModels
                .map((m) => _buildModelCard(m, tokens, state, notifier, totalRamGb)),
            const SizedBox(height: 14),
          ],

          // Coding Models Section (first!)
          if (_selectedFilterIndex == 0 || _selectedFilterIndex == 2) ...[
            _buildSectionHeader(
              title: 'ДЛЯ КОДИНГА И ЧАТА (${standardChatModels.length})',
              subtitle: 'Оптимально для телефона: Qwen2.5-Coder 1.5B (1.04 ГБ, KV Q8_0, 4 потока).',
              icon: AppIcons.code,
              color: tokens.accent,
              tokens: tokens,
            ),
            if (standardChatModels.isEmpty)
              _buildEmptyCategoryCard(
                title: 'Модели не найдены',
                subtitle: 'Импортируйте .gguf (например, Qwen2.5-Coder) для офлайн-кодинга.',
                icon: AppIcons.cpu,
                tokens: tokens,
              )
            else
              ...standardChatModels.map((m) => _buildModelCard(m, tokens, state, notifier, totalRamGb)),
            const SizedBox(height: 14),
          ],

          // Vision & Big Cluster Models Section (7B–32B / VL)
          if (_selectedFilterIndex == 0 || _selectedFilterIndex == 4) ...[
            _buildSectionHeader(
              title: 'БОЛЬШИЕ, VISION И КЛАСТЕР (${clusterAndVisionModels.length})',
              subtitle: '7B–32B и Qwen2.5-VL. На Android/iOS поддерживаются кластер RPC и Vision (--mmproj).',
              icon: AppIcons.globe,
              color: const Color(0xFF38BDF8),
              tokens: tokens,
            ),
            ...clusterAndVisionModels
                .map((m) => _buildModelCard(m, tokens, state, notifier, totalRamGb)),
            const SizedBox(height: 14),
          ],

          // Uncensored Models Section
          if (_selectedFilterIndex == 0 || _selectedFilterIndex == 1) ...[
            _buildSectionHeader(
              title: 'БЕЗ ЦЕНЗУРЫ (${uncensoredModels.length})',
              subtitle: 'Облегчённые модели без ограничений для локального чата.',
              icon: AppIcons.zap,
              color: Colors.deepOrangeAccent,
              tokens: tokens,
            ),
            if (uncensoredModels.isEmpty)
              _buildEmptyCategoryCard(
                title: 'Модели не найдены',
                subtitle: 'Скачайте или импортируйте .gguf модель.',
                icon: AppIcons.zap,
                tokens: tokens,
              )
            else
              ...uncensoredModels.map((m) => _buildModelCard(m, tokens, state, notifier, totalRamGb)),
            const SizedBox(height: 14),
          ],

          // Image Models Section
          if (_selectedFilterIndex == 0 || _selectedFilterIndex == 3) ...[
            _buildSectionHeader(
              title: 'ГЕНЕРАЦИЯ ИЗОБРАЖЕНИЙ (${imageModels.length})',
              subtitle: 'Модели для локального создания картинок.',
              icon: AppIcons.image,
              color: Colors.purpleAccent,
              tokens: tokens,
            ),
            if (imageModels.isEmpty)
              _buildEmptyCategoryCard(
                title: 'Модели не найдены',
                subtitle: 'Импортируйте .safetensors или .gguf модель.',
                icon: AppIcons.image,
                tokens: tokens,
              )
            else
              ...imageModels.map((m) => _buildModelCard(m, tokens, state, notifier, totalRamGb)),
            const SizedBox(height: 14),
          ],

          const SizedBox(height: 6),

          // Collapsible server, cluster & guide section (keeps catalog clean!)
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _showServerAndGuide = !_showServerAndGuide),
            child: _ideCard(
              context: context,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  Icon(
                    _showServerAndGuide
                        ? AppIcons.chevronUp
                        : AppIcons.chevronDown,
                    size: 16,
                    color: tokens.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Сервер (:8089), AI-кластер и подсказка по выбору',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_showServerAndGuide) ...[
            const SizedBox(height: 10),
            Builder(
              builder: (context) {
                final native = LocalLlamaNativeService.instance;
                final edge = EdgeAiService.instance;
                final serverSupported = LocalOpenAiServer.instance.isSupported;
                final loadedName = native.loadedModelName ?? edge.loadedModelName;
                final loadedBackend = native.loadedModelName != null
                    ? (native.activeBackendLabel.isNotEmpty
                        ? native.activeBackendLabel
                        : 'llama.cpp')
                    : (edge.activeBackendLabel != null
                        ? '${edge.loadedEngineLabel ?? 'LiteRT-LM'} · ${edge.activeBackendLabel}'
                        : (edge.loadedEngineLabel ?? ''));
                final loadedCtx = native.loadedContextSize;
                return _ideCard(
                  context: context,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(AppIcons.zap, size: 16, color: Color(0xFFF59E0B)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'ЛОКАЛЬНЫЙ OPENAI-СЕРВЕР (DART · LLAMA.CPP / EDGE AI)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                          Text(
                            _localServerRunning
                                ? 'ONLINE'
                                : (serverSupported ? 'ГОТОВ' : 'НЕТ'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: _localServerRunning || serverSupported
                                  ? const Color(0xFF10B981)
                                  : tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        loadedName != null
                            ? 'В ОЗУ: $loadedName ($loadedBackend${loadedCtx > 0 ? ' · ${loadedCtx >= 1024 ? '${(loadedCtx / 1024).toStringAsFixed(0)}K' : '$loadedCtx'} ctx' : ''})'
                            : 'Раздаёт загруженную .gguf или Google LiteRT-LM / Gemini Nano модель по OpenAI API (:$_localServerPort).',
                        style: TextStyle(fontSize: 11, color: tokens.textSecondary),
                      ),
                      if (_localServerRunning && _localServerUrl.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _localServerUrl,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.accent,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Копировать URL',
                              icon: const Icon(AppIcons.copy, size: 14),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: _localServerUrl));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('URL сервера скопирован'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                      if (_localServerRunning &&
                          _localServerBindAll &&
                          (_localServerApiKey?.isNotEmpty ?? false)) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'API Key: $_localServerApiKey',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Копировать ключ',
                              icon: const Icon(AppIcons.copy, size: 13),
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: _localServerApiKey!),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('API-ключ скопирован'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                      SwitchListTile.adaptive(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Доступ по Wi-Fi / LAN (с API-ключом)',
                          style: TextStyle(fontSize: 11),
                        ),
                        value: _localServerBindAll,
                        onChanged: _localServerRunning
                            ? null
                            : (v) => setState(() => _localServerBindAll = v),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          icon: _localServerBusy
                              ? const SizedBox(
                                  width: 13,
                                  height: 13,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Icon(
                                  _localServerRunning ? AppIcons.stop : AppIcons.play,
                                  size: 14,
                                ),
                          label: Text(
                            _localServerRunning
                                ? 'Остановить сервер (:$_localServerPort)'
                                : 'Запустить OpenAI-сервер (:$_localServerPort)',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                          ),
                          onPressed: serverSupported && !_localServerBusy
                              ? _toggleLocalOpenAiServer
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(AppIcons.globe, size: 14),
                          label: Text(
                            clusterState.nativeClusterEnabled ||
                                    clusterState.masterServerRunning ||
                                    clusterState.nativeWorkerRunning
                                ? 'AI-кластер (активен${clusterState.nativeSplitSummary != null ? ' · ${clusterState.nativeSplitSummary}' : ''})'
                                : 'Открыть AI-кластер (мульти-телефон RPC)',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const AiClusterScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            _ideCard(
              context: context,
              child: Row(
                children: [
                  Icon(AppIcons.shieldCheck, size: 16, color: tokens.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hugging Face Token (для закрытых моделей)',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          notifier.hfAccessToken.isEmpty
                              ? 'Не задан (нужен для Gemma-3n и gated-репозиториев)'
                              : 'Токен сохранён (hf_••••)',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final ctrl = TextEditingController(
                        text: notifier.hfAccessToken,
                      );
                      final saved = await showDialog<String>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Hugging Face Token'),
                          content: TextField(
                            controller: ctrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                              hintText: 'hf_...',
                              helperText:
                                  'Нужен только для gated-моделей (например, Gemma 3n).',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Отмена'),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.pop(ctx, ctrl.text.trim()),
                              child: const Text('Сохранить'),
                            ),
                          ],
                        ),
                      );
                      ctrl.dispose();
                      if (saved != null) {
                        await notifier.setHfAccessToken(saved);
                        if (mounted) setState(() {});
                      }
                    },
                    child: Text(
                      notifier.hfAccessToken.isEmpty ? 'Задать' : 'Изменить',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _ideCard(
              context: context,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(AppIcons.info, size: 15, color: tokens.accent),
                      const SizedBox(width: 6),
                      Text(
                        'КАК КОДИТЬ ОФЛАЙН НА ТЕЛЕФОНЕ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '1. Скачай qwen2.5-coder-1.5b-instruct-q4_k_m.gguf (1.04 ГБ) или Gemma 4 E2B / Gemma 3 1B (.litertlm).\n'
                    '2. Для длинных диалогов автоматически работает сжатие контекста (Edge Gallery Compactor + TokenEstimator).\n'
                    '3. Для больших GGUF (7B/14B/32B) включи «AI-Кластер» и подключи второй телефон по Wi-Fi / QR.\n'
                    '4. Vision-модели (Qwen2.5-VL с --mmproj, Gemma 4 E2B/E4B) работают прямо на телефоне.',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.45,
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildFilterTab({
    required int index,
    required String label,
    required IconData icon,
    required GlassTokens tokens,
  }) {
    final isSelected = _selectedFilterIndex == index;
    final isUncensoredTab = index == 1;
    final activeColor =
        isUncensoredTab ? Colors.deepOrangeAccent : tokens.accent;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          _selectedFilterIndex = index;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: 0.22)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: isSelected
              ? Border.all(
                  color: activeColor.withValues(alpha: 0.55), width: 0.8)
              : Border.all(color: Colors.transparent, width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 13,
              color: isSelected ? activeColor : tokens.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? Theme.of(context).colorScheme.onSurface
                    : tokens.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required GlassTokens tokens,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 13, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 10,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCategoryCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required GlassTokens tokens,
  }) {
    return _ideCard(
      context: context,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 24, color: tokens.textSecondary.withValues(alpha: 0.5)),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                color: tokens.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModelCard(
    LocalModelInfo model,
    GlassTokens tokens,
    LocalModelState state,
    LocalModelStoreNotifier notifier, [
    double deviceRamGb = 8.0,
  ]) {
    final isExpanded = _expandedModelId == model.id;
    final isActive = state.activeModelId == model.id;
    final isDownloaded = model.isBuiltInAi
        ? (_builtInAvailability == BuiltInAiAvailability.available ||
            _builtInAvailability == BuiltInAiAvailability.downloadable)
        : model.isDownloaded;
    final isLoaded = model.isLoadedInRam ||
        LocalLlamaNativeService.instance.loadedModelId == model.id ||
        EdgeAiService.instance.loadedModelId == model.id;
    final activeBackend = EdgeAiService.instance.loadedModelId == model.id
        ? EdgeAiService.instance.activeBackendLabel
        : (LocalLlamaNativeService.instance.loadedModelId == model.id &&
                LocalLlamaNativeService.instance.activeBackendLabel.isNotEmpty
            ? LocalLlamaNativeService.instance.activeBackendLabel
            : null);
    final spec = model.backendSpec;
    final ramVerdict = spec.minDeviceRamGb > 0
        ? spec.evaluateRam(deviceRamGb)
        : DeviceRamCompatibility.optimal;
    final hasUpdate = model.hasNewerArtifactAvailable;
    final needsMmproj = isDownloaded && model.needsMmprojDownload;
    final isDownloading = state.isDownloading(model.id);
    final downloadProgress = state.getProgress(model.id);
    final downloadStatus = state.getStatus(model.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _ideCard(
        context: context,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              children: [
                model.type == LocalModelType.imageModel
                    ? Icon(AppIcons.image, size: 18, color: tokens.accent)
                    : AiBrandLogo(
                        spec: AiBrandResolver.resolveModel(
                          modelId: model.id,
                          name: model.name,
                          isLocal: true,
                        ),
                        size: 24,
                      ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        model.name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 4,
                        runSpacing: 2,
                        children: [
                          _buildTag(
                            model.engineBadge,
                            tokens,
                            color: model.isBuiltInAi
                                ? const Color(0xFF34D399)
                                : (model.isLiteRtLm
                                    ? const Color(0xFFA78BFA)
                                    : const Color(0xFF38BDF8)),
                            bgColor: (model.isBuiltInAi
                                    ? const Color(0xFF34D399)
                                    : (model.isLiteRtLm
                                        ? const Color(0xFFA78BFA)
                                        : const Color(0xFF38BDF8)))
                                .withValues(alpha: 0.14),
                          ),
                          if (activeBackend != null)
                            _buildTag(
                              activeBackend,
                              tokens,
                              color: const Color(0xFF10B981),
                              bgColor: const Color(0xFF10B981)
                                  .withValues(alpha: 0.14),
                            ),
                          if (model.isUncensored)
                            _buildTag(
                              '🔥 UNCENSORED',
                              tokens,
                              color: Colors.deepOrangeAccent,
                              bgColor: Colors.deepOrangeAccent
                                  .withValues(alpha: 0.16),
                            )
                          else
                            _buildTag(
                              model.type == LocalModelType.imageModel
                                  ? '🎨 IMAGE'
                                  : '💬 CHAT LLM',
                              tokens,
                            ),
                          _buildTag(model.quantization, tokens),
                          _buildTag(model.formattedSize, tokens),
                          if (spec.minDeviceRamGb > 0)
                            _buildTag(
                              spec.compatibilityLabel(deviceRamGb),
                              tokens,
                              color: ramVerdict == DeviceRamCompatibility.optimal
                                  ? const Color(0xFF10B981)
                                  : (ramVerdict == DeviceRamCompatibility.tight
                                      ? Colors.amberAccent
                                      : Colors.redAccent),
                              bgColor: (ramVerdict == DeviceRamCompatibility.optimal
                                      ? const Color(0xFF10B981)
                                      : (ramVerdict == DeviceRamCompatibility.tight
                                          ? Colors.amberAccent
                                          : Colors.redAccent))
                                  .withValues(alpha: 0.14),
                            ),
                          for (final cap in spec.capabilities)
                            _buildTag(
                              cap.label,
                              tokens,
                              color: const Color(0xFFA78BFA),
                              bgColor: const Color(0xFFA78BFA)
                                  .withValues(alpha: 0.14),
                            ),
                          if (model.type != LocalModelType.imageModel &&
                              !model.isEmbeddingModel) ...[
                            _buildTag(
                              '${model.contextSize >= 1024 ? '${model.contextSize ~/ 1024}K' : model.contextSize} ctx',
                              tokens,
                            ),
                            if (!model.isLiteRtLm && !model.isBuiltInAi) ...[
                              _buildTag(
                                'KV ${model.kvCacheType.toUpperCase()}',
                                tokens,
                              ),
                              if (model.useMmap)
                                _buildTag(
                                  'mmap',
                                  tokens,
                                  color: const Color(0xFF38BDF8),
                                  bgColor: const Color(0xFF38BDF8)
                                      .withValues(alpha: 0.14),
                                ),
                            ],
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                // Status Chip with Dynamic State Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isLoaded
                        ? const Color(0xFF10B981).withValues(alpha: 0.18)
                        : isDownloading
                            ? tokens.accent.withValues(alpha: 0.18)
                            : isDownloaded
                                ? const Color(0xFF10B981).withValues(alpha: 0.12)
                                : tokens.glassBorder.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isLoaded
                          ? const Color(0xFF10B981).withValues(alpha: 0.6)
                          : isDownloading
                              ? tokens.accent.withValues(alpha: 0.6)
                              : isDownloaded
                                  ? const Color(0xFF10B981).withValues(alpha: 0.4)
                                  : tokens.glassBorder,
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isLoaded || isDownloaded
                              ? const Color(0xFF10B981)
                              : isDownloading
                                  ? tokens.accent
                                  : tokens.textSecondary,
                          boxShadow: isLoaded
                              ? [
                                  const BoxShadow(
                                    color: Color(0xFF10B981),
                                    blurRadius: 6,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isLoaded
                            ? 'В ОЗУ (${model.formattedRamUsage.replaceAll(' RAM', '')})'
                            : isDownloading
                                ? 'Загрузка ${(downloadProgress * 100).toStringAsFixed(0)}%'
                                : model.isBuiltInAi
                                    ? (isDownloaded ? '✓ Готов (OS AI)' : 'Недоступна')
                                    : needsMmproj
                                        ? '✓ Модель · нужен mmproj'
                                        : isDownloaded
                                            ? '✓ Скачана'
                                            : 'Не скачана',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isLoaded || isDownloaded
                              ? const Color(0xFF10B981)
                              : isDownloading
                                  ? tokens.accent
                                  : tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            if (model.description != null) ...[
              const SizedBox(height: 6),
              Text(
                model.description!,
                style: TextStyle(
                  fontSize: 11,
                  color: tokens.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],

            const SizedBox(height: 10),

            // Download Progress Bar (When Downloading)
            if (isDownloading) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: downloadProgress > 0 ? downloadProgress : null,
                  minHeight: 6,
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  valueColor: AlwaysStoppedAnimation<Color>(tokens.accent),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      downloadStatus ?? 'Downloading weights to Downloads folder…',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: tokens.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      notifier.cancelDownload(model.id);
                    },
                    child: Text(
                      'Отмена',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.redAccent.shade100,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],

            // Download Button (When not yet downloaded on storage)
            if (!isDownloaded && !isDownloading && !model.isBuiltInAi) ...[
              SizedBox(
                width: double.infinity,
                height: 36,
                child: OutlinedButton.icon(
                  icon: Icon(
                    (model.downloadUrl == null || model.downloadUrl!.isEmpty)
                        ? AppIcons.upload
                        : AppIcons.download,
                    size: 14,
                    color: tokens.accent,
                  ),
                  label: Text(
                    (model.downloadUrl == null || model.downloadUrl!.isEmpty)
                        ? 'Import local .GGUF / checkpoint from Storage'
                        : 'Скачать (${model.formattedSize}${state.downloadThreads > 1 ? " · ${state.downloadThreads}x" : ""})',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: tokens.accent.withValues(alpha: 0.12),
                    side: BorderSide(
                      color: tokens.accent.withValues(alpha: 0.45),
                      width: 0.9,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.radiusSm),
                    ),
                  ),
                  onPressed: () async {
                    HapticFeedback.mediumImpact();
                    final messenger = ScaffoldMessenger.maybeOf(context);
                    if (model.downloadUrl == null ||
                        model.downloadUrl!.isEmpty) {
                      final imported = await notifier.importModelFromFile();
                      if (imported != null && mounted) {
                        messenger?.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Imported "${imported.name}" successfully!',
                            ),
                          ),
                        );
                      }
                      return;
                    }
                    await notifier.downloadModel(model);
                    if (!mounted) return;
                    final err = ref.read(localModelStoreProvider).errorMessage;
                    if (err != null && err.isNotEmpty) {
                      messenger?.showSnackBar(
                        SnackBar(
                          content: Text('⚠️ $err'),
                          backgroundColor: Colors.redAccent.shade700,
                          duration: const Duration(seconds: 4),
                        ),
                      );
                    }
                  },
                ),
              ),
            ],

            // Resume/download missing Vision mmproj without re-downloading main GGUF
            if (needsMmproj && !isDownloading) ...[
              SizedBox(
                width: double.infinity,
                height: 32,
                child: OutlinedButton.icon(
                  icon: Icon(AppIcons.download, size: 13, color: Colors.amberAccent),
                  label: Text(
                    'Докачать Vision mmproj${state.downloadThreads > 1 ? " (${state.downloadThreads}x)" : ""}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.amberAccent.withValues(alpha: 0.10),
                    side: BorderSide(
                      color: Colors.amberAccent.withValues(alpha: 0.45),
                      width: 0.8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.radiusSm),
                    ),
                  ),
                  onPressed: () async {
                    HapticFeedback.mediumImpact();
                    final messenger = ScaffoldMessenger.maybeOf(context);
                    await notifier.downloadModel(model);
                    if (!mounted) return;
                    final err = ref.read(localModelStoreProvider).errorMessage;
                    if (err != null && err.isNotEmpty) {
                      messenger?.showSnackBar(
                        SnackBar(
                          content: Text('⚠️ $err'),
                          backgroundColor: Colors.redAccent.shade700,
                          duration: const Duration(seconds: 4),
                        ),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: 6),
            ],

            // Updatable artifact banner (e.g. Gemma 4 E2B -> MTP build)
            if (hasUpdate && !isDownloading) ...[
              SizedBox(
                width: double.infinity,
                height: 32,
                child: OutlinedButton.icon(
                  icon: const Icon(AppIcons.download, size: 13, color: Color(0xFF34D399)),
                  label: Text(
                    'Обновить до новой версии (MTP)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFF34D399).withValues(alpha: 0.10),
                    side: BorderSide(
                      color: const Color(0xFF34D399).withValues(alpha: 0.45),
                      width: 0.8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.radiusSm),
                    ),
                  ),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    notifier.downloadModelUpdate(model);
                  },
                ),
              ),
              const SizedBox(height: 6),
            ],

            // Controls Row (When downloaded: Load/Unload, Set Active, Expand Config)
            if (isDownloaded) ...[
              Row(
                children: [
                  // Load / Unload Button
                  Expanded(
                    child: SizedBox(
                      height: 32,
                      child: OutlinedButton.icon(
                        icon: state.loadingModelId == model.id
                            ? SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.8,
                                  color: tokens.accent,
                                ),
                              )
                            : Icon(
                                isLoaded ? AppIcons.stop : AppIcons.play,
                                size: 12,
                                color: isLoaded
                                    ? Colors.orangeAccent
                                    : tokens.accent,
                              ),
                        label: Text(
                          state.loadingModelId == model.id
                              ? 'Загрузка в ОЗУ…'
                              : (isLoaded
                                  ? 'Выгрузить из ОЗУ'
                                  : 'Загрузить в ОЗУ'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isLoaded
                                ? Colors.orangeAccent
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: tokens.glassColor,
                          side: BorderSide(
                            color: isLoaded
                                ? Colors.orangeAccent.withValues(alpha: 0.4)
                                : tokens.accent.withValues(alpha: 0.4),
                            width: 0.8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(tokens.radiusSm),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: state.isLoadingModel
                            ? null
                            : () async {
                                HapticFeedback.mediumImpact();
                                if (isLoaded) {
                                  await notifier.unloadModelFromRam(model.id);
                                  if (mounted) {
                                    setState(() {});
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('${model.name} выгружена из ОЗУ.'),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                } else {
                                  await notifier.loadModelIntoRam(model.id);
                                  if (mounted) {
                                    setState(() {});
                                    final err = ref.read(localModelStoreProvider).errorMessage;
                                    if (err == null) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('${model.name} загружена в ОЗУ.'),
                                          backgroundColor: const Color(0xFF10B981),
                                          duration: const Duration(seconds: 2),
                                        ),
                                      );
                                    } else {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('⚠️ $err'),
                                          backgroundColor: Colors.redAccent.shade700,
                                          duration: const Duration(seconds: 4),
                                        ),
                                      );
                                    }
                                  }
                                }
                              },
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Set Active Button
                  SizedBox(
                    height: 32,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: isActive
                            ? tokens.accent.withValues(alpha: 0.15)
                            : tokens.glassColor,
                        foregroundColor: isActive
                            ? tokens.accent
                            : tokens.textSecondary,
                        side: BorderSide(
                          color: isActive
                              ? tokens.accent.withValues(alpha: 0.5)
                              : tokens.glassBorder,
                          width: 0.8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(tokens.radiusSm),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        notifier.setActiveModel(model.id);
                      },
                      child: Text(
                        isActive ? 'Активна' : 'Выбрать',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(width: 6),

                // Settings Accordion Toggle
                Material(
                  color: tokens.glassColor,
                  borderRadius: BorderRadius.circular(tokens.radiusSm),
                  child: InkWell(
                    borderRadius:
                        BorderRadius.circular(tokens.radiusSm),
                    onTap: () {
                      setState(() {
                        _expandedModelId =
                            isExpanded ? null : model.id;
                      });
                    },
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.circular(tokens.radiusSm),
                        border: Border.all(
                          color: tokens.glassBorder,
                          width: 0.8,
                        ),
                      ),
                      child: Icon(
                        isExpanded
                            ? AppIcons.chevronUp
                            : AppIcons.sliders,
                        size: 14,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],

            // Expandable Parameter Settings
            if (isExpanded) ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),

              // Model Type Toggle (Chat LLM vs Image Model)
              Row(
                children: [
                  Text(
                    'Режим:',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  SegmentedButton<LocalModelType>(
                    segments: const [
                      ButtonSegment(
                        value: LocalModelType.chatGguf,
                        label: Text('Code', style: TextStyle(fontSize: 9.5)),
                        icon: Icon(AppIcons.code, size: 11),
                      ),
                      ButtonSegment(
                        value: LocalModelType.visionGguf,
                        label: Text('Vision', style: TextStyle(fontSize: 9.5)),
                        icon: Icon(AppIcons.globe, size: 11),
                      ),
                      ButtonSegment(
                        value: LocalModelType.uncensoredGguf,
                        label: Text('Raw', style: TextStyle(fontSize: 9.5)),
                        icon: Icon(AppIcons.zap, size: 11),
                      ),
                      ButtonSegment(
                        value: LocalModelType.imageModel,
                        label: Text('Img', style: TextStyle(fontSize: 9.5)),
                        icon: Icon(AppIcons.image, size: 11),
                      ),
                    ],
                    selected: {model.type},
                    onSelectionChanged: (set) {
                      if (set.isNotEmpty) {
                        notifier.setModelType(model.id, set.first);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // LiteRT-LM Specific Settings (BackendSpec: Accelerator, Sampling, Thinking, MTP)
              if (model.isLiteRtLm && !model.isEmbeddingModel) ...[
                Row(
                  children: [
                    Text(
                      'Ускоритель:',
                      style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
                    ),
                    const Spacer(),
                    DropdownButton<String>(
                      value: const ['auto', 'gpu', 'cpu']
                              .contains(model.preferredAccelerator)
                          ? model.preferredAccelerator
                          : 'auto',
                      isDense: true,
                      dropdownColor: Theme.of(context).colorScheme.surface,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 'auto', child: Text('Auto (GPU → CPU)')),
                        DropdownMenuItem(value: 'gpu', child: Text('GPU (OpenCL)')),
                        DropdownMenuItem(value: 'cpu', child: Text('CPU')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          notifier.updateModelConfig(
                            model.id,
                            preferredAccelerator: val,
                          );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Temperature: ${model.temperature.toStringAsFixed(2)}  ·  Top-K: ${model.topK}  ·  Top-P: ${model.topP.toStringAsFixed(2)}',
                  style: TextStyle(fontSize: 11, color: tokens.textSecondary),
                ),
                Slider(
                  value: model.temperature.clamp(0.0, 1.5),
                  min: 0.0,
                  max: 1.5,
                  divisions: 30,
                  onChanged: (v) => notifier.updateModelConfig(model.id, temperature: v),
                ),
                Row(
                  children: [
                    Text(
                      'Top-K (${model.topK == 1 ? "greedy / tools" : "sampling"}):',
                      style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
                    ),
                    const Spacer(),
                    DropdownButton<int>(
                      value: const [1, 16, 40, 64].contains(model.topK) ? model.topK : 40,
                      isDense: true,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('1 (Greedy · Tools)')),
                        DropdownMenuItem(value: 16, child: Text('16')),
                        DropdownMenuItem(value: 40, child: Text('40')),
                        DropdownMenuItem(value: 64, child: Text('64')),
                      ],
                      onChanged: (v) {
                        if (v != null) notifier.updateModelConfig(model.id, topK: v);
                      },
                    ),
                  ],
                ),
                if (model.supportsThinking)
                  SwitchListTile.adaptive(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Thinking mode (цепочка рассуждений)',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                    value: model.enableThinking,
                    onChanged: (v) =>
                        notifier.updateModelConfig(model.id, enableThinking: v),
                  ),
                if (model.supportsMtp)
                  SwitchListTile.adaptive(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'MTP (Multi-Token Prediction)',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      model.updateInfo ?? 'Ускорение декодирования на совместимых Gemma 4 артефактах',
                      style: TextStyle(fontSize: 10, color: tokens.textSecondary),
                    ),
                    value: model.enableMtp,
                    onChanged: (v) =>
                        notifier.updateModelConfig(model.id, enableMtp: v),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    icon: Icon(AppIcons.zap, size: 13, color: tokens.accent),
                    label: const Text(
                      'Запустить бенчмарк CPU vs GPU',
                      style: TextStyle(fontSize: 11),
                    ),
                    onPressed: () =>
                        showModelBenchmarkSheet(context, initialModel: model),
                  ),
                ),
              ],

              // Chat Specific Settings (llama.cpp: Context, Max Output, Threads, GPU Layers)
              if (!model.isLiteRtLm &&
                  !model.isBuiltInAi &&
                  (model.type == LocalModelType.chatGguf ||
                      model.type == LocalModelType.visionGguf ||
                      model.type == LocalModelType.uncensoredGguf)) ...[
                Row(
                  children: [
                    Text(
                      'Контекстное окно: ${model.contextSize} tok',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    DropdownButton<int>(
                      value: const [2048, 4096, 8192, 16384, 32768]
                              .contains(model.contextSize)
                          ? model.contextSize
                          : 4096,
                      isDense: true,
                      dropdownColor: Theme.of(context).colorScheme.surface,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 2048, child: Text('2K (2048)')),
                        DropdownMenuItem(value: 4096, child: Text('4K (4096)')),
                        DropdownMenuItem(value: 8192, child: Text('8K (8192 · Проекты)')),
                        DropdownMenuItem(value: 16384, child: Text('16K (16384 · Q4/Q8 KV)')),
                        DropdownMenuItem(value: 32768, child: Text('32K (32768 · Макс)')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          notifier.updateModelConfig(
                            model.id,
                            contextSize: val,
                          );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'Макс. длина ответа: ${model.maxOutputTokens} tok',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    DropdownButton<int>(
                      value: const [1024, 2048, 4096, 8192]
                              .contains(model.maxOutputTokens)
                          ? model.maxOutputTokens
                          : 2048,
                      isDense: true,
                      dropdownColor: Theme.of(context).colorScheme.surface,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 1024, child: Text('1K (Быстро)')),
                        DropdownMenuItem(value: 2048, child: Text('2K (Стандарт)')),
                        DropdownMenuItem(value: 4096, child: Text('4K (Многофайловый код)')),
                        DropdownMenuItem(value: 8192, child: Text('8K (Большие проекты)')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          notifier.updateModelConfig(
                            model.id,
                            maxOutputTokens: val,
                          );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'Сжатие KV-кэша:',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    DropdownButton<String>(
                      value: const ['q8_0', 'q4_0', 'f16']
                              .contains(model.kvCacheType)
                          ? model.kvCacheType
                          : 'q8_0',
                      isDense: true,
                      dropdownColor: Theme.of(context).colorScheme.surface,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(
                          value: 'q8_0',
                          child: Text('Q8_0 (2× меньше ОЗУ)'),
                        ),
                        DropdownMenuItem(
                          value: 'q4_0',
                          child: Text('Q4_0 (4× меньше · 16K–32K)'),
                        ),
                        DropdownMenuItem(
                          value: 'f16',
                          child: Text('F16 (Макс. точность)'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          notifier.updateModelConfig(
                            model.id,
                            kvCacheType: val,
                          );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'Потоки CPU: ${model.threads}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    DropdownButton<int>(
                      value: const [2, 4, 6, 8].contains(model.threads)
                          ? model.threads
                          : 4,
                      isDense: true,
                      dropdownColor: Theme.of(context).colorScheme.surface,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 2, child: Text('2 потока')),
                        DropdownMenuItem(value: 4, child: Text('4 потока (рек.)')),
                        DropdownMenuItem(value: 6, child: Text('6 потоков')),
                        DropdownMenuItem(value: 8, child: Text('8 потоков')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          notifier.updateModelConfig(
                            model.id,
                            threads: val,
                          );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'GPU Layers: ${model.gpuLayers}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    DropdownButton<int>(
                      value: const [0, 8, 16, 24, 32, 99]
                              .contains(model.gpuLayers)
                          ? model.gpuLayers
                          : 0,
                      isDense: true,
                      dropdownColor: Theme.of(context).colorScheme.surface,
                      underline: const SizedBox.shrink(),
                      items: [
                        DropdownMenuItem(value: 0, child: Text(AppLocalizations.of(context)!.scrCpu0aa1cde)),
                        DropdownMenuItem(value: 8, child: Text(AppLocalizations.of(context)!.scr8Layers4c8ecb)),
                        DropdownMenuItem(value: 16, child: Text(AppLocalizations.of(context)!.scr16Layers09879c)),
                        DropdownMenuItem(value: 24, child: Text(AppLocalizations.of(context)!.scr24Layers3619b2)),
                        DropdownMenuItem(value: 32, child: Text(AppLocalizations.of(context)!.scr32Layers81c43f)),
                        const DropdownMenuItem(value: 99, child: Text('99 (Auto Max / Metal)')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          notifier.updateModelConfig(
                            model.id,
                            gpuLayers: val,
                          );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                SwitchListTile.adaptive(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Гибридная память mmap (ОЗУ + Накопитель)',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Подгружает слои большой модели с SSD/UFS по требованию без OOM',
                    style: TextStyle(fontSize: 10, color: tokens.textSecondary),
                  ),
                  value: model.useMmap,
                  onChanged: (v) =>
                      notifier.updateModelConfig(model.id, useMmap: v),
                ),
                SwitchListTile.adaptive(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'FlashAttention (экономия ОЗУ на длинном контексте)',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                  value: model.flashAttention,
                  onChanged: (v) =>
                      notifier.updateModelConfig(model.id, flashAttention: v),
                ),
                SwitchListTile.adaptive(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'MoE CPU Offload (для гигантских MoE-моделей)',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Выносит неактивных экспертов в ОЗУ/диск (Qwen3-30B-A3B и др.)',
                    style: TextStyle(fontSize: 10, color: tokens.textSecondary),
                  ),
                  value: model.cpuMoe,
                  onChanged: (v) =>
                      notifier.updateModelConfig(model.id, cpuMoe: v),
                ),
                // Speculative Decoding (draft model picker)
                () {
                  final draftCandidates = state.models
                      .where(
                        (m) =>
                            m.id != model.id &&
                            !m.isLiteRtLm &&
                            m.type != LocalModelType.imageModel &&
                            m.filePath.toLowerCase().endsWith('.gguf') &&
                            m.isDownloaded,
                      )
                      .toList();
                  final selectedDraft =
                      (model.draftModelPath != null &&
                              draftCandidates.any(
                                (m) =>
                                    m.effectiveFilePath == model.draftModelPath,
                              ))
                          ? model.draftModelPath!
                          : '';
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Draft-модель (Speculative Decoding)',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Flexible(
                            child: DropdownButton<String>(
                              value: selectedDraft,
                              isDense: true,
                              isExpanded: true,
                              underline: const SizedBox.shrink(),
                              style: TextStyle(
                                fontSize: 11,
                                color: tokens.textSecondary,
                              ),
                              dropdownColor:
                                  Theme.of(context).colorScheme.surface,
                              items: [
                                const DropdownMenuItem<String>(
                                  value: '',
                                  child: Text('Отключено'),
                                ),
                                for (final d in draftCandidates)
                                  DropdownMenuItem<String>(
                                    value: d.effectiveFilePath,
                                    child: Text(
                                      d.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (val) {
                                if (val == null || val.isEmpty) {
                                  notifier.updateModelConfig(
                                    model.id,
                                    clearDraftModel: true,
                                  );
                                } else {
                                  notifier.updateModelConfig(
                                    model.id,
                                    draftModelPath: val,
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      if (selectedDraft.isNotEmpty) ...[
                        Row(
                          children: [
                            Text(
                              'Черновых токенов: ${model.draftTokens}',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: tokens.textSecondary,
                              ),
                            ),
                            Expanded(
                              child: Slider(
                                value: model.draftTokens.clamp(1, 8).toDouble(),
                                min: 1,
                                max: 8,
                                divisions: 7,
                                onChanged: (v) {
                                  notifier.updateModelConfig(
                                    model.id,
                                    draftTokens: v.round(),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ] else
                        Text(
                          draftCandidates.isEmpty
                              ? 'Скачайте маленькую GGUF того же семейства (напр. Qwen2.5-0.5B для 3B/7B)'
                              : 'Ускоряет генерацию без потери качества (совпадающий словарь)',
                          style: TextStyle(
                            fontSize: 10,
                            color: tokens.textSecondary,
                          ),
                        ),
                    ],
                  );
                }(),
              ],

              // Image Generation Specific Settings
              if (model.type == LocalModelType.imageModel) ...[
                Row(
                  children: [
                    Text(
                      'Diffusion Steps: ${model.steps}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    DropdownButton<int>(
                      value: model.steps,
                      isDense: true,
                      dropdownColor: Theme.of(context).colorScheme.surface,
                      underline: const SizedBox.shrink(),
                      items: [
                        DropdownMenuItem(value: 10, child: Text(AppLocalizations.of(context)!.scr10Fast09026f)),
                        DropdownMenuItem(value: 20, child: Text(AppLocalizations.of(context)!.scr20Balancedb48e84)),
                        DropdownMenuItem(value: 30, child: Text(AppLocalizations.of(context)!.scr30High257fd3)),
                        DropdownMenuItem(value: 50, child: Text(AppLocalizations.of(context)!.scr50Ultra377fcc)),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          notifier.updateImageParams(
                            model.id,
                            steps: val,
                          );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'Aspect Ratio:',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    DropdownButton<String>(
                      value: model.aspectRatio,
                      isDense: true,
                      dropdownColor: Theme.of(context).colorScheme.surface,
                      underline: const SizedBox.shrink(),
                      items: [
                        DropdownMenuItem(value: '1:1', child: Text(AppLocalizations.of(context)!.scr11Squarefb20a9)),
                        DropdownMenuItem(value: '16:9', child: Text(AppLocalizations.of(context)!.scr169Landscapecbee15)),
                        DropdownMenuItem(value: '9:16', child: Text(AppLocalizations.of(context)!.scr916Portrait9942b6)),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          notifier.updateImageParams(
                            model.id,
                            aspectRatio: val,
                          );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'Sampler: ${model.sampler}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    DropdownButton<String>(
                      value: model.sampler,
                      isDense: true,
                      dropdownColor: Theme.of(context).colorScheme.surface,
                      underline: const SizedBox.shrink(),
                      items: [
                        DropdownMenuItem(value: 'Euler A', child: Text(AppLocalizations.of(context)!.scrEulerA1c4180)),
                        DropdownMenuItem(value: 'DPM++ 2M', child: Text(AppLocalizations.of(context)!.scrDpm2m9fb4d2)),
                        DropdownMenuItem(value: 'DDIM', child: Text('DDIM')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          notifier.updateImageParams(
                            model.id,
                            sampler: val,
                          );
                        }
                      },
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 8),

              // Delete Model Button
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  icon: Icon(AppIcons.trash,
                      size: 13, color: Colors.redAccent),
                  label: const Text(
                    'Удалить из списка',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.redAccent,
                    ),
                  ),
                  onPressed: () {
                    notifier.deleteModel(model.id);
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTag(
    String text,
    dynamic tokens, {
    Color? color,
    Color? bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: bgColor ?? tokens.glassBorder.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          color: color ?? tokens.textSecondary,
        ),
      ),
    );
  }
}

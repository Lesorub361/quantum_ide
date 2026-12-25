import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/app/theme/glass_tokens.dart';
import 'package:quantum_ide/features/local_models/data/local_cluster_service.dart';
import 'package:quantum_ide/features/local_models/data/local_model_engine.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';
import 'package:quantum_ide/features/local_models/data/local_model_store.dart';
import 'package:quantum_ide/features/local_models/ui/ai_cluster_screen.dart';
import 'package:quantum_ide/shared/widgets/app_icons.dart';
import 'package:quantum_ide/shared/widgets/glass_card.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

class LocalModelsScreen extends ConsumerStatefulWidget {
  const LocalModelsScreen({super.key});

  @override
  ConsumerState<LocalModelsScreen> createState() => _LocalModelsScreenState();
}

class _LocalModelsScreenState extends ConsumerState<LocalModelsScreen> {
  String? _expandedModelId;
  int _selectedFilterIndex = 0; // 0: All, 1: Chat, 2: Image
  bool _rustServerRunning = false;
  int _rustServerPort = 8089;
  String _rustServerUrl = '';
  bool _rustServerBusy = false;

  @override
  void initState() {
    super.initState();
    final st = LocalLlamaNativeService.instance.getLiveStatusSync();
    if (st != null && st.ok) {
      _rustServerRunning = st.serverRunning;
      _rustServerPort = st.serverPort > 0 ? st.serverPort : 8089;
      _rustServerUrl = st.serverRunning && st.serverPort > 0
          ? 'http://127.0.0.1:${st.serverPort}/v1'
          : '';
    }
  }

  Future<void> _toggleRustLocalServer() async {
    if (_rustServerBusy) return;
    setState(() => _rustServerBusy = true);
    try {
      final action = _rustServerRunning ? 'stop' : 'start';
      final res = await LocalLlamaNativeService.instance.controlLocalServer(
        action: action,
        port: _rustServerPort,
      );
      if (!mounted) return;
      if (res != null && res.ok) {
        setState(() {
          _rustServerRunning = res.running;
          _rustServerPort = res.port > 0 ? res.port : 8089;
          _rustServerUrl = res.baseUrl;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res.running
                  ? '⚡ Rust OpenAI-сервер запущен: ${res.baseUrl}'
                  : '⏹️ Встроенный Rust OpenAI-сервер остановлен',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('⚠️ ${res?.error ?? 'Rust LLM-движок недоступен'}'),
            backgroundColor: Colors.redAccent.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _rustServerBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final state = ref.watch(localModelStoreProvider);
    final notifier = ref.read(localModelStoreProvider.notifier);

    final liveLoadedId = LocalLlamaNativeService.instance.loadedModelId;
    final liveLoadedModel = liveLoadedId != null
        ? state.models.where((m) => m.id == liveLoadedId).firstOrNull
        : null;
    final totalRamGb = state.totalDeviceRamGb;
    final allocatedRamGb = (state.totalAllocatedRamMb > 0
            ? state.totalAllocatedRamMb
            : (liveLoadedModel?.ramUsageMb ?? 0.0)) /
        1024.0;
    final ramUsagePercent = (allocatedRamGb / totalRamGb).clamp(0.0, 1.0);

    final clusterAndVisionModels = state.models
        .where((m) =>
            m.type == LocalModelType.visionGguf ||
            (m.isClusterModel && m.type != LocalModelType.imageModel))
        .toList();
    final uncensoredModels = state.models
        .where((m) => m.isUncensored && !m.isClusterModel)
        .toList();
    final standardChatModels = state.models
        .where((m) =>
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
          'Local & Offline Models',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.plus, size: 20),
            tooltip: AppLocalizations.of(context)!.scrImportGgufModel49311e,
            onPressed: () async {
              HapticFeedback.lightImpact();
              final imported = await notifier.importModelFromFile();
              if (imported != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Imported "${imported.name}" successfully!'),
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
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(AppIcons.cpu, size: 18, color: tokens.accent),
                    const SizedBox(width: 8),
                    Text(
                      'DEVICE RAM ALLOCATION',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${allocatedRamGb.toStringAsFixed(2)} / ${totalRamGb.toStringAsFixed(1)} GB',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: tokens.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: ramUsagePercent,
                    minHeight: 8,
                    backgroundColor: tokens.glassBorder,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      ramUsagePercent > 0.85
                          ? Colors.orangeAccent
                          : tokens.accent,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  state.models.any((m) => m.isLoadedInRam)
                      ? '⚡ Active models are loaded into RAM for zero-latency, 100% private execution.'
                      : '⚪ No models currently loaded in RAM. Tap "Load into RAM" on any model below.',
                  style: TextStyle(
                    fontSize: 11,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 1B. Embedded Quantum Rust LLM Engine & Zero-Ollama OpenAI Server Card
          Builder(
            builder: (context) {
              final native = LocalLlamaNativeService.instance;
              final engineOk = native.isSupported;
              final loadedName = native.loadedModelName;
              final loadedCtx = native.loadedContextSize;
              final loadedKv = native.loadedKvCacheType.toUpperCase();
              return GlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(AppIcons.zap, size: 17, color: const Color(0xFFF59E0B)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '⚡ RUST AI-ДВИЖОК (QUANTUM_LLM · БЕЗ OLLAMA)',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.6,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: engineOk
                                ? const Color(0xFF10B981).withValues(alpha: 0.18)
                                : tokens.glassBorder,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            engineOk ? 'RUST NATIVE' : 'UNAVAILABLE',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              color: engineOk
                                  ? const Color(0xFF10B981)
                                  : tokens.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      loadedName != null
                          ? 'Активна: $loadedName · ${loadedCtx >= 1024 ? '${(loadedCtx / 1024).toStringAsFixed(0)}K' : '$loadedCtx'} ctx · KV $loadedKv${native.loadedUseMmap ? ' · mmap (ОЗУ+Диск)' : ''}${native.loadedFlashAttention ? ' · FlashAttn' : ''}'
                          : 'Встроенный Rust-движок запускает GGUF-модели напрямую без Ollama: гибридная память mmap (ОЗУ + накопитель), сжатие KV-кэша Q8_0/Q4_0, контекст до 32K и ответы до 8K токенов для больших проектов.',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: tokens.textSecondary,
                      ),
                    ),
                    if (_rustServerRunning && _rustServerUrl.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFF10B981).withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              AppIcons.globe,
                              size: 13,
                              color: Color(0xFF10B981),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'OpenAI API: $_rustServerUrl',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF10B981),
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Clipboard.setData(
                                  ClipboardData(text: _rustServerUrl),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('URL скопирован'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              },
                              child: const Icon(
                                AppIcons.copy,
                                size: 13,
                                color: Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        icon: _rustServerBusy
                            ? const SizedBox(
                                width: 13,
                                height: 13,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(
                                _rustServerRunning
                                    ? AppIcons.stop
                                    : AppIcons.play,
                                size: 14,
                              ),
                        label: Text(
                          _rustServerRunning
                              ? 'Остановить встроенный OpenAI-сервер (:$_rustServerPort)'
                              : 'Запустить встроенный OpenAI-сервер (:$_rustServerPort · без Ollama)',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: engineOk && !_rustServerBusy
                            ? _toggleRustLocalServer
                            : null,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),

          // 1C. Multi-threaded parallel model download selector
          GlassCard(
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

          // 2. Multi-Phone AI Cluster & Linux Server Card
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(AppIcons.globe, size: 17, color: tokens.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'AI-КЛАСТЕР (МУЛЬТИ-ТЕЛЕФОН / LINUX)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.7,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: (clusterState.masterServerRunning ||
                                clusterState.rpcWorkerRunning)
                            ? Colors.greenAccent.withValues(alpha: 0.18)
                            : tokens.glassBorder,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        clusterState.masterServerRunning
                            ? 'ONLINE'
                            : (clusterState.rpcWorkerRunning
                                ? 'RPC WORKER'
                                : 'RPC'),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: (clusterState.masterServerRunning ||
                                  clusterState.rpcWorkerRunning)
                              ? Colors.greenAccent
                              : tokens.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Запускай тяжёлые 7B / 14B / 32B и Vision-модели на Linux или распредели их веса по Wi-Fi между всеми своими телефонами (llama.cpp RPC).',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    icon: const Icon(AppIcons.cpu, size: 15),
                    label: const Text(
                      'Открыть AI-Кластер и Локальный сервер',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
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
          ),
          const SizedBox(height: 12),

          // 3. Import Button
          OutlinedButton.icon(
            icon: Icon(AppIcons.upload, size: 16, color: tokens.accent),
            label: const Text(
              'Import .GGUF / Model from Storage',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: tokens.glassColor,
              foregroundColor: Theme.of(context).colorScheme.onSurface,
              side: BorderSide(
                color: tokens.accent.withValues(alpha: 0.4),
                width: 0.8,
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(tokens.radiusSm),
              ),
            ),
            onPressed: () async {
              HapticFeedback.lightImpact();
              final imported = await notifier.importModelFromFile();
              if (imported != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Imported "${imported.name}" successfully!'),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 16),

          // 3. Category Filter Tabs (All / Uncensored / Standard Chat / Image Models)
          Container(
            decoration: BoxDecoration(
              color: tokens.glassColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.glassBorder, width: 0.8),
            ),
            padding: const EdgeInsets.all(4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterTab(
                    index: 0,
                    label: 'All (${state.models.length})',
                    icon: AppIcons.layers,
                    tokens: tokens,
                  ),
                  const SizedBox(width: 4),
                  _buildFilterTab(
                    index: 4,
                    label: '🌐 Vision & Big (${clusterAndVisionModels.length})',
                    icon: AppIcons.globe,
                    tokens: tokens,
                  ),
                  const SizedBox(width: 4),
                  _buildFilterTab(
                    index: 2,
                    label: '💻 Coding (${standardChatModels.length})',
                    icon: AppIcons.code,
                    tokens: tokens,
                  ),
                  const SizedBox(width: 4),
                  _buildFilterTab(
                    index: 1,
                    label: '🔥 Uncensored (${uncensoredModels.length})',
                    icon: AppIcons.zap,
                    tokens: tokens,
                  ),
                  const SizedBox(width: 4),
                  _buildFilterTab(
                    index: 3,
                    label: '🎨 Image (${imageModels.length})',
                    icon: AppIcons.image,
                    tokens: tokens,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 4A. 🌐 Vision & Big Cluster Models Section (7B–32B / VL)
          if (_selectedFilterIndex == 0 || _selectedFilterIndex == 4) ...[
            _buildSectionHeader(
              title: '🌐 BIG CODING, VISION & CLUSTER (${clusterAndVisionModels.length})',
              subtitle: '7B / 14B / 32B coding & Qwen2.5-VL Vision models for Linux or multi-phone RPC cluster.',
              icon: AppIcons.globe,
              color: const Color(0xFF38BDF8),
              tokens: tokens,
            ),
            ...clusterAndVisionModels
                .map((m) => _buildModelCard(m, tokens, state, notifier)),
            const SizedBox(height: 14),
          ],

          // 4B. 🔥 Uncensored Models Section
          if (_selectedFilterIndex == 0 || _selectedFilterIndex == 1) ...[
            _buildSectionHeader(
              title: '🔥 UNCENSORED & ABLITERATED SLMS (${uncensoredModels.length})',
              subtitle: 'Zero alignment refusals & abliterated weights for unrestricted edge tasks.',
              icon: AppIcons.zap,
              color: Colors.deepOrangeAccent,
              tokens: tokens,
            ),
            if (uncensoredModels.isEmpty)
              _buildEmptyCategoryCard(
                title: 'No Uncensored Models Found',
                subtitle: 'Download or import abliterated / heretic GGUFs for unrestricted local generation.',
                icon: AppIcons.zap,
                tokens: tokens,
              )
            else
              ...uncensoredModels.map((m) => _buildModelCard(m, tokens, state, notifier)),
            const SizedBox(height: 14),
          ],

          // 5. 💬 Standard Chat Models Section
          if (_selectedFilterIndex == 0 || _selectedFilterIndex == 2) ...[
            _buildSectionHeader(
              title: '💬 STANDARD CHAT & REASONING (${standardChatModels.length})',
              subtitle: 'GGUF LLM models for offline intelligence, text generation & agents.',
              icon: AppIcons.messageSquare,
              color: tokens.accent,
              tokens: tokens,
            ),
            if (standardChatModels.isEmpty)
              _buildEmptyCategoryCard(
                title: 'No Standard Chat Models Found',
                subtitle: 'Import .gguf files (e.g. Qwen, Llama, DeepSeek) to chat 100% offline.',
                icon: AppIcons.cpu,
                tokens: tokens,
              )
            else
              ...standardChatModels.map((m) => _buildModelCard(m, tokens, state, notifier)),
            const SizedBox(height: 14),
          ],

          // 6. 🎨 Image Models Section
          if (_selectedFilterIndex == 0 || _selectedFilterIndex == 3) ...[
            _buildSectionHeader(
              title: '🎨 IMAGE & DIFFUSION MODELS (${imageModels.length})',
              subtitle: 'Neural diffusion models for generating images & visual artwork.',
              icon: AppIcons.image,
              color: Colors.purpleAccent,
              tokens: tokens,
            ),
            if (imageModels.isEmpty)
              _buildEmptyCategoryCard(
                title: 'No Image Models Found',
                subtitle: 'Import .safetensors or diffusion checkpoints for on-device image generation.',
                icon: AppIcons.image,
                tokens: tokens,
              )
            else
              ...imageModels.map((m) => _buildModelCard(m, tokens, state, notifier)),
            const SizedBox(height: 14),
          ],

          const SizedBox(height: 8),

          // 6. Recommended Models Guide Card
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(AppIcons.info, size: 16, color: tokens.accent),
                    const SizedBox(width: 6),
                    Text(
                      'HOW TO DOWNLOAD GGUF MODELS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '1. Download any quantized GGUF or image model from Hugging Face:\n'
                  '   • Llama-3.2-3B-Instruct.Q4_K_M.gguf\n'
                  '   • DeepSeek-R1-Distill-Qwen-1.5B.Q4_K_M.gguf\n'
                  '   • SD-Turbo-Image-Gen.gguf (for image generation)\n'
                  '2. Tap "Import .GGUF / Model from Storage" above.\n'
                  '3. Set model role (Chat LLM or Image Gen), tap "Load into RAM", and enjoy 100% offline generation!',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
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
    return GlassCard(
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
    LocalModelStoreNotifier notifier,
  ) {
    final isExpanded = _expandedModelId == model.id;
    final isActive = state.activeModelId == model.id;
    final isDownloaded = model.isDownloaded;
    final needsMmproj = isDownloaded && model.needsMmprojDownload;
    final isDownloading = state.isDownloading(model.id);
    final downloadProgress = state.getProgress(model.id);
    final downloadStatus = state.getStatus(model.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              children: [
                Icon(
                  model.type == LocalModelType.imageModel
                      ? AppIcons.image
                      : AppIcons.cpu,
                  size: 18,
                  color: tokens.accent,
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
                          if (model.type != LocalModelType.imageModel) ...[
                            _buildTag(
                              '${model.contextSize >= 1024 ? '${model.contextSize ~/ 1024}K' : model.contextSize} ctx',
                              tokens,
                            ),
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
                    color: model.isLoadedInRam
                        ? const Color(0xFF10B981).withValues(alpha: 0.18)
                        : isDownloading
                            ? tokens.accent.withValues(alpha: 0.18)
                            : isDownloaded
                                ? const Color(0xFF10B981).withValues(alpha: 0.12)
                                : tokens.glassBorder.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: model.isLoadedInRam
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
                          color: model.isLoadedInRam || isDownloaded
                              ? const Color(0xFF10B981)
                              : isDownloading
                                  ? tokens.accent
                                  : tokens.textSecondary,
                          boxShadow: model.isLoadedInRam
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
                        model.isLoadedInRam
                            ? 'In RAM (${model.formattedRamUsage})'
                            : isDownloading
                                ? 'Downloading ${(downloadProgress * 100).toStringAsFixed(0)}%'
                                : needsMmproj
                                    ? '✓ Модель · нужен mmproj'
                                    : isDownloaded
                                        ? '✓ Downloaded'
                                        : 'Cloud Preset',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: model.isLoadedInRam || isDownloaded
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
                      'Cancel',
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
            if (!isDownloaded && !isDownloading) ...[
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
                                model.isLoadedInRam
                                    ? AppIcons.stop
                                    : AppIcons.play,
                                size: 12,
                                color: model.isLoadedInRam
                                    ? Colors.orangeAccent
                                    : tokens.accent,
                              ),
                        label: Text(
                          state.loadingModelId == model.id
                              ? 'Loading RAM…'
                              : (model.isLoadedInRam
                                  ? 'Unload from RAM'
                                  : 'Load into RAM'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: model.isLoadedInRam
                                ? Colors.orangeAccent
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: tokens.glassColor,
                          side: BorderSide(
                            color: model.isLoadedInRam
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
                                if (model.isLoadedInRam) {
                                  await notifier.unloadModelFromRam(model.id);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('ℹ️ ${model.name} unloaded from RAM.'),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                } else {
                                  await notifier.loadModelIntoRam(model.id);
                                  if (mounted) {
                                    final err = ref.read(localModelStoreProvider).errorMessage;
                                    if (err == null) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('✅ ${model.name} loaded into RAM! Ready to use.'),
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
                        isActive ? 'Active' : 'Select',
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
                    'Model Role:',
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

              // Chat Specific Settings (Rust LLM Engine: Context, Max Output, KV Cache, Hybrid mmap)
              if (model.type == LocalModelType.chatGguf ||
                  model.type == LocalModelType.visionGguf ||
                  model.type == LocalModelType.uncensoredGguf) ...[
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
                      'CPU Threads: ${model.threads}',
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
                      items: [
                        DropdownMenuItem(value: 2, child: Text(AppLocalizations.of(context)!.scr2Threadsf113dd)),
                        DropdownMenuItem(value: 4, child: Text(AppLocalizations.of(context)!.scr4Threadsa924fa)),
                        DropdownMenuItem(value: 6, child: Text(AppLocalizations.of(context)!.scr6Threadsf8fb37)),
                        DropdownMenuItem(value: 8, child: Text(AppLocalizations.of(context)!.scr8Threads5795d5)),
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
                    'Remove Model',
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

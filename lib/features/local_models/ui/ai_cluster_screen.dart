import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/core/services/package_service.dart';
import 'package:quantum_ide/core/services/system_stats_service.dart';
import 'package:quantum_ide/features/home/presentation/widgets/package_install_dialog.dart';
import 'package:quantum_ide/features/local_models/data/local_cluster_service.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';
import 'package:quantum_ide/features/local_models/data/local_model_store.dart';
import 'package:quantum_ide/features/settings/ui/local_models_screen.dart';
import 'package:quantum_ide/models/optional_package.dart';

/// Multi-Phone Distributed AI Cluster & Cross-Platform Linux/Android Server UI.
///
/// Uses `llama.cpp`'s native `rpc-server` + `llama-server --rpc ...` to pool
/// CPU, GPU (Vulkan), and RAM across multiple Android phones and Linux PCs on
/// the same Wi-Fi/USB LAN, enabling 14B / 32B / 70B Coding & Vision models
/// 100% locally.
class AiClusterScreen extends ConsumerStatefulWidget {
  const AiClusterScreen({super.key});

  @override
  ConsumerState<AiClusterScreen> createState() => _AiClusterScreenState();
}

class _AiClusterScreenState extends ConsumerState<AiClusterScreen> {
  final TextEditingController _peerIpCtrl = TextEditingController();
  final TextEditingController _peerLabelCtrl = TextEditingController();
  String? _selectedModelId;

  @override
  void dispose() {
    _peerIpCtrl.dispose();
    _peerLabelCtrl.dispose();
    super.dispose();
  }

  Future<void> _installLlamaClusterPackage(BuildContext context) async {
    final allPkgs = ref.read(packageServiceProvider);
    final pkg = allPkgs
            .where((p) => p.id == 'llama-cpp-cluster')
            .firstOrNull ??
        defaultPackages.where((p) => p.id == 'llama-cpp-cluster').firstOrNull;
    if (pkg == null) return;
    await PackageInstallDialog.show(context, pkg);
    if (mounted) {
      await ref.read(localClusterProvider.notifier).checkBinaries();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final cluster = ref.watch(localClusterProvider);
    final notifier = ref.read(localClusterProvider.notifier);
    final stats = ref.watch(systemStatsProvider);
    final localModels = ref.watch(localModelStoreProvider).models;

    final downloadedModels = localModels
        .where((m) => m.type != LocalModelType.imageModel && m.isDownloaded)
        .toList();

    final selectedModel = downloadedModels
            .where((m) => m.id == (_selectedModelId ?? cluster.masterModelId))
            .firstOrNull ??
        downloadedModels.firstOrNull;

    final activeRpcCount = cluster.activeRpcPeers.length;
    final totalDevices = 1 + activeRpcCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AI-Кластер & Локальный сервер',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Скачать GGUF / Vision модели',
            icon: const Icon(LucideIcons.download, size: 19),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LocalModelsScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Обновить статус и сеть (Rust)',
            icon: cluster.isScanning
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(LucideIcons.refresh_cw, size: 18),
            onPressed: cluster.isScanning
                ? null
                : () async {
                    await notifier.checkBinaries();
                    await notifier.scanLan();
                  },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          if (cluster.errorMessage != null &&
              cluster.errorMessage!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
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
                    LucideIcons.circle_alert,
                    size: 16,
                    color: Colors.redAccent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cluster.errorMessage!,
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
          ],

          // ── 1. Device & Cluster Engine Overview Card ──
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  cs.primary.withValues(alpha: 0.16),
                  const Color(0xFF06B6D4).withValues(alpha: 0.08),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.primary.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.network, size: 18, color: cs.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Распределённый ИИ-кластер (llama.cpp RPC)',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: (cluster.masterServerRunning ||
                                cluster.rpcWorkerRunning)
                            ? Colors.greenAccent.withValues(alpha: 0.18)
                            : cs.onSurface.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        cluster.masterServerRunning
                            ? 'MASTER ONLINE'
                            : (cluster.rpcWorkerRunning
                                ? 'WORKER ONLINE'
                                : '$totalDevices УЗЛ.'),
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: (cluster.masterServerRunning ||
                                  cluster.rpcWorkerRunning)
                              ? Colors.greenAccent
                              : cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Объединяй несколько телефонов Android и ПК Linux по Wi-Fi/USB: '
                  'веса 14B/32B/70B и Vision-моделей автоматически делятся между CPU, GPU (Vulkan) и RAM всех устройств.',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    height: 1.38,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _chip(
                      context,
                      icon: LucideIcons.wifi,
                      label:
                          'IP: ${cluster.localIp.isEmpty ? 'определяется…' : cluster.localIp}',
                    ),
                    _chip(
                      context,
                      icon: LucideIcons.memory_stick,
                      label:
                          'Свободно: ${stats.deviceRamAvailableGB.toStringAsFixed(1)} / ${stats.ramTotalGB.toStringAsFixed(1)} GB',
                    ),
                    _chip(
                      context,
                      icon: LucideIcons.cpu,
                      label: '${stats.cpuCores} ядер · ${stats.gpuName}',
                    ),
                    _chip(
                      context,
                      icon: cluster.llamaServerInstalled
                          ? LucideIcons.circle_check
                          : LucideIcons.circle_x,
                      label: cluster.llamaServerInstalled &&
                              cluster.rpcServerInstalled
                          ? 'llama-server + rpc-server OK'
                          : 'Движок не установлен',
                      color: cluster.llamaServerInstalled &&
                              cluster.rpcServerInstalled
                          ? Colors.greenAccent
                          : Colors.amberAccent,
                    ),
                  ],
                ),
                if (!kIsWeb &&
                    (!cluster.llamaServerInstalled ||
                        !cluster.rpcServerInstalled)) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _installLlamaClusterPackage(context),
                      icon: const Icon(LucideIcons.download, size: 16),
                      label: const Text(
                        'Установить llama.cpp + RPC-кластер (1 клик)',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── 2. Worker Node Role (Phone Donor) ──
          _sectionCard(
            context,
            icon: LucideIcons.smartphone,
            iconColor: Colors.tealAccent,
            title: 'Режим 1 · Телефон-донор (RPC Worker)',
            subtitle:
                'Запусти на дополнительных телефонах — они отдадут свои CPU, GPU и RAM главному устройству по порту :${cluster.rpcPort}.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (cluster.localIp.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: cs.onSurface.withValues(alpha: 0.045),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Адрес этого узла: ${cluster.localIp}:${cluster.rpcPort}',
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 11.5,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Копировать адрес RPC',
                          icon: const Icon(LucideIcons.copy, size: 14),
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(
                                text: '${cluster.localIp}:${cluster.rpcPort}',
                              ),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Адрес RPC-узла скопирован'),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: cluster.rpcWorkerRunning
                      ? FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => notifier.stopRpcWorker(),
                          icon: const Icon(LucideIcons.square, size: 15),
                          label: const Text('Остановить RPC-узел'),
                        )
                      : FilledButton.tonalIcon(
                          onPressed: kIsWeb
                              ? null
                              : () => notifier.startRpcWorker(),
                          icon: const Icon(LucideIcons.play, size: 15),
                          label: Text(
                            'Запустить RPC-узел на этом устройстве (:${cluster.rpcPort})',
                          ),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── 3. Discovered & Manual Cluster Peers (Rust Parallel LAN Scanner) ──
          _sectionCard(
            context,
            icon: LucideIcons.wifi,
            iconColor: Colors.cyanAccent,
            title: 'Устройства в сети Wi-Fi / USB (${cluster.nodes.length})',
            subtitle: cluster.lastScanElapsedMs > 0
                ? 'Нативный Rust-сканер просканировал подсеть ${cluster.subnetPrefix}.0/24 за ${cluster.lastScanElapsedMs} мс.'
                : 'Нажмите «Сканировать Wi-Fi», чтобы автоматически найти телефоны с запущенным RPC-узлом.',
            trailing: TextButton.icon(
              onPressed: cluster.isScanning ? null : () => notifier.scanLan(),
              icon: const Icon(LucideIcons.search, size: 14),
              label: Text(cluster.isScanning ? 'Поиск…' : 'Сканировать'),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (cluster.nodes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      'Узлы RPC пока не обнаружены. Запустите «RPC-узел» на других телефонах в той же Wi-Fi сети или добавьте IP вручную ниже.',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  for (final node in cluster.nodes)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: cs.onSurface.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: (node.rpcOpen || node.llamaHealthy)
                              ? Colors.greenAccent.withValues(alpha: 0.35)
                              : cs.outlineVariant.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          Checkbox(
                            visualDensity: VisualDensity.compact,
                            value: node.enabled,
                            onChanged: node.isSelf
                                ? null
                                : (v) => notifier.togglePeerEnabled(
                                      node.ip,
                                      v ?? false,
                                    ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  node.label.isNotEmpty
                                      ? '${node.label} (${node.ip})'
                                      : node.ip,
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: cs.onSurface,
                                  ),
                                ),
                                Text(
                                  [
                                    if (node.rpcOpen)
                                      'RPC :${node.rpcPort} активен',
                                    if (node.llamaHealthy)
                                      'llama-server :${node.llamaPort} OK',
                                    if (!node.rpcOpen && !node.llamaHealthy)
                                      'Ожидание подключения :${node.rpcPort}',
                                    if (node.latencyMs > 0)
                                      '${node.latencyMs} мс',
                                  ].join(' · '),
                                  style: GoogleFonts.inter(
                                    fontSize: 10.5,
                                    color: node.rpcOpen || node.llamaHealthy
                                        ? Colors.greenAccent
                                        : cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (node.isManual)
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                LucideIcons.trash_2,
                                size: 14,
                                color: Colors.redAccent,
                              ),
                              onPressed: () => notifier.removePeer(node.ip),
                            ),
                        ],
                      ),
                    ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _peerIpCtrl,
                        style: GoogleFonts.jetBrainsMono(fontSize: 12),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'IP телефона (напр. 192.168.1.42)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _peerLabelCtrl,
                        style: GoogleFonts.inter(fontSize: 12),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'Имя (Redmi)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filledTonal(
                      tooltip: 'Добавить устройство',
                      icon: const Icon(LucideIcons.plus, size: 16),
                      onPressed: () async {
                        final ip = _peerIpCtrl.text.trim();
                        if (ip.isEmpty) return;
                        await notifier.addManualPeer(
                          ip,
                          label: _peerLabelCtrl.text.trim(),
                        );
                        _peerIpCtrl.clear();
                        _peerLabelCtrl.clear();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── 4. Master Node Launcher (Single Linux/Android OR Distributed Cluster) ──
          _sectionCard(
            context,
            icon: LucideIcons.rocket,
            iconColor: const Color(0xFFA78BFA),
            title: 'Режим 2 · Главный узел (Master / Локальный сервер)',
            subtitle: activeRpcCount > 0
                ? 'Распределит слои модели на это устройство + $activeRpcCount RPC-телефон(а) и подключится прямо в Roxum AI!'
                : 'Запустит локальный OpenAI-сервер llama-server (${!kIsWeb && Platform.isAndroid ? 'Android' : 'Linux/Desktop'}) с поддержкой Coding, Tools и Vision.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (downloadedModels.isEmpty) ...[
                  Text(
                    'Нет скачанных GGUF-моделей. Скачайте Qwen2.5-Coder (7B/14B/32B) или Qwen2.5-VL (Vision) на экране локальных моделей.',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const LocalModelsScreen(),
                        ),
                      );
                    },
                    icon: const Icon(LucideIcons.download, size: 15),
                    label: const Text('Открыть каталог GGUF / Vision моделей'),
                  ),
                ] else ...[
                  DropdownButtonFormField<String>(
                    initialValue: selectedModel?.id,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Модель GGUF для кластера / сервера',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    items: [
                      for (final m in downloadedModels)
                        DropdownMenuItem<String>(
                          value: m.id,
                          child: Text(
                            '${m.isVision ? '👁️ ' : '💻 '}${m.name} (${m.formattedSize})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => _selectedModelId = v),
                  ),
                  if (selectedModel != null && selectedModel.isVision) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          selectedModel.effectiveMmprojPath != null
                              ? LucideIcons.eye
                              : LucideIcons.triangle_alert,
                          size: 13,
                          color: selectedModel.effectiveMmprojPath != null
                              ? Colors.greenAccent
                              : Colors.amberAccent,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            selectedModel.effectiveMmprojPath != null
                                ? 'Vision mmproj найден — модель сможет видеть скриншоты и UI!'
                                : 'Vision mmproj ещё не скачан (докачайте модель в каталоге).',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: selectedModel.effectiveMmprojPath != null
                                  ? Colors.greenAccent
                                  : Colors.amberAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        'Контекст:',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 8),
                      for (final ctx in const [2048, 4096, 8192, 16384])
                        Padding(
                          padding: const EdgeInsets.only(right: 5),
                          child: ChoiceChip(
                            label: Text(
                              '${ctx ~/ 1024}K',
                              style: const TextStyle(fontSize: 11),
                            ),
                            selected: cluster.contextSize == ctx,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => notifier.setContextSize(ctx),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'GPU offload (Vulkan / OpenCL): ${cluster.gpuLayers > 0 ? 'Вкл (-ngl ${cluster.gpuLayers})' : 'Только CPU'}',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Switch(
                        value: cluster.gpuLayers > 0,
                        onChanged: (v) => notifier.setGpuLayers(v ? 99 : 0),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: cluster.masterServerRunning ||
                            cluster.masterServerStarting
                        ? FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => notifier.stopClusterMaster(),
                            icon: cluster.masterServerStarting
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(LucideIcons.square, size: 15),
                            label: Text(
                              cluster.masterServerStarting
                                  ? 'Загрузка весов на кластер… (Отменить)'
                                  : 'Остановить кластер (${cluster.masterModelName ?? ''})',
                            ),
                          )
                        : FilledButton.icon(
                            onPressed: selectedModel == null
                                ? null
                                : () => notifier.startClusterMaster(
                                      selectedModel,
                                    ),
                            icon: const Icon(LucideIcons.rocket, size: 15),
                            label: Text(
                              activeRpcCount > 0
                                  ? 'Запустить на кластере (1 + $activeRpcCount устройств)'
                                  : 'Запустить локальный llama-server',
                            ),
                          ),
                  ),
                  if (cluster.masterServerRunning) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.greenAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.greenAccent.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            LucideIcons.circle_check,
                            size: 15,
                            color: Colors.greenAccent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Кластер активен и автоматически появился в выборе модели чата Roxum AI (провайдер «AI Cluster (LAN)»)!',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                color: Colors.greenAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),

          // ── 5. Live Cluster Console Logs ──
          if (cluster.logs.isNotEmpty) ...[
            const SizedBox(height: 14),
            _sectionCard(
              context,
              icon: LucideIcons.terminal,
              iconColor: Colors.amberAccent,
              title: 'Лог кластера (${cluster.logs.length})',
              subtitle: 'Живой вывод rpc-server / llama-server',
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 200),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SingleChildScrollView(
                  reverse: true,
                  child: SelectableText(
                    cluster.logs.join('\n'),
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 10.5,
                      height: 1.35,
                      color: const Color(0xFFCBD5E1),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(
    BuildContext context, {
    required IconData icon,
    required String label,
    Color? color,
  }) {
    final cs = Theme.of(context).colorScheme;
    final fg = color ?? cs.onSurface.withValues(alpha: 0.85);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: cs.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.jetBrainsMono(
              fontSize: 10.5,
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    Widget? trailing,
    required Widget child,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 15, color: iconColor),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: cs.onSurface,
                  ),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              height: 1.35,
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

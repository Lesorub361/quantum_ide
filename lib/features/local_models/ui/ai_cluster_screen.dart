import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:quantum_ide/core/services/package_service.dart';
import 'package:quantum_ide/core/services/system_stats_service.dart';
import 'package:quantum_ide/features/home/presentation/widgets/package_install_dialog.dart';
import 'package:quantum_ide/features/local_models/data/local_cluster_service.dart';
import 'package:quantum_ide/features/local_models/data/local_model_engine.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';
import 'package:quantum_ide/features/local_models/data/local_model_store.dart';
import 'package:quantum_ide/features/local_models/data/local_openai_server.dart';
import 'package:quantum_ide/features/settings/ui/local_models_screen.dart';
import 'package:quantum_ide/models/optional_package.dart';

/// Multi-Phone Distributed AI Cluster & Local OpenAI Server UI.
///
/// Supports:
/// - **Native Android/iOS Phone Cluster** (powered by PrivateLM's
///   `llama_flutter_android` plugin with Vulkan GPU, `mtmd` Vision, `GGML_RPC`,
///   NSD auto-discovery, QR pairing & `:cluster` worker service — zero PRoot!).
/// - **Standalone Desktop / Linux / PRoot `llama-server` + `rpc-server`**.
/// - **Pure-Dart OpenAI-compatible HTTP server** (`:8089`).
class AiClusterScreen extends ConsumerStatefulWidget {
  const AiClusterScreen({super.key});

  @override
  ConsumerState<AiClusterScreen> createState() => _AiClusterScreenState();
}

class _AiClusterScreenState extends ConsumerState<AiClusterScreen> {
  final TextEditingController _peerIpCtrl = TextEditingController();
  final TextEditingController _peerLabelCtrl = TextEditingController();
  String? _selectedModelId;
  bool _serverBusy = false;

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

  Future<void> _toggleLocalApiServer({required bool lanMode}) async {
    if (_serverBusy) return;
    setState(() => _serverBusy = true);
    try {
      final server = LocalOpenAiServer.instance;
      final res = server.isRunning
          ? await server.stop()
          : await server.start(port: server.port, bindAll: lanMode);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.ok
                ? (res.running
                    ? '⚡ OpenAI-сервер запущен: ${res.baseUrl}'
                    : '⏹️ OpenAI-сервер остановлен')
                : '⚠️ ${res.error ?? 'Ошибка сервера'}',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } finally {
      if (mounted) setState(() => _serverBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final cluster = ref.watch(localClusterProvider);
    final notifier = ref.read(localClusterProvider.notifier);
    final stats = ref.watch(systemStatsProvider);
    final modelStore = ref.watch(localModelStoreProvider);
    final localModels = modelStore.models;
    final nativeSupported = LocalClusterNotifier.nativeClusterSupported;
    final apiServer = LocalOpenAiServer.instance;

    final downloadedModels = localModels
        .where(
          (m) =>
              m.type != LocalModelType.imageModel &&
              !m.isLiteRtLm &&
              !m.isBuiltInAi &&
              m.isDownloaded,
        )
        .toList();

    final selectedModel = downloadedModels
            .where((m) => m.id == (_selectedModelId ?? cluster.masterModelId))
            .firstOrNull ??
        downloadedModels.firstOrNull;

    final activeRpcCount = cluster.activeRpcPeers.length;
    final totalDevices = 1 + activeRpcCount;
    final anyOnline = cluster.masterServerRunning ||
        cluster.nativeWorkerRunning ||
        apiServer.isRunning ||
        cluster.rpcWorkerRunning;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AI-Кластер & Локальный сервер',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Скачать GGUF / Vision / LiteRT модели',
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
            tooltip: 'Обновить статус и сеть (NSD + Rust LAN)',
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
                    await notifier.refreshNativeWorkerStatus();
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

          // ── 1. Overview Card ──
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
                        color: anyOnline
                            ? Colors.greenAccent.withValues(alpha: 0.18)
                            : cs.onSurface.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        cluster.nativeWorkerRunning
                            ? 'WORKER :cluster'
                            : (cluster.masterServerRunning
                                ? 'MASTER ONLINE'
                                : (cluster.nativeClusterEnabled
                                    ? 'RPC $totalDevices УЗЛ.'
                                    : '$totalDevices УЗЛ.')),
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: anyOnline
                              ? Colors.greenAccent
                              : cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Объединяй несколько телефонов (Android / iOS / PrivateLM) и ПК Linux по Wi-Fi: '
                  'слои больших GGUF-моделей (7B / 14B / 32B) автоматически распределяются по свободной ОЗУ, начиная с самого быстрого устройства.',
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
                      label: cluster.localFreeRamMb > 0
                          ? 'Свободно: ${(cluster.localFreeRamMb / 1024).toStringAsFixed(1)} GB'
                          : 'Свободно: ${stats.deviceRamAvailableGB.toStringAsFixed(1)} / ${stats.ramTotalGB.toStringAsFixed(1)} GB',
                    ),
                    _chip(
                      context,
                      icon: LucideIcons.cpu,
                      label: cluster.localBandwidthGbps != null &&
                              cluster.localBandwidthGbps! > 0
                          ? '${stats.cpuCores} ядер · ${cluster.localBandwidthGbps!.toStringAsFixed(1)} GB/s'
                          : '${stats.cpuCores} ядер · ${stats.gpuName}',
                    ),
                    _chip(
                      context,
                      icon: nativeSupported
                          ? LucideIcons.circle_check
                          : (cluster.llamaServerInstalled
                              ? LucideIcons.circle_check
                              : LucideIcons.circle_x),
                      label: nativeSupported
                          ? 'Vulkan + RPC встроен (без PRoot)'
                          : (cluster.llamaServerInstalled &&
                                  cluster.rpcServerInstalled
                              ? 'llama-server + rpc-server OK'
                              : 'Нужен llama-server'),
                      color: nativeSupported ||
                              (cluster.llamaServerInstalled &&
                                  cluster.rpcServerInstalled)
                          ? Colors.greenAccent
                          : Colors.amberAccent,
                    ),
                  ],
                ),
                if (cluster.nativeSplitSummary != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.greenAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.greenAccent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      '📊 Распределение слоёв: ${cluster.nativeSplitSummary}',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.greenAccent,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── 2. Native Mobile Cluster Controls (Android / iOS, Zero PRoot) ──
          if (nativeSupported) ...[
            _sectionCard(
              context,
              icon: LucideIcons.smartphone,
              iconColor: Colors.tealAccent,
              title: 'Встроенный мобильный кластер (без PRoot)',
              subtitle:
                  'Совместим с другими телефонами Quantum IDE и PrivateLM по протоколу llama.cpp GGML_RPC.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile.adaptive(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Режим Master: распределять большие GGUF',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'При загрузке модели слои автоматически распределятся по выбранным воркерам.',
                      style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant),
                    ),
                    value: cluster.nativeClusterEnabled,
                    onChanged: (v) => notifier.setNativeClusterEnabled(v),
                  ),
                  if (cluster.nativeClusterEnabled)
                    SwitchListTile.adaptive(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Делить даже если модель помещается локально',
                        style: TextStyle(fontSize: 12),
                      ),
                      subtitle: Text(
                        'Выкл (рекомендуется) = быстрее на одном телефоне без задержек Wi-Fi.',
                        style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant),
                      ),
                      value: cluster.shareEvenIfFits,
                      onChanged: (v) => notifier.setShareEvenIfFits(v),
                    ),
                  const Divider(height: 18),
                  Text(
                    'Роль «Телефон-донор» (RPC Worker)',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Отдаёт процессор и свободную ОЗУ этого телефона главному устройству по порту :${cluster.rpcPort} (отдельный сервис :cluster).',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (cluster.nativeWorkerStatus.running) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: cs.onSurface.withValues(alpha: 0.045),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Статус: ${cluster.nativeWorkerStatus.peer != null ? 'подключён мастер ${cluster.nativeWorkerStatus.peer}' : 'ожидание мастера…'}',
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 11,
                              color: Colors.greenAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Удерживает: ${cluster.nativeWorkerStatus.heldMb} MB · '
                            'Свободно: ${cluster.nativeWorkerStatus.ramMb} MB · '
                            'Скорость ОЗУ: ${cluster.nativeWorkerStatus.bandwidth.toStringAsFixed(1)} GB/s',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          if (cluster.nativeWorkerStatus.throttled) ...[
                            const SizedBox(height: 4),
                            const Text(
                              '⚠️ Android ограничивает частоты: держите экран включённым и отключите оптимизацию батареи.',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: Colors.amberAccent,
                              ),
                            ),
                          ],
                          if (cluster.nativeWorkerQrData != null) ...[
                            const SizedBox(height: 10),
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: QrImageView(
                                  data: cluster.nativeWorkerQrData!,
                                  size: 160,
                                  backgroundColor: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                TextButton.icon(
                                  icon: const Icon(LucideIcons.copy, size: 13),
                                  label: const Text(
                                    'Копировать код воркера',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(
                                        text: cluster.nativeWorkerQrData!,
                                      ),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Код сопряжения скопирован'),
                                        duration: Duration(seconds: 1),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: cluster.nativeWorkerRunning
                        ? FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: LocalClusterNotifier.workerStopsWithApp
                                ? null
                                : () => notifier.stopNativeWorker(),
                            icon: const Icon(LucideIcons.square, size: 15),
                            label: Text(
                              LocalClusterNotifier.workerStopsWithApp
                                  ? 'На iOS закройте приложение для остановки'
                                  : 'Остановить встроенный RPC-воркер',
                            ),
                          )
                        : FilledButton.tonalIcon(
                            onPressed: () => notifier.startNativeWorker(),
                            icon: const Icon(LucideIcons.play, size: 15),
                            label: Text(
                              'Запустить встроенный RPC-воркер (:${cluster.rpcPort})',
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // ── 3. Discovered & Manual Peers (NSD + Rust Parallel LAN Scanner) ──
          _sectionCard(
            context,
            icon: LucideIcons.wifi,
            iconColor: Colors.cyanAccent,
            title: 'Устройства в сети Wi-Fi (${cluster.nodes.length})',
            subtitle: cluster.lastScanElapsedMs > 0
                ? 'NSD + Rust-сканер проверили ${cluster.subnetPrefix}.0/24 за ${cluster.lastScanElapsedMs} мс.'
                : 'Нажмите «Сканировать», чтобы найти телефоны с RPC-воркером или вставьте IP / код privatelm://worker.',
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
                      'Воркеры пока не обнаружены. Включите RPC-воркер на другом телефоне в той же Wi-Fi сети или добавьте адрес вручную.',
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
                          color: (node.rpcOpen || node.fromNsd || node.llamaHealthy)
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
                                    if (node.fromNsd) 'NSD',
                                    if (node.rpcOpen) 'RPC :${node.rpcPort} OK',
                                    if (node.llamaHealthy)
                                      'llama-server :${node.llamaPort}',
                                    if (node.ramMb != null && node.ramMb! > 0)
                                      '${(node.ramMb! / 1024).toStringAsFixed(1)} GB',
                                    if (node.bandwidthGbps != null &&
                                        node.bandwidthGbps! > 0)
                                      '${node.bandwidthGbps!.toStringAsFixed(1)} GB/s',
                                    if (node.latencyMs > 0)
                                      '${node.latencyMs} мс',
                                    if (!node.rpcOpen &&
                                        !node.fromNsd &&
                                        !node.llamaHealthy)
                                      'Ожидание :${node.rpcPort}',
                                  ].join(' · '),
                                  style: GoogleFonts.inter(
                                    fontSize: 10.5,
                                    color: node.rpcOpen ||
                                            node.fromNsd ||
                                            node.llamaHealthy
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
                        style: GoogleFonts.jetBrainsMono(fontSize: 11.5),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'IP или privatelm://worker?…',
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
                        final raw = _peerIpCtrl.text.trim();
                        if (raw.isEmpty) return;
                        final err = await notifier.addManualPeer(
                          raw,
                          label: _peerLabelCtrl.text.trim(),
                        );
                        if (!context.mounted) return;
                        if (err != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(err),
                              backgroundColor: Colors.redAccent.shade700,
                            ),
                          );
                          return;
                        }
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

          // ── 4. Load Model on Cluster & Local OpenAI Server ──
          _sectionCard(
            context,
            icon: LucideIcons.rocket,
            iconColor: const Color(0xFFA78BFA),
            title: nativeSupported
                ? 'Запуск модели на кластере + OpenAI API'
                : 'Режим Master (llama-server)',
            subtitle: nativeSupported
                ? 'Загружает выбранную GGUF в ОЗУ с Vulkan GPU, Vision (mmproj) и авто-распределением по RPC-воркерам.'
                : 'Запускает локальный OpenAI-сервер llama-server (${!kIsWeb && Platform.isAndroid ? 'Android' : 'Linux/Desktop'}).',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (downloadedModels.isEmpty) ...[
                  Text(
                    'Нет скачанных GGUF-моделей. Скачайте Qwen2.5-Coder или Qwen2.5-VL на экране локальных моделей.',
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
                    label: const Text('Открыть каталог моделей'),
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
                  if (nativeSupported && selectedModel != null) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: modelStore.isLoadingModel
                            ? null
                            : () async {
                                await ref
                                    .read(localModelStoreProvider.notifier)
                                    .loadModelIntoRam(selectedModel.id);
                                if (!context.mounted) return;
                                final err =
                                    ref.read(localModelStoreProvider).errorMessage;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      err == null
                                          ? '✅ Загружено (${LocalLlamaNativeService.instance.activeBackendLabel})'
                                          : '⚠️ $err',
                                    ),
                                    backgroundColor: err == null
                                        ? null
                                        : Colors.redAccent.shade700,
                                  ),
                                );
                              },
                        icon: modelStore.isLoadingModel
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(LucideIcons.rocket, size: 15),
                        label: Text(
                          modelStore.isLoadingModel
                              ? 'Загрузка весов…'
                              : (cluster.nativeClusterEnabled && activeRpcCount > 0
                                  ? 'Загрузить на кластере (1 + $activeRpcCount устр.)'
                                  : 'Загрузить в ОЗУ / Vulkan'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: _serverBusy
                            ? null
                            : () => _toggleLocalApiServer(lanMode: true),
                        icon: Icon(
                          apiServer.isRunning
                              ? LucideIcons.square
                              : LucideIcons.radio,
                          size: 14,
                        ),
                        label: Text(
                          apiServer.isRunning
                              ? 'Остановить OpenAI API (${apiServer.baseUrl})'
                              : 'Раздать по Wi-Fi (OpenAI API :${apiServer.port})',
                        ),
                      ),
                    ),
                    if (apiServer.isRunning &&
                        (apiServer.apiKey?.isNotEmpty ?? false)) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Bearer Key: ${apiServer.apiKey}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 10.5,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(LucideIcons.copy, size: 13),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: apiServer.apiKey!),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── 5. Standalone Desktop / PRoot `llama-server` + `rpc-server` ──
          _sectionCard(
            context,
            icon: LucideIcons.terminal,
            iconColor: Colors.amberAccent,
            title: 'Desktop / PRoot режим (llama-server + rpc-server)',
            subtitle:
                'Для Linux / Windows / macOS или ручной сборки llama.cpp через PRoot.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!kIsWeb &&
                    (!cluster.llamaServerInstalled ||
                        !cluster.rpcServerInstalled)) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _installLlamaClusterPackage(context),
                      icon: const Icon(LucideIcons.download, size: 15),
                      label: const Text(
                        'Установить llama-server + rpc-server (PRoot/Linux)',
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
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
                      child: OutlinedButton.icon(
                        onPressed: kIsWeb
                            ? null
                            : () => cluster.rpcWorkerRunning
                                ? notifier.stopRpcWorker()
                                : notifier.startRpcWorker(),
                        icon: Icon(
                          cluster.rpcWorkerRunning
                              ? LucideIcons.square
                              : LucideIcons.play,
                          size: 13,
                        ),
                        label: Text(
                          cluster.rpcWorkerRunning
                              ? 'Стоп rpc-server'
                              : 'Старт rpc-server',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: selectedModel == null &&
                                !cluster.masterServerRunning &&
                                !cluster.masterServerStarting
                            ? null
                            : () => (cluster.masterServerRunning ||
                                    cluster.masterServerStarting)
                                ? notifier.stopClusterMaster()
                                : notifier.startClusterMaster(selectedModel!),
                        icon: Icon(
                          cluster.masterServerRunning ||
                                  cluster.masterServerStarting
                              ? LucideIcons.square
                              : LucideIcons.rocket,
                          size: 13,
                        ),
                        label: Text(
                          cluster.masterServerRunning
                              ? 'Стоп llama-server'
                              : 'Старт llama-server',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (cluster.logs.isNotEmpty) ...[
            const SizedBox(height: 14),
            _sectionCard(
              context,
              icon: LucideIcons.terminal,
              iconColor: Colors.amberAccent,
              title: 'Лог кластера (${cluster.logs.length})',
              subtitle: 'События GGML_RPC, NSD, rpc-server и llama-server',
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: iconColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: cs.onSurface,
                  ),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 11,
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

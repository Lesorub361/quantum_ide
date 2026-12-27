import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:llama_flutter_android/llama_flutter_android.dart' as llama;
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/storage/prefs_provider.dart';
import 'package:quantum_ide/features/local_models/data/local_model_engine.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';

/// How one device in a distributed phone cluster holds part of a GGUF model.
class ClusterShare {
  const ClusterShare(this.name, this.mb, {this.isThisPhone = false});

  final String name;
  final double mb;
  final bool isThisPhone;
}

class _PhonePlan {
  _PhonePlan(this.peer, this.capacityMb, this.speed);

  final ClusterPeerNode? peer; // null = this phone (master)
  final double capacityMb;
  final double speed; // GB/s
  double assignedMb = 0;
}

class ClusterPeerNode {
  const ClusterPeerNode({
    required this.ip,
    this.rpcPort = 50052,
    this.llamaPort = 8080,
    this.rpcOpen = false,
    this.llamaOpen = false,
    this.llamaHealthy = false,
    this.latencyMs = 0,
    this.isSelf = false,
    this.isManual = false,
    this.enabled = true,
    this.label = '',
    this.ramMb,
    this.bandwidthGbps,
    this.workerId,
    this.fromNsd = false,
  });

  final String ip;
  final int rpcPort;
  final int llamaPort;
  final bool rpcOpen;
  final bool llamaOpen;
  final bool llamaHealthy;
  final int latencyMs;
  final bool isSelf;
  final bool isManual;
  final bool enabled;
  final String label;
  final int? ramMb;
  final double? bandwidthGbps;
  final String? workerId;
  final bool fromNsd;

  String get rpcAddress => '$ip:$rpcPort';
  String get llamaBaseUrl => 'http://$ip:$llamaPort/v1';

  llama.ClusterWorker toNativeWorker() => llama.ClusterWorker(
        name: label.isNotEmpty ? label : ip,
        host: ip,
        port: rpcPort,
        ramMb: ramMb,
        bandwidth: bandwidthGbps,
        model: label.isNotEmpty ? label : null,
        id: workerId,
      );

  ClusterPeerNode copyWith({
    String? ip,
    int? rpcPort,
    int? llamaPort,
    bool? rpcOpen,
    bool? llamaOpen,
    bool? llamaHealthy,
    int? latencyMs,
    bool? isSelf,
    bool? isManual,
    bool? enabled,
    String? label,
    int? ramMb,
    double? bandwidthGbps,
    String? workerId,
    bool? fromNsd,
  }) =>
      ClusterPeerNode(
        ip: ip ?? this.ip,
        rpcPort: rpcPort ?? this.rpcPort,
        llamaPort: llamaPort ?? this.llamaPort,
        rpcOpen: rpcOpen ?? this.rpcOpen,
        llamaOpen: llamaOpen ?? this.llamaOpen,
        llamaHealthy: llamaHealthy ?? this.llamaHealthy,
        latencyMs: latencyMs ?? this.latencyMs,
        isSelf: isSelf ?? this.isSelf,
        isManual: isManual ?? this.isManual,
        enabled: enabled ?? this.enabled,
        label: label ?? this.label,
        ramMb: ramMb ?? this.ramMb,
        bandwidthGbps: bandwidthGbps ?? this.bandwidthGbps,
        workerId: workerId ?? this.workerId,
        fromNsd: fromNsd ?? this.fromNsd,
      );

  Map<String, dynamic> toJson() => {
        'ip': ip,
        'rpcPort': rpcPort,
        'llamaPort': llamaPort,
        'isManual': isManual,
        'enabled': enabled,
        'label': label,
        if (ramMb != null) 'ramMb': ramMb,
        if (bandwidthGbps != null) 'bandwidthGbps': bandwidthGbps,
        if (workerId != null) 'workerId': workerId,
      };

  factory ClusterPeerNode.fromJson(Map<String, dynamic> j) => ClusterPeerNode(
        ip: j['ip']?.toString() ?? '',
        rpcPort: (j['rpcPort'] as num?)?.toInt() ?? 50052,
        llamaPort: (j['llamaPort'] as num?)?.toInt() ?? 8080,
        isManual: j['isManual'] == true,
        enabled: j['enabled'] != false,
        label: j['label']?.toString() ?? '',
        ramMb: (j['ramMb'] as num?)?.toInt(),
        bandwidthGbps: (j['bandwidthGbps'] as num?)?.toDouble(),
        workerId: j['workerId']?.toString(),
      );
}

class LocalClusterState {
  const LocalClusterState({
    this.localIp = '',
    this.subnetPrefix = '',
    this.rpcPort = 50052,
    this.llamaPort = 8080,
    this.isScanning = false,
    this.lastScanElapsedMs = 0,
    this.nodes = const [],
    this.llamaServerInstalled = false,
    this.rpcServerInstalled = false,
    this.checkedBinaries = false,
    this.rpcWorkerRunning = false,
    this.masterServerRunning = false,
    this.masterServerStarting = false,
    this.masterModelId,
    this.masterModelName,
    this.masterHasVision = false,
    this.contextSize = 4096,
    this.gpuLayers = 99,
    this.nativeClusterEnabled = false,
    this.shareEvenIfFits = false,
    this.nativeWorkerRequested = false,
    this.nativeWorkerStatus = const llama.ClusterWorkerStatus(state: 'stopped'),
    this.nativeSplit = const [],
    this.deviceName = '',
    this.localBandwidthGbps,
    this.localFreeRamMb = 0,
    this.logs = const [],
    this.errorMessage,
  });

  final String localIp;
  final String subnetPrefix;
  final int rpcPort;
  final int llamaPort;
  final bool isScanning;
  final int lastScanElapsedMs;
  final List<ClusterPeerNode> nodes;
  final bool llamaServerInstalled;
  final bool rpcServerInstalled;
  final bool checkedBinaries;
  final bool rpcWorkerRunning;
  final bool masterServerRunning;
  final bool masterServerStarting;
  final String? masterModelId;
  final String? masterModelName;
  final bool masterHasVision;
  final int contextSize;
  final int gpuLayers;

  // Native in-app phone cluster (PrivateLM `llama_flutter_android`, Android/iOS).
  final bool nativeClusterEnabled;
  final bool shareEvenIfFits;
  final bool nativeWorkerRequested;
  final llama.ClusterWorkerStatus nativeWorkerStatus;
  final List<ClusterShare> nativeSplit;
  final String deviceName;
  final double? localBandwidthGbps;
  final int localFreeRamMb;

  final List<String> logs;
  final String? errorMessage;

  bool get nativeWorkerRunning =>
      nativeWorkerRequested || nativeWorkerStatus.running;

  /// Active RPC worker peer addresses (`host:port`) excluding self.
  List<String> get activeRpcPeers => [
        for (final n in nodes)
          if (n.enabled && !n.isSelf && (n.rpcOpen || n.fromNsd || n.isManual))
            n.rpcAddress,
      ];

  /// Enabled peer nodes eligible for distributed inference (excluding self).
  List<ClusterPeerNode> get enabledPeers => [
        for (final n in nodes)
          if (n.enabled && !n.isSelf && (n.rpcOpen || n.fromNsd || n.isManual))
            n,
      ];

  /// Human-readable summary of how the loaded GGUF model is split across phones.
  String? get nativeSplitSummary {
    final total = nativeSplit.fold<double>(0, (a, s) => a + s.mb);
    if (nativeSplit.length < 2 || total <= 0) return null;
    return nativeSplit
        .map((s) => '${s.name} ${(s.mb / total * 100).round()}%')
        .join(' · ');
  }

  /// QR pairing URI compatible with both Quantum IDE and PrivateLM workers.
  String? get nativeWorkerQrData {
    if (localIp.isEmpty || !nativeWorkerStatus.running) return null;
    return Uri(
      scheme: 'privatelm',
      host: 'worker',
      queryParameters: {
        'host': localIp,
        'port': '$rpcPort',
        if (deviceName.isNotEmpty) 'name': deviceName,
        if (nativeWorkerStatus.ramMb > 0) 'ram': '${nativeWorkerStatus.ramMb}',
        if (nativeWorkerStatus.bandwidth > 0)
          'bw': nativeWorkerStatus.bandwidth.toStringAsFixed(1),
        if (nativeWorkerStatus.id != null) 'id': nativeWorkerStatus.id!,
      },
    ).toString();
  }

  /// Active OpenAI-compatible base URL if a local master or remote healthy LAN
  /// `llama-server` is available.
  String? get activeClusterBaseUrl {
    if (masterServerRunning) {
      return 'http://127.0.0.1:$llamaPort/v1';
    }
    final remote = nodes
        .where((n) => n.enabled && n.llamaOpen && n.llamaHealthy)
        .firstOrNull;
    return remote?.llamaBaseUrl;
  }

  LocalClusterState copyWith({
    String? localIp,
    String? subnetPrefix,
    int? rpcPort,
    int? llamaPort,
    bool? isScanning,
    int? lastScanElapsedMs,
    List<ClusterPeerNode>? nodes,
    bool? llamaServerInstalled,
    bool? rpcServerInstalled,
    bool? checkedBinaries,
    bool? rpcWorkerRunning,
    bool? masterServerRunning,
    bool? masterServerStarting,
    String? masterModelId,
    String? masterModelName,
    bool? masterHasVision,
    int? contextSize,
    int? gpuLayers,
    bool? nativeClusterEnabled,
    bool? shareEvenIfFits,
    bool? nativeWorkerRequested,
    llama.ClusterWorkerStatus? nativeWorkerStatus,
    List<ClusterShare>? nativeSplit,
    String? deviceName,
    double? localBandwidthGbps,
    int? localFreeRamMb,
    List<String>? logs,
    String? errorMessage,
    bool clearMasterModel = false,
    bool clearError = false,
  }) =>
      LocalClusterState(
        localIp: localIp ?? this.localIp,
        subnetPrefix: subnetPrefix ?? this.subnetPrefix,
        rpcPort: rpcPort ?? this.rpcPort,
        llamaPort: llamaPort ?? this.llamaPort,
        isScanning: isScanning ?? this.isScanning,
        lastScanElapsedMs: lastScanElapsedMs ?? this.lastScanElapsedMs,
        nodes: nodes ?? this.nodes,
        llamaServerInstalled: llamaServerInstalled ?? this.llamaServerInstalled,
        rpcServerInstalled: rpcServerInstalled ?? this.rpcServerInstalled,
        checkedBinaries: checkedBinaries ?? this.checkedBinaries,
        rpcWorkerRunning: rpcWorkerRunning ?? this.rpcWorkerRunning,
        masterServerRunning: masterServerRunning ?? this.masterServerRunning,
        masterServerStarting: masterServerStarting ?? this.masterServerStarting,
        masterModelId: clearMasterModel
            ? null
            : (masterModelId ?? this.masterModelId),
        masterModelName: clearMasterModel
            ? null
            : (masterModelName ?? this.masterModelName),
        masterHasVision:
            clearMasterModel ? false : (masterHasVision ?? this.masterHasVision),
        contextSize: contextSize ?? this.contextSize,
        gpuLayers: gpuLayers ?? this.gpuLayers,
        nativeClusterEnabled: nativeClusterEnabled ?? this.nativeClusterEnabled,
        shareEvenIfFits: shareEvenIfFits ?? this.shareEvenIfFits,
        nativeWorkerRequested:
            nativeWorkerRequested ?? this.nativeWorkerRequested,
        nativeWorkerStatus: nativeWorkerStatus ?? this.nativeWorkerStatus,
        nativeSplit: nativeSplit ?? this.nativeSplit,
        deviceName: deviceName ?? this.deviceName,
        localBandwidthGbps: localBandwidthGbps ?? this.localBandwidthGbps,
        localFreeRamMb: localFreeRamMb ?? this.localFreeRamMb,
        logs: logs ?? this.logs,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

final localClusterProvider =
    NotifierProvider<LocalClusterNotifier, LocalClusterState>(
  LocalClusterNotifier.new,
);

/// Coordinates both:
/// 1. **Native Mobile Phone Cluster** (via PrivateLM's `llama_flutter_android`
///    `GGML_RPC` backend on Android/iOS — zero PRoot compilation required!).
/// 2. **Standalone `llama-server` + `rpc-server`** (for Desktop Linux/PC and
///    optional PRoot CLI workflows).
class LocalClusterNotifier extends Notifier<LocalClusterState> {
  static const _kManualPeersKey = 'quantum_ai_cluster_manual_peers_v1';
  static const _kNativeEnabledKey = 'quantum_ai_cluster_native_enabled_v1';
  static const _kShareEvenIfFitsKey = 'quantum_ai_cluster_share_even_fits_v1';
  static const _unknownSpeedGbps = 4.0;
  static const _qrScheme = 'privatelm';

  static bool get nativeClusterSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  static bool get workerStopsWithApp => !kIsWeb && Platform.isIOS;

  Process? _desktopRpcProc;
  Process? _desktopMasterProc;
  StreamingCommand? _androidRpcHandle;
  StreamingCommand? _androidMasterHandle;
  Timer? _nativeWorkerTimer;

  @override
  LocalClusterState build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final savedNodes = _loadManualPeers();
    final nativeEnabled = prefs.getBool(_kNativeEnabledKey) ?? false;
    final shareEvenIfFits = prefs.getBool(_kShareEvenIfFitsKey) ?? false;
    final defaultDeviceName = kIsWeb
        ? 'Web'
        : (Platform.isAndroid
            ? 'Android Phone'
            : (Platform.isIOS ? 'iPhone/iPad' : Platform.localHostname));

    // Wire native cluster planning hooks into the embedded llama.cpp engine.
    LocalLlamaNativeService.instance.clusterLoadPlanner =
        planAndApplyNativeCluster;
    LocalLlamaNativeService.instance.clusterPostLoadHook = refreshNativeSplit;

    ref.onDispose(() {
      _nativeWorkerTimer?.cancel();
      if (LocalLlamaNativeService.instance.clusterLoadPlanner ==
          planAndApplyNativeCluster) {
        LocalLlamaNativeService.instance.clusterLoadPlanner = null;
      }
      if (LocalLlamaNativeService.instance.clusterPostLoadHook ==
          refreshNativeSplit) {
        LocalLlamaNativeService.instance.clusterPostLoadHook = null;
      }
      unawaited(stopRpcWorker());
      unawaited(stopClusterMaster());
    });

    Future.microtask(() async {
      await _refreshLocalIp();
      if (nativeClusterSupported) {
        await refreshNativeWorkerStatus();
        if (state.nativeWorkerStatus.running) {
          _watchNativeWorker();
        }
        try {
          final free = await llama.LlamaCluster.localFreeRamMb();
          state = state.copyWith(localFreeRamMb: free);
        } catch (_) {}
      }
      await checkBinaries();
      await scanLan();
    });

    return LocalClusterState(
      nodes: savedNodes,
      nativeClusterEnabled: nativeEnabled,
      shareEvenIfFits: shareEvenIfFits,
      deviceName: defaultDeviceName,
    );
  }

  List<ClusterPeerNode> _loadManualPeers() {
    try {
      final raw =
          ref.read(sharedPreferencesProvider).getString(_kManualPeersKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List;
      return decoded
          .whereType<Map>()
          .map((m) => ClusterPeerNode.fromJson(Map<String, dynamic>.from(m)))
          .where((n) => n.ip.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveManualPeers(List<ClusterPeerNode> nodes) async {
    try {
      final manual =
          nodes.where((n) => n.isManual).map((n) => n.toJson()).toList();
      await ref
          .read(sharedPreferencesProvider)
          .setString(_kManualPeersKey, jsonEncode(manual));
    } catch (_) {}
  }

  void _appendLog(String line) {
    final clean = line.trimRight();
    if (clean.isEmpty) return;
    final next = [...state.logs, clean];
    if (next.length > 80) {
      next.removeRange(0, next.length - 80);
    }
    state = state.copyWith(logs: next);
  }

  Future<void> _refreshLocalIp() async {
    if (kIsWeb) return;
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      String found = '';
      for (final iface in interfaces) {
        if (iface.name.startsWith('wlan') || iface.name == 'en0') {
          for (final addr in iface.addresses) {
            if (!addr.isLoopback) {
              found = addr.address;
              break;
            }
          }
        }
        if (found.isNotEmpty) break;
      }
      if (found.isEmpty) {
        for (final iface in interfaces) {
          for (final addr in iface.addresses) {
            if (!addr.isLoopback) {
              found = addr.address;
              break;
            }
          }
          if (found.isNotEmpty) break;
        }
      }
      if (found.isNotEmpty) {
        state = state.copyWith(localIp: found);
      }
    } catch (_) {}
  }

  void setContextSize(int ctx) {
    state = state.copyWith(contextSize: ctx.clamp(1024, 32768));
  }

  void setGpuLayers(int ngl) {
    state = state.copyWith(gpuLayers: ngl.clamp(0, 999));
  }

  Future<void> setNativeClusterEnabled(bool enabled) async {
    state = state.copyWith(nativeClusterEnabled: enabled, clearError: true);
    await ref
        .read(sharedPreferencesProvider)
        .setBool(_kNativeEnabledKey, enabled);
    if (!enabled && nativeClusterSupported) {
      try {
        await llama.LlamaCluster.clear();
      } catch (_) {}
      state = state.copyWith(nativeSplit: const []);
    }
    _appendLog(
      enabled
          ? '[Cluster] Распределённый режим (GGML RPC) включён'
          : '[Cluster] Распределённый режим выключен',
    );
  }

  Future<void> setShareEvenIfFits(bool value) async {
    state = state.copyWith(shareEvenIfFits: value);
    await ref
        .read(sharedPreferencesProvider)
        .setBool(_kShareEvenIfFitsKey, value);
  }

  // ── Native Phone Cluster Worker (`:cluster` process, Android/iOS) ────────

  Future<bool> startNativeWorker({int? threads}) async {
    if (!nativeClusterSupported) {
      state = state.copyWith(
        errorMessage:
            'Встроенный RPC-воркер работает на Android/iOS. На ПК используйте rpc-server ниже.',
      );
      return false;
    }
    try {
      if (Platform.isAndroid) {
        final st = await llama.LlamaCluster.workerStatus();
        if (!st.batteryUnrestricted) {
          await llama.LlamaCluster.requestBatteryUnrestricted();
        }
      }
      state = state.copyWith(
        nativeWorkerRequested: true,
        nativeWorkerStatus: const llama.ClusterWorkerStatus(state: 'starting'),
        clearError: true,
      );
      _appendLog('[Worker] Запуск встроенного RPC-воркера (:${state.rpcPort})…');
      await llama.LlamaCluster.startWorker(
        port: state.rpcPort,
        threads: threads,
      );
      await llama.LlamaCluster.setKeepScreenOn(true).catchError((_) {});
      await _refreshLocalIp();
      _watchNativeWorker();
      return true;
    } catch (e) {
      state = state.copyWith(
        nativeWorkerRequested: false,
        errorMessage: 'Ошибка запуска RPC-воркера: $e',
      );
      return false;
    }
  }

  Future<void> stopNativeWorker() async {
    if (!nativeClusterSupported) return;
    _nativeWorkerTimer?.cancel();
    _nativeWorkerTimer = null;
    state = state.copyWith(nativeWorkerRequested: false);
    try {
      await llama.LlamaCluster.stopWorker();
      await llama.LlamaCluster.setKeepScreenOn(false).catchError((_) {});
    } catch (_) {}
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await refreshNativeWorkerStatus();
    _appendLog('[Worker] Встроенный RPC-воркер остановлен');
  }

  void _watchNativeWorker() {
    _nativeWorkerTimer?.cancel();
    var checks = 0;
    _nativeWorkerTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      await refreshNativeWorkerStatus();
      final s = state.nativeWorkerStatus;
      if (!s.running && !s.starting && ++checks > 3) {
        state = state.copyWith(nativeWorkerRequested: false);
        _nativeWorkerTimer?.cancel();
        _nativeWorkerTimer = null;
        await llama.LlamaCluster.setKeepScreenOn(false).catchError((_) {});
      }
    });
  }

  Future<void> refreshNativeWorkerStatus() async {
    if (!nativeClusterSupported) return;
    try {
      final s = await llama.LlamaCluster.workerStatus();
      final free = await llama.LlamaCluster.localFreeRamMb();
      state = state.copyWith(
        nativeWorkerStatus: s,
        localFreeRamMb: free > 0 ? free : state.localFreeRamMb,
      );
    } catch (e) {
      _appendLog('[Worker] Не удалось получить статус: $e');
    }
  }

  /// Adds a worker from a `privatelm://worker?host=...&port=...` QR/pairing URI.
  Future<String?> addNativeWorkerFromUri(String rawUri) async {
    final uri = Uri.tryParse(rawUri.trim());
    final params = uri?.queryParameters ?? const {};
    final host = params['host'];
    final port = int.tryParse(params['port'] ?? '');
    if (uri == null || uri.scheme != _qrScheme || host == null || port == null) {
      return 'Неверный код воркера (ожидается privatelm://worker?host=…&port=…).';
    }
    return addManualPeer(
      '$host:$port',
      label: params['name'] ?? host,
      ramMb: int.tryParse(params['ram'] ?? ''),
      bandwidthGbps: double.tryParse(params['bw'] ?? ''),
      workerId: params['id'],
    );
  }

  // ── Native Phone Cluster Planner (called automatically before GGUF load) ─

  Future<int> planAndApplyNativeCluster(
    String modelPath, {
    String? mmprojPath,
    String? modelName,
  }) async {
    state = state.copyWith(nativeSplit: const []);
    if (!nativeClusterSupported) return 0;

    final peers = state.enabledPeers;
    if (!state.nativeClusterEnabled || peers.isEmpty) {
      await llama.LlamaCluster.clear();
      return 0;
    }

    // Check reachability & try relocating any workers that got a new DHCP IP.
    final reachable = <ClusterPeerNode>[];
    final missing = <ClusterPeerNode>[];
    for (final p in peers) {
      var alive = false;
      try {
        alive = await llama.LlamaCluster.probe(p.rpcAddress);
      } catch (_) {}
      if (alive) {
        reachable.add(p);
      } else {
        missing.add(p);
      }
    }

    if (missing.isNotEmpty) {
      try {
        final seen = await llama.LlamaCluster.discover();
        final updatedNodes = List<ClusterPeerNode>.from(state.nodes);
        var moved = false;
        for (final m in missing) {
          if (m.workerId == null || m.workerId!.isEmpty) continue;
          final hit = seen.where((s) => s.id == m.workerId).firstOrNull;
          if (hit != null && hit.endpoint != m.rpcAddress) {
            final idx = updatedNodes.indexWhere((x) => x.ip == m.ip);
            final relocated = m.copyWith(
              ip: hit.host,
              rpcPort: hit.port,
              ramMb: hit.ramMb ?? m.ramMb,
              bandwidthGbps: hit.bandwidth ?? m.bandwidthGbps,
              fromNsd: true,
              rpcOpen: true,
            );
            if (idx >= 0) {
              updatedNodes[idx] = relocated;
            }
            reachable.add(relocated);
            moved = true;
            _appendLog('[Cluster] Найден ${m.label} на новом IP ${hit.endpoint}');
          }
        }
        if (moved) {
          state = state.copyWith(nodes: updatedNodes);
          await _saveManualPeers(updatedNodes);
        }
      } catch (_) {}
    }

    final modelBytes = await File(modelPath).length();
    final visionBytes = (mmprojPath != null && File(mmprojPath).existsSync())
        ? await File(mmprojPath).length()
        : 0;
    final needMb = ((modelBytes + visionBytes) / (1024 * 1024)) * 1.1;

    double localSpeed = state.localBandwidthGbps ?? 0;
    if (localSpeed <= 0) {
      try {
        localSpeed = await llama.LlamaCluster.benchmark();
      } catch (_) {}
      if (localSpeed <= 0) localSpeed = _unknownSpeedGbps;
    }
    var freeRamMb = state.localFreeRamMb;
    try {
      freeRamMb = await llama.LlamaCluster.localFreeRamMb();
    } catch (_) {}
    state = state.copyWith(
      localBandwidthGbps: localSpeed,
      localFreeRamMb: freeRamMb,
    );

    final master = _PhonePlan(null, freeRamMb * 0.7, localSpeed);
    final phones = <_PhonePlan>[
      master,
      for (final p in reachable)
        _PhonePlan(
          p,
          (p.ramMb ?? 2000) * 0.75,
          (p.bandwidthGbps ?? 0) > 0 ? p.bandwidthGbps! : _unknownSpeedGbps,
        ),
    ];

    final totalMb = phones.fold<double>(0, (a, p) => a + p.capacityMb);
    if (needMb > totalMb) {
      throw Exception(
        'Модель «${modelName ?? modelPath.split('/').last}» (${_fmtGb(needMb)}) '
        'не помещается на ${phones.length} устр.: суммарно свободно ~${_fmtGb(totalMb)}. '
        'Подключите ещё один телефон-воркер, закройте фоновые приложения или выберите модель поменьше.',
      );
    }

    if (reachable.isEmpty) {
      await llama.LlamaCluster.clear();
      return 0;
    }

    if (needMb <= master.capacityMb) {
      if (!state.shareEvenIfFits) {
        _appendLog(
          '[Cluster] Модель (${_fmtGb(needMb)}) помещается локально — запуск на этом устройстве быстрее.',
        );
        await llama.LlamaCluster.clear();
        return 0;
      }
      _splitBySpeed(phones, needMb);
    } else {
      _fillFastestFirst(phones, needMb);
    }

    final used =
        phones.where((p) => p.peer != null && p.assignedMb > 0).toList();
    if (used.isEmpty) {
      await llama.LlamaCluster.clear();
      return 0;
    }

    try {
      await llama.LlamaCluster.setCluster(
        [for (final p in used) p.peer!.toNativeWorker()],
        weights: [for (final p in used) p.assignedMb],
        localWeight: master.assignedMb,
      );
      _appendLog(
        '[Cluster] Слои распределены на 1 + ${used.length} устр. '
        '(${used.map((u) => '${u.peer!.label.isNotEmpty ? u.peer!.label : u.peer!.ip}: ${_fmtGb(u.assignedMb)}').join(', ')})',
      );
      return used.length;
    } on PlatformException catch (e) {
      throw Exception(
        '${e.message ?? 'Один из воркеров недоступен'}. Включите RPC-воркер на том телефоне или выключите режим кластера.',
      );
    }
  }

  /// Reads actual weight distribution reported by `llama.cpp` after load.
  Future<String?> refreshNativeSplit(String modelPath) async {
    if (!nativeClusterSupported) return null;
    try {
      final buffers = await llama.LlamaCluster.lastLoadBuffers();
      final remote = <String, double>{};
      for (final b in buffers) {
        final open = b.name.indexOf('[');
        final close = b.name.lastIndexOf(']');
        if (open < 0 || close <= open) continue;
        final endpoint = b.name.substring(open + 1, close);
        final match =
            state.nodes.where((n) => n.rpcAddress == endpoint).firstOrNull;
        final label = (match != null && match.label.isNotEmpty)
            ? match.label
            : endpoint;
        remote[label] = (remote[label] ?? 0) + b.mb;
      }
      final fileMb = await File(modelPath).length() / (1024 * 1024);
      final remoteMb = remote.values.fold<double>(0, (a, b) => a + b);
      final shares = <ClusterShare>[
        ClusterShare(
          state.deviceName.isNotEmpty ? state.deviceName : 'Это устройство',
          math.max(0, fileMb - remoteMb),
          isThisPhone: true,
        ),
        for (final e in remote.entries) ClusterShare(e.key, e.value),
      ];
      state = state.copyWith(nativeSplit: shares);
      return state.nativeSplitSummary;
    } catch (_) {
      return null;
    }
  }

  static void _fillFastestFirst(List<_PhonePlan> phones, double needMb) {
    final bySpeed = [...phones]..sort((a, b) => b.speed.compareTo(a.speed));
    var left = needMb;
    for (final p in bySpeed) {
      p.assignedMb = math.min(p.capacityMb, left);
      left -= p.assignedMb;
    }
  }

  static void _splitBySpeed(List<_PhonePlan> phones, double needMb) {
    var open = [...phones];
    var left = needMb;
    while (open.isNotEmpty && left > 0.5) {
      final speedSum = open.fold<double>(0, (a, p) => a + p.speed);
      final capped = [
        for (final p in open)
          if (p.assignedMb + left * p.speed / speedSum >= p.capacityMb) p,
      ];
      if (capped.isEmpty) {
        for (final p in open) {
          p.assignedMb += left * p.speed / speedSum;
        }
        left = 0;
      } else {
        for (final p in capped) {
          left -= p.capacityMb - p.assignedMb;
          p.assignedMb = p.capacityMb;
        }
        open = open.where((p) => !capped.contains(p)).toList();
      }
    }
  }

  static String _fmtGb(double mb) => '${(mb / 1024).toStringAsFixed(1)} ГБ';

  // ── Unified LAN + NSD Discovery ──────────────────────────────────────────

  Future<void> checkBinaries() async {
    if (kIsWeb) return;
    bool hasServer = false;
    bool hasRpc = false;
    try {
      if (Platform.isAndroid) {
        final runtime = ref.read(runtimeServiceProvider);
        final res = await runtime.runCommandDetailed(
          'command -v llama-server >/dev/null 2>&1 && echo HAS_LLAMA_SERVER; '
          '(command -v rpc-server >/dev/null 2>&1 || command -v ggml-rpc-server >/dev/null 2>&1) && echo HAS_RPC_SERVER',
          timeout: const Duration(seconds: 12),
        );
        hasServer = res.combined.contains('HAS_LLAMA_SERVER');
        hasRpc = res.combined.contains('HAS_RPC_SERVER');
      } else {
        final whichCmd = Platform.isWindows ? 'where' : 'which';
        final r1 = await Process.run(whichCmd, ['llama-server'])
            .timeout(const Duration(seconds: 4));
        hasServer = r1.exitCode == 0;
        final r2 = await Process.run(whichCmd, ['rpc-server'])
            .timeout(const Duration(seconds: 4));
        final r3 = r2.exitCode == 0
            ? r2
            : await Process.run(whichCmd, ['ggml-rpc-server'])
                .timeout(const Duration(seconds: 4));
        hasRpc = r2.exitCode == 0 || r3.exitCode == 0;
      }
    } catch (_) {}

    state = state.copyWith(
      llamaServerInstalled: hasServer,
      rpcServerInstalled: hasRpc,
      checkedBinaries: true,
    );
  }

  /// Scans local Wi-Fi/USB `/24` LAN via Rust Rayon probes AND NSD (`_privatelm._tcp.`).
  Future<void> scanLan({String subnetPrefix = ''}) async {
    if (kIsWeb || state.isScanning) return;
    state = state.copyWith(isScanning: true, clearError: true);

    try {
      final manualNodes = state.nodes.where((n) => n.isManual).toList();
      final byIp = <String, ClusterPeerNode>{
        for (final m in manualNodes)
          m.ip: m.copyWith(
            rpcOpen: false,
            llamaOpen: false,
            llamaHealthy: false,
            fromNsd: false,
          ),
      };

      String localIp = state.localIp;
      String prefix = state.subnetPrefix;
      int elapsedMs = 0;

      // 1. NSD discovery via PrivateLM's native cluster plugin (Android/iOS)
      final nsdFuture = nativeClusterSupported
          ? llama.LlamaCluster.discover(timeout: const Duration(seconds: 3))
              .catchError((_) => const <llama.ClusterWorker>[])
          : Future.value(const <llama.ClusterWorker>[]);

      // 2. Parallel Rust LAN scanner (finds standalone rpc-server / llama-server)
      final extraHosts = manualNodes.map((n) => n.ip).toList();
      final rustFuture = QuantumCoreBridge.instance.isAvailable
          ? QuantumCoreBridge.instance.clusterScanLan(
              subnetPrefix: subnetPrefix,
              rpcPort: state.rpcPort,
              llamaPort: state.llamaPort,
              timeoutMs: 110,
              extraHosts: extraHosts,
            )
          : Future<QcClusterScanResult?>.value(null);

      final nsdFound = await nsdFuture;
      final rustRes = await rustFuture;

      if (rustRes != null && rustRes.ok) {
        if (rustRes.localIp.isNotEmpty) localIp = rustRes.localIp;
        prefix = rustRes.subnetPrefix;
        elapsedMs = rustRes.elapsedMs;
        for (final found in rustRes.nodes) {
          final prev = byIp[found.ip] ??
              state.nodes.where((n) => n.ip == found.ip).firstOrNull;
          byIp[found.ip] = ClusterPeerNode(
            ip: found.ip,
            rpcPort: found.rpcPort,
            llamaPort: found.llamaPort,
            rpcOpen: found.rpcOpen,
            llamaOpen: found.llamaOpen,
            llamaHealthy: found.llamaHealthy,
            latencyMs: found.latencyMs,
            isSelf: found.isSelf,
            isManual: prev?.isManual ?? false,
            enabled: prev?.enabled ?? !found.isSelf,
            label: prev?.label ?? (found.isSelf ? 'Это устройство' : ''),
            ramMb: prev?.ramMb,
            bandwidthGbps: prev?.bandwidthGbps,
            workerId: prev?.workerId,
          );
        }
      }

      for (final w in nsdFound) {
        final prev = byIp[w.host] ??
            state.nodes.where((n) => n.ip == w.host).firstOrNull;
        final isSelf = localIp.isNotEmpty && w.host == localIp;
        byIp[w.host] = (prev ??
                ClusterPeerNode(
                  ip: w.host,
                  rpcPort: w.port,
                  llamaPort: state.llamaPort,
                ))
            .copyWith(
          rpcPort: w.port,
          rpcOpen: true,
          fromNsd: true,
          isSelf: isSelf,
          enabled: prev?.enabled ?? !isSelf,
          label: (prev?.label.isNotEmpty ?? false)
              ? prev!.label
              : (w.model ?? w.name),
          ramMb: w.ramMb ?? prev?.ramMb,
          bandwidthGbps: w.bandwidth ?? prev?.bandwidthGbps,
          workerId: w.id ?? prev?.workerId,
        );
      }

      if (localIp.isEmpty) {
        await _refreshLocalIp();
        localIp = state.localIp;
      }

      final merged = byIp.values.toList()
        ..sort((a, b) {
          if (a.isSelf != b.isSelf) return a.isSelf ? 1 : -1;
          if (a.rpcOpen != b.rpcOpen) return a.rpcOpen ? -1 : 1;
          return a.latencyMs.compareTo(b.latencyMs);
        });

      state = state.copyWith(
        isScanning: false,
        localIp: localIp,
        subnetPrefix: prefix,
        lastScanElapsedMs: elapsedMs,
        nodes: merged,
      );
    } catch (e) {
      state = state.copyWith(
        isScanning: false,
        errorMessage: 'Ошибка сканирования сети: $e',
      );
    }
  }

  Future<String?> addManualPeer(
    String rawAddress, {
    String label = '',
    int? ramMb,
    double? bandwidthGbps,
    String? workerId,
  }) async {
    final clean = rawAddress.trim();
    if (clean.isEmpty) return 'Введите IP устройства';
    if (clean.startsWith('$_qrScheme://')) {
      return addNativeWorkerFromUri(clean);
    }
    final parts = clean.split(':');
    final ip = parts.first.trim();
    final port = parts.length > 1
        ? (int.tryParse(parts[1]) ?? state.rpcPort)
        : state.rpcPort;
    if (ip.isEmpty) return 'Укажите IP в формате 192.168.1.42:50052';

    final existingIdx = state.nodes.indexWhere((n) => n.ip == ip);
    final next = List<ClusterPeerNode>.from(state.nodes);
    if (existingIdx >= 0) {
      next[existingIdx] = next[existingIdx].copyWith(
        rpcPort: port,
        isManual: true,
        enabled: true,
        label: label.isNotEmpty ? label : next[existingIdx].label,
        ramMb: ramMb ?? next[existingIdx].ramMb,
        bandwidthGbps: bandwidthGbps ?? next[existingIdx].bandwidthGbps,
        workerId: workerId ?? next[existingIdx].workerId,
      );
    } else {
      next.add(
        ClusterPeerNode(
          ip: ip,
          rpcPort: port,
          llamaPort: state.llamaPort,
          isManual: true,
          enabled: true,
          label: label,
          ramMb: ramMb,
          bandwidthGbps: bandwidthGbps,
          workerId: workerId,
        ),
      );
    }
    state = state.copyWith(nodes: next);
    await _saveManualPeers(next);
    await scanLan();
    return null;
  }

  Future<void> togglePeerEnabled(String ip, bool enabled) async {
    final next = [
      for (final n in state.nodes)
        if (n.ip == ip) n.copyWith(enabled: enabled) else n,
    ];
    state = state.copyWith(nodes: next);
    await _saveManualPeers(next);
  }

  Future<void> removePeer(String ip) async {
    final next = state.nodes.where((n) => n.ip != ip).toList();
    state = state.copyWith(nodes: next);
    await _saveManualPeers(next);
  }

  // ── Standalone Desktop / PRoot `rpc-server` & `llama-server` ─────────────

  Future<bool> startRpcWorker() async {
    if (kIsWeb) return false;
    await stopRpcWorker();
    await checkBinaries();
    if (!state.rpcServerInstalled) {
      state = state.copyWith(
        errorMessage:
            'Бинарник rpc-server не найден. На Android используйте встроенный RPC-воркер выше или установите пакет «llama.cpp Server + RPC Cluster».',
      );
      return false;
    }

    final port = state.rpcPort;
    state = state.copyWith(rpcWorkerRunning: true, clearError: true);
    _appendLog('[RPC Worker] Запуск rpc-server -H 0.0.0.0 -p $port --cache ...');

    try {
      if (Platform.isAndroid) {
        final runtime = ref.read(runtimeServiceProvider);
        final handle = runtime.runCommandStream(
          'RPC_BIN=\$(command -v rpc-server || command -v ggml-rpc-server); '
          'LD_LIBRARY_PATH=/usr/local/lib:\$LD_LIBRARY_PATH "\$RPC_BIN" -H 0.0.0.0 -p $port --cache',
          onLine: (line, {bool isError = false, bool replace = false}) {
            _appendLog('[rpc] $line');
          },
        );
        _androidRpcHandle = handle;
        unawaited(handle.exitCode.then((code) {
          _appendLog('[RPC Worker] Завершён (exit=$code)');
          if (_androidRpcHandle == handle) {
            _androidRpcHandle = null;
            state = state.copyWith(rpcWorkerRunning: false);
          }
        }));
      } else {
        final whichCmd = Platform.isWindows ? 'where' : 'which';
        final hasRpcAlias = (await Process.run(whichCmd, ['rpc-server'])
                    .timeout(const Duration(seconds: 3)))
                .exitCode ==
            0;
        final rpcExe = hasRpcAlias ? 'rpc-server' : 'ggml-rpc-server';
        final proc = await Process.start(
          rpcExe,
          ['-H', '0.0.0.0', '-p', '$port', '--cache'],
          environment: {
            ...Platform.environment,
            'LD_LIBRARY_PATH':
                '/usr/local/lib:${Platform.environment['LD_LIBRARY_PATH'] ?? ''}',
          },
        );
        _desktopRpcProc = proc;
        proc.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen((l) => _appendLog('[rpc] $l'));
        proc.stderr
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen((l) => _appendLog('[rpc] $l'));
        unawaited(proc.exitCode.then((code) {
          _appendLog('[RPC Worker] Завершён (exit=$code)');
          if (_desktopRpcProc == proc) {
            _desktopRpcProc = null;
            state = state.copyWith(rpcWorkerRunning: false);
          }
        }));
      }
      return true;
    } catch (e) {
      state = state.copyWith(
        rpcWorkerRunning: false,
        errorMessage: 'Не удалось запустить rpc-server: $e',
      );
      return false;
    }
  }

  Future<void> stopRpcWorker() async {
    try {
      await _androidRpcHandle?.kill();
    } catch (_) {}
    _androidRpcHandle = null;
    try {
      _desktopRpcProc?.kill();
    } catch (_) {}
    _desktopRpcProc = null;
    if (state.rpcWorkerRunning) {
      state = state.copyWith(rpcWorkerRunning: false);
      _appendLog('[RPC Worker] Остановлен');
    }
  }

  Future<bool> startClusterMaster(LocalModelInfo model) async {
    if (kIsWeb) return false;
    await stopClusterMaster();
    await checkBinaries();

    if (!state.llamaServerInstalled) {
      state = state.copyWith(
        errorMessage:
            'Движок llama-server не установлен. Установите пакет «llama.cpp Server + RPC Cluster» или на Android используйте встроенный кластер.',
      );
      return false;
    }

    final modelPath = model.effectiveFilePath;
    if (!File(modelPath).existsSync()) {
      state = state.copyWith(
        errorMessage: 'Файл модели не найден: $modelPath',
      );
      return false;
    }

    final mmprojPath = model.effectiveMmprojPath;
    final peers = state.activeRpcPeers;
    final port = state.llamaPort;
    final ctx = state.contextSize;
    final ngl = state.gpuLayers;

    state = state.copyWith(
      masterServerStarting: true,
      masterServerRunning: false,
      masterModelId: model.id,
      masterModelName: model.name,
      masterHasVision: mmprojPath != null,
      clearError: true,
    );

    String toProotSafePath(String hostPath) {
      if (!Platform.isAndroid) return hostPath;
      if (hostPath.startsWith('/storage/emulated/0/')) {
        return '/sdcard/${hostPath.substring('/storage/emulated/0/'.length)}';
      }
      if (hostPath == '/storage/emulated/0') return '/sdcard';
      return hostPath;
    }

    final guestModelPath = toProotSafePath(modelPath);
    final guestMmprojPath =
        mmprojPath != null ? toProotSafePath(mmprojPath) : null;

    final args = <String>[
      '-m',
      guestModelPath,
      if (guestMmprojPath != null) ...['--mmproj', guestMmprojPath],
      if (peers.isNotEmpty) ...['--rpc', peers.join(',')],
      '--host',
      '0.0.0.0',
      '--port',
      '$port',
      '-c',
      '$ctx',
      '-ngl',
      '$ngl',
      '--parallel',
      '2',
    ];

    _appendLog(
      '[Master] Запуск llama-server (${model.name})'
      '${peers.isNotEmpty ? ' • RPC узлы: ${peers.join(', ')}' : ' • Локальный режим'}'
      '${mmprojPath != null ? ' • Vision ON' : ''}',
    );

    try {
      if (Platform.isAndroid) {
        String sq(String s) => "'${s.replaceAll("'", "'\\''")}'";
        final cmd =
            'LD_LIBRARY_PATH=/usr/local/lib:\$LD_LIBRARY_PATH llama-server ${args.map(sq).join(' ')}';
        final runtime = ref.read(runtimeServiceProvider);
        final handle = runtime.runCommandStream(
          cmd,
          onLine: (line, {bool isError = false, bool replace = false}) {
            _appendLog('[llama] $line');
          },
        );
        _androidMasterHandle = handle;
        unawaited(handle.exitCode.then((code) {
          _appendLog('[Master] llama-server завершён (exit=$code)');
          if (_androidMasterHandle == handle) {
            _androidMasterHandle = null;
            state = state.copyWith(
              masterServerRunning: false,
              masterServerStarting: false,
            );
          }
        }));
      } else {
        final proc = await Process.start(
          'llama-server',
          args,
          environment: {
            ...Platform.environment,
            'LD_LIBRARY_PATH':
                '/usr/local/lib:${Platform.environment['LD_LIBRARY_PATH'] ?? ''}',
          },
        );
        _desktopMasterProc = proc;
        proc.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen((l) => _appendLog('[llama] $l'));
        proc.stderr
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen((l) => _appendLog('[llama] $l'));
        unawaited(proc.exitCode.then((code) {
          _appendLog('[Master] llama-server завершён (exit=$code)');
          if (_desktopMasterProc == proc) {
            _desktopMasterProc = null;
            state = state.copyWith(
              masterServerRunning: false,
              masterServerStarting: false,
            );
          }
        }));
      }

      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 2),
        receiveTimeout: const Duration(seconds: 2),
      ));
      for (int attempt = 0; attempt < 45; attempt++) {
        await Future<void>.delayed(const Duration(seconds: 1));
        if (_androidMasterHandle == null && _desktopMasterProc == null) {
          state = state.copyWith(
            masterServerStarting: false,
            masterServerRunning: false,
            errorMessage:
                'llama-server завершился во время загрузки модели. Проверьте лог ниже.',
          );
          return false;
        }
        try {
          final resp = await dio.get<dynamic>('http://127.0.0.1:$port/health');
          if (resp.statusCode == 200) {
            _appendLog(
                '[Master] ✅ Кластер готов! API: http://127.0.0.1:$port/v1');
            state = state.copyWith(
              masterServerStarting: false,
              masterServerRunning: true,
            );
            return true;
          }
        } catch (_) {}
      }

      state = state.copyWith(
        masterServerStarting: false,
        masterServerRunning: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        masterServerStarting: false,
        masterServerRunning: false,
        errorMessage: 'Ошибка запуска llama-server: $e',
      );
      return false;
    }
  }

  Future<void> stopClusterMaster() async {
    try {
      await _androidMasterHandle?.kill();
    } catch (_) {}
    _androidMasterHandle = null;
    try {
      _desktopMasterProc?.kill();
    } catch (_) {}
    _desktopMasterProc = null;
    if (state.masterServerRunning || state.masterServerStarting) {
      state = state.copyWith(
        masterServerRunning: false,
        masterServerStarting: false,
        clearMasterModel: true,
      );
      _appendLog('[Master] Остановлен');
    }
  }
}

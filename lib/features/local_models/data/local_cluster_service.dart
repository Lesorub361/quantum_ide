import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/storage/prefs_provider.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';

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

  String get rpcAddress => '$ip:$rpcPort';
  String get llamaBaseUrl => 'http://$ip:$llamaPort/v1';

  ClusterPeerNode copyWith({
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
  }) =>
      ClusterPeerNode(
        ip: ip,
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
      );

  Map<String, dynamic> toJson() => {
        'ip': ip,
        'rpcPort': rpcPort,
        'llamaPort': llamaPort,
        'isManual': isManual,
        'enabled': enabled,
        'label': label,
      };

  factory ClusterPeerNode.fromJson(Map<String, dynamic> j) => ClusterPeerNode(
        ip: j['ip']?.toString() ?? '',
        rpcPort: (j['rpcPort'] as num?)?.toInt() ?? 50052,
        llamaPort: (j['llamaPort'] as num?)?.toInt() ?? 8080,
        isManual: j['isManual'] == true,
        enabled: j['enabled'] != false,
        label: j['label']?.toString() ?? '',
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
  final List<String> logs;
  final String? errorMessage;

  /// Active RPC worker peer addresses (`host:port`) excluding self.
  List<String> get activeRpcPeers => [
        for (final n in nodes)
          if (n.enabled && !n.isSelf && (n.rpcOpen || n.isManual)) n.rpcAddress,
      ];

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
        logs: logs ?? this.logs,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

final localClusterProvider =
    NotifierProvider<LocalClusterNotifier, LocalClusterState>(
  LocalClusterNotifier.new,
);

/// Coordinates native Linux/Android `llama-server` inference and distributed
/// multi-device `llama.cpp` RPC clusters (`rpc-server` on worker phones +
/// `llama-server --rpc ...` on master).
class LocalClusterNotifier extends Notifier<LocalClusterState> {
  static const _kManualPeersKey = 'quantum_ai_cluster_manual_peers_v1';

  Process? _desktopRpcProc;
  Process? _desktopMasterProc;
  StreamingCommand? _androidRpcHandle;
  StreamingCommand? _androidMasterHandle;

  @override
  LocalClusterState build() {
    ref.onDispose(() {
      unawaited(stopRpcWorker());
      unawaited(stopClusterMaster());
    });

    final savedNodes = _loadManualPeers();
    Future.microtask(() async {
      await checkBinaries();
      await scanLan();
    });
    return LocalClusterState(nodes: savedNodes);
  }

  List<ClusterPeerNode> _loadManualPeers() {
    try {
      final raw = ref.read(sharedPreferencesProvider).getString(_kManualPeersKey);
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
      final manual = nodes.where((n) => n.isManual).map((n) => n.toJson()).toList();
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

  void setContextSize(int ctx) {
    state = state.copyWith(contextSize: ctx.clamp(1024, 32768));
  }

  void setGpuLayers(int ngl) {
    state = state.copyWith(gpuLayers: ngl.clamp(0, 999));
  }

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

  /// Scans the local Wi-Fi/USB `/24` LAN in parallel via Rust Rayon probes.
  Future<void> scanLan({String subnetPrefix = ''}) async {
    if (kIsWeb || state.isScanning) return;
    state = state.copyWith(isScanning: true, clearError: true);

    try {
      final manualNodes = state.nodes.where((n) => n.isManual).toList();
      final extraHosts = manualNodes.map((n) => n.ip).toList();

      QcClusterScanResult? rustRes;
      if (QuantumCoreBridge.instance.isAvailable) {
        rustRes = await QuantumCoreBridge.instance.clusterScanLan(
          subnetPrefix: subnetPrefix,
          rpcPort: state.rpcPort,
          llamaPort: state.llamaPort,
          timeoutMs: 110,
          extraHosts: extraHosts,
        );
      }

      if (rustRes != null && rustRes.ok) {
        final byIp = <String, ClusterPeerNode>{
          for (final m in manualNodes)
            m.ip: m.copyWith(rpcOpen: false, llamaOpen: false, llamaHealthy: false),
        };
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
          );
        }
        final merged = byIp.values.toList()
          ..sort((a, b) {
            if (a.isSelf != b.isSelf) return a.isSelf ? 1 : -1;
            if (a.rpcOpen != b.rpcOpen) return a.rpcOpen ? -1 : 1;
            return a.latencyMs.compareTo(b.latencyMs);
          });
        state = state.copyWith(
          isScanning: false,
          localIp: rustRes.localIp,
          subnetPrefix: rustRes.subnetPrefix,
          lastScanElapsedMs: rustRes.elapsedMs,
          nodes: merged,
        );
        return;
      }

      // Pure-Dart fallback for platforms where libquantum_core is absent
      String localIp = state.localIp;
      try {
        final interfaces = await NetworkInterface.list(
          type: InternetAddressType.IPv4,
        );
        for (final iface in interfaces) {
          for (final addr in iface.addresses) {
            if (!addr.isLoopback) {
              localIp = addr.address;
              break;
            }
          }
          if (localIp.isNotEmpty) break;
        }
      } catch (_) {}

      state = state.copyWith(
        isScanning: false,
        localIp: localIp,
      );
    } catch (e) {
      state = state.copyWith(
        isScanning: false,
        errorMessage: 'Ошибка сканирования сети: $e',
      );
    }
  }

  Future<void> addManualPeer(String rawAddress, {String label = ''}) async {
    final clean = rawAddress.trim();
    if (clean.isEmpty) return;
    final parts = clean.split(':');
    final ip = parts.first.trim();
    final port = parts.length > 1 ? (int.tryParse(parts[1]) ?? state.rpcPort) : state.rpcPort;
    if (ip.isEmpty) return;

    final existingIdx = state.nodes.indexWhere((n) => n.ip == ip);
    final next = List<ClusterPeerNode>.from(state.nodes);
    if (existingIdx >= 0) {
      next[existingIdx] = next[existingIdx].copyWith(
        rpcPort: port,
        isManual: true,
        enabled: true,
        label: label.isNotEmpty ? label : next[existingIdx].label,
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
        ),
      );
    }
    state = state.copyWith(nodes: next);
    await _saveManualPeers(next);
    await scanLan();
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

  /// Starts `rpc-server` on this device so a Master phone/PC can offload model
  /// weights onto this device's CPU, GPU (Vulkan), and RAM over Wi-Fi/USB.
  Future<bool> startRpcWorker() async {
    if (kIsWeb) return false;
    await stopRpcWorker();
    await checkBinaries();
    if (!state.rpcServerInstalled) {
      state = state.copyWith(
        errorMessage:
            'Бинарник rpc-server не найден. Установите пакет «llama.cpp Server + RPC Cluster» (кнопка выше).',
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
            .exitCode == 0;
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

  /// Starts `llama-server` on this device (Linux or Android), automatically
  /// distributing layers across all enabled RPC worker phones via `--rpc`.
  Future<bool> startClusterMaster(LocalModelInfo model) async {
    if (kIsWeb) return false;
    await stopClusterMaster();
    await checkBinaries();

    if (!state.llamaServerInstalled) {
      state = state.copyWith(
        errorMessage:
            'Движок llama-server не установлен. Нажмите «Установить llama.cpp + RPC» вверху.',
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
    final guestMmprojPath = mmprojPath != null ? toProotSafePath(mmprojPath) : null;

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

      // Poll /health until llama-server finishes loading shards across peers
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
                'llama-server завершился во время загрузки модели. Проверьте лог ниже (возможно, не хватает ОЗУ — добавьте ещё один телефон в RPC-кластер).',
          );
          return false;
        }
        try {
          final resp = await dio.get<dynamic>('http://127.0.0.1:$port/health');
          if (resp.statusCode == 200) {
            _appendLog('[Master] ✅ Кластер готов! API: http://127.0.0.1:$port/v1');
            state = state.copyWith(
              masterServerStarting: false,
              masterServerRunning: true,
            );
            return true;
          }
        } catch (_) {}
      }

      // Still loading a huge 14B/32B model across LAN — keep running and mark ready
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

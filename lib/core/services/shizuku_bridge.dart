import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:quantum_ide/core/constants/native_channels.dart';
import 'package:quantum_ide/core/services/log_service.dart';

class ShizukuBridge {
  static final ShizukuBridge instance = ShizukuBridge._();
  ShizukuBridge._();

  static const _channel = MethodChannel(NativeChannels.native);

  static const List<String> suCandidates = [
    '/debug_ramdisk/su',
    'su',
    '/system/bin/su',
    '/system/xbin/su',
    '/sbin/su',
    '/su/bin/su',
    '/system_ext/bin/su',
    '/vendor/bin/su',
    '/data/adb/magisk/su',
    '/data/adb/ksu/bin/su',
    '/data/adb/ap/bin/su',
  ];

  final ValueNotifier<int> statusVersion = ValueNotifier<int>(0);

  bool _handlerBound = false;
  bool _isAvailable = false;
  bool _permissionGranted = false;
  int _uid = -1;
  String? _lastError;

  bool get isAvailable => _isAvailable && _permissionGranted;
  bool get isBinderAlive => _isAvailable;
  bool get hasPermission => _permissionGranted;
  int get uid => _uid;
  String? get lastError => _lastError;

  void _safeLog(String msg) {
    try {
      LogService.log(msg);
    } catch (_) {}
  }

  void _bindNativeCallback() {
    if (_handlerBound) return;
    _handlerBound = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onShizukuStatusChanged' && call.arguments is Map) {
        _applyStatusMap(Map<dynamic, dynamic>.from(call.arguments as Map));
        statusVersion.value++;
      }
    });
  }

  void _applyStatusMap(Map<dynamic, dynamic> status) {
    _isAvailable = status['available'] == true;
    _permissionGranted = status['permissionGranted'] == true;
    _uid = (status['uid'] as num?)?.toInt() ?? -1;
    _lastError = status['error']?.toString();
    final msg =
        '[Shizuku] binder=$_isAvailable, permission=$_permissionGranted, uid=$_uid${_lastError != null && _lastError!.isNotEmpty ? ', err=$_lastError' : ''}';
    debugPrint(msg);
    _safeLog(msg);
  }

  Future<void> initialize() async {
    if (!Platform.isAndroid) {
      _isAvailable = false;
      _permissionGranted = false;
      _lastError = null;
      statusVersion.value++;
      return;
    }
    _bindNativeCallback();
    try {
      final status = await _channel.invokeMapMethod<String, dynamic>('shizukuStatus');
      if (status != null) _applyStatusMap(status);
    } catch (e) {
      debugPrint('Shizuku init error: $e');
      _isAvailable = false;
      _permissionGranted = false;
      _lastError = e.toString();
      _safeLog('[Shizuku] init error: $_lastError');
    }
    statusVersion.value++;
  }

  Future<bool> requestPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      final granted =
          await _channel.invokeMethod<bool>('shizukuRequestPermission') ?? false;
      await initialize();
      return granted && _permissionGranted;
    } catch (e) {
      debugPrint('Shizuku permission request error: $e');
      return false;
    }
  }

  Future<ProcessResult> execute(String executable, List<String> args) async {
    if (!Platform.isAndroid) {
      throw Exception('Shizuku is only supported on Android');
    }
    if (!isAvailable) {
      await initialize();
      if (!isAvailable) {
        throw Exception('Shizuku not available or permission not granted');
      }
    }

    final res = await _channel.invokeMapMethod<String, dynamic>('shizukuExec', {
      'executable': executable,
      'args': args,
    });

    final exitCode = (res?['exitCode'] as num?)?.toInt() ?? -1;
    final stdout = res?['stdout']?.toString() ?? '';
    final stderr = res?['stderr']?.toString() ?? '';

    return ProcessResult(0, exitCode, stdout, stderr);
  }

  Future<bool> trimBackgroundMemory() async {
    if (!isAvailable) return false;
    try {
      final res = await execute('sh', ['-c', 'am kill-all']);
      return res.exitCode == 0;
    } catch (e) {
      debugPrint('Shizuku trimBackgroundMemory error: $e');
      return false;
    }
  }

  /// Boosts Android OS build performance via Shizuku before heavy compilation:
  /// 1. Disables Android 12+ Phantom Process Killer (32 child process limit)
  /// 2. Whitelists QuantumIDE from Doze & App Standby CPU/network throttling
  /// 3. If running as root (`uid == 0`), lowers swappiness
  /// (Avoids `am kill-all` / `drop_caches` so the soft IME keyboard and hot build cache stay alive.)
  Future<void> boostForBuild() async {
    if (!Platform.isAndroid) return;
    if (!isAvailable) await initialize();

    final cmds = <String>[
      'device_config set_sync_disabled_for_tests persistent 2>/dev/null || true',
      'device_config put activity_manager max_phantom_processes 2147483647 2>/dev/null || true',
      'settings put global settings_enable_monitor_phantom_procs false 2>/dev/null || true',
      'dumpsys deviceidle whitelist +com.example.quantum_ide >/dev/null 2>&1 || true',
      'cmd appops set com.example.quantum_ide RUN_IN_BACKGROUND allow 2>/dev/null || true',
      'cmd appops set com.example.quantum_ide RUN_ANY_IN_BACKGROUND allow 2>/dev/null || true',
    ];
    if (_uid == 0) {
      cmds.add('sysctl -w vm.swappiness=20 >/dev/null 2>&1 || true');
    }
    final script = cmds.join('; ');

    if (isAvailable) {
      try {
        await execute('sh', ['-c', script]);
      } catch (e) {
        debugPrint('Shizuku boostForBuild failed: $e');
      }
      return;
    }

    // Shizuku is not available on many rooted devices (Magisk/KernelSU/APatch).
    // Fall back to plain `su` so the Phantom Process Killer is still disabled.
    for (final suBin in suCandidates) {
      try {
        if (suBin.startsWith('/') && !File(suBin).existsSync()) continue;
        final probe = await Process.run(suBin, ['-c', 'id'])
            .timeout(const Duration(seconds: 4));
        if (probe.exitCode != 0 ||
            !'${probe.stdout}'.contains('uid=0')) continue;

        final res = await Process.run(suBin, ['-c', script])
            .timeout(const Duration(seconds: 8));
        _safeLog(
          '[RootBoost] phantom killer disabled via $suBin (rc=${res.exitCode})',
        );
        break;
      } catch (e) {
        debugPrint('RootBoost via $suBin skipped: $e');
      }
    }
  }

  /// Runs a shell script with elevated privileges via Shizuku or Root (`su`).
  /// Used by Phantom Process Killer controls, Task Manager force-kill, and
  /// opt-in Root AI Agent mode.
  Future<({bool success, String method, String stdout, String stderr})>
      runPrivileged(
    String script, {
    Duration timeout = const Duration(seconds: 30),
  }) =>
          _runPrivilegedScript(script, timeout: timeout);

  /// Probes whether elevated execution (Shizuku or Root `su`) is available.
  Future<({bool available, String method})> probePrivilegedAccess() async {
    final res = await _runPrivilegedScript(
      'id -u',
      timeout: const Duration(seconds: 4),
    );
    if (res.success || res.method == 'Shizuku' || res.method == 'Root (su)') {
      return (available: true, method: res.method);
    }
    return (available: false, method: 'unavailable');
  }

  Future<({bool success, String method, String stdout, String stderr})>
      _runPrivilegedScript(
    String script, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    if (kIsWeb || !Platform.isAndroid) {
      return (success: false, method: 'unsupported', stdout: '', stderr: '');
    }
    if (!isAvailable) await initialize();
    if (isAvailable) {
      try {
        final res = await execute('sh', ['-c', script]).timeout(timeout);
        return (
          success: res.exitCode == 0,
          method: 'Shizuku',
          stdout: '${res.stdout}',
          stderr: '${res.stderr}',
        );
      } catch (e) {
        debugPrint('Shizuku privileged script error: $e');
      }
    }
    for (final suBin in suCandidates) {
      try {
        if (suBin.startsWith('/') && !File(suBin).existsSync()) continue;
        final probe = await Process.run(suBin, ['-c', 'id'])
            .timeout(const Duration(seconds: 4));
        if (probe.exitCode != 0 || !'${probe.stdout}'.contains('uid=0')) {
          continue;
        }
        final res = await Process.run(suBin, ['-c', script]).timeout(timeout);
        return (
          success: res.exitCode == 0,
          method: 'Root (su)',
          stdout: '${res.stdout}',
          stderr: '${res.stderr}',
        );
      } catch (_) {}
    }
    return (success: false, method: 'unavailable', stdout: '', stderr: '');
  }

  Future<PhantomProcessStatus> getPhantomProcessKillerStatus() async {
    if (kIsWeb || !Platform.isAndroid) {
      return const PhantomProcessStatus(
        supported: false,
        disabled: true,
        maxProcesses: 'N/A',
        monitorEnabled: 'false',
        source: 'desktop',
        note: 'Доступно только на Android 12+',
      );
    }
    final res = await _runPrivilegedScript(
      'echo "MAX=\$(device_config get activity_manager max_phantom_processes 2>/dev/null)"; '
      'echo "MON=\$(settings get global settings_enable_monitor_phantom_procs 2>/dev/null)"',
    );
    if (res.method == 'unavailable') {
      return const PhantomProcessStatus(
        supported: true,
        disabled: false,
        maxProcesses: '?',
        monitorEnabled: '?',
        source: 'Нет Shizuku/Root',
        note: 'Подключите Shizuku или Root, чтобы проверить и отключить лимит 32 процессов.',
      );
    }
    final maxMatch = RegExp(r'MAX=(.*)').firstMatch(res.stdout);
    final monMatch = RegExp(r'MON=(.*)').firstMatch(res.stdout);
    final maxVal = (maxMatch?.group(1) ?? '').trim();
    final monVal = (monMatch?.group(1) ?? '').trim();
    final parsedMax = int.tryParse(maxVal) ?? 32;
    final disabled = parsedMax >= 1000000 || monVal == 'false';
    return PhantomProcessStatus(
      supported: true,
      disabled: disabled,
      maxProcesses: maxVal.isEmpty ? 'default (32)' : maxVal,
      monitorEnabled: monVal.isEmpty ? 'default (true)' : monVal,
      source: res.method,
    );
  }

  Future<({bool success, String method, String detail})>
      setPhantomProcessKillerDisabled(bool disabled) async {
    if (kIsWeb || !Platform.isAndroid) {
      return (
        success: false,
        method: 'unsupported',
        detail: 'Требуется Android 12+',
      );
    }
    if (disabled) {
      final res = await _runPrivilegedScript(
        'device_config set_sync_disabled_for_tests persistent 2>/dev/null || true; '
        'device_config put activity_manager max_phantom_processes 2147483647; '
        'settings put global settings_enable_monitor_phantom_procs false; '
        'dumpsys deviceidle whitelist +com.example.quantum_ide >/dev/null 2>&1 || true; '
        'cmd appops set com.example.quantum_ide RUN_IN_BACKGROUND allow >/dev/null 2>&1 || true; '
        'cmd appops set com.example.quantum_ide RUN_ANY_IN_BACKGROUND allow >/dev/null 2>&1 || true',
      );
      return (
        success: res.success,
        method: res.method,
        detail: res.success
            ? 'Лимит 32 процессов отключён через ${res.method}.'
            : (res.method == 'unavailable'
                ? 'Не найден активный Shizuku или Root.'
                : res.stderr.trim()),
      );
    } else {
      final res = await _runPrivilegedScript(
        'device_config put activity_manager max_phantom_processes 32; '
        'settings put global settings_enable_monitor_phantom_procs true',
      );
      return (
        success: res.success,
        method: res.method,
        detail: res.success
            ? 'Восстановлен стандартный лимит Android через ${res.method}.'
            : res.stderr.trim(),
      );
    }
  }
}

class PhantomProcessStatus {
  const PhantomProcessStatus({
    required this.supported,
    required this.disabled,
    required this.maxProcesses,
    required this.monitorEnabled,
    required this.source,
    this.note,
  });

  final bool supported;
  final bool disabled;
  final String maxProcesses;
  final String monitorEnabled;
  final String source;
  final String? note;
}

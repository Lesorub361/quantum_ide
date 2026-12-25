import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:quantum_ide/core/constants/native_channels.dart';
import 'package:quantum_ide/core/providers/locale_provider.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/models/adb_device.dart';
import 'package:quantum_ide/models/optional_package.dart';
import 'runtime_service.dart';
import 'shizuku_bridge.dart';

class AdbDeviceState {
  final bool isChecking;
  final bool isUsbHostSupported;
  final List<Map<String, dynamic>> rawUsbDevices;
  final List<AdbDevice> devices;
  final AdbDevice? selectedDevice;
  final String? lastError;
  final DateTime? lastChecked;

  const AdbDeviceState({
    this.isChecking = false,
    this.isUsbHostSupported = true,
    this.rawUsbDevices = const [],
    this.devices = const [],
    this.selectedDevice,
    this.lastError,
    this.lastChecked,
  });

  bool get hasConnectedDevice => selectedDevice != null && selectedDevice!.isOnline;
  bool get hasAnyDevices => devices.isNotEmpty;

  AdbDeviceState copyWith({
    bool? isChecking,
    bool? isUsbHostSupported,
    List<Map<String, dynamic>>? rawUsbDevices,
    List<AdbDevice>? devices,
    AdbDevice? selectedDevice,
    bool clearSelectedDevice = false,
    String? lastError,
    DateTime? lastChecked,
  }) {
    return AdbDeviceState(
      isChecking: isChecking ?? this.isChecking,
      isUsbHostSupported: isUsbHostSupported ?? this.isUsbHostSupported,
      rawUsbDevices: rawUsbDevices ?? this.rawUsbDevices,
      devices: devices ?? this.devices,
      selectedDevice: clearSelectedDevice ? null : (selectedDevice ?? this.selectedDevice),
      lastError: lastError,
      lastChecked: lastChecked ?? this.lastChecked,
    );
  }
}

class AdbDeviceService extends StateNotifier<AdbDeviceState> {
  final Ref _ref;
  static const MethodChannel _nativeChannel = MethodChannel(NativeChannels.native);
  Timer? _pollingTimer;
  Timer? _fastBurstTimer;
  bool _isRefreshing = false;
  bool _hasInitialServerStarted = false;
  bool _adbPrepared = false;
  bool _privilegedCached = false;
  DateTime? _privilegedCheckedAt;

  bool get isRustAdbActive => !kIsWeb && QuantumCoreBridge.instance.isAvailable;

  // Lazy: do not spawn PRoot/adb start-server until devices panel or run flow requests it.
  AdbDeviceService(this._ref) : super(const AdbDeviceState());

  AppLocalizations get _l10n => _ref.read(localizationsProvider);

  List<Map<String, dynamic>> _parseUsbList(List<dynamic>? raw) {
    if (raw == null) return const [];
    return [for (final item in raw) if (item is Map) Map<String, dynamic>.from(item)];
  }

  Future<String> _restartAdbDaemon(RuntimeService runtime) async {
    if (!kIsWeb && Platform.isAndroid) {
      final res = await restartServer();
      return res;
    }
    return runtime.runCommand(
      'adb kill-server 2>/dev/null; sleep 0.5; timeout 5 adb start-server 2>/dev/null || true',
    );
  }

  Future<void> init() async {
    await _ensureAdbPrepared();
    await checkUsbHostSupport();
    await refreshDevices();
  }

  Future<void> _ensureAdbPrepared() async {
    if (_adbPrepared) return;
    _adbPrepared = true;
    final runtime = _ref.read(runtimeServiceProvider);
    try {
      await runtime.runCommand(
        'if [ -f /usr/bin/adb ]; then '
        'mkdir -p /root/android-sdk/platform-tools && '
        'cp -f /usr/bin/adb /root/android-sdk/platform-tools/adb && '
        'chmod +x /root/android-sdk/platform-tools/adb; '
        'fi 2>/dev/null || true'
      );
    } catch (_) {}
  }

  void startPolling({Duration interval = const Duration(seconds: 10)}) {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(interval, (_) => refreshDevices(silent: true));
  }

  void stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _fastBurstTimer?.cancel();
    _fastBurstTimer = null;
  }

  /// Starts a temporary 2s polling burst right after USB-OTG attach so the
  /// device appears instantaneously once the user taps OK on the RSA popup.
  void startFastConnectBurst({int checks = 20}) {
    _fastBurstTimer?.cancel();
    var remaining = checks;
    _fastBurstTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      remaining--;
      if (!mounted || remaining < 0) {
        timer.cancel();
        _fastBurstTimer = null;
        return;
      }
      await refreshDevices(silent: true);
      final hasPendingUsb = state.devices.any(
        (d) => d.isUsbBridged && (d.isUnauthorized || d.isOffline),
      );
      if (state.devices.any((d) => d.isUsbBridged && d.isOnline) && !hasPendingUsb) {
        timer.cancel();
        _fastBurstTimer = null;
      }
    });
  }

  /// Ensures a persistent `adb -P 5037 nodaemon server` is running on Android
  /// so `proot --kill-on-exit` cannot terminate ADB between commands.
  Future<bool> ensureAdbDaemonRunning() async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final ok = await _nativeChannel.invokeMethod<bool>('ensureAdbDaemon');
        if (ok == true) {
          _hasInitialServerStarted = true;
          return true;
        }
      } catch (e) {
        debugPrint('[AdbDeviceService] ensureAdbDaemon error: $e');
      }
    }
    return false;
  }

  /// Starts hardware-accelerated H.264 live screen mirroring backed by a Flutter GPU Texture.
  /// Returns `{textureId, width, height}` on Android, or `null` if unavailable.
  Future<Map<String, dynamic>?> startLiveVideoStream({
    required String deviceId,
    required int width,
    required int height,
    int bitRate = 4000000,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      await ensureAdbDaemonRunning();
      final res = await _nativeChannel.invokeMapMethod<String, dynamic>(
        'startAdbVideoStream',
        {
          'serial': deviceId,
          'width': width,
          'height': height,
          'bitRate': bitRate,
        },
      );
      return res;
    } catch (e) {
      debugPrint('[AdbDeviceService] startLiveVideoStream error: $e');
      return null;
    }
  }

  /// Stops the active H.264 live video stream and releases its GPU texture.
  Future<void> stopLiveVideoStream() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _nativeChannel.invokeMethod<bool>('stopAdbVideoStream');
    } catch (_) {}
  }

  /// Polls live H.264 stream statistics (`active`, `firstFrame`, `fps`, `fallback`, `width`, `height`).
  Future<Map<String, dynamic>?> getLiveVideoStats() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      return await _nativeChannel.invokeMapMethod<String, dynamic>('getAdbVideoStats');
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }

  /// Checks whether this device supports USB Host mode (OTG) and lists attached USB devices
  Future<void> checkUsbHostSupport({bool autoRequestPermission = true}) async {
    if (!Platform.isAndroid) {
      final supported = await Directory('/dev/bus/usb').exists();
      state = state.copyWith(isUsbHostSupported: supported);
      return;
    }

    try {
      final isSupported = await _nativeChannel.invokeMethod<bool>('isUsbHostSupported');
      final rawDevices = await _nativeChannel.invokeMethod<List<dynamic>>(
        'getConnectedUsbDevices',
        {'autoRequestPermission': autoRequestPermission},
      );

      state = state.copyWith(
        isUsbHostSupported: isSupported ?? true,
        rawUsbDevices: _parseUsbList(rawDevices),
      );
    } catch (e) {
      debugPrint('[AdbDeviceService] Error checking USB host: $e');
    }
  }

  /// Explicitly requests USB OTG permission and starts the native USB-to-ADB bridge
  Future<String> connectUsbOtg() async {
    if (kIsWeb || !Platform.isAndroid) {
      await refreshDevices();
      return _l10n.adbUsbCheckDone;
    }
    try {
      await ensureAdbDaemonRunning();
      final parsedList = _parseUsbList(
        await _nativeChannel.invokeMethod<List<dynamic>>('connectUsbOtg'),
      );
      state = state.copyWith(rawUsbDevices: parsedList);
      await Future.delayed(const Duration(milliseconds: 350));
      await refreshDevices();
      startFastConnectBurst();

      if (parsedList.isEmpty) return _l10n.adbNoUsbDevices;
      final adbCapable = parsedList.where((d) => d['hasAdbInterface'] == true);
      if (adbCapable.isEmpty) return _l10n.adbUsbDebuggingDisabled;
      if (adbCapable.any((d) => d['hasPermission'] != true)) {
        return _l10n.adbUsbConfirmPermission;
      }
      return _l10n.adbUsbOtgActive;
    } catch (e) {
      return _l10n.adbUsbOtgError(e.toString());
    }
  }

  /// Refreshes ADB device list via Rust smart-socket client (CLI fallback).
  Future<void> refreshDevices({bool silent = false}) async {
    if (_isRefreshing) return;
    _isRefreshing = true;

    if (!silent) {
      state = state.copyWith(isChecking: true, lastError: null);
    }

    final runtime = _ref.read(runtimeServiceProvider);
    try {
      if (!kIsWeb && Platform.isAndroid) {
        await ensureAdbDaemonRunning();
      }
      await checkUsbHostSupport(autoRequestPermission: !silent);

      List<AdbDevice> parsed = [];
      String rawOutput = '';
      bool usedRust = false;

      if (isRustAdbActive) {
        final rustDevices = await QuantumCoreBridge.instance.adbDevices();
        if (rustDevices != null) {
          usedRust = true;
          parsed = rustDevices
              .map(
                (d) => AdbDevice(
                  id: d.id,
                  status: AdbDeviceStatus.fromString(d.status),
                  model: d.model,
                  product: d.product,
                  device: d.device,
                  transportId: d.transportId,
                  connectionType: (d.id.startsWith('127.0.0.1:') ||
                          d.id.startsWith('localhost:') ||
                          d.usb)
                      ? AdbConnectionType.usb
                      : (d.id.startsWith('emulator-')
                            ? AdbConnectionType.emulator
                            : AdbConnectionType.wifi),
                ),
              )
              .toList();
          rawOutput = parsed.map((d) => '${d.id}\t${d.status.name}').join('\n');
        }
      }

      if (!usedRust) {
        await _ensureAdbPrepared();
        if (!_hasInitialServerStarted || !silent) {
          _hasInitialServerStarted = true;
          await runtime.runCommand('timeout 4 adb start-server 2>/dev/null || true');
        }
        rawOutput = await runtime
            .runCommand('timeout 4 adb devices -l 2>/dev/null || true')
            .catchError((_) => '');
      }

      // Connect USB-OTG bridges that are missing or stuck in offline state
      bool connectedNewBridge = false;
      for (final usbDev in state.rawUsbDevices) {
        final bridgeActive = usbDev['bridgeActive'] == true;
        final bridgeAddr = (usbDev['bridgeAddress'] ?? '').toString().trim();
        if (!bridgeActive || bridgeAddr.isEmpty) continue;
        final existing = parsed.where((d) => d.id == bridgeAddr).toList();
        final isUnauthorized = existing.any((d) => d.isUnauthorized);
        final isMissing = existing.isEmpty && !rawOutput.contains(bridgeAddr);
        final isStuckOffline =
            existing.any((d) => d.isOffline) ||
            RegExp('(^|\\n)${RegExp.escape(bridgeAddr)}\\s+offline').hasMatch(rawOutput);
        if (isUnauthorized) {
          // Do NOT disconnect/reconnect while RSA popup is pending on the phone.
          continue;
        }
        if (isMissing) {
          if (isRustAdbActive) {
            await QuantumCoreBridge.instance.adbConnect(bridgeAddr);
          } else {
            await runtime.runCommand('timeout 3 adb connect $bridgeAddr 2>/dev/null || true');
          }
          connectedNewBridge = true;
        } else if (isStuckOffline) {
          if (isRustAdbActive) {
            await QuantumCoreBridge.instance.adbDisconnect(bridgeAddr);
            await Future.delayed(const Duration(milliseconds: 200));
            await QuantumCoreBridge.instance.adbConnect(bridgeAddr);
          } else {
            await runtime.runCommand(
              'adb disconnect $bridgeAddr 2>/dev/null; sleep 0.2; timeout 3 adb connect $bridgeAddr 2>/dev/null || true',
            );
          }
          connectedNewBridge = true;
        }
      }

      if (connectedNewBridge) {
        if (isRustAdbActive) {
          final refreshed = await QuantumCoreBridge.instance.adbDevices();
          if (refreshed != null) {
            parsed = refreshed
                .map(
                  (d) => AdbDevice(
                    id: d.id,
                    status: AdbDeviceStatus.fromString(d.status),
                    model: d.model,
                    product: d.product,
                    device: d.device,
                    transportId: d.transportId,
                    connectionType: (d.id.startsWith('127.0.0.1:') ||
                            d.id.startsWith('localhost:') ||
                            d.usb)
                        ? AdbConnectionType.usb
                        : (d.id.startsWith('emulator-')
                              ? AdbConnectionType.emulator
                              : AdbConnectionType.wifi),
                  ),
                )
                .toList();
          }
        } else {
          rawOutput = await runtime
              .runCommand('timeout 4 adb devices -l 2>/dev/null || true')
              .catchError((_) => '');
          parsed = [];
        }
      }

      if (!usedRust && parsed.isEmpty && rawOutput.trim().isNotEmpty) {
        for (final line in rawOutput.split('\n')) {
          final trimmed = line.trim();
          if (trimmed.isEmpty ||
              trimmed.startsWith('List of devices') ||
              trimmed.startsWith('* daemon')) {
            continue;
          }
          final device = AdbDevice.fromAdbLine(trimmed);
          if (device.id.isNotEmpty) parsed.add(device);
        }
      }

      // Enrich USB-bridged device names from UsbManager metadata
      parsed = [
        for (var device in parsed)
          () {
            if (device.model.isEmpty) {
              final matchingUsb = state.rawUsbDevices
                  .where((u) => u['bridgeAddress'] == device.id)
                  .toList();
              if (matchingUsb.isNotEmpty) {
                final mfg = (matchingUsb.first['manufacturer'] ?? '').toString().trim();
                final prod = (matchingUsb.first['product'] ?? '').toString().trim();
                final combined = '$mfg $prod'.trim();
                if (combined.isNotEmpty) {
                  device = device.copyWith(model: combined);
                }
              }
            }
            return device;
          }(),
      ];

      if (silent &&
          parsed.isEmpty &&
          state.devices.isNotEmpty &&
          state.rawUsbDevices.any((u) => u['bridgeActive'] == true)) {
        _isRefreshing = false;
        return;
      }

      // Enrich online devices (Android version, model, battery) in ONE fast call
      final enriched = <AdbDevice>[];
      for (final dev in parsed) {
        if (dev.isOnline) {
          try {
            const infoCmd =
                'echo "V=\$(getprop ro.build.version.release 2>/dev/null)"; '
                'echo "M=\$(getprop ro.product.model 2>/dev/null)"; '
                'echo "B=\$(dumpsys battery 2>/dev/null | awk \'/level:/{print \$2; exit}\')"';
            String? out;
            if (isRustAdbActive) {
              final r = await QuantumCoreBridge.instance.adbShell(
                serial: dev.id,
                command: infoCmd,
                timeoutMs: 2500,
              );
              if (r != null && r.ok) out = r.output;
            }
            out ??= await runtime.runCommand(
              'timeout 2 adb -s ${dev.id} shell \'$infoCmd\' 2>/dev/null || true',
            );
            final ver = RegExp(r'^V=(.*)$', multiLine: true).firstMatch(out)?.group(1)?.trim() ?? '';
            final mod = RegExp(r'^M=(.*)$', multiLine: true).firstMatch(out)?.group(1)?.trim() ?? '';
            final batRaw = RegExp(r'^B=(\d+)$', multiLine: true).firstMatch(out)?.group(1)?.trim() ?? '';
            final bat = int.tryParse(batRaw);
            enriched.add(
              dev.copyWith(
                model: (dev.model.isEmpty && mod.isNotEmpty) ? mod : dev.model,
                androidVersion: ver.isNotEmpty ? 'Android $ver' : null,
                batteryLevel: bat,
              ),
            );
          } catch (_) {
            enriched.add(dev);
          }
        } else {
          enriched.add(dev);
        }
      }

      AdbDevice? newSelected = state.selectedDevice;
      if (enriched.isNotEmpty) {
        // Keep current selected if still present, otherwise prefer USB-bridged phone first
        final stillExists = enriched.any((d) => d.id == newSelected?.id);
        if (!stillExists) {
          newSelected = enriched.firstWhere(
            (d) => d.isUsbBridged && d.isOnline,
            orElse: () => enriched.firstWhere(
              (d) => d.isUsbBridged,
              orElse: () => enriched.firstWhere(
                (d) => d.isOnline,
                orElse: () => enriched.first,
              ),
            ),
          );
        } else {
          newSelected = enriched.firstWhere((d) => d.id == newSelected?.id);
        }
      } else {
        newSelected = null;
      }

      state = state.copyWith(
        isChecking: false,
        devices: enriched,
        selectedDevice: newSelected,
        clearSelectedDevice: enriched.isEmpty,
        lastChecked: DateTime.now(),
      );

      if (enriched.any((d) => d.isUsbBridged && d.isUnauthorized) &&
          _fastBurstTimer == null) {
        startFastConnectBurst(checks: 20);
      }
    } catch (e) {
      state = state.copyWith(
        isChecking: false,
        lastError: e.toString(),
        lastChecked: DateTime.now(),
      );
    } finally {
      _isRefreshing = false;
    }
  }

  void selectDevice(AdbDevice? device) {
    state = state.copyWith(selectedDevice: device, clearSelectedDevice: device == null);
  }

  String _formatAdbError(String raw) {
    final clean = raw
        .replaceFirst(RegExp(r'^Exception:\s*'), '')
        .replaceFirst(RegExp(r'^Command failed \(exit code \d+\):\s*'), '')
        .trim();

    if (clean.contains('protocol fault')) return _l10n.adbProtocolFault;
    if (clean.contains('failed to connect') ||
        clean.contains('Connection refused') ||
        clean.contains('timed out') ||
        clean.contains('Connection reset')) {
      return _l10n.adbConnectFailedDetail(clean);
    }
    if (clean.contains('unknown command pair') || clean.contains('unknown command')) {
      return _l10n.adbOutdatedNoPair;
    }
    return clean;
  }

  /// Upgrades ADB binary in proot container to modern static ARM64 (Platform-Tools 35.0.2)
  Future<String> upgradeAdbBinary() async {
    final runtime = _ref.read(runtimeServiceProvider);
    try {
      await runtime.runCommand(
        'mkdir -p /tmp/adb_up && '
        '(curl -k -fL --retry 2 -o /tmp/adb_up/tools.zip "https://github.com/lzhiyong/android-sdk-tools/releases/download/35.0.2/android-sdk-tools-static-aarch64.zip" || '
        'wget --no-check-certificate -qO /tmp/adb_up/tools.zip "https://github.com/lzhiyong/android-sdk-tools/releases/download/35.0.2/android-sdk-tools-static-aarch64.zip") && '
        'unzip -qo /tmp/adb_up/tools.zip "platform-tools/adb" -d /tmp/adb_up && '
        'cp -f /tmp/adb_up/platform-tools/adb /usr/bin/adb && '
        'chmod +x /usr/bin/adb && '
        'rm -rf /tmp/adb_up && '
        'adb kill-server 2>/dev/null; sleep 0.5; adb start-server 2>/dev/null || true'
      );
      final ver = await runtime.runCommand('adb version 2>&1 || true');
      return _l10n.adbUpgradeSuccess(ver.trim());
    } catch (e) {
      return _l10n.adbUpgradeError(e.toString());
    }
  }

  String _stripAdbDaemonLines(String raw) => raw
      .split('\n')
      .where((l) => !l.trim().startsWith('* daemon '))
      .join('\n')
      .trim();

  /// Connect to device via Wi-Fi ADB (e.g. `192.168.1.100:5555`)
  Future<String> connectWifi(String ipAndPort) async {
    final clean = ipAndPort.trim();
    if (clean.isEmpty) return _l10n.adbEnterIpPort;

    final runtime = _ref.read(runtimeServiceProvider);
    try {
      if (!kIsWeb && Platform.isAndroid) {
        await ensureAdbDaemonRunning();
      }
      String cleanRes = '';
      if (isRustAdbActive) {
        final rustConn = await QuantumCoreBridge.instance.adbConnect(clean);
        if (rustConn != null && rustConn.ok) {
          cleanRes = _stripAdbDaemonLines(rustConn.output);
          if (cleanRes.contains('connected to') || cleanRes.contains('already connected')) {
            await refreshDevices();
            return '✅ $cleanRes';
          }
        }
      }
      if (cleanRes.isEmpty) {
        if (kIsWeb || !Platform.isAndroid) {
          await runtime.runCommand('timeout 5 adb start-server >/dev/null 2>&1 || true');
        }
        var res = await runtime.runCommand('timeout 10 adb connect $clean 2>&1 || true');
        if (res.contains('command not found') || res.contains('adb: not found')) {
          await fixAdbEnvironment();
          res = await runtime.runCommand('timeout 10 adb connect $clean 2>&1 || true');
        }
        cleanRes = _stripAdbDaemonLines(res);
      }
      if (cleanRes.contains('connected to') || cleanRes.contains('already connected')) {
        await refreshDevices();
        return '✅ $cleanRes';
      }

      // Auto-heal on protocol fault, broken server, or silent timeout
      if (cleanRes.contains('protocol fault') ||
          cleanRes.contains('cannot connect') ||
          cleanRes.contains('failed') ||
          cleanRes.isEmpty) {
        await _restartAdbDaemon(runtime);
        String retry = '';
        if (isRustAdbActive) {
          final rustRetry = await QuantumCoreBridge.instance.adbConnect(clean);
          if (rustRetry != null && rustRetry.ok) {
            retry = _stripAdbDaemonLines(rustRetry.output);
          }
        }
        if (retry.isEmpty) {
          retry = _stripAdbDaemonLines(
            await runtime.runCommand('timeout 10 adb connect $clean 2>&1 || true'),
          );
        }
        await refreshDevices();
        if (retry.contains('connected to') || retry.contains('already connected')) {
          return '✅ $retry';
        }
        final msg = _formatAdbError(retry.isNotEmpty ? retry : cleanRes);
        return msg.isNotEmpty ? msg : _l10n.adbWifiTimeout(clean);
      }
      await refreshDevices();
      final msg = _formatAdbError(cleanRes);
      return msg.isNotEmpty ? msg : _l10n.adbResponsePrefix(cleanRes);
    } catch (e) {
      try {
        await _restartAdbDaemon(runtime);
      } catch (_) {}
      return _formatAdbError(e.toString());
    }
  }

  /// Pair device via Wi-Fi ADB with pairing code (Android 11+)
  Future<String> pairWifi(String ipAndPort, String pairingCode) async {
    final cleanIp = ipAndPort.trim();
    final cleanCode = pairingCode.trim();
    if (cleanIp.isEmpty || cleanCode.isEmpty) {
      return _l10n.adbEnterIpPortAndCode;
    }

    final runtime = _ref.read(runtimeServiceProvider);
    try {
      await runtime.runCommand('timeout 5 adb start-server >/dev/null 2>&1 || true');
      var res = await runtime.runCommand('timeout 12 adb pair $cleanIp $cleanCode 2>&1 || true');
      if (res.contains('command not found') || res.contains('adb: not found')) {
        await fixAdbEnvironment();
        res = await runtime.runCommand('timeout 12 adb pair $cleanIp $cleanCode 2>&1 || true');
      }
      final cleanRes = _stripAdbDaemonLines(res);
      if (cleanRes.contains('Successfully paired') || cleanRes.contains('paired to')) {
        await refreshDevices();
        return _l10n.adbPairedSuccess;
      }

      // If adb is too old and lacks 'pair' command (Ubuntu 20.04 default), auto-upgrade adb
      if (cleanRes.contains('unknown command pair') || cleanRes.contains('unknown command')) {
        try {
          await upgradeAdbBinary();
          final retry = _stripAdbDaemonLines(
            await runtime.runCommand('timeout 12 adb pair $cleanIp $cleanCode 2>&1 || true'),
          );
          await refreshDevices();
          if (retry.contains('Successfully paired') || retry.contains('paired to')) {
            return _l10n.adbPairedSuccess;
          }
          return _formatAdbError(retry.isNotEmpty ? retry : cleanRes);
        } catch (_) {}
      }

      if (cleanRes.contains('protocol fault') || cleanRes.contains('failed') || cleanRes.isEmpty) {
        await _restartAdbDaemon(runtime);
        final retry = _stripAdbDaemonLines(
          await runtime.runCommand('timeout 12 adb pair $cleanIp $cleanCode 2>&1 || true'),
        );
        await refreshDevices();
        if (retry.contains('Successfully paired') || retry.contains('paired to')) {
          return _l10n.adbPairedSuccess;
        }
        final msg = _formatAdbError(retry.isNotEmpty ? retry : cleanRes);
        return msg.isNotEmpty ? msg : _l10n.adbPairTimeout(cleanIp);
      }
      await refreshDevices();
      final msg = _formatAdbError(cleanRes);
      return msg.isNotEmpty ? msg : _l10n.adbResponsePrefix(cleanRes);
    } catch (e) {
      try {
        await _restartAdbDaemon(runtime);
      } catch (_) {}
      return _formatAdbError(e.toString());
    }
  }

  /// Disconnect Wi-Fi device
  Future<String> disconnectWifi(String target) async {
    final runtime = _ref.read(runtimeServiceProvider);
    try {
      if (!kIsWeb && Platform.isAndroid) {
        await ensureAdbDaemonRunning();
      }
      String res = '';
      if (isRustAdbActive) {
        final r = await QuantumCoreBridge.instance.adbDisconnect(target);
        if (r != null && r.ok) {
          res = r.output;
        }
      }
      if (res.isEmpty) {
        res = await runtime.runCommand('adb disconnect $target 2>&1 || true');
      }
      await refreshDevices();
      return res.trim();
    } catch (e) {
      return e.toString();
    }
  }

  /// Reconnects offline or stalled device by kicking transport and re-connecting
  Future<String> reconnectDevice(String deviceId) async {
    final runtime = _ref.read(runtimeServiceProvider);
    try {
      if (!kIsWeb && Platform.isAndroid) {
        await ensureAdbDaemonRunning();
      }
      if (isRustAdbActive) {
        await QuantumCoreBridge.instance.adbDisconnect(deviceId);
        await Future.delayed(const Duration(milliseconds: 250));
        await QuantumCoreBridge.instance.adbConnect(deviceId);
      } else {
        await runtime.runCommand(
          'adb reconnect offline 2>/dev/null; adb disconnect $deviceId 2>/dev/null; sleep 0.3; adb connect $deviceId 2>&1 || true',
        );
      }
      await refreshDevices();
      startFastConnectBurst();
      return _l10n.adbReconnectDone(deviceId);
    } catch (e) {
      return e.toString();
    }
  }

  /// Extracts foreground app component from `dumpsys window` output.
  static String? extractForegroundFocus(String rawDumpsys) {
    final currentMatch = RegExp(
      r'mCurrentFocus=Window\{[^\s}]+\s+[^\s}]+\s+([^}\s]+)\}',
    ).firstMatch(rawDumpsys);
    final current = currentMatch?.group(1)?.trim();
    if (current != null &&
        current.isNotEmpty &&
        current != 'null' &&
        !current.contains('PopupWindow:')) {
      return current;
    }
    final appMatch = RegExp(
      r'mFocusedApp=ActivityRecord\{[^\s}]+\s+[^\s}]+\s+([^\s}]+)',
    ).firstMatch(rawDumpsys);
    final app = appMatch?.group(1)?.trim();
    if (app != null && app.isNotEmpty && app != 'null') {
      return app;
    }
    return null;
  }

  /// Restarts ADB server (persistent native daemon on Android)
  Future<String> restartServer() async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final ok = await _nativeChannel.invokeMethod<bool>('restartAdbDaemon') ?? false;
        await refreshDevices();
        return ok ? _l10n.adbServerRestarted : 'Failed to restart ADB daemon';
      } catch (e) {
        return e.toString();
      }
    }
    final runtime = _ref.read(runtimeServiceProvider);
    try {
      final res = await runtime.runCommand('adb kill-server 2>/dev/null; sleep 0.5; adb start-server 2>&1 || true');
      await refreshDevices();
      return res.trim().isNotEmpty ? res.trim() : _l10n.adbServerRestarted;
    } catch (e) {
      return e.toString();
    }
  }

  /// Installs APK to selected device and reliably launches the main activity.
  Future<String> installAndRun({
    required String apkPath,
    String? packageName,
    String? activityName,
    String? deviceId,
  }) async {
    final targetId = deviceId ?? state.selectedDevice?.id;
    if (targetId == null) return _l10n.adbNoTargetDevice;

    final resolvedPkg = (packageName != null && packageName.isNotEmpty)
        ? packageName
        : await detectPackageNameForApk(apkPath);

    final runtime = _ref.read(runtimeServiceProvider);
    if (!kIsWeb && Platform.isAndroid) {
      await ensureAdbDaemonRunning();
    }
    final guestApkPath = runtime.toProotPath(apkPath);

    String installOutput;
    try {
      installOutput = (await runtime.runCommand(
        'adb -s $targetId install -r -t "$guestApkPath" 2>&1',
      )).trim();
    } catch (e) {
      final err = e.toString();
      if (err.contains('INSTALL_FAILED_USER_RESTRICTED')) {
        return _l10n.adbXiaomiRestricted;
      }
      return err;
    }

    if (installOutput.contains('INSTALL_FAILED_USER_RESTRICTED')) {
      return _l10n.adbXiaomiRestricted;
    }
    if (!installOutput.contains('Success')) {
      return installOutput;
    }

    if (resolvedPkg == null || resolvedPkg.isEmpty) {
      return 'Success (установлено, но имя пакета не определено — откройте приложение на экране телефона)';
    }

    Future<String> runTargetShell(String shellCmd, {int timeoutMs = 6000}) async {
      if (isRustAdbActive) {
        final r = await QuantumCoreBridge.instance.adbShell(
          serial: targetId,
          command: shellCmd,
          timeoutMs: timeoutMs,
        );
        if (r != null && r.ok) return r.output;
      }
      try {
        return await runtime.runCommand(
          'timeout ${(timeoutMs / 1000).ceil()} adb -s $targetId shell \'$shellCmd\' 2>&1 || true',
        );
      } catch (e) {
        return e.toString();
      }
    }

    var launchOut = '';
    if (activityName != null && activityName.isNotEmpty) {
      launchOut = await runTargetShell('am start -n "$resolvedPkg/$activityName"');
    } else {
      launchOut = await runTargetShell(
        'monkey -p "$resolvedPkg" -c android.intent.category.LAUNCHER 1',
      );
      if (launchOut.contains('No activities found') ||
          launchOut.contains('Error') ||
          launchOut.contains('aborted') ||
          !launchOut.contains('Events injected')) {
        final resolvedComp = (await runTargetShell(
          'cmd package resolve-activity --brief "$resolvedPkg" 2>/dev/null | tail -n 1',
        )).trim();
        if (resolvedComp.contains('/') && !resolvedComp.contains('No activity')) {
          launchOut = await runTargetShell('am start -n "$resolvedComp"');
        }
      }
    }

    if (launchOut.contains('Error') && !launchOut.contains('Starting:')) {
      return 'Success (установлено $resolvedPkg, но запуск не удался: ${launchOut.trim()})';
    }
    return 'Success — запущено $resolvedPkg';
  }

  /// Installs any compiled APK directly onto this phone (host device) via Android PackageInstaller
  Future<String> installApkOnHostPhone(String prootApkPath, {bool launchAfterInstall = true}) async {
    if (!Platform.isAndroid) return _l10n.adbHostInstallAndroidOnly;
    try {
      final filesDir = await _nativeChannel.invokeMethod<String>('getFilesDir') ??
          '/data/user/0/com.example.quantum_ide/files';
      String hostPath = prootApkPath;
      if (prootApkPath.startsWith('/root/projects/external/')) {
        hostPath = prootApkPath.replaceFirst('/root/projects/external/', '/storage/emulated/0/QuantumIDE/');
      } else if (prootApkPath.startsWith('/sdcard/')) {
        hostPath = prootApkPath.replaceFirst('/sdcard/', '/storage/emulated/0/');
      } else if (prootApkPath.startsWith('/root/projects/')) {
        hostPath = prootApkPath.replaceFirst('/root/projects/', '$filesDir/projects/');
      } else if (!prootApkPath.startsWith('/data/') && !prootApkPath.startsWith('/storage/')) {
        hostPath = '$filesDir/rootfs/ubuntu$prootApkPath';
      }

      await _nativeChannel.invokeMethod('installApk', {
        'apkPath': hostPath,
        'launchAfterInstall': launchAfterInstall,
      });
      return _l10n.adbHostInstallLaunched(prootApkPath);
    } catch (e) {
      return e.toString();
    }
  }

  /// Pure static scanner reusable from unit tests (scans root `*.apk`,
  /// `.quantum_android_apk/`, `android/app/build/outputs/apk/`, Flutter APK outputs).
  static List<String> scanApkFilesInDirectories(List<String> projectDirs) {
    final found = <({String path, DateTime modified})>[];
    final seen = <String>{};

    void addIfExists(String path) {
      final normalized = p.normalize(path);
      if (seen.contains(normalized)) return;
      final f = File(normalized);
      if (!f.existsSync()) return;
      try {
        final st = f.statSync();
        if (st.size > 0) {
          seen.add(normalized);
          found.add((path: normalized, modified: st.modified));
        }
      } catch (_) {}
    }

    void scanDirRecursive(String dirPath) {
      final d = Directory(dirPath);
      if (!d.existsSync()) return;
      try {
        for (final entity in d.listSync(recursive: true, followLinks: false)) {
          if (entity is File && entity.path.toLowerCase().endsWith('.apk')) {
            addIfExists(entity.path);
          }
        }
      } catch (_) {}
    }

    for (final projectDir in projectDirs) {
      if (projectDir.isEmpty) continue;
      final rootDir = Directory(projectDir);
      if (!rootDir.existsSync()) continue;
      // 1. Root-level APKs (e.g. fff.apk, app-debug.apk, app-release.apk)
      try {
        for (final entity in rootDir.listSync(followLinks: false)) {
          if (entity is File && entity.path.toLowerCase().endsWith('.apk')) {
            addIfExists(entity.path);
          }
        }
      } catch (_) {}
      // 2. Standard Flutter & Gradle & Quantum WebView APK output dirs
      for (final sub in const [
        'build/app/outputs/flutter-apk',
        'app/build/outputs/apk',
        'android/app/build/outputs/apk',
        '.quantum_android_apk/app/build/outputs/apk',
      ]) {
        scanDirRecursive(p.join(projectDir, sub));
      }
    }

    found.sort((a, b) => b.modified.compareTo(a.modified));
    return found.map((e) => e.path).toList();
  }

  /// Finds all compiled .apk files in the current workspace and host projects folder
  Future<List<String>> findCompiledApks({String? workspacePath}) async {
    final dirs = <String>[
      if (workspacePath != null && workspacePath.isNotEmpty) workspacePath,
    ];
    try {
      final runtime = _ref.read(runtimeServiceProvider);
      final hostProjects = Directory(p.join(runtime.appDirectory, 'projects'));
      if (hostProjects.existsSync()) {
        for (final entity in hostProjects.listSync(followLinks: false)) {
          if (entity is Directory && !entity.path.endsWith('/external')) {
            dirs.add(entity.path);
          }
        }
      }
    } catch (_) {}
    final legacyProjects = Directory('/root/projects');
    if (legacyProjects.existsSync()) {
      try {
        for (final entity in legacyProjects.listSync(followLinks: false)) {
          if (entity is Directory && !entity.path.endsWith('/external')) {
            dirs.add(entity.path);
          }
        }
      } catch (_) {}
    }
    return scanApkFilesInDirectories(dirs);
  }

  /// Resolves the project root directory from an APK or project path.
  static String resolveProjectRootForApk(String apkOrProjectPath) {
    final normalized = p.normalize(apkOrProjectPath).replaceAll('\\', '/');
    for (final marker in const [
      '/.quantum_android_apk/',
      '/android/app/build/',
      '/app/build/',
      '/build/',
    ]) {
      final idx = normalized.indexOf(marker);
      if (idx > 0) return normalized.substring(0, idx);
    }
    if (normalized.toLowerCase().endsWith('.apk')) {
      return p.dirname(normalized).replaceAll('\\', '/');
    }
    return normalized;
  }

  /// Automatically detects Android package name (applicationId) from a project or APK path.
  Future<String?> detectPackageNameForApk(String apkOrProjectPath) async {
    // 1. Native Android PackageManager archive inspection (fast & works for ANY APK!)
    if (!kIsWeb &&
        Platform.isAndroid &&
        apkOrProjectPath.toLowerCase().endsWith('.apk') &&
        File(apkOrProjectPath).existsSync()) {
      try {
        final nativePkg = await _nativeChannel.invokeMethod<String>(
          'getApkPackageName',
          {'apkPath': apkOrProjectPath},
        );
        if (nativePkg != null && nativePkg.trim().isNotEmpty) {
          return nativePkg.trim();
        }
      } catch (_) {}
    }

    // 2. Fallback: scan Gradle / Manifest files (including .quantum_android_apk/)
    final projectDir = resolveProjectRootForApk(apkOrProjectPath);
    final candidates = [
      '$projectDir/android/app/build.gradle.kts',
      '$projectDir/android/app/build.gradle',
      '$projectDir/app/build.gradle.kts',
      '$projectDir/app/build.gradle',
      '$projectDir/.quantum_android_apk/app/build.gradle.kts',
      '$projectDir/.quantum_android_apk/app/build.gradle',
    ];

    for (final path in candidates) {
      final f = File(path);
      if (f.existsSync()) {
        try {
          final content = await f.readAsString();
          final match = RegExp(r'''applicationId\s*=?\s*["']([a-zA-Z0-9_.]+)["']''').firstMatch(content);
          if (match != null) return match.group(1);
        } catch (_) {}
      }
    }

    final manifests = [
      '$projectDir/android/app/src/main/AndroidManifest.xml',
      '$projectDir/app/src/main/AndroidManifest.xml',
      '$projectDir/.quantum_android_apk/app/src/main/AndroidManifest.xml',
    ];
    for (final path in manifests) {
      final f = File(path);
      if (f.existsSync()) {
        try {
          final content = await f.readAsString();
          final match = RegExp(r'''package\s*=\s*["']([a-zA-Z0-9_.]+)["']''').firstMatch(content);
          if (match != null) return match.group(1);
        } catch (_) {}
      }
    }
    return null;
  }

  /// Takes screenshot from target device and saves it to local workspace
  Future<String> takeScreenshot({String? localDestPath, String? deviceId}) async {
    final targetId = deviceId ?? state.selectedDevice?.id;
    if (targetId == null) throw Exception(_l10n.adbNoTargetDevice);

    final runtime = _ref.read(runtimeServiceProvider);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final dest = localDestPath ?? p.join(runtime.filesDir, 'tmp', 'screenshot_$timestamp.png');
    await File(dest).parent.create(recursive: true);

    final fastFrame = await captureScreenFrame(deviceId: targetId);
    if (fastFrame != null && fastFrame.isNotEmpty) {
      await File(dest).writeAsBytes(fastFrame, flush: true);
      return dest;
    }

    final guestDest = runtime.toProotPath(dest);
    final cmd = 'adb -s $targetId shell screencap -p /data/local/tmp/quantum_screen.png && adb -s $targetId pull /data/local/tmp/quantum_screen.png "$guestDest" && adb -s $targetId shell rm -f /data/local/tmp/quantum_screen.png';
    await runtime.runCommand(cmd);

    if (!await File(dest).exists()) {
      throw Exception('Failed to save screenshot from device');
    }
    return dest;
  }

  /// Dumps UIAutomator XML from target device (Rust fast path + CLI fallback)
  Future<String> dumpUiHierarchy({String? deviceId}) async {
    final targetId = deviceId ?? state.selectedDevice?.id;
    if (targetId == null) throw Exception(_l10n.adbNoTargetDevice);

    if (isRustAdbActive) {
      final res = await QuantumCoreBridge.instance.adbUiDump(serial: targetId);
      if (res != null && res.ok && res.output.contains('<hierarchy')) {
        return res.output;
      }
    }

    final runtime = _ref.read(runtimeServiceProvider);
    final hostPath = p.join(
      runtime.filesDir,
      'tmp',
      'quantum_window_dump_${DateTime.now().millisecondsSinceEpoch}.xml',
    );
    await File(hostPath).parent.create(recursive: true);
    final guestPath = runtime.toProotPath(hostPath);

    final cmd = 'adb -s $targetId shell uiautomator dump /data/local/tmp/quantum_ui.xml && adb -s $targetId pull /data/local/tmp/quantum_ui.xml "$guestPath" && adb -s $targetId shell rm -f /data/local/tmp/quantum_ui.xml';
    await runtime.runCommand(cmd);

    final f = File(hostPath);
    if (await f.exists()) {
      final content = await f.readAsString();
      await f.delete().catchError((_) => f);
      return content;
    }
    if (!kIsWeb && Platform.isAndroid) {
      final priv = await ShizukuBridge.instance.runPrivileged(
        'uiautomator dump /data/local/tmp/quantum_ui.xml >/dev/null 2>&1 && '
        'cat /data/local/tmp/quantum_ui.xml; '
        'rm -f /data/local/tmp/quantum_ui.xml 2>/dev/null || true',
        timeout: const Duration(seconds: 12),
      );
      if (priv.stdout.contains('<hierarchy')) {
        _privilegedCached = true;
        return priv.stdout;
      }
    }
    throw Exception('Failed to dump UI hierarchy');
  }

  /// Runs a shell command on the connected ADB device, falling back to local
  /// Shizuku or Magisk/KernelSU Root (`su`) when no external ADB target is online.
  Future<({bool ok, String method, String output})> runTargetShell(
    String shellCmd, {
    String? deviceId,
    int timeoutMs = 8000,
  }) async {
    final targetId = deviceId ?? state.selectedDevice?.id;
    if (targetId != null && state.hasConnectedDevice) {
      if (isRustAdbActive) {
        final r = await QuantumCoreBridge.instance.adbShell(
          serial: targetId,
          command: shellCmd,
          timeoutMs: timeoutMs,
        );
        if (r != null && r.ok) {
          return (ok: true, method: 'ADB ($targetId)', output: r.output);
        }
      }
      try {
        final secs = (timeoutMs / 1000).ceil().clamp(2, 120);
        final escaped = shellCmd.replaceAll("'", "'\"'\"'");
        final out = await _ref.read(runtimeServiceProvider).runCommand(
          "timeout $secs adb -s $targetId shell '$escaped' 2>&1",
        );
        return (ok: true, method: 'ADB ($targetId)', output: out);
      } catch (e) {
        return (ok: false, method: 'ADB ($targetId)', output: e.toString());
      }
    }
    if (!kIsWeb && Platform.isAndroid) {
      final priv = await ShizukuBridge.instance.runPrivileged(
        shellCmd,
        timeout: Duration(milliseconds: timeoutMs.clamp(2000, 120000)),
      );
      if (priv.method == 'Shizuku' || priv.method == 'Root (su)') {
        _privilegedCached = true;
        _privilegedCheckedAt = DateTime.now();
        final combined = [
          if (priv.stdout.trim().isNotEmpty) priv.stdout.trim(),
          if (priv.stderr.trim().isNotEmpty) priv.stderr.trim(),
        ].join('\n');
        return (ok: priv.success, method: priv.method, output: combined);
      }
    }
    return (
      ok: false,
      method: 'unavailable',
      output: 'No connected ADB device, Shizuku, or Root (su) available.',
    );
  }

  /// True when input commands can actually reach a device: a connected
  /// ADB target, Shizuku, or cached local Root (`su`).
  bool get canAcceptInput =>
      state.hasConnectedDevice ||
      ShizukuBridge.instance.isAvailable ||
      _privilegedCached;

  /// Probes ADB, Shizuku, and Root (`su`) so input/UI-tree calls work cleanly
  /// on rooted phones even without Shizuku or external ADB.
  Future<bool> ensureCanAcceptInput() async {
    if (state.hasConnectedDevice || ShizukuBridge.instance.isAvailable) {
      return true;
    }
    await refreshDevices(silent: true);
    if (state.hasConnectedDevice || ShizukuBridge.instance.isAvailable) {
      return true;
    }
    final now = DateTime.now();
    if (_privilegedCached &&
        _privilegedCheckedAt != null &&
        now.difference(_privilegedCheckedAt!).inSeconds < 30) {
      return true;
    }
    if (!kIsWeb && Platform.isAndroid) {
      final probe = await ShizukuBridge.instance.probePrivilegedAccess();
      _privilegedCached = probe.available;
      _privilegedCheckedAt = now;
      return probe.available;
    }
    return false;
  }

  Future<void> _runInputCommand(String? deviceId, String inputArgs, {int timeout = 4}) async {
    final targetId = deviceId ?? state.selectedDevice?.id;
    if (targetId != null) {
      if (isRustAdbActive) {
        final res = await QuantumCoreBridge.instance.adbShell(
          serial: targetId,
          command: 'input $inputArgs',
          timeoutMs: timeout * 1000,
        );
        if (res != null && res.ok) return;
      }
      try {
        await _ref.read(runtimeServiceProvider).runCommand(
          'timeout $timeout adb -s $targetId shell input $inputArgs 2>/dev/null || true',
        );
        return;
      } catch (_) {}
    }
    // Same-device fallback: Shizuku OR Magisk/KernelSU Root (`su`) via sh -c
    // so quoted text arguments remain intact.
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final priv = await ShizukuBridge.instance.runPrivileged(
          'input $inputArgs',
          timeout: Duration(seconds: timeout.clamp(2, 30)),
        );
        if (priv.method == 'Shizuku' || priv.method == 'Root (su)') {
          _privilegedCached = true;
          _privilegedCheckedAt = DateTime.now();
        }
      } catch (_) {}
    }
  }

  /// Sends tap at coordinate (x, y) on target device
  Future<void> sendTap(int x, int y, {String? deviceId}) =>
      _runInputCommand(deviceId, 'tap $x $y');

  /// Returns true when [text] contains only printable ASCII characters supported
  /// natively by Android's `input text` shell command.
  static bool isAsciiInputText(String text) =>
      !RegExp(r'[^\x20-\x7E]').hasMatch(text);

  /// Sends text to target device. Returns `null` on success or an error message
  /// explaining why the text could not be typed (e.g. non-ASCII/Cyrillic without ADBKeyboard).
  Future<String?> sendText(String text, {String? deviceId}) async {
    if (text.isEmpty) return null;
    final targetId = deviceId ?? state.selectedDevice?.id;

    if (!isAsciiInputText(text)) {
      if (targetId != null) {
        try {
          String ime = '';
          if (isRustAdbActive) {
            final r = await QuantumCoreBridge.instance.adbShell(
              serial: targetId,
              command: 'settings get secure default_input_method',
              timeoutMs: 2500,
            );
            if (r != null && r.ok) ime = r.output.toLowerCase();
          } else {
            ime = (await _ref.read(runtimeServiceProvider).runCommand(
              'timeout 3 adb -s $targetId shell settings get secure default_input_method 2>/dev/null || true',
            )).toLowerCase();
          }
          if (ime.contains('adbkeyboard')) {
            final b64 = base64Encode(utf8.encode(text));
            final cmd = 'am broadcast -a ADB_INPUT_B64 --es msg "$b64"';
            if (isRustAdbActive) {
              final r = await QuantumCoreBridge.instance.adbShell(
                serial: targetId,
                command: cmd,
                timeoutMs: 3000,
              );
              if (r != null && r.ok) return null;
            } else {
              await _ref.read(runtimeServiceProvider).runCommand(
                'timeout 4 adb -s $targetId shell $cmd 2>/dev/null || true',
              );
              return null;
            }
          }
        } catch (_) {}
      }
      return "Android 'input text' only supports ASCII and fails on non-ASCII/Cyrillic text ('$text'). "
          "Use a URL-encoded Intent (e.g. am start -a android.intent.action.VIEW -d 'https://...?q=<percent-encoded>'), "
          'ASCII text, or tap on-screen keyboard keys via androidUiTree.';
    }

    final escaped = text
        .replaceAll('\\', '\\\\')
        .replaceAll(' ', '%s')
        .replaceAll('"', '\\"')
        .replaceAll("'", "\\'")
        .replaceAll('&', '\\&')
        .replaceAll('(', '\\(')
        .replaceAll(')', '\\)')
        .replaceAll(';', '\\;')
        .replaceAll('<', '\\<')
        .replaceAll('>', '\\>');
    final bashSafe = escaped.replaceAll("'", "'\"'\"'");

    if (targetId != null) {
      if (isRustAdbActive) {
        final res = await QuantumCoreBridge.instance.adbShell(
          serial: targetId,
          command: "input text '$bashSafe'",
          timeoutMs: 5000,
        );
        if (res != null && res.ok) {
          if (res.output.contains('NullPointerException') ||
              res.output.contains('Exception occurred')) {
            return res.output.trim();
          }
          return null;
        }
      }
      try {
        final out = await _ref.read(runtimeServiceProvider).runCommand(
          "timeout 5 adb -s $targetId shell input text '$bashSafe' 2>&1 || true",
        );
        if (out.contains('NullPointerException') ||
            out.contains('Exception occurred')) {
          return out.trim();
        }
        return null;
      } catch (e) {
        return e.toString();
      }
    }

    await _runInputCommand(deviceId, "text '$bashSafe'", timeout: 5);
    return null;
  }

  /// Sends swipe gesture
  Future<void> sendSwipe(int x1, int y1, int x2, int y2, {int durationMs = 300, String? deviceId}) =>
      _runInputCommand(deviceId, 'swipe $x1 $y1 $x2 $y2 $durationMs', timeout: 5);

  /// Sends keyevent (e.g. 4 for Back, 3 for Home, 66 for Enter)
  Future<void> sendKeyEvent(int keyCode, {String? deviceId}) =>
      _runInputCommand(deviceId, 'keyevent $keyCode');

  /// Fetches recent logcat entries via Rust smart-socket client (CLI fallback).
  Future<String> getLogcatLines({
    int lines = 150,
    String filter = '',
    String? deviceId,
  }) async {
    final targetId = deviceId ?? state.selectedDevice?.id;
    if (targetId == null) return _l10n.adbNoTargetDevice;
    if (isRustAdbActive) {
      final res = await QuantumCoreBridge.instance.adbLogcat(
        serial: targetId,
        lines: lines,
        filter: filter,
      );
      if (res != null && res.ok) return res.output.trim();
    }
    final runtime = _ref.read(runtimeServiceProvider);
    try {
      final levelArg = (filter.isEmpty || filter == 'ALL') ? '' : filter;
      final out = await runtime.runCommand(
        'timeout 6 adb -s $targetId logcat -d -t $lines $levelArg 2>&1 || true',
      );
      return out.trim();
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> clearLogcat({String? deviceId}) async {
    final targetId = deviceId ?? state.selectedDevice?.id;
    if (targetId == null) return;
    if (isRustAdbActive) {
      final res = await QuantumCoreBridge.instance.adbShell(
        serial: targetId,
        command: 'logcat -c',
      );
      if (res != null && res.ok) return;
    }
    await _ref.read(runtimeServiceProvider).runCommand(
      'adb -s $targetId logcat -c 2>/dev/null || true',
    );
  }

  /// Fetches recent error/crash logcat entries
  Future<String> getLogcatErrors({int lines = 80, String? deviceId}) =>
      getLogcatLines(lines: lines, filter: '*:E', deviceId: deviceId);

  /// Automatically heals ADB by ensuring the persistent daemon is active
  Future<String> fixAdbEnvironment() async {
    if (!kIsWeb && Platform.isAndroid) {
      final ok = await ensureAdbDaemonRunning();
      await refreshDevices();
      if (ok) {
        final devCount = state.devices.length;
        return '✅ Постоянный ADB-демон работает (127.0.0.1:5037) · Rust: ${isRustAdbActive ? "ON" : "OFF"} · Устройств: $devCount';
      }
    }
    final runtime = _ref.read(runtimeServiceProvider);
    try {
      final aptGuard = Platform.isAndroid ? aptProotGuardShell : '';
      await runtime.runCommand(
        'mkdir -p /root/android-sdk/platform-tools && '
        '(if [ ! -f /usr/bin/adb ]; then '
        '${aptGuard}export DEBIAN_FRONTEND=noninteractive; apt-get update -qq && apt-get install -y --no-install-recommends -qq adb 2>/dev/null || true; '
        'fi) && '
        'if [ -f /usr/bin/adb ]; then '
        'cp -f /usr/bin/adb /root/android-sdk/platform-tools/adb && '
        'chmod +x /root/android-sdk/platform-tools/adb; '
        'fi'
      );
      await restartServer();
      final ver = await runtime.runCommand('/root/android-sdk/platform-tools/adb version 2>&1 || true');
      return _l10n.adbEnvChecked(ver.trim());
    } catch (e) {
      return e.toString();
    }
  }

  /// Captures current frame from target device screen as raw PNG bytes.
  /// Primary path: Rust zero-subprocess TCP smart-socket `exec:screencap -p`.
  Future<Uint8List?> captureScreenFrame({String? deviceId}) async {
    final targetId = deviceId ?? state.selectedDevice?.id;
    if (targetId == null) return null;

    // Method 0 (Fastest): Direct Rust TCP smart-socket PNG stream
    if (isRustAdbActive) {
      try {
        final bytes = await QuantumCoreBridge.instance.adbScreencapPng(
          serial: targetId,
          timeoutMs: 4500,
        );
        if (bytes != null && bytes.length > 500) {
          return bytes;
        }
      } catch (_) {}
    }

    final runtime = _ref.read(runtimeServiceProvider);

    // Method 1: Pull directly from device RAM tmpfs (/data/local/tmp) to shared tmp
    try {
      final safeId = targetId.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final tmpDir = Directory('${runtime.filesDir}${Platform.pathSeparator}tmp');
      if (!await tmpDir.exists()) {
        await tmpDir.create(recursive: true);
      }
      final hostTmp = '${tmpDir.path}${Platform.pathSeparator}q_frame_$safeId.png';
      final guestTmp = runtime.toProotPath(hostTmp);
      await runtime.runCommand(
        'timeout 5 adb -s $targetId shell "screencap -p /data/local/tmp/q_screen.png" 2>/dev/null && '
        'timeout 5 adb -s $targetId pull /data/local/tmp/q_screen.png "$guestTmp" 2>/dev/null || true'
      );
      final f = File(hostTmp);
      if (await f.exists() && await f.length() > 500) {
        final bytes = await f.readAsBytes();
        return bytes;
      }
    } catch (_) {}

    // Method 2: exec-out with base64 stream
    try {
      final base64Str = await runtime.runCommand(
        'timeout 6 adb -s $targetId exec-out "screencap -p" 2>/dev/null | base64 -w 0 2>/dev/null || true'
      );
      final clean = base64Str.replaceAll('\n', '').replaceAll('\r', '').replaceAll(' ', '').trim();
      if (clean.length > 500) {
        return base64Decode(clean);
      }
    } catch (_) {}

    return null;
  }

  /// Gets real screen resolution of target device (width, height)
  Future<Size> getDeviceDisplaySize({String? deviceId}) async {
    final targetId = deviceId ?? state.selectedDevice?.id;
    if (targetId == null) return const Size(1080, 2400);
    String out = '';
    if (isRustAdbActive) {
      final res = await QuantumCoreBridge.instance.adbShell(
        serial: targetId,
        command: 'wm size',
        timeoutMs: 2500,
      );
      if (res != null && res.ok) out = res.output;
    }
    if (out.isEmpty) {
      final runtime = _ref.read(runtimeServiceProvider);
      try {
        out = await runtime.runCommand('adb -s $targetId shell wm size 2>/dev/null || true');
      } catch (_) {}
    }
    final match = RegExp(r'(\d+)\s*x\s*(\d+)').firstMatch(out);
    if (match != null) {
      final w = double.tryParse(match.group(1)!) ?? 1080;
      final h = double.tryParse(match.group(2)!) ?? 2400;
      return Size(w, h);
    }
    return const Size(1080, 2400);
  }
}

final adbDeviceServiceProvider = StateNotifierProvider<AdbDeviceService, AdbDeviceState>((ref) {
  return AdbDeviceService(ref);
});

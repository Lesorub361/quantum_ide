import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/services/adb_device_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/models/adb_device.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';

enum _DevicePanelSubTab {
  screen,
  logcat,
}

class DeviceMirrorPanel extends ConsumerStatefulWidget {
  final bool isActive;
  const DeviceMirrorPanel({super.key, this.isActive = false});

  @override
  ConsumerState<DeviceMirrorPanel> createState() => _DeviceMirrorPanelState();
}

class _DeviceMirrorPanelState extends ConsumerState<DeviceMirrorPanel> {
  _DevicePanelSubTab _currentSubTab = _DevicePanelSubTab.screen;

  // Screen mirroring state
  bool _isStreaming = false;
  Uint8List? _currentFrame;
  Size _deviceDisplaySize = const Size(1080, 2400);
  bool _isLoadingFrame = false;
  Timer? _streamTimer;
  int _fpsIntervalMs = 150; // Fast direct Rust ADB stream (~6-10 FPS)
  int _lastFrameMs = 0;

  // Pan gesture tracking for swipe
  Offset? _panStartPosition;
  Offset? _panCurrentPosition;

  // Logcat state
  final TextEditingController _logSearchController = TextEditingController();
  final ScrollController _logScrollController = ScrollController();
  String _selectedLogLevel = 'ALL';
  List<String> _logLines = [];
  bool _isStreamingLogcat = false;
  bool _autoScroll = true;
  Timer? _logcatTimer;

  // Saved for dispose(): Riverpod 3 forbids `ref` after unmount.
  AdbDeviceService? _adbService;

  @override
  void initState() {
    super.initState();
    _adbService = ref.read(adbDeviceServiceProvider.notifier);
    if (widget.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _initDevice();
        ref.read(adbDeviceServiceProvider.notifier).startPolling(interval: const Duration(seconds: 15));
      });
    }
  }

  @override
  void didUpdateWidget(DeviceMirrorPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _initDevice();
      ref.read(adbDeviceServiceProvider.notifier).startPolling(interval: const Duration(seconds: 15));
    } else if (!widget.isActive && oldWidget.isActive) {
      try {
        ref.read(adbDeviceServiceProvider.notifier).stopPolling();
      } catch (_) {}
      _streamTimer?.cancel();
      _logcatTimer?.cancel();
    }
  }

  @override
  void dispose() {
    try {
      _adbService?.stopPolling();
    } catch (_) {}
    _streamTimer?.cancel();
    _logcatTimer?.cancel();
    _logSearchController.dispose();
    _logScrollController.dispose();
    super.dispose();
  }

  Future<void> _initDevice() async {
    if (!mounted) return;
    final adbService = ref.read(adbDeviceServiceProvider.notifier);
    await adbService.checkUsbHostSupport();
    if (!mounted) return;
    await adbService.refreshDevices();
    if (!mounted) return;

    final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
    if (selected != null && selected.isOnline) {
      _updateDisplaySize(selected.id);
      _startStream();
    }
  }

  Future<void> _updateDisplaySize(String deviceId) async {
    if (!mounted) return;
    final size = await ref.read(adbDeviceServiceProvider.notifier).getDeviceDisplaySize(deviceId: deviceId);
    if (mounted) {
      setState(() {
        _deviceDisplaySize = size;
      });
    }
  }

  void _startStream() {
    if (_isStreaming || !mounted) return;
    setState(() {
      _isStreaming = true;
    });
    _fetchNextFrame();
    _streamTimer?.cancel();
    _streamTimer = Timer.periodic(Duration(milliseconds: _fpsIntervalMs), (_) {
      if (_isStreaming && mounted && _currentSubTab == _DevicePanelSubTab.screen) {
        _fetchNextFrame();
      }
    });
  }

  void _stopStream() {
    _streamTimer?.cancel();
    _streamTimer = null;
    if (mounted) {
      setState(() {
        _isStreaming = false;
      });
    }
  }

  Future<void> _fetchNextFrame() async {
    if (_isLoadingFrame || !mounted) return;
    final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
    if (selected == null || !selected.isOnline) return;

    _isLoadingFrame = true;
    final sw = Stopwatch()..start();
    try {
      final frame = await ref.read(adbDeviceServiceProvider.notifier).captureScreenFrame(deviceId: selected.id);
      sw.stop();
      if (!mounted) return;
      final currentSelected = ref.read(adbDeviceServiceProvider).selectedDevice;
      if (mounted &&
          frame != null &&
          frame.isNotEmpty &&
          currentSelected?.id == selected.id &&
          currentSelected?.isOnline == true) {
        setState(() {
          _currentFrame = frame;
          _lastFrameMs = sw.elapsedMilliseconds;
        });
      }
    } catch (_) {
    } finally {
      _isLoadingFrame = false;
    }
  }

  void _triggerImmediateRefresh() {
    Future.delayed(const Duration(milliseconds: 120), () {
      if (mounted && _isStreaming) {
        _fetchNextFrame();
      }
    });
  }

  // Forward Touch Events
  void _handleTap(TapUpDetails details, BoxConstraints constraints) {
    final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
    if (selected == null || !selected.isOnline || _currentFrame == null) return;

    final touchPoint = _mapScreenOffsetToDeviceCoordinates(details.localPosition, constraints);
    if (touchPoint != null) {
      ref.read(adbDeviceServiceProvider.notifier).sendTap(touchPoint.dx.toInt(), touchPoint.dy.toInt(), deviceId: selected.id);
      _triggerImmediateRefresh();
    }
  }

  void _handlePanStart(DragStartDetails details) {
    _panStartPosition = details.localPosition;
    _panCurrentPosition = details.localPosition;
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    _panCurrentPosition = details.localPosition;
  }

  void _handlePanEnd(DragEndDetails details, BoxConstraints constraints) {
    if (_panStartPosition == null || _panCurrentPosition == null) return;
    final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
    if (selected == null || !selected.isOnline) return;

    final startPoint = _mapScreenOffsetToDeviceCoordinates(_panStartPosition!, constraints);
    final endPoint = _mapScreenOffsetToDeviceCoordinates(_panCurrentPosition!, constraints);

    if (startPoint != null && endPoint != null) {
      final dx = (endPoint.dx - startPoint.dx).abs();
      final dy = (endPoint.dy - startPoint.dy).abs();

      if (dx > 10 || dy > 10) {
        ref.read(adbDeviceServiceProvider.notifier).sendSwipe(
          startPoint.dx.toInt(),
          startPoint.dy.toInt(),
          endPoint.dx.toInt(),
          endPoint.dy.toInt(),
          durationMs: 250,
          deviceId: selected.id,
        );
        _triggerImmediateRefresh();
      }
    }

    _panStartPosition = null;
    _panCurrentPosition = null;
  }

  Offset? _mapScreenOffsetToDeviceCoordinates(Offset localOffset, BoxConstraints constraints) {
    final containerW = constraints.maxWidth;
    final containerH = constraints.maxHeight;
    final deviceAspect = _deviceDisplaySize.width / _deviceDisplaySize.height;
    final containerAspect = containerW / containerH;

    double renderedW;
    double renderedH;
    double offsetX;
    double offsetY;

    if (containerAspect > deviceAspect) {
      // Height is constrained, black bars on left/right
      renderedH = containerH;
      renderedW = containerH * deviceAspect;
      offsetX = (containerW - renderedW) / 2;
      offsetY = 0;
    } else {
      // Width is constrained, black bars on top/bottom
      renderedW = containerW;
      renderedH = containerW / deviceAspect;
      offsetX = 0;
      offsetY = (containerH - renderedH) / 2;
    }

    final relX = localOffset.dx - offsetX;
    final relY = localOffset.dy - offsetY;

    if (relX < 0 || relX > renderedW || relY < 0 || relY > renderedH) {
      return null;
    }

    final realX = (relX / renderedW) * _deviceDisplaySize.width;
    final realY = (relY / renderedH) * _deviceDisplaySize.height;

    return Offset(realX.clamp(0, _deviceDisplaySize.width), realY.clamp(0, _deviceDisplaySize.height));
  }

  // Key navigation
  void _sendKey(int keyCode) {
    final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
    if (selected != null) {
      ref.read(adbDeviceServiceProvider.notifier).sendKeyEvent(keyCode, deviceId: selected.id);
      _triggerImmediateRefresh();
    }
  }

  // Text input dialog
  Future<void> _showTextInputDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final textController = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF161922),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
          ),
          title: Row(
            children: [
              const Icon(LucideIcons.keyboard, color: Colors.cyanAccent, size: 20),
              const SizedBox(width: 8),
              Text(l10n.sendTextToPhoneTitle, style: GoogleFonts.firaCode(fontSize: 16, color: Colors.white)),
            ],
          ),
          content: TextField(
            controller: textController,
            autofocus: true,
            style: GoogleFonts.firaCode(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: l10n.enterTextToSendHint,
              hintStyle: const TextStyle(color: Colors.white38),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onSubmitted: (val) {
              Navigator.pop(ctx);
              if (val.isNotEmpty) {
                final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
                if (selected != null) {
                  ref.read(adbDeviceServiceProvider.notifier).sendText(val, deviceId: selected.id);
                  _triggerImmediateRefresh();
                }
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel, style: const TextStyle(color: Colors.white60)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.cyanAccent),
              onPressed: () {
                Navigator.pop(ctx);
                final val = textController.text;
                if (val.isNotEmpty) {
                  final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
                  if (selected != null) {
                    ref.read(adbDeviceServiceProvider.notifier).sendText(val, deviceId: selected.id);
                    _triggerImmediateRefresh();
                  }
                }
              },
              child: Text(l10n.sendAction, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } finally {
      textController.dispose();
    }
  }

  // Install APK picker bottom sheet
  Future<void> _showInstallApkDialog() async {
    final workspaceState = ref.read(workspaceProvider);
    final apks = await ref.read(adbDeviceServiceProvider.notifier).findCompiledApks(workspacePath: workspaceState.currentPath);

    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;

    if (apks.isEmpty) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1E2230),
          content: Text(
            l10n.noCompiledApksFound,
            style: GoogleFonts.firaCode(color: Colors.orangeAccent),
          ),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141720),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(LucideIcons.package, color: Colors.greenAccent, size: 20),
                const SizedBox(width: 8),
                Text(l10n.installApkOnPhoneTitle, style: GoogleFonts.firaCode(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              ],
            ),
            const SizedBox(height: 12),
            Text(l10n.selectApkToInstallViaAdb, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.6))),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: apks.length,
                separatorBuilder: (_, __) => const Divider(color: Colors.white12, height: 1),
                itemBuilder: (c, idx) {
                  final apk = apks[idx];
                  final name = apk.split('/').last;
                  return ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    leading: const Icon(LucideIcons.file_box, color: Colors.cyanAccent, size: 20),
                    title: Text(name, style: GoogleFonts.firaCode(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: Text(apk, style: const TextStyle(color: Colors.white38, fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: const Icon(LucideIcons.arrow_up_right, color: Colors.greenAccent, size: 18),
                    onTap: () async {
                      Navigator.pop(ctx);
                      _installApk(apk);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _installApk(String apkPath) async {
    final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
    if (selected == null) return;
    final l10n = AppLocalizations.of(context)!;

    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        backgroundColor: const Color(0xFF1E2230),
        content: Row(
          children: [
            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.greenAccent)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(l10n.installingApkOnDevice(apkPath.split('/').last, selected.displayTitle), style: GoogleFonts.firaCode(color: Colors.white, fontSize: 12)),
            ),
          ],
        ),
      ),
    );

    final res = await ref.read(adbDeviceServiceProvider.notifier).installAndRun(apkPath: apkPath, deviceId: selected.id);

    if (mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          backgroundColor: res.contains('Success') ? const Color(0xFF14301E) : const Color(0xFF381616),
          content: Text(res, style: GoogleFonts.firaCode(color: res.contains('Success') ? Colors.greenAccent : Colors.redAccent, fontSize: 12)),
        ),
      );
      _triggerImmediateRefresh();
    }
  }

  // Logcat stream management
  void _startLogcatStream() {
    _logcatTimer?.cancel();
    setState(() {
      _isStreamingLogcat = true;
    });
    _fetchLogcat();
    _logcatTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (_isStreamingLogcat && mounted && _currentSubTab == _DevicePanelSubTab.logcat) {
        _fetchLogcat();
      }
    });
  }

  void _stopLogcatStream() {
    _logcatTimer?.cancel();
    _logcatTimer = null;
    if (mounted) {
      setState(() {
        _isStreamingLogcat = false;
      });
    }
  }

  Future<void> _fetchLogcat() async {
    if (!mounted) return;
    final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
    if (selected == null || !selected.isOnline) return;

    try {
      final levelFilter = _selectedLogLevel == 'ALL' ? '' : '*:$_selectedLogLevel';
      final output = await ref.read(adbDeviceServiceProvider.notifier).getLogcatLines(
            lines: 150,
            filter: levelFilter,
            deviceId: selected.id,
          );
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        final trimmed = output.trim();
        final lines = trimmed.isNotEmpty
            ? trimmed.split('\n')
            : <String>[l10n.noLogcatEntriesForFilter(_selectedLogLevel)];
        setState(() {
          _logLines = lines;
        });
        if (_autoScroll && _logScrollController.hasClients) {
          _logScrollController.jumpTo(_logScrollController.position.maxScrollExtent);
        }
      }
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        setState(() {
          _logLines = <String>[l10n.logcatFetchError('$e')];
        });
      }
    }
  }

  Future<void> _clearLogcat() async {
    if (!mounted) return;
    final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
    if (selected != null) {
      await ref.read(adbDeviceServiceProvider.notifier).clearLogcat(deviceId: selected.id);
      if (!mounted) return;
      setState(() {
        _logLines = [];
      });
    }
  }

  // Wi-Fi dialog
  Future<void> _showWifiConnectDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final ipController = TextEditingController(text: '192.168.1.');
    final portController = TextEditingController(text: '5555');
    final codeController = TextEditingController();
    var isPairingMode = false;
    var isSubmitting = false;
    String? statusMessage;
    var isError = false;

    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (dlgContext, setDlgState) => AlertDialog(
            backgroundColor: const Color(0xFF161922),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
            title: Row(
              children: [
                const Icon(LucideIcons.wifi, color: Colors.cyanAccent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.wifiAdbConnectTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.firaCode(fontSize: 16, color: Colors.white),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: Text(
                          l10n.directConnection,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        selected: !isPairingMode,
                        onSelected: isSubmitting
                            ? null
                            : (v) => setDlgState(() {
                                  isPairingMode = !v;
                                  statusMessage = null;
                                }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: Text(
                          l10n.pairingAndroid11,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        selected: isPairingMode,
                        onSelected: isSubmitting
                            ? null
                            : (v) => setDlgState(() {
                                  isPairingMode = v;
                                  statusMessage = null;
                                }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: ipController,
                        enabled: !isSubmitting,
                        style: GoogleFonts.firaCode(color: Colors.white, fontSize: 13),
                        decoration: InputDecoration(labelText: l10n.ipAddressLabel, hintText: '192.168.1.105'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: portController,
                        enabled: !isSubmitting,
                        keyboardType: TextInputType.number,
                        style: GoogleFonts.firaCode(color: Colors.white, fontSize: 13),
                        decoration: InputDecoration(
                          labelText: isPairingMode ? l10n.pairingPortLabel : l10n.portLabel,
                          hintText: isPairingMode ? '37123' : '5555',
                        ),
                      ),
                    ),
                  ],
                ),
                if (isPairingMode) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: codeController,
                    enabled: !isSubmitting,
                    keyboardType: TextInputType.number,
                    style: GoogleFonts.firaCode(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(labelText: l10n.pairingCode6Digits, hintText: '123456'),
                  ),
                ],
                if (statusMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (isError ? Colors.redAccent : Colors.greenAccent).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: (isError ? Colors.redAccent : Colors.greenAccent).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      statusMessage!,
                      style: GoogleFonts.firaCode(
                        fontSize: 11,
                        color: isError ? Colors.redAccent : Colors.greenAccent,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                child: Text(l10n.cancel, style: const TextStyle(color: Colors.white60)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.cyanAccent),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final ip = ipController.text.trim();
                        final port = portController.text.trim();
                        final code = codeController.text.trim();
                        if (ip.isEmpty || port.isEmpty || (isPairingMode && code.isEmpty)) {
                          setDlgState(() {
                            isError = true;
                            statusMessage = isPairingMode
                                ? l10n.enterIpPortCodeError
                                : l10n.enterIpPortError;
                          });
                          return;
                        }

                        final target = '$ip:$port';
                        setDlgState(() {
                          isSubmitting = true;
                          statusMessage = isPairingMode ? l10n.pairingInProgress : l10n.connectingToTarget(target);
                          isError = false;
                        });

                        final adb = ref.read(adbDeviceServiceProvider.notifier);
                        final String result;
                        if (isPairingMode) {
                          result = await adb.pairWifi(target, code);
                        } else {
                          result = await adb.connectWifi(target);
                        }

                        final ok = isPairingMode
                            ? (result.startsWith('✅') || result.contains('успешно сопряжено'))
                            : (result.startsWith('✅') ||
                                result.contains('connected to') ||
                                result.contains('already connected') ||
                                result.startsWith('Подключено'));

                        if (!dlgContext.mounted) return;
                        if (ok && !isPairingMode) {
                          Navigator.pop(ctx);
                          if (mounted && context.mounted) {
                            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                              SnackBar(backgroundColor: const Color(0xFF1E2230), content: Text(result, style: GoogleFonts.firaCode())),
                            );
                          }
                          return;
                        }

                        setDlgState(() {
                          isSubmitting = false;
                          isError = !ok;
                          statusMessage = ok
                              ? l10n.pairingNextStepHint(result)
                              : result;
                          if (ok && isPairingMode) {
                            isPairingMode = false;
                            portController.clear();
                          }
                        });
                      },
                child: isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                      )
                    : Text(
                        isPairingMode ? l10n.pairAction : l10n.connectAction,
                        style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          ),
        ),
      );
    } finally {
      ipController.dispose();
      portController.dispose();
      codeController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AdbDeviceState>(adbDeviceServiceProvider, (prev, next) {
      final prevId = prev?.selectedDevice?.id;
      final nextId = next.selectedDevice?.id;
      final prevOnline = prev?.selectedDevice?.isOnline ?? false;
      final nextOnline = next.selectedDevice?.isOnline ?? false;
      if (prevId != nextId || (prevOnline && !nextOnline)) {
        if (mounted) {
          setState(() {
            _currentFrame = null;
            if (prevId != nextId) {
              _logLines = [];
            }
          });
        }
      }
      if ((!prevOnline || prevId != nextId) && nextOnline && next.selectedDevice != null) {
        _updateDisplaySize(next.selectedDevice!.id);
        if (_currentSubTab == _DevicePanelSubTab.screen && !_isStreaming) {
          _startStream();
        }
      }
    });

    final adbState = ref.watch(adbDeviceServiceProvider);
    final selectedDevice = adbState.selectedDevice;

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        children: [
          // Subtabs and quick actions bar
          _buildTopBar(adbState, selectedDevice),

          // Main view: Screen or Logcat
          Expanded(
            child: selectedDevice == null
                ? _buildNoDeviceView(adbState)
                : (_currentSubTab == _DevicePanelSubTab.screen
                    ? _buildMirroringView(selectedDevice)
                    : _buildLogcatView(selectedDevice)),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(AdbDeviceState adbState, AdbDevice? selectedDevice) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 32,
            child: Row(
              children: [
                _buildSubTabButton(
                  title: l10n.previewScreenMode,
                  icon: LucideIcons.smartphone,
                  isSelected: _currentSubTab == _DevicePanelSubTab.screen,
                  onTap: () {
                    setState(() => _currentSubTab = _DevicePanelSubTab.screen);
                    if (!_isStreaming && selectedDevice != null && selectedDevice.isOnline) {
                      _startStream();
                    }
                  },
                ),
                _buildSubTabButton(
                  title: 'Logcat',
                  icon: LucideIcons.terminal,
                  isSelected: _currentSubTab == _DevicePanelSubTab.logcat,
                  onTap: () {
                    setState(() => _currentSubTab = _DevicePanelSubTab.logcat);
                    if (!_isStreamingLogcat && selectedDevice != null && selectedDevice.isOnline) {
                      _startLogcatStream();
                    }
                  },
                ),
                const SizedBox(width: 8),
                Expanded(child: _deviceSelector(adbState, selectedDevice, l10n)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 30,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildActionButton(
                  tooltip: l10n.connectUsbOtgTooltip,
                  icon: LucideIcons.cable,
                  color: Colors.greenAccent,
                  onTap: () async {
                    final msg = await ref.read(adbDeviceServiceProvider.notifier).connectUsbOtg();
                    if (mounted) {
                      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                        SnackBar(backgroundColor: const Color(0xFF1E2230), content: Text(msg, style: GoogleFonts.firaCode())),
                      );
                    }
                  },
                ),
                _buildActionButton(
                  tooltip: l10n.connectWifiTooltip,
                  icon: LucideIcons.wifi,
                  color: Colors.cyanAccent,
                  onTap: _showWifiConnectDialog,
                ),
                _buildActionButton(
                  tooltip: l10n.installBuiltApkTooltip,
                  icon: LucideIcons.arrow_down_to_line,
                  color: Colors.amberAccent,
                  onTap: _showInstallApkDialog,
                ),
                _buildActionButton(
                  tooltip: l10n.fixAdbTooltip,
                  icon: LucideIcons.wrench,
                  color: Colors.purpleAccent,
                  onTap: () async {
                    final res = await ref.read(adbDeviceServiceProvider.notifier).fixAdbEnvironment();
                    if (mounted) {
                      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                        SnackBar(backgroundColor: const Color(0xFF1E2230), content: Text(res, style: GoogleFonts.firaCode())),
                      );
                    }
                  },
                ),
                _buildActionButton(
                  tooltip: l10n.refreshDevicesTooltip,
                  icon: LucideIcons.refresh_cw,
                  color: Colors.white70,
                  onTap: () => ref.read(adbDeviceServiceProvider.notifier).refreshDevices(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _deviceSelector(AdbDeviceState adbState, AdbDevice? selectedDevice, AppLocalizations l10n) {
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<AdbDevice>(
          isExpanded: true,
          isDense: true,
          value: selectedDevice,
          hint: Text(
            adbState.devices.isEmpty ? l10n.noDevicesConnected : l10n.selectDevice,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.firaCode(fontSize: 11, color: Colors.white60),
          ),
          dropdownColor: const Color(0xFF161924),
          icon: const Icon(LucideIcons.chevron_down, size: 14, color: Colors.white54),
          selectedItemBuilder: (context) => adbState.devices.map((device) {
            final extras = <String>[
              if (device.androidVersion != null) device.androidVersion!,
              if (device.batteryLevel != null) '${device.batteryLevel}%',
            ].join(' · ');
            return Align(
              alignment: Alignment.centerLeft,
              child: Text(
                extras.isEmpty ? device.displayTitle : '${device.displayTitle} ($extras)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.firaCode(fontSize: 11, color: Colors.white),
              ),
            );
          }).toList(),
          items: adbState.devices.map((device) {
            return DropdownMenuItem<AdbDevice>(
              value: device,
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: device.isOnline
                          ? Colors.greenAccent
                          : (device.isUnauthorized ? Colors.orangeAccent : Colors.redAccent),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      device.displayTitle,
                      style: GoogleFonts.firaCode(fontSize: 11, color: Colors.white),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (newDev) {
            if (newDev != null) {
              setState(() {
                _currentFrame = null;
                _logLines = [];
              });
              ref.read(adbDeviceServiceProvider.notifier).selectDevice(newDev);
              _updateDisplaySize(newDev.id);
              _triggerImmediateRefresh();
            }
          },
        ),
      ),
    );
  }

  Widget _buildSubTabButton({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? Colors.cyanAccent.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: isSelected ? Colors.cyanAccent : Colors.white60),
            const SizedBox(width: 4),
            Text(
              title,
              style: GoogleFonts.firaCode(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? Colors.cyanAccent : Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String tooltip,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 28,
      height: 28,
      margin: const EdgeInsets.only(left: 4),
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: onTap,
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: color.withValues(alpha: 0.25), width: 0.8),
              ),
              child: Icon(icon, size: 14, color: color),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoDeviceView(AdbDeviceState adbState) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF121520),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.cyanAccent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(LucideIcons.smartphone, color: Colors.cyanAccent, size: 28),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.connectPhoneInstructionsTitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.firaCode(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.connectPhoneInstructionsBody,
                style: TextStyle(fontSize: 12, height: 1.45, color: Colors.white.withValues(alpha: 0.7)),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.greenAccent,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                    icon: const Icon(LucideIcons.cable, size: 16),
                    label: Text(l10n.connectViaUsbOtg, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    onPressed: () async {
                      final msg = await ref.read(adbDeviceServiceProvider.notifier).connectUsbOtg();
                      if (mounted) {
                        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                          SnackBar(backgroundColor: const Color(0xFF1E2230), content: Text(msg, style: GoogleFonts.firaCode())),
                        );
                      }
                    },
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.cyanAccent.withValues(alpha: 0.15),
                      foregroundColor: Colors.cyanAccent,
                      side: const BorderSide(color: Colors.cyanAccent),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                    icon: const Icon(LucideIcons.wifi, size: 16),
                    label: Text(l10n.viaWifiAction, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    onPressed: _showWifiConnectDialog,
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    icon: const Icon(LucideIcons.refresh_cw, size: 14),
                    label: Text(l10n.refresh, style: const TextStyle(fontSize: 12)),
                    onPressed: () => ref.read(adbDeviceServiceProvider.notifier).refreshDevices(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMirroringView(AdbDevice device) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      children: [
        // Screen viewport
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  // Captured frame or loading placeholder
                  if (_currentFrame != null)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) => _handleTap(details, constraints),
                      onPanStart: _handlePanStart,
                      onPanUpdate: _handlePanUpdate,
                      onPanEnd: (details) => _handlePanEnd(details, constraints),
                      child: Container(
                        color: Colors.black,
                        child: Center(
                          child: Image.memory(
                            _currentFrame!,
                            gaplessPlayback: true,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    )
                  else if (device.isUnauthorized)
                    Container(
                      color: Colors.black,
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(LucideIcons.shield_alert, color: Colors.orangeAccent, size: 48),
                            const SizedBox(height: 14),
                            Text(
                              l10n.rsaConfirmationRequired,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.firaCode(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              l10n.rsaConfirmationInstructions,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, height: 1.45, color: Colors.white.withValues(alpha: 0.7)),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orangeAccent,
                                foregroundColor: Colors.black,
                              ),
                              icon: const Icon(LucideIcons.refresh_cw, size: 14),
                              label: Text(l10n.checkStatusAction, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              onPressed: () => ref.read(adbDeviceServiceProvider.notifier).refreshDevices(),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (device.isOffline)
                    Container(
                      color: Colors.black,
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(LucideIcons.circle_alert, color: Colors.redAccent, size: 48),
                            const SizedBox(height: 14),
                            Text(
                              l10n.deviceOfflineTitle(device.id),
                              textAlign: TextAlign.center,
                              style: GoogleFonts.firaCode(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              l10n.deviceOfflineInstructions,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, height: 1.45, color: Colors.white.withValues(alpha: 0.7)),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.greenAccent,
                                foregroundColor: Colors.black,
                              ),
                              icon: const Icon(LucideIcons.cable, size: 14),
                              label: Text(l10n.reconnectUsbAction, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              onPressed: () async {
                                final msg = await ref.read(adbDeviceServiceProvider.notifier).reconnectDevice(device.id);
                                if (mounted && context.mounted) {
                                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                                    SnackBar(backgroundColor: const Color(0xFF1E2230), content: Text(msg, style: GoogleFonts.firaCode())),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Container(
                      color: Colors.black,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(color: Colors.cyanAccent, strokeWidth: 2)),
                            const SizedBox(height: 12),
                            Text(
                              l10n.capturingScreen(device.displayTitle),
                              style: GoogleFonts.firaCode(color: Colors.white60, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Overlay controls: Stream toggle & FPS selector
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            iconSize: 16,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: Icon(_isStreaming ? LucideIcons.pause : LucideIcons.play, color: _isStreaming ? Colors.greenAccent : Colors.white60),
                            tooltip: _isStreaming ? l10n.pauseStreamTooltip : l10n.resumeStreamTooltip,
                            onPressed: () {
                              if (_isStreaming) {
                                _stopStream();
                              } else {
                                _startStream();
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                          if (_lastFrameMs > 0) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.greenAccent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${ref.read(adbDeviceServiceProvider.notifier).isRustAdbActive ? "Rust" : "ADB"} ${_lastFrameMs}ms',
                                style: GoogleFonts.firaCode(fontSize: 9.5, color: Colors.greenAccent),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          IconButton(
                            iconSize: 16,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(LucideIcons.camera, color: Colors.cyanAccent),
                            tooltip: l10n.takeScreenshotTooltip,
                            onPressed: () async {
                              try {
                                final ws = ref.read(workspaceProvider).currentPath;
                                String? dest;
                                if (ws != null && ws.isNotEmpty) {
                                  dest = p.join(
                                    ws,
                                    '.quantum',
                                    'previews',
                                    'device_${DateTime.now().millisecondsSinceEpoch % 100000}.png',
                                  );
                                }
                                final path = await ref
                                    .read(adbDeviceServiceProvider.notifier)
                                    .takeScreenshot(localDestPath: dest, deviceId: device.id);
                                if (mounted && context.mounted) {
                                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                                    SnackBar(backgroundColor: const Color(0xFF1E2230), content: Text(l10n.screenshotSaved(path), style: GoogleFonts.firaCode())),
                                  );
                                }
                              } catch (e) {
                                if (mounted && context.mounted) {
                                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(l10n.screenshotError('$e'))));
                                }
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            iconSize: 16,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(LucideIcons.sparkles, color: Color(0xFFA78BFA)),
                            tooltip: 'Спросить ИИ про этот экран',
                            onPressed: () async {
                              final ws = ref.read(workspaceProvider).currentPath;
                              final dest = (ws != null && ws.isNotEmpty)
                                  ? p.join(ws, '.quantum', 'previews', 'ai_phone_check.png')
                                  : null;
                              String saved = '';
                              try {
                                saved = await ref
                                    .read(adbDeviceServiceProvider.notifier)
                                    .takeScreenshot(localDestPath: dest, deviceId: device.id);
                              } catch (_) {}
                              ref.read(rightAiPanelOpenProvider.notifier).state = true;
                              ref.read(roxumChatProvider.notifier).sendPrompt(
                                'Посмотри на экран подключённого телефона ${device.displayTitle} (${device.id})'
                                '${saved.isNotEmpty ? " (файл $saved)" : ""} и проверь свежие логи logcat — что сейчас на экране и есть ли ошибки?',
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          PopupMenuButton<int>(
                            tooltip: l10n.refreshRateTooltip,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            color: const Color(0xFF1A1D28),
                            child: Row(
                              children: [
                                Text('${(1000 / _fpsIntervalMs).round()} FPS', style: GoogleFonts.firaCode(fontSize: 10, color: Colors.white70)),
                                const Icon(LucideIcons.chevron_down, size: 12, color: Colors.white54),
                              ],
                            ),
                            itemBuilder: (c) => [
                              PopupMenuItem(value: 100, child: Text('Ultra (10 FPS)')),
                              PopupMenuItem(value: 250, child: Text(l10n.fpsFast)),
                              PopupMenuItem(value: 500, child: Text(l10n.fpsStandard)),
                              PopupMenuItem(value: 1000, child: Text(l10n.fpsEco)),
                            ],
                            onSelected: (val) {
                              setState(() {
                                _fpsIntervalMs = val;
                              });
                              if (_isStreaming) {
                                _stopStream();
                                _startStream();
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),

        // Virtual Navigation Bar
        Container(
          height: 44,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            border: Border(
              top: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
          ),
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            children: [
              _buildNavButton(
                tooltip: l10n.navBackTooltip,
                icon: LucideIcons.arrow_left,
                onTap: () => _sendKey(4),
              ),
              _buildNavButton(
                tooltip: l10n.navHomeTooltip,
                icon: LucideIcons.circle,
                onTap: () => _sendKey(3),
              ),
              _buildNavButton(
                tooltip: l10n.navRecentsTooltip,
                icon: LucideIcons.square,
                onTap: () => _sendKey(187),
              ),
              const VerticalDivider(width: 16, indent: 8, endIndent: 8, color: Colors.white12),
              _buildNavButton(
                tooltip: l10n.navTextInputTooltip,
                icon: LucideIcons.keyboard,
                color: Colors.cyanAccent,
                onTap: _showTextInputDialog,
              ),
              _buildNavButton(
                tooltip: l10n.navVolumeDownTooltip,
                icon: LucideIcons.volume_1,
                onTap: () => _sendKey(25),
              ),
              _buildNavButton(
                tooltip: l10n.navVolumeUpTooltip,
                icon: LucideIcons.volume_2,
                onTap: () => _sendKey(24),
              ),
              _buildNavButton(
                tooltip: l10n.navPowerTooltip,
                icon: LucideIcons.power,
                color: Colors.redAccent,
                onTap: () => _sendKey(26),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNavButton({
    required String tooltip,
    required IconData icon,
    Color color = Colors.white70,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }

  Widget _buildLogcatView(AdbDevice device) {
    final l10n = AppLocalizations.of(context)!;
    final search = _logSearchController.text.toLowerCase().trim();
    final filteredLines = _logLines.where((l) {
      if (search.isNotEmpty && !l.toLowerCase().contains(search)) {
        return false;
      }
      return true;
    }).toList();

    return Column(
      children: [
        // Logcat control toolbar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            border: Border(
              bottom: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
          ),
          child: Row(
            children: [
              // Search input
              Expanded(
                child: SizedBox(
                  height: 28,
                  child: TextField(
                    controller: _logSearchController,
                    style: GoogleFonts.firaCode(fontSize: 11, color: Colors.white),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      prefixIcon: const Icon(LucideIcons.search, size: 13, color: Colors.white38),
                      hintText: l10n.logcatFilterHint,
                      hintStyle: const TextStyle(fontSize: 11, color: Colors.white38),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.05),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Level dropdown
              Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isDense: true,
                    value: _selectedLogLevel,
                    dropdownColor: const Color(0xFF161924),
                    style: GoogleFonts.firaCode(fontSize: 11, color: Colors.white),
                    items: [
                      DropdownMenuItem(value: 'ALL', child: Text(l10n.logcatAllLevels)),
                      DropdownMenuItem(value: 'E', child: Text(l10n.logcatErrorsLevel)),
                      DropdownMenuItem(value: 'W', child: Text(l10n.logcatWarningsLevel)),
                      DropdownMenuItem(value: 'I', child: Text(l10n.logcatInfoLevel)),
                      DropdownMenuItem(value: 'D', child: Text(l10n.logcatDebugLevel)),
                    ],
                    onChanged: (lvl) {
                      if (lvl != null) {
                        setState(() {
                          _selectedLogLevel = lvl;
                        });
                        _fetchLogcat();
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(width: 6),

              // Play / Pause stream
              _buildActionButton(
                tooltip: _isStreamingLogcat ? l10n.stopLiveStreamTooltip : l10n.startLiveStreamTooltip,
                icon: _isStreamingLogcat ? LucideIcons.pause : LucideIcons.play,
                color: _isStreamingLogcat ? Colors.greenAccent : Colors.white60,
                onTap: () {
                  if (_isStreamingLogcat) {
                    _stopLogcatStream();
                  } else {
                    _startLogcatStream();
                  }
                },
              ),
              _buildActionButton(
                tooltip: l10n.clearDeviceLogsTooltip,
                icon: LucideIcons.trash_2,
                color: Colors.redAccent,
                onTap: _clearLogcat,
              ),
              _buildActionButton(
                tooltip: l10n.copyAllLogsTooltip,
                icon: LucideIcons.copy,
                color: Colors.cyanAccent,
                onTap: () {
                  Clipboard.setData(ClipboardData(text: filteredLines.join('\n')));
                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                    SnackBar(content: Text(l10n.logsCopiedToClipboard)),
                  );
                },
              ),
            ],
          ),
        ),

        // Log content
        Expanded(
          child: filteredLines.isEmpty
              ? Center(
                  child: Text(
                    _isStreamingLogcat ? l10n.waitingForNewLogs : l10n.logsEmptyTapPlay,
                    style: GoogleFonts.firaCode(color: Colors.white38, fontSize: 12),
                  ),
                )
              : ListView.builder(
                  controller: _logScrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  itemCount: filteredLines.length,
                  itemBuilder: (ctx, idx) {
                    final line = filteredLines[idx];
                    Color lineColor = Colors.white70;
                    if (line.contains(' E ') || line.contains(' E/') || line.contains('FATAL') || line.contains('Exception')) {
                      lineColor = Colors.redAccent;
                    } else if (line.contains(' W ') || line.contains(' W/')) {
                      lineColor = Colors.amberAccent;
                    } else if (line.contains(' I ') || line.contains(' I/')) {
                      lineColor = Colors.cyanAccent;
                    }

                    return SelectableText(
                      line,
                      style: GoogleFonts.firaCode(fontSize: 10.5, color: lineColor, height: 1.3),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

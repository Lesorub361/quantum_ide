import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/services/adb_device_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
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

class _DeviceMirrorPanelState extends ConsumerState<DeviceMirrorPanel>
    with WidgetsBindingObserver {
  _DevicePanelSubTab _currentSubTab = _DevicePanelSubTab.screen;

  // Screen mirroring state
  bool _isStreaming = false;
  Uint8List? _currentFrame;
  Size _deviceDisplaySize = const Size(1080, 2400);
  bool _isLoadingFrame = false;
  Timer? _streamTimer;
  int _fpsIntervalMs = 150; // Fallback Rust ADB PNG stream (~6-10 FPS)
  int _lastFrameMs = 0;

  // Real-time H.264 hardware video mirroring state (Android GPU Texture)
  bool _preferLiveVideo = true;
  int? _videoTextureId;
  bool _videoFirstFrame = false;
  int _videoFps = 0;
  Timer? _videoStatsTimer;
  bool _isAndroidNative = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  // Pan gesture tracking for swipe + visual touch feedback (normalized 0..1)
  Offset? _panStartPosition;
  Offset? _panCurrentPosition;
  Offset? _lastTapIndicator;
  Timer? _tapIndicatorTimer;
  Offset? _dragStartNorm;
  Offset? _dragCurrentNorm;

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
    WidgetsBinding.instance.addObserver(this);
    _adbService = ref.read(adbDeviceServiceProvider.notifier);
    if (widget.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _initDevice();
        ref.read(adbDeviceServiceProvider.notifier).startPolling(interval: const Duration(seconds: 15));
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.isActive && mounted) {
      final adb = ref.read(adbDeviceServiceProvider.notifier);
      adb.refreshDevices(silent: true);
      adb.startFastConnectBurst(checks: 10);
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
        unawaited(ref.read(adbDeviceServiceProvider.notifier).stopLiveVideoStream());
      } catch (_) {}
      _streamTimer?.cancel();
      _videoStatsTimer?.cancel();
      _logcatTimer?.cancel();
      _videoTextureId = null;
      _videoFirstFrame = false;
      _videoFps = 0;
      _isStreaming = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    try {
      _adbService?.stopPolling();
      unawaited(_adbService?.stopLiveVideoStream());
    } catch (_) {}
    _streamTimer?.cancel();
    _videoStatsTimer?.cancel();
    _logcatTimer?.cancel();
    _tapIndicatorTimer?.cancel();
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

  void _startPngFallbackLoop() {
    _streamTimer?.cancel();
    _fetchNextFrame();
    _streamTimer = Timer.periodic(Duration(milliseconds: _fpsIntervalMs), (_) {
      if (_isStreaming && mounted && _currentSubTab == _DevicePanelSubTab.screen) {
        _fetchNextFrame();
      }
    });
  }

  Future<void> _startLiveVideoFor(AdbDevice device) async {
    final adb = ref.read(adbDeviceServiceProvider.notifier);
    final res = await adb.startLiveVideoStream(
      deviceId: device.id,
      width: _deviceDisplaySize.width.round(),
      height: _deviceDisplaySize.height.round(),
    );
    if (!mounted || !_isStreaming || _currentSubTab != _DevicePanelSubTab.screen) {
      unawaited(adb.stopLiveVideoStream());
      return;
    }
    final texId = (res?['textureId'] as num?)?.toInt();
    if (texId == null || texId < 0) {
      _startPngFallbackLoop();
      return;
    }
    setState(() {
      _videoTextureId = texId;
      _videoFirstFrame = false;
      _videoFps = 0;
    });
    _videoStatsTimer?.cancel();
    _videoStatsTimer = Timer.periodic(const Duration(milliseconds: 600), (timer) async {
      if (!mounted || !_isStreaming || _videoTextureId != texId) {
        timer.cancel();
        return;
      }
      final stats = await adb.getLiveVideoStats();
      if (!mounted || !_isStreaming || _videoTextureId != texId) return;
      if (stats == null) return;
      final firstFrame = stats['firstFrame'] == true;
      final fps = (stats['fps'] as num?)?.toInt() ?? 0;
      final fallback = stats['fallback'] == true;
      if (fallback) {
        timer.cancel();
        _videoStatsTimer = null;
        unawaited(adb.stopLiveVideoStream());
        if (mounted) {
          setState(() {
            _videoTextureId = null;
            _videoFirstFrame = false;
            _videoFps = 0;
          });
          _startPngFallbackLoop();
        }
        return;
      }
      if (firstFrame) {
        // Stop PNG polling once GPU H.264 stream is actively rendering frames.
        _streamTimer?.cancel();
        _streamTimer = null;
      }
      if (_videoFirstFrame != firstFrame || _videoFps != fps) {
        setState(() {
          _videoFirstFrame = firstFrame;
          _videoFps = fps;
        });
      }
    });
  }

  void _startStream() {
    if (_isStreaming || !mounted) return;
    setState(() {
      _isStreaming = true;
    });
    final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
    if (_isAndroidNative && _preferLiveVideo && selected != null && selected.isOnline) {
      // Grab one instant PNG frame so the screen appears at t=0 before the first IDR keyframe.
      _fetchNextFrame();
      unawaited(_startLiveVideoFor(selected));
    } else {
      _startPngFallbackLoop();
    }
  }

  void _stopStream() {
    _streamTimer?.cancel();
    _streamTimer = null;
    _videoStatsTimer?.cancel();
    _videoStatsTimer = null;
    if (_videoTextureId != null) {
      unawaited(ref.read(adbDeviceServiceProvider.notifier).stopLiveVideoStream());
    }
    if (mounted) {
      setState(() {
        _isStreaming = false;
        _videoTextureId = null;
        _videoFirstFrame = false;
        _videoFps = 0;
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
    if (_videoTextureId != null && _videoFirstFrame) return;
    Future.delayed(const Duration(milliseconds: 120), () {
      if (mounted && _isStreaming && !(_videoTextureId != null && _videoFirstFrame)) {
        _fetchNextFrame();
      }
    });
  }

  // Forward Touch Events (stage BoxConstraints match exact AspectRatio image bounds)
  void _showTapRipple(Offset localOffset, BoxConstraints constraints) {
    if (constraints.maxWidth <= 0 || constraints.maxHeight <= 0) return;
    _tapIndicatorTimer?.cancel();
    setState(() {
      _lastTapIndicator = Offset(
        (localOffset.dx / constraints.maxWidth).clamp(0.0, 1.0),
        (localOffset.dy / constraints.maxHeight).clamp(0.0, 1.0),
      );
    });
    _tapIndicatorTimer = Timer(const Duration(milliseconds: 260), () {
      if (mounted) {
        setState(() => _lastTapIndicator = null);
      }
    });
  }

  void _handleTap(TapUpDetails details, BoxConstraints constraints) {
    final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
    if (selected == null || !selected.isOnline || _currentFrame == null) return;

    final touchPoint = _mapScreenOffsetToDeviceCoordinates(details.localPosition, constraints);
    if (touchPoint != null) {
      _showTapRipple(details.localPosition, constraints);
      ref.read(adbDeviceServiceProvider.notifier).sendTap(touchPoint.dx.toInt(), touchPoint.dy.toInt(), deviceId: selected.id);
      _triggerImmediateRefresh();
    }
  }

  void _handlePanStart(DragStartDetails details, BoxConstraints constraints) {
    _panStartPosition = details.localPosition;
    _panCurrentPosition = details.localPosition;
    if (constraints.maxWidth > 0 && constraints.maxHeight > 0) {
      setState(() {
        _dragStartNorm = Offset(
          (details.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0),
          (details.localPosition.dy / constraints.maxHeight).clamp(0.0, 1.0),
        );
        _dragCurrentNorm = _dragStartNorm;
      });
    }
  }

  void _handlePanUpdate(DragUpdateDetails details, BoxConstraints constraints) {
    _panCurrentPosition = details.localPosition;
    if (constraints.maxWidth > 0 && constraints.maxHeight > 0) {
      setState(() {
        _dragCurrentNorm = Offset(
          (details.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0),
          (details.localPosition.dy / constraints.maxHeight).clamp(0.0, 1.0),
        );
      });
    }
  }

  void _handlePanEnd(DragEndDetails details, BoxConstraints constraints) {
    if (_panStartPosition == null || _panCurrentPosition == null) {
      if (_dragStartNorm != null || _dragCurrentNorm != null) {
        setState(() {
          _dragStartNorm = null;
          _dragCurrentNorm = null;
        });
      }
      return;
    }
    final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
    if (selected == null || !selected.isOnline) {
      setState(() {
        _dragStartNorm = null;
        _dragCurrentNorm = null;
      });
      _panStartPosition = null;
      _panCurrentPosition = null;
      return;
    }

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

    setState(() {
      _dragStartNorm = null;
      _dragCurrentNorm = null;
    });
    _panStartPosition = null;
    _panCurrentPosition = null;
  }

  Offset? _mapScreenOffsetToDeviceCoordinates(Offset localOffset, BoxConstraints constraints) {
    final containerW = constraints.maxWidth;
    final containerH = constraints.maxHeight;
    if (containerW <= 0 || containerH <= 0) return null;
    final deviceAspect = _deviceDisplaySize.width / _deviceDisplaySize.height;
    final containerAspect = containerW / containerH;

    double renderedW;
    double renderedH;
    double offsetX;
    double offsetY;

    if (containerAspect > deviceAspect) {
      renderedH = containerH;
      renderedW = containerH * deviceAspect;
      offsetX = (containerW - renderedW) / 2;
      offsetY = 0;
    } else {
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

  Future<void> _saveScreenshot(AdbDevice device) async {
    final l10n = AppLocalizations.of(context)!;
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
          SnackBar(
            backgroundColor: const Color(0xFF1E2230),
            content: Text(l10n.screenshotSaved(path), style: GoogleFonts.firaCode(fontSize: 11)),
          ),
        );
      }
    } catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(l10n.screenshotError('$e'))),
        );
      }
    }
  }

  Future<void> _askAiAboutScreen(AdbDevice device) async {
    final adbNotifier = ref.read(adbDeviceServiceProvider.notifier);
    Uint8List? bytes = _currentFrame;
    if (bytes == null || bytes.isEmpty) {
      try {
        bytes = await adbNotifier.captureScreenFrame(deviceId: device.id);
      } catch (_) {}
    }

    final ws = ref.read(workspaceProvider).currentPath;
    final dest = (ws != null && ws.isNotEmpty)
        ? p.join(ws, '.quantum', 'previews', 'ai_phone_check.png')
        : null;
    String saved = '';
    try {
      saved = await adbNotifier.takeScreenshot(localDestPath: dest, deviceId: device.id);
    } catch (_) {}

    final attachments = <RoxumAttachment>[
      if (bytes != null && bytes.isNotEmpty)
        RoxumAttachment(
          name: 'phone_screen.png',
          mimeType: 'image/png',
          base64Data: base64Encode(bytes),
          sizeBytes: bytes.length,
        ),
    ];

    if (!mounted) return;
    ref.read(rightAiPanelOpenProvider.notifier).state = true;
    final connLabel = device.isUsbBridged
        ? 'USB-OTG'
        : (device.isUsb ? 'USB' : 'Wi-Fi');
    unawaited(
      ref.read(roxumChatProvider.notifier).sendPrompt(
        'Посмотри на прикреплённый скриншот подключённого телефона ${device.displayTitle} ($connLabel · ${device.id})'
        '${saved.isNotEmpty ? " (также сохранён в $saved)" : ""}. '
        'Вызови androidUiTree и inspectAppLogs, чтобы точно понять, что сейчас открыто на экране и есть ли ошибки.',
        attachments: attachments,
      ),
    );
  }

  Future<void> _openFullscreenMirror(AdbDevice initialDevice) async {
    final wasStreaming = _isStreaming;
    if (wasStreaming) {
      _stopStream();
    }
    await showDialog<void>(
      context: context,
      useSafeArea: true,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      builder: (ctx) => _FullscreenDeviceMirrorDialog(
        initialDevice: initialDevice,
        fpsIntervalMs: _fpsIntervalMs,
        preferLiveVideo: _preferLiveVideo,
        onSaveScreenshot: _saveScreenshot,
        onAskAi: (d) {
          Navigator.of(ctx).pop();
          _askAiAboutScreen(d);
        },
        onInstallApk: _showInstallApkDialog,
        onSendText: _showTextInputDialog,
        onFpsChanged: (val) {
          if (mounted) {
            setState(() => _fpsIntervalMs = val);
          }
        },
      ),
    );
    if (mounted && wasStreaming && _currentSubTab == _DevicePanelSubTab.screen) {
      final sel = ref.read(adbDeviceServiceProvider).selectedDevice;
      if (sel != null && sel.isOnline) {
        _startStream();
      }
    }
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
            onSubmitted: (val) async {
              Navigator.pop(ctx);
              if (val.isNotEmpty) {
                final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
                if (selected != null) {
                  final err = await ref.read(adbDeviceServiceProvider.notifier).sendText(val, deviceId: selected.id);
                  if (err != null && mounted) {
                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      SnackBar(
                        backgroundColor: const Color(0xFF332612),
                        content: Text(err, style: GoogleFonts.firaCode(fontSize: 11, color: Colors.orangeAccent)),
                      ),
                    );
                  }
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
              onPressed: () async {
                Navigator.pop(ctx);
                final val = textController.text;
                if (val.isNotEmpty) {
                  final selected = ref.read(adbDeviceServiceProvider).selectedDevice;
                  if (selected != null) {
                    final err = await ref.read(adbDeviceServiceProvider.notifier).sendText(val, deviceId: selected.id);
                    if (err != null && mounted) {
                      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                        SnackBar(
                          backgroundColor: const Color(0xFF332612),
                          content: Text(err, style: GoogleFonts.firaCode(fontSize: 11, color: Colors.orangeAccent)),
                        ),
                      );
                    }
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

    final wasStreaming = _isStreaming;
    if (wasStreaming) {
      // Free full USB bandwidth while pushing & installing APK.
      _stopStream();
    }
    try {
      final res = await ref.read(adbDeviceServiceProvider.notifier).installAndRun(apkPath: apkPath, deviceId: selected.id);

      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            backgroundColor: res.contains('Success') ? const Color(0xFF14301E) : const Color(0xFF381616),
            content: Text(res, style: GoogleFonts.firaCode(color: res.contains('Success') ? Colors.greenAccent : Colors.redAccent, fontSize: 12)),
          ),
        );
      }
    } finally {
      if (mounted && wasStreaming && _currentSubTab == _DevicePanelSubTab.screen) {
        _startStream();
      }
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
    final isScreen = _currentSubTab == _DevicePanelSubTab.screen;
    final isOnline = selectedDevice != null && selectedDevice.isOnline;

    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 6),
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
          // Compact segmented toggle: [Экран | Logcat]
          Container(
            height: 28,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildSubTabButton(
                  title: l10n.previewScreenMode,
                  icon: LucideIcons.smartphone,
                  isSelected: isScreen,
                  onTap: () {
                    setState(() => _currentSubTab = _DevicePanelSubTab.screen);
                    if (!_isStreaming && isOnline) {
                      _startStream();
                    }
                  },
                ),
                _buildSubTabButton(
                  title: 'Logcat',
                  icon: LucideIcons.terminal,
                  isSelected: !isScreen,
                  onTap: () {
                    if (_isStreaming) _stopStream();
                    setState(() => _currentSubTab = _DevicePanelSubTab.logcat);
                    if (!_isStreamingLogcat && isOnline) {
                      _startLogcatStream();
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          // Device selector pill
          Expanded(child: _deviceSelector(adbState, selectedDevice, l10n)),
          const SizedBox(width: 4),
          // Right compact action icons (single row, zero wrap, zero overlay on phone)
          if (isScreen && isOnline)
            _buildActionButton(
              tooltip: _isStreaming ? l10n.pauseStreamTooltip : l10n.resumeStreamTooltip,
              icon: _isStreaming ? LucideIcons.pause : LucideIcons.play,
              color: _isStreaming ? Colors.greenAccent : Colors.white60,
              onTap: () {
                if (_isStreaming) {
                  _stopStream();
                } else {
                  _startStream();
                }
              },
            ),
          _buildActionButton(
            tooltip: l10n.installBuiltApkTooltip,
            icon: LucideIcons.package,
            color: Colors.amberAccent,
            onTap: _showInstallApkDialog,
          ),
          if (selectedDevice != null && isOnline) ...[
            _buildActionButton(
              tooltip: 'Спросить ИИ про этот экран',
              icon: LucideIcons.sparkles,
              color: const Color(0xFFA78BFA),
              onTap: () => _askAiAboutScreen(selectedDevice),
            ),
            _buildActionButton(
              tooltip: 'На весь экран',
              icon: LucideIcons.maximize_2,
              color: Colors.cyanAccent,
              onTap: () => _openFullscreenMirror(selectedDevice),
            ),
          ],
          PopupMenuButton<String>(
            tooltip: 'Ещё действия ADB',
            color: const Color(0xFF161924),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 220),
            onSelected: (value) async {
              final adb = ref.read(adbDeviceServiceProvider.notifier);
              switch (value) {
                case 'usb':
                  final msg = await adb.connectUsbOtg();
                  if (mounted) {
                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      SnackBar(
                        backgroundColor: const Color(0xFF1E2230),
                        content: Text(msg, style: GoogleFonts.firaCode(fontSize: 11)),
                      ),
                    );
                  }
                  break;
                case 'wifi':
                  await _showWifiConnectDialog();
                  break;
                case 'screenshot':
                  if (selectedDevice != null && selectedDevice.isOnline) {
                    await _saveScreenshot(selectedDevice);
                  }
                  break;
                case 'toggle_video_mode':
                  setState(() => _preferLiveVideo = !_preferLiveVideo);
                  if (_isStreaming) {
                    _stopStream();
                    _startStream();
                  }
                  break;
                case 'fps_100':
                case 'fps_250':
                case 'fps_500':
                case 'fps_1000':
                  final ms = int.parse(value.substring(4));
                  setState(() => _fpsIntervalMs = ms);
                  if (_isStreaming) {
                    _stopStream();
                    _startStream();
                  }
                  break;
                case 'refresh':
                  await adb.refreshDevices();
                  break;
                case 'fix_adb':
                  final res = await adb.fixAdbEnvironment();
                  if (mounted) {
                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      SnackBar(
                        backgroundColor: const Color(0xFF1E2230),
                        content: Text(res, style: GoogleFonts.firaCode(fontSize: 11)),
                      ),
                    );
                  }
                  break;
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: 'usb',
                child: Row(
                  children: [
                    const Icon(LucideIcons.cable, size: 15, color: Colors.greenAccent),
                    const SizedBox(width: 10),
                    Text(l10n.connectUsbOtgTooltip, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'wifi',
                child: Row(
                  children: [
                    const Icon(LucideIcons.wifi, size: 15, color: Colors.cyanAccent),
                    const SizedBox(width: 10),
                    Text(l10n.connectWifiTooltip, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
              if (selectedDevice != null && selectedDevice.isOnline)
                PopupMenuItem(
                  value: 'screenshot',
                  child: Row(
                    children: [
                      const Icon(LucideIcons.camera, size: 15, color: Colors.cyanAccent),
                      const SizedBox(width: 10),
                      Text(l10n.takeScreenshotTooltip, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              if (_isAndroidNative)
                PopupMenuItem(
                  value: 'toggle_video_mode',
                  child: Row(
                    children: [
                      Icon(
                        _preferLiveVideo ? LucideIcons.check : LucideIcons.circle,
                        size: 13,
                        color: _preferLiveVideo ? Colors.greenAccent : Colors.white24,
                      ),
                      const SizedBox(width: 10),
                      const Text('Видеопоток H.264 (30–60 FPS)', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              const PopupMenuDivider(),
              for (final entry in const [
                (100, '10 FPS (Ultra)'),
                (250, '4 FPS (Быстро)'),
                (500, '2 FPS (Стандарт)'),
                (1000, '1 FPS (Эко)'),
              ])
                PopupMenuItem(
                  value: 'fps_${entry.$1}',
                  child: Row(
                    children: [
                      Icon(
                        _fpsIntervalMs == entry.$1 ? LucideIcons.check : LucideIcons.circle,
                        size: 13,
                        color: _fpsIntervalMs == entry.$1 ? Colors.greenAccent : Colors.white24,
                      ),
                      const SizedBox(width: 10),
                      Text(entry.$2, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'refresh',
                child: Row(
                  children: [
                    const Icon(LucideIcons.refresh_cw, size: 15, color: Colors.white70),
                    const SizedBox(width: 10),
                    Text(l10n.refreshDevicesTooltip, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'fix_adb',
                child: Row(
                  children: [
                    const Icon(LucideIcons.wrench, size: 15, color: Colors.purpleAccent),
                    const SizedBox(width: 10),
                    Text(l10n.fixAdbTooltip, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ],
            child: Container(
              width: 28,
              height: 28,
              margin: const EdgeInsets.only(left: 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 0.8),
              ),
              child: const Icon(LucideIcons.ellipsis_vertical, size: 14, color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }

  Widget _deviceSelector(AdbDeviceState adbState, AdbDevice? selectedDevice, AppLocalizations l10n) {
    final dotColor = selectedDevice == null
        ? Colors.white24
        : (selectedDevice.isOnline
            ? Colors.greenAccent
            : (selectedDevice.isUnauthorized ? Colors.orangeAccent : Colors.redAccent));

    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<AdbDevice>(
          isExpanded: true,
          isDense: true,
          value: selectedDevice,
          hint: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  adbState.devices.isEmpty ? l10n.noDevicesConnected : l10n.selectDevice,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.firaCode(fontSize: 10.5, color: Colors.white60),
                ),
              ),
            ],
          ),
          dropdownColor: const Color(0xFF161924),
          icon: const Icon(LucideIcons.chevron_down, size: 13, color: Colors.white54),
          selectedItemBuilder: (context) => adbState.devices.map((device) {
            final isUsb = device.isUsbBridged || device.isUsb;
            final tag = isUsb ? 'USB' : (device.connectionType == AdbConnectionType.emulator ? 'EMU' : 'Wi-Fi');
            final tagColor = isUsb ? Colors.greenAccent : Colors.cyanAccent;
            final extras = <String>[
              if (device.androidVersion != null) device.androidVersion!,
              if (device.batteryLevel != null) '${device.batteryLevel}%',
            ].join(' · ');
            return Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: device.isOnline
                        ? Colors.greenAccent
                        : (device.isUnauthorized ? Colors.orangeAccent : Colors.redAccent),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: tagColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    tag,
                    style: GoogleFonts.firaCode(fontSize: 9, fontWeight: FontWeight.bold, color: tagColor),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    extras.isEmpty ? device.displayTitle : '${device.displayTitle} · $extras',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.firaCode(fontSize: 10.5, color: Colors.white),
                  ),
                ),
              ],
            );
          }).toList(),
          items: adbState.devices.map((device) {
            final isUsb = device.isUsbBridged || device.isUsb;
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
                  Text(
                    isUsb ? 'USB' : (device.connectionType == AdbConnectionType.emulator ? 'EMU' : 'Wi-Fi'),
                    style: GoogleFonts.firaCode(
                      fontSize: 9.5,
                      color: isUsb ? Colors.greenAccent : Colors.cyanAccent,
                      fontWeight: FontWeight.bold,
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: isSelected ? Colors.cyanAccent.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: isSelected ? Colors.cyanAccent : Colors.white54),
            const SizedBox(width: 4),
            Text(
              title,
              style: GoogleFonts.firaCode(
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? Colors.cyanAccent : Colors.white60,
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
      margin: const EdgeInsets.only(left: 3),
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
                border: Border.all(color: color.withValues(alpha: 0.24), width: 0.8),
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
    return Container(
      color: const Color(0xFF0B0E14),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 460),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF121620),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(LucideIcons.smartphone, color: Colors.cyanAccent, size: 26),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.connectPhoneInstructionsTitle,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.firaCode(fontSize: 14.5, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.connectPhoneInstructionsBody,
                  style: TextStyle(fontSize: 11.5, height: 1.45, color: Colors.white.withValues(alpha: 0.7)),
                ),
                if (adbState.rawUsbDevices.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.amberAccent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.25)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(LucideIcons.cable, size: 13, color: Colors.amberAccent),
                            const SizedBox(width: 6),
                            Text(
                              'Обнаружено USB-устройство:',
                              style: GoogleFonts.firaCode(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.amberAccent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        for (final u in adbState.rawUsbDevices)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              '• ${"${u['manufacturer'] ?? ''} ${u['product'] ?? ''}".trim().isEmpty ? u['deviceName'] : "${u['manufacturer'] ?? ''} ${u['product'] ?? ''}".trim()} — ${u['modeDescription'] ?? (u['hasAdbInterface'] == true ? 'ADB доступен' : 'Отладка по USB выключена')}',
                              style: GoogleFonts.firaCode(fontSize: 10, color: Colors.white70),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.greenAccent,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      ),
                      icon: const Icon(LucideIcons.cable, size: 15),
                      label: Text(l10n.connectViaUsbOtg, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5)),
                      onPressed: () async {
                        final msg = await ref.read(adbDeviceServiceProvider.notifier).connectUsbOtg();
                        if (mounted) {
                          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                            SnackBar(backgroundColor: const Color(0xFF1E2230), content: Text(msg, style: GoogleFonts.firaCode(fontSize: 11))),
                          );
                        }
                      },
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.cyanAccent.withValues(alpha: 0.14),
                        foregroundColor: Colors.cyanAccent,
                        side: const BorderSide(color: Colors.cyanAccent),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      ),
                      icon: const Icon(LucideIcons.wifi, size: 15),
                      label: Text(l10n.viaWifiAction, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5)),
                      onPressed: _showWifiConnectDialog,
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      ),
                      icon: const Icon(LucideIcons.refresh_cw, size: 13),
                      label: Text(l10n.refresh, style: const TextStyle(fontSize: 11.5)),
                      onPressed: () => ref.read(adbDeviceServiceProvider.notifier).refreshDevices(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneStage(AdbDevice device) {
    final l10n = AppLocalizations.of(context)!;
    final aspect = (_deviceDisplaySize.height > 0 && _deviceDisplaySize.width > 0)
        ? (_deviceDisplaySize.width / _deviceDisplaySize.height)
        : (9 / 19.5);

    if (device.isUnauthorized) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF141824),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.orangeAccent.withValues(alpha: 0.35)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.shield_alert, color: Colors.orangeAccent, size: 42),
                const SizedBox(height: 12),
                Text(
                  l10n.rsaConfirmationRequired,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.firaCode(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.rsaConfirmationInstructions,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, height: 1.45, color: Colors.white.withValues(alpha: 0.72)),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 1.8, color: Colors.orangeAccent),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Авто-проверка каждые 2 с…',
                      style: GoogleFonts.firaCode(fontSize: 10.5, color: Colors.orangeAccent),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orangeAccent,
                        foregroundColor: Colors.black,
                      ),
                      icon: const Icon(LucideIcons.check, size: 14),
                      label: const Text('Я нажал OK — подключить', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5)),
                      onPressed: () => ref.read(adbDeviceServiceProvider.notifier).reconnectDevice(device.id),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                      ),
                      icon: const Icon(LucideIcons.cable, size: 13),
                      label: const Text('Сбросить USB', style: TextStyle(fontSize: 11.5)),
                      onPressed: () => ref.read(adbDeviceServiceProvider.notifier).connectUsbOtg(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (device.isOffline) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF141824),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.circle_alert, color: Colors.redAccent, size: 42),
                const SizedBox(height: 12),
                Text(
                  l10n.deviceOfflineTitle(device.id),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.firaCode(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.deviceOfflineInstructions,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, height: 1.45, color: Colors.white.withValues(alpha: 0.7)),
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
                        SnackBar(backgroundColor: const Color(0xFF1E2230), content: Text(msg, style: GoogleFonts.firaCode(fontSize: 11))),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    final hasLiveVideo = _videoTextureId != null && _videoFirstFrame;
    if (_currentFrame == null && !hasLiveVideo) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(color: Colors.cyanAccent, strokeWidth: 2)),
            const SizedBox(height: 10),
            Text(
              l10n.capturingScreen(device.displayTitle),
              style: GoogleFonts.firaCode(color: Colors.white60, fontSize: 11.5),
            ),
          ],
        ),
      );
    }

    // Framed phone bezel — ZERO persistent overlays floating on top of the screen!
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: AspectRatio(
          aspectRatio: aspect,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.55),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16.5),
              child: LayoutBuilder(
                builder: (context, stageConstraints) {
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) => _handleTap(details, stageConstraints),
                    onPanStart: (details) => _handlePanStart(details, stageConstraints),
                    onPanUpdate: (details) => _handlePanUpdate(details, stageConstraints),
                    onPanEnd: (details) => _handlePanEnd(details, stageConstraints),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (hasLiveVideo)
                          Texture(
                            textureId: _videoTextureId!,
                            filterQuality: FilterQuality.medium,
                          )
                        else if (_currentFrame != null)
                          Image.memory(
                            _currentFrame!,
                            gaplessPlayback: true,
                            fit: BoxFit.fill,
                          ),
                        if (_lastTapIndicator != null ||
                            (_dragStartNorm != null && _dragCurrentNorm != null))
                          IgnorePointer(
                            child: CustomPaint(
                              painter: _TouchFeedbackPainter(
                                tapNorm: _lastTapIndicator,
                                dragStartNorm: _dragStartNorm,
                                dragCurrentNorm: _dragCurrentNorm,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLatencyChip({required bool compact}) {
    final isRust = ref.read(adbDeviceServiceProvider.notifier).isRustAdbActive;
    final hasLiveVideo = _videoTextureId != null && _videoFirstFrame;
    final fps = (1000 / _fpsIntervalMs).round();
    final label = hasLiveVideo
        ? (compact
            ? 'LIVE'
            : 'LIVE ${_videoFps > 0 ? "${_videoFps}fps" : "H264"}')
        : (_lastFrameMs > 0
            ? (compact ? '${_lastFrameMs}ms' : '${isRust ? "Rust" : "ADB"} ${_lastFrameMs}ms')
            : '$fps FPS');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.greenAccent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.25), width: 0.6),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: GoogleFonts.firaCode(fontSize: compact ? 8.5 : 9.5, color: Colors.greenAccent, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildSideHardwareRail(AdbDevice device) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: 48,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        border: Border(
          left: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildRailButton(tooltip: l10n.navBackTooltip, icon: LucideIcons.arrow_left, onTap: () => _sendKey(4)),
            _buildRailButton(tooltip: l10n.navHomeTooltip, icon: LucideIcons.circle, onTap: () => _sendKey(3)),
            _buildRailButton(tooltip: l10n.navRecentsTooltip, icon: LucideIcons.square, onTap: () => _sendKey(187)),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Divider(height: 1, color: Colors.white12),
            ),
            _buildRailButton(tooltip: l10n.navTextInputTooltip, icon: LucideIcons.keyboard, color: Colors.cyanAccent, onTap: _showTextInputDialog),
            _buildRailButton(tooltip: l10n.takeScreenshotTooltip, icon: LucideIcons.camera, color: Colors.cyanAccent, onTap: () => _saveScreenshot(device)),
            _buildRailButton(tooltip: l10n.navVolumeUpTooltip, icon: LucideIcons.volume_2, onTap: () => _sendKey(24)),
            _buildRailButton(tooltip: l10n.navVolumeDownTooltip, icon: LucideIcons.volume_1, onTap: () => _sendKey(25)),
            _buildRailButton(tooltip: l10n.navPowerTooltip, icon: LucideIcons.power, color: Colors.redAccent, onTap: () => _sendKey(26)),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Divider(height: 1, color: Colors.white12),
            ),
            _buildLatencyChip(compact: true),
            const SizedBox(height: 4),
            Text(
              '${(1000 / _fpsIntervalMs).round()}fps',
              style: GoogleFonts.firaCode(fontSize: 8.5, color: Colors.white38),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRailButton({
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
          width: 36,
          height: 34,
          margin: const EdgeInsets.symmetric(vertical: 1.5),
          alignment: Alignment.center,
          child: Icon(icon, size: 17, color: color),
        ),
      ),
    );
  }

  Widget _buildBottomHardwareBar(AdbDevice device) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              children: [
                _buildNavButton(tooltip: l10n.navBackTooltip, icon: LucideIcons.arrow_left, onTap: () => _sendKey(4)),
                _buildNavButton(tooltip: l10n.navHomeTooltip, icon: LucideIcons.circle, onTap: () => _sendKey(3)),
                _buildNavButton(tooltip: l10n.navRecentsTooltip, icon: LucideIcons.square, onTap: () => _sendKey(187)),
                const VerticalDivider(width: 12, indent: 8, endIndent: 8, color: Colors.white12),
                _buildNavButton(tooltip: l10n.navTextInputTooltip, icon: LucideIcons.keyboard, color: Colors.cyanAccent, onTap: _showTextInputDialog),
                _buildNavButton(tooltip: l10n.takeScreenshotTooltip, icon: LucideIcons.camera, color: Colors.cyanAccent, onTap: () => _saveScreenshot(device)),
                _buildNavButton(tooltip: l10n.navVolumeDownTooltip, icon: LucideIcons.volume_1, onTap: () => _sendKey(25)),
                _buildNavButton(tooltip: l10n.navVolumeUpTooltip, icon: LucideIcons.volume_2, onTap: () => _sendKey(24)),
                _buildNavButton(tooltip: l10n.navPowerTooltip, icon: LucideIcons.power, color: Colors.redAccent, onTap: () => _sendKey(26)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _buildLatencyChip(compact: false),
          ),
        ],
      ),
    );
  }

  Widget _buildMirroringView(AdbDevice device) {
    return Container(
      color: const Color(0xFF0B0E14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 420;
          if (isWide) {
            return Row(
              children: [
                Expanded(child: _buildPhoneStage(device)),
                _buildSideHardwareRail(device),
              ],
            );
          }
          return Column(
            children: [
              Expanded(child: _buildPhoneStage(device)),
              _buildBottomHardwareBar(device),
            ],
          );
        },
      ),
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Icon(icon, size: 17, color: color),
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

class _TouchFeedbackPainter extends CustomPainter {
  final Offset? tapNorm;
  final Offset? dragStartNorm;
  final Offset? dragCurrentNorm;

  const _TouchFeedbackPainter({
    this.tapNorm,
    this.dragStartNorm,
    this.dragCurrentNorm,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (tapNorm != null) {
      final center = Offset(tapNorm!.dx * size.width, tapNorm!.dy * size.height);
      final fillPaint = Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.22)
        ..style = PaintingStyle.fill;
      final ringPaint = Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawCircle(center, 16, fillPaint);
      canvas.drawCircle(center, 16, ringPaint);
    }
    if (dragStartNorm != null && dragCurrentNorm != null) {
      final p1 = Offset(dragStartNorm!.dx * size.width, dragStartNorm!.dy * size.height);
      final p2 = Offset(dragCurrentNorm!.dx * size.width, dragCurrentNorm!.dy * size.height);
      final linePaint = Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.7)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p1, p2, linePaint);
      canvas.drawCircle(p1, 6, Paint()..color = Colors.cyanAccent.withValues(alpha: 0.55));
      canvas.drawCircle(p2, 8, Paint()..color = Colors.cyanAccent);
    }
  }

  @override
  bool shouldRepaint(covariant _TouchFeedbackPainter oldDelegate) =>
      oldDelegate.tapNorm != tapNorm ||
      oldDelegate.dragStartNorm != dragStartNorm ||
      oldDelegate.dragCurrentNorm != dragCurrentNorm;
}

class _FullscreenDeviceMirrorDialog extends ConsumerStatefulWidget {
  final AdbDevice initialDevice;
  final int fpsIntervalMs;
  final bool preferLiveVideo;
  final Future<void> Function(AdbDevice device) onSaveScreenshot;
  final void Function(AdbDevice device) onAskAi;
  final Future<void> Function() onInstallApk;
  final Future<void> Function() onSendText;
  final ValueChanged<int> onFpsChanged;

  const _FullscreenDeviceMirrorDialog({
    required this.initialDevice,
    required this.fpsIntervalMs,
    required this.preferLiveVideo,
    required this.onSaveScreenshot,
    required this.onAskAi,
    required this.onInstallApk,
    required this.onSendText,
    required this.onFpsChanged,
  });

  @override
  ConsumerState<_FullscreenDeviceMirrorDialog> createState() =>
      _FullscreenDeviceMirrorDialogState();
}

class _FullscreenDeviceMirrorDialogState
    extends ConsumerState<_FullscreenDeviceMirrorDialog> {
  Uint8List? _frame;
  Size _displaySize = const Size(1080, 2400);
  int _lastFrameMs = 0;
  int _intervalMs = 150;
  bool _loading = false;
  bool _streaming = true;
  Timer? _timer;
  int? _videoTextureId;
  bool _videoFirstFrame = false;
  int _videoFps = 0;
  Timer? _videoStatsTimer;
  final bool _isAndroidNative = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  Offset? _tapNorm;
  Timer? _tapTimer;
  Offset? _dragStartLocal;
  Offset? _dragCurLocal;
  Offset? _dragStartNorm;
  Offset? _dragCurNorm;

  @override
  void initState() {
    super.initState();
    _intervalMs = widget.fpsIntervalMs;
    _initMirror();
  }

  Future<void> _initMirror() async {
    await _loadSize();
    if (!mounted) return;
    _startMirror();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _videoStatsTimer?.cancel();
    _tapTimer?.cancel();
    if (_videoTextureId != null) {
      unawaited(ref.read(adbDeviceServiceProvider.notifier).stopLiveVideoStream());
    }
    super.dispose();
  }

  Future<void> _loadSize() async {
    final size = await ref
        .read(adbDeviceServiceProvider.notifier)
        .getDeviceDisplaySize(deviceId: widget.initialDevice.id);
    if (mounted) setState(() => _displaySize = size);
  }

  void _startTimer() {
    _timer?.cancel();
    _fetchFrame();
    _timer = Timer.periodic(Duration(milliseconds: _intervalMs), (_) {
      if (_streaming && mounted) _fetchFrame();
    });
  }

  void _startMirror() {
    if (!_streaming || !mounted) return;
    final dev = ref.read(adbDeviceServiceProvider).selectedDevice ?? widget.initialDevice;
    if (_isAndroidNative && widget.preferLiveVideo && dev.isOnline) {
      _fetchFrame();
      unawaited(_startLiveVideo(dev));
    } else {
      _startTimer();
    }
  }

  Future<void> _startLiveVideo(AdbDevice dev) async {
    final adb = ref.read(adbDeviceServiceProvider.notifier);
    final res = await adb.startLiveVideoStream(
      deviceId: dev.id,
      width: _displaySize.width.round(),
      height: _displaySize.height.round(),
    );
    if (!mounted || !_streaming) {
      unawaited(adb.stopLiveVideoStream());
      return;
    }
    final texId = (res?['textureId'] as num?)?.toInt();
    if (texId == null || texId < 0) {
      _startTimer();
      return;
    }
    setState(() {
      _videoTextureId = texId;
      _videoFirstFrame = false;
      _videoFps = 0;
    });
    _videoStatsTimer?.cancel();
    _videoStatsTimer = Timer.periodic(const Duration(milliseconds: 600), (timer) async {
      if (!mounted || !_streaming || _videoTextureId != texId) {
        timer.cancel();
        return;
      }
      final stats = await adb.getLiveVideoStats();
      if (!mounted || !_streaming || _videoTextureId != texId || stats == null) return;
      final firstFrame = stats['firstFrame'] == true;
      final fps = (stats['fps'] as num?)?.toInt() ?? 0;
      final fallback = stats['fallback'] == true;
      if (fallback) {
        timer.cancel();
        _videoStatsTimer = null;
        unawaited(adb.stopLiveVideoStream());
        if (mounted) {
          setState(() {
            _videoTextureId = null;
            _videoFirstFrame = false;
            _videoFps = 0;
          });
          _startTimer();
        }
        return;
      }
      if (firstFrame) {
        _timer?.cancel();
        _timer = null;
      }
      if (_videoFirstFrame != firstFrame || _videoFps != fps) {
        setState(() {
          _videoFirstFrame = firstFrame;
          _videoFps = fps;
        });
      }
    });
  }

  void _stopMirror() {
    _timer?.cancel();
    _timer = null;
    _videoStatsTimer?.cancel();
    _videoStatsTimer = null;
    if (_videoTextureId != null) {
      unawaited(ref.read(adbDeviceServiceProvider.notifier).stopLiveVideoStream());
    }
    if (mounted) {
      setState(() {
        _videoTextureId = null;
        _videoFirstFrame = false;
        _videoFps = 0;
      });
    }
  }

  Future<void> _fetchFrame() async {
    if (_loading || !mounted) return;
    final dev = ref.read(adbDeviceServiceProvider).selectedDevice ?? widget.initialDevice;
    if (!dev.isOnline) return;
    _loading = true;
    final sw = Stopwatch()..start();
    try {
      final bytes = await ref
          .read(adbDeviceServiceProvider.notifier)
          .captureScreenFrame(deviceId: dev.id);
      sw.stop();
      if (mounted && bytes != null && bytes.isNotEmpty) {
        setState(() {
          _frame = bytes;
          _lastFrameMs = sw.elapsedMilliseconds;
        });
      }
    } catch (_) {
    } finally {
      _loading = false;
    }
  }

  void _sendKey(int code, AdbDevice dev) {
    ref.read(adbDeviceServiceProvider.notifier).sendKeyEvent(code, deviceId: dev.id);
    Future.delayed(const Duration(milliseconds: 120), () {
      if (mounted && _streaming) _fetchFrame();
    });
  }

  Offset _toDevice(Offset local, BoxConstraints c) => Offset(
    ((local.dx / c.maxWidth) * _displaySize.width).clamp(0, _displaySize.width),
    ((local.dy / c.maxHeight) * _displaySize.height).clamp(0, _displaySize.height),
  );

  @override
  Widget build(BuildContext context) {
    final adbState = ref.watch(adbDeviceServiceProvider);
    final dev = adbState.selectedDevice ?? widget.initialDevice;
    final isUsb = dev.isUsbBridged || dev.isUsb;
    final aspect = (_displaySize.height > 0 && _displaySize.width > 0)
        ? _displaySize.width / _displaySize.height
        : 9 / 19.5;
    final isRust = ref.read(adbDeviceServiceProvider.notifier).isRustAdbActive;

    return Dialog(
      insetPadding: const EdgeInsets.all(10),
      backgroundColor: const Color(0xFF0B0E14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF131722),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dev.isOnline ? Colors.greenAccent : Colors.orangeAccent,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    dev.displayTitle,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.firaCode(fontSize: 12.5, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: (isUsb ? Colors.greenAccent : Colors.cyanAccent).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    isUsb ? 'USB-OTG' : 'Wi-Fi',
                    style: GoogleFonts.firaCode(
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      color: isUsb ? Colors.greenAccent : Colors.cyanAccent,
                    ),
                  ),
                ),
                if (_videoTextureId != null && _videoFirstFrame) ...[
                  const SizedBox(width: 8),
                  Text(
                    'LIVE ${_videoFps > 0 ? "${_videoFps}fps" : "H264"}',
                    style: GoogleFonts.firaCode(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.greenAccent),
                  ),
                ] else if (_lastFrameMs > 0) ...[
                  const SizedBox(width: 8),
                  Text(
                    '${isRust ? "Rust" : "ADB"} ${_lastFrameMs}ms',
                    style: GoogleFonts.firaCode(fontSize: 10, color: Colors.greenAccent),
                  ),
                ],
                const Spacer(),
                PopupMenuButton<int>(
                  tooltip: 'FPS',
                  color: const Color(0xFF161924),
                  onSelected: (val) {
                    setState(() => _intervalMs = val);
                    widget.onFpsChanged(val);
                    _startTimer();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 100, child: Text('10 FPS (Ultra)')),
                    PopupMenuItem(value: 250, child: Text('4 FPS (Быстро)')),
                    PopupMenuItem(value: 500, child: Text('2 FPS (Стандарт)')),
                    PopupMenuItem(value: 1000, child: Text('1 FPS (Эко)')),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Text(
                      '${(1000 / _intervalMs).round()} FPS',
                      style: GoogleFonts.firaCode(fontSize: 10.5, color: Colors.white70),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: _streaming ? 'Пауза' : 'Продолжить',
                  iconSize: 18,
                  icon: Icon(_streaming ? LucideIcons.pause : LucideIcons.play, color: _streaming ? Colors.greenAccent : Colors.white60),
                  onPressed: () {
                    setState(() => _streaming = !_streaming);
                    if (_streaming) {
                      _startMirror();
                    } else {
                      _stopMirror();
                    }
                  },
                ),
                IconButton(
                  tooltip: 'Установить APK',
                  iconSize: 18,
                  icon: const Icon(LucideIcons.package, color: Colors.amberAccent),
                  onPressed: widget.onInstallApk,
                ),
                IconButton(
                  tooltip: 'Скриншот',
                  iconSize: 18,
                  icon: const Icon(LucideIcons.camera, color: Colors.cyanAccent),
                  onPressed: () => widget.onSaveScreenshot(dev),
                ),
                IconButton(
                  tooltip: 'Спросить ИИ про этот экран',
                  iconSize: 18,
                  icon: const Icon(LucideIcons.sparkles, color: Color(0xFFA78BFA)),
                  onPressed: () => widget.onAskAi(dev),
                ),
                IconButton(
                  tooltip: 'Закрыть',
                  iconSize: 18,
                  icon: const Icon(LucideIcons.x, color: Colors.white70),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stage = Center(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: AspectRatio(
                      aspectRatio: aspect,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.16), width: 1.5),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18.5),
                          child: (_frame == null && !(_videoTextureId != null && _videoFirstFrame))
                              ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent, strokeWidth: 2))
                              : LayoutBuilder(
                                  builder: (ctx, c) => GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTapUp: (d) {
                                      final pt = _toDevice(d.localPosition, c);
                                      _tapTimer?.cancel();
                                      setState(() {
                                        _tapNorm = Offset(
                                          (d.localPosition.dx / c.maxWidth).clamp(0, 1),
                                          (d.localPosition.dy / c.maxHeight).clamp(0, 1),
                                        );
                                      });
                                      _tapTimer = Timer(const Duration(milliseconds: 260), () {
                                        if (mounted) setState(() => _tapNorm = null);
                                      });
                                      ref.read(adbDeviceServiceProvider.notifier).sendTap(pt.dx.toInt(), pt.dy.toInt(), deviceId: dev.id);
                                      Future.delayed(const Duration(milliseconds: 120), () {
                                        if (mounted && _streaming) _fetchFrame();
                                      });
                                    },
                                    onPanStart: (d) {
                                      _dragStartLocal = d.localPosition;
                                      _dragCurLocal = d.localPosition;
                                      setState(() {
                                        _dragStartNorm = Offset(
                                          (d.localPosition.dx / c.maxWidth).clamp(0, 1),
                                          (d.localPosition.dy / c.maxHeight).clamp(0, 1),
                                        );
                                        _dragCurNorm = _dragStartNorm;
                                      });
                                    },
                                    onPanUpdate: (d) {
                                      _dragCurLocal = d.localPosition;
                                      setState(() {
                                        _dragCurNorm = Offset(
                                          (d.localPosition.dx / c.maxWidth).clamp(0, 1),
                                          (d.localPosition.dy / c.maxHeight).clamp(0, 1),
                                        );
                                      });
                                    },
                                    onPanEnd: (_) {
                                      if (_dragStartLocal != null && _dragCurLocal != null) {
                                        final p1 = _toDevice(_dragStartLocal!, c);
                                        final p2 = _toDevice(_dragCurLocal!, c);
                                        if ((p2.dx - p1.dx).abs() > 10 || (p2.dy - p1.dy).abs() > 10) {
                                          ref.read(adbDeviceServiceProvider.notifier).sendSwipe(
                                            p1.dx.toInt(),
                                            p1.dy.toInt(),
                                            p2.dx.toInt(),
                                            p2.dy.toInt(),
                                            durationMs: 250,
                                            deviceId: dev.id,
                                          );
                                          Future.delayed(const Duration(milliseconds: 120), () {
                                            if (mounted && _streaming) _fetchFrame();
                                          });
                                        }
                                      }
                                      _dragStartLocal = null;
                                      _dragCurLocal = null;
                                      setState(() {
                                        _dragStartNorm = null;
                                        _dragCurNorm = null;
                                      });
                                    },
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        if (_videoTextureId != null && _videoFirstFrame)
                                          Texture(
                                            textureId: _videoTextureId!,
                                            filterQuality: FilterQuality.medium,
                                          )
                                        else if (_frame != null)
                                          Image.memory(_frame!, gaplessPlayback: true, fit: BoxFit.fill),
                                        if (_tapNorm != null || (_dragStartNorm != null && _dragCurNorm != null))
                                          IgnorePointer(
                                            child: CustomPaint(
                                              painter: _TouchFeedbackPainter(
                                                tapNorm: _tapNorm,
                                                dragStartNorm: _dragStartNorm,
                                                dragCurrentNorm: _dragCurNorm,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                );

                final controls = <Widget>[
                  IconButton(tooltip: 'Назад', icon: const Icon(LucideIcons.arrow_left, color: Colors.white70), onPressed: () => _sendKey(4, dev)),
                  IconButton(tooltip: 'Домой', icon: const Icon(LucideIcons.circle, color: Colors.white70), onPressed: () => _sendKey(3, dev)),
                  IconButton(tooltip: 'Недавние', icon: const Icon(LucideIcons.square, color: Colors.white70), onPressed: () => _sendKey(187, dev)),
                  IconButton(tooltip: 'Ввести текст', icon: const Icon(LucideIcons.keyboard, color: Colors.cyanAccent), onPressed: widget.onSendText),
                  IconButton(tooltip: 'Громкость +', icon: const Icon(LucideIcons.volume_2, color: Colors.white70), onPressed: () => _sendKey(24, dev)),
                  IconButton(tooltip: 'Громкость -', icon: const Icon(LucideIcons.volume_1, color: Colors.white70), onPressed: () => _sendKey(25, dev)),
                  IconButton(tooltip: 'Питание', icon: const Icon(LucideIcons.power, color: Colors.redAccent), onPressed: () => _sendKey(26, dev)),
                ];

                if (constraints.maxWidth >= 520) {
                  return Row(
                    children: [
                      Expanded(child: stage),
                      Container(
                        width: 56,
                        decoration: BoxDecoration(
                          color: const Color(0xFF131722),
                          borderRadius: const BorderRadius.only(bottomRight: Radius.circular(14)),
                          border: Border(left: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
                        ),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(children: controls),
                        ),
                      ),
                    ],
                  );
                }
                return Column(
                  children: [
                    Expanded(child: stage),
                    Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFF131722),
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(14)),
                        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(children: controls),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

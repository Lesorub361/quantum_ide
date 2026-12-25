import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/features/preview/utils/preview_cache_helper.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

class DeviceOption {
  final String name;
  final String category;
  final Size screenSize;
  final bool isTablet;
  final String resolution;

  const DeviceOption({
    required this.name,
    required this.category,
    required this.screenSize,
    this.isTablet = false,
    required this.resolution,
  });
}

class DeviceSimulatorDialog extends StatefulWidget {
  final String? initialUrl;
  final String? initialHtmlContent;
  final String title;

  const DeviceSimulatorDialog({
    super.key,
    this.initialUrl,
    this.initialHtmlContent,
    this.title = 'Мульти-симулятор экранов',
  });

  static Future<void> show(
    BuildContext context, {
    String? url,
    String? htmlContent,
    String title = 'Мульти-симулятор экранов',
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => DeviceSimulatorDialog(
        initialUrl: url,
        initialHtmlContent: htmlContent,
        title: title,
      ),
    );
  }

  @override
  State<DeviceSimulatorDialog> createState() => _DeviceSimulatorDialogState();
}

class _DeviceSimulatorDialogState extends State<DeviceSimulatorDialog> {
  late final List<DeviceOption> _devices;
  late DeviceOption _selectedDevice;
  Orientation _orientation = Orientation.portrait;
  bool _showFrame = true;
  final bool _isDarkMode = true;
  double _zoomScale = 0.85;
  InAppWebViewController? _webViewController;

  @override
  void initState() {
    super.initState();
    _devices = const [
      // ─── Маленькие экраны (Компактные) ──────────────────────────
      DeviceOption(
        name: 'iPhone SE (3rd Gen)',
        category: 'Маленькие экраны',
        screenSize: Size(375, 667),
        resolution: '375 x 667',
      ),
      DeviceOption(
        name: 'iPhone 13 mini',
        category: 'Маленькие экраны',
        screenSize: Size(375, 812),
        resolution: '375 x 812',
      ),
      DeviceOption(
        name: 'Android Compact (4.7")',
        category: 'Маленькие экраны',
        screenSize: Size(360, 640),
        resolution: '360 x 640',
      ),

      // ─── Стандартные флагманы ──────────────────────────────────
      DeviceOption(
        name: 'iPhone 13 / 14 / 15',
        category: 'Стандартные смартфоны',
        screenSize: Size(390, 844),
        resolution: '390 x 844',
      ),
      DeviceOption(
        name: 'Samsung Galaxy S20',
        category: 'Стандартные смартфоны',
        screenSize: Size(360, 800),
        resolution: '360 x 800',
      ),
      DeviceOption(
        name: 'Android Standard (6.1")',
        category: 'Стандартные смартфоны',
        screenSize: Size(411, 731),
        resolution: '411 x 731',
      ),
      DeviceOption(
        name: 'OnePlus 8 Pro',
        category: 'Стандартные смартфоны',
        screenSize: Size(412, 915),
        resolution: '412 x 915',
      ),
      DeviceOption(
        name: 'Sony Xperia 1 II (21:9)',
        category: 'Стандартные смартфоны',
        screenSize: Size(384, 854),
        resolution: '384 x 854',
      ),

      // ─── Большие экраны (Max / Phablets) ──────────────────────
      DeviceOption(
        name: 'iPhone 13 Pro Max',
        category: 'Большие смартфоны / Max',
        screenSize: Size(428, 926),
        resolution: '428 x 926',
      ),
      DeviceOption(
        name: 'Galaxy Note 20 Ultra',
        category: 'Большие смартфоны / Max',
        screenSize: Size(412, 883),
        resolution: '412 x 883',
      ),
      DeviceOption(
        name: 'Android Phablet (6.7")',
        category: 'Большие смартфоны / Max',
        screenSize: Size(480, 853),
        resolution: '480 x 853',
      ),

      // ─── Планшеты и Foldables ─────────────────────────────────
      DeviceOption(
        name: 'iPad Pro 11"',
        category: 'Планшеты',
        screenSize: Size(834, 1194),
        isTablet: true,
        resolution: '834 x 1194',
      ),
      DeviceOption(
        name: 'iPad Air 4',
        category: 'Планшеты',
        screenSize: Size(820, 1180),
        isTablet: true,
        resolution: '820 x 1180',
      ),
      DeviceOption(
        name: 'Android Tablet (10.5")',
        category: 'Планшеты',
        screenSize: Size(800, 1280),
        isTablet: true,
        resolution: '800 x 1280',
      ),
    ];

    _selectedDevice = _devices[0]; // Start with small screen by default to inspect compactness!
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      backgroundColor: const Color(0xFF0F111A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          width: MediaQuery.sizeOf(context).width,
          height: MediaQuery.sizeOf(context).height * 0.95,
          child: Column(
            children: [
              _buildTopBar(),
              Expanded(
                child: Container(
                  color: const Color(0xFF0A0C14),
                  child: InteractiveViewer(
                    minScale: 0.3,
                    maxScale: 2.5,
                    child: Center(
                      child: Transform.scale(
                        scale: _zoomScale,
                        child: _buildLightweightDeviceBezel(),
                      ),
                    ),
                  ),
                ),
              ),
              _buildBottomInfoBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLightweightDeviceBezel() {
    final base = _selectedDevice.screenSize;
    final width =
        _orientation == Orientation.portrait ? base.width : base.height;
    final height =
        _orientation == Orientation.portrait ? base.height : base.width;
    final radius = _selectedDevice.isTablet ? 26.0 : 38.0;

    final screen = ClipRRect(
      borderRadius: BorderRadius.circular(_showFrame ? radius - 8 : 10),
      child: SizedBox(
        width: width,
        height: height,
        child: Container(
          color: _isDarkMode ? Colors.black : Colors.white,
          child: _buildWebViewContent(),
        ),
      ),
    );

    if (!_showFrame) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white24),
        ),
        child: screen,
      );
    }

    return Container(
      padding: EdgeInsets.all(_selectedDevice.isTablet ? 14 : 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1E2E),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 28,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!_selectedDevice.isTablet && _orientation == Orientation.portrait)
            Container(
              width: 72,
              height: 6,
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          screen,
          Container(
            width: _selectedDevice.isTablet ? 110 : 88,
            height: 4,
            margin: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openDeviceMenu() async {
    final picked = await showDialog<DeviceOption>(
      context: context,
      builder: (ctx) {
        final size = MediaQuery.sizeOf(ctx);
        return Dialog(
          alignment: Alignment.topCenter,
          insetPadding: const EdgeInsets.fromLTRB(8, 64, 8, 12),
          backgroundColor: const Color(0xFF171B2B),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: size.width,
              maxHeight: size.height * 0.42,
            ),
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: _devices.length,
              itemBuilder: (context, index) {
                final device = _devices[index];
                final selected = device.name == _selectedDevice.name;
                final compact = device.category == 'Маленькие экраны';
                return InkWell(
                  onTap: () => Navigator.pop(ctx, device),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    child: Row(
                      children: [
                        Icon(
                          compact ? LucideIcons.smartphone_nfc : LucideIcons.smartphone,
                          size: 14,
                          color: selected
                              ? Colors.cyanAccent
                              : (compact ? Colors.amberAccent : Colors.white54),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            device.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          device.resolution,
                          style: GoogleFonts.jetBrainsMono(
                            color: Colors.white60,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => _selectedDevice = picked);
    }
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF141724),
        border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.cyanAccent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(LucideIcons.smartphone, color: Colors.cyanAccent, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              onTap: _openDeviceMenu,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _selectedDevice.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(LucideIcons.chevron_down, color: Colors.cyanAccent, size: 16),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Orientation toggle
          IconButton(
            tooltip: _orientation == Orientation.portrait ? 'Повернуть в альбомный' : 'Повернуть в портретный',
            icon: Icon(
              _orientation == Orientation.portrait ? LucideIcons.screen_share : LucideIcons.rotate_ccw,
              color: Colors.white70,
              size: 18,
            ),
            onPressed: () {
              setState(() {
                _orientation = _orientation == Orientation.portrait
                    ? Orientation.landscape
                    : Orientation.portrait;
              });
            },
          ),
          // Frame toggle
          IconButton(
            tooltip: _showFrame ? 'Скрыть рамку корпуса' : 'Показать корпус устройства',
            icon: Icon(
              _showFrame ? LucideIcons.frame : LucideIcons.minimize,
              color: _showFrame ? Colors.cyanAccent : Colors.white38,
              size: 18,
            ),
            onPressed: () {
              setState(() {
                _showFrame = !_showFrame;
              });
            },
          ),
          // Close button
          IconButton(
            icon: const Icon(LucideIcons.x, color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomInfoBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF141724),
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                '${_selectedDevice.category} • ${_selectedDevice.resolution}',
                style: GoogleFonts.inter(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
          // Zoom scale controls
          Row(
            children: [
              IconButton(
                icon: const Icon(LucideIcons.zoom_out, size: 14, color: Colors.white60),
                onPressed: () {
                  setState(() {
                    _zoomScale = (_zoomScale - 0.1).clamp(0.4, 1.5);
                  });
                },
              ),
              Text(
                '${(_zoomScale * 100).toInt()}%',
                style: GoogleFonts.jetBrainsMono(color: Colors.cyanAccent, fontSize: 11, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(LucideIcons.zoom_in, size: 14, color: Colors.white60),
                onPressed: () {
                  setState(() {
                    _zoomScale = (_zoomScale + 0.1).clamp(0.4, 1.5);
                  });
                },
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: AppLocalizations.of(context)!.scrAuto30278b,
                icon: const Icon(LucideIcons.rotate_cw, size: 14, color: Colors.white70),
                onPressed: () {
                  if (widget.initialHtmlContent == null) {
                    PreviewCacheHelper.hardLoad(
                      _webViewController,
                      widget.initialUrl ?? 'http://localhost:8080',
                      clearCache: true,
                    );
                  } else {
                    _webViewController?.reload();
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWebViewContent() {
    final url = widget.initialUrl ?? 'http://localhost:8080';
    final html = widget.initialHtmlContent;

    if (Platform.isAndroid || Platform.isIOS || Platform.isMacOS) {
      return InAppWebView(
        initialUrlRequest:
            html == null ? PreviewCacheHelper.buildFreshRequest(url) : null,
        initialData: html != null
            ? InAppWebViewInitialData(data: html, mimeType: 'text/html', encoding: 'utf-8')
            : null,
        onWebViewCreated: (c) => _webViewController = c,
        gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
          Factory<VerticalDragGestureRecognizer>(() => VerticalDragGestureRecognizer()),
          Factory<HorizontalDragGestureRecognizer>(() => HorizontalDragGestureRecognizer()),
          Factory<ScaleGestureRecognizer>(() => ScaleGestureRecognizer()),
          Factory<PanGestureRecognizer>(() => PanGestureRecognizer()),
        },
        initialSettings: PreviewCacheHelper.freshWebViewSettings(
          loadWithOverviewMode: true,
        ),
      );
    }

    return Center(
      child: Text(
        'Симуляция HTML/Веб\n$url',
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white70),
      ),
    );
  }
}

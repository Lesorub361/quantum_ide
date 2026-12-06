import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'dart:io';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

import 'package:quantum_ide/features/preview/presentation/widgets/device_simulator_dialog.dart';

class PreviewPage extends ConsumerStatefulWidget {
  const PreviewPage({super.key});

  @override
  ConsumerState<PreviewPage> createState() => _PreviewPageState();
}

class _PreviewPageState extends ConsumerState<PreviewPage> {
  InAppWebViewController? _webViewController;

  @override
  Widget build(BuildContext context) {
    final editorState = ref.watch(editorProvider);
    final openFiles = editorState.openFiles;
    final l10n = AppLocalizations.of(context)!;

    if (openFiles.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(l10n.preview, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        body: Center(child: Text(AppLocalizations.of(context)!.scrNoFilesOpenToPreview231b60)),
      );
    }

    final safeIndex = editorState.activeTabIndex.clamp(0, openFiles.length - 1);
    final activeFile = openFiles[safeIndex];
    final content = activeFile.controller.text;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context)!.scrLivePreviewa62da9,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: AppLocalizations.of(context)!.scrDeviceSimulatorIphoneGalaxyIpada43ef6,
            icon: const Icon(LucideIcons.smartphone, color: Colors.cyanAccent),
            onPressed: () {
              DeviceSimulatorDialog.show(context, htmlContent: content);
            },
          ),
          IconButton(
            icon: const Icon(LucideIcons.rotate_cw),
            onPressed: () {
              _webViewController?.reload();
            },
          ),
        ],
      ),
      body: (Platform.isAndroid || Platform.isIOS || Platform.isMacOS)
          ? InAppWebView(
              initialData: InAppWebViewInitialData(
                data: content,
                mimeType: 'text/html',
                encoding: 'utf-8',
              ),
              onWebViewCreated: (controller) {
                _webViewController = controller;
              },
              gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                Factory<VerticalDragGestureRecognizer>(() => VerticalDragGestureRecognizer()),
                Factory<HorizontalDragGestureRecognizer>(() => HorizontalDragGestureRecognizer()),
                Factory<ScaleGestureRecognizer>(() => ScaleGestureRecognizer()),
                Factory<PanGestureRecognizer>(() => PanGestureRecognizer()),
              },
              initialSettings: InAppWebViewSettings(
                javaScriptEnabled: true,
                useWideViewPort: true,
                loadWithOverviewMode: true,
                supportZoom: true,
                verticalScrollBarEnabled: true,
                horizontalScrollBarEnabled: true,
                disableVerticalScroll: false,
                disableHorizontalScroll: false,
              ),
            )
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(LucideIcons.globe, size: 48, color: Colors.blueAccent),
                    const SizedBox(height: 16),
                    Text(
                      AppLocalizations.of(context)!.webPreviewNotSupported,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppLocalizations.of(context)!.webPreviewNotSupportedDesc,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

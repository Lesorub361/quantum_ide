import 'dart:async';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/models/code_diagnostic.dart';
import 'package:path/path.dart' as p;

import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/utils/path_mapper.dart';
import 'package:quantum_ide/core/services/project_detector.dart';
import 'package:quantum_ide/models/project_model.dart';

class AnalysisService {
  final Ref ref;
  Timer? _debounceTimer;
  bool _isAnalyzing = false;
  bool _pendingAnalysis = false;
  final ValueNotifier<bool> isAnalyzingNotifier = ValueNotifier<bool>(false);

  AnalysisService(this.ref);

  Future<String> _getGuestPath(String hostPath) async {
    final runtime = ref.read(runtimeServiceProvider);
    return PathMapper.mapToGuest(hostPath, runtime.appDirectory);
  }

  void triggerAnalysis({bool immediate = false, bool force = false}) {
    // On mobile/tablet (Android/iOS), LspService (dart language-server) already provides
    // real-time diagnostics for open files. Spawning a separate `dart analyze .` VM on every edit
    // consumes an extra 600+ MB of RAM and saturates CPU in PRoot — unless explicitly requested (`force: true`).
    if (!force &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      return;
    }
    _debounceTimer?.cancel();
    if (immediate) {
      _debounceTimer = Timer(const Duration(milliseconds: 250), () {
        runAnalysis();
      });
    } else {
      _debounceTimer = Timer(const Duration(seconds: 15), () {
        runAnalysis();
      });
    }
  }

  Future<void> runAnalysis() async {
    if (_isAnalyzing) {
      _pendingAnalysis = true;
      return;
    }

    final workspace = ref.read(workspaceProvider);
    final hostPath = workspace.currentPath;
    if (hostPath == null) return;

    final projectType = await ProjectDetector.detect(hostPath);
    if (projectType != ProjectType.flutter && projectType != ProjectType.dart) {
      debugPrint('AnalysisService: Skipping analysis as project is not Dart/Flutter ($projectType)');
      return;
    }

    final guestPath = await _getGuestPath(hostPath);
    final runtime = ref.read(runtimeServiceProvider);
    if (!runtime.isInitialized) return;

    _isAnalyzing = true;
    _pendingAnalysis = false;
    isAnalyzingNotifier.value = true;
    
    try {
      debugPrint('AnalysisService: Starting full project analysis in PRoot...');
      
      final output = await runtime.runCommand(
        'cd "$guestPath" && nice -n 10 dart analyze --format=machine . 2>/dev/null || true',
      );

      final appDir = runtime.appDirectory;
      final parsedEntries = await Isolate.run(() {
        final entries = <({String fullPath, int line, int col, int length, String severity, String message})>[];
        if (output.isEmpty) return entries;
        for (final line in output.split('\n')) {
          if (line.isEmpty) continue;
          final parts = line.split('|');
          if (parts.length < 8) continue;
          final severityStr = parts[0];
          final relativePath = parts[3];
          final lineNum = int.tryParse(parts[4]) ?? 1;
          final colNum = int.tryParse(parts[5]) ?? 1;
          final length = int.tryParse(parts[6]) ?? 0;
          final message = parts.sublist(7).join('|');
          final guestFullPath = p.isAbsolute(relativePath) ? relativePath : p.join(guestPath, relativePath);
          final fullPath = PathMapper.mapToHost(guestFullPath, appDir, activeWorkspacePath: hostPath);
          entries.add((
            fullPath: fullPath,
            line: lineNum,
            col: colNum,
            length: length,
            severity: severityStr,
            message: message,
          ));
        }
        return entries;
      });

      final diagnosticsMap = <String, List<CodeDiagnostic>>{};
      for (final e in parsedEntries) {
        final diagnostic = CodeDiagnostic(
          range: CodeLineRange(
            index: (e.line - 1).clamp(0, 1000000),
            start: (e.col - 1).clamp(0, 1000000),
            end: ((e.col - 1) + e.length).clamp(0, 1000000),
          ),
          message: e.message,
          severity: _parseSeverity(e.severity),
        );
        diagnosticsMap.putIfAbsent(e.fullPath, () => []).add(diagnostic);
      }

      // Single batched state update to prevent UI jank and keyboard lag.
      // Scope clearing to `.dart` files inside the `analysis` bucket so
      // diagnostics for JSON/YAML/Python/TS/Rust/etc. and LSP results stay intact.
      ref.read(editorProvider.notifier).updateDiagnosticsBatch(
        diagnosticsMap,
        clearMissing: true,
        source: DiagnosticSource.analysis,
        clearExtensions: const {'.dart'},
      );

    } catch (e) {
      debugPrint('Analysis failed: $e');
    } finally {
      _isAnalyzing = false;
      isAnalyzingNotifier.value = false;
      if (_pendingAnalysis) {
        runAnalysis();
      }
    }
  }

  CodeDiagnosticSeverity _parseSeverity(String severity) {
    switch (severity.toLowerCase()) {
      case 'error': return CodeDiagnosticSeverity.error;
      case 'warning': return CodeDiagnosticSeverity.warning;
      case 'info': return CodeDiagnosticSeverity.hint;
      default: return CodeDiagnosticSeverity.hint;
    }
  }

  void dispose() {
    _debounceTimer?.cancel();
    isAnalyzingNotifier.dispose();
  }
}

final analysisServiceProvider = Provider((ref) {
  final service = AnalysisService(ref);
  ref.onDispose(() => service.dispose());
  return service;
});

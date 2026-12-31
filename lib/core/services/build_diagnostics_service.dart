import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/models/code_diagnostic.dart';
import 'package:quantum_ide/core/utils/path_mapper.dart';

enum BuildErrorSeverity { error, warning, info }

class BuildDiagnostic {
  final String file;
  final int? line;
  final int? column;
  final String message;
  final BuildErrorSeverity severity;
  final String? suggestion;
  final String? code;

  BuildDiagnostic({
    required this.file,
    required this.line,
    required this.column,
    required this.message,
    required this.severity,
    this.suggestion,
    this.code,
  });
}

class BuildDiagnosticsService {
  static final RegExp _ansiRe = RegExp(r'\x1B\[[0-9;]*[A-Za-z]');
  // Gradle / Java / C++ / GCC: /path/file.java:10:5: error: message
  static final RegExp _gradleRe = RegExp(
    r'([^\s:]+\.[A-Za-z0-9_]+):(\d+)(?::(\d+))?:\s*(error|warning|Error|Warning):\s*(.+)',
  );
  // Kotlin compiler (kotlinc): e: file:///path/Main.kt:12:5 message
  static final RegExp _kotlinRe = RegExp(
    r'^([ew]):\s+(?:file://)?([^\s:]+\.kts?):(\d+):(\d+)\s+(.+)',
  );
  // Dart / Flutter compiler: lib/main.dart:12:5: Error: ...
  static final RegExp _dartBuildRe = RegExp(
    r'^([^\s:]+\.dart):(\d+):(\d+):\s*(Error|Warning):\s*(.+)',
  );
  // Rust compiler arrow location: --> src/main.rs:12:5
  static final RegExp _rustArrowRe = RegExp(
    r'^\s*-->\s+([^\s:]+\.rs):(\d+):(\d+)',
  );

  final StreamController<BuildDiagnostic> _diagnosticsController =
      StreamController.broadcast();
  final List<BuildDiagnostic> _diagnostics = [];
  String? _pendingRustMessage;
  BuildErrorSeverity _pendingRustSeverity = BuildErrorSeverity.error;

  Stream<BuildDiagnostic> get diagnosticsStream =>
      _diagnosticsController.stream;
  List<BuildDiagnostic> get diagnostics => List.unmodifiable(_diagnostics);

  /// Parses Gradle / Flutter / Dart / Kotlin / Rust build output and extracts diagnostics.
  void parseGradleOutput(String output) {
    final cleaned = output.replaceAll(_ansiRe, '');
    final lines = cleaned.split(RegExp(r'\r?\n'));

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trimRight();
      if (line.isEmpty) continue;

      final trimmed = line.trimLeft();

      // Rust compiler header (paired with the next `--> file:line:col` line)
      if (trimmed.startsWith('error[') || trimmed.startsWith('error:')) {
        _pendingRustMessage = trimmed;
        _pendingRustSeverity = BuildErrorSeverity.error;
      } else if (trimmed.startsWith('warning:')) {
        _pendingRustMessage = trimmed;
        _pendingRustSeverity = BuildErrorSeverity.warning;
      }
      final rustMatch = _rustArrowRe.firstMatch(line);
      if (rustMatch != null && _pendingRustMessage != null) {
        _addDiagnostic(
          BuildDiagnostic(
            file: rustMatch.group(1)!,
            line: int.tryParse(rustMatch.group(2) ?? '1'),
            column: int.tryParse(rustMatch.group(3) ?? '1'),
            message: _pendingRustMessage!,
            severity: _pendingRustSeverity,
            code: 'RUST_DIAG',
          ),
        );
        _pendingRustMessage = null;
        continue;
      }

      // Kotlin compiler format
      final ktMatch = _kotlinRe.firstMatch(trimmed);
      if (ktMatch != null) {
        final sev = ktMatch.group(1) == 'w'
            ? BuildErrorSeverity.warning
            : BuildErrorSeverity.error;
        _addDiagnostic(
          BuildDiagnostic(
            file: ktMatch.group(2)!,
            line: int.tryParse(ktMatch.group(3) ?? '1'),
            column: int.tryParse(ktMatch.group(4) ?? '1'),
            message: ktMatch.group(5)!,
            severity: sev,
            code: sev == BuildErrorSeverity.error
                ? 'KOTLIN_ERROR'
                : 'KOTLIN_WARNING',
          ),
        );
        continue;
      }

      // Dart/Flutter build format
      final dartMatch = _dartBuildRe.firstMatch(trimmed);
      if (dartMatch != null) {
        final sev = dartMatch.group(4)!.toLowerCase() == 'warning'
            ? BuildErrorSeverity.warning
            : BuildErrorSeverity.error;
        _addDiagnostic(
          BuildDiagnostic(
            file: dartMatch.group(1)!,
            line: int.tryParse(dartMatch.group(2) ?? '1'),
            column: int.tryParse(dartMatch.group(3) ?? '1'),
            message: dartMatch.group(5)!,
            severity: sev,
            code: 'DART_BUILD',
          ),
        );
        continue;
      }

      // Gradle / Java / C++ / generic colon format
      final gradleMatch = _gradleRe.firstMatch(line);
      if (gradleMatch != null) {
        final sevStr = gradleMatch.group(4)!.toLowerCase();
        final sev = sevStr == 'warning'
            ? BuildErrorSeverity.warning
            : BuildErrorSeverity.error;
        _addDiagnostic(
          BuildDiagnostic(
            file: gradleMatch.group(1)!,
            line: int.tryParse(gradleMatch.group(2) ?? '1'),
            column: int.tryParse(gradleMatch.group(3) ?? '1'),
            message: gradleMatch.group(5)!,
            severity: sev,
            code: sev == BuildErrorSeverity.error
                ? 'GRADLE_ERROR'
                : 'GRADLE_WARNING',
          ),
        );
        continue;
      }

      // General Flutter/Gradle build failure line
      if (line.contains('FAILURE:')) {
        _addDiagnostic(
          BuildDiagnostic(
            file: 'BUILD',
            line: null,
            column: null,
            message: trimmed,
            severity: BuildErrorSeverity.error,
            suggestion: _suggestFixForError(trimmed),
            code: 'BUILD_FAILURE',
          ),
        );
      }
    }
  }

  /// Converts collected build diagnostics into a file-keyed [CodeDiagnostic] map
  /// suitable for `EditorNotifier.updateDiagnosticsBatch(..., source: DiagnosticSource.build)`.
  Map<String, List<CodeDiagnostic>> toCodeDiagnosticsMap({
    required String workspacePath,
    required String appFilesDir,
  }) {
    final map = <String, List<CodeDiagnostic>>{};
    for (final d in _diagnostics) {
      if (d.file == 'BUILD' || d.line == null) continue;
      final resolved = p.isAbsolute(d.file)
          ? PathMapper.mapToHost(
              d.file,
              appFilesDir,
              activeWorkspacePath: workspacePath,
            )
          : p.normalize(p.join(workspacePath, d.file));
      if (!PathMapper.isInWorkspace(resolved, workspacePath)) continue;

      final lineIdx = ((d.line ?? 1) - 1).clamp(0, 1 << 30);
      final colIdx = ((d.column ?? 1) - 1).clamp(0, 1 << 30);
      final severity = switch (d.severity) {
        BuildErrorSeverity.error => CodeDiagnosticSeverity.error,
        BuildErrorSeverity.warning => CodeDiagnosticSeverity.warning,
        BuildErrorSeverity.info => CodeDiagnosticSeverity.hint,
      };
      map.putIfAbsent(resolved, () => []).add(
        CodeDiagnostic(
          range: CodeLineRange(
            index: lineIdx,
            start: colIdx,
            end: colIdx + 1,
          ),
          message: d.message,
          severity: severity,
        ),
      );
    }
    return map;
  }

  String? _suggestFixForError(String line) {
    if (line.contains('AAPT2')) {
      return 'Try running: flutter clean && flutter pub get && flutter build apk';
    }
    if (line.contains('gradle')) {
      return 'Check gradle.properties and build.gradle files. Ensure AGP is compatible.';
    }
    if (line.contains('Java')) {
      return 'Ensure JDK 11+ is installed. Set JAVA_HOME correctly.';
    }
    if (line.contains('SDK')) {
      return 'Verify Android SDK is properly installed and ANDROID_SDK_ROOT is set.';
    }
    if (line.contains('NDK')) {
      return 'Verify Android NDK is installed or check native library configuration.';
    }
    return null;
  }

  void _addDiagnostic(BuildDiagnostic diagnostic) {
    if (_diagnostics.length >= 200) return;
    if (!_diagnostics.any(
      (d) =>
          d.file == diagnostic.file &&
          d.line == diagnostic.line &&
          d.message == diagnostic.message,
    )) {
      _diagnostics.add(diagnostic);
      if (!_diagnosticsController.isClosed) {
        _diagnosticsController.add(diagnostic);
      }
    }
  }

  void clearDiagnostics() {
    _diagnostics.clear();
    _pendingRustMessage = null;
  }

  void dispose() {
    _diagnosticsController.close();
  }
}

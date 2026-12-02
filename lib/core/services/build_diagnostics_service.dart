import 'dart:async';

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
  final StreamController<BuildDiagnostic> _diagnosticsController = StreamController.broadcast();
  final List<BuildDiagnostic> _diagnostics = [];

  Stream<BuildDiagnostic> get diagnosticsStream => _diagnosticsController.stream;
  List<BuildDiagnostic> get diagnostics => List.unmodifiable(_diagnostics);

  static final _gradleDiagRegex =
      RegExp(r'(\S+):(\d+):(\d+):\s*(error|warning):\s*(.+)');

  static const _suggestions = {
    'AAPT2': 'Try running: flutter clean && flutter pub get && flutter build apk',
    'gradle': 'Check gradle.properties and build.gradle files. Ensure AGP is compatible.',
    'Java': 'Ensure JDK 11+ is installed. Set JAVA_HOME correctly.',
    'SDK': 'Verify Android SDK is properly installed and ANDROID_SDK_ROOT is set.',
    'NDK': 'Verify Android NDK is installed or use --no-c-option in build command.',
  };

  /// Parse gradle/flutter build output and extract diagnostics
  void parseGradleOutput(String output) {
    for (final line in output.split('\n')) {
      final match = _gradleDiagRegex.firstMatch(line);
      if (match != null) {
        final isError = match.group(4) == 'error';
        _addDiagnostic(BuildDiagnostic(
          file: match.group(1)!,
          line: int.tryParse(match.group(2) ?? ''),
          column: int.tryParse(match.group(3) ?? ''),
          message: match.group(5)!,
          severity: isError ? BuildErrorSeverity.error : BuildErrorSeverity.warning,
          code: isError ? 'GRADLE_ERROR' : 'GRADLE_WARNING',
        ));
      }

      if (line.contains('FAILURE')) {
        _addDiagnostic(BuildDiagnostic(
          file: 'BUILD',
          line: null,
          column: null,
          message: line,
          severity: BuildErrorSeverity.error,
          suggestion: _suggestFixForError(line),
          code: 'FLUTTER_BUILD_FAILURE',
        ));
      }
    }
  }

  String? _suggestFixForError(String line) {
    for (final entry in _suggestions.entries) {
      if (line.contains(entry.key)) return entry.value;
    }
    return null;
  }

  void _addDiagnostic(BuildDiagnostic diagnostic) {
    // Avoid duplicates
    if (!_diagnostics.any((d) => 
        d.file == diagnostic.file && 
        d.line == diagnostic.line && 
        d.message == diagnostic.message)) {
      _diagnostics.add(diagnostic);
      _diagnosticsController.add(diagnostic);
    }
  }

  void clearDiagnostics() {
    _diagnostics.clear();
  }

  void dispose() {
    _diagnosticsController.close();
  }
}

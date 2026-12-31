enum CodeDiagnosticSeverity {
  error,
  warning,
  hint,
}

enum DiagnosticSource {
  fast,
  lsp,
  analysis,
  build,
}

/// Диапазон внутри одной строки (нумерация с нуля).
class CodeLineRange {
  final int index;
  final int start;
  final int end;

  const CodeLineRange({
    required this.index,
    required this.start,
    required this.end,
  });
}

class CodeDiagnostic {
  final CodeLineRange range;
  final String message;
  final CodeDiagnosticSeverity severity;

  CodeDiagnostic({
    required this.range,
    required this.message,
    required this.severity,
  });
}

/// Structured working scratchpad maintained alongside an [AgentLoop] run.
///
/// Captures the active goal, files read/edited, failed hypotheses (with brief
/// error causes), and verified outcomes so that when [ContextManager] compacts
/// middle messages on long runs the agent never forgets what it already tried
/// and rejected.
library;

class TaskScratchpad {
  TaskScratchpad({String goal = ''}) : _goal = _clip(goal, 220);

  String _goal;
  final Set<String> _readFiles = {};
  final Set<String> _editedFiles = {};
  final List<String> _rejectedApproaches = [];
  final List<String> _verifiedOutcomes = [];
  final Set<String> _seenRejected = {};

  String get goal => _goal;
  List<String> get readFiles => List.unmodifiable(_readFiles);
  List<String> get editedFiles => List.unmodifiable(_editedFiles);
  List<String> get rejectedApproaches => List.unmodifiable(_rejectedApproaches);
  List<String> get verifiedOutcomes => List.unmodifiable(_verifiedOutcomes);

  void setGoal(String goal) {
    if (_goal.isEmpty && goal.trim().isNotEmpty) {
      _goal = _clip(goal.replaceAll(RegExp(r'\s+'), ' ').trim(), 220);
    }
  }

  /// Records the outcome of any tool call deterministically.
  void recordToolCall({
    required String toolName,
    required Map<String, Object?> args,
    required String output,
    required bool isError,
  }) {
    final low = toolName.toLowerCase();
    final path =
        (args['filePath'] ?? args['path'] ?? args['file_path'])?.toString().trim();

    if (path != null && path.isNotEmpty) {
      if (_isReadTool(low)) {
        if (_readFiles.length < 30) _readFiles.add(path);
      } else if (_isWriteTool(low) && !isError) {
        if (_editedFiles.length < 30) _editedFiles.add(path);
      }
    }

    if (isError) {
      final firstLine = output
          .split('\n')
          .map((l) => l.trim())
          .firstWhere((l) => l.isNotEmpty, orElse: () => 'failed');
      final target =
          (args['command'] ?? args['query'] ?? path ?? '').toString().trim();
      final entry = target.isEmpty
          ? '$toolName -> ${_clip(firstLine, 90)}'
          : '$toolName(${_clip(target, 50)}) -> ${_clip(firstLine, 90)}';
      if (_seenRejected.add(entry.toLowerCase())) {
        _rejectedApproaches.add(entry);
        if (_rejectedApproaches.length > 10) {
          _rejectedApproaches.removeAt(0);
        }
      }
    } else if (_isVerifyTool(low, args)) {
      final firstLine = output
          .split('\n')
          .map((l) => l.trim())
          .firstWhere((l) => l.isNotEmpty, orElse: () => 'ok');
      final label = '$toolName: ${_clip(firstLine, 90)}';
      if (_verifiedOutcomes.isEmpty || _verifiedOutcomes.last != label) {
        _verifiedOutcomes.add(label);
        if (_verifiedOutcomes.length > 6) _verifiedOutcomes.removeAt(0);
      }
    }
  }

  /// Renders a compact, deterministic scratchpad block suitable for injection
  /// during context compaction (returns empty when nothing meaningful is tracked).
  String renderSnapshot() {
    if (_editedFiles.isEmpty &&
        _rejectedApproaches.isEmpty &&
        _verifiedOutcomes.isEmpty) {
      return '';
    }
    final b = StringBuffer('[TASK SCRATCHPAD — live state]:\n');
    if (_goal.isNotEmpty) b.writeln('- Goal: $_goal');
    if (_editedFiles.isNotEmpty) {
      b.writeln('- Edited files: ${_editedFiles.take(12).join(', ')}');
    }
    if (_rejectedApproaches.isNotEmpty) {
      b.writeln('- Already tried & failed (DO NOT repeat):');
      for (final r in _rejectedApproaches.take(6)) {
        b.writeln('  * $r');
      }
    }
    if (_verifiedOutcomes.isNotEmpty) {
      b.writeln('- Latest checks: ${_verifiedOutcomes.take(3).join(' | ')}');
    }
    return b.toString().trimRight();
  }

  static bool _isReadTool(String low) =>
      low == 'readfile' ||
      low == 'read_file' ||
      low == 'readfilesbatch' ||
      low == 'codeoutline';

  static bool _isWriteTool(String low) =>
      low == 'writefile' ||
      low == 'write_file' ||
      low == 'editfile' ||
      low == 'edit_file' ||
      low == 'multiedit' ||
      low == 'multieditfile' ||
      low == 'applypatch' ||
      low == 'insertatline' ||
      low == 'replaceallinfile';

  static bool _isVerifyTool(String low, Map<String, Object?> args) {
    if (low == 'getlspdiagnostics' ||
        low == 'diagnostics' ||
        low == 'verifyproject' ||
        low == 'runtests') {
      return true;
    }
    if (low == 'runcommand' || low == 'run_command') {
      final cmd = (args['command'] ?? '').toString().toLowerCase();
      return RegExp(
        r'\b(test|analyze|build|check|pytest|jest|vitest|cargo\s+test)\b',
      ).hasMatch(cmd);
    }
    return false;
  }

  static String _clip(String s, int max) =>
      s.length <= max ? s : '${s.substring(0, max)}…';
}

/// Hybrid ReAct + deterministic finite-state phase tracker AND Red -> Green
/// bugfix verifier.
///
/// Tracks the agent's real execution phase (`explore -> plan -> edit -> verify
/// -> review -> done`) from actual tool invocations so the loop can surface
/// phase progress and enforce lightweight discipline without rigid boilerplate.
library;

enum AgentPhase { explore, plan, edit, verify, review, done }

class AgentPhaseMachine {
  AgentPhaseMachine({this.bugfixMode = false});

  final bool bugfixMode;

  AgentPhase _phase = AgentPhase.explore;
  int _consecutiveSearchesWithoutRead = 0;
  bool _hasEdited = false;
  bool _verifiedAfterLastEdit = false;
  bool _ranCheckBeforeEdit = false;
  bool _foundUrlsInSearch = false;

  AgentPhase get phase => _phase;
  bool get hasEdited => _hasEdited;
  bool get verifiedAfterLastEdit => _verifiedAfterLastEdit;
  bool get ranCheckBeforeEdit => _ranCheckBeforeEdit;

  /// Human-readable short status label for UI pills.
  String get label => switch (_phase) {
    AgentPhase.explore => 'Исследование',
    AgentPhase.plan => 'Планирование',
    AgentPhase.edit => 'Правка кода',
    AgentPhase.verify => 'Проверка',
    AgentPhase.review => 'Ревью',
    AgentPhase.done => 'Готово',
  };

  /// Updates phase state after a tool finishes and optionally returns a short
  /// phase-discipline directive to append to the tool result.
  String? onToolCompleted({
    required String toolName,
    required Map<String, Object?> args,
    required String output,
    required bool isError,
  }) {
    final low = toolName.toLowerCase();

    if (low == 'updateplan' || low == 'plan') {
      _phase = AgentPhase.plan;
      _consecutiveSearchesWithoutRead = 0;
      return null;
    }

    if (_isEditTool(low)) {
      if (!isError) {
        _phase = AgentPhase.edit;
        _hasEdited = true;
        _verifiedAfterLastEdit = false;
        _consecutiveSearchesWithoutRead = 0;
      }
      return null;
    }

    if (_isVerifyTool(low, args)) {
      if (!_hasEdited) {
        _ranCheckBeforeEdit = true;
      } else if (!isError) {
        _verifiedAfterLastEdit = true;
        _phase = AgentPhase.verify;
      } else {
        _phase = AgentPhase.verify;
      }
      _consecutiveSearchesWithoutRead = 0;
      return null;
    }

    if (low == 'delegatesubagent' &&
        (args['role']?.toString().toLowerCase() == 'reviewer' ||
            args['role']?.toString().toLowerCase() == 'audit')) {
      _phase = AgentPhase.review;
      return null;
    }

    if (low == 'websearch' || low == 'web_search') {
      if (RegExp(r'https?://').hasMatch(output)) {
        _foundUrlsInSearch = true;
      }
      _consecutiveSearchesWithoutRead++;
      if (_foundUrlsInSearch && _consecutiveSearchesWithoutRead == 3) {
        return '[Phase FSM: explore -> read] You already received URLs across '
            '3 searches without opening any page. Call fetchWebPage or '
            'fetchLlmsDocs on a promising URL instead of searching again.';
      }
      return null;
    }

    if (low == 'fetchwebpage' ||
        low == 'fetchllmsdocs' ||
        low == 'readfile' ||
        low == 'read_file' ||
        low == 'docslookup') {
      _consecutiveSearchesWithoutRead = 0;
      if (!_hasEdited && _phase == AgentPhase.explore) {
        _phase = AgentPhase.explore;
      }
      return null;
    }

    return null;
  }

  /// Called right before accepting a final assistant message (when no tools
  /// were invoked). Returns a Red->Green verification reminder if bugfix mode
  /// edited files without running any verification check after the edit.
  String? checkBeforeFinish() {
    if (_hasEdited && !_verifiedAfterLastEdit && bugfixMode) {
      return '[Red->Green Bugfix Gate] You edited code for a bugfix but have '
          'not yet run a test or static check AFTER your last edit. Run the '
          'relevant test/analyze command now to verify GREEN before finishing.';
    }
    _phase = AgentPhase.done;
    return null;
  }

  /// Heuristic detector for bugfix / crash / error-fixing user requests.
  static bool looksLikeBugfixPrompt(String prompt) {
    final p = prompt.trim();
    if (p.length < 6) return false;
    return RegExp(
      r'\b(fix|bug|crash|error|exception|broken|regression|failing|fail|stack\s*trace|debug)\b|'
      r'(исправ|почин|баг|ошибк|краш|падает|сломал|не\s+работает|вылетает)',
      caseSensitive: false,
    ).hasMatch(p);
  }

  /// Prompt block injected into `<turn_context>` for bugfix tasks.
  static const String redGreenPromptDirective =
      '[BUGFIX PROTOCOL — Red → Green]\n'
      '1. RED: Before editing, inspect the exact error/file and (when a test or analyzer command exists) reproduce the failure first.\n'
      '2. FIX: Apply the minimal root-cause edit using `editFile` / `multiEditFile`.\n'
      '3. GREEN: Re-run the test / `getLspDiagnostics` / build check AFTER your last edit and confirm 0 errors before finishing.';

  static bool _isEditTool(String low) =>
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
        r'\b(test|analyze|build|check|pytest|jest|vitest|cargo\s+test|flutter\s+test|dart\s+test)\b',
      ).hasMatch(cmd);
    }
    return false;
  }
}

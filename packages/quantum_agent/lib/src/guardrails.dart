/// Loop guardrails: three independent detectors with escalating responses.
///
/// 1. Exact repeat      – the same call returning the same result again.
/// 2. Stagnation        – a streak of exploratory calls (grep/find/ls/read)
///                        that bring no new information, even when the
///                        arguments differ every time.
/// 3. No progress       – many calls without any successful change/command.
///
/// Responses escalate: nudge (hint appended to the tool result) → block (the
/// call is not executed) → escalate (stop and ask the user).
library;

sealed class GuardVerdict {
  const GuardVerdict();
}

class GuardProceed extends GuardVerdict {
  const GuardProceed();
}

/// Execute the call but append [message] to its result.
class GuardNudge extends GuardVerdict {
  const GuardNudge(this.message);
  final String message;
}

/// Do not execute; return [message] as an error result.
class GuardBlock extends GuardVerdict {
  const GuardBlock(this.message);
  final String message;
}

/// The agent is stuck: stop calling tools and report to the user.
class GuardEscalate extends GuardVerdict {
  const GuardEscalate(this.message);
  final String message;
}

class _Entry {
  _Entry(this.signature, this.resultHash);
  final String signature;
  final int resultHash;
}

class Guardrails {
  Guardrails({
    this.repeatLimit = 2,
    this.stagnationNudgeAt = 4,
    this.stagnationBlockAt = 6,
    this.searchNoNoveltyNudgeAt = 3,
    this.searchNoNoveltyBlockAt = 5,
    this.maxConsecutiveBlocks = 3,
    this.noProgressAt = 12,
    this.repeatedErrorNudgeAt = 3,
  });

  /// A call identical to [repeatLimit] earlier calls with identical results
  /// is blocked.
  final int repeatLimit;
  final int stagnationNudgeAt;
  final int stagnationBlockAt;

  /// Dedicated thresholds for web search loops where queries differ slightly
  /// but keep returning the same URLs or low-relevance collision results.
  final int searchNoNoveltyNudgeAt;
  final int searchNoNoveltyBlockAt;
  final int maxConsecutiveBlocks;
  final int noProgressAt;
  final int repeatedErrorNudgeAt;

  final _history = <_Entry>[];
  final _seenResults = <int>{};
  final _seenSearchUrls = <String>{};
  final _errorCounts = <String, int>{};
  var _stagnation = 0;
  var _searchNoNovelty = 0;
  var _blocks = 0;
  var _sinceProgress = 0;

  static final _searchToolRe = RegExp(
    r'^(web_?search)$',
    caseSensitive: false,
  );
  static final _urlRe = RegExp(r'https?://[^\s\)\]>"]+', caseSensitive: false);

  /// True for web search tools tracked by URL-novelty stagnation detection.
  static bool isSearchTool(String name) => _searchToolRe.hasMatch(name);

  /// Extracts normalized URLs from a tool output (ignoring trailing punctuation).
  static Set<String> extractUrls(String output) {
    final urls = <String>{};
    for (final m in _urlRe.allMatches(output)) {
      final u = (m.group(0) ?? '').replaceAll(RegExp(r'[.,;:]+$'), '').trim();
      if (u.isEmpty) continue;
      urls.add(u.toLowerCase());
    }
    return urls;
  }

  /// Canonical signature: tool name + arguments with sorted, alias-normalized
  /// keys and normalised whitespace so `start_line` and `startLine` collide.
  static String signature(String name, Map<String, Object?> args) {
    String normKey(String k) => switch (k) {
      'start_line' => 'startLine',
      'end_line' => 'endLine',
      'file_path' || 'path' => 'filePath',
      _ => k,
    };
    final normalized = <String, String>{};
    for (final e in args.entries) {
      normalized[normKey(e.key)] = e.value
          .toString()
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    }
    final keys = normalized.keys.toList()..sort();
    final parts = [for (final k in keys) '$k=${normalized[k]}'];
    return '$name(${parts.join('&')})';
  }

  /// Normalised signature of a failing tool result (exit code + first
  /// significant error line with numbers masked) so repeated failures across
  /// slightly varied commands are caught.
  static String errorSignature(String output) {
    final exit =
        RegExp(
          r'exit(?:\s*code)?[:=\s]*(\d+)',
          caseSensitive: false,
        ).firstMatch(output)?.group(1) ??
        '';
    final lines = output
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    var line = '';
    String? headerCandidate;
    for (final l in lines) {
      final low = l.toLowerCase();
      final isHeader =
          low.startsWith('[exit code') ||
          low.startsWith('error: [exit code') ||
          low == '[failure]';
      if (low.contains('error') ||
          low.contains('exception') ||
          low.contains('fail') ||
          low.contains('404') ||
          low.contains('not found') ||
          low.contains('no such file')) {
        if (isHeader) {
          headerCandidate ??= l;
          continue;
        }
        line = l;
        break;
      }
    }
    if (line.isEmpty) line = headerCandidate ?? '';
    if (line.isEmpty && lines.isNotEmpty) line = lines.first;
    var norm = line
        .toLowerCase()
        .replaceAll(RegExp(r'\d+(\.\d+)*'), '#')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (norm.length > 140) norm = norm.substring(0, 140);
    return '$exit::$norm';
  }

  GuardVerdict beforeCall(
    String name,
    Map<String, Object?> args, {
    required bool exploratory,
  }) {
    final sig = signature(name, args);
    final repeats = _history
        .where((e) => e.signature == sig)
        .toList()
        .reversed
        .take(repeatLimit)
        .toList();
    if (repeats.length >= repeatLimit &&
        repeats.every((e) => e.resultHash == repeats.first.resultHash)) {
      return _block(
        'This exact call was already made $repeatLimit times with the same '
        'result. Do not repeat it. Use the earlier result, or change the '
        'approach (different tool, different arguments, read the full error).',
      );
    }
    if (isSearchTool(name) && _searchNoNovelty >= searchNoNoveltyBlockAt) {
      return _block(
        'webSearch has returned no new relevant URLs for $_searchNoNovelty '
        'calls in a row. Stop calling webSearch. Call fetchWebPage(url: "...") '
        'on one of the URLs you already found, or summarize your findings and '
        'explain the search limitation to the user.',
      );
    }
    if (exploratory && _stagnation >= stagnationBlockAt) {
      return _block(
        'Search/read calls have produced nothing new for $_stagnation steps in '
        'a row. Stop exploring this way. Switch strategy: run the failing '
        'command with verbose output, read the relevant config file directly, '
        'or state what is blocking you and ask the user.',
      );
    }
    _blocks = 0;
    return const GuardProceed();
  }

  GuardVerdict _block(String message) {
    _blocks++;
    if (_blocks >= maxConsecutiveBlocks) {
      return GuardEscalate(
        'The agent keeps repeating unproductive calls ($_blocks blocked in a '
        'row).',
      );
    }
    return GuardBlock(message);
  }

  /// Records the finished call. Returns a nudge when a detector fires.
  GuardVerdict afterCall(
    String name,
    Map<String, Object?> args, {
    required bool exploratory,
    required String output,
    required bool isEmptyResult,
    required bool isError,
  }) {
    final hash = output.trim().hashCode;
    final novelHash = _seenResults.add(hash);
    var novel = novelHash;
    final isWebSearch = isSearchTool(name);
    var searchNudge = false;

    if (isWebSearch) {
      final lowRelevance = output.contains(
        '[Warning: low-relevance search results',
      );
      final urls = extractUrls(output);
      var newUrlCount = 0;
      for (final u in urls) {
        if (_seenSearchUrls.add(u)) newUrlCount++;
      }
      final usefulSearch = !isError && !isEmptyResult && !lowRelevance && newUrlCount > 0;
      if (usefulSearch) {
        _searchNoNovelty = 0;
        novel = true;
      } else {
        _searchNoNovelty++;
        novel = false;
        searchNudge = _searchNoNovelty == searchNoNoveltyNudgeAt;
      }
    } else if (name.toLowerCase() == 'fetchwebpage' && !isError && !isEmptyResult) {
      _searchNoNovelty = 0;
    }

    _history.add(_Entry(signature(name, args), hash));
    if (_history.length > 50) _history.removeAt(0);

    if (exploratory) {
      if (isError || isEmptyResult || !novel) {
        _stagnation++;
      } else {
        _stagnation = 0;
      }
    } else if (!isError) {
      _stagnation = 0;
      _searchNoNovelty = 0;
    }

    final progressed = !exploratory && !isError;
    _sinceProgress = progressed ? 0 : _sinceProgress + 1;

    if (searchNudge) {
      return GuardNudge(
        '[guard] $_searchNoNovelty consecutive webSearch calls returned no new '
        'relevant URLs. Stop rephrasing webSearch queries: call '
        'fetchWebPage(url: "...") on a URL you already found, or give the user '
        'a concise summary with what you found so far.',
      );
    }

    if (isError) {
      final errSig = errorSignature(output);
      final count = _errorCounts[errSig] = (_errorCounts[errSig] ?? 0) + 1;
      if (count == repeatedErrorNudgeAt) {
        return GuardNudge(
          '[Loop guard: this same error has now occurred $repeatedErrorNudgeAt '
          'times. Stop re-running variants of the same approach: read the full '
          'error, verify paths/URLs/versions directly, fix the root cause, or '
          'explain the blocker and stop.]',
        );
      }
    }

    if (_stagnation == stagnationNudgeAt) {
      return GuardNudge(
        '[guard] $_stagnation exploratory calls in a row gave nothing new. '
        'Change strategy now: try a different tool, read the exact error with '
        'verbose output, or ask the user. Do not run more variations of the '
        'same search.',
      );
    }
    if (_sinceProgress >= noProgressAt * 3) {
      return GuardEscalate(
        'Agent made $_sinceProgress calls without progress or a successful '
        'change. Stopping loop so the user can review or adjust the task.',
      );
    }
    if (_sinceProgress > 0 && _sinceProgress % noProgressAt == 0) {
      return GuardNudge(
        '[guard] $_sinceProgress calls without any change or successful '
        'command. If you have enough information, act or answer. Otherwise '
        'write a short plan of the next 2-3 steps, or ask the user.',
      );
    }
    return const GuardProceed();
  }
}

/// Builds the message list sent to the model within a character budget.
library;

import 'messages.dart';

class ContextManager {
  ContextManager({
    this.maxChars = 100000,
    this.keepRecentToolResults = 6,
    this.oldResultChars = 400,
    this.preserveCacheUntilBudget = false,
  });

  /// Soft cap (~4 chars per token).
  final int maxChars;

  /// Tool results among the latest N are kept intact.
  final int keepRecentToolResults;

  /// Older tool results are shrunk to this many characters (head+tail).
  final int oldResultChars;

  /// When true, avoids mutating older tool results while the conversation is
  /// comfortably inside [maxChars] (<= 65%), keeping the message prefix
  /// immutable so provider KV prompt caching stays hot across agent steps.
  final bool preserveCacheUntilBudget;

  /// [level] shrinks the budget for emergency recovery from context-overflow
  /// errors (each level halves it). [reservedSystemChars] subtracts the
  /// length of any external top-level system prompt so it cannot overflow the
  /// context window.
  List<Message> prepare(
    List<Message> history, {
    int level = 0,
    int reservedSystemChars = 0,
    String? scratchpadSnapshot,
  }) {
    final minFloor = maxChars < 4000
        ? (maxChars ~/ 4).clamp(1, maxChars)
        : 4000;
    final effectiveCap = (maxChars - reservedSystemChars).clamp(
      minFloor,
      maxChars,
    );
    final budget = (effectiveCap / (1 << level)).floor().clamp(
      minFloor,
      maxChars,
    );
    final compactReasoning = _compressOldReasoning(history);
    final deduped = _deduplicateRepeatedToolResults(compactReasoning);
    if (preserveCacheUntilBudget &&
        level == 0 &&
        _size(deduped.messages) <= (budget * 0.65).floor()) {
      return deduped.messages;
    }
    final shrunk = _shrinkOldToolResults(deduped.messages);
    if (_size(shrunk) <= budget) return shrunk;
    return _dropMiddle(shrunk, budget, scratchpadSnapshot: scratchpadSnapshot);
  }

  /// Drops bulky chain-of-thought reasoning payloads from older assistant turns
  /// (keeping only the latest 2 assistant messages' reasoning intact) so huge
  /// past thinking traces never bloat prompt context or waste tokens.
  List<Message> _compressOldReasoning(List<Message> history) {
    var assistantSeen = 0;
    List<Message>? out;
    for (var i = history.length - 1; i >= 0; i--) {
      final m = history[i];
      if (m.role != Role.assistant) continue;
      assistantSeen++;
      if (assistantSeen <= 2) continue;
      final r = m.reasoning;
      if (r.length > 260) {
        out ??= List<Message>.of(history);
        out[i] = m.copyWith(reasoning: '');
      }
    }
    return out ?? history;
  }

  static final _searchHeaderRe = RegExp(r'^Web search results for "[^"]*"[^\n]*\n+');

  /// Replaces the 3rd+ occurrence of an identical substantial web-search output
  /// with a compact reference so repeated search collisions stop ballooning
  /// prompt tokens and trapping the model in a feedback loop (without mutating
  /// ordinary tool outputs or breaking KV cache prefixes).
  ({List<Message> messages, int replaced}) _deduplicateRepeatedToolResults(
    List<Message> history,
  ) {
    final counts = <String, int>{};
    final out = List<Message>.of(history);
    var replaced = 0;
    for (var i = 0; i < out.length; i++) {
      final m = out[i];
      if (m.role != Role.tool) continue;
      final toolLow = (m.toolName ?? '').toLowerCase();
      final isSearch = toolLow == 'websearch' || toolLow == 'web_search';
      if (!isSearch) continue;
      final trimmed = m.content.trim();
      if (trimmed.length < 180) continue;
      final body = trimmed.replaceFirst(_searchHeaderRe, '').trim();
      if (body.length < 120) continue;
      final key = '${m.toolName ?? 'webSearch'}::${body.hashCode}::${body.length}';
      final count = counts[key] = (counts[key] ?? 0) + 1;
      if (count >= 3) {
        final name = m.toolName ?? 'webSearch';
        out[i] = m.copyWith(
          content:
              '[Duplicate $name output (#$count) — identical to earlier results already in context; omitted to save tokens.]',
        );
        replaced++;
      }
    }
    return (messages: out, replaced: replaced);
  }

  List<Message> _shrinkOldToolResults(List<Message> history) {
    var seen = 0;
    final out = List<Message>.of(history);
    for (var i = out.length - 1; i >= 0; i--) {
      final m = out[i];
      if (m.role != Role.tool) continue;
      seen++;
      if (seen <= keepRecentToolResults) continue;
      final text = m.content.trim();
      if (text.isEmpty) {
        out[i] = m.copyWith(content: '[empty result]');
      } else if (text.length > oldResultChars) {
        final head = oldResultChars ~/ 2;
        final tail = oldResultChars ~/ 2;
        final omitted = text.length - head - tail;
        out[i] = m.copyWith(
          content:
              '${text.substring(0, head)}\n… [compacted: $omitted chars omitted] …\n'
              '${text.substring(text.length - tail)}',
        );
      }
    }
    return out;
  }

  /// Drops the oldest turn groups while keeping system messages, the first
  /// user message (the goal) and the most recent messages. Assistant
  /// tool-call messages are never separated from their tool results, and
  /// dropped tool calls are retained as a compact factual log.
  List<Message> _dropMiddle(
    List<Message> messages,
    int budget, {
    String? scratchpadSnapshot,
  }) {
    final groups = <List<Message>>[];
    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      if (m.role == Role.assistant && m.toolCalls.isNotEmpty) {
        final group = [m];
        while (i + 1 < messages.length && messages[i + 1].role == Role.tool) {
          group.add(messages[++i]);
        }
        groups.add(group);
      } else {
        groups.add([m]);
      }
    }

    final firstUser = groups.indexWhere((g) => g.first.role == Role.user);
    bool pinned(int i) =>
        groups[i].first.role == Role.system ||
        i == firstUser ||
        i >= groups.length - 2;

    final dropped = <int>{};
    var total = _size(messages);
    for (var i = 0; i < groups.length && total > budget; i++) {
      if (pinned(i)) continue;
      dropped.add(i);
      total -= groups[i].fold<int>(0, (s, m) => s + _len(m));
    }
    if (dropped.isEmpty) return messages;

    final facts = _summarizeDropped([
      for (final d in (dropped.toList()..sort())) ...groups[d],
    ]);

    final out = <Message>[];
    var noted = false;
    for (var i = 0; i < groups.length; i++) {
      if (dropped.contains(i)) {
        if (!noted) {
          final count = dropped.fold<int>(0, (s, d) => s + groups[d].length);
          final pad = (scratchpadSnapshot ?? '').trim();
          final padSuffix = pad.isEmpty ? '' : '\n\n$pad';
          final body = facts.isEmpty
              ? '[Context note: $count earlier messages were omitted to fit the context window.]$padSuffix'
              : '[Context summary of $count earlier omitted messages:\n$facts]$padSuffix';
          // Use a user note (never a mid-conversation system role) so strict
          // providers like Anthropic/Gemini do not hoist it into system prompt
          // and invalidate KV prompt caching.
          out.add(Message.user(body));
          noted = true;
        }
        continue;
      }
      out.addAll(groups[i]);
    }
    return out;
  }

  static String _summarizeDropped(List<Message> dropped) {
    final lines = <String>[];
    for (final m in dropped) {
      if (m.role == Role.assistant && m.toolCalls.isNotEmpty) {
        for (final c in m.toolCalls) {
          final target =
              (c.arguments['filePath'] ??
                      c.arguments['path'] ??
                      c.arguments['command'] ??
                      c.arguments['pattern'])
                  ?.toString()
                  .trim();
          final argSummary = target != null && target.isNotEmpty
              ? (target.length > 80 ? '${target.substring(0, 80)}…' : target)
              : '';
          lines.add(
            argSummary.isEmpty
                ? '- CALLED ${c.name}'
                : '- CALLED ${c.name} ($argSummary)',
          );
          if (lines.length >= 24) break;
        }
      }
      if (lines.length >= 24) break;
    }
    return lines.join('\n');
  }

  static int _len(Message m) =>
      m.content.length +
      m.toolCalls.fold<int>(
        0,
        (s, c) => s + c.name.length + c.arguments.toString().length,
      );

  static int _size(List<Message> ms) => ms.fold<int>(0, (s, m) => s + _len(m));
}

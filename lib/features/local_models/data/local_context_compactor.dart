import 'dart:math' as math;

import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/features/local_models/data/local_token_estimator.dart';

/// Compaction strategy applied to a local conversation history.
/// Ported from Google AI Edge Gallery's `agent/sessions/` architecture.
enum ContextCompactionAlgorithm {
  none,
  summarization,
  truncation,
}

/// Result of running [LocalContextCompactor] over a conversation turn list.
class CompactedHistory {
  const CompactedHistory({
    required this.history,
    required this.algorithm,
    required this.estimatedInputTokens,
    required this.droppedMessages,
    this.summaryText,
  });

  final List<ChatMessage> history;
  final ContextCompactionAlgorithm algorithm;
  final int estimatedInputTokens;
  final int droppedMessages;
  final String? summaryText;

  bool get wasCompacted => algorithm != ContextCompactionAlgorithm.none;
}

/// Async summarizer hook supplied by the active local LLM engine.
/// Receives the summarization prompt and safe `maxOutputTokens`.
typedef LocalHistorySummarizer = Future<String?> Function(
  String prompt,
  int maxOutputTokens,
);

/// Automatic context-window manager for local on-device models (LiteRT-LM,
/// Gemini Nano, and `llama.cpp`).
///
/// Mirrors Google AI Edge Gallery's two-stage policy:
/// 1. **Summarization compaction** above 75% of the context window when there
///    is enough headroom (`>= 128` tokens) and a summarizer callback is given.
/// 2. **Smart truncation fallback** above 90% (targeting 50% of the context
///    window minus system/tool overhead), always keeping clean turn boundaries
///    and preserving the pending user turn.
class LocalContextCompactor {
  LocalContextCompactor._();
  static final LocalContextCompactor instance = LocalContextCompactor._();

  static const double summarizationThresholdRatio = 0.75;
  static const double truncationThresholdRatio = 0.90;
  static const double truncationTargetRatio = 0.50;
  static const double wordToTokenRatio = 0.75;
  static const int minSummaryWordLimit = 50;
  static const int maxSummaryWordLimit = 1000;
  static const int summaryPromptOverheadTokens = 64;
  static const int minSummaryOutputTokens = 64;
  static const int minTokensLeftForSummarization =
      summaryPromptOverheadTokens + minSummaryOutputTokens;
  static const int maxSummaryOutputTokens = 1350;

  // Lightweight in-memory summary cache keyed by session fingerprint so
  // consecutive turns don't re-summarize identical older history repeatedly.
  final Map<String, ({int prefixCount, String summary})> _summaryCache = {};

  void clearCache() => _summaryCache.clear();

  /// Estimates total prompt tokens including system prompt, tools, and history.
  int estimateTotalTokens({
    required List<ChatMessage> history,
    String systemInstruction = '',
    int toolTokens = 0,
  }) {
    var total = toolTokens;
    if (systemInstruction.trim().isNotEmpty) {
      total += LocalTokenEstimator.estimateMessageTokens(systemInstruction);
    }
    for (final m in history) {
      total += LocalTokenEstimator.estimateMessageTokens(m.content);
    }
    return total;
  }

  /// Truncates older history turns cleanly to fit within [maxContextTokens].
  ///
  /// Matches `TruncationContextCompactor.kt`:
  /// - Targets 50% of `maxContextTokens` minus system/tool overhead.
  /// - Falls back to `((maxContextTokens - overhead) * 0.5)` when overhead
  ///   already exceeds the raw target budget.
  /// - Never leaves a leading orphan assistant/tool turn.
  CompactedHistory truncateHistory({
    required List<ChatMessage> candidateHistory,
    required int maxContextTokens,
    int systemTokens = 0,
    int toolTokens = 0,
    int reservedOutputTokens = 0,
    bool force = false,
  }) {
    final effectiveBudgetCap =
        math.max(256, maxContextTokens - reservedOutputTokens);
    final overheadTokens = systemTokens + toolTokens;
    final historyTokens = candidateHistory.fold<int>(
      0,
      (sum, m) => sum + LocalTokenEstimator.estimateMessageTokens(m.content),
    );
    final currentTotal = overheadTokens + historyTokens;

    if (!force && currentTotal <= (effectiveBudgetCap * truncationThresholdRatio)) {
      return CompactedHistory(
        history: candidateHistory,
        algorithm: ContextCompactionAlgorithm.none,
        estimatedInputTokens: currentTotal,
        droppedMessages: 0,
      );
    }

    final rawTargetBudget = (effectiveBudgetCap * truncationTargetRatio).floor();
    final targetTokenBudget = overheadTokens < rawTargetBudget
        ? rawTargetBudget - overheadTokens
        : math.max(0, ((effectiveBudgetCap - overheadTokens) * truncationTargetRatio).floor());

    final selectedReversed = <ChatMessage>[];
    var accumulated = 0;
    for (var i = candidateHistory.length - 1; i >= 0; i--) {
      final msg = candidateHistory[i];
      final msgTokens = LocalTokenEstimator.estimateMessageTokens(msg.content);
      if (selectedReversed.isNotEmpty && accumulated + msgTokens > targetTokenBudget) {
        break;
      }
      if (selectedReversed.isEmpty && msgTokens > targetTokenBudget && targetTokenBudget > 0) {
        // Still keep the most recent history turn clipped rather than dropping everything.
        final charCap = math.max(180, LocalTokenEstimator.tokensToChars(targetTokenBudget) - 32);
        final clipped = msg.content.length > charCap
            ? '${msg.content.substring(0, charCap)}…'
            : msg.content;
        selectedReversed.add(
          ChatMessage(
            id: msg.id,
            role: msg.role,
            content: clipped,
            toolName: msg.toolName,
            toolCalls: msg.toolCalls,
          ),
        );
        accumulated += LocalTokenEstimator.estimateMessageTokens(clipped);
        break;
      }
      accumulated += msgTokens;
      selectedReversed.add(msg);
    }

    final kept = selectedReversed.reversed.toList();
    if (kept.length == candidateHistory.length && kept.isNotEmpty && force) {
      kept.removeAt(0);
    }
    // Keep conversation starting at a user turn when possible.
    while (kept.length > 1 && kept.first.role != MessageRole.user) {
      kept.removeAt(0);
    }

    return CompactedHistory(
      history: kept,
      algorithm: ContextCompactionAlgorithm.truncation,
      estimatedInputTokens: overheadTokens + accumulated,
      droppedMessages: candidateHistory.length - kept.length,
    );
  }

  /// Runs two-stage compaction (summarization first, truncation fallback).
  Future<CompactedHistory> compactIfNeeded({
    required String cacheKey,
    required List<ChatMessage> candidateHistory,
    required int maxContextTokens,
    int systemTokens = 0,
    int toolTokens = 0,
    int reservedOutputTokens = 0,
    LocalHistorySummarizer? summarizer,
  }) async {
    final effectiveCap = math.max(256, maxContextTokens - reservedOutputTokens);
    final overhead = systemTokens + toolTokens;
    final historyTokens = candidateHistory.fold<int>(
      0,
      (sum, m) => sum + LocalTokenEstimator.estimateMessageTokens(m.content),
    );
    final currentTokens = overhead + historyTokens;

    if (candidateHistory.length < 3 ||
        currentTokens <= (effectiveCap * summarizationThresholdRatio)) {
      return CompactedHistory(
        history: candidateHistory,
        algorithm: ContextCompactionAlgorithm.none,
        estimatedInputTokens: currentTokens,
        droppedMessages: 0,
      );
    }

    // Attempt LLM summarization first when headroom permits.
    final tokensLeft = maxContextTokens - currentTokens;
    if (summarizer != null && tokensLeft >= minTokensLeftForSummarization) {
      final keepTailCount = math.min(2, candidateHistory.length - 1);
      final splitIdx = candidateHistory.length - keepTailCount;
      final older = candidateHistory.sublist(0, splitIdx);
      final tail = candidateHistory.sublist(splitIdx);

      final cached = _summaryCache[cacheKey];
      String? summaryText;
      if (cached != null && cached.prefixCount == older.length) {
        summaryText = cached.summary;
      } else {
        final availableSummaryTokens = math.min(
          tokensLeft - summaryPromptOverheadTokens,
          maxSummaryOutputTokens,
        );
        final wordLimit = math.min(
          math.max(
            (availableSummaryTokens * wordToTokenRatio).floor(),
            minSummaryWordLimit,
          ),
          maxSummaryWordLimit,
        );
        final transcript = StringBuffer();
        for (final m in older) {
          final role = m.role == MessageRole.assistant ? 'Assistant' : 'User';
          final body = m.content.length > 700
              ? '${m.content.substring(0, 700)}…'
              : m.content;
          transcript.writeln('$role: $body');
        }
        final prompt =
            'Summarize the core points of this conversation in less than '
            '$wordLimit words, preserving code decisions, file paths, and key facts:\n\n'
            '${transcript.toString().trim()}';
        try {
          final generated = await summarizer(prompt, availableSummaryTokens);
          final trimmed = generated?.trim() ?? '';
          if (trimmed.isNotEmpty) {
            summaryText = trimmed;
            _summaryCache[cacheKey] = (prefixCount: older.length, summary: trimmed);
            if (_summaryCache.length > 16) {
              _summaryCache.remove(_summaryCache.keys.first);
            }
          }
        } catch (_) {}
      }

      if (summaryText != null && summaryText.isNotEmpty) {
        final compacted = <ChatMessage>[
          const ChatMessage(
            id: 'compact_summary_prompt',
            role: MessageRole.user,
            content: 'Summary of earlier conversation context:',
          ),
          ChatMessage(
            id: 'compact_summary_body',
            role: MessageRole.assistant,
            content: summaryText,
          ),
          ...tail,
        ];
        final compactedTokens = estimateTotalTokens(
          history: compacted,
          toolTokens: overhead,
        );
        if (compactedTokens <= effectiveCap) {
          return CompactedHistory(
            history: compacted,
            algorithm: ContextCompactionAlgorithm.summarization,
            estimatedInputTokens: compactedTokens,
            droppedMessages: older.length,
            summaryText: summaryText,
          );
        }
      }
    }

    // Fallback to smart truncation (matching Edge Gallery's exact recovery path).
    return truncateHistory(
      candidateHistory: candidateHistory,
      maxContextTokens: maxContextTokens,
      systemTokens: systemTokens,
      toolTokens: toolTokens,
      reservedOutputTokens: reservedOutputTokens,
      force: currentTokens > (effectiveCap * truncationThresholdRatio),
    );
  }
}

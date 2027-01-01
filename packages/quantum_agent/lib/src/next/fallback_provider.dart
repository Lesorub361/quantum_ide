/// Automatic model fallback chain.
///
/// Wraps several [LlmProvider]s (each bound to a concrete model id). When the
/// active target fails *before producing any content* with an error that a
/// different model could plausibly avoid (rate limit, overload, safety-filter
/// 503, model gone, …) the request is transparently replayed on the next
/// target. The working target is sticky for the rest of the run so a dead
/// primary is not retried on every step.
library;

import '../messages.dart';
import '../provider.dart';
import 'error_classifier.dart';

class FallbackTarget {
  const FallbackTarget({
    required this.model,
    required this.provider,
    this.label,
  });

  /// Model id sent to [provider].
  final String model;
  final LlmProvider provider;

  /// Human-readable name for notices (defaults to [model]).
  final String? label;

  String get displayName => label ?? model;
}

class FallbackLlmProvider implements LlmProvider {
  FallbackLlmProvider(this.targets, {this.onSwitch})
    : assert(targets.isNotEmpty, 'at least one target required');

  final List<FallbackTarget> targets;

  /// Called whenever the chain advances (for logging/telemetry/UI).
  final void Function(FallbackTarget from, FallbackTarget to, String reason)?
  onSwitch;

  int _active = 0;

  /// Index of the target currently used (0 = primary).
  int get activeIndex => _active;

  FallbackTarget get active => targets[_active];

  /// Whether another backup target remains after [active].
  bool get hasNextTarget => _active + 1 < targets.length;

  /// Advances to the next backup target (used when an outer inactivity timeout
  /// or reasoning-loop stall aborts the current target). Returns `false` if no
  /// further targets remain.
  bool advanceToNextTarget(String reason) {
    if (!hasNextTarget) return false;
    final from = targets[_active];
    _active++;
    final to = targets[_active];
    onSwitch?.call(from, to, reason);
    return true;
  }

  @override
  Stream<StreamEvent> stream(ChatRequest request, {CancelToken? cancel}) async* {
    while (true) {
      final target = targets[_active];
      final req = ChatRequest(
        model: target.model,
        messages: request.messages,
        tools: request.tools,
        reasoningEffort: request.reasoningEffort,
      );

      final hasSyntheticPreview = request.messages.any(
        (m) =>
            m.role == Role.user &&
            m.content.startsWith('[Visual self-check —'),
      );
      bool canSwitchFor(String message) {
        if (_active + 1 >= targets.length) return false;
        // Let AgentLoop strip an unstripped synthetic preview image first so
        // the primary model can recover cleanly in text-only mode before we
        // fall back to another model.
        if (classifyProviderError(message) == ProviderErrorKind.safetyFilter &&
            hasSyntheticPreview) {
          return false;
        }
        return shouldFallbackToNextModel(message);
      }

      var emittedContent = false;
      String? failure;
      try {
        await for (final ev in target.provider.stream(req, cancel: cancel)) {
          if (ev is StreamError) {
            failure = ev.message;
            if (!emittedContent && canSwitchFor(ev.message)) {
              break; // handled below: switch to next target
            }
            yield ev;
            return;
          }
          if (ev is TextDelta ||
              ev is TextReplace ||
              ev is ReasoningDelta ||
              ev is ToolCallsEvent) {
            emittedContent = true;
          }
          yield ev;
        }
      } catch (e) {
        failure = e.toString();
        if (emittedContent || !canSwitchFor(failure)) {
          yield StreamError(failure);
          return;
        }
      }

      if (failure == null) return; // stream completed normally

      final from = targets[_active];
      _active++;
      final to = targets[_active];
      onSwitch?.call(from, to, failure);
      yield ReasoningDelta(
        '\n↪ Модель ${from.displayName} недоступна '
        '(${classifyProviderError(failure).name}) — '
        'переключаюсь на ${to.displayName}.\n',
      );
    }
  }
}

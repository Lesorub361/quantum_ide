/// Lifecycle hooks around tool execution and run termination
/// (PreToolUse / PostToolUse / OnStop), modelled after modern CLI agents.
library;

import 'dart:async';

import 'events.dart';
import 'messages.dart';
import 'tool.dart';

sealed class HookDecision {
  const HookDecision();
}

/// Allow the tool call to proceed unchanged.
class HookProceed extends HookDecision {
  const HookProceed();
}

/// Proceed with modified arguments (e.g. injecting safety flags or defaults).
class HookModifyArgs extends HookDecision {
  const HookModifyArgs(this.arguments);
  final Map<String, Object?> arguments;
}

/// Block the tool call before execution and return [reason] to the model.
class HookBlock extends HookDecision {
  const HookBlock(this.reason, {this.hint});
  final String reason;
  final String? hint;
}

/// Override any subset of lifecycle callbacks.
abstract class AgentHooks {
  const AgentHooks();

  /// Runs after permission checks and before executing [tool].
  FutureOr<HookDecision> beforeTool(ToolCall call, Tool tool) =>
      const HookProceed();

  /// Runs after [tool] executes; may inspect, log, or enrich [outcome]
  /// (for instance, appending lint/formatter output after an edit).
  FutureOr<ToolOutcome> afterTool(
    ToolCall call,
    Tool tool,
    ToolOutcome outcome,
  ) => outcome;

  /// Runs once when the agent loop terminates.
  FutureOr<void> onStop(FinishReason reason, List<Message> messages) {}
}

/// Chains multiple [AgentHooks] in order.
class CompositeHooks extends AgentHooks {
  const CompositeHooks(this.hooks);

  final List<AgentHooks> hooks;

  @override
  Future<HookDecision> beforeTool(ToolCall call, Tool tool) async {
    var currentCall = call;
    var modified = false;
    for (final h in hooks) {
      final decision = await h.beforeTool(currentCall, tool);
      switch (decision) {
        case HookProceed():
          break;
        case HookModifyArgs(:final arguments):
          currentCall = ToolCall(
            id: currentCall.id,
            name: currentCall.name,
            arguments: arguments,
          );
          modified = true;
        case HookBlock():
          return decision;
      }
    }
    return modified ? HookModifyArgs(currentCall.arguments) : const HookProceed();
  }

  @override
  Future<ToolOutcome> afterTool(
    ToolCall call,
    Tool tool,
    ToolOutcome outcome,
  ) async {
    var current = outcome;
    for (final h in hooks) {
      current = await h.afterTool(call, tool, current);
    }
    return current;
  }

  @override
  Future<void> onStop(FinishReason reason, List<Message> messages) async {
    for (final h in hooks) {
      await h.onStop(reason, messages);
    }
  }
}

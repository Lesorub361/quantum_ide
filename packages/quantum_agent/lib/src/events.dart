/// Events emitted by the loop. The UI renders them; persistence listens to
/// [MessageAdded].
library;

import 'messages.dart';
import 'tool.dart';

enum FinishReason { completed, cancelled, budgetExhausted, stalled, error }

sealed class AgentEvent {
  const AgentEvent();
}

class StepStarted extends AgentEvent {
  const StepStarted(this.step);
  final int step;
}

class StatusEvent extends AgentEvent {
  const StatusEvent(this.text);
  final String text;
}

/// The loop is about to run a tool-free summary step because the run was
/// cut short ([reason] is `budgetExhausted` or `stalled`). Emitted before the
/// summary text streams, so a UI can reset its per-step buffers.
class SynthesisStarted extends AgentEvent {
  const SynthesisStarted(this.reason);
  final FinishReason reason;
}

class TextChunk extends AgentEvent {
  const TextChunk(this.text);
  final String text;
}

class ReasoningChunk extends AgentEvent {
  const ReasoningChunk(this.text);
  final String text;
}

class UsageUpdated extends AgentEvent {
  const UsageUpdated(this.usage, this.totalTokens);
  final Usage usage;
  final int totalTokens;
}

/// A message was appended to the conversation (assistant, tool or system).
class MessageAdded extends AgentEvent {
  const MessageAdded(this.message);
  final Message message;
}

class ToolStarted extends AgentEvent {
  const ToolStarted(this.call);
  final ToolCall call;
}

class ToolCompleted extends AgentEvent {
  const ToolCompleted(this.call, this.outcome);
  final ToolCall call;
  final ToolOutcome outcome;
}

class ToolDenied extends AgentEvent {
  const ToolDenied(this.call, this.reason);
  final ToolCall call;
  final String reason;
}

class GuardNotice extends AgentEvent {
  const GuardNotice(this.kind, this.message);

  /// `nudge`, `block` or `escalate`.
  final String kind;
  final String message;
}

class AgentFinished extends AgentEvent {
  const AgentFinished(this.reason, {this.error, this.messages = const []});
  final FinishReason reason;
  final String? error;

  /// Full conversation messages at the end of the run so callers can preserve
  /// exact prefix continuity and provider KV prompt cache across turns.
  final List<Message> messages;
}

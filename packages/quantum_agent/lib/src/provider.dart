/// Provider abstraction. Adapters for OpenAI / Anthropic / Gemini / local
/// models normalise their wire formats into [StreamEvent]s.
library;

import 'messages.dart';
import 'tool.dart';

class ChatRequest {
  const ChatRequest({
    required this.model,
    required this.messages,
    this.tools = const [],
    this.reasoningEffort = 'medium',
  });

  final String model;
  final List<Message> messages;
  final List<ToolSpec> tools;

  /// `off`, `low`, `medium` or `high`. Adapters map it to provider settings.
  final String reasoningEffort;

  ChatRequest copyWith({String? reasoningEffort}) => ChatRequest(
    model: model,
    messages: messages,
    tools: tools,
    reasoningEffort: reasoningEffort ?? this.reasoningEffort,
  );
}

sealed class StreamEvent {
  const StreamEvent();
}

class TextDelta extends StreamEvent {
  const TextDelta(this.text);
  final String text;
}

/// Replaces the text accumulated so far in this step. Adapters use it to
/// strip tool-call markup that weak models write into the answer.
class TextReplace extends StreamEvent {
  const TextReplace(this.text);
  final String text;
}

class ReasoningDelta extends StreamEvent {
  const ReasoningDelta(this.text);
  final String text;
}

/// Complete tool calls for the step (adapters assemble partial deltas).
class ToolCallsEvent extends StreamEvent {
  const ToolCallsEvent(this.calls);
  final List<ToolCall> calls;
}

class UsageEvent extends StreamEvent {
  const UsageEvent(this.usage);
  final Usage usage;
}

class StreamDone extends StreamEvent {
  const StreamDone({this.finishReason});

  /// Provider finish reason: `stop`, `tool_calls`, `length`, ...
  final String? finishReason;
}

class StreamError extends StreamEvent {
  const StreamError(this.message);
  final String message;
}

abstract class LlmProvider {
  Stream<StreamEvent> stream(ChatRequest request, {CancelToken? cancel});
}

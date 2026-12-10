/// Scripted provider for tests and offline demos.
library;

import '../src/messages.dart';
import '../src/provider.dart';

/// One scripted model reply.
class FakeTurn {
  const FakeTurn({
    this.text = '',
    this.reasoning = '',
    this.replaceText,
    this.toolCalls = const [],
    this.finishReason,
    this.error,
    this.usage = const Usage(promptTokens: 100, completionTokens: 20),
  });

  /// Convenience: a reply that calls one tool.
  FakeTurn.call(String name, Map<String, Object?> args, {String id = ''})
    : this(
        toolCalls: [
          ToolCall(id: id.isEmpty ? 'call_$name' : id, name: name, arguments: args),
        ],
      );

  final String text;

  /// Streamed as reasoning (chain-of-thought) before the text.
  final String reasoning;

  /// When set, emitted as [TextReplace] after the text deltas.
  final String? replaceText;
  final List<ToolCall> toolCalls;
  final String? finishReason;
  final String? error;
  final Usage usage;
}

class FakeProvider implements LlmProvider {
  FakeProvider(this.turns, {this.fallback});

  final List<FakeTurn> turns;

  /// Used after the script is exhausted (e.g. to keep looping forever).
  final FakeTurn? fallback;

  /// Every request the loop sent, for assertions.
  final requests = <ChatRequest>[];

  var _i = 0;

  @override
  Stream<StreamEvent> stream(ChatRequest request, {CancelToken? cancel}) async* {
    requests.add(request);
    final turn = _i < turns.length
        ? turns[_i++]
        : (fallback ?? const FakeTurn(text: 'done'));
    if (turn.error != null) {
      yield StreamError(turn.error!);
      return;
    }
    if (turn.reasoning.isNotEmpty) yield ReasoningDelta(turn.reasoning);
    if (turn.text.isNotEmpty) yield TextDelta(turn.text);
    if (turn.replaceText != null) yield TextReplace(turn.replaceText!);
    if (turn.toolCalls.isNotEmpty) yield ToolCallsEvent(turn.toolCalls);
    yield UsageEvent(turn.usage);
    yield StreamDone(
      finishReason:
          turn.finishReason ?? (turn.toolCalls.isEmpty ? 'stop' : 'tool_calls'),
    );
  }
}

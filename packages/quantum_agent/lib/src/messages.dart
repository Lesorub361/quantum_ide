/// Conversation primitives shared by the loop, providers and the UI.
library;

enum Role { system, user, assistant, tool }

/// A tool invocation requested by the model.
class ToolCall {
  const ToolCall({
    required this.id,
    required this.name,
    this.arguments = const {},
    this.parseError,
    this.thoughtSignature,
  });

  final String id;
  final String name;
  final Map<String, Object?> arguments;

  /// Set by the provider adapter when the model produced unparsable JSON
  /// arguments. The loop reports it back to the model instead of executing.
  final String? parseError;

  /// Optional provider-specific cryptographic signature for thinking models
  /// (e.g. Gemini thinking models require echoing `thoughtSignature` back).
  final String? thoughtSignature;
}

class Message {
  const Message({
    required this.role,
    this.content = '',
    this.toolCalls = const [],
    this.toolCallId,
    this.toolName,
    this.isError = false,
    this.reasoning = '',
    this.meta,
  });

  const Message.system(String content)
    : this(role: Role.system, content: content);

  const Message.user(String content, {Object? meta})
    : this(role: Role.user, content: content, meta: meta);

  const Message.assistant(
    String content, {
    List<ToolCall> toolCalls = const [],
    String reasoning = '',
  }) : this(
         role: Role.assistant,
         content: content,
         toolCalls: toolCalls,
         reasoning: reasoning,
       );

  const Message.tool({
    required String toolCallId,
    required String toolName,
    required String content,
    bool isError = false,
  }) : this(
         role: Role.tool,
         content: content,
         toolCallId: toolCallId,
         toolName: toolName,
         isError: isError,
       );

  final Role role;
  final String content;
  final List<ToolCall> toolCalls;
  final String? toolCallId;
  final String? toolName;
  final bool isError;

  /// Chain-of-thought of an assistant message. Some providers (DeepSeek,
  /// MiMo thinking mode) require it to be sent back on later turns.
  final String reasoning;

  /// Opaque payload for provider adapters (e.g. the app's own message with
  /// attached images). The core never inspects it.
  final Object? meta;

  Message copyWith({String? content, String? reasoning}) => Message(
    role: role,
    content: content ?? this.content,
    toolCalls: toolCalls,
    toolCallId: toolCallId,
    toolName: toolName,
    isError: isError,
    reasoning: reasoning ?? this.reasoning,
    meta: meta,
  );
}

class Usage {
  const Usage({
    this.promptTokens = 0,
    this.completionTokens = 0,
    this.reasoningTokens = 0,
    this.cachedTokens = 0,
    this.costUsd = 0.0,
  });

  final int promptTokens;
  final int completionTokens;
  final int reasoningTokens;
  final int cachedTokens;
  final double costUsd;

  int get total => promptTokens + completionTokens;
}

/// Cooperative cancellation shared between the UI, the loop and tools.
class CancelToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() => _cancelled = true;
}

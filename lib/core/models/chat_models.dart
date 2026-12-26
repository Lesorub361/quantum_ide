/// Provider-agnostic chat models shared by the provider layer, the agent
/// engine and persistence.
library;

enum MessageRole { system, user, assistant, tool }

/// A tool invocation requested by the model.
class ToolCallInfo {
  const ToolCallInfo({
    required this.id,
    required this.name,
    required this.argumentsJson,
    this.result,
    this.isError,
    this.thoughtSignature,
  });

  final String id;
  final String name;
  final String argumentsJson;
  final String? result;
  final bool? isError;
  final String? thoughtSignature;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'argumentsJson': argumentsJson,
    if (result != null) 'result': result,
    if (isError != null) 'isError': isError,
    if (thoughtSignature != null) 'thoughtSignature': thoughtSignature,
  };

  factory ToolCallInfo.fromJson(Map<String, dynamic> json) => ToolCallInfo(
    id: (json['id'] as String?) ?? '',
    name: (json['name'] as String?) ?? 'tool',
    argumentsJson: (json['argumentsJson'] as String?) ?? '{}',
    result: json['result'] as String?,
    isError: json['isError'] as bool?,
    thoughtSignature: json['thoughtSignature'] as String?,
  );
}

/// Metadata for a file/image attached to a message.
class AttachmentMeta {
  const AttachmentMeta({
    required this.name,
    required this.path,
    required this.mimeType,
    this.sizeBytes,
  });

  final String name;
  final String path;
  final String mimeType;
  final int? sizeBytes;

  bool get isImage => mimeType.startsWith('image/');

  Map<String, dynamic> toJson() => {
    'name': name,
    'path': path,
    'mimeType': mimeType,
    'sizeBytes': sizeBytes,
  };

  factory AttachmentMeta.fromJson(Map<String, dynamic> json) => AttachmentMeta(
    name: json['name'] as String,
    path: json['path'] as String,
    mimeType: json['mimeType'] as String,
    sizeBytes: json['sizeBytes'] as int?,
  );
}

/// A single message in a conversation.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    this.toolCalls = const [],
    this.toolCallId,
    this.toolName,
    this.reasoningContent = '',
    this.attachments = const [],
    this.imageDataUrls = const [],
    this.tokensPerSecond,
    this.tokenCount,
    this.createdAt,
  });

  final String id;
  final MessageRole role;
  final String content;

  /// Set on assistant messages when the model requests tool invocations.
  final List<ToolCallInfo> toolCalls;

  /// Set on [MessageRole.tool] messages: which call this result answers.
  final String? toolCallId;
  final String? toolName;

  /// MiMo / DeepSeek thinking mode: must be sent back on later turns.
  final String reasoningContent;
  final List<AttachmentMeta> attachments;

  /// Inline images (`data:<mime>;base64,...`) sent together with [content].
  final List<String> imageDataUrls;
  final double? tokensPerSecond;
  final int? tokenCount;
  final DateTime? createdAt;

  ChatMessage copyWith({
    String? content,
    List<ToolCallInfo>? toolCalls,
    String? reasoningContent,
    double? tokensPerSecond,
    int? tokenCount,
  }) => ChatMessage(
    id: id,
    role: role,
    content: content ?? this.content,
    toolCalls: toolCalls ?? this.toolCalls,
    toolCallId: toolCallId,
    toolName: toolName,
    reasoningContent: reasoningContent ?? this.reasoningContent,
    attachments: attachments,
    imageDataUrls: imageDataUrls,
    tokensPerSecond: tokensPerSecond ?? this.tokensPerSecond,
    tokenCount: tokenCount ?? this.tokenCount,
    createdAt: createdAt,
  );
}

/// Token usage reported by a provider.
class UsageInfo {
  const UsageInfo({
    this.promptTokens,
    this.completionTokens,
    this.reasoningTokens,
    this.cachedTokens,
    this.costUsd,
  });

  final int? promptTokens;
  final int? completionTokens;

  /// Tokens spent on internal reasoning, when the provider reports them
  /// separately (OpenAI `completion_tokens_details`, Gemini
  /// `thoughtsTokenCount`). Already included in [completionTokens].
  final int? reasoningTokens;

  /// Prompt tokens served from provider prompt cache (OpenAI/OpenRouter
  /// `prompt_tokens_details.cached_tokens`, DeepSeek `prompt_cache_hit_tokens`,
  /// Anthropic `cache_read_input_tokens`, Gemini `cachedContentTokenCount`).
  final int? cachedTokens;

  /// Exact USD cost reported by the provider/router for this step (e.g.
  /// OpenRouter `usage.cost`), when available.
  final double? costUsd;

  int get total => (promptTokens ?? 0) + (completionTokens ?? 0);
}

/// Events emitted by `AIProvider.streamMessage`.
sealed class ChatStreamEvent {
  const ChatStreamEvent();
}

class TextDeltaEvent extends ChatStreamEvent {
  const TextDeltaEvent(this.text);
  final String text;
}

/// Chain-of-thought produced by reasoning models (kept separate from the answer).
class ReasoningDeltaEvent extends ChatStreamEvent {
  const ReasoningDeltaEvent(this.text);
  final String text;
}

class SpeedMetricsEvent extends ChatStreamEvent {
  const SpeedMetricsEvent({
    required this.tokensPerSecond,
    this.tokenCount,
    this.latencyMs,
  });
  final double tokensPerSecond;
  final int? tokenCount;
  final int? latencyMs;
}

/// Full set of tool calls requested by the model for this turn.
class ToolCallsEvent extends ChatStreamEvent {
  const ToolCallsEvent(this.calls);
  final List<ToolCallInfo> calls;
}

class UsageEvent extends ChatStreamEvent {
  const UsageEvent(this.usage);
  final UsageInfo usage;
}

class StreamDoneEvent extends ChatStreamEvent {
  const StreamDoneEvent([this.finishReason]);

  /// Provider finish reason when known: `stop`, `tool_calls`, `length`
  /// (output truncated by the token budget), … Null for providers that do
  /// not report one. Consumers must not treat `length` as a final answer.
  final String? finishReason;
}

class StreamErrorEvent extends ChatStreamEvent {
  const StreamErrorEvent(this.message);
  final String message;
}

/// Generation parameters (per-provider sane defaults live in the
/// provider registry; users can tune them in Settings).
class GenerationParams {
  const GenerationParams({
    this.temperature = 0.7,
    this.topP = 1.0,
    this.topK,
    this.maxTokens = 8192,
    this.frequencyPenalty = 0.0,
    this.presencePenalty = 0.0,
    this.systemPrompt,
    this.reasoningEffort = 'auto',
    this.enableThinking,
  });

  final double temperature;
  final double topP;
  /// Optional top-k sampling limit (e.g. `1` for greedy tool calling on edge SLMs).
  final int? topK;
  final int maxTokens;
  final double frequencyPenalty;
  final double presencePenalty;
  final String? systemPrompt;

  /// off | auto | low | medium | high. auto means the request omits the field.
  final String reasoningEffort;
  /// Explicit thinking toggle for on-device reasoning models (Gemma 4 / Qwen3 / DeepSeek-R1).
  final bool? enableThinking;

  Map<String, dynamic> toJson() => {
    'temperature': temperature,
    'topP': topP,
    if (topK != null) 'topK': topK,
    'maxTokens': maxTokens,
    'frequencyPenalty': frequencyPenalty,
    'presencePenalty': presencePenalty,
    'systemPrompt': systemPrompt,
    'reasoningEffort': reasoningEffort,
    if (enableThinking != null) 'enableThinking': enableThinking,
  };

  factory GenerationParams.fromJson(Map<String, dynamic> json) =>
      GenerationParams(
        temperature: (json['temperature'] as num?)?.toDouble() ?? 0.7,
        topP: (json['topP'] as num?)?.toDouble() ?? 1.0,
        topK: (json['topK'] as num?)?.toInt(),
        maxTokens: (json['maxTokens'] as num?)?.toInt() ?? 8192,
        frequencyPenalty: (json['frequencyPenalty'] as num?)?.toDouble() ?? 0.0,
        presencePenalty: (json['presencePenalty'] as num?)?.toDouble() ?? 0.0,
        systemPrompt: json['systemPrompt'] as String?,
        reasoningEffort: json['reasoningEffort'] as String? ?? 'auto',
        enableThinking: json['enableThinking'] as bool?,
      );

  GenerationParams copyWith({
    double? temperature,
    double? topP,
    int? topK,
    int? maxTokens,
    double? frequencyPenalty,
    double? presencePenalty,
    String? systemPrompt,
    String? reasoningEffort,
    bool? enableThinking,
  }) => GenerationParams(
    temperature: temperature ?? this.temperature,
    topP: topP ?? this.topP,
    topK: topK ?? this.topK,
    maxTokens: maxTokens ?? this.maxTokens,
    frequencyPenalty: frequencyPenalty ?? this.frequencyPenalty,
    presencePenalty: presencePenalty ?? this.presencePenalty,
    systemPrompt: systemPrompt ?? this.systemPrompt,
    reasoningEffort: reasoningEffort ?? this.reasoningEffort,
    enableThinking: enableThinking ?? this.enableThinking,
  );
}

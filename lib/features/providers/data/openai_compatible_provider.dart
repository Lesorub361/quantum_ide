import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/models/chat_models.dart';
import '../../../core/services/runtime/resilient_http.dart';
import '../domain/ai_provider.dart';
import '../domain/provider_types.dart';
import 'openai_streaming.dart';
import 'sse_parser.dart';
import 'think_tag_splitter.dart';

/// OpenAI-compatible chat-completions client.
///
/// Also powers Groq, OpenRouter, Ollama (`/v1`) and user-defined custom
/// endpoints — they all share this wire format.
class OpenAiCompatibleProvider implements AIProvider {
  OpenAiCompatibleProvider({
    required this.configId,
    required this.type,
    required this.baseUrl,
    this.apiKey,
    Dio? dio,
  }) : _dio =
           dio ??
           createResilientDio(
             options: BaseOptions(
               connectTimeout: const Duration(seconds: 20),
               receiveTimeout: const Duration(minutes: 30),
             ),
           );

  @override
  final String configId;
  final ProviderType type;
  final String baseUrl;
  final String? apiKey;
  final Dio _dio;

  @override
  String get displayName => type.displayName;

  @override
  bool get supportsTools => true;

  @override
  bool get supportsVision => type != ProviderType.ollama;

  String get _cleanBaseUrl => baseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  String get _chatCompletionsUrl {
    final clean = _cleanBaseUrl;
    if (clean.endsWith('/chat/completions')) return clean;
    return '$clean/chat/completions';
  }

  String get _modelsUrl {
    final clean = _cleanBaseUrl;
    if (clean.endsWith('/chat/completions')) {
      return clean.replaceAll('/chat/completions', '/models');
    }
    if (clean.endsWith('/models')) return clean;
    return '$clean/models';
  }

  bool get _isLocalServer => RegExp(
        r'//(localhost|127\.\d+\.\d+\.\d+|10\.\d+\.\d+\.\d+|192\.168\.\d+\.\d+|172\.(1[6-9]|2\d|3[01])\.\d+\.\d+|[^/:]+\.local)[:/]',
      ).hasMatch('${_cleanBaseUrl}/');

  bool get _isOpenRouter =>
      type == ProviderType.openrouter ||
      _cleanBaseUrl.contains('openrouter.ai');

  Map<String, String> get _headers => {
    if (apiKey != null && apiKey!.trim().isNotEmpty)
      'Authorization': 'Bearer ${apiKey!.trim()}',
    'Content-Type': 'application/json',
    if (_isOpenRouter) ...{
      'HTTP-Referer': 'https://github.com/Lesorub361/quantum_ide',
      'X-Title': 'Quantum IDE',
    },
  };

  /// Converts internal messages into OpenAI wire format.
  static List<Map<String, dynamic>> convertMessages(
    List<ChatMessage> messages, {
    bool passReasoning = false,
    bool cacheSystemPrompt = false,
  }) {
    return messages.map((m) {
      switch (m.role) {
        case MessageRole.system:
          if (cacheSystemPrompt && m.content.isNotEmpty) {
            return {
              'role': 'system',
              'content': [
                {
                  'type': 'text',
                  'text': m.content,
                  'cache_control': {'type': 'ephemeral'},
                },
              ],
            };
          }
          return {'role': 'system', 'content': m.content};
        case MessageRole.user:
          if (m.imageDataUrls.isNotEmpty) {
            return {
              'role': 'user',
              'content': [
                {'type': 'text', 'text': m.content},
                for (final url in m.imageDataUrls)
                  {
                    'type': 'image_url',
                    'image_url': {'url': url},
                  },
              ],
            };
          }
          return {'role': 'user', 'content': m.content};
        case MessageRole.assistant:
          final reasoning = m.reasoningContent.trim();
          return {
            'role': 'assistant',
            'content': m.content.isEmpty ? null : m.content,
            if (passReasoning &&
                (reasoning.isNotEmpty || m.toolCalls.isNotEmpty))
              'reasoning_content': reasoning.isEmpty ? ' ' : m.reasoningContent,
            if (m.toolCalls.isNotEmpty)
              'tool_calls': [
                for (final call in m.toolCalls)
                  {
                    'id': call.id,
                    'type': 'function',
                    'function': {
                      'name': call.name,
                      'arguments': call.argumentsJson,
                    },
                  },
              ],
          };
        case MessageRole.tool:
          return {
            'role': 'tool',
            'tool_call_id': m.toolCallId,
            if (m.toolName != null) 'name': m.toolName,
            'content': m.content,
          };
      }
    }).toList();
  }

  /// OpenAI function-calling tool schema.
  static List<Map<String, dynamic>> convertTools(List<ProviderToolSpec> tools) {
    return [
      for (final tool in tools)
        {
          'type': 'function',
          'function': {
            'name': tool.name,
            'description': tool.description,
            'parameters': tool.parameters,
          },
        },
    ];
  }

  bool _passesReasoning(String modelId) {
    final host = _cleanBaseUrl.toLowerCase();
    final model = modelId.toLowerCase();
    return host.contains('mimo') ||
        host.contains('xiaomi') ||
        host.contains('deepseek') ||
        model.contains('mimo') ||
        model.contains('deepseek');
  }

  @override
  Stream<ChatStreamEvent> streamMessage(ChatRequest request) async* {
    final passReasoning = _passesReasoning(request.model);
    final cacheClaudeOnOpenRouter =
        _isOpenRouter && request.model.toLowerCase().contains('claude');
    final thinkingOn =
        request.params.reasoningEffort == 'low' ||
        request.params.reasoningEffort == 'medium' ||
        request.params.reasoningEffort == 'high';
    final body = <String, dynamic>{
      'model': request.model,
      'messages': convertMessages(
        request.messages,
        passReasoning: passReasoning,
        cacheSystemPrompt: cacheClaudeOnOpenRouter,
      ),
      'stream': true,
      if (!(passReasoning && thinkingOn)) ...{
        'temperature': request.params.temperature,
        'top_p': request.params.topP,
      },
      'max_tokens': request.params.maxTokens,
      if (thinkingOn) 'reasoning_effort': request.params.reasoningEffort,
      // Local llama-server / LM Studio: switch Gemma/Qwen3 "thinking" off for
      // normal coding turns (2-4x faster replies, no hidden reasoning tokens).
      if (!thinkingOn && _isLocalServer)
        'chat_template_kwargs': {'enable_thinking': false},
      if (type == ProviderType.openai ||
          type == ProviderType.openrouter ||
          type == ProviderType.groq ||
          type == ProviderType.nvidia ||
          _isLocalServer ||
          _isOpenRouter) ...{
        'stream_options': {'include_usage': true},
      },
      if (_isOpenRouter) 'usage': {'include': true},
      if (type.supportsPenalties) ...{
        'frequency_penalty': request.params.frequencyPenalty,
        'presence_penalty': request.params.presencePenalty,
      },
      if (request.tools.isNotEmpty) ...{
        'tools': convertTools(request.tools),
        'tool_choice': 'auto',
      },
    };

    Response<ResponseBody>? response;
    const maxAttempts = 3;
    var strippedThinking = false;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      try {
        response = await _dio.post<ResponseBody>(
          _chatCompletionsUrl,
          data: jsonEncode(body),
          options: Options(
            headers: _headers,
            responseType: ResponseType.stream,
          ),
          cancelToken: request.cancelToken,
        );
        break;
      } on DioException catch (e) {
        if (e.type == DioExceptionType.cancel) {
          yield const StreamDoneEvent();
          return;
        }
        final status = e.response?.statusCode;
        final msg = await readDioErrorMessage(e);
        final lower = msg.toLowerCase();
        final paramIncorrect =
            status == 400 &&
            (lower.contains('param') || lower.contains('parameter'));
        if (paramIncorrect && !strippedThinking) {
          strippedThinking = true;
          const optionalParams = [
            'reasoning_effort',
            'chat_template_kwargs',
            'temperature',
            'top_p',
            'frequency_penalty',
            'presence_penalty',
            'stream_options',
            'usage',
          ];
          var removedAny = false;
          for (final param in optionalParams) {
            if (lower.contains(param) && body.containsKey(param)) {
              body.remove(param);
              removedAny = true;
            }
          }
          if (!removedAny) {
            for (final param in optionalParams) {
              body.remove(param);
            }
          }
          final messages = body['messages'];
          if (messages is List) {
            for (final raw in messages) {
              if (raw is! Map) continue;
              if (raw['role'] == 'assistant') {
                if (raw['content'] == null) raw['content'] = '';
                final rc = raw['reasoning_content'];
                if (rc is String && rc.trim().isEmpty) {
                  raw.remove('reasoning_content');
                }
              }
            }
          }
          continue;
        }
        final isSafetyScreening =
            lower.contains('safety screening') ||
            lower.contains('content safety');
        final isRetryable =
            !isSafetyScreening &&
            (status == 429 ||
                status == 502 ||
                status == 503 ||
                status == 504 ||
                e.type == DioExceptionType.connectionTimeout ||
                e.type == DioExceptionType.receiveTimeout ||
                e.type == DioExceptionType.connectionError);
        if (isRetryable && attempt + 1 < maxAttempts) {
          final retryAfter = int.tryParse(
            e.response?.headers.value('retry-after') ?? '',
          );
          final delaySeconds =
              retryAfter != null && retryAfter > 0 && retryAfter <= 15
              ? retryAfter
              : (1 << attempt) * 2;
          await Future<void>.delayed(Duration(seconds: delaySeconds));
          if (request.cancelToken?.isCancelled ?? false) {
            yield const StreamDoneEvent();
            return;
          }
          continue;
        }
        yield StreamErrorEvent(msg);
        return;
      }
    }

    final body1 = response?.data;
    if (body1 == null) {
      yield const StreamErrorEvent('Empty response body');
      return;
    }

    // Accumulate streamed tool-call fragments keyed by their `index`.
    final toolBuilders = <int, ToolCallFragmentBuilder>{};
    String? finishReason;
    final thinkSplitter = ThinkTagSplitter();

    UsageInfo? timingsUsage;
    var sawUsage = false;
    await for (final json in parseSseJsonStream(body1.stream)) {
      final usage = json['usage'];
      final timings = json['timings'];
      if (usage is Map) sawUsage = true;
      if (timings is Map) {
        // llama.cpp reports token counts in `timings`; used as a fallback when
        // the server sends no OpenAI-style `usage` block.
        final promptN = (timings['prompt_n'] as num?)?.toInt() ?? 0;
        final cacheN = (timings['cache_n'] as num?)?.toInt() ?? 0;
        final predN = (timings['predicted_n'] as num?)?.toInt() ?? 0;
        if (promptN + cacheN + predN > 0) {
          timingsUsage = UsageInfo(
            promptTokens: promptN + cacheN,
            completionTokens: predN,
            cachedTokens: cacheN,
          );
        }
      }
      if (usage is Map<String, dynamic>) {
        final compDetails = usage['completion_tokens_details'];
        final promptDetails = usage['prompt_tokens_details'];
        final cached = promptDetails is Map
            ? (promptDetails['cached_tokens'] as num?)?.toInt()
            : (usage['prompt_cache_hit_tokens'] as num?)?.toInt();
        final cost = (usage['cost'] as num?)?.toDouble();
        yield UsageEvent(
          UsageInfo(
            promptTokens: (usage['prompt_tokens'] as num?)?.toInt(),
            completionTokens: (usage['completion_tokens'] as num?)?.toInt(),
            reasoningTokens: compDetails is Map
                ? (compDetails['reasoning_tokens'] as num?)?.toInt()
                : null,
            cachedTokens: cached,
            costUsd: cost,
          ),
        );
      }

      final choices = json['choices'];
      if (choices is! List || choices.isEmpty) continue;
      final choice = choices.first as Map<String, dynamic>;
      finishReason = choice['finish_reason'] as String? ?? finishReason;

      final delta = choice['delta'] as Map<String, dynamic>?;
      final message = choice['message'] is Map
          ? Map<String, dynamic>.from(choice['message'] as Map)
          : null;
      // Streaming chunks use `delta`. Non-streaming and some local servers
      // put the finished tool call on `message` and omit `delta`.
      if (delta == null && message == null) continue;
      final payload = delta ?? message!;

      // DeepSeek / vLLM / llama.cpp use `reasoning_content`; OpenRouter and
      // recent Ollama use `reasoning`.
      final reasoning = payload['reasoning_content'] ?? payload['reasoning'];
      if (reasoning is String && reasoning.isNotEmpty) {
        yield ReasoningDeltaEvent(reasoning);
      }

      final content = payload['content'];
      if (content is String && content.isNotEmpty) {
        // Some models inline their reasoning as <think>…</think> in the content.
        final parts = thinkSplitter.feed(content);
        if (parts.reasoning.isNotEmpty)
          yield ReasoningDeltaEvent(parts.reasoning);
        if (parts.text.isNotEmpty) yield TextDeltaEvent(parts.text);
      }

      void absorbToolCalls(Object? rawCalls) {
        if (rawCalls is! List) return;
        for (final raw in rawCalls) {
          if (raw is! Map) continue;
          final call = Map<String, dynamic>.from(raw);
          final index = (call['index'] as num?)?.toInt() ?? toolBuilders.length;
          final builder = toolBuilders.putIfAbsent(
            index,
            ToolCallFragmentBuilder.new,
          );
          builder.absorb(call);
        }
      }

      absorbToolCalls(payload['tool_calls']);
      if (message != null && !identical(payload, message)) {
        absorbToolCalls(message['tool_calls']);
      }
    }

    final tail = thinkSplitter.flush();
    if (!sawUsage && timingsUsage != null) yield UsageEvent(timingsUsage);
    if (tail.reasoning.isNotEmpty) yield ReasoningDeltaEvent(tail.reasoning);
    if (tail.text.isNotEmpty) yield TextDeltaEvent(tail.text);

    if (toolBuilders.isNotEmpty || finishReason == 'tool_calls') {
      final calls = toolBuilders.entries
          .map((e) => e.value.build(e.key))
          .whereType<ToolCallInfo>()
          .toList();
      if (calls.isNotEmpty) yield ToolCallsEvent(calls);
    }
    yield StreamDoneEvent(finishReason);
  }

  @override
  Future<List<String>> listModels() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        _modelsUrl,
        options: Options(headers: _headers),
      );
      final data = response.data?['data'];
      if (data is List) {
        final models =
            data
                .whereType<Map<String, dynamic>>()
                .map((m) => m['id'])
                .whereType<String>()
                .toList()
              ..sort();
        if (models.isNotEmpty) return models;
      }
      return type.suggestedModels;
    } on DioException catch (e) {
      throw Exception(await readDioErrorMessage(e));
    }
  }
}

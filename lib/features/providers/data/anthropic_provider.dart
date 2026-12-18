import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/models/chat_models.dart';
import '../../../core/services/runtime/resilient_http.dart';
import '../domain/ai_provider.dart';
import '../domain/provider_types.dart';
import 'sse_parser.dart';

/// Anthropic Messages API client (SSE streaming, tool_use blocks).
class AnthropicProvider implements AIProvider {
  AnthropicProvider({
    required this.configId,
    required this.baseUrl,
    this.apiKey,
    Dio? dio,
  }) : _dio = dio ??
            createResilientDio(options: BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(minutes: 30),
            ));

  static const _apiVersion = '2023-06-01';

  @override
  final String configId;
  final String baseUrl;
  final String? apiKey;
  final Dio _dio;

  @override
  String get displayName => ProviderType.anthropic.displayName;

  @override
  bool get supportsTools => true;

  @override
  bool get supportsVision => true;

  Map<String, String> get _headers {
    final headers = <String, String>{
      'anthropic-version': _apiVersion,
      'Content-Type': 'application/json',
    };
    final key = apiKey;
    if (key != null && key.isNotEmpty) headers['x-api-key'] = key;
    return headers;
  }

  @override
  Stream<ChatStreamEvent> streamMessage(ChatRequest request) async* {
    final (system, messages) =
        convertMessages(request.messages, request.params.systemPrompt);
    final effort = request.params.reasoningEffort;
    final budget = switch (effort) {
      'low' => 1024,
      'medium' => 4096,
      'high' => 16000,
      _ => null,
    };
    final maxTokens = budget != null && request.params.maxTokens <= budget
        ? budget + 1024
        : request.params.maxTokens;
    final body = <String, dynamic>{
      'model': request.model,
      'messages': messages,
      if (system != null && system.isNotEmpty)
        'system': [
          {
            'type': 'text',
            'text': system,
            'cache_control': {'type': 'ephemeral'},
          },
        ],
      'max_tokens': maxTokens,
      'temperature': budget != null ? 1 : request.params.temperature,
      if (budget == null) 'top_p': request.params.topP,
      'stream': true,
      if (budget != null)
        'thinking': {'type': 'enabled', 'budget_tokens': budget},
      if (request.tools.isNotEmpty)
        'tools': convertTools(request.tools, enableCache: true),
    };

    final Response<ResponseBody> response;
    try {
      response = await _dio.post<ResponseBody>(
        '$baseUrl/v1/messages',
        data: jsonEncode(body),
        options: Options(
          headers: _headers,
          responseType: ResponseType.stream,
        ),
        cancelToken: request.cancelToken,
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        yield const StreamDoneEvent();
        return;
      }
      yield StreamErrorEvent(dioErrorMessage(e));
      return;
    }

    final body1 = response.data;
    if (body1 == null) {
      yield const StreamErrorEvent('Empty response body');
      return;
    }

    // Anthropic streams content blocks; tool_use blocks accumulate JSON input.
    final toolBuilders = <int, _AnthropicToolBlock>{};
    int? inputTokens;
    int? cachedTokens;
    int? outputTokens;

    await for (final json in parseSseJsonStream(body1.stream)) {
      final type = json['type'] as String?;
      switch (type) {
        case 'message_start':
          final usage =
              (json['message'] as Map<String, dynamic>?)?['usage'];
          if (usage is Map<String, dynamic>) {
            final baseIn = (usage['input_tokens'] as num?)?.toInt() ?? 0;
            final cacheRead =
                (usage['cache_read_input_tokens'] as num?)?.toInt() ?? 0;
            final cacheCreate =
                (usage['cache_creation_input_tokens'] as num?)?.toInt() ?? 0;
            final totalIn = baseIn + cacheRead + cacheCreate;
            if (totalIn > 0) inputTokens = totalIn;
            if (cacheRead > 0) cachedTokens = cacheRead;
          }
        case 'content_block_start':
          final block = json['content_block'] as Map<String, dynamic>?;
          if (block?['type'] == 'tool_use') {
            final index = (json['index'] as num?)?.toInt() ?? 0;
            toolBuilders[index] = _AnthropicToolBlock(
              id: block!['id'] as String? ?? 'toolu_$index',
              name: block['name'] as String? ?? '',
            );
          }
        case 'content_block_delta':
          final delta = json['delta'] as Map<String, dynamic>?;
          if (delta == null) break;
          if (delta['type'] == 'text_delta') {
            final text = delta['text'] as String?;
            if (text != null && text.isNotEmpty) {
              yield TextDeltaEvent(text);
            }
          } else if (delta['type'] == 'thinking_delta') {
            final thinking = delta['thinking'] as String?;
            if (thinking != null && thinking.isNotEmpty) {
              yield ReasoningDeltaEvent(thinking);
            }
          } else if (delta['type'] == 'input_json_delta') {
            final index = (json['index'] as num?)?.toInt() ?? 0;
            final partial = delta['partial_json'] as String?;
            if (partial != null) {
              toolBuilders[index]?.jsonInput.write(partial);
            }
          }
        case 'message_delta':
          final usage = json['usage'] as Map<String, dynamic>?;
          if (usage != null) {
            outputTokens = (usage['output_tokens'] as num?)?.toInt();
          }
        case 'message_stop':
          break;
      }
    }

    if (inputTokens != null || outputTokens != null) {
      yield UsageEvent(UsageInfo(
        promptTokens: inputTokens,
        completionTokens: outputTokens,
        cachedTokens: cachedTokens,
      ));
    }

    if (toolBuilders.isNotEmpty) {
      final calls = toolBuilders.entries
          .where((e) => e.value.name.isNotEmpty)
          .map((e) => ToolCallInfo(
                id: e.value.id,
                name: e.value.name,
                argumentsJson: e.value.jsonInput.isEmpty
                    ? '{}'
                    : e.value.jsonInput.toString(),
              ))
          .toList();
      if (calls.isNotEmpty) yield ToolCallsEvent(calls);
    }
    yield const StreamDoneEvent();
  }

  /// Anthropic requires `system` as a top-level string; returns the system
  /// prompt and the converted non-system messages separately.
  /// Deduplicates [extraSystemPrompt] if an identical system message is
  /// already present in [messages] to avoid sending the system prompt twice.
  static (String?, List<Map<String, dynamic>>) convertMessages(
    List<ChatMessage> messages,
    String? extraSystemPrompt,
  ) {
    final seenSystem = <String>{};
    final systemParts = <String>[];
    void addSystem(String? raw) {
      if (raw == null) return;
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return;
      if (seenSystem.add(trimmed)) systemParts.add(raw);
    }

    addSystem(extraSystemPrompt);
    final out = <Map<String, dynamic>>[];

    void appendUserBlocks(List<Map<String, dynamic>> blocks) {
      if (blocks.isEmpty) return;
      if (out.isNotEmpty && out.last['role'] == 'user') {
        final existing = out.last['content'];
        if (existing is List) {
          existing.addAll(blocks);
          return;
        }
        if (existing is String) {
          out.last['content'] = [
            if (existing.isNotEmpty) {'type': 'text', 'text': existing},
            ...blocks,
          ];
          return;
        }
      }
      out.add({'role': 'user', 'content': blocks});
    }

    // Only hoist leading system messages (before the first non-system turn)
    // so mid-conversation system nudges/summaries never mutate the cached
    // top-level `system` prompt prefix.
    var sawNonSystem = false;
    for (final m in messages) {
      if (m.role == MessageRole.system && !sawNonSystem) {
        addSystem(m.content);
        continue;
      }
      sawNonSystem = true;
      switch (m.role) {
        case MessageRole.system:
          // Mid-conversation system note rides inside a user turn to keep
          // the top-level cached system prompt byte-identical.
          if (m.content.trim().isNotEmpty) {
            appendUserBlocks([
              {'type': 'text', 'text': m.content},
            ]);
          }
        case MessageRole.user:
          final blocks = <Map<String, dynamic>>[
            for (final dataUrl in m.imageDataUrls)
              if (_dataUrlToAnthropicImageBlock(dataUrl) case final img?) img,
            if (m.content.isNotEmpty) {'type': 'text', 'text': m.content},
          ];
          if (blocks.isEmpty) {
            blocks.add({'type': 'text', 'text': ''});
          }
          appendUserBlocks(blocks);
        case MessageRole.assistant:
          final blocks = <Map<String, dynamic>>[
            if (m.content.isNotEmpty) {'type': 'text', 'text': m.content},
            for (final call in m.toolCalls)
              {
                'type': 'tool_use',
                'id': call.id,
                'name': call.name,
                'input': _tryDecodeJson(call.argumentsJson),
              },
          ];
          if (blocks.isEmpty) {
            blocks.add({'type': 'text', 'text': ''});
          }
          if (out.isNotEmpty && out.last['role'] == 'assistant') {
            final existing = out.last['content'];
            if (existing is List) {
              existing.addAll(blocks);
              break;
            }
          }
          out.add({'role': 'assistant', 'content': blocks});
        case MessageRole.tool:
          // Anthropic requires all tool_result blocks for a parallel assistant
          // tool_use turn to be coalesced into ONE user turn.
          appendUserBlocks([
            {
              'type': 'tool_result',
              'tool_use_id': m.toolCallId,
              'content': m.content,
            },
          ]);
      }
    }
    return (systemParts.isEmpty ? null : systemParts.join('\n\n'), out);
  }

  static Map<String, dynamic>? _dataUrlToAnthropicImageBlock(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('data:')) {
      final comma = trimmed.indexOf(',');
      if (comma <= 5) return null;
      final meta = trimmed.substring(5, comma);
      final semi = meta.indexOf(';');
      final mediaType = semi > 0 ? meta.substring(0, semi) : meta;
      final data = trimmed.substring(comma + 1);
      if (data.isEmpty) return null;
      return {
        'type': 'image',
        'source': {
          'type': 'base64',
          'media_type': mediaType.isEmpty ? 'image/png' : mediaType,
          'data': data,
        },
      };
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return {
        'type': 'image',
        'source': {'type': 'url', 'url': trimmed},
      };
    }
    return null;
  }

  static Object _tryDecodeJson(String json) {
    try {
      return jsonDecode(json);
    } on FormatException {
      return <String, dynamic>{};
    }
  }

  static List<Map<String, dynamic>> convertTools(
    List<ProviderToolSpec> tools, {
    bool enableCache = false,
  }) {
    final converted = [
      for (final tool in tools)
        <String, dynamic>{
          'name': tool.name,
          'description': tool.description,
          'input_schema': tool.parameters,
        },
    ];
    if (enableCache && converted.isNotEmpty) {
      converted.last['cache_control'] = const {'type': 'ephemeral'};
    }
    return converted;
  }

  @override
  Future<List<String>> listModels() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$baseUrl/v1/models',
        options: Options(headers: _headers),
      );
      final data = response.data?['data'];
      if (data is List) {
        final models = data
            .whereType<Map<String, dynamic>>()
            .map((m) => m['id'])
            .whereType<String>()
            .toList();
        if (models.isNotEmpty) return models;
      }
      return ProviderType.anthropic.suggestedModels;
    } on DioException catch (e) {
      throw Exception(dioErrorMessage(e));
    }
  }
}

class _AnthropicToolBlock {
  _AnthropicToolBlock({required this.id, required this.name});

  final String id;
  final String name;
  final StringBuffer jsonInput = StringBuffer();
}


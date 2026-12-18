import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/models/chat_models.dart';
import '../../../core/services/runtime/resilient_http.dart';
import '../domain/ai_provider.dart';
import 'sse_parser.dart';

/// OpenAI Responses API (`POST /v1/responses`).
///
/// Chat-completions messages are translated into `input` items so Claude-style
/// tool loops keep working against gateways that only speak Responses.
class OpenAiResponsesProvider implements AIProvider {
  OpenAiResponsesProvider({
    required this.configId,
    required this.baseUrl,
    this.apiKey,
    Dio? dio,
  }) : _dio = dio ??
            createResilientDio(options: BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(minutes: 30),
            ));

  @override
  final String configId;
  final String baseUrl;
  final String? apiKey;
  final Dio _dio;

  @override
  String get displayName => 'Responses API';

  @override
  bool get supportsTools => true;

  @override
  bool get supportsVision => true;

  String get _root {
    var clean = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (clean.endsWith('/responses')) {
      clean = clean.substring(0, clean.length - '/responses'.length);
    }
    return clean;
  }

  String get _responsesUrl => '$_root/responses';

  String get _modelsUrl => '$_root/models';

  Map<String, String> get _headers => {
        if (apiKey != null && apiKey!.trim().isNotEmpty)
          'Authorization': 'Bearer ${apiKey!.trim()}',
        'Content-Type': 'application/json',
      };

  static Map<String, dynamic> _requestBody(ChatRequest request) {
    final instructions = StringBuffer();
    final input = <Map<String, dynamic>>[];
    for (final message in request.messages) {
      switch (message.role) {
        case MessageRole.system:
          if (message.content.isNotEmpty) {
            if (instructions.isNotEmpty) instructions.writeln();
            instructions.write(message.content);
          }
        case MessageRole.tool:
          input.add({
            'type': 'function_call_output',
            'call_id': message.toolCallId ?? '',
            'output': message.content,
          });
        case MessageRole.user:
          input.add({
            'role': 'user',
            'content': message.imageDataUrls.isEmpty
                ? message.content
                : [
                    {'type': 'input_text', 'text': message.content},
                    for (final url in message.imageDataUrls)
                      {'type': 'input_image', 'image_url': url},
                  ],
          });
        case MessageRole.assistant:
          if (message.content.isNotEmpty) {
            input.add({
              'role': 'assistant',
              'content': [
                {'type': 'output_text', 'text': message.content},
              ],
            });
          }
          for (final call in message.toolCalls) {
            input.add({
              'type': 'function_call',
              'call_id': call.id,
              'name': call.name,
              'arguments': call.argumentsJson,
            });
          }
      }
    }

    return {
      'model': request.model,
      'stream': true,
      'input': input,
      if (instructions.isNotEmpty) 'instructions': instructions.toString(),
      'temperature': request.params.temperature,
      'top_p': request.params.topP,
      'max_output_tokens': request.params.maxTokens,
      if (request.params.reasoningEffort == 'low' ||
          request.params.reasoningEffort == 'medium' ||
          request.params.reasoningEffort == 'high')
        'reasoning': {'effort': request.params.reasoningEffort},
      if (request.params.reasoningEffort == 'off')
        'reasoning': {'effort': 'none'},
      if (request.tools.isNotEmpty)
        'tools': [
          for (final tool in request.tools)
            {
              'type': 'function',
              'name': tool.name,
              'description': tool.description,
              'parameters': tool.parameters,
            },
        ],
    };
  }

  @override
  Stream<ChatStreamEvent> streamMessage(ChatRequest request) async* {
    Response<ResponseBody>? response;
    try {
      response = await _dio.post<ResponseBody>(
        _responsesUrl,
        data: jsonEncode(_requestBody(request)),
        options: Options(headers: _headers, responseType: ResponseType.stream),
        cancelToken: request.cancelToken,
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        yield const StreamDoneEvent();
        return;
      }
      yield StreamErrorEvent(await readDioErrorMessage(e));
      return;
    }

    final body = response.data;
    if (body == null) {
      yield const StreamErrorEvent('Empty response body');
      return;
    }

    final orderedCalls = <_Fn>[];
    final callsById = <String, _Fn>{};

    _Fn ensureCall({
      required String itemId,
      required String callId,
      required String name,
    }) {
      var fn = (itemId.isNotEmpty ? callsById[itemId] : null) ??
          (callId.isNotEmpty ? callsById[callId] : null);
      if (fn == null) {
        final effectiveId = callId.isNotEmpty ? callId : itemId;
        fn = _Fn(effectiveId, name);
        orderedCalls.add(fn);
      } else {
        if (fn.id.isEmpty && callId.isNotEmpty) fn.id = callId;
        if (fn.name.isEmpty && name.isNotEmpty) fn.name = name;
      }
      if (itemId.isNotEmpty) callsById[itemId] = fn;
      if (callId.isNotEmpty) callsById[callId] = fn;
      return fn;
    }

    await for (final json in parseSseJsonStream(body.stream)) {
      final type = json['type']?.toString() ?? '';
      if (type == 'response.output_text.delta' || type == 'response.refusal.delta') {
        final delta = json['delta']?.toString() ?? '';
        if (delta.isNotEmpty) yield TextDeltaEvent(delta);
      } else if (type == 'response.reasoning_text.delta' ||
          type == 'response.reasoning_summary_text.delta') {
        final delta = json['delta']?.toString() ?? '';
        if (delta.isNotEmpty) yield ReasoningDeltaEvent(delta);
      } else if (type == 'response.output_item.added') {
        final item = json['item'];
        if (item is Map && item['type'] == 'function_call') {
          final itemId = (item['id'] ?? '').toString();
          final callId = (item['call_id'] ?? itemId).toString();
          final fn = ensureCall(
            itemId: itemId,
            callId: callId,
            name: (item['name'] ?? '').toString(),
          );
          final initialArgs = item['arguments']?.toString();
          if (initialArgs != null && initialArgs.isNotEmpty && fn.args.isEmpty) {
            fn.args.write(initialArgs);
          }
        }
      } else if (type == 'response.output_item.done') {
        final item = json['item'];
        if (item is Map && item['type'] == 'function_call') {
          final itemId = (item['id'] ?? '').toString();
          final callId = (item['call_id'] ?? itemId).toString();
          final fn = ensureCall(
            itemId: itemId,
            callId: callId,
            name: (item['name'] ?? '').toString(),
          );
          final fullArgs = item['arguments']?.toString();
          if (fullArgs != null && fullArgs.isNotEmpty) {
            fn.args
              ..clear()
              ..write(fullArgs);
          }
        }
      } else if (type == 'response.function_call_arguments.delta') {
        final id = (json['item_id'] ?? json['call_id'] ?? '').toString();
        final delta = json['delta']?.toString() ?? '';
        final fn = callsById[id];
        if (fn != null) fn.args.write(delta);
      } else if (type == 'response.function_call_arguments.done') {
        final id = (json['item_id'] ?? json['call_id'] ?? '').toString();
        final fn = callsById[id];
        final full = json['arguments']?.toString();
        if (fn != null && full != null && full.isNotEmpty) {
          fn.args
            ..clear()
            ..write(full);
        }
      } else if (type == 'response.completed') {
        final resp = json['response'];
        final usage = resp is Map ? resp['usage'] : json['usage'];
        if (usage is Map) {
          final inDetails = usage['input_tokens_details'];
          final outDetails = usage['output_tokens_details'];
          yield UsageEvent(
            UsageInfo(
              promptTokens: (usage['input_tokens'] as num?)?.toInt(),
              completionTokens: (usage['output_tokens'] as num?)?.toInt(),
              cachedTokens: inDetails is Map
                  ? (inDetails['cached_tokens'] as num?)?.toInt()
                  : null,
              reasoningTokens: outDetails is Map
                  ? (outDetails['reasoning_tokens'] as num?)?.toInt()
                  : null,
            ),
          );
        }
      } else if (type == 'response.incomplete' || type == 'response.failed') {
        final resp = json['response'];
        final usage = resp is Map ? resp['usage'] : json['usage'];
        if (usage is Map) {
          final inDetails = usage['input_tokens_details'];
          final outDetails = usage['output_tokens_details'];
          yield UsageEvent(
            UsageInfo(
              promptTokens: (usage['input_tokens'] as num?)?.toInt(),
              completionTokens: (usage['output_tokens'] as num?)?.toInt(),
              cachedTokens: inDetails is Map
                  ? (inDetails['cached_tokens'] as num?)?.toInt()
                  : null,
              reasoningTokens: outDetails is Map
                  ? (outDetails['reasoning_tokens'] as num?)?.toInt()
                  : null,
            ),
          );
        }
        yield StreamErrorEvent('Responses API: $type');
        return;
      } else if (type == 'error') {
        final message = json['message']?.toString() ??
            (json['error'] is Map ? json['error']['message']?.toString() : null) ??
            'Responses API error';
        yield StreamErrorEvent(message);
        return;
      }
    }

    if (orderedCalls.isNotEmpty) {
      yield ToolCallsEvent([
        for (final fn in orderedCalls)
          if (fn.name.isNotEmpty)
            ToolCallInfo(
              id: fn.id.isEmpty ? fn.name : fn.id,
              name: fn.name,
              argumentsJson: fn.args.isEmpty ? '{}' : fn.args.toString(),
            ),
      ]);
    }
    yield const StreamDoneEvent();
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
        return data
            .whereType<Map>()
            .map((m) => m['id']?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toList()
          ..sort();
      }
      return const [];
    } on DioException catch (e) {
      throw Exception(await readDioErrorMessage(e));
    }
  }
}

class _Fn {
  _Fn(this.id, this.name);
  String id;
  String name;
  final StringBuffer args = StringBuffer();
}

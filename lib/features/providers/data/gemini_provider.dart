import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/models/chat_models.dart';
import '../../../core/services/runtime/resilient_http.dart';
import '../domain/ai_provider.dart';
import '../domain/provider_types.dart';
import 'sse_parser.dart';

/// Google Gemini client (`streamGenerateContent` over SSE).
class GeminiProvider implements AIProvider {
  GeminiProvider({
    required this.configId,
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
  final String baseUrl;
  final String? apiKey;
  final Dio _dio;

  @override
  String get displayName => ProviderType.gemini.displayName;

  @override
  bool get supportsTools => true;

  @override
  bool get supportsVision => true;

  Map<String, String> get _headers => {
    if (apiKey != null && apiKey!.isNotEmpty) 'x-goog-api-key': apiKey!,
    'Content-Type': 'application/json',
  };

  @override
  Stream<ChatStreamEvent> streamMessage(ChatRequest request) async* {
    final (system, contents) = convertMessages(
      request.messages,
      request.params.systemPrompt,
    );
    final effort = request.params.reasoningEffort;
    final budget = switch (effort) {
      'off' => 0,
      'low' => 1024,
      'medium' => 8192,
      'high' => 24576,
      _ => null,
    };
    final generationConfig = <String, dynamic>{
      'temperature': request.params.temperature,
      'topP': request.params.topP,
      'maxOutputTokens': request.params.maxTokens,
      if (budget != null) 'thinkingConfig': {'thinkingBudget': budget},
    };
    final body = <String, dynamic>{
      'contents': contents,
      if (system != null)
        'systemInstruction': {
          'parts': [
            {'text': system},
          ],
        },
      'generationConfig': generationConfig,
      if (request.tools.isNotEmpty)
        'tools': [
          {'functionDeclarations': convertTools(request.tools)},
        ],
    };

    final Response<ResponseBody> response;
    try {
      response = await _dio.post<ResponseBody>(
        '$baseUrl/v1beta/models/${request.model}:streamGenerateContent?alt=sse',
        data: jsonEncode(body),
        options: Options(headers: _headers, responseType: ResponseType.stream),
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

    final toolCalls = <ToolCallInfo>[];

    await for (final json in parseSseJsonStream(body1.stream)) {
      final usage = json['usageMetadata'] as Map<String, dynamic>?;
      if (usage != null) {
        yield UsageEvent(
          UsageInfo(
            promptTokens: (usage['promptTokenCount'] as num?)?.toInt(),
            completionTokens: (usage['candidatesTokenCount'] as num?)?.toInt(),
            reasoningTokens: (usage['thoughtsTokenCount'] as num?)?.toInt(),
            cachedTokens: (usage['cachedContentTokenCount'] as num?)?.toInt(),
          ),
        );
      }

      final candidates = json['candidates'];
      if (candidates is! List || candidates.isEmpty) continue;
      final content = (candidates.first as Map<String, dynamic>)['content'];
      final parts = (content as Map<String, dynamic>?)?['parts'];
      if (parts is! List) continue;

      for (final raw in parts) {
        final part = raw as Map<String, dynamic>;
        final isThought = part['thought'] == true;
        final text = part['text'];
        if (text is String && text.isNotEmpty) {
          if (isThought) {
            yield ReasoningDeltaEvent(text);
          } else {
            yield TextDeltaEvent(text);
          }
        }
        final fnCall = part['functionCall'] as Map<String, dynamic>?;
        if (fnCall != null) {
          final thoughtSig = part['thoughtSignature'] as String?;
          toolCalls.add(
            ToolCallInfo(
              id: 'gemini_${toolCalls.length}_${fnCall['name']}',
              name: fnCall['name'] as String? ?? '',
              argumentsJson: jsonEncode(fnCall['args'] ?? const {}),
              thoughtSignature: thoughtSig,
            ),
          );
        }
      }
    }

    if (toolCalls.isNotEmpty) yield ToolCallsEvent(toolCalls);
    yield const StreamDoneEvent();
  }

  /// Gemini roles are `user`/`model`; tool results ride in a user turn as
  /// `functionResponse` parts. Deduplicates [extraSystemPrompt] against
  /// system messages already present in [messages].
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

    void appendTurnParts(String role, List<Map<String, dynamic>> newParts) {
      if (newParts.isEmpty) return;
      if (out.isNotEmpty && out.last['role'] == role) {
        final existing = out.last['parts'];
        if (existing is List) {
          existing.addAll(newParts);
          return;
        }
      }
      out.add({'role': role, 'parts': newParts});
    }

    // Only hoist leading system messages to systemInstruction so mid-turn
    // context summaries/nudges do not mutate the cached system prefix.
    var sawNonSystem = false;
    for (final m in messages) {
      if (m.role == MessageRole.system && !sawNonSystem) {
        addSystem(m.content);
        continue;
      }
      sawNonSystem = true;
      switch (m.role) {
        case MessageRole.system:
          if (m.content.trim().isNotEmpty) {
            appendTurnParts('user', [
              {'text': m.content},
            ]);
          }
        case MessageRole.user:
          final parts = <Map<String, dynamic>>[
            for (final url in m.imageDataUrls)
              if (_dataUrlToGeminiPart(url) case final img?) img,
            if (m.content.isNotEmpty) {'text': m.content},
          ];
          if (parts.isEmpty) {
            parts.add({'text': ''});
          }
          appendTurnParts('user', parts);
        case MessageRole.assistant:
          final parts = <Map<String, dynamic>>[
            if (m.content.isNotEmpty) {'text': m.content},
            for (final call in m.toolCalls)
              {
                'functionCall': {
                  'name': call.name,
                  'args': _tryDecodeJson(call.argumentsJson),
                },
                if (call.thoughtSignature != null &&
                    call.thoughtSignature!.isNotEmpty)
                  'thoughtSignature': call.thoughtSignature,
              },
          ];
          if (parts.isEmpty) {
            parts.add({'text': ''});
          }
          appendTurnParts('model', parts);
        case MessageRole.tool:
          // Coalesce parallel functionResponse parts into ONE user turn.
          appendTurnParts('user', [
            {
              'functionResponse': {
                'name': m.toolName ?? '',
                'response': {'result': m.content},
              },
            },
          ]);
      }
    }
    return (systemParts.isEmpty ? null : systemParts.join('\n\n'), out);
  }

  static Map<String, dynamic>? _dataUrlToGeminiPart(String url) {
    final trimmed = url.trim();
    if (!trimmed.startsWith('data:')) return null;
    final comma = trimmed.indexOf(',');
    if (comma <= 5) return null;
    final meta = trimmed.substring(5, comma);
    final semi = meta.indexOf(';');
    final mimeType = semi > 0 ? meta.substring(0, semi) : meta;
    final data = trimmed.substring(comma + 1);
    if (data.isEmpty) return null;
    return {
      'inlineData': {
        'mimeType': mimeType.isEmpty ? 'image/png' : mimeType,
        'data': data,
      },
    };
  }

  static Object _tryDecodeJson(String json) {
    try {
      return jsonDecode(json);
    } on FormatException {
      return <String, dynamic>{};
    }
  }

  static List<Map<String, dynamic>> convertTools(List<ProviderToolSpec> tools) {
    return [
      for (final tool in tools)
        {
          'name': tool.name,
          'description': tool.description,
          'parameters': tool.parameters,
        },
    ];
  }

  @override
  Future<List<String>> listModels() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$baseUrl/v1beta/models',
        options: Options(headers: _headers),
      );
      final data = response.data?['models'];
      if (data is List) {
        final models = data
            .whereType<Map<String, dynamic>>()
            .map(
              (m) => (m['name'] as String? ?? '').replaceFirst('models/', ''),
            )
            .where((m) => m.isNotEmpty)
            .toList();
        if (models.isNotEmpty) return models;
      }
      return ProviderType.gemini.suggestedModels;
    } on DioException catch (e) {
      throw Exception(dioErrorMessage(e));
    }
  }
}

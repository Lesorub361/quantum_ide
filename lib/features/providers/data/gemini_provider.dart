import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/models/chat_models.dart';
import '../../../core/services/runtime/resilient_http.dart';
import '../domain/ai_provider.dart';
import '../domain/provider_types.dart';
import 'gemini_quota_service.dart';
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

  static String normalizeModelId(String raw) =>
      raw.trim().replaceFirst(RegExp(r'^models/'), '');

  String get _cleanBaseUrl {
    var clean = baseUrl.trim();
    final modelsAt = clean.indexOf('/models/');
    if (modelsAt > 0) clean = clean.substring(0, modelsAt);
    clean = clean
        .replaceAll(RegExp(r'/v1beta/?$'), '')
        .replaceAll(RegExp(r'/+$'), '');
    return clean.isEmpty ? 'https://generativelanguage.googleapis.com' : clean;
  }

  Map<String, String> get _headers => {
    if (apiKey != null && apiKey!.trim().isNotEmpty)
      'x-goog-api-key': apiKey!.trim(),
    'Content-Type': 'application/json',
  };

  /// Returns a model-safe `thinkingConfig`, or `null` when thinking is unsupported
  /// or explicitly disabled on models (e.g. `gemini-2.5-pro`) that reject budget `0`.
  static Map<String, dynamic>? thinkingConfigFor(
    String rawModelId,
    String? effort,
  ) {
    final model = normalizeModelId(rawModelId).toLowerCase();
    if (effort == null || effort.isEmpty || effort == 'auto') return null;
    if (model.startsWith('gemma') ||
        model.contains('gemini-1.5') ||
        model.contains('gemini-2.0')) {
      return null;
    }
    final isFlash25 = model.contains('gemini-2.5-flash');
    final isProOrV3 =
        model.contains('gemini-2.5-pro') || model.contains('gemini-3');
    if (!isFlash25 && !isProOrV3 && !model.contains('thinking')) {
      return null;
    }
    return switch (effort) {
      'off' => isFlash25 ? {'thinkingBudget': 0} : null,
      'low' => {'thinkingBudget': 1024},
      'medium' => {'thinkingBudget': 8192},
      'high' => {'thinkingBudget': 24576},
      _ => null,
    };
  }

  /// Strips JSON Schema fields unsupported by Gemini API (`$schema`,
  /// `additionalProperties`, `default`, etc.) and returns `null` for empty
  /// object schemas so zero-arg tools omit `parameters` entirely.
  static Map<String, dynamic>? sanitizeSchemaForGemini(
    Map<String, dynamic>? schema,
  ) {
    if (schema == null || schema.isEmpty) return null;
    final cleaned = _sanitizeSchemaNode(schema);
    if (cleaned == null) return null;
    if (cleaned['type'] == 'object') {
      final props = cleaned['properties'];
      if (props is! Map || props.isEmpty) return null;
    }
    return cleaned;
  }

  static const _forbiddenSchemaKeys = <String>{
    r'$schema',
    r'$defs',
    r'$id',
    r'$ref',
    'definitions',
    'additionalProperties',
    'default',
    'examples',
    'title',
    'const',
    'exclusiveMinimum',
    'exclusiveMaximum',
    'minLength',
    'maxLength',
    'pattern',
    'propertyNames',
    'if',
    'then',
    'else',
  };

  static Map<String, dynamic>? _sanitizeSchemaNode(Map<String, dynamic> node) {
    for (final unionKey in const ['anyOf', 'oneOf']) {
      final options = node[unionKey];
      if (options is List && options.isNotEmpty) {
        Map<String, dynamic>? chosen;
        var hasNull = false;
        for (final opt in options) {
          if (opt is Map) {
            final map = Map<String, dynamic>.from(opt);
            if (map['type'] == 'null') {
              hasNull = true;
            } else {
              chosen ??= map;
            }
          }
        }
        if (chosen != null) {
          final merged = _sanitizeSchemaNode(chosen);
          if (merged != null && hasNull) merged['nullable'] = true;
          return merged;
        }
      }
    }

    final out = <String, dynamic>{};
    for (final entry in node.entries) {
      final key = entry.key;
      final value = entry.value;
      if (_forbiddenSchemaKeys.contains(key)) continue;
      if (key == 'type') {
        if (value is List) {
          final nonNull = value
              .map((e) => e.toString())
              .where((t) => t != 'null')
              .toList();
          if (nonNull.isNotEmpty) {
            out['type'] = nonNull.first;
            if (value.contains('null')) out['nullable'] = true;
          }
        } else if (value is String && value != 'null') {
          out['type'] = value;
        }
        continue;
      }
      if (key == 'properties' && value is Map) {
        final props = <String, dynamic>{};
        for (final p in value.entries) {
          if (p.value is Map) {
            final sub = _sanitizeSchemaNode(
              Map<String, dynamic>.from(p.value as Map),
            );
            if (sub != null) props[p.key.toString()] = sub;
          }
        }
        if (props.isNotEmpty) out['properties'] = props;
        continue;
      }
      if (key == 'items' && value is Map) {
        final sub = _sanitizeSchemaNode(Map<String, dynamic>.from(value));
        out['items'] = sub ?? {'type': 'string'};
        continue;
      }
      if (key == 'enum' && value is List) {
        out['enum'] = value.map((e) => e.toString()).toList();
        continue;
      }
      out[key] = value;
    }

    if (out['type'] == 'array' && !out.containsKey('items')) {
      out['items'] = {'type': 'string'};
    }
    if (out.containsKey('required')) {
      final req = out['required'];
      final props = out['properties'];
      if (req is List && props is Map) {
        final filtered = req
            .map((e) => e.toString())
            .where(props.containsKey)
            .toList();
        if (filtered.isEmpty) {
          out.remove('required');
        } else {
          out['required'] = filtered;
        }
      } else {
        out.remove('required');
      }
    }
    return out.isEmpty ? null : out;
  }

  static void _foldSystemIntoFirstUser(Map<String, dynamic> body) {
    final sys = body.remove('systemInstruction');
    if (sys is! Map) return;
    final parts = sys['parts'];
    if (parts is! List || parts.isEmpty) return;
    final sysText = parts
        .whereType<Map>()
        .map((p) => p['text']?.toString() ?? '')
        .where((t) => t.isNotEmpty)
        .join('\n\n');
    if (sysText.isEmpty) return;
    final contents = body['contents'] as List<Map<String, dynamic>>;
    final prefix = {'text': '[System Instructions]\n$sysText\n\n'};
    if (contents.isNotEmpty && contents.first['role'] == 'user') {
      final firstParts = contents.first['parts'];
      if (firstParts is List) {
        firstParts.insert(0, prefix);
        return;
      }
    }
    contents.insert(0, {
      'role': 'user',
      'parts': [prefix],
    });
  }

  @override
  Stream<ChatStreamEvent> streamMessage(ChatRequest request) async* {
    final modelId = normalizeModelId(request.model);
    final lowerModel = modelId.toLowerCase();
    final isGemma = lowerModel.startsWith('gemma');

    final (system, contents) = convertMessages(
      request.messages,
      request.params.systemPrompt,
    );
    if (contents.isEmpty) {
      contents.add({
        'role': 'user',
        'parts': [
          {'text': 'Hello'},
        ],
      });
    }

    final maxCap =
        (isGemma ||
            lowerModel.contains('gemini-1.5') ||
            lowerModel.contains('gemini-2.0'))
        ? 8192
        : 65536;
    final rawMax = request.params.maxTokens;
    final safeMaxTokens = rawMax <= 0 ? null : rawMax.clamp(1, maxCap);
    final thinkingConfig = thinkingConfigFor(
      modelId,
      request.params.reasoningEffort,
    );

    final generationConfig = <String, dynamic>{
      'temperature': request.params.temperature,
      'topP': request.params.topP,
      if (safeMaxTokens != null) 'maxOutputTokens': safeMaxTokens,
      if (thinkingConfig != null) 'thinkingConfig': thinkingConfig,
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
      if (request.tools.isNotEmpty && !isGemma)
        'tools': [
          {'functionDeclarations': convertTools(request.tools)},
        ],
    };
    if (isGemma) {
      _foldSystemIntoFirstUser(body);
    }

    GeminiQuotaTracker.instance.recordRequest(modelId);
    final sw = Stopwatch()..start();

    Response<ResponseBody>? response;
    var strippedThinking = false;
    var foldedSystem = isGemma;
    var strippedTools = isGemma;
    var strippedMaxTokens = false;

    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        response = await _dio.post<ResponseBody>(
          '$_cleanBaseUrl/v1beta/models/$modelId:streamGenerateContent?alt=sse',
          data: jsonEncode(body),
          options: Options(headers: _headers, responseType: ResponseType.stream),
          cancelToken: request.cancelToken,
        );
        sw.stop();
        GeminiQuotaTracker.instance.recordAvailable(
          modelId,
          latencyMs: sw.elapsedMilliseconds,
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

        if (status == 429) {
          GeminiQuotaTracker.instance.recordRateLimit(modelId, message: msg);
          yield StreamErrorEvent(msg);
          return;
        }

        if (status == 400 && attempt < 2) {
          var retried = false;
          if (!strippedThinking &&
              (lower.contains('thinking') || lower.contains('budget'))) {
            strippedThinking = true;
            (body['generationConfig'] as Map<String, dynamic>).remove(
              'thinkingConfig',
            );
            retried = true;
          }
          if (!foldedSystem &&
              (lower.contains('developer instruction') ||
                  lower.contains('systeminstruction') ||
                  lower.contains('system_instruction'))) {
            foldedSystem = true;
            _foldSystemIntoFirstUser(body);
            retried = true;
          }
          if (!strippedTools &&
              (lower.contains('function') ||
                  lower.contains('tool') ||
                  lower.contains('schema') ||
                  lower.contains('parameters'))) {
            strippedTools = true;
            body.remove('tools');
            retried = true;
          }
          if (!strippedMaxTokens &&
              (lower.contains('maxoutputtokens') ||
                  lower.contains('max_output_tokens'))) {
            strippedMaxTokens = true;
            (body['generationConfig'] as Map<String, dynamic>).remove(
              'maxOutputTokens',
            );
            retried = true;
          }
          if (retried) continue;
        }

        GeminiQuotaTracker.instance.recordError(
          modelId,
          statusCode: status,
          message: msg,
        );
        yield StreamErrorEvent(msg);
        return;
      }
    }

    final body1 = response?.data;
    if (body1 == null) {
      yield const StreamErrorEvent('Empty response body');
      return;
    }

    final toolCalls = <ToolCallInfo>[];
    var recordedTokens = false;

    await for (final json in parseSseJsonStream(body1.stream)) {
      final usage = json['usageMetadata'] as Map<String, dynamic>?;
      if (usage != null) {
        final promptTokens = (usage['promptTokenCount'] as num?)?.toInt();
        final completionTokens =
            (usage['candidatesTokenCount'] as num?)?.toInt();
        final reasoningTokens = (usage['thoughtsTokenCount'] as num?)?.toInt();
        final cachedTokens =
            (usage['cachedContentTokenCount'] as num?)?.toInt();
        final total =
            (usage['totalTokenCount'] as num?)?.toInt() ??
            ((promptTokens ?? 0) + (completionTokens ?? 0) + (reasoningTokens ?? 0));
        if (total > 0 && !recordedTokens) {
          recordedTokens = true;
          GeminiQuotaTracker.instance.recordUsage(modelId, total);
        }
        yield UsageEvent(
          UsageInfo(
            promptTokens: promptTokens,
            completionTokens: completionTokens,
            reasoningTokens: reasoningTokens,
            cachedTokens: cachedTokens,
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
          final toolName = (m.toolName != null && m.toolName!.trim().isNotEmpty)
              ? m.toolName!.trim()
              : 'tool';
          appendTurnParts('user', [
            {
              'functionResponse': {
                'name': toolName,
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
          if (sanitizeSchemaForGemini(tool.parameters) case final params?)
            'parameters': params,
        },
    ];
  }

  @override
  Future<List<String>> listModels() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_cleanBaseUrl/v1beta/models?pageSize=100',
        options: Options(headers: _headers),
      );
      final data = response.data?['models'];
      if (data is List) {
        final models = <String>[];
        for (final raw in data) {
          if (raw is! Map) continue;
          final methods = (raw['supportedGenerationMethods'] as List?) ?? const [];
          if (methods.isNotEmpty && !methods.contains('generateContent')) {
            continue;
          }
          final name = normalizeModelId(raw['name'] as String? ?? '');
          if (name.isNotEmpty) models.add(name);
        }
        if (models.isNotEmpty) return models;
      }
      return ProviderType.gemini.suggestedModels;
    } on DioException catch (e) {
      throw Exception(await readDioErrorMessage(e));
    }
  }
}

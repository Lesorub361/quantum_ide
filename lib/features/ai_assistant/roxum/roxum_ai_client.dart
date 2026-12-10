// Ported & adapted from roxum-ide (MIT License) - https://github.com/heckmon/roxum-ide

import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:dio_smart_retry/dio_smart_retry.dart';
import 'package:http/http.dart' as http;
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_connection.dart';

enum RoxumToolCallingMethod {
  openAiCompatible,
  openAiResponses,
  anthropicMessages,
  geminiFunctionCalling,
}

class RoxumModelOption {
  final String id;
  final String name;
  final String provider;
  final String url;
  final String apiKey;
  final String model;
  final RoxumToolCallingMethod method;
  final bool isFree;

  const RoxumModelOption({
    required this.id,
    required this.name,
    required this.provider,
    required this.url,
    required this.apiKey,
    required this.model,
    required this.method,
    this.isFree = false,
  });

  static String normalizeOpenAiBaseUrl(String raw) {
    var base = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (base.isEmpty) return '';
    if (base.endsWith('/chat/completions')) {
      base = base.substring(0, base.length - '/chat/completions'.length);
    } else if (base.endsWith('/models')) {
      base = base.substring(0, base.length - '/models'.length);
    }
    base = base.replaceAll(RegExp(r'/+$'), '');
    if (!RegExp(r'/v\d+(beta\d*)?$|/api/v\d+$').hasMatch(base)) {
      base = '$base/v1';
    }
    return base;
  }

  Map<String, String> get headers {
    switch (method) {
      case RoxumToolCallingMethod.anthropicMessages:
        return {
          'Content-Type': 'application/json',
          'x-api-key': apiKey,
          'anthropic-version': '2023-06-01',
        };
      case RoxumToolCallingMethod.geminiFunctionCalling:
        return {'Content-Type': 'application/json'};
      case RoxumToolCallingMethod.openAiCompatible:
      case RoxumToolCallingMethod.openAiResponses:
        final isOpenRouter = url.contains('openrouter.ai');
        return {
          'Content-Type': 'application/json',
          if (apiKey.isNotEmpty) 'Authorization': 'Bearer $apiKey',
          if (isOpenRouter)
            'HTTP-Referer': 'https://github.com/Lesorub361/quantum_ide',
          if (isOpenRouter) 'X-Title': 'Quantum IDE',
        };
    }
  }

  String get _haystack => '${model} ${name} ${id}'.toLowerCase();

  bool get isLocalModel {
    final p = provider.toLowerCase();
    final u = url.toLowerCase();
    return p.contains('ollama') ||
        p.contains('local') ||
        u.contains('localhost') ||
        u.contains('127.0.0.1') ||
        u.contains('192.168.') ||
        u.contains(':11434') ||
        u.contains(':8080');
  }

  static String formatTokenCount(int v) {
    if (v >= 1000000) {
      final m = v / 1000000;
      return '${m.toStringAsFixed(m == m.truncateToDouble() ? 0 : 1)}M';
    }
    if (v >= 1000) {
      final k = v / 1000;
      return '${k.toStringAsFixed(k == k.truncateToDouble() ? 0 : 1)}k';
    }
    return '$v';
  }

  /// Approximate context window in tokens for this model family.
  int get contextWindowTokens {
    final m = _haystack;
    if (m.contains('gemini') || m.contains('gpt-4.1') || m.contains('gpt-5')) {
      return 1048576;
    }
    if (m.contains('claude')) return 200000;
    if (m.contains('llama-4')) return 1048576;
    if (m.contains('gemma-3') || m.contains('gemma-4')) return 131072;
    if (m.contains('gemma')) return 8192;
    if (m.contains('grok-4')) return 256000;
    if (m.contains('o1') || m.contains('o3') || m.contains('o4')) return 200000;
    if (m.contains('llama') ||
        m.contains('qwen') ||
        m.contains('deepseek') ||
        m.contains('mistral') ||
        m.contains('codestral') ||
        m.contains('magistral') ||
        m.contains('nemotron') ||
        m.contains('grok') ||
        m.contains('gpt-4')) {
      return 131072;
    }
    return isLocalModel ? 32768 : 131072;
  }

  bool get supportsVision {
    const markers = [
      'vl',
      'vision',
      'gemini',
      'gpt-4o',
      'gpt-4.1',
      'gpt-5',
      'claude',
      'llava',
      'pixtral',
      'llama-4',
      'gemma-3',
      'gemma-4',
      'molmo',
      'internvl',
    ];
    return markers.any(_haystack.contains);
  }

  bool get supportsImageGen {
    const markers = [
      'flux',
      'dall-e',
      'dalle',
      'imagen',
      'stable-diffusion',
      'sdxl',
      'sd3',
      'midjourney',
      'ideogram',
      'recraft',
      'text-to-image',
    ];
    return markers.any(_haystack.contains);
  }

  bool get supportsVideoGen {
    const markers = [
      'sora',
      'veo',
      'kling',
      'runway',
      'pika',
      'luma',
      'text-to-video',
      'video-generation',
      'wan2',
      'mochi',
      'cogvideo',
    ];
    return markers.any(_haystack.contains);
  }

  bool get supportsReasoning {
    const markers = [
      'reasoner',
      'reasoning',
      'thinking',
      'qwq',
      'deepseek-r1',
      'magistral',
      '-r1',
    ];
    return markers.any(_haystack.contains);
  }

  bool get supportsTools =>
      !supportsImageGen && !supportsVideoGen && !_haystack.contains('embed');

  /// Family key used to pick an avatar icon/color in the UI.
  String get iconFamily {
    final m = _haystack;
    final p = provider.toLowerCase();
    if (m.contains('claude')) return 'claude';
    if (m.contains('gemini')) return 'gemini';
    if (m.contains('gemma')) return 'gemma';
    if (m.contains('gpt') || m.contains('openai') || m.contains('chatgpt')) {
      return 'openai';
    }
    if (m.contains('llama')) return 'llama';
    if (m.contains('qwen')) return 'qwen';
    if (m.contains('deepseek')) return 'deepseek';
    if (m.contains('mistral') ||
        m.contains('codestral') ||
        m.contains('magistral')) {
      return 'mistral';
    }
    if (m.contains('grok') || p.contains('xai')) return 'grok';
    if (m.contains('nemotron') || p.contains('nvidia')) return 'nvidia';
    if (m.contains('phi') || p.contains('microsoft')) return 'phi';
    if (p.contains('groq')) return 'groq';
    if (p.contains('ollama') || isLocalModel) return 'local';
    return 'custom';
  }

  static List<RoxumModelOption> fromSettings(SettingsState settings) {
    final connections = AiConnection.decode(settings.aiConnectionsJson);
    if (connections.isNotEmpty) {
      return [
        for (final connection in connections)
          ...optionsForConnection(connection),
      ];
    }
    final list = <RoxumModelOption>[];
    if (settings.geminiApiKey.trim().isNotEmpty) {
      final m = settings.geminiModel.isNotEmpty
          ? settings.geminiModel
          : 'gemini-2.5-flash';
      list.add(
        RoxumModelOption(
          id: 'gemini:$m',
          name: m,
          provider: 'Gemini',
          url:
              'https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=${settings.geminiApiKey.trim()}',
          apiKey: settings.geminiApiKey.trim(),
          model: m,
          method: RoxumToolCallingMethod.geminiFunctionCalling,
        ),
      );
    }
    if (settings.deepseekApiKey.trim().isNotEmpty) {
      for (final m in ['deepseek-chat', 'deepseek-reasoner']) {
        list.add(
          RoxumModelOption(
            id: 'deepseek:$m',
            name: m,
            provider: 'DeepSeek',
            url: 'https://api.deepseek.com/chat/completions',
            apiKey: settings.deepseekApiKey.trim(),
            model: m,
            method: RoxumToolCallingMethod.openAiCompatible,
          ),
        );
      }
    }
    if (settings.openaiApiKey.trim().isNotEmpty) {
      for (final m in ['gpt-4o', 'gpt-4o-mini', 'o3-mini']) {
        list.add(
          RoxumModelOption(
            id: 'openai:$m',
            name: m,
            provider: 'OpenAI',
            url: 'https://api.openai.com/v1/chat/completions',
            apiKey: settings.openaiApiKey.trim(),
            model: m,
            method: RoxumToolCallingMethod.openAiCompatible,
          ),
        );
      }
    }
    if (settings.anthropicApiKey.trim().isNotEmpty) {
      for (final m in ['claude-sonnet-4-20250514', 'claude-3-5-haiku-latest']) {
        list.add(
          RoxumModelOption(
            id: 'anthropic:$m',
            name: m,
            provider: 'Anthropic',
            url: 'https://api.anthropic.com/v1/messages',
            apiKey: settings.anthropicApiKey.trim(),
            model: m,
            method: RoxumToolCallingMethod.anthropicMessages,
          ),
        );
      }
    }
    if (settings.openrouterApiKey.trim().isNotEmpty) {
      for (final m in [
        // Сначала модели, которые умеют писать код. VL/универсальные модели
        // дешевле, но для агента с инструментами они уходят в бесконечное
        // «рассуждение» и перечитывают файлы.
        ('qwen/qwen-2.5-coder-32b-instruct', false),
        ('anthropic/claude-3.5-sonnet', false),
        ('google/gemini-2.5-flash', false),
        ('nvidia/nemotron-3.5-lightning:free', true),
        ('google/gemma-4-31b-it:free', true),
        ('nvidia/nemotron-3.5-super-vl:free', true),
        ('openrouter/free', true),
      ]) {
        list.add(
          RoxumModelOption(
            id: 'openrouter:${m.$1}',
            name: m.$1,
            provider: 'OpenRouter',
            url: 'https://openrouter.ai/api/v1/chat/completions',
            apiKey: settings.openrouterApiKey.trim(),
            model: m.$1,
            method: RoxumToolCallingMethod.openAiCompatible,
            isFree: m.$2,
          ),
        );
      }
    }
    if (settings.groqApiKey.trim().isNotEmpty) {
      list.add(
        RoxumModelOption(
          id: 'groq:llama-3.3-70b-versatile',
          name: 'llama-3.3-70b-versatile',
          provider: 'Groq',
          url: 'https://api.groq.com/openai/v1/chat/completions',
          apiKey: settings.groqApiKey.trim(),
          model: 'llama-3.3-70b-versatile',
          method: RoxumToolCallingMethod.openAiCompatible,
        ),
      );
    }
    if (settings.xaiApiKey.trim().isNotEmpty) {
      list.add(
        RoxumModelOption(
          id: 'xai:grok-2-latest',
          name: 'grok-2-latest',
          provider: 'xAI',
          url: 'https://api.x.ai/v1/chat/completions',
          apiKey: settings.xaiApiKey.trim(),
          model: 'grok-2-latest',
          method: RoxumToolCallingMethod.openAiCompatible,
        ),
      );
    }
    if (settings.mistralApiKey.trim().isNotEmpty) {
      list.add(
        RoxumModelOption(
          id: 'mistral:codestral-latest',
          name: 'codestral-latest',
          provider: 'Mistral',
          url: 'https://api.mistral.ai/v1/chat/completions',
          apiKey: settings.mistralApiKey.trim(),
          model: 'codestral-latest',
          method: RoxumToolCallingMethod.openAiCompatible,
        ),
      );
    }
    if (settings.customApiBaseUrl.trim().isNotEmpty &&
        settings.customApiModel.trim().isNotEmpty) {
      final base = normalizeOpenAiBaseUrl(settings.customApiBaseUrl);
      list.add(
        RoxumModelOption(
          id: 'custom:${settings.customApiModel.trim()}',
          name: settings.customApiModel.trim(),
          provider: 'Local / Custom',
          url: '$base/chat/completions',
          apiKey: settings.customApiKey.trim(),
          model: settings.customApiModel.trim(),
          method: RoxumToolCallingMethod.openAiCompatible,
          isFree: true,
        ),
      );
    }
    return list;
  }

  static List<RoxumModelOption> optionsForConnection(AiConnection connection) {
    final models = connection.models.where((m) => m.trim().isNotEmpty).toList();
    if (models.isEmpty) return const [];
    final method = switch (connection.kind) {
      'responses' => RoxumToolCallingMethod.openAiResponses,
      'anthropic' => RoxumToolCallingMethod.anthropicMessages,
      'gemini' => RoxumToolCallingMethod.geminiFunctionCalling,
      _ => RoxumToolCallingMethod.openAiCompatible,
    };
    final base = connection.baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return [
      for (final model in models)
        RoxumModelOption(
          id: '${connection.kind}:${connection.id}:$model',
          name: model,
          provider: connection.name.trim().isEmpty
              ? connection.kindLabel
              : connection.name.trim(),
          url: switch (connection.kind) {
            'responses' =>
              base.endsWith('/responses') ? base : '$base/responses',
            'anthropic' =>
              base.endsWith('/v1/messages') ? base : '$base/v1/messages',
            'gemini' => base,
            _ => '${normalizeOpenAiBaseUrl(base)}/chat/completions',
          },
          apiKey: connection.apiKey.trim(),
          model: model,
          method: method,
        ),
    ];
  }
}

class RoxumToolCallRecord {
  final String id;
  final String name;
  final Map<String, dynamic> arguments;
  final bool isRunning;
  final bool success;
  final String output;

  const RoxumToolCallRecord({
    required this.id,
    required this.name,
    required this.arguments,
    this.isRunning = true,
    this.success = true,
    this.output = '',
  });

  RoxumToolCallRecord copyWith({
    bool? isRunning,
    bool? success,
    String? output,
  }) {
    return RoxumToolCallRecord(
      id: id,
      name: name,
      arguments: arguments,
      isRunning: isRunning ?? this.isRunning,
      success: success ?? this.success,
      output: output ?? this.output,
    );
  }
}

class RoxumAttachment {
  final String name;
  final String mimeType;
  final String? base64Data;
  final String? textContent;
  final int sizeBytes;

  const RoxumAttachment({
    required this.name,
    required this.mimeType,
    this.base64Data,
    this.textContent,
    this.sizeBytes = 0,
  });

  bool get isImage => mimeType.startsWith('image/') && base64Data != null;
}

class RoxumUsageStats {
  final int promptTokens;
  final int completionTokens;
  final int totalTokens;

  /// Reasoning ("thinking") tokens when the provider reports them;
  /// 0 when unknown (the UI then estimates from reasoning text length).
  final int reasoningTokens;
  final double costUsd;

  const RoxumUsageStats({
    this.promptTokens = 0,
    this.completionTokens = 0,
    this.totalTokens = 0,
    this.reasoningTokens = 0,
    this.costUsd = 0.0,
  });

  RoxumUsageStats operator +(RoxumUsageStats other) {
    return RoxumUsageStats(
      promptTokens: promptTokens + other.promptTokens,
      completionTokens: completionTokens + other.completionTokens,
      totalTokens: totalTokens + other.totalTokens,
      reasoningTokens: reasoningTokens + other.reasoningTokens,
      costUsd: costUsd + other.costUsd,
    );
  }
}

class OpenRouterKeyLimits {
  final String label;
  final double? limitUsd;
  final double? limitRemainingUsd;
  final double usageUsd;
  final double usageDailyUsd;
  final double usageMonthlyUsd;
  final bool isFreeTier;
  final int? freeDailyUsed;
  final int? freeDailyLimit;
  final int? freeDailyRemaining;

  const OpenRouterKeyLimits({
    required this.label,
    this.limitUsd,
    this.limitRemainingUsd,
    this.usageUsd = 0.0,
    this.usageDailyUsd = 0.0,
    this.usageMonthlyUsd = 0.0,
    this.isFreeTier = false,
    this.freeDailyUsed,
    this.freeDailyLimit,
    this.freeDailyRemaining,
  });
}

class RoxumAiClient {
  static final Dio _retryDio = _createRetryDio();

  static Dio _createRetryDio() {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 7),
        receiveTimeout: const Duration(seconds: 10),
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    dio.interceptors.add(
      RetryInterceptor(
        dio: dio,
        retries: 2,
        retryDelays: const [Duration(milliseconds: 450), Duration(seconds: 1)],
      ),
    );
    return dio;
  }

  static Future<List<String>> fetchRemoteModels({
    required String baseUrl,
    String apiKey = '',
  }) async {
    final raw = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (raw.isEmpty) return const [];
    final normalized = RoxumModelOption.normalizeOpenAiBaseUrl(raw);
    final rawClean = raw.endsWith('/models')
        ? raw
        : (raw.endsWith('/chat/completions')
              ? '${raw.substring(0, raw.length - '/chat/completions'.length)}/models'
              : '$raw/models');
    final rootBase = normalized.endsWith('/v1')
        ? normalized.substring(0, normalized.length - 3)
        : normalized;

    final candidates = <String>{
      '$normalized/models',
      rawClean,
      if (rootBase.isNotEmpty) '$rootBase/api/tags',
    }.toList();

    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (apiKey.trim().isNotEmpty) 'Authorization': 'Bearer ${apiKey.trim()}',
    };

    Object? lastError;
    for (final url in candidates) {
      try {
        final res = await _retryDio.get<dynamic>(
          url,
          options: Options(headers: headers),
        );
        final status = res.statusCode ?? 0;
        if (status < 200 || status >= 300) {
          lastError = Exception('HTTP $status ($url)');
          continue;
        }
        final decoded = res.data is String
            ? jsonDecode(res.data as String)
            : res.data;
        final ids = <String>[];
        if (decoded is Map && decoded['data'] is List) {
          for (final item in decoded['data'] as List) {
            if (item is Map && item['id'] != null) {
              ids.add(item['id'].toString());
            }
          }
        } else if (decoded is Map && decoded['models'] is List) {
          for (final item in decoded['models'] as List) {
            if (item is Map && (item['name'] ?? item['id']) != null) {
              ids.add((item['name'] ?? item['id']).toString());
            }
          }
        }
        if (ids.isNotEmpty) return ids;
      } catch (e) {
        lastError = e;
      }
    }
    if (lastError != null) throw lastError;
    return const [];
  }

  static Future<List<RoxumModelOption>> fetchAllProviderModels(
    SettingsState settings,
  ) async {
    final futures = <Future<List<RoxumModelOption>>>[];

    Future<List<RoxumModelOption>> fetchOpenAiStyle({
      required String provider,
      required String modelsUrl,
      required String chatUrl,
      required String apiKey,
      bool Function(String id)? filter,
      bool defaultFree = false,
    }) async {
      try {
        final res = await _retryDio.get<dynamic>(
          modelsUrl,
          options: Options(
            headers: {
              'Content-Type': 'application/json',
              if (apiKey.isNotEmpty) 'Authorization': 'Bearer $apiKey',
            },
          ),
        );
        final status = res.statusCode ?? 0;
        if (status < 200 || status >= 300) return const [];
        final decoded = res.data is String
            ? jsonDecode(res.data as String)
            : res.data;
        if (decoded is! Map || decoded['data'] is! List) return const [];
        final out = <RoxumModelOption>[];
        for (final item in decoded['data'] as List) {
          if (item is! Map || item['id'] == null) continue;
          final id = item['id'].toString();
          if (filter != null && !filter(id)) continue;
          final pricing = item['pricing'];
          final isFree =
              defaultFree ||
              id.contains(':free') ||
              (pricing is Map && pricing['prompt']?.toString() == '0');
          out.add(
            RoxumModelOption(
              id: '${provider.toLowerCase()}:$id',
              name: item['name']?.toString() ?? id,
              provider: provider,
              url: chatUrl,
              apiKey: apiKey,
              model: id,
              method: RoxumToolCallingMethod.openAiCompatible,
              isFree: isFree,
            ),
          );
        }
        return out;
      } catch (_) {
        return const [];
      }
    }

    if (settings.openrouterApiKey.trim().isNotEmpty) {
      int codingRank(String modelId) {
        final m = modelId.toLowerCase();
        if (m.contains('qwen3-coder') || m.contains('qwen-2.5-coder')) return 0;
        if (m.contains('claude-sonnet') ||
            m.contains('claude-3.7') ||
            m.contains('claude-3.5'))
          return 1;
        if (m.contains('deepseek-chat') || m.contains('deepseek-v3')) return 2;
        if (m.contains('gemini-2.5') || m.contains('gemini-2.0')) return 3;
        if (m.contains('codestral') ||
            m.contains('devstral') ||
            m.contains('gpt-4o') ||
            m.contains('gpt-4.1'))
          return 4;
        if (m.contains('llama-3.3-70b') ||
            m.contains('qwen3') ||
            m.contains('deepseek-r1'))
          return 5;
        if (m.contains('preview') ||
            m.contains('ernie') ||
            m.contains('nemotron') ||
            m.contains('vl'))
          return 9;
        return 7;
      }

      futures.add(
        fetchOpenAiStyle(
          provider: 'OpenRouter',
          modelsUrl: 'https://openrouter.ai/api/v1/models',
          chatUrl: 'https://openrouter.ai/api/v1/chat/completions',
          apiKey: settings.openrouterApiKey.trim(),
        ).then((list) {
          list.sort((a, b) {
            if (a.isFree != b.isFree) return a.isFree ? -1 : 1;
            final ra = codingRank(a.model);
            final rb = codingRank(b.model);
            if (ra != rb) return ra.compareTo(rb);
            return a.model.compareTo(b.model);
          });
          return list;
        }),
      );
    }

    if (settings.customApiBaseUrl.trim().isNotEmpty) {
      futures.add(() async {
        try {
          final base = RoxumModelOption.normalizeOpenAiBaseUrl(
            settings.customApiBaseUrl,
          );
          final ids = await fetchRemoteModels(
            baseUrl: settings.customApiBaseUrl,
            apiKey: settings.customApiKey.trim(),
          );
          return ids
              .map(
                (id) => RoxumModelOption(
                  id: 'custom:$id',
                  name: id,
                  provider: 'Local / Custom',
                  url: '$base/chat/completions',
                  apiKey: settings.customApiKey.trim(),
                  model: id,
                  method: RoxumToolCallingMethod.openAiCompatible,
                  isFree: true,
                ),
              )
              .toList();
        } catch (_) {
          return const <RoxumModelOption>[];
        }
      }());
    }

    if (settings.geminiApiKey.trim().isNotEmpty) {
      futures.add(() async {
        final key = settings.geminiApiKey.trim();
        try {
          final res = await http
              .get(
                Uri.parse(
                  'https://generativelanguage.googleapis.com/v1beta/models?key=$key',
                ),
              )
              .timeout(const Duration(seconds: 7));
          if (res.statusCode < 200 || res.statusCode >= 300) {
            return const <RoxumModelOption>[];
          }
          final decoded = jsonDecode(res.body);
          if (decoded is! Map || decoded['models'] is! List) {
            return const <RoxumModelOption>[];
          }
          final out = <RoxumModelOption>[];
          for (final m in decoded['models'] as List) {
            if (m is! Map) continue;
            final methods =
                (m['supportedGenerationMethods'] as List?) ?? const [];
            if (!methods.contains('generateContent')) continue;
            var id = m['name']?.toString() ?? '';
            if (id.startsWith('models/')) id = id.substring(7);
            if (id.isEmpty) continue;
            out.add(
              RoxumModelOption(
                id: 'gemini:$id',
                name: m['displayName']?.toString() ?? id,
                provider: 'Gemini',
                url:
                    'https://generativelanguage.googleapis.com/v1beta/models/$id:generateContent?key=$key',
                apiKey: key,
                model: id,
                method: RoxumToolCallingMethod.geminiFunctionCalling,
                isFree: id.contains('flash'),
              ),
            );
          }
          return out;
        } catch (_) {
          return const <RoxumModelOption>[];
        }
      }());
    }

    if (settings.deepseekApiKey.trim().isNotEmpty) {
      futures.add(
        fetchOpenAiStyle(
          provider: 'DeepSeek',
          modelsUrl: 'https://api.deepseek.com/models',
          chatUrl: 'https://api.deepseek.com/chat/completions',
          apiKey: settings.deepseekApiKey.trim(),
        ),
      );
    }

    if (settings.openaiApiKey.trim().isNotEmpty) {
      futures.add(
        fetchOpenAiStyle(
          provider: 'OpenAI',
          modelsUrl: 'https://api.openai.com/v1/models',
          chatUrl: 'https://api.openai.com/v1/chat/completions',
          apiKey: settings.openaiApiKey.trim(),
          filter: (id) =>
              id.startsWith('gpt-') ||
              id.startsWith('o1') ||
              id.startsWith('o3') ||
              id.startsWith('o4') ||
              id.startsWith('chatgpt'),
        ),
      );
    }

    if (settings.anthropicApiKey.trim().isNotEmpty) {
      futures.add(() async {
        final key = settings.anthropicApiKey.trim();
        try {
          final res = await http
              .get(
                Uri.parse('https://api.anthropic.com/v1/models'),
                headers: {'x-api-key': key, 'anthropic-version': '2023-06-01'},
              )
              .timeout(const Duration(seconds: 7));
          if (res.statusCode < 200 || res.statusCode >= 300) {
            return const <RoxumModelOption>[];
          }
          final decoded = jsonDecode(res.body);
          if (decoded is! Map || decoded['data'] is! List) {
            return const <RoxumModelOption>[];
          }
          return (decoded['data'] as List)
              .whereType<Map>()
              .where((m) => m['id'] != null)
              .map(
                (m) => RoxumModelOption(
                  id: 'anthropic:${m['id']}',
                  name: m['display_name']?.toString() ?? m['id'].toString(),
                  provider: 'Anthropic',
                  url: 'https://api.anthropic.com/v1/messages',
                  apiKey: key,
                  model: m['id'].toString(),
                  method: RoxumToolCallingMethod.anthropicMessages,
                ),
              )
              .toList();
        } catch (_) {
          return const <RoxumModelOption>[];
        }
      }());
    }

    if (settings.groqApiKey.trim().isNotEmpty) {
      futures.add(
        fetchOpenAiStyle(
          provider: 'Groq',
          modelsUrl: 'https://api.groq.com/openai/v1/models',
          chatUrl: 'https://api.groq.com/openai/v1/chat/completions',
          apiKey: settings.groqApiKey.trim(),
          defaultFree: true,
        ),
      );
    }

    if (settings.xaiApiKey.trim().isNotEmpty) {
      futures.add(
        fetchOpenAiStyle(
          provider: 'xAI',
          modelsUrl: 'https://api.x.ai/v1/models',
          chatUrl: 'https://api.x.ai/v1/chat/completions',
          apiKey: settings.xaiApiKey.trim(),
        ),
      );
    }

    if (settings.mistralApiKey.trim().isNotEmpty) {
      futures.add(
        fetchOpenAiStyle(
          provider: 'Mistral',
          modelsUrl: 'https://api.mistral.ai/v1/models',
          chatUrl: 'https://api.mistral.ai/v1/chat/completions',
          apiKey: settings.mistralApiKey.trim(),
        ),
      );
    }

    if (futures.isEmpty) return const [];
    final results = await Future.wait(futures);
    return results.expand((e) => e).toList();
  }

  static Future<OpenRouterKeyLimits> fetchOpenRouterKeyLimits(
    String apiKey,
  ) async {
    final res = await http
        .get(
          Uri.parse('https://openrouter.ai/api/v1/key'),
          headers: {'Authorization': 'Bearer ${apiKey.trim()}'},
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('HTTP ${res.statusCode}: ${res.body}');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final data = (decoded['data'] as Map?)?.cast<String, dynamic>() ?? decoded;
    final freeDaily = (data['free_model_daily_requests'] as Map?)
        ?.cast<String, dynamic>();
    return OpenRouterKeyLimits(
      label: data['label']?.toString() ?? 'OpenRouter Key',
      limitUsd: (data['limit'] as num?)?.toDouble(),
      limitRemainingUsd: (data['limit_remaining'] as num?)?.toDouble(),
      usageUsd: (data['usage'] as num?)?.toDouble() ?? 0.0,
      usageDailyUsd: (data['usage_daily'] as num?)?.toDouble() ?? 0.0,
      usageMonthlyUsd: (data['usage_monthly'] as num?)?.toDouble() ?? 0.0,
      isFreeTier: data['is_free_tier'] == true,
      freeDailyUsed: (freeDaily?['used'] as num?)?.toInt(),
      freeDailyLimit: (freeDaily?['limit'] as num?)?.toInt(),
      freeDailyRemaining: (freeDaily?['remaining'] as num?)?.toInt(),
    );
  }
}

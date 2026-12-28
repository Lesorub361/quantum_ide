// Ported & adapted from roxum-ide (MIT License) - https://github.com/heckmon/roxum-ide

import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_connection.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/model_metadata_catalog.dart';

export 'package:quantum_ide/features/ai_assistant/roxum/model_metadata_catalog.dart';

enum RoxumToolCallingMethod {
  openAiCompatible,
  openAiResponses,
  anthropicMessages,
  geminiFunctionCalling,
  localGguf,
}

/// Probes a local llama.cpp / LM Studio server for its REAL context size
/// (`n_ctx`) so the context meter shows the loaded window (e.g. 32K) instead
/// of the model catalog's theoretical maximum (e.g. 131K).
class LocalServerProbe {
  LocalServerProbe._();
  static final Map<String, int> nCtxByRoot = {};

  static String rootOf(String url) {
    final u = Uri.tryParse(url.trim());
    if (u == null || u.host.isEmpty) return url.trim();
    return '${u.scheme}://${u.host}${u.hasPort ? ':${u.port}' : ''}';
  }

  static Future<int?> probe(String url) async {
    final root = rootOf(url);
    if (root.isEmpty) return null;
    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(milliseconds: 1500),
          receiveTimeout: const Duration(milliseconds: 2500),
        ),
      );
      final res = await dio.get<dynamic>('$root/props');
      final data = res.data;
      if (data is Map) {
        final gen = data['default_generation_settings'];
        final n = (gen is Map ? gen['n_ctx'] : null) ?? data['n_ctx'];
        if (n is num && n > 0) {
          nCtxByRoot[root] = n.toInt();
          return n.toInt();
        }
      }
    } catch (_) {}
    return nCtxByRoot[root];
  }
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
  final RoxumModelMetadata? metadata;

  const RoxumModelOption({
    required this.id,
    required this.name,
    required this.provider,
    required this.url,
    required this.apiKey,
    required this.model,
    required this.method,
    this.isFree = false,
    this.metadata,
  });

  RoxumModelOption copyWith({
    String? name,
    bool? isFree,
    RoxumModelMetadata? metadata,
  }) {
    return RoxumModelOption(
      id: id,
      name: name ?? this.name,
      provider: provider,
      url: url,
      apiKey: apiKey,
      model: model,
      method: method,
      isFree: isFree ?? this.isFree,
      metadata: metadata ?? this.metadata,
    );
  }

  /// Returns a copy enriched with additional [extra] metadata (direct metadata
  /// on `this` keeps higher priority; missing fields are filled from [extra]).
  RoxumModelOption enrichedWith(RoxumModelMetadata? extra) {
    if (extra == null || !extra.hasAnyData) return this;
    final merged = metadata == null ? extra : metadata!.mergeWith(extra);
    final betterName = (name == model &&
            merged.displayName != null &&
            merged.displayName!.isNotEmpty)
        ? merged.displayName!
        : name;
    return copyWith(
      name: betterName,
      isFree: isFree || (merged.isFree ?? false),
      metadata: merged,
    );
  }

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
      case RoxumToolCallingMethod.localGguf:
        return const {};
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

  String get _haystack => '$model $name $id'.toLowerCase();

  bool get isLocalModel {
    final p = provider.toLowerCase();
    final u = url.toLowerCase();
    return p.contains('ollama') ||
        p.contains('local') ||
        p.contains('локальн') ||
        u.contains('localhost') ||
        u.contains('127.0.0.1') ||
        u.contains('192.168.') ||
        RegExp(r'//(10\.\d+\.\d+\.\d+|172\.(1[6-9]|2\d|3[01])\.\d+\.\d+)[:/]')
            .hasMatch(u) ||
        RegExp(r'//[^/:]+\.local[:/]').hasMatch(u) ||
        u.contains(':11434') ||
        u.contains(':1234') ||
        u.contains(':8080');
  }

  /// Layered metadata resolution:
  /// 1. Direct provider `/models` response ([metadata])
  /// 2. Cached public reference catalog ([ModelMetadataCatalog])
  /// 3. Up-to-date offline fallback heuristics
  RoxumModelMetadata get resolvedMetadata {
    final direct = metadata;
    final catalog = ModelMetadataCatalog.instance.lookup(
      model,
      provider: provider,
    );
    final fallback = RoxumModelMetadata.fallbackHeuristics(
      model,
      provider: provider,
      isLocal: isLocalModel,
    );
    return (direct ?? const RoxumModelMetadata())
        .mergeWith(catalog)
        .mergeWith(fallback);
  }

  static String formatTokenCount(int v) {
    if (v >= 1000000) {
      // Display 1,048,576 (2^20) as clean "1M", 2,097,152 as "2M".
      final m = v / 1000000;
      if ((v - 1048576).abs() <= 2000) return '1M';
      if ((v - 2097152).abs() <= 4000) return '2M';
      final rounded = double.parse(m.toStringAsFixed(1));
      return '${rounded == rounded.truncateToDouble() ? rounded.toInt() : rounded}M';
    }
    if (v >= 1000) {
      final k = v / 1000;
      final rounded = double.parse(k.toStringAsFixed(1));
      return '${rounded == rounded.truncateToDouble() ? rounded.toInt() : rounded}k';
    }
    return '$v';
  }

  /// Exact context window in tokens reported by the provider or reference catalog.
  int get contextWindowTokens {
    if (method != RoxumToolCallingMethod.localGguf && isLocalModel) {
      final probed = LocalServerProbe.nCtxByRoot[LocalServerProbe.rootOf(url)];
      if (probed != null && probed > 0) return probed;
    }
    return resolvedMetadata.contextLength ??
        (method == RoxumToolCallingMethod.localGguf
            ? 4096
            : (isLocalModel ? 16384 : 131072));
  }

  /// Max output completion tokens reported by the provider or catalog.
  int get maxOutputTokens => resolvedMetadata.maxOutputTokens ?? 16384;

  bool get supportsVision =>
      !ModelMetadataCatalog.instance.isMarkedNoVision(
        model,
        provider: provider,
      ) &&
      (resolvedMetadata.supportsVision ?? false);
  bool get supportsAudio => resolvedMetadata.supportsAudio ?? false;
  bool get supportsVideo => resolvedMetadata.supportsVideo ?? false;
  bool get supportsFiles => resolvedMetadata.supportsFiles ?? false;
  bool get supportsImageGen => resolvedMetadata.supportsImageGen ?? false;
  bool get supportsVideoGen => resolvedMetadata.supportsVideoGen ?? false;
  bool get supportsReasoning => resolvedMetadata.supportsReasoning ?? false;
  bool get supportsTools =>
      resolvedMetadata.supportsTools ??
      (!supportsImageGen && !supportsVideoGen && !_haystack.contains('embed'));
  bool get supportsCoding => resolvedMetadata.supportsCoding ?? false;
  bool get effectiveIsFree => isFree || (resolvedMetadata.isFree ?? false);

  double? get promptPricePerMillion => resolvedMetadata.promptPricePerMillion;
  double? get completionPricePerMillion =>
      resolvedMetadata.completionPricePerMillion;
  String? get description => resolvedMetadata.description;

  String? get formattedPriceLabel {
    if (effectiveIsFree) return 'Free';
    final pIn = promptPricePerMillion;
    if (pIn == null) return null;
    if (pIn == 0) return 'Free';
    if (pIn < 0.01) return '\$${pIn.toStringAsFixed(3)}/M';
    if (pIn < 1) return '\$${pIn.toStringAsFixed(2)}/M';
    return '\$${pIn.toStringAsFixed(pIn == pIn.truncateToDouble() ? 0 : 2)}/M';
  }

  /// Canonical model family key used to pick a real brand logo in the UI.
  String get iconFamily {
    final m = _haystack;
    final p = provider.toLowerCase();
    if (m.contains('claude')) return 'claude';
    if (m.contains('gemini')) return 'gemini';
    if (m.contains('gemma')) return 'gemma';
    if (m.contains('gpt') || m.contains('openai') || m.contains('chatgpt')) {
      return 'openai';
    }
    if (m.contains('llama') || m.contains('muse-') || m.contains('meta/')) {
      return 'meta';
    }
    if (m.contains('qwen') || m.contains('qwq')) return 'qwen';
    if (m.contains('deepseek')) return 'deepseek';
    if (m.contains('mistral') ||
        m.contains('codestral') ||
        m.contains('devstral') ||
        m.contains('magistral')) {
      return 'mistral';
    }
    if (m.contains('grok') || p.contains('xai')) return 'grok';
    if (m.contains('kimi') || m.contains('moonshot')) return 'kimi';
    if (m.contains('glm') || m.contains('z-ai/')) return 'chatglm';
    if (m.contains('minimax')) return 'minimax';
    if (m.contains('nemotron') || p.contains('nvidia')) return 'nvidia';
    if (m.contains('phi') || p.contains('microsoft')) return 'phi';
    if (p.contains('groq')) return 'groq';
    if (p.contains('ollama') || isLocalModel) return 'local';
    return 'custom';
  }

  static List<RoxumModelOption> fromSettings(SettingsState settings) {
    final allConnections = AiConnection.allFromSettings(settings);
    final list = <RoxumModelOption>[
      for (final connection in allConnections)
        ...optionsForConnection(connection),
    ];
    if (list.isEmpty &&
        settings.customApiBaseUrl.trim().isNotEmpty &&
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

  static RoxumModelOption optionForConnectionModel(
    AiConnection connection,
    String model, {
    RoxumModelMetadata? liveMetadata,
    bool defaultFree = false,
  }) {
    final method = switch (connection.kind) {
      'responses' => RoxumToolCallingMethod.openAiResponses,
      'anthropic' => RoxumToolCallingMethod.anthropicMessages,
      'gemini' => RoxumToolCallingMethod.geminiFunctionCalling,
      _ => RoxumToolCallingMethod.openAiCompatible,
    };
    final base = connection.baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final providerName = connection.name.trim().isEmpty
        ? connection.kindLabel
        : connection.name.trim();
    final storedMeta = connection.modelMetadata[model];
    final catalogMeta = ModelMetadataCatalog.instance.lookup(
      model,
      provider: providerName,
    );
    RoxumModelMetadata? meta = liveMetadata;
    if (storedMeta != null) {
      meta = meta != null ? meta.mergeWith(storedMeta) : storedMeta;
    }
    if (catalogMeta != null) {
      meta = meta != null ? meta.mergeWith(catalogMeta) : catalogMeta;
    }
    final displayName = (meta?.displayName != null &&
            meta!.displayName!.trim().isNotEmpty)
        ? meta.displayName!.trim()
        : model;
    final lowerModel = model.toLowerCase();
    return RoxumModelOption(
      id: connection.modelOptionId(model),
      name: displayName,
      provider: providerName,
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
      isFree: defaultFree ||
          lowerModel.contains(':free') ||
          (connection.kind == 'gemini' && lowerModel.contains('flash')) ||
          (meta?.isFree ?? false),
      metadata: meta,
    );
  }

  static List<RoxumModelOption> optionsForConnection(AiConnection connection) {
    final models = connection.models.where((m) => m.trim().isNotEmpty).toList();
    if (models.isEmpty) return const [];
    final isGroq = connection.baseUrl.toLowerCase().contains('api.groq.com');
    return [
      for (final model in models)
        optionForConnectionModel(
          connection,
          model,
          defaultFree: isGroq,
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
  /// Cumulative input tokens billed across all LLM calls in a turn/session.
  final int promptTokens;

  /// Cumulative output tokens billed across all LLM calls in a turn/session.
  final int completionTokens;
  final int totalTokens;

  /// Reasoning ("thinking") tokens when the provider reports them;
  /// 0 when unknown (the UI then estimates from reasoning text length).
  final int reasoningTokens;

  /// Cumulative prompt tokens served from provider prompt cache (KV cache).
  final int cachedTokens;
  final double costUsd;

  /// Context window occupancy of the most recent single LLM call
  /// (`lastPromptTokens + lastCompletionTokens`). Unlike [promptTokens], this
  /// is NOT summed across multi-step tool loops, so the context progress bar
  /// reflects actual window utilization rather than cumulative spend.
  final int lastContextTokens;

  /// Estimated prompt breakdown for the first step of a turn (chars/4):
  /// system prompt, active tool schemas, and conversation history.
  /// Latest non-zero estimate wins in [operator +]; 0 = unknown.
  final int estimatedSystemTokens;
  final int estimatedToolsTokens;
  final int estimatedHistoryTokens;

  const RoxumUsageStats({
    this.promptTokens = 0,
    this.completionTokens = 0,
    this.totalTokens = 0,
    this.reasoningTokens = 0,
    this.cachedTokens = 0,
    this.costUsd = 0.0,
    this.lastContextTokens = 0,
    this.estimatedSystemTokens = 0,
    this.estimatedToolsTokens = 0,
    this.estimatedHistoryTokens = 0,
  });

  RoxumUsageStats operator +(RoxumUsageStats other) {
    final nextContext = other.lastContextTokens > 0
        ? other.lastContextTokens
        : (other.promptTokens > 0
              ? other.promptTokens + other.completionTokens
              : lastContextTokens);
    return RoxumUsageStats(
      promptTokens: promptTokens + other.promptTokens,
      completionTokens: completionTokens + other.completionTokens,
      totalTokens: totalTokens + other.totalTokens,
      reasoningTokens: reasoningTokens + other.reasoningTokens,
      cachedTokens: cachedTokens + other.cachedTokens,
      costUsd: costUsd + other.costUsd,
      lastContextTokens: nextContext,
      estimatedSystemTokens: other.estimatedSystemTokens > 0
          ? other.estimatedSystemTokens
          : estimatedSystemTokens,
      estimatedToolsTokens: other.estimatedToolsTokens > 0
          ? other.estimatedToolsTokens
          : estimatedToolsTokens,
      estimatedHistoryTokens: other.estimatedHistoryTokens > 0
          ? other.estimatedHistoryTokens
          : estimatedHistoryTokens,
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
      InterceptorsWrapper(
        onError: (err, handler) async {
          const delays = [
            Duration(milliseconds: 450),
            Duration(seconds: 1),
          ];
          final attempt = (err.requestOptions.extra['_qc_retry'] as int?) ?? 0;
          final transient =
              err.type == DioExceptionType.connectionTimeout ||
              err.type == DioExceptionType.receiveTimeout ||
              err.type == DioExceptionType.connectionError;
          if (transient && attempt < delays.length) {
            await Future<void>.delayed(delays[attempt]);
            err.requestOptions.extra['_qc_retry'] = attempt + 1;
            try {
              final res = await dio.fetch<dynamic>(err.requestOptions);
              return handler.resolve(res);
            } catch (_) {}
          }
          handler.next(err);
        },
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

  /// Fetches model IDs AND full [RoxumModelMetadata] from any supported
  /// endpoint kind (`openai`, `responses`, `anthropic`, `gemini`).
  static Future<List<({String id, RoxumModelMetadata metadata})>>
  fetchEndpointCatalog({
    required String kind,
    required String baseUrl,
    String apiKey = '',
    String providerHint = '',
  }) async {
    final raw = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (raw.isEmpty) return const [];
    final key = apiKey.trim();

    final candidates = <String>[];
    final headers = <String, String>{'Content-Type': 'application/json'};

    if (kind == 'anthropic') {
      final url = raw.endsWith('/models')
          ? raw
          : (raw.endsWith('/v1') ? '$raw/models' : '$raw/v1/models');
      candidates.add(url);
      if (key.isNotEmpty) headers['x-api-key'] = key;
      headers['anthropic-version'] = '2023-06-01';
    } else if (kind == 'gemini') {
      final base = raw.endsWith('/v1beta') ? raw : '$raw/v1beta';
      candidates.add('$base/models?key=${Uri.encodeQueryComponent(key)}');
    } else {
      final normalized = RoxumModelOption.normalizeOpenAiBaseUrl(raw);
      final rawClean = raw.endsWith('/models')
          ? raw
          : (raw.endsWith('/chat/completions')
                ? '${raw.substring(0, raw.length - '/chat/completions'.length)}/models'
                : '$raw/models');
      final rootBase = normalized.endsWith('/v1')
          ? normalized.substring(0, normalized.length - 3)
          : normalized;
      candidates.addAll({
        if (raw.contains('api.x.ai')) '$normalized/language-models',
        '$normalized/models',
        rawClean,
        if (rootBase.isNotEmpty) '$rootBase/api/tags',
      });
      if (key.isNotEmpty) headers['Authorization'] = 'Bearer $key';
      if (raw.contains('openrouter.ai')) {
        headers['HTTP-Referer'] = 'https://github.com/Lesorub361/quantum_ide';
        headers['X-Title'] = 'Quantum IDE';
      }
    }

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
        final items = <Map<dynamic, dynamic>>[];
        if (decoded is Map && decoded['data'] is List) {
          if (url.contains('openrouter.ai/api/v1/models')) {
            ModelMetadataCatalog.instance.ingestOpenRouterList(
              decoded['data'] as List,
              persist: true,
            );
          }
          for (final item in decoded['data'] as List) {
            if (item is Map && item['id'] != null) items.add(item);
          }
        } else if (decoded is Map && decoded['models'] is List) {
          for (final item in decoded['models'] as List) {
            if (item is Map && (item['name'] ?? item['id']) != null) {
              if (kind == 'gemini') {
                final methods =
                    (item['supportedGenerationMethods'] as List?) ?? const [];
                if (methods.isNotEmpty &&
                    !methods.contains('generateContent')) {
                  continue;
                }
              }
              items.add(item);
            }
          }
        }
        if (items.isEmpty) continue;

        final out = <({String id, RoxumModelMetadata metadata})>[];
        for (final item in items) {
          var id = (item['id'] ?? item['name'] ?? '').toString().trim();
          if (id.startsWith('models/')) id = id.substring(7);
          if (id.isEmpty) continue;
          final parsed = RoxumModelMetadata.parseProviderModelJson(
            item,
            providerHint: providerHint.isNotEmpty ? providerHint : kind,
          );
          if (parsed.hasAnyData) {
            ModelMetadataCatalog.instance.put(id, parsed);
          }
          final enriched = parsed.mergeWith(
            ModelMetadataCatalog.instance.lookup(id, provider: providerHint),
          );
          out.add((id: id, metadata: enriched));
        }
        if (out.isNotEmpty) return out;
      } catch (e) {
        lastError = e;
      }
    }
    if (lastError != null) throw lastError;
    return const [];
  }

  static int _openRouterCodingRank(String modelId) {
    final m = modelId.toLowerCase();
    if (m.contains('qwen3-coder') || m.contains('qwen-2.5-coder')) return 0;
    if (m.contains('claude-sonnet') ||
        m.contains('claude-3.7') ||
        m.contains('claude-3.5')) {
      return 1;
    }
    if (m.contains('deepseek-chat') || m.contains('deepseek-v3')) return 2;
    if (m.contains('gemini-2.5') || m.contains('gemini-2.0')) return 3;
    if (m.contains('codestral') ||
        m.contains('devstral') ||
        m.contains('gpt-4o') ||
        m.contains('gpt-4.1') ||
        m.contains('muse-spark') ||
        m.contains('muse-ember')) {
      return 4;
    }
    if (m.contains('llama-3.3-70b') ||
        m.contains('qwen3') ||
        m.contains('deepseek-r1')) {
      return 5;
    }
    if (m.contains('preview') ||
        m.contains('ernie') ||
        m.contains('nemotron') ||
        m.contains('vl')) {
      return 9;
    }
    return 7;
  }

  static Future<List<RoxumModelOption>> fetchAllProviderModels(
    SettingsState settings,
  ) async {
    // Ensure public reference catalog is warm so providers whose /models omits
    // context_length / capabilities (OpenAI, DeepSeek, xAI, saved connections)
    // still get accurate metadata.
    await ModelMetadataCatalog.instance.ensureLoaded().timeout(
      const Duration(seconds: 6),
      onTimeout: () => false,
    );

    final allConnections = AiConnection.allFromSettings(settings);
    final futures = <Future<List<RoxumModelOption>>>[];

    for (final conn in allConnections) {
      if (conn.baseUrl.trim().isEmpty) continue;
      if (!conn.discoverAllModels && conn.models.isEmpty) continue;

      futures.add(() async {
        try {
          final remote = await fetchEndpointCatalog(
            kind: conn.kind,
            baseUrl: conn.baseUrl,
            apiKey: conn.apiKey,
            providerHint: conn.name,
          );
          if (conn.discoverAllModels && remote.isNotEmpty) {
            final lowerUrl = conn.baseUrl.toLowerCase();
            final isOpenRouter = lowerUrl.contains('openrouter.ai');
            final isLegacyOpenAi =
                conn.id == 'legacy-openai' && lowerUrl.contains('api.openai.com');
            final isGroq = lowerUrl.contains('api.groq.com');
            final list = <RoxumModelOption>[];
            for (final entry in remote) {
              if (isLegacyOpenAi) {
                final id = entry.id;
                final isChat = id.startsWith('gpt-') ||
                    id.startsWith('o1') ||
                    id.startsWith('o3') ||
                    id.startsWith('o4') ||
                    id.startsWith('chatgpt');
                if (!isChat) continue;
              }
              list.add(
                RoxumModelOption.optionForConnectionModel(
                  conn,
                  entry.id,
                  liveMetadata: entry.metadata,
                  defaultFree: isGroq,
                ),
              );
            }
            if (isOpenRouter) {
              list.sort((a, b) {
                if (a.isFree != b.isFree) return a.isFree ? -1 : 1;
                final ra = _openRouterCodingRank(a.model);
                final rb = _openRouterCodingRank(b.model);
                if (ra != rb) return ra.compareTo(rb);
                return a.model.compareTo(b.model);
              });
            }
            if (list.isNotEmpty) return list;
          }

          final byId = <String, RoxumModelMetadata>{
            for (final r in remote) r.id: r.metadata,
          };
          return [
            for (final opt in RoxumModelOption.optionsForConnection(conn))
              opt.enrichedWith(byId[opt.model]),
          ];
        } catch (_) {
          return RoxumModelOption.optionsForConnection(conn);
        }
      }());
    }

    if (futures.isEmpty) return const [];
    final results = await Future.wait(futures);
    return results.expand((e) => e).toList();
  }

  static Future<OpenRouterKeyLimits> fetchOpenRouterKeyLimits(
    String apiKey,
  ) async {
    final res = await _retryDio
        .get<dynamic>(
          'https://openrouter.ai/api/v1/key',
          options: Options(
            headers: {'Authorization': 'Bearer ${apiKey.trim()}'},
            responseType: ResponseType.plain,
          ),
        )
        .timeout(const Duration(seconds: 8));
    final code = res.statusCode ?? 0;
    final bodyStr = res.data?.toString() ?? '';
    if (code < 200 || code >= 300) {
      throw Exception('HTTP $code: $bodyStr');
    }
    final decoded = jsonDecode(bodyStr) as Map<String, dynamic>;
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

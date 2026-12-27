import 'dart:convert';

import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/model_metadata_catalog.dart';

/// One user-added model endpoint, in the same shape as Leostryx:
/// OpenAI-compatible, OpenAI Responses, Claude-compatible, or Gemini-compatible.
class AiConnection {
  const AiConnection({
    required this.id,
    required this.name,
    required this.kind,
    required this.baseUrl,
    required this.apiKey,
    required this.models,
    this.images = false,
    this.tools = true,
    this.reasoning = false,
    this.effort = 'auto',
    this.modelMetadata = const {},
    this.discoverAllModels = false,
  });

  final String id;
  final String name;
  final String kind;
  final String baseUrl;
  final String apiKey;
  final List<String> models;
  final bool images;
  final bool tools;
  final bool reasoning;

  /// off | auto | low | medium | high
  final String effort;

  /// Optional per-model metadata captured from the provider's `/models` API
  /// (context window, max output, modalities, reasoning, tools, pricing).
  final Map<String, RoxumModelMetadata> modelMetadata;

  /// When true, `RoxumAiClient.fetchAllProviderModels` exposes the entire
  /// remote `/models` catalog for this connection instead of only [models].
  /// Enabled by default for legacy per-vendor keys (e.g. OpenRouter's 400+
  /// models) and optionally for any user-added connection.
  final bool discoverAllModels;

  static const kinds = ['openai', 'responses', 'anthropic', 'gemini'];
  static const efforts = ['off', 'auto', 'low', 'medium', 'high'];

  static const defaultLocalBaseUrl = 'http://127.0.0.1:11434/v1';
  static const defaultLocalModel = 'qwen2.5-coder:7b';

  bool get isLegacy => id.startsWith('legacy-');

  /// Stable model-option prefix for legacy keys so existing saved model IDs
  /// (e.g. `openrouter:qwen/...`) stay valid without creating duplicates.
  String? get legacyModelIdPrefix => switch (id) {
        'legacy-openai' => 'openai',
        'legacy-anthropic' => 'anthropic',
        'legacy-gemini' => 'gemini',
        'legacy-deepseek' => 'deepseek',
        'legacy-openrouter' => 'openrouter',
        'legacy-groq' => 'groq',
        'legacy-xai' => 'xai',
        'legacy-mistral' => 'mistral',
        'legacy-custom' => 'custom',
        _ => null,
      };

  /// Canonical `RoxumModelOption.id` for [modelId] on this connection.
  String modelOptionId(String modelId) {
    final legacyPrefix = legacyModelIdPrefix;
    if (legacyPrefix != null) return '$legacyPrefix:$modelId';
    return '$kind:$id:$modelId';
  }

  /// Returns true if [modelOptionId] belongs to this connection.
  bool matchesModelId(String modelOptionId) {
    if (modelOptionId.startsWith('$kind:$id:')) return true;
    final legacyPrefix = legacyModelIdPrefix;
    if (legacyPrefix != null && modelOptionId.startsWith('$legacyPrefix:')) {
      return true;
    }
    return false;
  }

  /// Masked API key preview suitable for UI cards (never reveals the full key).
  String get maskedApiKey {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) return 'Без ключа';
    if (trimmed.length <= 8) return '••••${trimmed.substring(trimmed.length > 3 ? trimmed.length - 3 : 0)}';
    return '${trimmed.substring(0, 4)}•••${trimmed.substring(trimmed.length - 4)}';
  }

  String get kindLabel => switch (kind) {
        'responses' => 'OpenAI Responses',
        'anthropic' => 'Claude Compatible',
        'gemini' => 'Gemini',
        _ => 'OpenAI Compatible',
      };

  static String effortLabel(String value) => switch (value) {
        'off' => 'выкл',
        'low' => 'низкое',
        'medium' => 'среднее',
        'high' => 'высокое',
        _ => 'авто',
      };

  String get capabilityLine {
    final bits = <String>[
      images ? 'картинки' : 'без картинок',
      tools ? 'инструменты' : 'без инструментов',
      reasoning ? 'мышление ${effortLabel(effort)}' : 'без мышления',
    ];
    return bits.join(' · ');
  }

  AiConnection copyWith({
    String? name,
    String? kind,
    String? baseUrl,
    String? apiKey,
    bool? images,
    bool? tools,
    bool? reasoning,
    String? effort,
    List<String>? models,
    Map<String, RoxumModelMetadata>? modelMetadata,
    bool? discoverAllModels,
  }) {
    return AiConnection(
      id: id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      baseUrl: baseUrl ?? this.baseUrl,
      apiKey: apiKey ?? this.apiKey,
      models: models ?? this.models,
      images: images ?? this.images,
      tools: tools ?? this.tools,
      reasoning: reasoning ?? this.reasoning,
      effort: effort ?? this.effort,
      modelMetadata: modelMetadata ?? this.modelMetadata,
      discoverAllModels: discoverAllModels ?? this.discoverAllModels,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind,
        'baseUrl': baseUrl,
        'apiKey': apiKey,
        'models': models,
        'images': images,
        'tools': tools,
        'reasoning': reasoning,
        'effort': effort,
        if (discoverAllModels) 'discoverAllModels': true,
        if (modelMetadata.isNotEmpty)
          'modelMetadata': {
            for (final e in modelMetadata.entries) e.key: e.value.toJson(),
          },
      };

  factory AiConnection.fromJson(Map<String, dynamic> json) {
    final rawModels = json['models'];
    final models = rawModels is List
        ? rawModels.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];
    final kind = json['kind']?.toString() ?? 'openai';
    final rawMeta = json['modelMetadata'];
    final parsedMeta = <String, RoxumModelMetadata>{};
    if (rawMeta is Map) {
      for (final entry in rawMeta.entries) {
        if (entry.value is Map) {
          parsedMeta[entry.key.toString()] = RoxumModelMetadata.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
    }
    final firstModel = models.isEmpty ? '' : models.first;
    final inferred = infer(kind, firstModel, metadata: parsedMeta[firstModel]);
    final rawEffort = json['effort']?.toString() ?? 'auto';
    return AiConnection(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      kind: kind,
      baseUrl: json['baseUrl']?.toString() ?? '',
      apiKey: json['apiKey']?.toString() ?? '',
      models: models,
      images: json.containsKey('images') ? json['images'] == true : inferred.images,
      tools: json.containsKey('tools') ? json['tools'] == true : inferred.tools,
      reasoning: json.containsKey('reasoning')
          ? json['reasoning'] == true
          : inferred.reasoning,
      effort: efforts.contains(rawEffort) ? rawEffort : 'auto',
      modelMetadata: parsedMeta,
      discoverAllModels: json['discoverAllModels'] == true,
    );
  }

  static List<AiConnection> decode(String raw) {
    if (raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((e) => AiConnection.fromJson(Map<String, dynamic>.from(e)))
          .where((c) => c.baseUrl.trim().isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static String encode(List<AiConnection> list) =>
      jsonEncode(list.map((c) => c.toJson()).toList());

  static AiConnection? findForModel(String? modelId, String json) {
    if (modelId == null || modelId.isEmpty) return null;
    for (final connection in decode(json)) {
      if (connection.matchesModelId(modelId)) {
        return connection;
      }
    }
    return null;
  }

  /// Resolves the connection for [modelId] across both explicit saved
  /// connections and legacy per-vendor API keys.
  static AiConnection? findForModelInSettings(
    String? modelId,
    SettingsState settings,
  ) {
    if (modelId == null || modelId.isEmpty) return null;
    for (final connection in allFromSettings(settings)) {
      if (connection.matchesModelId(modelId)) {
        return connection;
      }
    }
    return null;
  }

  /// Finds an active OpenRouter API key from either explicit connections or
  /// the legacy `openrouterApiKey` field.
  static String findOpenRouterApiKey(SettingsState settings) {
    for (final connection in allFromSettings(settings)) {
      if (connection.baseUrl.toLowerCase().contains('openrouter.ai') &&
          connection.apiKey.trim().isNotEmpty) {
        return connection.apiKey.trim();
      }
    }
    return settings.openrouterApiKey.trim();
  }

  /// Lightweight fingerprint of configured provider endpoints & keys to detect
  /// when live model catalogs need refreshing (e.g. after async keystore load).
  static String credentialsFingerprint(SettingsState settings) {
    final all = allFromSettings(settings);
    return all
        .map(
          (c) =>
              '${c.id}|${c.kind}|${c.baseUrl.trim()}|${c.apiKey.trim().hashCode}|${c.discoverAllModels}|${c.models.length}',
        )
        .join(';');
  }

  static String _normalizeUrl(String url) =>
      url.trim().toLowerCase().replaceAll(RegExp(r'/+$'), '');

  /// Unified list of ALL active connections: explicit saved entries from
  /// `settings.aiConnectionsJson` PLUS any non-duplicated legacy keys entered
  /// in earlier versions of QuantumIDE.
  static List<AiConnection> allFromSettings(SettingsState settings) {
    final explicit = decode(settings.aiConnectionsJson);
    final legacy = fromLegacySettings(settings);
    if (legacy.isEmpty) return explicit;
    if (explicit.isEmpty) return legacy;

    final out = <AiConnection>[...explicit];
    for (final item in legacy) {
      final itemUrl = _normalizeUrl(item.baseUrl);
      final itemKey = item.apiKey.trim();
      final alreadyPresent = explicit.any(
        (e) =>
            e.id == item.id ||
            (_normalizeUrl(e.baseUrl) == itemUrl &&
                e.kind == item.kind &&
                e.apiKey.trim() == itemKey),
      );
      if (!alreadyPresent) {
        out.add(item);
      }
    }
    return out;
  }

  /// Resolve capabilities from live API metadata -> public catalog -> fallback heuristics.
  static ({bool images, bool tools, bool reasoning}) infer(
    String kind,
    String model, {
    RoxumModelMetadata? metadata,
  }) {
    final merged = (metadata ?? const RoxumModelMetadata())
        .mergeWith(ModelMetadataCatalog.instance.lookup(model, provider: kind))
        .mergeWith(RoxumModelMetadata.fallbackHeuristics(model, provider: kind));
    final reasoning = kind == 'responses' || (merged.supportsReasoning ?? false);
    final images =
        !ModelMetadataCatalog.instance.isMarkedNoVision(
          model,
          provider: kind,
        ) &&
        (merged.supportsVision ?? (kind == 'anthropic' || kind == 'gemini'));
    final tools = merged.supportsTools ?? true;
    return (images: images, tools: tools, reasoning: reasoning);
  }

  /// Turns the old per-vendor keys into connections so users who entered keys
  /// in older versions always see, edit, and manage them in the Providers UI.
  static List<AiConnection> fromLegacySettings(SettingsState s) {
    final out = <AiConnection>[];
    void add(
      String id,
      String name,
      String kind,
      String base,
      String key,
      List<String> models, {
      bool allowEmptyKey = false,
    }) {
      final trimmedKey = key.trim();
      final trimmedBase = base.trim();
      if (trimmedBase.isEmpty) return;
      if (trimmedKey.isEmpty && !allowEmptyKey) return;
      final facts = infer(kind, models.isEmpty ? '' : models.first);
      out.add(AiConnection(
        id: id,
        name: name,
        kind: kind,
        baseUrl: trimmedBase,
        apiKey: trimmedKey,
        models: models,
        images: facts.images,
        tools: facts.tools,
        reasoning: facts.reasoning,
        discoverAllModels: true,
      ));
    }

    add(
      'legacy-openrouter',
      'OpenRouter',
      'openai',
      'https://openrouter.ai/api/v1',
      s.openrouterApiKey,
      const [
        'qwen/qwen-2.5-coder-32b-instruct',
        'anthropic/claude-3.5-sonnet',
        'google/gemini-2.5-flash',
        'nvidia/nemotron-3.5-lightning:free',
        'google/gemma-4-31b-it:free',
        'nvidia/nemotron-3.5-super-vl:free',
        'openrouter/free',
      ],
    );
    add(
      'legacy-openai',
      'OpenAI',
      'openai',
      'https://api.openai.com/v1',
      s.openaiApiKey,
      const ['gpt-4o', 'gpt-4o-mini', 'o3-mini'],
    );
    add(
      'legacy-anthropic',
      'Anthropic',
      'anthropic',
      'https://api.anthropic.com',
      s.anthropicApiKey,
      const ['claude-sonnet-4-20250514', 'claude-3-5-haiku-latest'],
    );
    add(
      'legacy-gemini',
      'Gemini',
      'gemini',
      'https://generativelanguage.googleapis.com',
      s.geminiApiKey,
      [s.geminiModel.isEmpty ? 'gemini-2.5-flash' : s.geminiModel],
    );
    add(
      'legacy-deepseek',
      'DeepSeek',
      'openai',
      'https://api.deepseek.com',
      s.deepseekApiKey,
      const ['deepseek-chat', 'deepseek-reasoner'],
    );
    add(
      'legacy-groq',
      'Groq',
      'openai',
      'https://api.groq.com/openai/v1',
      s.groqApiKey,
      const ['llama-3.3-70b-versatile'],
    );
    add(
      'legacy-xai',
      'xAI',
      'openai',
      'https://api.x.ai/v1',
      s.xaiApiKey,
      const ['grok-2-latest'],
    );
    add(
      'legacy-mistral',
      'Mistral',
      'openai',
      'https://api.mistral.ai/v1',
      s.mistralApiKey,
      const ['codestral-latest'],
    );

    final customUrl = s.customApiBaseUrl.trim();
    final customModel = s.customApiModel.trim();
    final customKey = s.customApiKey.trim();
    final hasExplicitCustom = customUrl.isNotEmpty &&
        (customKey.isNotEmpty ||
            customUrl != defaultLocalBaseUrl ||
            (customModel.isNotEmpty && customModel != defaultLocalModel));
    if (hasExplicitCustom) {
      add(
        'legacy-custom',
        'Local / Custom',
        'openai',
        customUrl,
        customKey,
        [if (customModel.isNotEmpty) customModel],
        allowEmptyKey: true,
      );
    }
    return out;
  }
}

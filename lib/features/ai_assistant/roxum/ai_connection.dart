import 'dart:convert';

import 'package:quantum_ide/core/services/settings_service.dart';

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

  static const kinds = ['openai', 'responses', 'anthropic', 'gemini'];
  static const efforts = ['off', 'auto', 'low', 'medium', 'high'];

  String get kindLabel => switch (kind) {
        'responses' => 'Responses API',
        'anthropic' => 'Claude',
        'gemini' => 'Gemini',
        _ => 'OpenAI',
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
    bool? images,
    bool? tools,
    bool? reasoning,
    String? effort,
    List<String>? models,
  }) {
    return AiConnection(
      id: id,
      name: name ?? this.name,
      kind: kind,
      baseUrl: baseUrl,
      apiKey: apiKey,
      models: models ?? this.models,
      images: images ?? this.images,
      tools: tools ?? this.tools,
      reasoning: reasoning ?? this.reasoning,
      effort: effort ?? this.effort,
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
      };

  factory AiConnection.fromJson(Map<String, dynamic> json) {
    final rawModels = json['models'];
    final models = rawModels is List
        ? rawModels.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];
    final kind = json['kind']?.toString() ?? 'openai';
    final inferred = infer(kind, models.isEmpty ? '' : models.first);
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
      if (modelId.startsWith('${connection.kind}:${connection.id}:')) {
        return connection;
      }
    }
    return null;
  }

  /// Guess what a model can do from its id. The user can override the chips.
  static ({bool images, bool tools, bool reasoning}) infer(String kind, String model) {
    final m = model.toLowerCase();
    final reasoning = kind == 'responses' ||
        RegExp(
          r'o1|o3|o4|reasoner|thinking|qwq|\br1\b|deepseek-r|claude|gemini-2\.5|gemini-3|grok-3|grok-4',
        ).hasMatch(m);
    final images = kind == 'anthropic' ||
        kind == 'gemini' ||
        RegExp(
          r'gpt-4o|gpt-4\.1|gpt-5|vision|-vl|pixtral|llava|gemini|claude|grok-2|grok-3|grok-4',
        ).hasMatch(m);
    final tools = !RegExp(r'dall-e|whisper|tts-|embed').hasMatch(m);
    return (images: images, tools: tools, reasoning: reasoning);
  }

  /// Turns the old per-vendor keys into connections the first time the new
  /// screen is opened.
  static List<AiConnection> fromLegacySettings(SettingsState s) {
    final out = <AiConnection>[];
    void add(String id, String name, String kind, String base, String key, List<String> models) {
      if (key.trim().isEmpty && kind != 'openai') return;
      if (key.trim().isEmpty && !base.contains('127.0.0.1') && !base.contains('localhost')) {
        return;
      }
      if (base.trim().isEmpty) return;
      final facts = infer(kind, models.isEmpty ? '' : models.first);
      out.add(AiConnection(
        id: id,
        name: name,
        kind: kind,
        baseUrl: base,
        apiKey: key.trim(),
        models: models,
        images: facts.images,
        tools: facts.tools,
        reasoning: facts.reasoning,
      ));
    }

    add('legacy-openai', 'OpenAI', 'openai', 'https://api.openai.com/v1', s.openaiApiKey, const ['gpt-4o', 'gpt-4o-mini']);
    add('legacy-anthropic', 'Claude', 'anthropic', 'https://api.anthropic.com', s.anthropicApiKey, const ['claude-sonnet-4-20250514']);
    add('legacy-gemini', 'Gemini', 'gemini', 'https://generativelanguage.googleapis.com', s.geminiApiKey, [s.geminiModel.isEmpty ? 'gemini-2.5-flash' : s.geminiModel]);
    add('legacy-deepseek', 'DeepSeek', 'openai', 'https://api.deepseek.com', s.deepseekApiKey, const ['deepseek-chat', 'deepseek-reasoner']);
    add('legacy-openrouter', 'OpenRouter', 'openai', 'https://openrouter.ai/api/v1', s.openrouterApiKey, const ['openrouter/free']);
    add('legacy-groq', 'Groq', 'openai', 'https://api.groq.com/openai/v1', s.groqApiKey, const ['llama-3.3-70b-versatile']);
    add('legacy-xai', 'xAI', 'openai', 'https://api.x.ai/v1', s.xaiApiKey, const ['grok-2-latest']);
    add('legacy-mistral', 'Mistral', 'openai', 'https://api.mistral.ai/v1', s.mistralApiKey, const ['codestral-latest']);
    if (s.customApiModel.trim().isNotEmpty && s.customApiBaseUrl.trim().isNotEmpty) {
      add('legacy-custom', 'Локальный', 'openai', s.customApiBaseUrl.trim(), s.customApiKey, [s.customApiModel.trim()]);
    }
    return out;
  }
}

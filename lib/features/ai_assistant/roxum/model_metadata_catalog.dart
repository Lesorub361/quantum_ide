import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Rich, provider-agnostic capabilities and limits for an AI model.
///
/// Populated directly from provider `/models` responses (OpenRouter, Gemini,
/// Anthropic, Groq, Mistral, Together, Fireworks, Ollama, etc.) and enriched
/// from the public reference catalog when a provider's `/models` endpoint only
/// returns bare model IDs (e.g. OpenAI, DeepSeek, xAI).
class RoxumModelMetadata {
  final int? contextLength;
  final int? maxOutputTokens;
  final bool? supportsVision;
  final bool? supportsAudio;
  final bool? supportsVideo;
  final bool? supportsFiles;
  final bool? supportsImageGen;
  final bool? supportsVideoGen;
  final bool? supportsTools;
  final bool? supportsReasoning;
  final bool? supportsCoding;
  final bool? supportsStructuredOutput;
  final bool? isFree;
  final double? promptPricePerMillion;
  final double? completionPricePerMillion;
  final String? displayName;
  final String? description;
  final String? author;

  const RoxumModelMetadata({
    this.contextLength,
    this.maxOutputTokens,
    this.supportsVision,
    this.supportsAudio,
    this.supportsVideo,
    this.supportsFiles,
    this.supportsImageGen,
    this.supportsVideoGen,
    this.supportsTools,
    this.supportsReasoning,
    this.supportsCoding,
    this.supportsStructuredOutput,
    this.isFree,
    this.promptPricePerMillion,
    this.completionPricePerMillion,
    this.displayName,
    this.description,
    this.author,
  });

  bool get hasAnyData =>
      contextLength != null ||
      maxOutputTokens != null ||
      supportsVision != null ||
      supportsAudio != null ||
      supportsVideo != null ||
      supportsFiles != null ||
      supportsImageGen != null ||
      supportsVideoGen != null ||
      supportsTools != null ||
      supportsReasoning != null ||
      supportsCoding != null ||
      isFree != null ||
      promptPricePerMillion != null ||
      displayName != null;

  /// Merges `this` (higher priority) with [fallback] (lower priority).
  RoxumModelMetadata mergeWith(RoxumModelMetadata? fallback) {
    if (fallback == null) return this;
    return RoxumModelMetadata(
      contextLength: contextLength ?? fallback.contextLength,
      maxOutputTokens: maxOutputTokens ?? fallback.maxOutputTokens,
      supportsVision: supportsVision ?? fallback.supportsVision,
      supportsAudio: supportsAudio ?? fallback.supportsAudio,
      supportsVideo: supportsVideo ?? fallback.supportsVideo,
      supportsFiles: supportsFiles ?? fallback.supportsFiles,
      supportsImageGen: supportsImageGen ?? fallback.supportsImageGen,
      supportsVideoGen: supportsVideoGen ?? fallback.supportsVideoGen,
      supportsTools: supportsTools ?? fallback.supportsTools,
      supportsReasoning: supportsReasoning ?? fallback.supportsReasoning,
      supportsCoding: supportsCoding ?? fallback.supportsCoding,
      supportsStructuredOutput:
          supportsStructuredOutput ?? fallback.supportsStructuredOutput,
      isFree: isFree ?? fallback.isFree,
      promptPricePerMillion:
          promptPricePerMillion ?? fallback.promptPricePerMillion,
      completionPricePerMillion:
          completionPricePerMillion ?? fallback.completionPricePerMillion,
      displayName: (displayName != null && displayName!.isNotEmpty)
          ? displayName
          : fallback.displayName,
      description: (description != null && description!.isNotEmpty)
          ? description
          : fallback.description,
      author: (author != null && author!.isNotEmpty) ? author : fallback.author,
    );
  }

  Map<String, dynamic> toJson() => {
    if (contextLength != null) 'ctx': contextLength,
    if (maxOutputTokens != null) 'out': maxOutputTokens,
    if (supportsVision != null) 'vis': supportsVision,
    if (supportsAudio != null) 'aud': supportsAudio,
    if (supportsVideo != null) 'vid': supportsVideo,
    if (supportsFiles != null) 'fil': supportsFiles,
    if (supportsImageGen != null) 'img': supportsImageGen,
    if (supportsVideoGen != null) 'vgen': supportsVideoGen,
    if (supportsTools != null) 'tls': supportsTools,
    if (supportsReasoning != null) 'rsn': supportsReasoning,
    if (supportsCoding != null) 'cod': supportsCoding,
    if (supportsStructuredOutput != null) 'str': supportsStructuredOutput,
    if (isFree != null) 'free': isFree,
    if (promptPricePerMillion != null) 'pin': promptPricePerMillion,
    if (completionPricePerMillion != null) 'pout': completionPricePerMillion,
    if (displayName != null && displayName!.isNotEmpty) 'name': displayName,
    if (author != null && author!.isNotEmpty) 'auth': author,
  };

  factory RoxumModelMetadata.fromJson(Map<String, dynamic> j) =>
      RoxumModelMetadata(
        contextLength: (j['ctx'] as num?)?.toInt(),
        maxOutputTokens: (j['out'] as num?)?.toInt(),
        supportsVision: j['vis'] as bool?,
        supportsAudio: j['aud'] as bool?,
        supportsVideo: j['vid'] as bool?,
        supportsFiles: j['fil'] as bool?,
        supportsImageGen: j['img'] as bool?,
        supportsVideoGen: j['vgen'] as bool?,
        supportsTools: j['tls'] as bool?,
        supportsReasoning: j['rsn'] as bool?,
        supportsCoding: j['cod'] as bool?,
        supportsStructuredOutput: j['str'] as bool?,
        isFree: j['free'] as bool?,
        promptPricePerMillion: (j['pin'] as num?)?.toDouble(),
        completionPricePerMillion: (j['pout'] as num?)?.toDouble(),
        displayName: j['name']?.toString(),
        author: j['auth']?.toString(),
      );

  static int? _asPositiveInt(dynamic v) {
    if (v == null) return null;
    if (v is num) {
      final n = v.toInt();
      return n > 0 ? n : null;
    }
    final parsed = int.tryParse(v.toString().trim());
    return (parsed != null && parsed > 0) ? parsed : null;
  }

  static double? _asNonNegDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) {
      final d = v.toDouble();
      return d >= 0 ? d : null;
    }
    final parsed = double.tryParse(v.toString().trim());
    return (parsed != null && parsed >= 0) ? parsed : null;
  }

  /// Parses raw JSON returned by any major provider's `/models` endpoint:
  /// OpenRouter, Gemini, Anthropic, Groq, Mistral, Together, Fireworks,
  /// DeepInfra, NVIDIA NIM, vLLM, Ollama, or OpenAI-compatible servers.
  static RoxumModelMetadata parseProviderModelJson(
    Map<dynamic, dynamic> raw, {
    String? providerHint,
  }) {
    final id = (raw['id'] ?? raw['name'] ?? '').toString();
    final cleanId = id.startsWith('models/') ? id.substring(7) : id;
    final lowerId = cleanId.toLowerCase();
    final lowerProvider = (providerHint ?? '').toLowerCase();

    final topProvider = raw['top_provider'] is Map
        ? raw['top_provider'] as Map
        : null;
    final arch = raw['architecture'] is Map
        ? raw['architecture'] as Map
        : null;
    final caps = raw['capabilities'] is Map
        ? raw['capabilities'] as Map
        : null;
    final pricing = raw['pricing'] is Map ? raw['pricing'] as Map : null;

    // 1. Context length across all known API field conventions.
    final contextLength =
        _asPositiveInt(topProvider?['context_length']) ??
        _asPositiveInt(raw['context_length']) ??
        _asPositiveInt(raw['context_window']) ??
        _asPositiveInt(raw['max_context_length']) ??
        _asPositiveInt(raw['inputTokenLimit']) ??
        _asPositiveInt(raw['max_input_tokens']) ??
        _asPositiveInt(raw['max_model_len']) ??
        _asPositiveInt(raw['max_context_tokens']) ??
        _asPositiveInt(raw['n_ctx']);

    // 2. Max output tokens across all known API field conventions.
    final maxOutputTokens =
        _asPositiveInt(topProvider?['max_completion_tokens']) ??
        _asPositiveInt(raw['max_completion_tokens']) ??
        _asPositiveInt(raw['max_output_tokens']) ??
        _asPositiveInt(raw['outputTokenLimit']) ??
        _asPositiveInt(raw['max_tokens']);

    // 3. Input / output modalities (OpenRouter, xAI, Ollama, OpenAI-compat).
    Set<String> extractModalities(dynamic list) {
      if (list is! List) return const {};
      return list.map((e) => e.toString().toLowerCase().trim()).toSet();
    }

    var inputMods = extractModalities(
      arch?['input_modalities'] ?? raw['input_modalities'],
    );
    var outputMods = extractModalities(
      arch?['output_modalities'] ?? raw['output_modalities'],
    );

    final modalityStr = arch?['modality']?.toString().toLowerCase() ?? '';
    if (inputMods.isEmpty && modalityStr.contains('->')) {
      final parts = modalityStr.split('->');
      inputMods = parts.first
          .split('+')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toSet();
      if (outputMods.isEmpty && parts.length > 1) {
        outputMods = parts[1]
            .split('+')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toSet();
      }
    }

    bool? supportsVision;
    bool? supportsAudio;
    bool? supportsVideo;
    bool? supportsFiles;
    bool? supportsImageGen;
    bool? supportsVideoGen;

    if (inputMods.isNotEmpty) {
      supportsVision = inputMods.contains('image');
      supportsAudio = inputMods.contains('audio');
      supportsVideo = inputMods.contains('video');
      supportsFiles = inputMods.contains('file') || inputMods.contains('pdf');
    }
    if (outputMods.isNotEmpty) {
      supportsImageGen = outputMods.contains('image');
      supportsVideoGen = outputMods.contains('video');
    }

    // Provider-specific capability maps (Mistral, Anthropic, custom servers).
    if (caps != null) {
      if (caps['vision'] is bool) supportsVision = caps['vision'] as bool;
      if (caps['image_input'] is bool) {
        supportsVision = caps['image_input'] as bool;
      } else if (caps['image_input'] is Map &&
          caps['image_input']['supported'] is bool) {
        supportsVision = caps['image_input']['supported'] as bool;
      }
      if (caps['pdf_input'] is bool) {
        supportsFiles = caps['pdf_input'] as bool;
      } else if (caps['pdf_input'] is Map &&
          caps['pdf_input']['supported'] is bool) {
        supportsFiles = caps['pdf_input']['supported'] as bool;
      }
    }
    if (raw['supports_vision'] is bool) {
      supportsVision = raw['supports_vision'] as bool;
    }
    if (raw['supports_image_input'] is bool) {
      supportsVision = raw['supports_image_input'] as bool;
    }

    // 4. Supported parameters (OpenRouter: tools, reasoning, structured_outputs).
    final supportedParams = <String>{
      if (raw['supported_parameters'] is List)
        for (final p in raw['supported_parameters'] as List)
          p.toString().toLowerCase().trim(),
    };

    bool? supportsTools;
    bool? supportsReasoning;
    bool? supportsStructuredOutput;

    if (supportedParams.isNotEmpty) {
      supportsTools =
          supportedParams.contains('tools') ||
          supportedParams.contains('tool_choice');
      supportsReasoning =
          supportedParams.contains('reasoning') ||
          supportedParams.contains('include_reasoning') ||
          supportedParams.contains('reasoning_effort');
      supportsStructuredOutput =
          supportedParams.contains('structured_outputs') ||
          supportedParams.contains('response_format');
    }

    if (caps != null) {
      if (caps['function_calling'] is bool) {
        supportsTools = caps['function_calling'] as bool;
      }
      if (caps['tools'] is bool) {
        supportsTools = caps['tools'] as bool;
      }
      if (caps['reasoning'] is bool) {
        supportsReasoning = caps['reasoning'] as bool;
      }
      if (caps['thinking'] is bool) {
        supportsReasoning = caps['thinking'] as bool;
      } else if (caps['thinking'] is Map &&
          caps['thinking']['supported'] is bool) {
        supportsReasoning = caps['thinking']['supported'] as bool;
      }
    }

    // Ollama capabilities array (e.g. ['completion', 'vision', 'tools', 'thinking'])
    if (raw['capabilities'] is List) {
      final list = (raw['capabilities'] as List)
          .map((e) => e.toString().toLowerCase())
          .toSet();
      if (list.contains('vision')) supportsVision = true;
      if (list.contains('tools')) supportsTools = true;
      if (list.contains('thinking') || list.contains('reasoning')) {
        supportsReasoning = true;
      }
    }

    // Gemini `/v1beta/models` fields (`thinking`, `supportedGenerationMethods`).
    if (raw['thinking'] is bool) {
      supportsReasoning = raw['thinking'] as bool;
    }
    if (raw['supportedGenerationMethods'] is List) {
      final methods = (raw['supportedGenerationMethods'] as List)
          .map((e) => e.toString())
          .toSet();
      if (methods.contains('generateContent') && lowerId.contains('gemini')) {
        supportsTools ??= true;
        if (!lowerId.contains('embedding') && !lowerId.contains('aqa')) {
          supportsVision ??= true;
          supportsAudio ??=
              lowerId.contains('gemini-1.5') ||
              lowerId.contains('gemini-2') ||
              lowerId.contains('gemini-3');
          supportsVideo ??=
              lowerId.contains('gemini-1.5') ||
              lowerId.contains('gemini-2') ||
              lowerId.contains('gemini-3');
          supportsFiles ??= true;
        }
      }
    }

    // 5. Pricing & free tier detection.
    double? promptPricePerMillion;
    double? completionPricePerMillion;
    bool? isFree;
    if (pricing != null) {
      final promptPerTok = _asNonNegDouble(pricing['prompt']);
      final completionPerTok = _asNonNegDouble(pricing['completion']);
      if (promptPerTok != null) {
        promptPricePerMillion = promptPerTok * 1000000.0;
      }
      if (completionPerTok != null) {
        completionPricePerMillion = completionPerTok * 1000000.0;
      }
      if (promptPerTok != null && completionPerTok != null) {
        isFree = promptPerTok == 0 && completionPerTok == 0;
      } else if (promptPerTok != null) {
        isFree = promptPerTok == 0;
      }
    }
    if (lowerId.contains(':free')) {
      isFree = true;
    }

    // 6. Display name, description, author & coding capability.
    final displayName =
        raw['displayName']?.toString() ??
        raw['display_name']?.toString() ??
        raw['name']?.toString();
    final description = raw['description']?.toString();

    String? author;
    if (cleanId.contains('/')) {
      author = cleanId.split('/').first.replaceFirst(RegExp(r'^~+'), '');
    } else if (raw['owned_by'] != null) {
      final ob = raw['owned_by'].toString().trim();
      if (ob.isNotEmpty && ob != 'system' && ob != 'library') {
        author = ob;
      }
    } else if (lowerProvider.isNotEmpty) {
      author = lowerProvider;
    }

    final supportsCoding = inferSupportsCoding(
      cleanId,
      description: description,
      supportsTools: supportsTools,
      supportsImageGen: supportsImageGen,
      supportsVideoGen: supportsVideoGen,
    );

    return RoxumModelMetadata(
      contextLength: contextLength,
      maxOutputTokens: maxOutputTokens,
      supportsVision: supportsVision,
      supportsAudio: supportsAudio,
      supportsVideo: supportsVideo,
      supportsFiles: supportsFiles,
      supportsImageGen: supportsImageGen,
      supportsVideoGen: supportsVideoGen,
      supportsTools: supportsTools,
      supportsReasoning: supportsReasoning,
      supportsCoding: supportsCoding,
      supportsStructuredOutput: supportsStructuredOutput,
      isFree: isFree,
      promptPricePerMillion: promptPricePerMillion,
      completionPricePerMillion: completionPricePerMillion,
      displayName: (displayName != null && !displayName.startsWith('models/'))
          ? displayName
          : null,
      description: description,
      author: author,
    );
  }

  /// Determines whether a model is well-suited / explicitly designed for coding.
  static bool? inferSupportsCoding(
    String modelId, {
    String? description,
    bool? supportsTools,
    bool? supportsImageGen,
    bool? supportsVideoGen,
  }) {
    final m = modelId.toLowerCase();
    if (supportsImageGen == true ||
        supportsVideoGen == true ||
        m.contains('embed') ||
        m.contains('whisper') ||
        m.contains('tts') ||
        m.contains('moderation') ||
        m.contains('dall-e') ||
        m.contains('imagen') ||
        m.contains('flux')) {
      return false;
    }
    const strongCodingMarkers = [
      'coder',
      'codestral',
      'devstral',
      'codex',
      'starcoder',
      'swe',
      'code-',
      '-code',
      'claude',
      'gpt-5',
      'gpt-4.1',
      'gpt-4o',
      'o3',
      'o4',
      'deepseek',
      'gemini-2.5',
      'gemini-3',
      'qwen3',
      'qwen-2.5',
      'muse-spark',
      'muse-ember',
      'muse-wonder',
      'kimi-k2',
      'kimi-k3',
      'glm-4.5',
      'glm-4.6',
      'glm-5',
      'grok-3',
      'grok-4',
      'grok-code',
      'minimax-m',
      'nemotron',
      'llama-4',
    ];
    if (strongCodingMarkers.any(m.contains)) return true;

    if (description != null && description.isNotEmpty) {
      final d = description.toLowerCase();
      if (d.contains('coding') ||
          d.contains('software engineering') ||
          d.contains('code generation') ||
          d.contains('programming') ||
          d.contains('agentic')) {
        return true;
      }
    }
    return supportsTools == true ? true : null;
  }

  /// Up-to-date offline fallback heuristics (used ONLY when neither the
  /// provider API nor the public reference catalog has an entry for a model).
  static RoxumModelMetadata fallbackHeuristics(
    String modelId, {
    String provider = '',
    bool isLocal = false,
  }) {
    final m = modelId.toLowerCase();
    final isEmbed = m.contains('embed') || m.contains('rerank');
    final isImg = const [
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
      '-image',
    ].any(m.contains);
    final isVid = const [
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
    ].any(m.contains);

    int context;
    int maxOut = 16384;
    if (m.contains('muse-ember') ||
        m.contains('muse-spark') ||
        m.contains('muse-wonder')) {
      context = 1048576;
      maxOut = 65536;
    } else if (m.contains('gemini-2') ||
        m.contains('gemini-3') ||
        m.contains('gemini-1.5') ||
        m.contains('gpt-4.1') ||
        m.contains('gpt-5') ||
        m.contains('llama-4')) {
      context = 1048576;
      maxOut = 65536;
    } else if (m.contains('claude-sonnet-4.5') ||
        m.contains('claude-sonnet-4.6') ||
        m.contains('claude-opus-4.6') ||
        m.contains('claude-4.5') ||
        m.contains('claude-4.6')) {
      context = 1000000;
      maxOut = 64000;
    } else if (m.contains('claude')) {
      context = 200000;
      maxOut = 64000;
    } else if (m.contains('grok-4') ||
        m.contains('codestral') ||
        m.contains('devstral') ||
        m.contains('kimi-k2') ||
        m.contains('kimi-k3')) {
      context = 256000;
      maxOut = 32768;
    } else if (m.contains('o1') || m.contains('o3') || m.contains('o4')) {
      context = 200000;
      maxOut = 100000;
    } else if (m.contains('deepseek-r1-0528') || m.contains('deepseek-v3.2')) {
      context = 163840;
      maxOut = 32768;
    } else if (m.contains('gemma-3') || m.contains('gemma-4')) {
      context = 131072;
      maxOut = 8192;
    } else if (m.contains('gemma')) {
      context = 8192;
      maxOut = 4096;
    } else if (m.contains('llama') ||
        m.contains('qwen') ||
        m.contains('deepseek') ||
        m.contains('mistral') ||
        m.contains('magistral') ||
        m.contains('nemotron') ||
        m.contains('grok') ||
        m.contains('gpt-4') ||
        m.contains('glm-4') ||
        m.contains('glm-5') ||
        m.contains('minimax') ||
        m.contains('muse-glimmer')) {
      context = 131072;
    } else {
      context = isLocal ? 32768 : 131072;
    }

    final isFreeRoute = m.contains(':free');
    final vision = const [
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
      'grok-2',
      'grok-3',
      'grok-4',
      'kimi-k2.5',
      'kimi-k3',
    ].any(m.contains) ||
        (!isFreeRoute &&
            const [
              'muse-ember',
              'muse-spark',
              'muse-wonder',
              'muse-glimmer',
            ].any(m.contains));

    final reasoning = const [
      'reasoner',
      'reasoning',
      'thinking',
      'qwq',
      'deepseek-r1',
      'magistral',
      '-r1',
      'o1',
      'o3',
      'o4',
      'claude-3.7',
      'claude-sonnet-4',
      'claude-opus-4',
      'gemini-2.5',
      'gemini-3',
      'muse-ember',
      'muse-spark',
      'muse-wonder',
      'grok-3',
      'grok-4',
    ].any(m.contains);

    final audio =
        m.contains('gemini-2') ||
        m.contains('gemini-3') ||
        m.contains('muse-ember') ||
        m.contains('muse-wonder') ||
        m.contains('audio');
    final video =
        m.contains('gemini-2') ||
        m.contains('gemini-3') ||
        m.contains('muse-ember') ||
        m.contains('muse-spark') ||
        m.contains('muse-wonder');
    final files =
        m.contains('claude') ||
        m.contains('gemini') ||
        m.contains('gpt-4.1') ||
        m.contains('gpt-5') ||
        m.contains('muse-');
    final tools = !isImg && !isVid && !isEmbed;
    final coding = inferSupportsCoding(
      modelId,
      supportsTools: tools,
      supportsImageGen: isImg,
      supportsVideoGen: isVid,
    );

    return RoxumModelMetadata(
      contextLength: context,
      maxOutputTokens: maxOut,
      supportsVision: vision,
      supportsAudio: audio,
      supportsVideo: video,
      supportsFiles: files,
      supportsImageGen: isImg,
      supportsVideoGen: isVid,
      supportsTools: tools,
      supportsReasoning: reasoning,
      supportsCoding: coding ?? false,
      isFree: m.contains(':free') || isLocal,
    );
  }
}

/// Shared reference catalog of model metadata across all providers.
///
/// Downloads OpenRouter's public `/api/v1/models` catalog (no API key required,
/// 450+ models across OpenAI, Anthropic, Google, Meta, DeepSeek, xAI, Mistral,
/// Qwen, Moonshot, Z.ai, NVIDIA, etc.), persists a compact JSON snapshot to
/// `SharedPreferences` for instant offline startup, and merges direct provider
/// API responses on top so every provider shows accurate context windows and
/// real capabilities.
class ModelMetadataCatalog {
  ModelMetadataCatalog._();
  static final ModelMetadataCatalog instance = ModelMetadataCatalog._();

  static const _prefsDataKey = 'roxum_model_metadata_catalog_v1';
  static const _prefsFetchedAtKey = 'roxum_model_metadata_catalog_ts_v1';
  static const _prefsNoVisionKey = 'roxum_model_no_vision_v1';
  static const _cacheTtl = Duration(hours: 12);

  /// Indexed by canonical lowercase model IDs (both full `vendor/model` and
  /// short `model` keys).
  final Map<String, RoxumModelMetadata> _byExactId = {};
  final Map<String, RoxumModelMetadata> _byShortId = {};

  /// Runtime overrides populated when a provider explicitly rejects image
  /// input (e.g. HTTP 404 "No endpoints found that support image input").
  final Set<String> _noVisionIds = {};

  bool _loadedFromPrefs = false;
  Future<bool>? _inFlight;
  final List<void Function()> _listeners = [];

  int get size => _byExactId.length;

  void addListener(void Function() listener) {
    if (!_listeners.contains(listener)) _listeners.add(listener);
  }

  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  void _notify() {
    for (final fn in List<void Function()>.from(_listeners)) {
      try {
        fn();
      } catch (_) {}
    }
  }

  /// Registers a single model entry (from a live provider `/models` fetch).
  void put(String modelId, RoxumModelMetadata meta, {bool notify = false}) {
    if (!meta.hasAnyData) return;
    final key = _cleanKey(modelId);
    if (key.isEmpty) return;

    final existing = _byExactId[key];
    final merged = existing == null ? meta : meta.mergeWith(existing);
    _byExactId[key] = merged;

    final baseKey = _stripVariantSuffix(key);
    if (baseKey != key && !_byExactId.containsKey(baseKey)) {
      _byExactId[baseKey] = merged;
    }

    final shortKey = _shortId(key);
    if (shortKey.isNotEmpty) {
      final existingShort = _byShortId[shortKey];
      // Prefer canonical (non-:free/:batch) entries for bare short-id lookup.
      if (existingShort == null || !key.contains(':')) {
        _byShortId[shortKey] = existingShort == null
            ? merged
            : merged.mergeWith(existingShort);
      }
    }

    if (notify) _notify();
  }

  /// Ingests an OpenRouter `/api/v1/models` `data` array into the catalog and
  /// persists a compact snapshot to disk.
  void ingestOpenRouterList(List<dynamic> data, {bool persist = true}) {
    var added = 0;
    for (final item in data) {
      if (item is! Map || item['id'] == null) continue;
      final id = item['id'].toString();
      final meta = RoxumModelMetadata.parseProviderModelJson(
        item,
        providerHint: 'openrouter',
      );
      if (meta.hasAnyData) {
        put(id, meta);
        added++;
      }
    }
    if (added > 0) {
      _notify();
      if (persist) {
        unawaited(_saveToPrefs());
      }
    }
  }

  /// Loads cached catalog from disk immediately and refreshes from OpenRouter's
  /// public `/api/v1/models` endpoint if stale or empty.
  Future<bool> ensureLoaded({bool forceRefresh = false}) {
    if (_inFlight != null && !forceRefresh) return _inFlight!;
    final future = _ensureLoadedInternal(forceRefresh: forceRefresh);
    _inFlight = future;
    future.whenComplete(() {
      if (identical(_inFlight, future)) _inFlight = null;
    });
    return future;
  }

  Future<bool> _ensureLoadedInternal({required bool forceRefresh}) async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {}

    if (!_loadedFromPrefs && prefs != null) {
      _loadedFromPrefs = true;
      final savedNoVision = prefs.getStringList(_prefsNoVisionKey);
      if (savedNoVision != null && savedNoVision.isNotEmpty) {
        _noVisionIds.addAll(savedNoVision.where((e) => e.trim().isNotEmpty));
      }
      final raw = prefs.getString(_prefsDataKey);
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map) {
            for (final entry in decoded.entries) {
              if (entry.value is Map) {
                put(
                  entry.key.toString(),
                  RoxumModelMetadata.fromJson(
                    Map<String, dynamic>.from(entry.value as Map),
                  ),
                );
              }
            }
            if (_byExactId.isNotEmpty) _notify();
          }
        } catch (_) {}
      }
    }

    if (!forceRefresh && _byExactId.isNotEmpty && prefs != null) {
      final ts = prefs.getInt(_prefsFetchedAtKey) ?? 0;
      if (ts > 0) {
        final age = DateTime.now().difference(
          DateTime.fromMillisecondsSinceEpoch(ts),
        );
        if (age < _cacheTtl) return true;
      }
    }

    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 12),
        ),
      );
      final res = await dio.get<dynamic>('https://openrouter.ai/api/v1/models');
      final status = res.statusCode ?? 0;
      if (status >= 200 && status < 300) {
        final decoded = res.data is String
            ? jsonDecode(res.data as String)
            : res.data;
        if (decoded is Map && decoded['data'] is List) {
          ingestOpenRouterList(decoded['data'] as List, persist: true);
          return true;
        }
      }
    } catch (_) {
      // Offline or blocked: rely on disk cache / heuristics silently.
    }
    return _byExactId.isNotEmpty;
  }

  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final compact = <String, dynamic>{};
      for (final e in _byExactId.entries) {
        compact[e.key] = e.value.toJson();
      }
      await prefs.setString(_prefsDataKey, jsonEncode(compact));
      await prefs.setInt(
        _prefsFetchedAtKey,
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (_) {}
  }

  /// Returns true if a previous runtime request proved [modelId] rejects images.
  bool isMarkedNoVision(String modelId, {String provider = ''}) {
    if (_noVisionIds.isEmpty) return false;
    final clean = _cleanKey(modelId);
    if (clean.isEmpty) return false;
    final p = provider.trim().toLowerCase();
    if (p.isNotEmpty && _noVisionIds.contains('$p|$clean')) return true;
    return _noVisionIds.contains(clean);
  }

  /// Persists a runtime override marking [modelId] as non-vision after a
  /// provider rejects image input (overrides stale catalog/heuristic flags).
  void markNoVision(String modelId, {String provider = ''}) {
    final clean = _cleanKey(modelId);
    if (clean.isEmpty) return;
    final p = provider.trim().toLowerCase();
    final key = p.isNotEmpty ? '$p|$clean' : clean;
    if (_noVisionIds.add(key)) {
      _notify();
      unawaited(_saveNoVisionToPrefs());
    }
  }

  Future<void> _saveNoVisionToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsNoVisionKey, _noVisionIds.toList());
    } catch (_) {}
  }

  /// Looks up rich metadata for [modelId] from any provider using exact match,
  /// variant stripping (`:free`, `:beta`, `:thinking`, ...), provider prefix
  /// mapping (`gpt-4.1` -> `openai/gpt-4.1`), dot/dash normalization
  /// (`claude-sonnet-4-6` <-> `claude-sonnet-4.6`), and date/version stripping.
  RoxumModelMetadata? lookup(String modelId, {String provider = ''}) {
    final blockedVision = isMarkedNoVision(modelId, provider: provider);
    if (_byExactId.isEmpty && _byShortId.isEmpty && !blockedVision) return null;
    RoxumModelMetadata? wrap(RoxumModelMetadata? hit) => blockedVision
        ? const RoxumModelMetadata(supportsVision: false).mergeWith(hit)
        : hit;

    final clean = _cleanKey(modelId);
    if (clean.isEmpty) return wrap(null);

    // 1. Exact ID match.
    final exact = _byExactId[clean];
    if (exact != null) return wrap(exact);

    // 2. Strip OpenRouter routing/tier suffix (:free, :beta, :extended, :batch, etc.)
    final noVariant = _stripVariantSuffix(clean);
    if (noVariant != clean) {
      final hit = _byExactId[noVariant];
      if (hit != null) return wrap(hit);
    }

    // 3. Try canonical provider prefixes when modelId is bare (e.g. `gpt-4.1`).
    final candidates = <String>{clean, noVariant};
    final dotNorm = _normalizeDotsAndDashes(noVariant);
    candidates.add(dotNorm);

    // Strip date suffixes like -20250514, -2025-04-14, -0528, -latest, -preview.
    final dateStripped = _stripDateAndTagSuffix(noVariant);
    candidates.add(dateStripped);
    candidates.add(_normalizeDotsAndDashes(dateStripped));

    // Strip trailing minor version (e.g. meta/muse-ember-1.1 -> meta/muse-ember).
    final minorStripped = noVariant.replaceFirst(RegExp(r'-\d+\.\d+$'), '');
    if (minorStripped != noVariant) candidates.add(minorStripped);

    // Check full-ID map across candidates and inferred vendor prefixes.
    final vendorPrefixes = _inferVendorPrefixes(clean, provider);
    for (final c in candidates) {
      final direct = _byExactId[c];
      if (direct != null) return wrap(direct);
      if (!c.contains('/')) {
        for (final vp in vendorPrefixes) {
          final prefixed = _byExactId['$vp/$c'];
          if (prefixed != null) return wrap(prefixed);
        }
      }
    }

    // 4. Short-ID lookup (matches `openai/gpt-4.1` when user has `gpt-4.1` or vice versa).
    for (final c in candidates) {
      final short = _shortId(c);
      final hit = _byShortId[short];
      if (hit != null) return wrap(hit);
    }

    return wrap(null);
  }

  /// Clears in-memory entries (for unit tests).
  void clearForTesting() {
    _byExactId.clear();
    _byShortId.clear();
    _noVisionIds.clear();
    _loadedFromPrefs = false;
  }

  static String _cleanKey(String raw) {
    var s = raw.trim().toLowerCase();
    if (s.startsWith('models/')) s = s.substring(7);
    // Strip OpenRouter's leading `~` mirror marker (e.g. `~anthropic/...`).
    s = s.replaceFirst(RegExp(r'^~+'), '');
    return s;
  }

  static String _stripVariantSuffix(String key) {
    final colon = key.indexOf(':');
    return colon > 0 ? key.substring(0, colon) : key;
  }

  static String _shortId(String key) {
    final noVar = _stripVariantSuffix(key);
    final slash = noVar.lastIndexOf('/');
    return slash >= 0 ? noVar.substring(slash + 1) : noVar;
  }

  /// Anthropic uses `claude-sonnet-4-6` while OpenRouter uses `claude-sonnet-4.6`.
  static String _normalizeDotsAndDashes(String s) {
    return s.replaceAllMapped(
      RegExp(r'(\d)-(\d)(?=$|[^0-9])'),
      (m) => '${m[1]}.${m[2]}',
    );
  }

  static String _stripDateAndTagSuffix(String s) {
    return s
        .replaceFirst(RegExp(r'-\d{8}$'), '')
        .replaceFirst(RegExp(r'-\d{4}-\d{2}-\d{2}$'), '')
        .replaceFirst(RegExp(r'-(?:latest|preview|exp|beta)$'), '');
  }

  static List<String> _inferVendorPrefixes(String modelId, String provider) {
    final p = provider.toLowerCase();
    final out = <String>[];
    if (p.contains('openai')) out.add('openai');
    if (p.contains('anthropic') || p.contains('claude')) out.add('anthropic');
    if (p.contains('gemini') || p.contains('google')) out.add('google');
    if (p.contains('deepseek')) out.add('deepseek');
    if (p.contains('xai') || p.contains('grok')) out.add('x-ai');
    if (p.contains('mistral')) out.add('mistralai');
    if (p.contains('nvidia')) out.add('nvidia');
    if (p.contains('qwen') || p.contains('alibaba')) out.add('qwen');
    if (p.contains('moonshot') || p.contains('kimi')) out.add('moonshotai');
    if (p.contains('zhipu') || p.contains('glm') || p.contains('z.ai')) {
      out.add('z-ai');
    }

    if (modelId.startsWith('gpt-') ||
        modelId.startsWith('o1') ||
        modelId.startsWith('o3') ||
        modelId.startsWith('o4') ||
        modelId.startsWith('chatgpt')) {
      out.add('openai');
    } else if (modelId.startsWith('claude')) {
      out.add('anthropic');
    } else if (modelId.startsWith('gemini') || modelId.startsWith('gemma')) {
      out.add('google');
    } else if (modelId.startsWith('deepseek')) {
      out.add('deepseek');
    } else if (modelId.startsWith('grok')) {
      out.add('x-ai');
    } else if (modelId.startsWith('llama') || modelId.startsWith('meta-llama')) {
      out.addAll(const ['meta-llama', 'meta']);
    } else if (modelId.startsWith('muse')) {
      out.add('meta');
    } else if (modelId.startsWith('qwen') || modelId.startsWith('qwq')) {
      out.add('qwen');
    } else if (modelId.startsWith('mistral') ||
        modelId.startsWith('codestral') ||
        modelId.startsWith('devstral') ||
        modelId.startsWith('pixtral') ||
        modelId.startsWith('magistral')) {
      out.add('mistralai');
    }
    return out.toSet().toList();
  }
}

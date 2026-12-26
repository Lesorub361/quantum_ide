import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_builtin_ai/flutter_edge_ai_builtin_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';
import 'package:quantum_ide/features/providers/domain/ai_provider.dart';

/// Unified bridge for Google's on-device AI engines inside Quantum IDE:
/// - **LiteRT-LM** (`.litertlm`, OpenCL GPU / CPU / NPU — Gemma 4 E2B, Qwen2.5, Qwen3, DeepSeek-R1)
/// - **Built-in System AI** (Gemini Nano via Android AICore / ML Kit GenAI,
///   Apple Foundation Models, Windows AI Foundry, Chrome Prompt API).
class EdgeAiService {
  EdgeAiService._();
  static final EdgeAiService instance = EdgeAiService._();

  bool _initialized = false;
  String? _initError;

  InferenceModel? _activeModel;
  String? _loadedModelId;
  String? _loadedModelName;
  String? _loadedEngineLabel;
  String? _activeBackendLabel;
  bool _isGenerating = false;

  BuiltInAiAvailability? _lastBuiltInAvailability;
  String? _lastLoadError;

  String? get initError => _initError;
  String? get loadedModelId => _loadedModelId;
  String? get loadedModelName => _loadedModelName;
  String? get loadedEngineLabel => _loadedEngineLabel;
  String? get activeBackendLabel => _activeBackendLabel;
  bool get isGenerating => _isGenerating;
  String? get lastLoadError => _lastLoadError;
  BuiltInAiAvailability? get lastBuiltInAvailability => _lastBuiltInAvailability;
  bool get isBuiltInReady =>
      _lastBuiltInAvailability == BuiltInAiAvailability.available;

  /// Registers both `BuiltInAiEngine` and `LiteRtLmEngine` lazily once.
  Future<bool> ensureInitialized() async {
    if (_initialized) return true;
    try {
      await FlutterEdgeAi.initialize(
        inferenceEngines: const [
          BuiltInAiEngine(),
          LiteRtLmEngine(),
        ],
      );
      _initialized = true;
      _initError = null;
      return true;
    } catch (e) {
      _initError = e.toString();
      return false;
    }
  }

  /// Safely probes OS built-in AI (Gemini Nano / AICore, Apple FM, Windows AI, Chrome Prompt API).
  Future<BuiltInAiAvailability> probeBuiltInAi({
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final ok = await ensureInitialized();
    if (!ok) {
      _lastBuiltInAvailability = BuiltInAiAvailability.unavailableOther;
      return _lastBuiltInAvailability!;
    }
    try {
      BuiltInAi.debugProbeTimeout = timeout;
      final status = await BuiltInAi.availability().timeout(
        timeout + const Duration(seconds: 1),
        onTimeout: () => BuiltInAiAvailability.unavailableOther,
      );
      _lastBuiltInAvailability = status;
      return status;
    } catch (_) {
      _lastBuiltInAvailability = BuiltInAiAvailability.unavailableOther;
      return _lastBuiltInAvailability!;
    }
  }

  String describeBuiltInAvailability(BuiltInAiAvailability? status) {
    return switch (status) {
      BuiltInAiAvailability.available =>
        'Готов к работе (0 МБ скачивания · AICore / OS AI)',
      BuiltInAiAvailability.downloadable =>
        'Поддерживается — система может скачать веса (нажмите «Загрузить»)',
      BuiltInAiAvailability.downloading => 'Система скачивает веса Gemini Nano…',
      BuiltInAiAvailability.unavailableDeviceUnsupported =>
        'Не поддерживается этим устройством (нужен Pixel / флагман с AICore, iPhone 15 Pro+ или Copilot+ PC)',
      BuiltInAiAvailability.unavailableOsTooOld =>
        'Версия ОС слишком старая для встроенной модели',
      _ =>
        'Не проверено или недоступно в текущей системе',
    };
  }

  ModelType inferModelType(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('gemma-4') || lower.contains('gemma4')) {
      return ModelType.gemma4;
    }
    if (lower.contains('gemma')) return ModelType.gemmaIt;
    if (lower.contains('deepseek')) return ModelType.deepSeek;
    if (lower.contains('qwen3.5') || lower.contains('qwen3_5')) {
      return ModelType.qwen35;
    }
    if (lower.contains('qwen3')) return ModelType.qwen3;
    if (lower.contains('qwen')) return ModelType.qwen;
    if (lower.contains('llama')) return ModelType.llama;
    if (lower.contains('phi')) return ModelType.phi;
    return ModelType.general;
  }

  String _formatBackend(PreferredBackend? backend) => switch (backend) {
        PreferredBackend.gpu => 'GPU (OpenCL/Vulkan/Metal)',
        PreferredBackend.npu => 'NPU',
        PreferredBackend.cpu => 'CPU',
        null => 'Auto',
      };

  /// Loads a `.litertlm` model file (tries GPU first when [preferGpu] is true,
  /// then safely falls back to CPU if the mobile OpenCL driver refuses it).
  Future<bool> loadLiteRtModel(
    LocalModelInfo model, {
    bool preferGpu = true,
  }) async {
    _lastLoadError = null;
    if (kIsWeb) {
      _lastLoadError = 'Локальные файлы .litertlm поддерживаются на Android и Desktop.';
      return false;
    }
    final ok = await ensureInitialized();
    if (!ok) {
      _lastLoadError = 'Не удалось инициализировать LiteRT-LM: $_initError';
      return false;
    }

    await unload();

    final effectivePath = model.effectiveFilePath;
    final modelType = inferModelType(model.name);
    final maxTokens = model.contextSize.clamp(512, 8192);
    final supportImage = model.isVision;

    try {
      await FlutterEdgeAi.installModel(
        modelType: modelType,
        fileType: ModelFileType.litertlm,
      ).fromFile(effectivePath).install();

      InferenceModel loaded;
      if (preferGpu) {
        try {
          loaded = await FlutterEdgeAi.getActiveModel(
            maxTokens: maxTokens,
            preferredBackend: PreferredBackend.gpu,
            supportImage: supportImage,
          );
        } catch (_) {
          // Graceful CPU fallback on MediaTek/mid-range devices where OpenCL fails.
          loaded = await FlutterEdgeAi.getActiveModel(
            maxTokens: maxTokens,
            preferredBackend: PreferredBackend.cpu,
            supportImage: supportImage,
          );
        }
      } else {
        loaded = await FlutterEdgeAi.getActiveModel(
          maxTokens: maxTokens,
          preferredBackend: PreferredBackend.cpu,
          supportImage: supportImage,
        );
      }

      _activeModel = loaded;
      _loadedModelId = model.id;
      _loadedModelName = model.name;
      _loadedEngineLabel = 'LiteRT-LM';
      _activeBackendLabel = _formatBackend(loaded.activeBackend);
      return true;
    } catch (e) {
      _lastLoadError = 'Ошибка загрузки LiteRT-LM: $e';
      return false;
    }
  }

  /// Prepares and activates the built-in OS model (Gemini Nano / AICore etc.).
  Future<bool> loadBuiltInAi(LocalModelInfo model) async {
    _lastLoadError = null;
    final spec = BuiltInAiModels.forCurrentPlatform;
    if (spec == null) {
      _lastLoadError = 'На этой платформе нет встроенной системной ИИ-модели.';
      return false;
    }
    final status = await probeBuiltInAi();
    if (status != BuiltInAiAvailability.available &&
        status != BuiltInAiAvailability.downloadable &&
        status != BuiltInAiAvailability.downloading) {
      _lastLoadError = describeBuiltInAvailability(status);
      return false;
    }

    await unload();
    try {
      await BuiltInAi.ensureReady(timeout: const Duration(minutes: 5));
      _lastBuiltInAvailability = BuiltInAiAvailability.available;
      await FlutterEdgeAi.installModel(
        modelType: spec.modelType,
        fileType: ModelFileType.builtIn,
      ).fromBundled(spec.name).install();

      final loaded = await FlutterEdgeAi.getActiveModel(maxTokens: 2048);
      _activeModel = loaded;
      _loadedModelId = model.id;
      _loadedModelName = 'Gemini Nano (OS)';
      _loadedEngineLabel = 'System AI';
      _activeBackendLabel = 'OS / NPU';
      return true;
    } catch (e) {
      _lastLoadError = 'Ошибка запуска системной модели: $e';
      return false;
    }
  }

  Future<void> unload() async {
    final prev = _activeModel;
    _activeModel = null;
    _loadedModelId = null;
    _loadedModelName = null;
    _loadedEngineLabel = null;
    _activeBackendLabel = null;
    _isGenerating = false;
    if (prev != null) {
      try {
        await prev.close();
      } catch (_) {}
    }
  }

  /// Streams a chat/agent turn using either LiteRT-LM (`.litertlm`) or Built-in OS AI.
  ///
  /// When [allowAutoLoad] is `false` (default for Chat), the model MUST already
  /// be loaded via Settings → Локальные модели so chat never silently allocates
  /// gigabytes of RAM behind the user's back.
  Stream<ChatStreamEvent> streamChat(
    LocalModelInfo model,
    ChatRequest request, {
    bool allowAutoLoad = false,
  }) async* {
    if (model.isEmbeddingModel) {
      yield const StreamErrorEvent(
        'EmbeddingGemma-2 — это модель векторных эмбеддингов (RAG), а не чат-LLM. Используйте её для семантического поиска.',
      );
      return;
    }
    if (_loadedModelId != model.id || _activeModel == null) {
      if (!allowAutoLoad) {
        yield StreamErrorEvent(
          'Модель «${model.name}» не загружена в ОЗУ. Откройте «Локальные модели», выберите параметры и нажмите «Загрузить в ОЗУ».',
        );
        return;
      }
      final preferGpu = model.preferredAccelerator != 'cpu' &&
          (model.preferredAccelerator == 'gpu' ||
              model.preferredAccelerator == 'auto' ||
              model.gpuLayers > 0);
      final ok = model.isBuiltInAi
          ? await loadBuiltInAi(model)
          : await loadLiteRtModel(model, preferGpu: preferGpu);
      if (!ok || _activeModel == null) {
        yield StreamErrorEvent(
          _lastLoadError ?? 'Не удалось загрузить модель ${model.name}.',
        );
        return;
      }
    }

    final engine = _activeModel!;
    final effectiveCtx = model.contextSize.clamp(512, 8192);
    final outputReserve =
        (request.params.maxTokens > 0 ? request.params.maxTokens : model.maxOutputTokens)
            .clamp(256, (effectiveCtx ~/ 3).clamp(256, 2048));
    // Compact tool schemas first so we accurately reserve budget for them.
    final maxTools = effectiveCtx <= 4096 ? 6 : 12;
    final edgeTools = [
      for (final t in request.tools.take(maxTools))
        Tool(
          name: t.name,
          description: t.description.length > 140
              ? '${t.description.substring(0, 140)}…'
              : t.description,
          parameters: t.parameters,
        ),
    ];
    final toolsChars = edgeTools.isEmpty
        ? 0
        : edgeTools.fold<int>(
            0,
            (sum, t) =>
                sum + t.name.length + t.description.length + jsonEncode(t.parameters).length + 32,
          );
    // Conservative ~2.7 chars/token budget for multilingual Russian/code inputs so
    // LiteRT-LM never throws ContextLimitException (`11180 >= 4096`).
    final totalInputBudgetChars =
        (((effectiveCtx - outputReserve) * 2.7).round() - toolsChars)
            .clamp(1200, 18000);

    final sysParts = <String>[];
    if (request.params.systemPrompt != null &&
        request.params.systemPrompt!.trim().isNotEmpty) {
      sysParts.add(request.params.systemPrompt!.trim());
    }
    final historyTurns = <String>[];
    ChatMessage? lastUser;
    for (final m in request.messages) {
      if (m.role == MessageRole.system) {
        final t = m.content.trim();
        if (t.isNotEmpty) sysParts.add(t);
      } else if (m.role == MessageRole.user) {
        if (lastUser != null && lastUser.content.trim().isNotEmpty) {
          final txt = lastUser.content.trim();
          historyTurns.add('User: ${txt.length > 900 ? '${txt.substring(0, 900)}…' : txt}');
        }
        lastUser = m;
      } else if (m.role == MessageRole.assistant) {
        final t = m.content.trim();
        if (t.isNotEmpty) {
          historyTurns.add('Assistant: ${t.length > 900 ? '${t.substring(0, 900)}…' : t}');
        }
      } else if (m.role == MessageRole.tool) {
        final t = m.content.trim();
        if (t.isNotEmpty) {
          final clipped = t.length > 700 ? '${t.substring(0, 700)}…' : t;
          historyTurns.add('[Tool ${m.toolName ?? 'tool'}]: $clipped');
        }
      }
    }

    var promptText = lastUser?.content.trim() ?? '';
    if (promptText.isEmpty) {
      yield const StreamDoneEvent('stop');
      return;
    }
    final promptCap = (totalInputBudgetChars * 0.65).round().clamp(600, 10000);
    if (promptText.length > promptCap) {
      promptText = '${promptText.substring(0, promptCap)}\n…[truncated for local ctx]';
    }

    var systemText = sysParts.join('\n\n').trim();
    final sysCap = (totalInputBudgetChars * 0.35).round().clamp(400, 3200);
    if (systemText.length > sysCap) {
      systemText = systemText.substring(0, sysCap);
    }

    var remainingForHistory =
        (totalInputBudgetChars - promptText.length - systemText.length)
            .clamp(0, 6000);
    final keptHistory = <String>[];
    for (var i = historyTurns.length - 1; i >= 0; i--) {
      final line = historyTurns[i];
      if (line.length + 1 > remainingForHistory) break;
      keptHistory.insert(0, line);
      remainingForHistory -= line.length + 1;
    }
    if (keptHistory.isNotEmpty) {
      final block = 'Recent conversation:\n${keptHistory.join('\n')}';
      systemText = systemText.isEmpty ? block : '$systemText\n\n$block';
    }

    Uint8List? firstImageBytes;
    if (lastUser != null && lastUser.imageDataUrls.isNotEmpty && model.isVision) {
      final dataUrl = lastUser.imageDataUrls.first;
      final comma = dataUrl.indexOf(',');
      if (comma != -1) {
        try {
          firstImageBytes = base64Decode(dataUrl.substring(comma + 1));
        } catch (_) {}
      }
    }

    InferenceChat? chat;
    final sw = Stopwatch()..start();
    var tokenCount = 0;
    var callIdx = 0;
    _isGenerating = true;

    try {
      final modelSupportsThinking = model.isLiteRtLm && model.supportsThinking;
      final effectiveThinking = modelSupportsThinking &&
          (request.params.enableThinking ?? model.enableThinking);
      // Mirror Edge Gallery's AgentChatSamplingParamsManager: greedy TopK=1
      // when running tool-calling turns unless explicitly overridden.
      final effectiveTopK = request.params.topK ??
          (request.tools.isNotEmpty ? 1 : model.topK);
      chat = await engine.openChat(
        temperature: request.params.temperature.clamp(0.0, 1.5),
        topP: request.params.topP.clamp(0.1, 1.0),
        topK: effectiveTopK.clamp(1, 128),
        maxOutputTokens: outputReserve,
        systemInstruction: systemText.isNotEmpty ? systemText : null,
        tools: model.isLiteRtLm ? edgeTools : const [],
        enableThinking: effectiveThinking,
        supportImage: model.isLiteRtLm && firstImageBytes != null,
      );

      final msg = firstImageBytes != null
          ? Message.withImage(
              text: promptText,
              imageBytes: firstImageBytes,
              isUser: true,
            )
          : Message.text(text: promptText, isUser: true);

      await chat.addQueryChunk(msg);

      await for (final resp in chat.generateChatResponseAsync()) {
        if (request.cancelToken?.isCancelled ?? false) {
          break;
        }
        if (resp is TextResponse) {
          if (resp.token.isNotEmpty) {
            tokenCount++;
            yield TextDeltaEvent(resp.token);
          }
        } else if (resp is ThinkingResponse) {
          if (resp.content.isNotEmpty) {
            yield ReasoningDeltaEvent(resp.content);
          }
        } else if (resp is FunctionCallResponse) {
          yield ToolCallsEvent([
            ToolCallInfo(
              id: resp.id ?? 'edge_call_${++callIdx}',
              name: resp.name,
              argumentsJson: jsonEncode(resp.args),
            ),
          ]);
        } else if (resp is ParallelFunctionCallResponse) {
          yield ToolCallsEvent([
            for (final c in resp.calls)
              ToolCallInfo(
                id: c.id ?? 'edge_call_${++callIdx}',
                name: c.name,
                argumentsJson: jsonEncode(c.args),
              ),
          ]);
        }
      }

      final secs = sw.elapsedMilliseconds / 1000.0;
      if (secs > 0 && tokenCount > 0) {
        yield SpeedMetricsEvent(
          tokensPerSecond: tokenCount / secs,
          tokenCount: tokenCount,
          latencyMs: sw.elapsedMilliseconds,
        );
      }
      yield const StreamDoneEvent('stop');
    } catch (e) {
      yield StreamErrorEvent('Ошибка $_loadedEngineLabel: $e');
    } finally {
      _isGenerating = false;
      sw.stop();
      if (chat != null) {
        try {
          await chat.close();
        } catch (_) {}
      }
    }
  }
}

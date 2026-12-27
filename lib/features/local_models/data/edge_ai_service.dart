import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_builtin_ai/flutter_edge_ai_builtin_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/features/local_models/data/local_context_compactor.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';
import 'package:quantum_ide/features/local_models/data/local_token_estimator.dart';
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
  LocalModelInfo? _loadedModelInfo;
  String? _loadedModelId;
  String? _loadedModelName;
  String? _loadedEngineLabel;
  String? _activeBackendLabel;
  bool _isGenerating = false;

  BuiltInAiAvailability? _lastBuiltInAvailability;
  String? _lastLoadError;
  String? _lastGpuFallbackReason;

  String? get initError => _initError;
  LocalModelInfo? get loadedModelInfo => _loadedModelInfo;
  String? get loadedModelId => _loadedModelId;
  String? get loadedModelName => _loadedModelName;
  String? get loadedEngineLabel => _loadedEngineLabel;
  String? get activeBackendLabel => _activeBackendLabel;
  bool get isGenerating => _isGenerating;
  String? get lastLoadError => _lastLoadError;
  String? get lastGpuFallbackReason => _lastGpuFallbackReason;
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

  String _summarizeGpuFallback(String rawError) {
    final lower = rawError.toLowerCase();
    if (lower.contains('out of gpu memory') ||
        lower.contains('out_of_device_memory') ||
        lower.contains('resource_exhausted') ||
        lower.contains('out of memory')) {
      return 'нехватка VRAM';
    }
    if (lower.contains('opencl')) {
      return 'ошибка OpenCL';
    }
    if (lower.contains('vulkan')) {
      return 'ошибка Vulkan';
    }
    final firstLine = rawError
        .split('\n')
        .map((l) => l.trim())
        .firstWhere((l) => l.isNotEmpty, orElse: () => 'ошибка GPU');
    return firstLine.length > 72 ? '${firstLine.substring(0, 72)}…' : firstLine;
  }

  /// Loads a `.litertlm` model file (tries GPU first when [preferGpu] is true,
  /// then safely falls back to CPU if the GPU driver refuses it).
  Future<bool> loadLiteRtModel(
    LocalModelInfo model, {
    bool preferGpu = true,
  }) async {
    _lastLoadError = null;
    _lastGpuFallbackReason = null;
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
        } catch (gpuError) {
          // Graceful CPU fallback when OpenCL/Vulkan fails (e.g. VRAM OOM on 2 GB GPUs).
          _lastGpuFallbackReason = gpuError.toString();
          debugPrint('[EdgeAiService] GPU load failed, falling back to CPU: $gpuError');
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
      _loadedModelInfo = model;
      _loadedModelId = model.id;
      _loadedModelName = model.name;
      _loadedEngineLabel = 'LiteRT-LM';
      _activeBackendLabel = _lastGpuFallbackReason != null &&
              loaded.activeBackend == PreferredBackend.cpu
          ? 'CPU (GPU: ${_summarizeGpuFallback(_lastGpuFallbackReason!)})'
          : _formatBackend(loaded.activeBackend);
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
      _loadedModelInfo = model;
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
    _loadedModelInfo = null;
    _loadedModelId = null;
    _loadedModelName = null;
    _loadedEngineLabel = null;
    _activeBackendLabel = null;
    _lastGpuFallbackReason = null;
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
    final toolTokens = LocalTokenEstimator.estimateToolsTokens(
      toolCount: edgeTools.length,
      serializedJsonChars: toolsChars,
    );
    final inputTokenBudget =
        (effectiveCtx - outputReserve - toolTokens).clamp(400, effectiveCtx);

    final sysParts = <String>[];
    if (request.params.systemPrompt != null &&
        request.params.systemPrompt!.trim().isNotEmpty) {
      sysParts.add(request.params.systemPrompt!.trim());
    }
    final historyTurns = <ChatMessage>[];
    ChatMessage? lastUser;
    for (final m in request.messages) {
      if (m.role == MessageRole.system) {
        final t = m.content.trim();
        if (t.isNotEmpty) sysParts.add(t);
      } else if (m.role == MessageRole.user) {
        if (lastUser != null && lastUser.content.trim().isNotEmpty) {
          historyTurns.add(lastUser);
        }
        lastUser = m;
      } else if (m.role == MessageRole.assistant || m.role == MessageRole.tool) {
        final t = m.content.trim();
        if (t.isNotEmpty) {
          historyTurns.add(
            ChatMessage(
              id: m.id,
              role: m.role == MessageRole.assistant
                  ? MessageRole.assistant
                  : MessageRole.user,
              content: m.role == MessageRole.tool
                  ? '[Tool ${m.toolName ?? 'tool'}]: $t'
                  : t,
            ),
          );
        }
      }
    }

    var promptText = lastUser?.content.trim() ?? '';
    if (promptText.isEmpty) {
      yield const StreamDoneEvent('stop');
      return;
    }
    final promptTokenCap = (inputTokenBudget * 0.60).floor().clamp(220, 4000);
    if (LocalTokenEstimator.estimateTextTokens(promptText) > promptTokenCap) {
      final promptCharCap =
          LocalTokenEstimator.tokensToChars(promptTokenCap).clamp(600, 10000);
      if (promptText.length > promptCharCap) {
        promptText = '${promptText.substring(0, promptCharCap)}\n…[truncated for local ctx]';
      }
    }

    var systemText = sysParts.join('\n\n').trim();
    final sysTokenCap = (inputTokenBudget * 0.30).floor().clamp(160, 1400);
    if (LocalTokenEstimator.estimateTextTokens(systemText) > sysTokenCap) {
      final sysCharCap =
          LocalTokenEstimator.tokensToChars(sysTokenCap).clamp(400, 3200);
      if (systemText.length > sysCharCap) {
        systemText = systemText.substring(0, sysCharCap);
      }
    }

    final systemTokens = LocalTokenEstimator.estimateMessageTokens(systemText);
    final promptTokens = LocalTokenEstimator.estimateMessageTokens(promptText);
    final compactedHistory = LocalContextCompactor.instance.truncateHistory(
      candidateHistory: historyTurns,
      maxContextTokens: effectiveCtx,
      systemTokens: systemTokens,
      toolTokens: toolTokens + promptTokens,
      reservedOutputTokens: outputReserve,
    );
    if (compactedHistory.history.isNotEmpty) {
      final lines = [
        for (final m in compactedHistory.history)
          '${m.role == MessageRole.assistant ? 'Assistant' : 'User'}: ${m.content}',
      ];
      final block = 'Recent conversation:\n${lines.join('\n')}';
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

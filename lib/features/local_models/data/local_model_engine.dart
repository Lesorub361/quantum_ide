import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:llama_flutter_android/llama_flutter_android.dart' as llama;
import 'package:path_provider/path_provider.dart';
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/core/services/log_service.dart';
import 'package:quantum_ide/features/local_models/data/edge_ai_service.dart';
import 'package:quantum_ide/features/local_models/data/local_context_compactor.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';
import 'package:quantum_ide/features/local_models/data/local_token_estimator.dart';
import 'package:quantum_ide/features/providers/data/openai_compatible_provider.dart';
import 'package:quantum_ide/features/providers/domain/ai_provider.dart';
import 'package:quantum_ide/features/providers/domain/provider_types.dart';

/// Unified streaming chunk emitted by [LocalLlamaNativeService].
class LocalGenChunk {
  const LocalGenChunk({
    required this.delta,
    required this.done,
    this.tokensGenerated = 0,
    this.promptTokens = 0,
    this.tokensPerSec = 0.0,
    this.finishReason,
    this.error,
  });

  final String delta;
  final bool done;
  final int tokensGenerated;
  final int promptTokens;
  final double tokensPerSec;
  final String? finishReason;
  final String? error;
}

/// Formatter for prompt formatting across popular local LLM architectures.
class LocalPromptFormatter {
  static String format({
    required List<ChatMessage> messages,
    required String modelNameOrPath,
    String? fallbackSystemPrompt,
  }) {
    final lower = modelNameOrPath.toLowerCase();

    String systemPrompt = '';
    final conversationTurns = <ChatMessage>[];

    for (final m in messages) {
      if (m.role == MessageRole.system) {
        if (m.content.trim().isNotEmpty) {
          systemPrompt = m.content.trim();
        }
      } else {
        if (m.content.trim().isNotEmpty) {
          conversationTurns.add(m);
        }
      }
    }

    if (systemPrompt.isEmpty) {
      systemPrompt = fallbackSystemPrompt ??
          'You are Quantum IDE AI, a helpful offline coding assistant.';
    }

    if (lower.contains('llama-3') ||
        lower.contains('llama3') ||
        lower.contains('llama_3')) {
      final sb = StringBuffer();
      sb.write('<|begin_of_text|><|start_header_id|>system<|end_header_id|>\n\n');
      sb.write(systemPrompt);
      sb.write('<|eot_id|>');

      for (final turn in conversationTurns) {
        final role = turn.role == MessageRole.user ? 'user' : 'assistant';
        sb.write('<|start_header_id|>$role<|end_header_id|>\n\n');
        sb.write(turn.content.trim());
        sb.write('<|eot_id|>');
      }

      sb.write('<|start_header_id|>assistant<|end_header_id|>\n\n');
      return sb.toString();
    }

    if (lower.contains('gemma')) {
      final sb = StringBuffer();
      sb.write('<bos>');
      var isFirst = true;

      for (final turn in conversationTurns) {
        if (turn.role == MessageRole.user) {
          sb.write('<start_of_turn>user\n');
          if (isFirst && systemPrompt.isNotEmpty) {
            sb.write('$systemPrompt\n\n');
            isFirst = false;
          }
          sb.write('${turn.content.trim()}<end_of_turn>\n');
        } else {
          sb.write('<start_of_turn>model\n${turn.content.trim()}<end_of_turn>\n');
        }
      }

      sb.write('<start_of_turn>model\n');
      return sb.toString();
    }

    if (lower.contains('phi')) {
      final sb = StringBuffer();
      if (systemPrompt.isNotEmpty) {
        sb.write('<|system|>\n$systemPrompt<|end|>\n');
      }
      for (final turn in conversationTurns) {
        final tag = turn.role == MessageRole.user ? 'user' : 'assistant';
        sb.write('<|$tag|>\n${turn.content.trim()}<|end|>\n');
      }
      sb.write('<|assistant|>\n');
      return sb.toString();
    }

    if (lower.contains('mistral') || lower.contains('mixtral')) {
      final sb = StringBuffer();
      sb.write('<s>');
      var isFirst = true;
      for (final turn in conversationTurns) {
        if (turn.role == MessageRole.user) {
          if (!isFirst) sb.write('</s><s>');
          sb.write('[INST] ');
          if (isFirst && systemPrompt.isNotEmpty) {
            sb.write('$systemPrompt\n\n');
            isFirst = false;
          }
          sb.write('${turn.content.trim()} [/INST]');
        } else {
          sb.write(' ${turn.content.trim()}');
        }
      }
      return sb.toString();
    }

    final sb = StringBuffer();
    if (systemPrompt.isNotEmpty) {
      sb.write('<|im_start|>system\n$systemPrompt<|im_end|>\n');
    }
    for (final turn in conversationTurns) {
      final role = turn.role == MessageRole.user ? 'user' : 'assistant';
      sb.write('<|im_start|>$role\n${turn.content.trim()}<|im_end|>\n');
    }
    sb.write('<|im_start|>assistant\n');
    return sb.toString();
  }
}

/// Token streaming filter that strips EOS/EOT delimiters and trailing turn headers.
class LocalStopTokenFilter {
  static const List<String> stopTokens = [
    '<|im_end|>',
    '<|eot_id|>',
    '<end_of_turn>',
    '<|end|>',
    '</s>',
    '<eos>',
    '<|im_start|>',
    '<|start_header_id|>',
    '<start_of_turn>',
    '### User:',
    '### Human:',
    '\nUser:',
    '\nHuman:',
  ];

  String _buffer = '';
  bool _stopped = false;

  bool get isStopped => _stopped;

  String? processToken(String token, {List<String> extraStops = const []}) {
    if (_stopped) return null;
    _buffer += token;

    final checks = extraStops.isEmpty ? stopTokens : [...extraStops, ...stopTokens];
    for (final stop in checks) {
      if (stop.isEmpty) continue;
      final idx = _buffer.indexOf(stop);
      if (idx != -1) {
        _stopped = true;
        final clean = _buffer.substring(0, idx);
        _buffer = '';
        return clean.isNotEmpty ? clean : null;
      }
    }

    for (final stop in checks) {
      for (var len = 1; len < stop.length; len++) {
        if (_buffer.endsWith(stop.substring(0, len))) {
          return null;
        }
      }
    }

    final out = _buffer;
    _buffer = '';
    return out.isNotEmpty ? out : null;
  }

  String? flush() {
    if (_stopped || _buffer.isEmpty) return null;
    final out = _buffer;
    _buffer = '';
    return out;
  }
}

/// Singleton manager for local `.gguf` inference via PrivateLM's
/// `llama_flutter_android` plugin (C++ `llama.cpp` with dynamic ARM64 CPU
/// variants, Vulkan GPU offload on Android, Metal on iOS, `mtmd` vision
/// projector support, and distributed multi-device `GGML_RPC` phone clustering).
///
/// Desktop (Linux/Windows/macOS) and Web route `.gguf` execution to external
/// `llama-server` (`LocalClusterNotifier`) or Ollama (`http://127.0.0.1:11434/v1`).
class LocalLlamaNativeService {
  LocalLlamaNativeService._();
  static final LocalLlamaNativeService instance = LocalLlamaNativeService._();

  /// Virtual process ID displayed in Task Manager for the in-process local engine.
  static const int virtualTaskPid = -1001;

  llama.LlamaController? _controller;
  StreamSubscription<double>? _loadProgressSub;
  LocalModelInfo? _loadedModelInfo;
  String? _loadedModelId;
  String? _loadedModelPath;
  String? _loadedModelName;
  int _loadedModelSizeBytes = 0;
  int _loadedContextSize = 0;
  int _loadedThreads = 4;
  int _loadedGpuLayers = 0;
  String _loadedKvCacheType = 'f16';
  bool _loadedUseMmap = true;
  bool _loadedFlashAttention = true;
  bool _loadedCpuMoe = false;
  bool _ggufVisionLoaded = false;
  String _activeBackendLabel = '';
  String _gpuName = '';
  bool _isGenerating = false;
  bool _stopRequested = false;
  double _lastTokensPerSec = 0.0;
  String? _lastLoadError;
  String? _lastVisionWarning;
  String? _lastClusterSplit;
  int _lastClusterWorkersCount = 0;
  bool _isInitializing = false;
  double _loadProgress = 0.0;

  /// Hook registered by `LocalClusterNotifier` to plan & configure RPC workers
  /// right before a `.gguf` model loads. Returns the number of remote workers used.
  Future<int> Function(
    String modelPath, {
    String? mmprojPath,
    String? modelName,
  })? clusterLoadPlanner;

  /// Hook registered by `LocalClusterNotifier` after a cluster load succeeds
  /// to inspect `LlamaCluster.lastLoadBuffers()` and return a readable split summary.
  Future<String?> Function(String modelPath)? clusterPostLoadHook;

  bool get isSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  bool get isAndroid => !kIsWeb && Platform.isAndroid;
  LocalModelInfo? get loadedModelInfo => _loadedModelInfo;
  String? get loadedModelId => _loadedModelId;
  String? get loadedModelPath => _loadedModelPath;
  String? get loadedModelName => _loadedModelName;
  int get loadedModelSizeBytes => _loadedModelSizeBytes;
  int get loadedContextSize => _loadedContextSize;
  int get loadedThreads => _loadedThreads;
  int get loadedGpuLayers => _loadedGpuLayers;
  String get loadedKvCacheType => _loadedKvCacheType;
  bool get loadedUseMmap => _loadedUseMmap;
  bool get loadedFlashAttention => _loadedFlashAttention;
  bool get loadedCpuMoe => _loadedCpuMoe;
  bool get ggufVisionLoaded => _ggufVisionLoaded;
  String get activeBackendLabel => _activeBackendLabel;
  String get gpuName => _gpuName;
  bool get isGenerating => _isGenerating;
  double get lastTokensPerSec => _lastTokensPerSec;
  String? get lastLoadError => _lastLoadError;
  String? get lastVisionWarning => _lastVisionWarning;
  String? get lastClusterSplit => _lastClusterSplit;
  int get lastClusterWorkersCount => _lastClusterWorkersCount;
  double get loadProgress => _loadProgress;

  bool _matchesLoadedConfig(LocalModelInfo model, String effectivePath) {
    if (_loadedModelPath != effectivePath || _controller == null) return false;
    return _loadedContextSize == model.contextSize.clamp(512, 32768) &&
        _loadedThreads == model.threads.clamp(1, 16) &&
        _loadedGpuLayers >= 0 &&
        ((model.gpuLayers == 0 && _loadedGpuLayers == 0) ||
            (model.gpuLayers > 0 && _loadedGpuLayers > 0));
  }

  /// Loads a `.gguf` model via `llama_flutter_android` (Vulkan/Metal/CPU + RPC cluster).
  Future<bool> loadModel(
    LocalModelInfo model, {
    void Function(double progress)? onProgress,
  }) async {
    _lastLoadError = null;
    _lastVisionWarning = null;
    _lastClusterSplit = null;
    _lastClusterWorkersCount = 0;

    if (model.isBuiltInAi) {
      // Unload any native llama.cpp model so two engines never share RAM/GPU.
      await unload();
      final ok = await EdgeAiService.instance.loadBuiltInAi(model);
      if (!ok) _lastLoadError = EdgeAiService.instance.lastLoadError;
      return ok;
    }
    if (model.isLiteRtLm) {
      // Unload any native llama.cpp model so two engines never share RAM/GPU.
      await unload();
      final ok = await EdgeAiService.instance.loadLiteRtModel(
        model,
        preferGpu: model.gpuLayers > 0,
      );
      if (!ok) _lastLoadError = EdgeAiService.instance.lastLoadError;
      return ok;
    }

    if (!isSupported) {
      _lastLoadError =
          'Встроенный движок llama.cpp доступен на Android/iOS. '
          'На ${kIsWeb ? 'Web' : Platform.operatingSystem} запустите llama-server (AI-Кластер) или Ollama.';
      return false;
    }

    final effectivePath = model.effectiveFilePath;
    final file = File(effectivePath);
    if (!file.existsSync()) {
      _lastLoadError = 'Файл модели не найден: $effectivePath';
      LogService.log('[LlamaCpp] $_lastLoadError');
      return false;
    }

    if (_matchesLoadedConfig(model, effectivePath)) {
      try {
        final stillLoaded = await _controller!.isModelLoaded();
        if (stillLoaded) {
          await clearContext();
          return true;
        }
      } catch (_) {}
    }

    if (_isInitializing) return false;
    _isInitializing = true;

    try {
      // Unload any Google Edge AI model so two gigabyte engines never fight for RAM.
      if (EdgeAiService.instance.loadedModelId != null) {
        await EdgeAiService.instance.unload();
      }

      // Clean up previous or stale native llama.cpp instance.
      await unload();

      final controller = llama.LlamaController();
      _controller = controller;
      try {
        if (await controller.isModelLoaded()) {
          await controller.dispose();
          _controller = llama.LlamaController();
        }
      } catch (_) {}

      final mmprojPath = model.effectiveMmprojPath;
      final fileSizeBytes = file.lengthSync();
      final visionBytes = (mmprojPath != null && File(mmprojPath).existsSync())
          ? File(mmprojPath).lengthSync()
          : 0;

      // Plan distributed phone cluster placement (if enabled in AI-Cluster screen).
      var usedWorkers = 0;
      final planner = clusterLoadPlanner;
      if (planner != null) {
        try {
          usedWorkers = await planner(
            effectivePath,
            mmprojPath: mmprojPath,
            modelName: model.name,
          );
        } catch (e) {
          _lastLoadError = e.toString().replaceFirst('Exception: ', '');
          LogService.log('[LlamaCpp] Cluster plan failed: $_lastLoadError');
          await _disposeControllerOnly();
          return false;
        }
      } else {
        try {
          await llama.LlamaCluster.clear();
        } catch (_) {}
      }

      // Detect Vulkan (Android) / Metal (iOS) GPU capabilities & check RAM safety.
      var safeGpuLayers = 0;
      var detectedGpuName = '';
      if (model.gpuLayers > 0) {
        try {
          final gpu = await _controller!.detectGpu();
          detectedGpuName = gpu.gpuName;
          LogService.log(
            '[LlamaCpp] GPU=${gpu.gpuName}, vulkan=${gpu.vulkanSupported}, '
            'freeRam=${gpu.freeRamBytes ~/ (1024 * 1024)}MB, '
            'recLayers=${gpu.recommendedGpuLayers}',
          );
          if (gpu.vulkanSupported && gpu.recommendedGpuLayers > 0) {
            final needed = ((fileSizeBytes + visionBytes) * 1.25).round();
            final free = gpu.freeRamBytes;
            // In cluster mode weights are spread across multiple phones, so skip
            // the single-phone GPU RAM cap check.
            if (usedWorkers == 0 && free > 0 && needed > free) {
              // Smart partial VRAM/RAM offload: fit as many layers as safely fit
              // inside free memory instead of dropping straight to 0 (CPU-only).
              const estTotalLayers = 32;
              final usableBytes = (free * 0.72).round();
              final perLayerBytes = max(1, (fileSizeBytes + visionBytes) ~/ estTotalLayers);
              final partial = (usableBytes ~/ perLayerBytes)
                  .clamp(0, min(model.gpuLayers, gpu.recommendedGpuLayers))
                  .toInt();
              if (partial >= 4) {
                safeGpuLayers = partial;
                LogService.log(
                  '[LlamaCpp] Partial VRAM/RAM offload: $safeGpuLayers/$estTotalLayers layers '
                  '(free=${free ~/ (1024 * 1024)}MB, model=${needed ~/ (1024 * 1024)}MB).',
                );
              } else {
                LogService.log(
                  '[LlamaCpp] Model needs ~${needed ~/ (1024 * 1024)}MB for GPU offload '
                  'but only ${free ~/ (1024 * 1024)}MB free — falling back to CPU.',
                );
                safeGpuLayers = 0;
              }
            } else {
              safeGpuLayers = min(model.gpuLayers, gpu.recommendedGpuLayers);
            }
          }
          // Desktop NVIDIA VRAM safety planner: avoid OOM on 2-4 GB GPUs (e.g. MX150).
          if ((Platform.isLinux || Platform.isWindows) &&
              usedWorkers == 0 &&
              safeGpuLayers > 0) {
            try {
              final nv = await Process.run('nvidia-smi', const [
                '--query-gpu=memory.free',
                '--format=csv,noheader,nounits',
              ]);
              final freeMib = int.tryParse(
                nv.stdout.toString().split('\n').first.trim(),
              );
              if (nv.exitCode == 0 && freeMib != null && freeMib > 0) {
                final modelMib = max(1, (fileSizeBytes + visionBytes) ~/ (1024 * 1024));
                final neededMib = (modelMib * 1.25).round();
                if (neededMib > freeMib) {
                  const estTotalLayers = 32;
                  final usableMib = max(0, freeMib - 320); // reserve KV + display buffers
                  final perLayerMib = max(1, modelMib / estTotalLayers);
                  final partial = (usableMib / perLayerMib)
                      .floor()
                      .clamp(0, safeGpuLayers)
                      .toInt();
                  LogService.log(
                    '[LlamaCpp] NVIDIA VRAM planner: free=${freeMib}MiB, need=${neededMib}MiB '
                    '-> splitting $partial layers on GPU and rest in RAM.',
                  );
                  safeGpuLayers = partial;
                }
              }
            } catch (_) {}
          }
        } catch (e) {
          LogService.log('[LlamaCpp] GPU detection failed ($e) — using CPU.');
          safeGpuLayers = 0;
        }
      }

      final safeThreads = model.threads.clamp(1, 16);
      final safeContext = model.contextSize.clamp(512, 32768);

      await _loadProgressSub?.cancel();
      _loadProgressSub = _controller!.loadProgress.listen((p) {
        final norm = (p.isNaN || p.isInfinite)
            ? 0.0
            : (p > 1 ? p / 100.0 : p).clamp(0.0, 1.0);
        _loadProgress = norm;
        onProgress?.call(norm);
      });

      try {
        await llama.LlamaCluster.setKvCacheType(model.kvCacheType);
      } catch (_) {}

      final visionError = await _controller!.loadModel(
        modelPath: effectivePath,
        threads: safeThreads,
        contextSize: safeContext,
        gpuLayers: safeGpuLayers,
        mmprojPath: mmprojPath,
      );

      // Optional Speculative Decoding draft model (runs lean on CPU, auto-unloads if empty/missing).
      try {
        final draftPath = model.draftModelPath?.trim() ?? '';
        if (draftPath.isNotEmpty && File(draftPath).existsSync()) {
          final draftErr = await llama.LlamaCluster.loadDraftModel(
            path: draftPath,
            threads: safeThreads,
            nMax: model.draftTokens.clamp(0, 16),
          );
          if (draftErr != null && draftErr.isNotEmpty) {
            LogService.log('[LlamaCpp] Draft model skipped: $draftErr');
          } else {
            LogService.log(
              '[LlamaCpp] Speculative draft loaded: ${draftPath.split('/').last} (n_max=${model.draftTokens})',
            );
          }
        } else {
          await llama.LlamaCluster.loadDraftModel(path: '');
        }
      } catch (_) {}

      _loadedModelInfo = model;
      _loadedModelId = model.id;
      _loadedModelPath = effectivePath;
      _loadedModelName = model.name;
      _loadedModelSizeBytes = fileSizeBytes > 0 ? fileSizeBytes : model.fileSizeBytes;
      _loadedContextSize = safeContext;
      _loadedThreads = safeThreads;
      _loadedGpuLayers = safeGpuLayers;
      _loadedKvCacheType = model.kvCacheType;
      _loadedUseMmap = model.useMmap;
      _loadedFlashAttention = model.flashAttention;
      _loadedCpuMoe = model.cpuMoe;
      _gpuName = detectedGpuName;
      _ggufVisionLoaded = mmprojPath != null && visionError == null;
      _lastVisionWarning = visionError;
      _lastClusterWorkersCount = usedWorkers;
      _loadProgress = 1.0;

      if (usedWorkers > 0) {
        try {
          _lastClusterSplit = await clusterPostLoadHook?.call(effectivePath);
        } catch (_) {}
      }

      if (usedWorkers > 0) {
        _activeBackendLabel = safeGpuLayers > 0
            ? 'Cluster 1+$usedWorkers · GPU'
            : 'Cluster 1+$usedWorkers · CPU';
      } else if (safeGpuLayers > 0) {
        _activeBackendLabel = detectedGpuName.isNotEmpty
            ? 'Vulkan ($detectedGpuName)'
            : 'GPU ($safeGpuLayers layers)';
      } else {
        _activeBackendLabel = 'CPU (${safeThreads}T)';
      }

      LogService.log(
        '[LlamaCpp] Loaded ${model.name} ($_activeBackendLabel, ctx=$safeContext, '
        'vision=$_ggufVisionLoaded'
        '${_lastClusterSplit != null ? ', split=$_lastClusterSplit' : ''})',
      );
      if (visionError != null) {
        LogService.log('[LlamaCpp] Vision projector warning: $visionError');
      }
      return true;
    } on PlatformException catch (e) {
      _lastLoadError = e.message ?? e.details?.toString() ?? e.code;
      LogService.log('[LlamaCpp] Load PlatformException: $_lastLoadError');
      await _disposeControllerOnly();
      return false;
    } catch (e) {
      _lastLoadError = '$e';
      LogService.log('[LlamaCpp] Exception loading model: $e');
      await _disposeControllerOnly();
      return false;
    } finally {
      _isInitializing = false;
    }
  }

  Future<void> _disposeControllerOnly() async {
    await _loadProgressSub?.cancel();
    _loadProgressSub = null;
    final prev = _controller;
    _controller = null;
    if (prev != null) {
      try {
        await prev.dispose();
      } catch (_) {}
    }
  }

  /// Clears KV cache to ensure a clean generation state.
  Future<void> clearContext() async {
    final ctrl = _controller;
    if (ctrl == null) return;
    try {
      await ctrl.clearContext();
    } catch (_) {}
  }

  /// Unloads the model and frees native RAM/GPU buffers.
  Future<void> unload() async {
    _isGenerating = false;
    _stopRequested = true;
    await _disposeControllerOnly();
    _loadedModelInfo = null;
    _loadedModelId = null;
    _loadedModelPath = null;
    _loadedModelName = null;
    _loadedModelSizeBytes = 0;
    _loadedContextSize = 0;
    _loadedGpuLayers = 0;
    _ggufVisionLoaded = false;
    _activeBackendLabel = '';
    _gpuName = '';
    _lastTokensPerSec = 0.0;
    _lastVisionWarning = null;
    _lastClusterSplit = null;
    _lastClusterWorkersCount = 0;
    _loadProgress = 0.0;
  }

  /// Stops in-flight token generation immediately.
  Future<void> stop() async {
    _stopRequested = true;
    _isGenerating = false;
    final ctrl = _controller;
    if (ctrl == null) return;
    try {
      await ctrl.stop().timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  void setGeneratingState(bool active, {double? tokensPerSec}) {
    _isGenerating = active;
    if (tokensPerSec != null && tokensPerSec > 0) {
      _lastTokensPerSec = tokensPerSec;
    }
  }

  /// Streams structured chat inference from `llama_flutter_android`.
  Stream<LocalGenChunk> generateChatStream({
    required List<Map<String, String>> messages,
    String? promptOverride,
    String? imagePath,
    int maxTokens = 2048,
    double temperature = 0.7,
    double topP = 0.9,
    int topK = 40,
    double repeatPenalty = 1.12,
    List<String> stopSequences = const [],
  }) async* {
    final ctrl = _controller;
    if (!isSupported || ctrl == null || _loadedModelPath == null) {
      throw StateError('Модель не загружена в llama.cpp.');
    }
    if (ctrl.isGenerating) {
      await ctrl.stop();
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }

    _stopRequested = false;
    _isGenerating = true;
    final sw = Stopwatch()..start();
    var tokenCount = 0;
    final stopFilter = LocalStopTokenFilter();

    try {
      Stream<String> tokenStream;
      if (promptOverride != null && promptOverride.isNotEmpty) {
        tokenStream = ctrl.generate(
          prompt: promptOverride,
          maxTokens: maxTokens,
          temperature: temperature.clamp(0.0, 1.5),
          topP: topP.clamp(0.05, 1.0),
          topK: topK.clamp(1, 128),
          minP: 0.05,
          repeatPenalty: repeatPenalty.clamp(1.0, 1.5),
          repeatLastN: 64,
        );
      } else {
        final chatMsgs = <llama.ChatMessage>[];
        for (var i = 0; i < messages.length; i++) {
          final m = messages[i];
          final isLastUser = i == messages.length - 1 && m['role'] == 'user';
          chatMsgs.add(
            llama.ChatMessage(
              role: m['role'] ?? 'user',
              content: m['content'] ?? '',
              imagePath: (isLastUser && _ggufVisionLoaded) ? imagePath : null,
            ),
          );
        }
        try {
          tokenStream = ctrl.generateChat(
            messages: chatMsgs,
            template: null,
            maxTokens: maxTokens,
            temperature: temperature.clamp(0.0, 1.5),
            topP: topP.clamp(0.05, 1.0),
            topK: topK.clamp(1, 128),
            minP: 0.05,
            repeatPenalty: repeatPenalty.clamp(1.0, 1.5),
            repeatLastN: 64,
          );
        } catch (e) {
          LogService.log('[LlamaCpp] generateChat failed ($e) — fallback to generate()');
          final fallbackMsgs = [
            for (var i = 0; i < messages.length; i++)
              ChatMessage(
                id: 'fb_$i',
                role: switch (messages[i]['role']) {
                  'system' => MessageRole.system,
                  'assistant' => MessageRole.assistant,
                  _ => MessageRole.user,
                },
                content: messages[i]['content'] ?? '',
              ),
          ];
          final formatted = LocalPromptFormatter.format(
            messages: fallbackMsgs,
            modelNameOrPath: _loadedModelName ?? _loadedModelPath ?? '',
          );
          tokenStream = ctrl.generate(
            prompt: formatted,
            maxTokens: maxTokens,
            temperature: temperature.clamp(0.0, 1.5),
            topP: topP.clamp(0.05, 1.0),
            topK: topK.clamp(1, 128),
            minP: 0.05,
            repeatPenalty: repeatPenalty.clamp(1.0, 1.5),
            repeatLastN: 64,
          );
        }
      }

      await for (final rawToken in tokenStream) {
        if (_stopRequested) break;
        final clean = stopFilter.processToken(rawToken, extraStops: stopSequences);
        if (stopFilter.isStopped) {
          if (clean != null && clean.isNotEmpty) {
            tokenCount++;
            final sec = sw.elapsedMilliseconds / 1000.0;
            yield LocalGenChunk(
              delta: clean,
              done: false,
              tokensGenerated: tokenCount,
              tokensPerSec: sec > 0.05 ? tokenCount / sec : 0.0,
            );
          }
          await stop();
          break;
        }
        if (clean != null && clean.isNotEmpty) {
          tokenCount++;
          final sec = sw.elapsedMilliseconds / 1000.0;
          final tps = sec > 0.1 ? tokenCount / sec : 0.0;
          if (tps > 0) _lastTokensPerSec = tps;
          yield LocalGenChunk(
            delta: clean,
            done: false,
            tokensGenerated: tokenCount,
            tokensPerSec: tps,
          );
        }
      }

      final tail = stopFilter.flush();
      if (tail != null && tail.isNotEmpty && !_stopRequested) {
        tokenCount++;
        yield LocalGenChunk(
          delta: tail,
          done: false,
          tokensGenerated: tokenCount,
          tokensPerSec: sw.elapsedMilliseconds > 0
              ? tokenCount / (sw.elapsedMilliseconds / 1000.0)
              : 0.0,
        );
      }

      final totalSec = sw.elapsedMilliseconds / 1000.0;
      yield LocalGenChunk(
        delta: '',
        done: true,
        tokensGenerated: tokenCount,
        tokensPerSec: totalSec > 0 && tokenCount > 0 ? tokenCount / totalSec : 0.0,
        finishReason: _stopRequested ? 'cancelled' : 'stop',
      );
    } finally {
      _isGenerating = false;
      sw.stop();
    }
  }

  /// Plain-prompt token stream wrapper.
  Stream<String> generateStream(
    String prompt, {
    int maxTokens = 2048,
    double temperature = 0.7,
    double topP = 0.9,
    int topK = 40,
    double repeatPenalty = 1.12,
  }) async* {
    if (!isSupported) return;
    await for (final chunk in generateChatStream(
      messages: const [],
      promptOverride: prompt,
      maxTokens: maxTokens,
      temperature: temperature,
      topP: topP,
      topK: topK,
      repeatPenalty: repeatPenalty,
    )) {
      if (chunk.delta.isNotEmpty) {
        yield chunk.delta;
      }
    }
  }
}

/// Offline Local Model Provider for `.gguf` LLMs (`llama.cpp` Vulkan/RPC),
/// Google Edge AI (`.litertlm` / Gemini Nano), and local image generation.
class LocalAIProvider implements AIProvider {
  LocalAIProvider({this.activeModel});

  final LocalModelInfo? activeModel;

  @override
  String get configId => 'local_model_provider';

  @override
  String get displayName =>
      activeModel != null ? 'Local: ${activeModel!.name}' : 'Local AI Engine';

  @override
  bool get supportsTools => true;

  @override
  bool get supportsVision {
    final model = activeModel;
    if (model == null) return false;
    if (model.isLiteRtLm && model.isVision) return true;
    final native = LocalLlamaNativeService.instance;
    return model.isVision &&
        native.ggufVisionLoaded &&
        native.loadedModelId == model.id;
  }

  @override
  Future<List<String>> listModels() async {
    if (activeModel != null) {
      return [activeModel!.id, activeModel!.name];
    }
    return ['local-gguf-default'];
  }

  @override
  Stream<ChatStreamEvent> streamMessage(ChatRequest request) async* {
    final model = activeModel;
    final lastUserMsg = request.messages
            .where((m) => m.role == MessageRole.user)
            .lastOrNull
            ?.content
            .trim() ??
        '';

    final lower = lastUserMsg.toLowerCase();
    final isImagePrompt = model?.type == LocalModelType.imageModel ||
        lower.startsWith('/image') ||
        lower.startsWith('/img') ||
        lower.contains('generate an image') ||
        lower.contains('generate image') ||
        lower.contains('generate a picture') ||
        lower.contains('generate picture') ||
        lower.contains('draw an image') ||
        lower.contains('draw a picture') ||
        lower.contains('create an image') ||
        lower.contains('create a picture') ||
        lower.contains('make an image') ||
        lower.contains('make a picture') ||
        lower.contains('image of ') ||
        lower.contains('picture of ') ||
        lower.contains('photo of ') ||
        lower.contains('artwork of ') ||
        lower.startsWith('нарисуй ');

    if (isImagePrompt) {
      yield* _streamLocalImageGeneration(lastUserMsg, request, model);
      return;
    }

    yield* _streamLocalChatInference(lastUserMsg, request, model);
  }

  Stream<ChatStreamEvent> _streamLocalChatInference(
    String userPrompt,
    ChatRequest request,
    LocalModelInfo? model,
  ) async* {
    if (model == null) {
      yield const TextDeltaEvent(
        '⚠️ **Локальная модель не выбрана**\n\n'
        'Выберите `.litertlm` (Google Edge AI) или `.gguf` модель в **Настройки → Локальные модели**.',
      );
      yield const StreamDoneEvent();
      return;
    }

    if (model.isBuiltInAi || model.isLiteRtLm) {
      yield* EdgeAiService.instance.streamChat(model, request);
      return;
    }

    final effectivePath = model.effectiveFilePath;
    final file = File(effectivePath);
    if (!file.existsSync()) {
      yield TextDeltaEvent(
        '⚠️ **Файл модели не найден на устройстве**\n\n'
        'Выбрана модель **${model.name}**, но веса ещё не скачаны.\n\n'
        '### 🚀 Быстрый старт:\n'
        '1. Откройте **Настройки → Локальные модели**.\n'
        '2. Скачайте **qwen2.5-coder-1.5b-instruct-q4_k_m.gguf** (`1.04 ГБ`) или **gemma-4-E2B-it.litertlm** (Google Edge AI).\n'
        '3. Нажмите **«Загрузить в ОЗУ»** и работайте офлайн!',
      );
      yield const StreamDoneEvent();
      return;
    }

    final requestHasImages = request.messages.any(
      (m) =>
          m.imageDataUrls.isNotEmpty ||
          m.attachments.any((a) => a.mimeType.startsWith('image/')),
    );
    final native = LocalLlamaNativeService.instance;
    final nativeVisionReady =
        native.loadedModelPath == effectivePath && native.ggufVisionLoaded;
    final needsExternalVisionServer =
        model.isVision && requestHasImages && !nativeVisionReady;

    // On Desktop / Web, or when a Vision GGUF lacks loaded `mmproj` locally,
    // transparently proxy to an active `llama-server` (:8080) if running.
    if (kIsWeb || !native.isSupported || needsExternalVisionServer) {
      final serverUrl = await _probeLocalLlamaServer();
      if (serverUrl != null) {
        final proxy = OpenAiCompatibleProvider(
          configId: 'local_llama_server',
          type: ProviderType.ollama,
          baseUrl: serverUrl,
          apiKey: '',
        );
        yield* proxy.streamMessage(request);
        return;
      }
      final mmprojPath = model.effectiveMmprojPath;
      yield TextDeltaEvent(
        needsExternalVisionServer
            ? '⚠️ **Для анализа изображений через Vision-модель (${model.name}) нужен `--mmproj` проектор**\n\n'
                '${mmprojPath != null ? 'Проектор найден (`$mmprojPath`) — перезагрузите модель в «Локальные модели», чтобы подхватить `mtmd`.\n\n' : 'Скачайте `--mmproj` в каталоге моделей (или запустите `llama-server` в «AI-Кластер»).'}\n'
                'Для обычных текстовых запросов без фото уберите вложение.'
            : '⚠️ **Встроенный `llama.cpp` плагин работает на Android и iOS**\n\n'
                'На **${kIsWeb ? 'Web' : Platform.operatingSystem}** запустите:\n'
                '- **llama-server** в **Настройки → Локальные модели → AI-Кластер** (`http://127.0.0.1:8080/v1`), или\n'
                '- **Ollama** (`http://127.0.0.1:11434/v1`) в подключениях ИИ.',
      );
      yield const StreamDoneEvent();
      return;
    }

    if (native.loadedModelPath != effectivePath) {
      yield StreamErrorEvent(
        'Модель «${model.name}» не загружена в ОЗУ. Откройте «Локальные модели», выберите параметры и нажмите «Загрузить в ОЗУ».',
      );
      return;
    }
    await native.clearContext();

    // Extract first attached image to a temporary file for native `mtmd` vision.
    File? tempImageFile;
    if (requestHasImages && nativeVisionReady) {
      tempImageFile = await _extractFirstImageTempFile(request.messages);
    }

    final effectiveCtx = native.loadedContextSize > 0
        ? native.loadedContextSize
        : model.contextSize.clamp(512, 32768);
    final effectiveSizeBytes = native.loadedModelSizeBytes > 0
        ? native.loadedModelSizeBytes
        : model.fileSizeBytes;
    final isCompactModel =
        effectiveSizeBytes > 0 && effectiveSizeBytes <= 1400 * 1024 * 1024;

    final maxAllowedByCtx = (effectiveCtx - 256).clamp(256, 8192);
    final desiredOutput = model.maxOutputTokens.clamp(256, 8192);
    final effectiveMaxTokens = min(desiredOutput, maxAllowedByCtx);

    final cleanMessages = await _compactMessagesForLocalEngine(
      request.messages,
      tools: request.tools,
      effectiveCtx: effectiveCtx,
      reservedOutputTokens: effectiveMaxTokens,
      codingProjectMode: !isCompactModel,
      sessionKey: '${model.id}:${request.messages.firstOrNull?.id ?? 'chat'}',
      native: native,
      cancelToken: request.cancelToken,
    );

    if (request.cancelToken?.isCancelled ?? false) {
      if (tempImageFile != null) {
        try {
          if (await tempImageFile.exists()) await tempImageFile.delete();
        } catch (_) {}
      }
      yield const StreamDoneEvent();
      return;
    }

    final structuredMsgs = [
      for (final m in cleanMessages)
        {
          'role': m.role == MessageRole.system
              ? 'system'
              : (m.role == MessageRole.assistant ? 'assistant' : 'user'),
          'content': m.content,
        },
    ];

    request.cancelToken?.whenCancel.then((_) {
      native.stop();
    });

    final stopwatch = Stopwatch()..start();
    var tokenCount = 0;
    var realCompletionTokens = 0;
    final stopFilter = LocalStopTokenFilter();
    var isFirstYield = true;
    native.setGeneratingState(true);

    try {
      final stream = native.generateChatStream(
        messages: structuredMsgs,
        imagePath: tempImageFile?.path,
        maxTokens: effectiveMaxTokens,
        temperature: request.params.temperature.clamp(0.05, 1.2),
        topP: request.params.topP,
        topK: 40,
        repeatPenalty: isCompactModel ? 1.15 : 1.10,
      );

      await for (final chunk in stream) {
        if (request.cancelToken?.isCancelled ?? false) {
          await native.stop();
          break;
        }
        if (chunk.tokensGenerated > 0) {
          realCompletionTokens = chunk.tokensGenerated;
        }
        if (chunk.delta.isEmpty) continue;

        final processed = stopFilter.processToken(chunk.delta);
        if (stopFilter.isStopped) {
          if (processed != null && processed.isNotEmpty) {
            yield TextDeltaEvent(processed);
            tokenCount++;
          }
          await native.stop();
          break;
        }

        if (processed != null && processed.isNotEmpty) {
          var cleanToken = processed;
          if (isFirstYield) {
            cleanToken = cleanToken.replaceFirst(
              RegExp(
                r'^(<\|im_start\|>assistant\s*|<\|start_header_id\|>assistant<\|end_header_id\|>\s*|Assistant:\s*|PocketStrike:\s*|AI:\s*|<start_of_turn>model\s*|model\s*\n*|<turn_context>[\s\S]*?</turn_context>\s*)',
                caseSensitive: false,
              ),
              '',
            );
            if (cleanToken.trim().isNotEmpty) {
              isFirstYield = false;
            }
          }

          if (cleanToken.isNotEmpty) {
            yield TextDeltaEvent(cleanToken);
            tokenCount++;
            final curSec = stopwatch.elapsedMilliseconds / 1000.0;
            final tps = chunk.tokensPerSec > 0
                ? chunk.tokensPerSec
                : (curSec > 0.12 ? tokenCount / curSec : 0.0);
            if (tps > 0 && tokenCount % 2 == 0) {
              native.setGeneratingState(true, tokensPerSec: tps);
              yield SpeedMetricsEvent(
                tokensPerSecond: tps,
                tokenCount: realCompletionTokens > 0
                    ? realCompletionTokens
                    : tokenCount,
                latencyMs: stopwatch.elapsedMilliseconds,
              );
            }
          }
        }
      }

      final remaining = stopFilter.flush();
      if (remaining != null && remaining.isNotEmpty) {
        yield TextDeltaEvent(remaining);
        tokenCount++;
      }
    } catch (e) {
      yield StreamErrorEvent('Ошибка llama.cpp: $e');
      return;
    } finally {
      native.setGeneratingState(false);
      stopwatch.stop();
      if (tempImageFile != null) {
        try {
          if (await tempImageFile.exists()) await tempImageFile.delete();
        } catch (_) {}
      }
    }

    if (tokenCount == 0 && !(request.cancelToken?.isCancelled ?? false)) {
      yield TextDeltaEvent(
        '⚠️ Локальная модель **${model.name}** не вернула текст. '
        'Для офлайн-кодинга на телефоне рекомендуем **`qwen2.5-coder-1.5b-instruct-q4_k_m.gguf`** (`1.04 ГБ`) или **Gemma 4 E2B** (`LiteRT-LM`).',
      );
      tokenCount = 1;
    }

    final finalTokens = realCompletionTokens > 0 ? realCompletionTokens : tokenCount;
    final totalSec = stopwatch.elapsedMilliseconds / 1000.0;
    if (totalSec > 0 && finalTokens > 0) {
      final finalTps = finalTokens / totalSec;
      native.setGeneratingState(false, tokensPerSec: finalTps);
      yield SpeedMetricsEvent(
        tokensPerSecond: finalTps,
        tokenCount: finalTokens,
        latencyMs: stopwatch.elapsedMilliseconds,
      );
    }

    yield UsageEvent(UsageInfo(
      promptTokens: cleanMessages.fold<int>(
        0,
        (acc, m) => acc + LocalTokenEstimator.estimateMessageTokens(m.content),
      ),
      completionTokens: finalTokens,
    ));
    yield const StreamDoneEvent();
  }

  Future<File?> _extractFirstImageTempFile(List<ChatMessage> messages) async {
    for (var i = messages.length - 1; i >= 0; i--) {
      final m = messages[i];
      if (m.role != MessageRole.user) continue;
      if (m.imageDataUrls.isNotEmpty) {
        final dataUrl = m.imageDataUrls.first;
        final comma = dataUrl.indexOf(',');
        if (comma != -1) {
          try {
            final bytes = base64Decode(dataUrl.substring(comma + 1));
            final dir = await getTemporaryDirectory();
            final out = File(
              '${dir.path}/qide_vl_${DateTime.now().microsecondsSinceEpoch}.jpg',
            );
            await out.writeAsBytes(bytes, flush: true);
            return out;
          } catch (_) {}
        }
      }
    }
    return null;
  }

  static final _turnContextBlockRe = RegExp(
    r'<turn_context>[\s\S]*?</turn_context>',
    caseSensitive: false,
  );
  static final _strayTurnContextRe = RegExp(
    r'</?turn_context>',
    caseSensitive: false,
  );

  static String _stripTurnContext(String raw) => raw
      .replaceAll(_turnContextBlockRe, '')
      .replaceAll(_strayTurnContextRe, '')
      .trim();

  static const List<String> _coreLocalToolPriority = [
    'listFiles',
    'readFile',
    'writeFile',
    'editFile',
    'multiEditFile',
    'grepInFiles',
    'searchFiles',
    'globFiles',
    'findSymbol',
    'runCommand',
    'verifyProject',
    'getLspDiagnostics',
    'activeEditorFile',
    'createDirectory',
    'deleteFile',
    'updatePlan',
  ];

  static String _extractProjectContext(
    List<ChatMessage> messages, {
    required int maxRepoMapChars,
  }) {
    String workspaceRoot = '';
    String activeFile = '';
    String repoMap = '';

    for (final m in messages) {
      if (m.role == MessageRole.system) {
        final wsMatch = RegExp(
          r'Workspace root:\s*([^\n]+)',
          caseSensitive: false,
        ).firstMatch(m.content);
        if (wsMatch != null) {
          final ws = wsMatch.group(1)?.trim() ?? '';
          if (ws.isNotEmpty && ws != '(none open)') {
            workspaceRoot = ws;
          }
        }
        var mapIdx = m.content.indexOf('[PERSISTENT PROJECT MAP');
        if (mapIdx == -1) {
          mapIdx = m.content.indexOf('[PROJECT MAP');
        }
        if (mapIdx == -1) {
          mapIdx = m.content.indexOf('[WORKSPACE REPO MAP');
        }
        if (mapIdx != -1) {
          final afterHeader = m.content.indexOf('\n', mapIdx);
          if (afterHeader != -1) {
            var mapBody = m.content.substring(afterHeader + 1);
            final nextSec = RegExp(r'\n#+\s').firstMatch(mapBody);
            if (nextSec != null) {
              mapBody = mapBody.substring(0, nextSec.start);
            }
            mapBody = mapBody.trim();
            if (mapBody.length > maxRepoMapChars) {
              mapBody = '${mapBody.substring(0, maxRepoMapChars)}\n…(truncated)';
            }
            repoMap = mapBody;
          }
        }
      } else if (m.role == MessageRole.user) {
        final afMatch = RegExp(
          r'Active editor file:\s*([^\n<]+)',
          caseSensitive: false,
        ).firstMatch(m.content);
        if (afMatch != null) {
          final af = afMatch.group(1)?.trim() ?? '';
          if (af.isNotEmpty) activeFile = af;
        }
      }
    }

    final buf = StringBuffer();
    if (workspaceRoot.isNotEmpty) {
      buf.writeln('Open project workspace: $workspaceRoot');
    }
    if (activeFile.isNotEmpty) {
      buf.writeln('Active editor file: $activeFile');
    }
    if (repoMap.isNotEmpty) {
      buf.writeln('Project structure & files:\n$repoMap');
    }
    return buf.toString().trim();
  }

  static String _buildCompactToolInstructions(
    List<ProviderToolSpec> tools, {
    required int maxTools,
  }) {
    if (tools.isEmpty) return '';
    final byName = {for (final t in tools) t.name: t};
    final ordered = <ProviderToolSpec>[];
    final picked = <String>{};
    for (final name in _coreLocalToolPriority) {
      final t = byName[name];
      if (t != null && picked.add(t.name)) {
        ordered.add(t);
        if (ordered.length >= maxTools) break;
      }
    }
    if (ordered.length < maxTools) {
      for (final t in tools) {
        if (t.name.startsWith('mcp__')) continue;
        if (picked.add(t.name)) {
          ordered.add(t);
          if (ordered.length >= maxTools) break;
        }
      }
    }
    if (ordered.isEmpty) return '';

    final buf = StringBuffer()
      ..writeln('Available IDE tools (you CAN inspect/edit real project files and run commands):');
    for (final t in ordered) {
      final props = t.parameters['properties'];
      final reqList = (t.parameters['required'] as List?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{};
      final paramSig = <String>[];
      if (props is Map) {
        for (final k in props.keys.take(4)) {
          final key = k.toString();
          paramSig.add(reqList.contains(key) ? key : '$key?');
        }
      }
      var desc = t.description.replaceAll(RegExp(r'\s+'), ' ').trim();
      final dot = desc.indexOf('.');
      if (dot > 12 && dot < 95) {
        desc = desc.substring(0, dot + 1);
      } else if (desc.length > 90) {
        desc = '${desc.substring(0, 87)}…';
      }
      buf.writeln('- ${t.name}(${paramSig.join(', ')}): $desc');
    }
    buf.writeln(
      '\nTo call a tool, output ONLY this exact tag format:\n'
      '<tool_call>\n'
      '{"name": "toolName", "arguments": {"param": "value"}}\n'
      '</tool_call>\n'
      'Rules: Always use tools (e.g. listFiles, readFile, writeFile, editFile, runCommand) to inspect or modify the project instead of guessing. '
      'After calling a tool, stop and wait for its result before answering.',
    );
    return buf.toString().trim();
  }

  static Future<List<ChatMessage>> _compactMessagesForLocalEngine(
    List<ChatMessage> messages, {
    required List<ProviderToolSpec> tools,
    required int effectiveCtx,
    required int reservedOutputTokens,
    required bool codingProjectMode,
    required String sessionKey,
    required LocalLlamaNativeService native,
    CancelToken? cancelToken,
  }) async {
    final sanitized = _sanitizeMessagesForLocalEngine(
      messages,
      tools: tools,
      maxHistoryChars: (effectiveCtx * 8).clamp(8000, 128000),
      maxPerMsgChars: (effectiveCtx * 2).clamp(2000, 48000),
      maxTurns: 48,
      effectiveCtx: effectiveCtx,
      codingProjectMode: codingProjectMode,
    );
    if (sanitized.length <= 2) return sanitized;

    final systemMsg = sanitized.first;
    final allTurns = sanitized.sublist(1);
    final pendingLastUser =
        allTurns.isNotEmpty && allTurns.last.role == MessageRole.user
            ? allTurns.last
            : null;
    final candidateHistory = pendingLastUser != null
        ? allTurns.sublist(0, allTurns.length - 1)
        : allTurns;
    if (candidateHistory.isEmpty) return sanitized;

    final systemTokens =
        LocalTokenEstimator.estimateMessageTokens(systemMsg.content);
    final pendingTokens = pendingLastUser != null
        ? LocalTokenEstimator.estimateMessageTokens(pendingLastUser.content)
        : 0;

    final compacted = await LocalContextCompactor.instance.compactIfNeeded(
      cacheKey: sessionKey,
      candidateHistory: candidateHistory,
      maxContextTokens: effectiveCtx,
      systemTokens: systemTokens,
      toolTokens: pendingTokens,
      reservedOutputTokens: reservedOutputTokens,
      summarizer: (prompt, maxOut) async {
        if (cancelToken?.isCancelled ?? false) return null;
        final sb = StringBuffer();
        await native.clearContext();
        await for (final chunk in native.generateChatStream(
          messages: [
            {'role': 'user', 'content': prompt},
          ],
          maxTokens: maxOut.clamp(64, 512),
          temperature: 0.2,
          topP: 0.85,
          topK: 20,
        )) {
          if (cancelToken?.isCancelled ?? false) return null;
          sb.write(chunk.delta);
        }
        await native.clearContext();
        return sb.toString().trim();
      },
    );

    if (compacted.wasCompacted) {
      LogService.log(
        '[ContextCompactor] ${compacted.algorithm.name}: dropped '
        '${compacted.droppedMessages} turns (~${compacted.estimatedInputTokens} tok / $effectiveCtx ctx)',
      );
    }

    return [
      systemMsg,
      ...compacted.history,
      if (pendingLastUser != null) pendingLastUser,
    ];
  }

  static List<ChatMessage> _sanitizeMessagesForLocalEngine(
    List<ChatMessage> messages, {
    List<ProviderToolSpec> tools = const [],
    int maxHistoryChars = 6000,
    int maxPerMsgChars = 4000,
    int maxTurns = 16,
    int effectiveCtx = 4096,
    bool codingProjectMode = false,
  }) {
    final cleanedTurns = <ChatMessage>[];
    for (final m in messages) {
      if (m.role == MessageRole.system) continue;
      if (m.role == MessageRole.tool) {
        final rawOut = m.content.trim();
        if (rawOut.isEmpty) continue;
        final cap = (maxPerMsgChars * 0.7).round().clamp(600, 12000);
        final clipped =
            rawOut.length > cap ? '${rawOut.substring(0, cap)}\n…(truncated)' : rawOut;
        cleanedTurns.add(
          ChatMessage(
            id: m.id,
            role: MessageRole.user,
            content: '[Tool result: ${m.toolName ?? 'tool'}]\n$clipped',
          ),
        );
        continue;
      }

      var cleaned = _stripTurnContext(m.content);
      if (m.role == MessageRole.assistant && m.toolCalls.isNotEmpty) {
        final callsBuf = StringBuffer();
        if (cleaned.isNotEmpty) callsBuf.writeln(cleaned);
        for (final tc in m.toolCalls) {
          final argsStr = tc.argumentsJson.trim().isEmpty ? '{}' : tc.argumentsJson;
          callsBuf.writeln(
            '<tool_call>\n{"name": ${jsonEncode(tc.name)}, "arguments": $argsStr}\n</tool_call>',
          );
        }
        cleaned = callsBuf.toString().trim();
      }
      if (cleaned.isEmpty) continue;
      if (m.role == MessageRole.assistant &&
          m.toolCalls.isEmpty &&
          cleaned.startsWith('Active editor file:')) {
        continue;
      }
      cleanedTurns.add(
        ChatMessage(
          id: m.id,
          role: m.role,
          content: cleaned.length > maxPerMsgChars
              ? '${cleaned.substring(0, maxPerMsgChars)}…'
              : cleaned,
        ),
      );
    }

    final selected = <ChatMessage>[];
    var used = 0;
    for (var i = cleanedTurns.length - 1; i >= 0; i--) {
      final msg = cleanedTurns[i];
      if (selected.isNotEmpty &&
          (used + msg.content.length > maxHistoryChars ||
              selected.length >= maxTurns)) {
        break;
      }
      selected.add(msg);
      used += msg.content.length;
    }

    final projectCtx = _extractProjectContext(
      messages,
      maxRepoMapChars: !codingProjectMode
          ? 400
          : (effectiveCtx >= 8192 ? 2000 : 750),
    );
    final toolBlock = _buildCompactToolInstructions(
      tools,
      maxTools: !codingProjectMode ? 6 : (effectiveCtx >= 8192 ? 12 : 8),
    );

    final sysBuf = StringBuffer();
    if (codingProjectMode) {
      sysBuf.writeln(
        'You are Quantum IDE Local AI powered by llama.cpp. '
        'You are an expert software architect and full-stack developer capable of inspecting, editing, and creating complete multi-file projects using IDE tools. '
        'Always reply in the same language as the user (reply in Russian if the user writes in Russian). '
        'Never output raw <turn_context> tags.',
      );
    } else {
      sysBuf.writeln(
        'You are Quantum IDE Local AI, a helpful coding assistant inside Quantum IDE. '
        'Answer directly in the same language as the user (reply in Russian if the user writes in Russian). '
        'Never output raw <turn_context> tags.',
      );
    }
    if (projectCtx.isNotEmpty) {
      sysBuf
        ..writeln()
        ..writeln(projectCtx);
    }
    if (toolBlock.isNotEmpty) {
      sysBuf
        ..writeln()
        ..writeln(toolBlock);
    }

    return [
      ChatMessage(
        id: 'local_sys',
        role: MessageRole.system,
        content: sysBuf.toString().trim(),
      ),
      ...selected.reversed,
    ];
  }

  static Future<String?> _probeLocalLlamaServer() async {
    try {
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(milliseconds: 900),
        receiveTimeout: const Duration(milliseconds: 900),
      ));
      final res = await dio.get<dynamic>('http://127.0.0.1:8080/health');
      if (res.statusCode == 200) {
        return 'http://127.0.0.1:8080/v1';
      }
    } catch (_) {}
    return null;
  }

  Stream<ChatStreamEvent> _streamLocalImageGeneration(
    String userPrompt,
    ChatRequest request,
    LocalModelInfo? model,
  ) async* {
    var cleanPrompt = userPrompt
        .replaceFirst(RegExp(r'^/image\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^/img\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^generate an image of\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^generate image of\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^generate an image\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^generate image\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^create an image of\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^create image of\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^create image\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^draw an image of\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^draw a\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^draw\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^paint an image of\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^paint\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^imagine\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^make an image of\s*', caseSensitive: false), '')
        .trim();

    if (cleanPrompt.isEmpty) cleanPrompt = userPrompt.trim();
    if (cleanPrompt.isEmpty) cleanPrompt = 'Cyberpunk futuristic skyline';

    final aspectRatio = model?.aspectRatio ?? '1:1';
    final stopwatch = Stopwatch()..start();

    try {
      final imageFile = await synthesizeImageDirect(
        prompt: cleanPrompt,
        aspectRatio: aspectRatio,
      );
      stopwatch.stop();

      yield TextDeltaEvent('Here is your image:\n\n![Generated Image](file://${imageFile.path})');
      yield const UsageEvent(UsageInfo(promptTokens: 24, completionTokens: 120));
      yield const StreamDoneEvent();
    } catch (e) {
      stopwatch.stop();
      yield StreamErrorEvent('Failed to synthesize image on device: $e');
    }
  }

  /// Public static method for synthesizing images from prompts (used by chat & agent tools).
  static Future<File> synthesizeImageDirect({
    required String prompt,
    String aspectRatio = '1:1',
  }) async {
    final int width;
    final int height;
    switch (aspectRatio) {
      case '16:9':
        width = 1280;
        height = 720;
        break;
      case '9:16':
        width = 720;
        height = 1280;
        break;
      case '4:3':
        width = 1024;
        height = 768;
        break;
      case '3:4':
        width = 768;
        height = 1024;
        break;
      case '1:1':
      default:
        width = 1024;
        height = 1024;
        break;
    }

    String enhancedPrompt = prompt.trim();
    final lowerPrompt = enhancedPrompt.toLowerCase();
    final hasQualityKeywords = lowerPrompt.contains('detailed') ||
        lowerPrompt.contains('photorealistic') ||
        lowerPrompt.contains('hyperrealistic') ||
        lowerPrompt.contains('masterpiece') ||
        lowerPrompt.contains('4k') ||
        lowerPrompt.contains('8k') ||
        lowerPrompt.contains('sharp');

    if (!hasQualityKeywords) {
      enhancedPrompt =
          '$enhancedPrompt, highly detailed, sharp focus, 8k uhd, photorealistic, intricate textures, clear detailed eyes, masterpiece';
    }

    final seed = (prompt.hashCode.abs() + DateTime.now().millisecondsSinceEpoch) % 10000000;
    final cleanPrompt = Uri.encodeComponent(enhancedPrompt);

    final urlsToTry = [
      'https://image.pollinations.ai/prompt/$cleanPrompt?width=$width&height=$height&seed=$seed&nologo=true&model=flux&enhance=true',
      'https://image.pollinations.ai/prompt/$cleanPrompt?width=$width&height=$height&seed=$seed&nologo=true&model=flux',
      'https://image.pollinations.ai/prompt/$cleanPrompt?width=$width&height=$height&seed=$seed&nologo=true&model=flux-realism',
      'https://image.pollinations.ai/prompt/$cleanPrompt?width=$width&height=$height&seed=$seed&nologo=true&model=turbo',
      'https://image.pollinations.ai/prompt/$cleanPrompt?width=1024&height=1024&seed=$seed&nologo=true',
    ];

    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 60),
        responseType: ResponseType.bytes,
      ),
    );

    for (final url in urlsToTry) {
      try {
        debugPrint('[NeuralImageGen] Requesting FLUX high-res: $url');
        final response = await dio.get<List<int>>(url);
        if (response.statusCode == 200 &&
            response.data != null &&
            response.data!.isNotEmpty) {
          final dir = await getApplicationDocumentsDirectory();
          if (!dir.existsSync()) {
            await dir.create(recursive: true);
          }
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          final file = File('${dir.path}/local_gen_$timestamp.jpg');
          await file.writeAsBytes(response.data!, flush: true);
          return file;
        }
      } catch (e) {
        debugPrint('[NeuralImageGen] Attempt failed ($url): $e');
      }
    }

    return _createLocalArtwork(prompt, aspectRatio);
  }

  static Future<File> _createLocalArtwork(String prompt, String aspectRatio) async {
    final dir = await getApplicationDocumentsDirectory();
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    final outPath =
        '${dir.path}/local_gen_${DateTime.now().millisecondsSinceEpoch}.png';
    final res = await QuantumCoreBridge.instance.imageGenerateArtwork(
      prompt: prompt,
      aspectRatio: aspectRatio,
      outputPath: outPath,
    );
    if (res == null || !res.ok) {
      throw Exception(
        res?.error ?? 'Native offline artwork generator is unavailable',
      );
    }
    return File(res.outputPath.isNotEmpty ? res.outputPath : outPath);
  }
}

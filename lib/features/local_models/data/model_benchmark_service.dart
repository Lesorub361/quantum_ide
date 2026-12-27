import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/core/services/system_stats_service.dart';
import 'package:quantum_ide/core/storage/prefs_provider.dart';
import 'package:quantum_ide/features/local_models/data/edge_ai_service.dart';
import 'package:quantum_ide/features/local_models/data/local_model_engine.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';
import 'package:quantum_ide/features/providers/domain/ai_provider.dart';

/// Aggregated statistics for a single benchmark series (min / avg / max).
class BenchmarkMetricStats {
  const BenchmarkMetricStats({
    required this.min,
    required this.avg,
    required this.max,
  });

  final double min;
  final double avg;
  final double max;

  factory BenchmarkMetricStats.fromValues(List<double> values) {
    if (values.isEmpty) {
      return const BenchmarkMetricStats(min: 0, avg: 0, max: 0);
    }
    var lo = values.first;
    var hi = values.first;
    var sum = 0.0;
    for (final v in values) {
      if (v < lo) lo = v;
      if (v > hi) hi = v;
      sum += v;
    }
    return BenchmarkMetricStats(min: lo, avg: sum / values.length, max: hi);
  }

  Map<String, dynamic> toJson() => {'min': min, 'avg': avg, 'max': max};

  factory BenchmarkMetricStats.fromJson(Map<String, dynamic> json) =>
      BenchmarkMetricStats(
        min: (json['min'] as num?)?.toDouble() ?? 0,
        avg: (json['avg'] as num?)?.toDouble() ?? 0,
        max: (json['max'] as num?)?.toDouble() ?? 0,
      );
}

/// Persisted result of one local model benchmark run (modeled on
/// Google AI Edge Gallery's `LlmBenchmarkRunner.kt`).
class ModelBenchmarkResult {
  const ModelBenchmarkResult({
    required this.id,
    required this.modelId,
    required this.modelName,
    required this.engineLabel,
    required this.backendLabel,
    required this.timestamp,
    required this.runCount,
    required this.initTimeMs,
    required this.ttftMs,
    required this.prefillTokPerSec,
    required this.decodeTokPerSec,
    required this.avgTokensGenerated,
    required this.peakRamMb,
    this.error,
  });

  final String id;
  final String modelId;
  final String modelName;
  final String engineLabel;
  final String backendLabel;
  final DateTime timestamp;
  final int runCount;
  final double initTimeMs;
  final BenchmarkMetricStats ttftMs;
  final BenchmarkMetricStats prefillTokPerSec;
  final BenchmarkMetricStats decodeTokPerSec;
  final double avgTokensGenerated;
  final double peakRamMb;
  final String? error;

  Map<String, dynamic> toJson() => {
        'id': id,
        'modelId': modelId,
        'modelName': modelName,
        'engineLabel': engineLabel,
        'backendLabel': backendLabel,
        'timestamp': timestamp.toIso8601String(),
        'runCount': runCount,
        'initTimeMs': initTimeMs,
        'ttftMs': ttftMs.toJson(),
        'prefillTokPerSec': prefillTokPerSec.toJson(),
        'decodeTokPerSec': decodeTokPerSec.toJson(),
        'avgTokensGenerated': avgTokensGenerated,
        'peakRamMb': peakRamMb,
        'error': error,
      };

  factory ModelBenchmarkResult.fromJson(Map<String, dynamic> json) =>
      ModelBenchmarkResult(
        id: json['id'] as String? ?? '',
        modelId: json['modelId'] as String? ?? '',
        modelName: json['modelName'] as String? ?? 'model',
        engineLabel: json['engineLabel'] as String? ?? 'Local',
        backendLabel: json['backendLabel'] as String? ?? 'CPU',
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
            DateTime.now(),
        runCount: (json['runCount'] as num?)?.toInt() ?? 1,
        initTimeMs: (json['initTimeMs'] as num?)?.toDouble() ?? 0,
        ttftMs: BenchmarkMetricStats.fromJson(
          (json['ttftMs'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        prefillTokPerSec: BenchmarkMetricStats.fromJson(
          (json['prefillTokPerSec'] as Map?)?.cast<String, dynamic>() ??
              const {},
        ),
        decodeTokPerSec: BenchmarkMetricStats.fromJson(
          (json['decodeTokPerSec'] as Map?)?.cast<String, dynamic>() ??
              const {},
        ),
        avgTokensGenerated:
            (json['avgTokensGenerated'] as num?)?.toDouble() ?? 0,
        peakRamMb: (json['peakRamMb'] as num?)?.toDouble() ?? 0,
        error: json['error'] as String?,
      );
}

class BenchmarkProgress {
  const BenchmarkProgress({
    required this.currentRun,
    required this.totalRuns,
    required this.phase,
    this.lastTtftMs,
    this.lastDecodeTps,
  });

  final int currentRun;
  final int totalRuns;
  final String phase;
  final double? lastTtftMs;
  final double? lastDecodeTps;
}

final modelBenchmarkHistoryProvider = NotifierProvider<
    ModelBenchmarkHistoryNotifier, List<ModelBenchmarkResult>>(
  ModelBenchmarkHistoryNotifier.new,
);

class ModelBenchmarkHistoryNotifier
    extends Notifier<List<ModelBenchmarkResult>> {
  static const _prefsKey = 'quantum_model_benchmark_history_v1';
  static const _maxStored = 30;

  @override
  List<ModelBenchmarkResult> build() {
    try {
      final raw = ref.watch(sharedPreferencesProvider).getString(_prefsKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List;
      return decoded
          .whereType<Map>()
          .map((e) => ModelBenchmarkResult.fromJson(e.cast<String, dynamic>()))
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<void> addResult(ModelBenchmarkResult result) async {
    final next = [result, ...state].take(_maxStored).toList(growable: false);
    state = next;
    try {
      await ref.read(sharedPreferencesProvider).setString(
            _prefsKey,
            jsonEncode(next.map((r) => r.toJson()).toList()),
          );
    } catch (_) {}
  }

  Future<void> clear() async {
    state = const [];
    try {
      await ref.read(sharedPreferencesProvider).remove(_prefsKey);
    } catch (_) {}
  }
}

/// Executes repeatable on-device LLM benchmarks (init time, TTFT, prefill tok/s,
/// decode tok/s, peak RAM) across Google LiteRT-LM (GPU/CPU) and llama.cpp GGUF.
class ModelBenchmarkRunner {
  ModelBenchmarkRunner._();

  static const _standardPrompt =
      'Write a concise Dart function `bool isPrime(int n)` with doc comment and '
      'list 3 edge cases in bullet points.';

  /// Rough tokenizer-free prompt token estimate (~4 chars/token for English/code).
  static int estimatePromptTokens(String prompt) =>
      math.max(8, (prompt.length / 3.8).round());

  static Future<ModelBenchmarkResult> run({
    required LocalModelInfo model,
    required String requestedBackend, // 'gpu' | 'cpu' | 'auto'
    required int runCount,
    required int maxDecodeTokens,
    required double Function() readCurrentRamMb,
    bool unloadAfter = true,
    CancelToken? cancelToken,
    void Function(BenchmarkProgress progress)? onProgress,
  }) async {
    final safeRuns = runCount.clamp(1, 5);
    final safeMaxTokens = maxDecodeTokens.clamp(32, 256);
    final ttfts = <double>[];
    final prefills = <double>[];
    final decodes = <double>[];
    final tokenCounts = <int>[];
    final promptTokens = estimatePromptTokens(_standardPrompt);

    var peakRamMb = readCurrentRamMb();
    var initTimeMs = 0.0;
    var resolvedBackend = requestedBackend.toUpperCase();
    final engineLabel = model.engineBadge;

    try {
      onProgress?.call(BenchmarkProgress(
        currentRun: 0,
        totalRuns: safeRuns,
        phase: 'Загрузка модели ($resolvedBackend)…',
      ));

      final initSw = Stopwatch()..start();
      var loaded = false;
      if (model.isBuiltInAi) {
        loaded = await EdgeAiService.instance.loadBuiltInAi(model);
        resolvedBackend = EdgeAiService.instance.activeBackendLabel ?? 'OS AI';
      } else if (model.isLiteRtLm) {
        final preferGpu = requestedBackend != 'cpu';
        loaded = await EdgeAiService.instance.loadLiteRtModel(
          model.copyWith(
            gpuLayers: preferGpu ? 99 : 0,
            maxOutputTokens: safeMaxTokens,
          ),
          preferGpu: preferGpu,
        );
        resolvedBackend =
            EdgeAiService.instance.activeBackendLabel ?? resolvedBackend;
      } else {
        loaded = await LocalLlamaNativeService.instance.loadModel(
          model.copyWith(maxOutputTokens: safeMaxTokens),
        );
        final backend = LocalLlamaNativeService.instance.activeBackendLabel;
        resolvedBackend = backend.isNotEmpty
            ? 'llama.cpp ($backend)'
            : 'llama.cpp (CPU/GPU)';
      }
      initSw.stop();
      initTimeMs = initSw.elapsedMilliseconds.toDouble();
      peakRamMb = math.max(peakRamMb, readCurrentRamMb());

      if (!loaded) {
        final err = model.isLiteRtLm || model.isBuiltInAi
            ? (EdgeAiService.instance.lastLoadError ?? 'Ошибка загрузки LiteRT-LM')
            : (LocalLlamaNativeService.instance.lastLoadError ??
                'Ошибка загрузки GGUF');
        return ModelBenchmarkResult(
          id: 'bench_${DateTime.now().millisecondsSinceEpoch}',
          modelId: model.id,
          modelName: model.name,
          engineLabel: engineLabel,
          backendLabel: resolvedBackend,
          timestamp: DateTime.now(),
          runCount: 0,
          initTimeMs: initTimeMs,
          ttftMs: const BenchmarkMetricStats(min: 0, avg: 0, max: 0),
          prefillTokPerSec: const BenchmarkMetricStats(min: 0, avg: 0, max: 0),
          decodeTokPerSec: const BenchmarkMetricStats(min: 0, avg: 0, max: 0),
          avgTokensGenerated: 0,
          peakRamMb: peakRamMb,
          error: err,
        );
      }

      for (var i = 0; i < safeRuns; i++) {
        if (cancelToken?.isCancelled ?? false) {
          throw StateError('Бенчмарк отменён пользователем.');
        }
        onProgress?.call(BenchmarkProgress(
          currentRun: i + 1,
          totalRuns: safeRuns,
          phase: 'Прогон ${i + 1}/$safeRuns…',
        ));

        final req = ChatRequest(
          model: model.name,
          messages: [
            ChatMessage(
              id: 'bench_user_${DateTime.now().microsecondsSinceEpoch}',
              role: MessageRole.user,
              content: _standardPrompt,
            ),
          ],
          params: GenerationParams(
            temperature: 0.0,
            topP: 1.0,
            topK: 1,
            enableThinking: false,
            maxTokens: safeMaxTokens,
            systemPrompt: 'Respond concisely with code and brief bullets.',
          ),
          cancelToken: cancelToken,
        );

        final sw = Stopwatch()..start();
        double? ttft;
        var outChunks = 0;
        var outChars = 0;
        var thoughtChunks = 0;
        var thoughtChars = 0;

        final stream = (model.isLiteRtLm || model.isBuiltInAi)
            ? EdgeAiService.instance.streamChat(
                model.copyWith(
                  maxOutputTokens: safeMaxTokens,
                  topK: 1,
                  enableThinking: false,
                ),
                req,
                allowAutoLoad: true,
              )
            : LocalAIProvider(
                activeModel: model.copyWith(maxOutputTokens: safeMaxTokens),
              ).streamMessage(req);

        await for (final ev in stream) {
          if (cancelToken?.isCancelled ?? false) break;
          if (ev is TextDeltaEvent && ev.text.isNotEmpty) {
            ttft ??= sw.elapsedMilliseconds.toDouble();
            outChunks++;
            outChars += ev.text.length;
          } else if (ev is ReasoningDeltaEvent && ev.text.isNotEmpty) {
            // Thinking models (DeepSeek-R1 / Qwen3) often spend the entire
            // decode budget inside reasoning tokens; count them so decode
            // throughput does not falsely report 0.0 tok/s.
            ttft ??= sw.elapsedMilliseconds.toDouble();
            thoughtChunks++;
            thoughtChars += ev.text.length;
          } else if (ev is StreamErrorEvent) {
            throw StateError(ev.message);
          }
        }
        sw.stop();
        peakRamMb = math.max(peakRamMb, readCurrentRamMb());

        final totalMs = sw.elapsedMilliseconds.toDouble();
        final resolvedTtft = ttft ?? totalMs;
        final totalChunks = outChunks + thoughtChunks;
        final totalChars = outChars + thoughtChars;
        final estTokens =
            math.max(totalChunks, (totalChars / 3.8).round());
        final decodeMs = math.max(1.0, totalMs - resolvedTtft);
        final prefillTps =
            resolvedTtft > 1.0 ? promptTokens / (resolvedTtft / 1000.0) : 0.0;
        final decodeTps =
            estTokens > 1 ? (estTokens - 1) / (decodeMs / 1000.0) : 0.0;

        ttfts.add(resolvedTtft);
        prefills.add(prefillTps);
        decodes.add(decodeTps);
        tokenCounts.add(estTokens);

        onProgress?.call(BenchmarkProgress(
          currentRun: i + 1,
          totalRuns: safeRuns,
          phase: 'Готов прогон ${i + 1}/$safeRuns',
          lastTtftMs: resolvedTtft,
          lastDecodeTps: decodeTps,
        ));
      }

      final avgTok = tokenCounts.isEmpty
          ? 0.0
          : tokenCounts.reduce((a, b) => a + b) / tokenCounts.length;

      return ModelBenchmarkResult(
        id: 'bench_${DateTime.now().millisecondsSinceEpoch}',
        modelId: model.id,
        modelName: model.name,
        engineLabel: engineLabel,
        backendLabel: resolvedBackend,
        timestamp: DateTime.now(),
        runCount: ttfts.length,
        initTimeMs: initTimeMs,
        ttftMs: BenchmarkMetricStats.fromValues(ttfts),
        prefillTokPerSec: BenchmarkMetricStats.fromValues(prefills),
        decodeTokPerSec: BenchmarkMetricStats.fromValues(decodes),
        avgTokensGenerated: avgTok,
        peakRamMb: peakRamMb,
      );
    } catch (e) {
      return ModelBenchmarkResult(
        id: 'bench_${DateTime.now().millisecondsSinceEpoch}',
        modelId: model.id,
        modelName: model.name,
        engineLabel: engineLabel,
        backendLabel: resolvedBackend,
        timestamp: DateTime.now(),
        runCount: ttfts.length,
        initTimeMs: initTimeMs,
        ttftMs: BenchmarkMetricStats.fromValues(ttfts),
        prefillTokPerSec: BenchmarkMetricStats.fromValues(prefills),
        decodeTokPerSec: BenchmarkMetricStats.fromValues(decodes),
        avgTokensGenerated: 0,
        peakRamMb: peakRamMb,
        error: e.toString(),
      );
    } finally {
      if (unloadAfter) {
        try {
          if (model.isLiteRtLm || model.isBuiltInAi) {
            await EdgeAiService.instance.unload();
          } else {
            await LocalLlamaNativeService.instance.unload();
          }
        } catch (_) {}
      }
    }
  }
}

/// Reads live process/system RAM estimate in MB from [SystemStatsService].
double readLiveRamMb(WidgetRef ref) {
  final stats = ref.read(systemStatsProvider);
  if (stats.ramUsedGB > 0) return stats.ramUsedGB * 1024.0;
  return 0.0;
}

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/app/theme/glass_tokens.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';
import 'package:quantum_ide/features/local_models/data/local_model_store.dart';
import 'package:quantum_ide/features/local_models/data/model_benchmark_service.dart';
import 'package:quantum_ide/shared/widgets/app_icons.dart';

/// Opens the built-in CPU vs GPU (OpenCL) benchmark sheet modeled on
/// Google AI Edge Gallery's `BenchmarkScreen.kt`.
Future<void> showModelBenchmarkSheet(
  BuildContext context, {
  LocalModelInfo? initialModel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.88,
      child: ModelBenchmarkSheet(initialModelId: initialModel?.id),
    ),
  );
}

class ModelBenchmarkSheet extends ConsumerStatefulWidget {
  const ModelBenchmarkSheet({super.key, this.initialModelId});

  final String? initialModelId;

  @override
  ConsumerState<ModelBenchmarkSheet> createState() =>
      _ModelBenchmarkSheetState();
}

class _ModelBenchmarkSheetState extends ConsumerState<ModelBenchmarkSheet> {
  String? _selectedModelId;
  String _backend = 'gpu';
  int _runs = 2;
  int _maxTokens = 96;
  bool _running = false;
  BenchmarkProgress? _progress;
  ModelBenchmarkResult? _lastResult;
  CancelToken? _cancelToken;

  @override
  void initState() {
    super.initState();
    _selectedModelId = widget.initialModelId;
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  Future<void> _startBenchmark(List<LocalModelInfo> runnableModels) async {
    final model = runnableModels
        .where((m) => m.id == _selectedModelId)
        .firstOrNull ??
        runnableModels.firstOrNull;
    if (model == null || _running) return;

    final token = CancelToken();
    setState(() {
      _running = true;
      _cancelToken = token;
      _lastResult = null;
      _progress = const BenchmarkProgress(
        currentRun: 0,
        totalRuns: 1,
        phase: 'Подготовка…',
      );
    });

    final result = await ModelBenchmarkRunner.run(
      model: model,
      requestedBackend: model.isLiteRtLm ? _backend : 'cpu',
      runCount: _runs,
      maxDecodeTokens: _maxTokens,
      readCurrentRamMb: () => readLiveRamMb(ref),
      unloadAfter: true,
      cancelToken: token,
      onProgress: (p) {
        if (!mounted) return;
        setState(() => _progress = p);
      },
    );

    if (!mounted) return;
    await ref.read(modelBenchmarkHistoryProvider.notifier).addResult(result);
    if (!mounted) return;
    setState(() {
      _running = false;
      _cancelToken = null;
      _lastResult = result;
      _progress = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final scheme = Theme.of(context).colorScheme;
    final store = ref.watch(localModelStoreProvider);
    final history = ref.watch(modelBenchmarkHistoryProvider);

    final runnable = store.models
        .where((m) =>
            m.type != LocalModelType.imageModel &&
            !m.isEmbeddingModel &&
            (m.isBuiltInAi || m.isDownloaded))
        .toList();

    final selected = runnable.where((m) => m.id == _selectedModelId).firstOrNull ??
        runnable.firstOrNull;
    if (selected != null && _selectedModelId != selected.id) {
      _selectedModelId = selected.id;
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Row(
            children: [
              Icon(AppIcons.zap, size: 18, color: tokens.accent),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Бенчмарк моделей (CPU vs GPU)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              if (history.isNotEmpty)
                IconButton(
                  tooltip: 'Очистить историю',
                  icon: const Icon(AppIcons.trash, size: 18),
                  onPressed: _running
                      ? null
                      : () => ref
                          .read(modelBenchmarkHistoryProvider.notifier)
                          .clear(),
                ),
              IconButton(
                icon: const Icon(AppIcons.close, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (runnable.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'Нет скачанных чат-моделей. Скачайте хотя бы одну модель (.gguf или .litertlm), чтобы замерить TTFT, prefill и decode tok/s.',
                    style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                  ),
                )
              else ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'МОДЕЛЬ ДЛЯ ТЕСТА',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: selected?.id,
                        isExpanded: true,
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: [
                          for (final m in runnable)
                            DropdownMenuItem(
                              value: m.id,
                              child: Text(
                                '${m.name} (${m.engineBadge})',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12.5),
                              ),
                            ),
                        ],
                        onChanged: _running
                            ? null
                            : (v) => setState(() => _selectedModelId = v),
                      ),
                      const SizedBox(height: 12),
                      if (selected?.isLiteRtLm ?? false) ...[
                        const Text(
                          'УСКОРИТЕЛЬ (LITERT-LM)',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'gpu',
                              label: Text('GPU (OpenCL)'),
                            ),
                            ButtonSegment(
                              value: 'cpu',
                              label: Text('CPU'),
                            ),
                          ],
                          selected: {_backend},
                          onSelectionChanged: _running
                              ? null
                              : (s) => setState(() => _backend = s.first),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              initialValue: _runs,
                              isDense: true,
                              decoration: InputDecoration(
                                labelText: 'Прогоны',
                                isDense: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(value: 1, child: Text('1')),
                                DropdownMenuItem(value: 2, child: Text('2')),
                                DropdownMenuItem(value: 3, child: Text('3')),
                              ],
                              onChanged: _running
                                  ? null
                                  : (v) {
                                      if (v != null) setState(() => _runs = v);
                                    },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              initialValue: _maxTokens,
                              isDense: true,
                              decoration: InputDecoration(
                                labelText: 'Токенов',
                                isDense: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(value: 64, child: Text('64')),
                                DropdownMenuItem(value: 96, child: Text('96')),
                                DropdownMenuItem(value: 128, child: Text('128')),
                                DropdownMenuItem(value: 192, child: Text('192')),
                              ],
                              onChanged: _running
                                  ? null
                                  : (v) {
                                      if (v != null) {
                                        setState(() => _maxTokens = v);
                                      }
                                    },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: _running
                            ? OutlinedButton.icon(
                                icon: const Icon(AppIcons.stop, size: 15),
                                label: Text(
                                  _progress?.phase ?? 'Остановить…',
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onPressed: () => _cancelToken?.cancel(),
                              )
                            : FilledButton.icon(
                                icon: const Icon(AppIcons.play, size: 15),
                                label: const Text('Запустить бенчмарк'),
                                onPressed: () {
                                  HapticFeedback.mediumImpact();
                                  _startBenchmark(runnable);
                                },
                              ),
                      ),
                      if (_running) ...[
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: (_progress != null && _progress!.totalRuns > 0)
                              ? _progress!.currentRun / _progress!.totalRuns
                              : null,
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        'Модель автоматически выгружается из ОЗУ после завершения теста.',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_lastResult != null) ...[
                const SizedBox(height: 14),
                _buildResultCard(_lastResult!, tokens, scheme, highlight: true),
              ],
              if (history.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'ИСТОРИЯ СРАВНЕНИЙ (${history.length})',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 8),
                for (final r in history.take(12)) ...[
                  _buildResultCard(r, tokens, scheme),
                  const SizedBox(height: 8),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResultCard(
    ModelBenchmarkResult r,
    GlassTokens tokens,
    ColorScheme scheme, {
    bool highlight = false,
  }) {
    final hasErr = r.error != null && r.error!.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasErr
              ? Colors.redAccent.withValues(alpha: 0.5)
              : (highlight
                  ? tokens.accent.withValues(alpha: 0.7)
                  : scheme.outlineVariant.withValues(alpha: 0.4)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  r.modelName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: tokens.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${r.engineLabel} · ${r.backendLabel}',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: tokens.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (hasErr)
            Text(
              r.error!,
              style: const TextStyle(fontSize: 11.5, color: Colors.redAccent),
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _metric('Decode', '${r.decodeTokPerSec.avg.toStringAsFixed(1)} tok/s', tokens),
                _metric('Prefill', '${r.prefillTokPerSec.avg.toStringAsFixed(1)} tok/s', tokens),
                _metric('TTFT', '${r.ttftMs.avg.toStringAsFixed(0)} мс', tokens),
                _metric('Init', '${(r.initTimeMs / 1000).toStringAsFixed(1)} с', tokens),
                _metric('Пик ОЗУ', '${(r.peakRamMb / 1024).toStringAsFixed(2)} ГБ', tokens),
                _metric('Прогоны', '${r.runCount}', tokens),
              ],
            ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, GlassTokens tokens) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 9.5, color: tokens.textSecondary)),
        Text(
          value,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

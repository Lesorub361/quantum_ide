import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/features/providers/data/gemini_quota_service.dart';
import 'ai_connection.dart';
import 'roxum_chat_notifier.dart';

Future<void> showGeminiQuotaSheet(
  BuildContext context,
  WidgetRef ref, {
  AiConnection? connection,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: const Color(0xFF0F141E),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => GeminiStatusSheet(connection: connection),
  );
}

class GeminiStatusSheet extends ConsumerStatefulWidget {
  const GeminiStatusSheet({super.key, this.connection});

  final AiConnection? connection;

  @override
  ConsumerState<GeminiStatusSheet> createState() => _GeminiStatusSheetState();
}

class _GeminiStatusSheetState extends ConsumerState<GeminiStatusSheet> {
  String? _error;
  Timer? _tick;

  AiConnection? _resolveConnection() {
    if (widget.connection != null) return widget.connection;
    final all = AiConnection.allFromSettings(ref.read(settingsProvider));
    for (final c in all) {
      if (c.kind == 'gemini' ||
          c.baseUrl.toLowerCase().contains('generativelanguage.googleapis.com')) {
        return c;
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (GeminiQuotaTracker.instance.lastProbeResults.isEmpty) {
        _load(runLivePing: false);
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _load({required bool runLivePing}) async {
    final conn = _resolveConnection();
    if (conn == null || conn.apiKey.trim().isEmpty) {
      setState(() {
        _error = 'Добавьте Gemini API-ключ в разделе «Провайдеры».';
      });
      return;
    }
    setState(() => _error = null);
    try {
      await GeminiQuotaTracker.instance.fetchAndProbeModels(
        baseUrl: conn.baseUrl,
        apiKey: conn.apiKey,
        runLivePing: runLivePing,
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = '$e');
      }
    }
  }

  String _fmtLimit(int tokens) {
    if (tokens >= 1000000) return '${(tokens / 1000000).toStringAsFixed(1)}M';
    if (tokens >= 1000) return '${(tokens / 1000).round()}K';
    return '$tokens';
  }

  @override
  Widget build(BuildContext context) {
    final tracker = ref.watch(geminiQuotaTrackerProvider);
    final chatState = ref.watch(roxumChatProvider);
    final settings = ref.watch(settingsProvider);
    final conn = _resolveConnection();
    final activeModelId = chatState.selectedModelId ?? '';
    final available = ref.read(roxumChatProvider.notifier).availableModels(settings);
    final activeRawModel = available
            .where((m) => m.id == activeModelId)
            .map((m) => m.model)
            .firstOrNull ??
        (conn != null && conn.models.isNotEmpty
            ? conn.models.first
            : 'gemini-2.5-flash');
    final snap = tracker.snapshotFor(activeRawModel);
    final results = tracker.lastProbeResults;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.82,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    LucideIcons.gauge,
                    size: 16,
                    color: Color(0xFF38BDF8),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Лимиты и доступность Gemini',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        conn != null
                            ? '${conn.name} · ${conn.maskedApiKey}'
                            : 'Подключение не найдено',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(LucideIcons.x, size: 18, color: Colors.white70),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: _buildActiveQuotaCard(snap),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed:
                        tracker.isProbing ? null : () => _load(runLivePing: true),
                    icon: tracker.isProbing
                        ? const SizedBox(
                            width: 13,
                            height: 13,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : const Icon(LucideIcons.zap, size: 14),
                    label: Text(
                      tracker.isProbing
                          ? 'Проверка...'
                          : 'Проверить модели (Ping)',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF38BDF8),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed:
                      tracker.isProbing ? null : () => _load(runLivePing: false),
                  icon: const Icon(LucideIcons.refresh_cw, size: 14),
                  label: const Text('Список'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side: const BorderSide(color: Colors.white24),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.redAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  _error!,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 11,
                    color: Colors.redAccent.shade100,
                  ),
                ),
              ),
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Модели на вашем ключе (нажмите, чтобы выбрать)',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white60,
                ),
              ),
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? Center(
                    child: Text(
                      tracker.isProbing
                          ? 'Загрузка списка моделей Gemini...'
                          : 'Нажмите «Проверить модели (Ping)», чтобы увидеть\nкакие модели работают прямо сейчас.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        color: Colors.white38,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                    itemCount: results.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, i) {
                      final item = results[i];
                      final isSelected = item.modelId == activeRawModel;
                      return _buildModelTile(item, conn, isSelected);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveQuotaCard(GeminiModelUsageSnapshot snap) {
    final rpmRatio =
        (snap.rpmUsed / snap.tierLimit.rpm).clamp(0.0, 1.0);
    final rpdRatio =
        (snap.rpdUsed / snap.tierLimit.rpd).clamp(0.0, 1.0);
    final tpmRatio =
        (snap.tpmUsed / snap.tierLimit.tpm).clamp(0.0, 1.0);
    final retrySecs = snap.retrySecondsRemaining;

    Widget bar(String label, String value, double ratio, Color color) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: Colors.white54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  value,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 10,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ratio.clamp(0.02, 1.0),
                minHeight: 5,
                backgroundColor: Colors.white10,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF151C2B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: retrySecs > 0
              ? Colors.amberAccent.withValues(alpha: 0.5)
              : Colors.white12,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  snap.modelId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: retrySecs > 0
                      ? Colors.amberAccent.withValues(alpha: 0.16)
                      : const Color(0xFF10B981).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  retrySecs > 0
                      ? '429 · ждём $retrySecsс'
                      : snap.tierLimit.tierLabel,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: retrySecs > 0
                        ? Colors.amberAccent
                        : const Color(0xFF34D399),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              bar(
                'RPM (60с)',
                '${snap.rpmUsed}/${snap.tierLimit.rpm}',
                rpmRatio,
                rpmRatio > 0.8 ? Colors.redAccent : const Color(0xFF38BDF8),
              ),
              const SizedBox(width: 10),
              bar(
                'RPD (день)',
                '${snap.rpdUsed}/${snap.tierLimit.rpd}',
                rpdRatio,
                rpdRatio > 0.8 ? Colors.amberAccent : const Color(0xFF10B981),
              ),
              const SizedBox(width: 10),
              bar(
                'TPM (60с)',
                '${_fmtLimit(snap.tpmUsed)}/${_fmtLimit(snap.tierLimit.tpm)}',
                tpmRatio,
                tpmRatio > 0.8 ? Colors.orangeAccent : const Color(0xFFA78BFA),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Счётчик локальный за сессию (ориентир Google AI Studio Free Tier — API не отдаёт остаток в заголовках).',
            style: GoogleFonts.inter(fontSize: 9.5, color: Colors.white38),
          ),
          if (snap.lastError != null && snap.lastError!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Последняя ошибка: ${snap.lastError}',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 10,
                color: Colors.redAccent.shade100,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildModelTile(
    GeminiModelAvailability item,
    AiConnection? conn,
    bool isSelected,
  ) {
    final liveSnap = GeminiQuotaTracker.instance.snapshotFor(item.modelId);
    final retrySecs = liveSnap.retrySecondsRemaining;
    final (badgeColor, badgeText) = switch (item.state) {
      GeminiAvailabilityState.available => (
        const Color(0xFF34D399),
        item.latencyMs != null ? 'Доступна · ${item.latencyMs}мс' : 'Доступна',
      ),
      GeminiAvailabilityState.rateLimited => (
        Colors.amberAccent,
        retrySecs > 0 ? 'Лимит 429 · $retrySecsс' : 'Лимит 429',
      ),
      GeminiAvailabilityState.unavailable => (
        Colors.redAccent,
        'Недоступна',
      ),
      GeminiAvailabilityState.unknown => (
        Colors.white54,
        'Не проверено',
      ),
    };

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: conn == null
          ? null
          : () async {
              final optId = conn.modelOptionId(item.modelId);
              if (!conn.models.contains(item.modelId)) {
                final explicit = AiConnection.decode(
                  ref.read(settingsProvider).aiConnectionsJson,
                );
                final updatedConn = conn.copyWith(
                  models: [...conn.models, item.modelId],
                );
                final next = explicit.any((c) => c.id == conn.id)
                    ? [
                        for (final c in explicit)
                          if (c.id == conn.id) updatedConn else c,
                      ]
                    : [...explicit, updatedConn];
                await ref
                    .read(settingsProvider.notifier)
                    .setAiConnectionsJson(AiConnection.encode(next));
                await ref.read(roxumChatProvider.notifier).refreshAllModels();
              }
              ref.read(roxumChatProvider.notifier).selectModel(optId);
              if (mounted) Navigator.pop(context);
            },
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF38BDF8).withValues(alpha: 0.10)
              : const Color(0xFF151C2B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF38BDF8).withValues(alpha: 0.65)
                : Colors.white12,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.modelId,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badgeText,
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'In ${_fmtLimit(item.inputTokenLimit)} · Out ${_fmtLimit(item.outputTokenLimit)} · '
              '~${item.tierLimit.rpm} RPM / ${item.tierLimit.rpd} RPD'
              '${item.supportsThinking ? ' · Thinking' : ''}',
              style: GoogleFonts.inter(fontSize: 10.5, color: Colors.white60),
            ),
            if (item.state != GeminiAvailabilityState.available &&
                item.statusMessage != null &&
                item.statusMessage!.isNotEmpty &&
                item.statusMessage != 'OK') ...[
              const SizedBox(height: 4),
              Text(
                item.statusMessage!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 9.5,
                  color: item.state == GeminiAvailabilityState.rateLimited
                      ? Colors.amberAccent.shade100
                      : Colors.redAccent.shade100,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

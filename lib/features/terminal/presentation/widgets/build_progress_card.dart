import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/services/build_progress_tracker.dart';
import '../../../../l10n/app_localizations.dart';
import 'build_completion_dialog.dart';

/// Sleek, compact live build status card with minimalist stepper, clean error
/// summary, and on-demand log drawer.
class BuildProgressCard extends StatefulWidget {
  const BuildProgressCard({super.key, this.onInstall});

  final VoidCallback? onInstall;

  @override
  State<BuildProgressCard> createState() => _BuildProgressCardState();
}

class _BuildProgressCardState extends State<BuildProgressCard> {
  bool _showRawLog = false;

  static const _stages = [
    (BuildStage.pubGet, 'Пакеты'),
    (BuildStage.gradle, 'Gradle'),
    (BuildStage.compile, 'Компиляция'),
    (BuildStage.packaging, 'APK'),
  ];

  String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  /// Extracts the most useful human-readable error line instead of raw `* Try:` noise.
  String _bestErrorLine(BuildProgress p) {
    final tail = BuildProgressTracker.instance.logTail(40);
    for (final line in tail.reversed) {
      final t = line.trim();
      if (t.isEmpty ||
          t.startsWith('* Try:') ||
          t.startsWith('> Run with') ||
          t.startsWith('> Get more help') ||
          t == 'FAILURE: Build failed with an exception.') {
        continue;
      }
      if (t.startsWith('>') ||
          t.contains('error:') ||
          t.contains('Error:') ||
          t.contains('Exception:') ||
          t.contains('not specified') ||
          t.contains('Could not') ||
          t.contains('A problem occurred')) {
        return t.replaceFirst(RegExp(r'^>\s*'), '');
      }
    }
    for (final err in p.errors) {
      final t = err.trim();
      if (t.isNotEmpty && !t.startsWith('* Try:')) return t;
    }
    return '';
  }

  String _cleanStatusMessage(BuildProgress p, AppLocalizations l10n) {
    if (p.stage == BuildStage.failed) {
      final best = _bestErrorLine(p);
      return best.isNotEmpty ? best : 'Проверьте подробности в консоли ниже';
    }
    if (p.stage == BuildStage.done) {
      if (p.apkPath != null && p.apkPath!.isNotEmpty) {
        final name = p.apkPath!.split('/').last;
        return 'Готов файл: $name';
      }
      return 'Сборка успешно завершена';
    }
    if (p.active && p.sinceLastOutput.inSeconds >= 10) {
      return l10n.gradleQuietHeartbeat(p.sinceLastOutput.inSeconds);
    }
    final msg = p.message.trim();
    if (msg.isEmpty || msg.startsWith('* Try:')) {
      return switch (p.stage) {
        BuildStage.pubGet => 'Подготовка зависимостей…',
        BuildStage.gradle => 'Конфигурация Gradle…',
        BuildStage.compile => 'Компиляция кода…',
        BuildStage.packaging => 'Упаковка и подпись APK…',
        _ => 'Выполняется сборка…',
      };
    }
    return msg;
  }

  @override
  Widget build(BuildContext context) {
    final tracker = BuildProgressTracker.instance;
    final l10n = AppLocalizations.of(context)!;

    return ValueListenableBuilder<BuildProgress>(
      valueListenable: tracker.progress,
      builder: (context, p, _) {
        if (p.stage == BuildStage.idle) return const SizedBox.shrink();

        final cs = Theme.of(context).colorScheme;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final failed = p.stage == BuildStage.failed;
        final done = p.stage == BuildStage.done;

        final accent = failed
            ? const Color(0xFFF87171)
            : (done ? const Color(0xFF34D399) : const Color(0xFF60A5FA));
        final bgSurface = isDark
            ? const Color(0xFF121620).withValues(alpha: 0.92)
            : cs.surfaceContainerHighest.withValues(alpha: 0.9);
        final idx = _stages.indexWhere((e) => e.$1 == p.stage);
        final summaryText = _cleanStatusMessage(p, l10n);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.fromLTRB(10, 6, 10, 4),
          decoration: BoxDecoration(
            color: bgSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: accent.withValues(alpha: failed ? 0.35 : 0.28),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Ultra-thin top progress rail
              ClipRRect(
                child: SizedBox(
                  height: 2.5,
                  child: LinearProgressIndicator(
                    value: done || failed ? 1.0 : p.fraction,
                    backgroundColor: accent.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header row: status icon + title/subtitle + timer + compact actions
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: p.active
                                ? SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: accent,
                                    ),
                                  )
                                : Icon(
                                    failed
                                        ? LucideIcons.circle_alert
                                        : LucideIcons.circle_check,
                                    size: 15,
                                    color: accent,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      failed
                                          ? 'Сборка завершилась с ошибкой'
                                          : (done
                                              ? 'Сборка завершена'
                                              : 'Идёт сборка…'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: cs.onSurface,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cs.onSurface.withValues(alpha: 0.06),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      _fmt(p.elapsed),
                                      style: GoogleFonts.jetBrainsMono(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: cs.onSurface.withValues(alpha: 0.72),
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (summaryText.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  summaryText,
                                  maxLines: failed ? 2 : 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    height: 1.3,
                                    color: failed
                                        ? accent.withValues(alpha: 0.92)
                                        : cs.onSurface.withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        // Compact actions: Log toggle / Copy / Dismiss
                        _iconAction(
                          context,
                          icon: _showRawLog
                              ? LucideIcons.chevron_up
                              : LucideIcons.file_text,
                          tooltip: l10n.apkBuildLogToggle,
                          active: _showRawLog,
                          accent: accent,
                          onTap: () => setState(() => _showRawLog = !_showRawLog),
                        ),
                        if (failed)
                          _iconAction(
                            context,
                            icon: LucideIcons.copy,
                            tooltip: l10n.copy,
                            onTap: () {
                              final text = BuildProgressTracker.instance
                                  .logTail(120)
                                  .join('\n');
                              Clipboard.setData(ClipboardData(text: text));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(l10n.outputCopied),
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                            },
                          ),
                        _iconAction(
                          context,
                          icon: LucideIcons.x,
                          tooltip: l10n.cancel,
                          onTap: tracker.cancel,
                        ),
                      ],
                    ),

                    // Minimalist 4-step pipeline indicator (shown while active or done)
                    if (!failed) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          for (var i = 0; i < _stages.length; i++) ...[
                            _buildStepPill(
                              context,
                              label: _stages[i].$2,
                              completed: done || (idx > i),
                              current: !done && p.active && idx == i,
                              accent: accent,
                            ),
                            if (i < _stages.length - 1)
                              Expanded(
                                child: Container(
                                  height: 1.5,
                                  margin: const EdgeInsets.symmetric(horizontal: 4),
                                  decoration: BoxDecoration(
                                    color: (done || idx > i)
                                        ? accent.withValues(alpha: 0.55)
                                        : cs.onSurface.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(1),
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ],

                    // Success quick actions (Install / Inspect size)
                    if (done && (widget.onInstall != null || p.apkPath != null)) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (widget.onInstall != null)
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF10B981),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  minimumSize: const Size(0, 34),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                ),
                                onPressed: widget.onInstall,
                                icon: const Icon(LucideIcons.smartphone, size: 14),
                                label: Text(
                                  l10n.installApk,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          if (widget.onInstall != null && p.apkPath != null)
                            const SizedBox(width: 8),
                          if (p.apkPath != null)
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                minimumSize: const Size(0, 34),
                                side: BorderSide(
                                  color: cs.onSurface.withValues(alpha: 0.14),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              onPressed: () => BuildCompletionDialog.show(
                                context,
                                artifactPath: p.apkPath!,
                                elapsed: p.elapsed,
                              ),
                              icon: const Icon(LucideIcons.chart_pie, size: 13),
                              label: Text(
                                l10n.sizeInspectorLabel,
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],

                    // On-demand collapsible raw log drawer (hidden by default)
                    if (_showRawLog) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxHeight: 160),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.42),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                        child: SingleChildScrollView(
                          reverse: true,
                          child: SelectableText(
                            BuildProgressTracker.instance
                                .logTail(100)
                                .join('\n'),
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 10,
                              height: 1.4,
                              color: const Color(0xFFCBD5E1),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStepPill(
    BuildContext context, {
    required String label,
    required bool completed,
    required bool current,
    required Color accent,
  }) {
    final cs = Theme.of(context).colorScheme;
    final fg = completed || current
        ? accent
        : cs.onSurface.withValues(alpha: 0.42);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: completed
                ? accent
                : (current
                    ? accent.withValues(alpha: 0.2)
                    : cs.onSurface.withValues(alpha: 0.08)),
            border: current ? Border.all(color: accent, width: 1.4) : null,
          ),
          child: Center(
            child: completed
                ? const Icon(LucideIcons.check, size: 9, color: Colors.black)
                : (current
                    ? Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent,
                        ),
                      )
                    : null),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: completed || current ? FontWeight.w600 : FontWeight.w500,
            color: fg,
          ),
        ),
      ],
    );
  }

  Widget _iconAction(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool active = false,
    Color? accent,
  }) {
    final cs = Theme.of(context).colorScheme;
    final col = active && accent != null
        ? accent
        : cs.onSurface.withValues(alpha: 0.55);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          width: 26,
          height: 26,
          margin: const EdgeInsets.only(left: 3),
          decoration: BoxDecoration(
            color: active && accent != null
                ? accent.withValues(alpha: 0.14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, size: 13.5, color: col),
        ),
      ),
    );
  }
}

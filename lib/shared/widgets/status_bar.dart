import 'dart:async';
import 'dart:io';
import 'package:code_forge/code_forge.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/cursor_position_builder.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/features/git/presentation/notifiers/git_notifier.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/shared/providers/panel_provider.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/services/system_stats_service.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/core/models/code_diagnostic.dart';
import 'package:quantum_ide/core/utils/path_mapper.dart';
import 'package:quantum_ide/core/services/lsp_service.dart';
import 'package:quantum_ide/core/utils/file_icon_helper.dart';
import 'package:quantum_ide/core/services/build_progress_tracker.dart';
import 'package:quantum_ide/features/terminal/presentation/widgets/build_completion_dialog.dart';
import 'package:quantum_ide/features/terminal/presentation/notifiers/dedicated_terminal_notifier.dart';
import 'package:quantum_ide/core/services/shizuku_bridge.dart';

class StatusBar extends ConsumerWidget {
  const StatusBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeFile = ref.watch(
      editorProvider.select(
        (s) => s.openFiles.isNotEmpty &&
                s.activeTabIndex >= 0 &&
                s.activeTabIndex < s.openFiles.length
            ? s.openFiles[s.activeTabIndex]
            : null,
      ),
    );
    final allDiagnostics = ref.watch(
      editorProvider.select((s) => s.allDiagnostics),
    );
    final gitState = ref.watch(gitProvider);
    final scheme = Theme.of(context).colorScheme;

    final workspacePath = ref.watch(
      workspaceProvider.select((s) => s.currentPath ?? ''),
    );
    final (errorsCount, warningsCount, hintsCount) = _getDiagnosticsCounts(
      allDiagnostics,
      workspacePath,
    );

    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: RepaintBoundary(
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border(
            top: BorderSide(
              color: scheme.outlineVariant,
              width: 0.8,
            ),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 520;
            final isUltraNarrow = constraints.maxWidth < 370;

            return Row(
              children: [
                // Left Side: Git & Diagnostics & CPU/RAM
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (gitState.status != null) ...[
                          _StatusBarPill(
                            icon: LucideIcons.git_branch,
                            label: gitState.status!.currentBranch,
                            color: scheme.primary,
                            maxWidth: isNarrow ? 72 : 140,
                            onTap: () {
                              ref
                                  .read(panelProvider.notifier)
                                  .selectTab(PanelTab.git);
                            },
                          ),
                          SizedBox(width: isNarrow ? 5 : 8),
                        ],
                        // Problems: Icons and numbers only (❌ errors, ⚠️ warnings)
                        InkWell(
                          borderRadius: BorderRadius.circular(4),
                          onTap: () {
                            ref
                                .read(panelProvider.notifier)
                                .selectTab(PanelTab.problems);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  (errorsCount > 0
                                          ? const Color(0xFFFF6B6B)
                                          : (warningsCount > 0
                                                ? Colors.amberAccent
                                                : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.54)))
                                      .withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(3.5),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  LucideIcons.circle_x,
                                  size: 10,
                                  color: errorsCount > 0
                                      ? const Color(0xFFFF6B6B)
                                      : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '$errorsCount',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    color: errorsCount > 0
                                        ? const Color(0xFFFF6B6B)
                                        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Icon(
                                  LucideIcons.triangle_alert,
                                  size: 10,
                                  color: warningsCount > 0
                                      ? Colors.amberAccent
                                      : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '$warningsCount',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    color: warningsCount > 0
                                        ? Colors.amberAccent
                                        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (hintsCount > 0 && !isUltraNarrow) ...[
                                  const SizedBox(width: 5),
                                  const Icon(
                                    LucideIcons.info,
                                    size: 10,
                                    color: Colors.cyanAccent,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '$hintsCount',
                                    style: GoogleFonts.inter(
                                      fontSize: 10,
                                      color: Colors.cyanAccent,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        _LspStatusChip(isCompact: isNarrow),
                        SizedBox(width: isNarrow ? 5 : 8),
                        // CPU & RAM: adaptive (mini bars on PC, compact on phone) → tap opens system sheet
                        _SystemStatsChip(
                          compact: isNarrow,
                          ultraCompact: isUltraNarrow,
                        ),
                        _StatusBarBuildIndicator(isNarrow: isNarrow),
                        if (Platform.isAndroid) ...[
                          SizedBox(width: isNarrow ? 5 : 8),
                          _ShizukuStatusChip(compact: isNarrow),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 6),

                // Right Side: File status, Cursor pos, Language & Encoding
                if (activeFile != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!isNarrow) ...[
                        if (activeFile.isModified)
                          const _StatusBarPill(
                            icon: LucideIcons.circle_alert,
                            label: 'Не сохранено',
                            color: Colors.amberAccent,
                          )
                        else
                          const _StatusBarPill(
                            icon: LucideIcons.circle_check_big,
                            label: 'Сохранено',
                            color: Colors.greenAccent,
                          ),
                        const SizedBox(width: 8),
                      ] else if (activeFile.isModified) ...[
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Colors.amberAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                      ],

                      _CursorPositionPill(
                        controller: activeFile.controller,
                        isNarrow: isNarrow,
                      ),
                      SizedBox(width: isNarrow ? 5 : 8),

                      // Language pill with genuine file/language icon from FileIconHelper
                      Builder(
                        builder: (context) {
                          final fileInfo = FileIconHelper.getIconInfo(
                            p.basename(activeFile.path),
                            false,
                          );
                          return _StatusBarPill(
                            icon: fileInfo.icon,
                            label: _getLanguageName(activeFile.path),
                            color: fileInfo.color,
                            maxWidth: isNarrow ? 68 : null,
                          );
                        },
                      ),
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    ),
    );
  }

  (int, int, int) _getDiagnosticsCounts(
    Map<String, List<CodeDiagnostic>> allDiagnostics,
    String workspacePath,
  ) {
    int errors = 0;
    int warnings = 0;
    int hints = 0;
    allDiagnostics.forEach((filePath, list) {
      if (PathMapper.isInWorkspace(filePath, workspacePath)) {
        for (final diag in list) {
          switch (diag.severity) {
            case CodeDiagnosticSeverity.error:
              errors++;
              break;
            case CodeDiagnosticSeverity.warning:
              warnings++;
              break;
            case CodeDiagnosticSeverity.hint:
              hints++;
              break;
          }
        }
      }
    });
    return (errors, warnings, hints);
  }

  String _getLanguageName(String path) {
    final ext = p.extension(path).toLowerCase();
    switch (ext) {
      case '.dart':
        return 'Dart';
      case '.js':
        return 'JavaScript';
      case '.ts':
        return 'TypeScript';
      case '.py':
        return 'Python';
      case '.json':
        return 'JSON';
      case '.yaml':
      case '.yml':
        return 'YAML';
      case '.md':
        return 'Markdown';
      case '.html':
        return 'HTML';
      case '.css':
        return 'CSS';
      default:
        return ext.isEmpty ? 'Plain Text' : ext.substring(1).toUpperCase();
    }
  }
}

class _SystemStatsChip extends ConsumerWidget {
  final bool compact;
  final bool ultraCompact;
  const _SystemStatsChip({required this.compact, required this.ultraCompact});

  static Color loadColor(double v) {
    if (v < 0.6) return Colors.cyanAccent;
    if (v < 0.85) return Colors.amberAccent;
    return const Color(0xFFFF6B6B);
  }

  Widget _miniBar(double value, Color color) {
    return Container(
      width: 26,
      height: 4,
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(2),
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: value.clamp(0.02, 1.0),
        child: Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(systemStatsProvider);
    final cpuColor = loadColor(stats.cpuUsage);
    final gpuColor = loadColor(stats.gpuUsage);
    final ramColor = loadColor(stats.ramUsage);
    final worst =
        (stats.cpuUsage >= stats.ramUsage && stats.cpuUsage >= stats.gpuUsage)
        ? cpuColor
        : (stats.gpuUsage >= stats.ramUsage ? gpuColor : ramColor);
    final textStyle = GoogleFonts.jetBrainsMono(
      fontSize: 9.5,
      fontWeight: FontWeight.w600,
    );

    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: () => _showSystemSheet(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
        decoration: BoxDecoration(
          color: worst.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(3.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.cpu, size: 10, color: cpuColor),
            const SizedBox(width: 3),
            Text(
              '${(stats.cpuUsage * 100).toStringAsFixed(0)}%',
              style: textStyle.copyWith(color: cpuColor),
            ),
            if (!compact) ...[
              const SizedBox(width: 4),
              _miniBar(stats.cpuUsage, cpuColor),
            ],
            if (!ultraCompact) ...[
              const SizedBox(width: 6),
              Icon(LucideIcons.zap, size: 10, color: gpuColor),
              const SizedBox(width: 3),
              Text(
                '${(stats.gpuUsage * 100).toStringAsFixed(0)}%',
                style: textStyle.copyWith(color: gpuColor),
              ),
              if (!compact) ...[
                const SizedBox(width: 4),
                _miniBar(stats.gpuUsage, gpuColor),
              ],
              const SizedBox(width: 6),
              Icon(LucideIcons.memory_stick, size: 10, color: ramColor),
              const SizedBox(width: 3),
              Text(
                stats.appRamFormatted,
                style: textStyle.copyWith(color: ramColor),
              ),
              if (!compact) ...[
                const SizedBox(width: 4),
                _miniBar(stats.ramUsage, ramColor),
              ],
            ],
          ],
        ),
      ),
    );
  }

  void _showSystemSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
      constraints: BoxConstraints(
        maxWidth: 680,
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => const _SystemSheet(),
    );
  }
}

class _SystemSheet extends ConsumerStatefulWidget {
  const _SystemSheet();

  @override
  ConsumerState<_SystemSheet> createState() => _SystemSheetState();
}

class _SystemSheetState extends ConsumerState<_SystemSheet> {
  int _selectedTab = 0; // 0: Процессы, 1: Нагрузка (графики)
  String _selectedCategory = 'Все';
  String _sortBy = 'cpu'; // 'cpu' | 'ram' | 'name' | 'pid'
  bool _showAllProcesses = false;
  bool _liveAutoRefresh = true;
  String _searchQuery = '';
  Timer? _liveTimer;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _pollNow();
      _liveTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
        if (mounted && _liveAutoRefresh) {
          _pollNow();
        }
      });
    });
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _pollNow() {
    ref
        .read(systemStatsProvider.notifier)
        .refreshProcesses(includeAll: _showAllProcesses);
  }

  String _formatUptime(int secs) {
    if (secs <= 0) return '—';
    final d = secs ~/ 86400;
    final h = (secs % 86400) ~/ 3600;
    final m = (secs % 3600) ~/ 60;
    if (d > 0) return '${d}д ${h}ч ${m}м';
    if (h > 0) return '${h}ч ${m}м';
    return '${m}м ${secs % 60}с';
  }

  void _showProcessDetails(BuildContext context, SystemProcessItem proc) {
    final isSelf = proc.pid == pid;
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: cs.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _getCategoryIcon(proc.category),
                    size: 18,
                    color: _getCategoryColor(proc.category),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      proc.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'PID ${proc.pid}',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: cs.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _metaBadge(ctx, 'CPU ${proc.cpuPercent.toStringAsFixed(1)}%'),
                  _metaBadge(ctx, 'RAM ${proc.ramFormatted}'),
                  _metaBadge(ctx, 'Потоков: ${proc.threads}'),
                  if (proc.ppid > 0) _metaBadge(ctx, 'PPID ${proc.ppid}'),
                  if (proc.procState.isNotEmpty)
                    _metaBadge(ctx, 'State: ${proc.procState}'),
                  _metaBadge(ctx, proc.category),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  proc.command,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 11,
                    color: cs.onSurface.withValues(alpha: 0.85),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: proc.command));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Команда процесса скопирована'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                    icon: const Icon(LucideIcons.copy, size: 14),
                    label: const Text('Копировать'),
                  ),
                  const Spacer(),
                  if (!isSelf) ...[
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await ref
                            .read(systemStatsProvider.notifier)
                            .killProcess(proc.pid);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                proc.pid < 0
                                    ? '${proc.name} выгружена из ОЗУ'
                                    : 'Процесс ${proc.name} (PID ${proc.pid}) остановлен',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                      icon: const Icon(LucideIcons.x, size: 14),
                      label: const Text('Снять'),
                    ),
                    if (Platform.isAndroid) ...[
                      const SizedBox(width: 6),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await ref
                              .read(systemStatsProvider.notifier)
                              .killProcess(proc.pid, forceRoot: true);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'SIGKILL (Root/Shizuku) отправлен PID ${proc.pid}',
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        icon: const Icon(LucideIcons.shield_alert, size: 14),
                        label: const Text('Root Kill'),
                      ),
                    ],
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaBadge(BuildContext context, String text) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: cs.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: GoogleFonts.jetBrainsMono(
          fontSize: 10.5,
          color: cs.onSurface.withValues(alpha: 0.8),
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'IDE':
        return LucideIcons.code;
      case 'Сборка':
        return LucideIcons.package;
      case 'Компилятор':
        return LucideIcons.binary;
      case 'Языковой сервер':
        return LucideIcons.file_code;
      case 'Песочница':
        return LucideIcons.box;
      case 'Среда выполнения':
        return LucideIcons.cpu;
      case 'ИИ / Агент':
      case 'ИИ / Нейросеть':
        return LucideIcons.sparkles;
      case 'Терминал':
        return LucideIcons.terminal;
      case 'Упаковка':
        return LucideIcons.archive;
      default:
        return LucideIcons.activity;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'IDE':
        return Colors.cyanAccent;
      case 'Сборка':
        return Colors.amberAccent;
      case 'Компилятор':
        return Colors.orangeAccent;
      case 'Языковой сервер':
        return Colors.lightBlueAccent;
      case 'Песочница':
        return Colors.purpleAccent;
      case 'Среда выполнения':
        return Colors.greenAccent;
      case 'ИИ / Агент':
      case 'ИИ / Нейросеть':
        return Colors.pinkAccent;
      case 'Терминал':
        return Colors.tealAccent;
      default:
        return Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7);
    }
  }

  Widget _row(String label, String value, double usage, IconData icon) {
    final color = _SystemStatsChip.loadColor(usage);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.75),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: usage.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricPill(
    BuildContext context, {
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 11, color: color),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sparklineCard(
    BuildContext context, {
    required String title,
    required String value,
    required String subtitle,
    required List<double> samples,
    required Color color,
    required IconData icon,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: cs.onSurface.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
              ),
              Text(
                value,
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              color: cs.onSurface.withValues(alpha: 0.52),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 46,
            width: double.infinity,
            child: CustomPaint(
              painter: _LiveSparklinePainter(samples: samples, color: color),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(systemStatsProvider);
    final cs = Theme.of(context).colorScheme;
    final high = stats.cpuUsage > 0.85 || stats.ramUsage > 0.85;
    final q = _searchQuery.trim().toLowerCase();

    final processes = stats.processes.where((p) {
      if (_selectedCategory != 'Все' && p.category != _selectedCategory) {
        return false;
      }
      if (q.isNotEmpty) {
        final match = p.name.toLowerCase().contains(q) ||
            p.command.toLowerCase().contains(q) ||
            p.category.toLowerCase().contains(q) ||
            '${p.pid}'.contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();

    processes.sort((a, b) => switch (_sortBy) {
      'ram' => b.rssBytes.compareTo(a.rssBytes),
      'name' => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      'pid' => a.pid.compareTo(b.pid),
      _ => b.cpuPercent.compareTo(a.cpuPercent) != 0
          ? b.cpuPercent.compareTo(a.cpuPercent)
          : b.rssBytes.compareTo(a.rssBytes),
    });

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.82,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cs.onSurface.withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // ── Header (Native Rust Live Task Manager) ──
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.cyanAccent.withValues(alpha: 0.22),
                          const Color(0xFF6366F1).withValues(alpha: 0.22),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.cyanAccent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Icon(
                      LucideIcons.activity,
                      size: 18,
                      color: Colors.cyanAccent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Диспетчер задач',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 15.5,
                                  color: cs.onSurface,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: (_liveAutoRefresh
                                        ? Colors.greenAccent
                                        : Colors.amberAccent)
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: (_liveAutoRefresh
                                          ? Colors.greenAccent
                                          : Colors.amberAccent)
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              child: Text(
                                stats.usingRustSysmon
                                    ? (_liveAutoRefresh ? 'RUST LIVE' : 'RUST PAUSE')
                                    : (_liveAutoRefresh ? 'LIVE' : 'PAUSE'),
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                  color: _liveAutoRefresh
                                      ? Colors.greenAccent
                                      : Colors.amberAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${stats.totalProcesses > 0 ? stats.totalProcesses : stats.processes.length} процессов'
                          '${stats.totalThreads > 0 ? ' · ${stats.totalThreads} потоков' : ''}'
                          '${stats.tempCelsius > 0 ? ' · ${stats.tempCelsius.toStringAsFixed(0)}°C' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            color: cs.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: _liveAutoRefresh ? 'Пауза автообновления' : 'Возобновить Live',
                    onPressed: () =>
                        setState(() => _liveAutoRefresh = !_liveAutoRefresh),
                    icon: Icon(
                      _liveAutoRefresh ? LucideIcons.pause : LucideIcons.play,
                      size: 15,
                      color: _liveAutoRefresh
                          ? Colors.greenAccent
                          : Colors.amberAccent,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Очистить ОЗУ (убить фоновые демоны сборки)',
                    onPressed: () async {
                      await ref
                          .read(systemStatsProvider.notifier)
                          .freeBackgroundMemory(force: true);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Фоновые демоны сборки (Gradle/Kotlin/Dart) остановлены, ОЗУ очищено',
                            ),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    icon: const Icon(
                      LucideIcons.sparkles,
                      size: 16,
                      color: Colors.cyanAccent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // ── Live Summary Strip (CPU / RAM / GPU / Temp) ──
              Row(
                children: [
                  _metricPill(
                    context,
                    title: 'CPU',
                    value: '${(stats.cpuUsage * 100).toStringAsFixed(0)}%',
                    color: _SystemStatsChip.loadColor(stats.cpuUsage),
                    icon: LucideIcons.cpu,
                  ),
                  const SizedBox(width: 6),
                  _metricPill(
                    context,
                    title: 'RAM',
                    value: '${stats.deviceRamUsedGB.toStringAsFixed(1)}/${stats.ramTotalGB.toStringAsFixed(0)}G',
                    color: _SystemStatsChip.loadColor(stats.deviceRamUsage),
                    icon: LucideIcons.memory_stick,
                  ),
                  const SizedBox(width: 6),
                  _metricPill(
                    context,
                    title: 'GPU',
                    value: '${(stats.gpuUsage * 100).toStringAsFixed(0)}%',
                    color: _SystemStatsChip.loadColor(stats.gpuUsage),
                    icon: LucideIcons.zap,
                  ),
                  const SizedBox(width: 6),
                  _metricPill(
                    context,
                    title: 'IDE',
                    value: stats.appRamFormatted,
                    color: Colors.cyanAccent,
                    icon: LucideIcons.code,
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // ── Navigation Tabs: Процессы | Производительность ──
              Container(
                decoration: BoxDecoration(
                  color: cs.onSurface.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.all(3),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => setState(() => _selectedTab = 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _selectedTab == 0
                                ? cs.onSurface.withValues(alpha: 0.1)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                LucideIcons.list,
                                size: 14,
                                color: _selectedTab == 0
                                    ? Colors.cyanAccent
                                    : cs.onSurface.withValues(alpha: 0.6),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'Процессы (${processes.length})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: _selectedTab == 0
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: _selectedTab == 0
                                        ? cs.onSurface
                                        : cs.onSurface.withValues(alpha: 0.6),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => setState(() => _selectedTab = 1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _selectedTab == 1
                                ? cs.onSurface.withValues(alpha: 0.1)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                LucideIcons.gauge,
                                size: 14,
                                color: _selectedTab == 1
                                    ? Colors.cyanAccent
                                    : cs.onSurface.withValues(alpha: 0.6),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'Графики и железо',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: _selectedTab == 1
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: _selectedTab == 1
                                        ? cs.onSurface
                                        : cs.onSurface.withValues(alpha: 0.6),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              if (_selectedTab == 0) ...[
                // Search + All/IDE scope switch
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 34,
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _searchQuery = v),
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: cs.onSurface,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'Поиск процесса, PID, команды...',
                            hintStyle: GoogleFonts.inter(
                              fontSize: 11.5,
                              color: cs.onSurface.withValues(alpha: 0.4),
                            ),
                            prefixIcon: Icon(
                              LucideIcons.search,
                              size: 14,
                              color: cs.onSurface.withValues(alpha: 0.45),
                            ),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(LucideIcons.x, size: 13),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: cs.onSurface.withValues(alpha: 0.045),
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 8),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        setState(() => _showAllProcesses = !_showAllProcesses);
                        _pollNow();
                      },
                      child: Container(
                        height: 34,
                        padding: const EdgeInsets.symmetric(horizontal: 9),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _showAllProcesses
                              ? Colors.cyanAccent.withValues(alpha: 0.18)
                              : cs.onSurface.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _showAllProcesses
                                ? Colors.cyanAccent.withValues(alpha: 0.5)
                                : cs.onSurface.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Text(
                          _showAllProcesses ? 'Все ОС' : 'IDE',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _showAllProcesses
                                ? Colors.cyanAccent
                                : cs.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),

                // Category chips + sort bar
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final s in const [
                        ('cpu', 'CPU ↓'),
                        ('ram', 'RAM ↓'),
                        ('name', 'A-Z'),
                        ('pid', 'PID'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 5),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: () => setState(() => _sortBy = s.$1),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _sortBy == s.$1
                                    ? const Color(0xFF6366F1)
                                        .withValues(alpha: 0.24)
                                    : cs.onSurface.withValues(alpha: 0.04),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: _sortBy == s.$1
                                      ? const Color(0xFF818CF8)
                                          .withValues(alpha: 0.6)
                                      : Colors.transparent,
                                ),
                              ),
                              child: Text(
                                s.$2,
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: _sortBy == s.$1
                                      ? const Color(0xFFC7D2FE)
                                      : cs.onSurface.withValues(alpha: 0.55),
                                ),
                              ),
                            ),
                          ),
                        ),
                      Container(
                        width: 1,
                        height: 16,
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        color: cs.onSurface.withValues(alpha: 0.12),
                      ),
                      for (final cat in const [
                        'Все',
                        'IDE',
                        'Сборка',
                        'Компилятор',
                        'Языковой сервер',
                        'ИИ / Нейросеть',
                        'ИИ / Агент',
                        'Песочница',
                        'Терминал',
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 5),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: () =>
                                setState(() => _selectedCategory = cat),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _selectedCategory == cat
                                    ? Colors.cyanAccent.withValues(alpha: 0.18)
                                    : cs.onSurface.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: _selectedCategory == cat
                                      ? Colors.cyanAccent.withValues(alpha: 0.5)
                                      : Colors.transparent,
                                ),
                              ),
                              child: Text(
                                cat,
                                style: GoogleFonts.inter(
                                  fontSize: 10.5,
                                  color: _selectedCategory == cat
                                      ? Colors.cyanAccent
                                      : cs.onSurface.withValues(alpha: 0.6),
                                  fontWeight: _selectedCategory == cat
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Table header
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: cs.onSurface.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Text(
                          'ПРОЦЕСС / PID',
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            color: cs.onSurface.withValues(alpha: 0.42),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'CPU',
                          textAlign: TextAlign.right,
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            color: cs.onSurface.withValues(alpha: 0.42),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'ОЗУ',
                          textAlign: TextAlign.right,
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            color: cs.onSurface.withValues(alpha: 0.42),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 30),
                    ],
                  ),
                ),
                const SizedBox(height: 4),

                // Live Processes List
                Expanded(
                  child: processes.isEmpty
                      ? Center(
                          child: Text(
                            'Нет активных процессов по фильтру',
                            style: GoogleFonts.inter(
                              color: cs.onSurface.withValues(alpha: 0.42),
                              fontSize: 12,
                            ),
                          ),
                        )
                      : ListView.separated(
                          itemCount: processes.length,
                          separatorBuilder: (_, _) => Divider(
                            height: 1,
                            color: cs.onSurface.withValues(alpha: 0.045),
                          ),
                          itemBuilder: (context, idx) {
                            final proc = processes[idx];
                            final isSelf = proc.pid == pid;
                            final catColor = _getCategoryColor(proc.category);
                            final catIcon = _getCategoryIcon(proc.category);
                            final cpuColor = _SystemStatsChip.loadColor(
                              (proc.cpuPercent / 100.0).clamp(0.0, 1.0),
                            );

                            return InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => _showProcessDetails(context, proc),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 7,
                                  horizontal: 4,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: catColor.withValues(alpha: 0.13),
                                        borderRadius: BorderRadius.circular(7),
                                      ),
                                      child: Icon(
                                        catIcon,
                                        size: 14,
                                        color: catColor,
                                      ),
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      flex: 5,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  proc.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: GoogleFonts.inter(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: cs.onSurface,
                                                  ),
                                                ),
                                              ),
                                                if (isSelf) ...[
                                                  const SizedBox(width: 4),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 4,
                                                      vertical: 1,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.cyanAccent
                                                          .withValues(alpha: 0.16),
                                                      borderRadius:
                                                          BorderRadius.circular(3),
                                                    ),
                                                    child: Text(
                                                      'IDE',
                                                      style: GoogleFonts.inter(
                                                        fontSize: 8.5,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: Colors.cyanAccent,
                                                      ),
                                                    ),
                                                  ),
                                                ] else if (proc.pid < 0) ...[
                                                  const SizedBox(width: 4),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 4,
                                                      vertical: 1,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.purpleAccent
                                                          .withValues(alpha: 0.18),
                                                      borderRadius:
                                                          BorderRadius.circular(3),
                                                    ),
                                                    child: Text(
                                                      'LOCAL AI',
                                                      style: GoogleFonts.inter(
                                                        fontSize: 8.5,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: Colors.purpleAccent,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 1),
                                            Text(
                                              proc.pid < 0
                                                  ? 'LLAMA · ${proc.threads}T · ${proc.description}'
                                                  : 'PID ${proc.pid} · ${proc.threads}T · ${proc.description}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                              fontSize: 9.5,
                                              color: cs.onSurface
                                                  .withValues(alpha: 0.42),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '${proc.cpuPercent.toStringAsFixed(1)}%',
                                            style: GoogleFonts.jetBrainsMono(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.bold,
                                              color: cpuColor,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          SizedBox(
                                            width: 42,
                                            height: 3,
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(2),
                                              child: LinearProgressIndicator(
                                                value: (proc.cpuPercent / 100.0)
                                                    .clamp(0.0, 1.0),
                                                backgroundColor: cs.onSurface
                                                    .withValues(alpha: 0.08),
                                                valueColor:
                                                    AlwaysStoppedAnimation(
                                                  cpuColor,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        proc.ramFormatted,
                                        textAlign: TextAlign.right,
                                        style: GoogleFonts.jetBrainsMono(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: cs.onSurface
                                              .withValues(alpha: 0.78),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    if (!isSelf)
                                      InkWell(
                                        borderRadius: BorderRadius.circular(6),
                                        onTap: () async {
                                          await ref
                                              .read(systemStatsProvider.notifier)
                                              .killProcess(proc.pid);
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  proc.pid < 0
                                                      ? '${proc.name} выгружена из ОЗУ'
                                                      : 'Процесс ${proc.name} (PID: ${proc.pid}) завершён',
                                                ),
                                                duration: const Duration(
                                                  seconds: 1,
                                                ),
                                              ),
                                            );
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.all(5),
                                          decoration: BoxDecoration(
                                            color: Colors.redAccent
                                                .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: const Icon(
                                            LucideIcons.x,
                                            size: 13,
                                            color: Colors.redAccent,
                                          ),
                                        ),
                                      )
                                    else
                                      const SizedBox(width: 23),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ] else ...[
                // Tab 1: Live Sparkline Performance Charts + Hardware Specs
                Expanded(
                  child: ListView(
                    children: [
                      _sparklineCard(
                        context,
                        title: 'Процессор (${stats.socName})',
                        value: '${(stats.cpuUsage * 100).toStringAsFixed(0)}%',
                        subtitle:
                            '${stats.cpuCores} ядер${stats.cpuFreqMhz > 0 ? ' · ${stats.cpuFreqFormatted}' : ''}${stats.tempCelsius > 0 ? ' · ${stats.tempCelsius.toStringAsFixed(1)}°C' : ''}',
                        samples: stats.cpuHistory,
                        color: _SystemStatsChip.loadColor(stats.cpuUsage),
                        icon: LucideIcons.cpu,
                      ),
                      _sparklineCard(
                        context,
                        title: 'Оперативная память (RAM)',
                        value:
                            '${stats.deviceRamUsedGB.toStringAsFixed(2)} / ${stats.ramTotalGB.toStringAsFixed(1)} GB',
                        subtitle:
                            'Свободно: ${stats.deviceRamAvailableGB.toStringAsFixed(2)} GB · IDE: ${stats.appRamFormatted}${stats.swapTotalMB > 0 ? ' · Swap ${stats.swapUsedMB}/${stats.swapTotalMB} MB' : ''}',
                        samples: stats.ramHistory,
                        color: _SystemStatsChip.loadColor(stats.deviceRamUsage),
                        icon: LucideIcons.memory_stick,
                      ),
                      _sparklineCard(
                        context,
                        title: 'Видеоускоритель (${stats.gpuName})',
                        value:
                            '${stats.isGpuEstimated ? '~' : ''}${(stats.gpuUsage * 100).toStringAsFixed(0)}%',
                        subtitle: stats.gpuFreqMhz > 0
                            ? 'Частота: ${stats.gpuFreqMhz} МГц'
                            : (stats.isGpuEstimated
                                ? 'Оценка (SELinux закрыл sysfs GPU)'
                                : 'Аппаратный датчик GPU'),
                        samples: stats.gpuHistory,
                        color: const Color(0xFF8B5CF6),
                        icon: LucideIcons.zap,
                      ),
                      if (stats.builderRamMB > 30)
                        _row(
                          'Память сборщика (Gradle, AAPT2, PRoot)',
                          '${stats.builderRamFormatted} (${((stats.builderRamMB / (stats.ramTotalGB * 1024.0)) * 100).toStringAsFixed(1)}% ОЗУ)',
                          (stats.builderRamMB / (stats.ramTotalGB * 1024.0))
                              .clamp(0.0, 1.0),
                          LucideIcons.package,
                        ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: cs.onSurface.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: cs.onSurface.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  LucideIcons.microchip,
                                  size: 14,
                                  color: Colors.cyanAccent,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Аппаратная сводка',
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.cyanAccent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            _specLine(context, 'SoC / CPU', stats.socName),
                            _specLine(context, 'Графика (GPU)', stats.gpuName),
                            _specLine(
                              context,
                              'Процессы / Потоки',
                              '${stats.totalProcesses} / ${stats.totalThreads}',
                            ),
                            _specLine(
                              context,
                              'Аптайм системы',
                              _formatUptime(stats.uptimeSecs),
                            ),
                            _specLine(
                              context,
                              'Движок мониторинга',
                              stats.usingRustSysmon
                                  ? 'Rust Native (/proc zero-spawn)'
                                  : 'Dart Fallback',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (high
                                  ? const Color(0xFFFF6B6B)
                                  : (stats.builderRamMB > 250
                                      ? Colors.amberAccent
                                      : Colors.greenAccent))
                              .withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              high
                                  ? LucideIcons.triangle_alert
                                  : (stats.builderRamMB > 250
                                      ? LucideIcons.info
                                      : LucideIcons.circle_check),
                              size: 14,
                              color: high
                                  ? const Color(0xFFFF6B6B)
                                  : (stats.builderRamMB > 250
                                      ? Colors.amberAccent
                                      : Colors.greenAccent),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                high
                                    ? 'Высокая нагрузка на CPU или RAM. Проверьте вкладку «Процессы» — можно снять лишний процесс.'
                                    : (stats.builderRamMB > 250
                                        ? 'Фоновые демоны сборки удерживают ${stats.builderRamFormatted}. Нажмите ✨ вверху справа для мгновенной очистки ОЗУ.'
                                        : 'Система работает плавно. Quantum IDE занимает ${stats.appRamFormatted}.'),
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: cs.onSurface.withValues(alpha: 0.72),
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _specLine(BuildContext context, String label, String value) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: cs.onSurface.withValues(alpha: 0.55),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveSparklinePainter extends CustomPainter {
  final List<double> samples;
  final Color color;

  const _LiveSparklinePainter({required this.samples, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle horizontal grid lines (25%, 50%, 75%)
    final gridPaint = Paint()
      ..color = color.withValues(alpha: 0.1)
      ..strokeWidth = 0.7;
    for (final frac in const [0.25, 0.5, 0.75]) {
      final y = size.height * frac;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (samples.isEmpty) return;
    final pts = samples.length == 1 ? [samples.first, samples.first] : samples;
    final stepX = size.width / (pts.length - 1);

    final linePath = Path();
    final fillPath = Path();
    for (int i = 0; i < pts.length; i++) {
      final x = i * stepX;
      final v = pts[i].clamp(0.02, 1.0);
      final y = size.height - (v * (size.height - 4)) - 2;
      if (i == 0) {
        linePath.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        linePath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.34),
          color.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _LiveSparklinePainter oldDelegate) =>
      oldDelegate.samples != samples || oldDelegate.color != color;
}

class _StatusBarPill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color? color;
  final VoidCallback? onTap;
  final double? maxWidth;

  const _StatusBarPill({
    this.icon,
    required this.label,
    this.color,
    this.onTap,
    this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    final textWidget = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: GoogleFonts.inter(
        fontSize: 10,
        color: color ?? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
        fontWeight: FontWeight.w500,
      ),
    );

    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1.5),
        decoration: BoxDecoration(
          color: (color ?? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.54)).withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(3.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 9.5, color: color ?? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.54)),
              const SizedBox(width: 3),
            ],
            if (maxWidth != null)
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth!),
                child: textWidget,
              )
            else
              textWidget,
          ],
        ),
      ),
    );
  }
}

class _StatusBarBuildIndicator extends ConsumerWidget {
  final bool isNarrow;

  const _StatusBarBuildIndicator({required this.isNarrow});

  String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ValueListenableBuilder<BuildProgress>(
      valueListenable: BuildProgressTracker.instance.progress,
      builder: (context, p, _) {
        if (p.stage == BuildStage.idle) return const SizedBox.shrink();

        final active = p.active;
        final done = p.stage == BuildStage.done;
        final failed = p.stage == BuildStage.failed;

        final Color color;
        final IconData icon;
        final String label;

        if (active) {
          color = Colors.amberAccent;
          icon = LucideIcons.hammer;
          final pct = p.fraction != null
              ? '${(p.fraction! * 100).toInt()}% '
              : '';
          final time = _fmt(p.elapsed);
          label = isNarrow ? '$pct$time' : 'Сборка $pct($time)';
        } else if (done) {
          color = const Color(0xFF34D399);
          icon = LucideIcons.circle_check;
          label = isNarrow ? 'Готово' : 'Сборка завершена';
        } else if (failed) {
          color = const Color(0xFFFF6B6B);
          icon = LucideIcons.triangle_alert;
          label = isNarrow ? 'Сбой' : 'Ошибка сборки';
        } else {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(left: 6),
          child: InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: () {
              if (done && p.apkPath != null) {
                BuildCompletionDialog.show(
                  context,
                  artifactPath: p.apkPath!,
                  elapsed: p.elapsed,
                );
              } else {
                ref.read(panelProvider.notifier).selectTab(PanelTab.buildLogs);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(3.5),
                border: Border.all(
                  color: color.withValues(alpha: 0.35),
                  width: 0.6,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 9.5, color: color),
                  const SizedBox(width: 3.5),
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 3),
                  InkWell(
                    onTap: () {
                      ref.read(dedicatedTerminalProvider.notifier).stopBuildProcess();
                      BuildProgressTracker.instance.cancel();
                    },
                    borderRadius: BorderRadius.circular(3),
                    child: Padding(
                      padding: const EdgeInsets.all(1.5),
                      child: Icon(
                        LucideIcons.x,
                        size: 8.5,
                        color: color.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ShizukuStatusChip extends StatelessWidget {
  final bool compact;

  const _ShizukuStatusChip({required this.compact});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: ShizukuBridge.instance.statusVersion,
      builder: (context, _, _) {
        final bridge = ShizukuBridge.instance;
        final isReady = bridge.isAvailable;
        final isRoot = isReady && bridge.uid == 0;
        final needsPerm = bridge.isBinderAlive && !bridge.hasPermission;

        final Color color;
        final String label;
        final scheme = Theme.of(context).colorScheme;
        if (isRoot) {
          color = scheme.tertiary;
          label = compact ? 'Root' : 'Shizuku: Root';
        } else if (isReady) {
          color = scheme.primary;
          label = compact ? 'ADB' : 'Shizuku: ADB';
        } else if (needsPerm) {
          color = Colors.amberAccent;
          label = compact ? 'Shizuku?' : 'Shizuku: Права';
        } else {
          color = scheme.onSurfaceVariant;
          label = 'Shizuku';
        }

        return Tooltip(
          message: isReady
              ? 'Shizuku активен (uid=${bridge.uid})'
              : (needsPerm
                  ? 'Нажмите, чтобы выдать права Shizuku для QuantumIDE'
                  : 'Нажмите, чтобы проверить подключение Shizuku'),
          child: InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: () async {
              if (isReady) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Shizuku активен (uid=${bridge.uid}). '
                        'Очистка памяти — в диспетчере задач.'),
                    backgroundColor: Colors.teal.shade700,
                    duration: const Duration(seconds: 2),
                  ),
                );
                return;
              }

              await bridge.initialize();
              if (!bridge.isBinderAlive) {
                if (!context.mounted) return;
                final err = bridge.lastError;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      err != null && err.isNotEmpty
                          ? 'Shizuku недоступен: $err'
                          : 'Shizuku не запущен. Запустите сервис Shizuku и нажмите снова.',
                    ),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }

              if (!bridge.hasPermission) {
                final granted = await bridge.requestPermission();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      granted
                          ? 'Shizuku подключён! (uid=${bridge.uid})'
                          : 'Доступ Shizuku не выдан.',
                    ),
                    backgroundColor: granted ? Colors.green : Colors.orange,
                  ),
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(3.5),
                border: Border.all(color: color.withValues(alpha: 0.28), width: 0.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.shield_check, size: 10, color: color),
                  const SizedBox(width: 3),
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CursorPositionPill extends StatelessWidget {
  final CodeForgeController controller;
  final bool isNarrow;

  const _CursorPositionPill({
    required this.controller,
    required this.isNarrow,
  });

  @override
  Widget build(BuildContext context) {
    return CursorPositionBuilder(
      controller: controller,
      builder: (context, pos) {
        final lineNum = pos.line + 1;
        final colNum = pos.column + 1;
        final cursorLabel = isNarrow
            ? 'Стр $lineNum:$colNum'
            : AppLocalizations.of(context)!.lineCol(lineNum, colNum);

        return _StatusBarPill(
          icon: isNarrow ? null : LucideIcons.navigation,
          label: cursorLabel,
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
        );
      },
    );
  }
}

class _LspStatusChip extends ConsumerWidget {
  final bool isCompact;
  const _LspStatusChip({required this.isCompact});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lsp = ref.read(lspServiceProvider);
    return ValueListenableBuilder<LspStatusSnapshot>(
      valueListenable: lsp.statusNotifier,
      builder: (context, snap, _) {
        if (snap.status == LspStatus.idle) return const SizedBox.shrink();

        final (color, widget, tooltip) = switch (snap.status) {
          LspStatus.starting => (
            Colors.cyanAccent,
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 8,
                  height: 8,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.4,
                    color: Colors.cyanAccent,
                  ),
                ),
                if (!isCompact) ...[
                  const SizedBox(width: 4),
                  Text(
                    'LSP…',
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.cyanAccent,
                    ),
                  ),
                ],
              ],
            ),
            snap.message ?? 'Запуск анализатора кода…',
          ),
          LspStatus.ready => (
            Colors.greenAccent,
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: Colors.greenAccent,
                shape: BoxShape.circle,
              ),
            ),
            snap.message ?? 'LSP активен',
          ),
          LspStatus.error => (
            Colors.amberAccent,
            const Icon(
              LucideIcons.triangle_alert,
              size: 10,
              color: Colors.amberAccent,
            ),
            snap.message ?? 'Ошибка запуска LSP',
          ),
          LspStatus.idle => (Colors.transparent, const SizedBox.shrink(), ''),
        };

        return Tooltip(
          message: tooltip,
          child: InkWell(
            borderRadius: BorderRadius.circular(3.5),
            onTap: () {
              ref.read(panelProvider.notifier).openPanel();
              ref.read(panelProvider.notifier).selectTab(PanelTab.problems);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(3.5),
              ),
              child: widget,
            ),
          ),
        );
      },
    );
  }
}



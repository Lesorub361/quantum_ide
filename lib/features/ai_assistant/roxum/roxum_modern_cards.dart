import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:quantum_ide/shared/widgets/code_block.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/utils/file_icon_helper.dart';
import 'package:quantum_ide/features/agent/data/web_agent_tools.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/diff_hunk_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_agentic_tools.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart'
    show RoxumPlanItem;
import 'package:quantum_ide/l10n/app_localizations.dart';

/// Lightweight zero-dependency shimmer effect replacing `flutter_animate`.
class QuantumShimmer extends StatefulWidget {
  final Widget child;
  final Color highlightColor;
  final Duration duration;

  const QuantumShimmer({
    super.key,
    required this.child,
    required this.highlightColor,
    this.duration = const Duration(milliseconds: 1300),
  });

  @override
  State<QuantumShimmer> createState() => _QuantumShimmerState();
}

class _QuantumShimmerState extends State<QuantumShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final v = _controller.value;
        final slide = -1.0 + 3.0 * v;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(slide - 0.6, 0),
            end: Alignment(slide + 0.6, 0),
            colors: [
              Colors.transparent,
              widget.highlightColor.withValues(alpha: 0.45),
              Colors.transparent,
            ],
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

class RoxumThinkingCard extends StatefulWidget {
  final String reasoningText;
  final int durationMs;
  final bool isStreaming;
  final Color surfaceColor;
  final Color textColor;

  const RoxumThinkingCard({
    super.key,
    required this.reasoningText,
    required this.durationMs,
    required this.isStreaming,
    required this.surfaceColor,
    required this.textColor,
  });

  @override
  State<RoxumThinkingCard> createState() => _RoxumThinkingCardState();
}

class _RoxumThinkingCardState extends State<RoxumThinkingCard> {
  bool _expanded = false;

  String _tailLines(String text, int maxLines) {
    final lines = text.trimRight().split('\n');
    if (lines.length <= maxLines) return text.trimRight();
    return lines.sublist(lines.length - maxLines).join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sec = (widget.durationMs / 1000).round();
    final secDisplay = sec > 0
        ? '${sec}s'
        : '${(widget.durationMs / 1000).toStringAsFixed(1)}s';
    final label = widget.isStreaming
        ? l10n.roxumThinking
        : (widget.durationMs > 0
              ? l10n.roxumThoughtFor(secDisplay)
              : l10n.roxumThought);

    final muted = widget.textColor.withValues(alpha: 0.62);

    final Widget labelWidget = Text(
      label,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: muted),
    );

    final displayReasoning = _expanded
        ? widget.reasoningText
        : (widget.isStreaming
              ? _tailLines(widget.reasoningText, 3)
              : widget.reasoningText);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.isStreaming)
                    QuantumShimmer(
                      highlightColor: widget.textColor.withValues(alpha: 0.9),
                      child: labelWidget,
                    )
                  else
                    labelWidget,
                  const SizedBox(width: 6),
                  Icon(
                    _expanded ? Icons.keyboard_arrow_down : Icons.chevron_right,
                    size: 16,
                    color: muted,
                  ),
                ],
              ),
            ),
          ),
          if ((_expanded || widget.isStreaming) &&
              widget.reasoningText.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(left: 6, top: 4, bottom: 4),
              padding: const EdgeInsets.only(left: 10, top: 2, bottom: 2),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: widget.textColor.withValues(alpha: 0.18),
                    width: 2,
                  ),
                ),
              ),
              child: Text(
                displayReasoning,
                maxLines: _expanded ? null : 3,
                overflow: _expanded
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: widget.textColor.withValues(alpha: 0.68),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class RoxumAgentTimeline extends StatefulWidget {
  final List<RoxumToolCallRecord> toolCalls;
  final Color surfaceColor;
  final Color textColor;
  final void Function(String filePath)? onOpenFile;

  const RoxumAgentTimeline({
    super.key,
    required this.toolCalls,
    required this.surfaceColor,
    required this.textColor,
    this.onOpenFile,
  });

  @override
  State<RoxumAgentTimeline> createState() => _RoxumAgentTimelineState();
}

class _RoxumAgentTimelineState extends State<RoxumAgentTimeline> {
  static const Set<String> _groupableVerbs = {
    'Analyzed',
    'Searched',
    'Explored',
  };

  final Set<String> _expandedIds = {};
  final Set<String> _collapsedIds = {};
  final Set<String> _expandedGroups = {};
  final Map<String, DateTime> _startedAt = {};
  final Map<String, Duration> _durations = {};
  final Map<String, _StepDescriptor> _descCache = {};

  /// null — авто (развёрнуто пока идёт выполнение), иначе выбор пользователя.
  bool? _userExpanded;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _trackTimings();
  }

  @override
  void didUpdateWidget(RoxumAgentTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    _trackTimings();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// Замеряет время каждого шага, который мы увидели в состоянии "выполняется",
  /// и включает секундный тикер (только локально для этого виджета), пока
  /// хотя бы один шаг ещё идёт.
  void _trackTimings() {
    final now = DateTime.now();
    var anyRunning = false;
    for (final tc in widget.toolCalls) {
      if (tc.isRunning) {
        anyRunning = true;
        _startedAt.putIfAbsent(tc.id, () => now);
      } else if (_startedAt.containsKey(tc.id) &&
          !_durations.containsKey(tc.id)) {
        _durations[tc.id] = now.difference(_startedAt[tc.id]!);
      }
    }
    if (anyRunning && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!anyRunning) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  _StepDescriptor _desc(RoxumToolCallRecord tc) {
    return _descCache.putIfAbsent(
      '${tc.id}:${tc.isRunning}:${tc.success}',
      () => _describeStep(tc),
    );
  }

  String _localizedVerb(String verbKey, AppLocalizations l10n) =>
      switch (verbKey) {
        'Analyzed' => l10n.roxumVerbAnalyzed,
        'Created' => l10n.roxumVerbCreated,
        'Edited' => l10n.roxumVerbEdited,
        'Searched' => l10n.roxumVerbSearched,
        'Explored' => l10n.roxumVerbExplored,
        'Checked diagnostics' => l10n.roxumVerbCheckedDiagnostics,
        'Checked environment' => l10n.roxumVerbCheckedEnvironment,
        'Installed' => l10n.roxumVerbInstalled,
        'Ran' => l10n.roxumVerbRan,
        'Running' => 'Выполняется',
        'Failed' => 'Ошибка',
        'Executed' => l10n.roxumVerbExecuted,
        _ => verbKey,
      };

  /// Dominant phase of a grouped run of tool calls, shown as a prefix in
  /// the group header ("Исследование · …", "Правки · …"). Null when the
  /// group is mixed/no dominant phase.
  String? _phaseLabel(List<RoxumToolCallRecord> calls) {
    const research = {
      'readFile',
      'readFilesBatch',
      'listFiles',
      'globSearchFiles',
      'grepInFiles',
      'codeOutline',
      'findSymbol',
      'findReferences',
      'getFileInfo',
      'activeEditorFile',
      'currentlySelectedText',
      'searchTools',
      'delegateSubagent',
    };
    const edits = {
      'writeFile',
      'editFile',
      'multiEditFile',
      'insertAtLine',
      'replaceAllInFile',
      'replaceInProject',
      'deleteFile',
      'renamePath',
      'upsertPlugin',
      'togglePlugin',
      'deletePlugin',
    };
    const verify = {
      'getLspDiagnostics',
      'verifyProject',
      'checkEnvironment',
      'diagnostics',
    };
    const exec = {
      'runCommand',
      'installPackages',
      'hotReloadApp',
      'gitCommit',
      'createCheckpoint',
      'delegateWorktreeAgent',
    };
    final counts = <String, int>{};
    for (final c in calls) {
      final label = research.contains(c.name)
          ? 'Исследование'
          : edits.contains(c.name)
          ? 'Правки'
          : verify.contains(c.name)
          ? 'Проверка'
          : exec.contains(c.name)
          ? 'Выполнение'
          : null;
      if (label != null) counts[label] = (counts[label] ?? 0) + 1;
    }
    if (counts.isEmpty) return null;
    final best = counts.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return best.value * 5 >= calls.length * 3 ? best.key : null;
  }

  String _groupLabel(String verbKey, int count, AppLocalizations l10n) =>
      switch (verbKey) {
        'Analyzed' => l10n.roxumGroupAnalyzed(count),
        'Searched' => l10n.roxumGroupSearched(count),
        'Explored' => l10n.roxumGroupExplored(count),
        _ => '$verbKey $count',
      };

  String _fmt(Duration d) {
    final ms = d.inMilliseconds;
    if (ms < 1000) return '${ms}ms';
    if (ms < 60000) return '${(ms / 1000).toStringAsFixed(1)}s';
    return '${d.inMinutes}m ${d.inSeconds % 60}s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final calls = widget.toolCalls;
    if (calls.isEmpty) return const SizedBox.shrink();

    // Single call: render just its row. A "Completed steps: 1" group header
    // for every individual call is pure clutter when calls are already
    // anchored chronologically by the panel.
    if (calls.length == 1) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: RepaintBoundary(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _buildRows(calls, l10n),
          ),
        ),
      );
    }

    final total = calls.length;
    final done = calls.where((c) => !c.isRunning).length;
    final running = done < total;
    final failed = calls.where((c) => !c.isRunning && !c.success).length;
    final expanded = _userExpanded ?? running;
    final muted = widget.textColor.withValues(alpha: 0.65);
    final accent = failed > 0 ? Colors.redAccent : const Color(0xFF22C55E);
    const runningColor = Color(0xFF38BDF8);

    RoxumToolCallRecord? current;
    for (final c in calls.reversed) {
      if (c.isRunning) {
        current = c;
        break;
      }
    }

    var elapsed = Duration.zero;
    for (final d in _durations.values) {
      elapsed += d;
    }

    final phase = _phaseLabel(calls);
    final String title;
    if (running && current != null) {
      final info = _desc(current);
      final base =
          '${_localizedVerb(info.verb, l10n)} ${info.primaryTarget}'.trim();
      title = phase == null ? base : '$phase · $base';
    } else {
      final base = failed > 0
          ? l10n.roxumCompletedStepsFailed(total, failed)
          : l10n.roxumCompletedSteps(total);
      final withTime = elapsed.inMilliseconds >= 300
          ? '$base · ${_fmt(elapsed)}'
          : base;
      title = phase == null ? withTime : '$phase · $withTime';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: RepaintBoundary(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => setState(() => _userExpanded = !expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                child: Row(
                  children: [
                    if (running)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: runningColor,
                        ),
                      )
                    else
                      Icon(
                        failed > 0
                            ? Icons.error_outline
                            : LucideIcons.circle_check,
                        size: 15,
                        color: accent,
                      ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: muted,
                        ),
                      ),
                    ),
                    Text(
                      '$done/$total',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                    Icon(
                      expanded
                          ? Icons.keyboard_arrow_down
                          : Icons.chevron_right,
                      size: 16,
                      color: muted,
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: expanded
                  ? Padding(
                      padding: const EdgeInsets.only(left: 8, bottom: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: _buildRows(calls, l10n),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  bool _isSettled(RoxumToolCallRecord tc) => !tc.isRunning && tc.success;

  List<Widget> _buildRows(
    List<RoxumToolCallRecord> calls,
    AppLocalizations l10n,
  ) {
    final rows = <Widget>[];
    var i = 0;
    while (i < calls.length) {
      final tc = calls[i];
      final verb = _desc(tc).verb;
      if (_groupableVerbs.contains(verb) && _isSettled(tc)) {
        var j = i + 1;
        while (j < calls.length &&
            _isSettled(calls[j]) &&
            _desc(calls[j]).verb == verb) {
          j++;
        }
        if (j - i >= 3) {
          rows.add(_buildGroup(calls.sublist(i, j), verb, l10n));
          i = j;
          continue;
        }
      }
      rows.add(_buildStepRow(tc, l10n));
      i++;
    }
    return rows;
  }

  Widget _leadingTile(Color color, Widget child) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: child,
    );
  }

  Widget _buildGroup(
    List<RoxumToolCallRecord> items,
    String verb,
    AppLocalizations l10n,
  ) {
    final key = items.first.id;
    final open = _expandedGroups.contains(key);
    final first = _desc(items.first);
    final muted = widget.textColor.withValues(alpha: 0.62);

    return KeyedSubtree(
      key: ValueKey('group_$key'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() {
              if (open) {
                _expandedGroups.remove(key);
              } else {
                _expandedGroups.add(key);
              }
            }),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 34),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Row(
                  children: [
                    _leadingTile(
                      first.iconColor,
                      Icon(first.icon, size: 13, color: first.iconColor),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _groupLabel(verb, items.length, l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: muted),
                      ),
                    ),
                    AnimatedRotation(
                      turns: open ? 0.25 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(Icons.chevron_right, size: 16, color: muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: open
                ? Padding(
                    padding: const EdgeInsets.only(left: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final tc in items) _buildStepRow(tc, l10n),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  /// Full subagent session view: the exact task prompt the parent agent
  /// wrote, plus everything the subagent did / reported.
  void _showSubagentDetails(RoxumToolCallRecord tc) {
    final task = tc.arguments['task']?.toString().trim() ?? '';
    final role =
        tc.arguments['role']?.toString().trim() ??
        tc.arguments['name']?.toString().trim() ??
        '';
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          role.isEmpty ? 'Субагент' : 'Субагент · $role',
          style: const TextStyle(fontSize: 16),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (task.isNotEmpty) ...[
                const Text(
                  'Задание (промпт родителя)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
                const SizedBox(height: 4),
                SelectableText(task, style: const TextStyle(fontSize: 12.5)),
                const SizedBox(height: 14),
              ],
              const Text(
                'Ход и результат',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
              const SizedBox(height: 4),
              SelectableText(
                tc.output.isEmpty
                    ? (tc.isRunning ? 'Выполняется…' : '—')
                    : tc.output,
                style: GoogleFonts.jetBrainsMono(fontSize: 11),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  Widget _buildStepRow(RoxumToolCallRecord tc, AppLocalizations l10n) {
    final isCmd = tc.name == 'runCommand';
    final isExpanded =
        _expandedIds.contains(tc.id) ||
        (isCmd && tc.isRunning && !_collapsedIds.contains(tc.id));
    final info = _desc(tc);
    final text = widget.textColor;
    final muted = text.withValues(alpha: 0.72);
    final failed = !tc.isRunning && !tc.success;
    final isSubagent =
        tc.name == 'delegateSubagent' || tc.name == 'delegateWorktreeAgent';
    final hasOutput = tc.output.isNotEmpty;
    // Subagents are expandable even while running: live progress lines are
    // streamed into output, and the task prompt is visible from the start.
    final expandable = hasOutput || isCmd || isSubagent;
    final canOpenFile =
        info.filePath != null &&
        info.filePath!.isNotEmpty &&
        widget.onOpenFile != null &&
        (tc.name == 'readFile' ||
            tc.name == 'codeOutline' ||
            tc.name == 'writeFile' ||
            tc.name == 'editFile' ||
            tc.name == 'insertAtLine' ||
            tc.name == 'replaceAllInFile');
    final dur = _durations[tc.id];
    final tileColor = failed ? Colors.redAccent : info.iconColor;

    final targetStyle = info.isMono
        ? GoogleFonts.jetBrainsMono(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: text.withValues(alpha: 0.9),
            decoration: canOpenFile ? TextDecoration.underline : null,
            decorationColor: text.withValues(alpha: 0.35),
          )
        : TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: text.withValues(alpha: 0.9),
            decoration: canOpenFile ? TextDecoration.underline : null,
            decorationColor: text.withValues(alpha: 0.35),
          );

    Widget outputCard() {
      final out = tc.output;
      final limit = isSubagent ? 8000 : 1600;
      String shown;
      if (out.length <= limit) {
        shown = out;
      } else if (isCmd) {
        shown =
            '${l10n.roxumOutputTruncated}\n${out.substring(out.length - limit)}';
      } else {
        shown = '${out.substring(0, limit)}\n${l10n.roxumOutputTruncated}';
      }
      final subagentTask = isSubagent
          ? (tc.arguments['task']?.toString().trim() ?? '')
          : '';
      const okColor = Color(0xFF22C55E);
      const runColor = Color(0xFF38BDF8);
      final accent = failed
          ? Colors.redAccent
          : (tc.isRunning ? runColor : okColor);
      final statusChip = tc.isRunning ? 'RUN' : (failed ? 'ERR' : 'OK');
      final buildPhase = isCmd && tc.isRunning
          ? detectBuildPhase(info.primaryTarget, out)
          : null;
      return Container(
        margin: const EdgeInsets.only(top: 5, bottom: 5, left: 6),
        decoration: BoxDecoration(
          color: failed
              ? Colors.redAccent.withValues(alpha: 0.08)
              : (isCmd
                    ? const Color(0xFF0B1017).withValues(alpha: 0.88)
                    : widget.surfaceColor.withValues(alpha: 0.8)),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: failed
                ? Colors.redAccent.withValues(alpha: 0.4)
                : (isCmd
                      ? accent.withValues(alpha: tc.isRunning ? 0.45 : 0.22)
                      : text.withValues(alpha: 0.09)),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isCmd)
                Container(
                  width: 3,
                  color: accent.withValues(alpha: 0.9),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isCmd)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.035),
                          border: Border(
                            bottom: BorderSide(
                              color: Colors.white.withValues(alpha: 0.07),
                            ),
                          ),
                        ),
                        child: Row(
                          spacing: 6,
                          children: [
                            if (tc.isRunning)
                              const SizedBox(
                                width: 10,
                                height: 10,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.6,
                                  color: runColor,
                                ),
                              )
                            else
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                statusChip,
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            Expanded(
                              child: SelectableText(
                                '\$ ${info.primaryTarget}',
                                maxLines: 1,
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.88),
                                ),
                              ),
                            ),
                            if (buildPhase != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: runColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: runColor.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Text(
                                  '${buildPhase.step}/${buildPhase.total} · ${buildPhase.label}',
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                    color: runColor,
                                  ),
                                ),
                              ),
                            if (dur != null && dur.inMilliseconds >= 100)
                              Text(
                                _fmt(dur),
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 9.5,
                                  color: Colors.white.withValues(alpha: 0.48),
                                ),
                              ),
                            InkWell(
                              borderRadius: BorderRadius.circular(4),
                              onTap: () {
                                final payload = hasOutput
                                    ? '\$ ${info.primaryTarget}\n$out'
                                    : info.primaryTarget;
                                Clipboard.setData(ClipboardData(text: payload));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Команда и вывод скопированы'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: Icon(
                                  LucideIcons.copy,
                                  size: 12,
                                  color: Colors.white.withValues(alpha: 0.55),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(9),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
            if (isSubagent && subagentTask.isNotEmpty) ...[
              Text(
                'Задание субагента',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: info.iconColor,
                ),
              ),
              const SizedBox(height: 3),
              SelectableText(
                subagentTask,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.4,
                  color: text.withValues(alpha: 0.88),
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => _showSubagentDetails(tc),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.maximize_2,
                        size: 12,
                        color: info.iconColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Открыть полностью',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: info.iconColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
            ],
            if (hasOutput) ...[
              SelectableText(
                shown,
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 10.5,
                  height: 1.38,
                  color: failed
                      ? Colors.redAccent
                      : text.withValues(alpha: 0.8),
                ),
              ),
              if (out.length > limit) ...[
                const SizedBox(height: 5),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Показаны ${isCmd ? 'последние' : 'первые'} $limit из ${out.length} симв. (превью карточки)',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: text.withValues(alpha: 0.55),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(4),
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: out));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Полный вывод скопирован'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Text(
                          'Копировать всё',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: info.iconColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ] else if (tc.isRunning)
              QuantumShimmer(
                highlightColor: isCmd ? runColor : text,
                child: Text(
                  isCmd ? 'Выполняется команда…' : l10n.roxumRunningEllipsis,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 10.5,
                    color: isCmd
                        ? Colors.white.withValues(alpha: 0.6)
                        : text.withValues(alpha: 0.5),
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
          ),
        ),
      );
    }

    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: expandable
                ? () => setState(() {
                    if (isExpanded) {
                      _expandedIds.remove(tc.id);
                      if (isCmd && tc.isRunning) _collapsedIds.add(tc.id);
                    } else {
                      _collapsedIds.remove(tc.id);
                      _expandedIds.add(tc.id);
                    }
                  })
                : (canOpenFile
                      ? () => widget.onOpenFile!(info.filePath!)
                      : null),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 34),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Row(
                  children: [
                    _leadingTile(
                      tileColor,
                      tc.isRunning
                          ? SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.8,
                                color: info.iconColor,
                              ),
                            )
                          : Icon(
                              failed ? Icons.error_outline : info.icon,
                              size: 13,
                              color: tileColor,
                            ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _localizedVerb(info.verb, l10n),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                        color: muted,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              info.primaryTarget,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: targetStyle,
                            ),
                          ),
                          if (info.lineRange != null &&
                              info.lineRange!.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Text(
                              info.lineRange!,
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 11,
                                color: text.withValues(alpha: 0.5),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (dur != null && dur.inMilliseconds >= 300) ...[
                      const SizedBox(width: 6),
                      Text(
                        _fmt(dur),
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 10.5,
                          color: text.withValues(alpha: 0.45),
                        ),
                      ),
                    ],
                    if (expandable) ...[
                      const SizedBox(width: 2),
                      AnimatedRotation(
                        turns: isExpanded ? 0.25 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: failed
                              ? Colors.redAccent.withValues(alpha: 0.85)
                              : text.withValues(alpha: 0.45),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: (isExpanded && expandable)
                ? outputCard()
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );

    return KeyedSubtree(
      key: ValueKey('row_${tc.id}'),
      child: row,
    );
  }

  _StepDescriptor _describeStep(RoxumToolCallRecord tc) {
    final fp =
        tc.arguments['filePath']?.toString() ??
        tc.arguments['directoryPath']?.toString() ??
        '';
    final base = fp.isNotEmpty ? p.basename(fp) : '';

    switch (tc.name) {
      case 'readFile':
      case 'activeEditorFile':
        final range = _extractLineRange(tc);
        final lang = _fileBadgeFor(base);
        return _StepDescriptor(
          verb: 'Analyzed',
          primaryTarget: base.isNotEmpty ? base : 'file',
          lineRange: range,
          icon: lang.icon,
          iconColor: lang.color,
          badgeText: lang.badge,
          filePath: fp,
        );
      case 'codeOutline':
        final lang = _fileBadgeFor(base);
        return _StepDescriptor(
          verb: 'Analyzed',
          primaryTarget: base.isNotEmpty ? base : 'outline',
          lineRange: 'outline',
          icon: lang.icon,
          iconColor: lang.color,
          badgeText: lang.badge,
          filePath: fp,
        );
      case 'writeFile':
      case 'editFile':
      case 'multiEditFile':
      case 'insertAtLine':
      case 'replaceAllInFile':
        final lang = _fileBadgeFor(base);
        return _StepDescriptor(
          verb: tc.name == 'writeFile' ? 'Created' : 'Edited',
          primaryTarget: base.isNotEmpty ? base : 'file',
          icon: lang.icon,
          iconColor: lang.color,
          badgeText: lang.badge,
          filePath: fp,
        );
      case 'readFilesBatch':
        final rawPaths = tc.arguments['filePaths'];
        final count = rawPaths is List ? rawPaths.length : 0;
        return _StepDescriptor(
          verb: 'Analyzed',
          primaryTarget: count > 0 ? '$count files' : 'files',
          icon: LucideIcons.layers,
          iconColor: const Color(0xFF38BDF8),
        );
      case 'findSymbol':
        final sym =
            (tc.arguments['query'] ?? tc.arguments['symbol'])
                ?.toString()
                .trim() ??
            '';
        return _StepDescriptor(
          verb: 'Символ',
          primaryTarget: sym.isNotEmpty ? sym : 'index',
          icon: LucideIcons.compass,
          iconColor: const Color(0xFF38BDF8),
          isMono: true,
        );
      case 'findReferences':
        final sym =
            (tc.arguments['symbol'] ?? tc.arguments['query'])
                ?.toString()
                .trim() ??
            '';
        return _StepDescriptor(
          verb: 'Ссылки',
          primaryTarget: sym.isNotEmpty ? sym : 'index',
          icon: LucideIcons.git_branch,
          iconColor: const Color(0xFFA78BFA),
          isMono: true,
        );
      case 'captureUiPreview':
        final widgetName =
            (tc.arguments['name'] ??
                    tc.arguments['widgetName'] ??
                    tc.arguments['widgetExpression'])
                ?.toString()
                .trim() ??
            '';
        return _StepDescriptor(
          verb: 'UI Превью',
          primaryTarget: widgetName.isNotEmpty ? widgetName : 'screen',
          icon: LucideIcons.eye,
          iconColor: const Color(0xFFEC4899),
        );
      case 'delegateSubagent':
        final role = tc.arguments['role']?.toString().trim() ?? 'research';
        final task = tc.arguments['task']?.toString().trim() ?? '';
        final shortTask = task.length > 48 ? '${task.substring(0, 48)}…' : task;
        return _StepDescriptor(
          verb: 'Подагент ($role)',
          primaryTarget: shortTask.isNotEmpty ? shortTask : role,
          icon: LucideIcons.bot,
          iconColor: const Color(0xFF8B5CF6),
        );
      case 'grepInFiles':
      case 'searchInFiles':
        final q =
            tc.arguments['query']?.toString() ??
            tc.arguments['pattern']?.toString() ??
            '';
        return _StepDescriptor(
          verb: 'Searched',
          primaryTarget: q.isNotEmpty ? '"$q"' : 'workspace',
          icon: LucideIcons.search,
          iconColor: const Color(0xFF38BDF8),
        );
      case 'listFiles':
      case 'globSearchFiles':
        final pat =
            tc.arguments['pattern']?.toString() ??
            (base.isNotEmpty ? base : 'workspace');
        return _StepDescriptor(
          verb: 'Explored',
          primaryTarget: pat,
          icon: LucideIcons.folder_search,
          iconColor: const Color(0xFF38BDF8),
        );
      case 'getLspDiagnostics':
      case 'verifyProject':
        return _StepDescriptor(
          verb: 'Checked diagnostics',
          primaryTarget: tc.name == 'verifyProject'
              ? 'analyze + tests'
              : (base.isNotEmpty ? base : 'workspace'),
          icon: LucideIcons.activity,
          iconColor: const Color(0xFF22C55E),
        );
      case 'checkEnvironment':
        return const _StepDescriptor(
          verb: 'Checked environment',
          primaryTarget: 'SDKs & toolchains',
          icon: LucideIcons.cpu,
          iconColor: Color(0xFF38BDF8),
        );
      case 'installPackages':
        final mgr = tc.arguments['manager']?.toString() ?? '';
        final pkgs = tc.arguments['packages']?.toString() ?? '';
        return _StepDescriptor(
          verb: 'Installed',
          primaryTarget: '$mgr $pkgs'.trim(),
          icon: LucideIcons.package_plus,
          iconColor: const Color(0xFFA78BFA),
        );
      case 'runCommand':
        final cmd = tc.arguments['command']?.toString() ?? '';
        return _StepDescriptor(
          verb: 'Ran',
          primaryTarget: cmd,
          icon: LucideIcons.terminal,
          iconColor: const Color(0xFF22C55E),
          isMono: true,
        );
      case 'webSearch':
      case 'web_search':
        final q = tc.arguments['query']?.toString().trim() ?? '';
        return _StepDescriptor(
          verb: 'Интернет',
          primaryTarget: q.isNotEmpty ? '"$q"' : 'Поиск в сети',
          icon: LucideIcons.globe,
          iconColor: const Color(0xFF0EA5E9),
        );
      case 'fetchWebPage':
        final rawUrl = tc.arguments['url']?.toString().trim() ?? '';
        final uri = Uri.tryParse(rawUrl);
        final host = (uri != null && uri.host.isNotEmpty)
            ? uri.host.replaceFirst(RegExp(r'^www\.'), '')
            : rawUrl;
        return _StepDescriptor(
          verb: 'Веб-страница',
          primaryTarget: host.isNotEmpty ? host : 'URL',
          icon: LucideIcons.globe,
          iconColor: const Color(0xFF06B6D4),
        );
      case 'fetchLlmsDocs':
        final target =
            (tc.arguments['target'] ?? tc.arguments['url'])?.toString().trim() ??
            '';
        return _StepDescriptor(
          verb: 'llms.txt / Docs',
          primaryTarget: target.isNotEmpty ? target : 'docs',
          icon: LucideIcons.book_open,
          iconColor: const Color(0xFF0EA5E9),
        );
      case 'applyPatch':
        final patches = tc.arguments['patches'];
        final count = patches is List ? patches.length : 0;
        return _StepDescriptor(
          verb: 'Патч',
          primaryTarget: count > 0 ? '$count файл(ов)' : 'multi-file diff',
          icon: LucideIcons.layers,
          iconColor: const Color(0xFFF59E0B),
        );
      case 'projectOverview':
        return const _StepDescriptor(
          verb: 'Паспорт проекта',
          primaryTarget: 'структура · SDK · git',
          icon: LucideIcons.folder_tree,
          iconColor: Color(0xFF38BDF8),
        );
      case 'importGraph':
        return _StepDescriptor(
          verb: 'Граф импортов',
          primaryTarget: base.isNotEmpty ? base : 'dependencies',
          icon: LucideIcons.git_branch,
          iconColor: const Color(0xFFA78BFA),
          filePath: fp,
        );
      case 'formatCode':
        return _StepDescriptor(
          verb: 'Форматирование',
          primaryTarget: base.isNotEmpty ? base : 'workspace',
          icon: LucideIcons.sparkles,
          iconColor: const Color(0xFF10B981),
        );
      case 'inspectPackage':
        final pkg = tc.arguments['packageName']?.toString() ?? 'package';
        return _StepDescriptor(
          verb: 'Пакет',
          primaryTarget: pkg,
          icon: LucideIcons.package_plus,
          iconColor: const Color(0xFF0EA5E9),
        );
      case 'inspectImage':
        return _StepDescriptor(
          verb: 'Просмотр фото',
          primaryTarget: base.isNotEmpty ? base : 'image',
          icon: LucideIcons.image,
          iconColor: const Color(0xFFEC4899),
          filePath: fp,
        );
      case 'saveMemory':
      case 'recallMemory':
        return _StepDescriptor(
          verb: tc.name == 'saveMemory' ? 'Память · сохранил' : 'Память · поиск',
          primaryTarget:
              (tc.arguments['note'] ?? tc.arguments['query'] ?? 'agent_memory')
                  .toString(),
          icon: LucideIcons.brain,
          iconColor: const Color(0xFFA78BFA),
        );
      case 'lspCodeActions':
        return _StepDescriptor(
          verb: tc.arguments['applyIndex'] != null
              ? 'LSP Quick Fix'
              : 'LSP действия',
          primaryTarget: base.isNotEmpty ? base : 'code actions',
          icon: LucideIcons.wrench,
          iconColor: const Color(0xFFF59E0B),
          filePath: fp,
        );
      case 'readSymbol':
        return _StepDescriptor(
          verb: 'Символ',
          primaryTarget:
              tc.arguments['symbolName']?.toString() ??
              (base.isNotEmpty ? base : 'AST'),
          icon: LucideIcons.code,
          iconColor: const Color(0xFF38BDF8),
          filePath: fp,
        );
      case 'runTests':
        return _StepDescriptor(
          verb: 'Тесты',
          primaryTarget:
              tc.arguments['filter']?.toString() ??
              (base.isNotEmpty ? base : 'suite'),
          icon: LucideIcons.circle_check,
          iconColor: const Color(0xFF22C55E),
        );
      case 'inspectSqlite':
        return _StepDescriptor(
          verb: 'SQLite',
          primaryTarget: tc.arguments['dbPath']?.toString() ?? 'database',
          icon: LucideIcons.database,
          iconColor: const Color(0xFF38BDF8),
        );
      default:
        if (isMcpServerCall(tc.name)) {
          final parsed = parseMcpToolCall(tc.name);
          return _StepDescriptor(
            verb: 'MCP · ${parsed.serverLabel}',
            primaryTarget: parsed.toolName,
            icon: LucideIcons.plug,
            iconColor: const Color(0xFFA78BFA),
          );
        }
        return _StepDescriptor(
          verb: tc.isRunning ? 'Running' : (!tc.success ? 'Failed' : 'Executed'),
          primaryTarget: base.isNotEmpty ? '${tc.name} · $base' : tc.name,
          icon: LucideIcons.sparkles,
          iconColor: tc.isRunning
              ? const Color(0xFF38BDF8)
              : (!tc.success ? Colors.redAccent : const Color(0xFF38BDF8)),
        );
    }
  }

  String? _extractLineRange(RoxumToolCallRecord tc) {
    final headerMatch = RegExp(r'#L(\d+-\d+)').firstMatch(tc.output);
    if (headerMatch != null) {
      return '#L${headerMatch.group(1)}';
    }
    final s = tc.arguments['startLine'];
    final e = tc.arguments['endLine'];
    if (s != null && e != null) {
      return '#L$s-$e';
    }
    if (tc.output.isNotEmpty) {
      final lineCount = '\n'.allMatches(tc.output).length;
      if (lineCount > 1) {
        return '#L1-$lineCount';
      }
    }
    return null;
  }

  ({IconData icon, Color color, String? badge}) _fileBadgeFor(String filename) {
    if (filename.isEmpty) {
      return (
        icon: LucideIcons.file_code,
        color: const Color(0xFF38BDF8),
        badge: null,
      );
    }
    final info = FileIconHelper.getIconInfo(filename, false);
    return (icon: info.icon, color: info.color, badge: null);
  }
}

class _StepDescriptor {
  final String verb;
  final String primaryTarget;
  final String? lineRange;
  final IconData icon;
  final Color iconColor;
  final String? badgeText;
  final String? filePath;
  final bool isMono;

  const _StepDescriptor({
    required this.verb,
    required this.primaryTarget,
    this.lineRange,
    required this.icon,
    required this.iconColor,
    this.badgeText,
    this.filePath,
    this.isMono = false,
  });
}

class RoxumFileDiffCard extends StatefulWidget {
  final RoxumPendingEdit edit;
  final bool isPending;
  final Color surfaceColor;
  final Color textColor;
  final VoidCallback? onOpenFile;
  final VoidCallback? onKeep;
  final VoidCallback? onUndo;
  final void Function(DiffHunk hunk)? onRevertHunk;
  final void Function(DiffHunk hunk)? onDiscussHunk;

  const RoxumFileDiffCard({
    super.key,
    required this.edit,
    required this.isPending,
    required this.surfaceColor,
    required this.textColor,
    this.onOpenFile,
    this.onKeep,
    this.onUndo,
    this.onRevertHunk,
    this.onDiscussHunk,
  });

  @override
  State<RoxumFileDiffCard> createState() => _RoxumFileDiffCardState();
}

class _RoxumFileDiffCardState extends State<RoxumFileDiffCard> {
  bool _showAllLines = false;
  bool _collapsed = false;
  late List<({int op, String text})> _diffLines;
  late List<DiffHunk> _hunks;

  @override
  void initState() {
    super.initState();
    _diffLines = _resolveDiffLines(widget.edit);
    _hunks = _resolveHunks(widget.edit);
  }

  @override
  void didUpdateWidget(covariant RoxumFileDiffCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.edit.originalContent != widget.edit.originalContent ||
        oldWidget.edit.updatedContent != widget.edit.updatedContent ||
        oldWidget.edit.savedDiffLines.length !=
            widget.edit.savedDiffLines.length) {
      _diffLines = _resolveDiffLines(widget.edit);
      _hunks = _resolveHunks(widget.edit);
    }
  }

  List<DiffHunk> _resolveHunks(RoxumPendingEdit edit) {
    if (edit.restored) return const [];
    if (edit.originalContent.isEmpty && edit.updatedContent.isEmpty) {
      return const [];
    }
    return DiffHunkService.computeHunks(
      edit.originalContent,
      edit.updatedContent,
    );
  }

  List<({int op, String text})> _resolveDiffLines(RoxumPendingEdit edit) {
    if (edit.originalContent.isNotEmpty || edit.updatedContent.isNotEmpty) {
      return _computeDiffLines(edit.originalContent, edit.updatedContent);
    }
    if (edit.savedDiffLines.isNotEmpty) {
      return [
        for (final raw in edit.savedDiffLines)
          if (raw.startsWith('+'))
            (op: 1, text: raw.substring(1))
          else if (raw.startsWith('-'))
            (op: -1, text: raw.substring(1))
          else
            (
              op: 0,
              text: raw.startsWith(' ') ? raw.substring(1) : raw,
            ),
      ];
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final visibleLines = _showAllLines
        ? _diffLines
        : _diffLines.take(18).toList();
    final hiddenCount = _diffLines.length - visibleLines.length;

    final isDark =
        ThemeData.estimateBrightnessForColor(widget.surfaceColor) ==
        Brightness.dark;
    final insertFg = isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D);
    final deleteFg = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
    const insertAccent = Color(0xFF22C55E);
    const deleteAccent = Color(0xFFEF4444);

    final fileName = p.basename(widget.edit.filePath);
    final fileIconInfo = FileIconHelper.getIconInfo(fileName, false);
    final rawDir = p.dirname(widget.edit.filePath).replaceAll('\\', '/');
    final dirParts = rawDir.split('/').where((s) => s.isNotEmpty).toList();
    final shortDir = dirParts.length > 2
        ? dirParts.sublist(dirParts.length - 2).join('/')
        : (rawDir == '.' ? '' : rawDir);

    final borderColor = widget.isPending
        ? const Color(0xFF38BDF8).withValues(alpha: 0.48)
        : widget.textColor.withValues(alpha: 0.13);

    return Container(
      margin: const EdgeInsets.only(top: 3, bottom: 9),
      decoration: BoxDecoration(
        color: widget.surfaceColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Sleek Header
          InkWell(
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(12),
              bottom: _collapsed ? const Radius.circular(12) : Radius.zero,
            ),
            onTap: () => setState(() => _collapsed = !_collapsed),
            child: Container(
              padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    fileIconInfo.color.withValues(alpha: isDark ? 0.10 : 0.07),
                    widget.surfaceColor,
                  ],
                ),
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(12),
                  bottom: _collapsed ? const Radius.circular(12) : Radius.zero,
                ),
                border: _collapsed
                    ? null
                    : Border(
                        bottom: BorderSide(
                          color: widget.textColor.withValues(alpha: 0.08),
                        ),
                      ),
              ),
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: _collapsed ? 0 : 0.25,
                    duration: const Duration(milliseconds: 160),
                    child: Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: widget.textColor.withValues(alpha: 0.55),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: fileIconInfo.color.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: fileIconInfo.color.withValues(alpha: 0.32),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      fileIconInfo.icon,
                      size: 13,
                      color: fileIconInfo.color,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      onTap: widget.onOpenFile,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  fileName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: widget.textColor.withValues(
                                      alpha: 0.94,
                                    ),
                                  ),
                                ),
                              ),
                              if (!widget.edit.existedBefore) ...[
                                const SizedBox(width: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4.5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: insertAccent.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'NEW',
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w800,
                                      color: insertAccent,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (shortDir.isNotEmpty)
                            Text(
                              shortDir,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 9.5,
                                color: widget.textColor.withValues(alpha: 0.48),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (widget.edit.addedLines > 0) ...[
                    _statPill('+${widget.edit.addedLines}', insertAccent),
                    const SizedBox(width: 4),
                  ],
                  if (widget.edit.removedLines > 0)
                    _statPill('-${widget.edit.removedLines}', deleteAccent),
                  if (widget.edit.addedLines == 0 &&
                      widget.edit.removedLines == 0)
                    _statPill('+0', insertAccent),
                  if (widget.isPending) ...[
                    const SizedBox(width: 8),
                    Tooltip(
                      message: AppLocalizations.of(context)!.revertFile,
                      child: InkWell(
                        onTap: widget.onUndo,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: deleteAccent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: deleteAccent.withValues(alpha: 0.28),
                            ),
                          ),
                          child: const Icon(
                            Icons.undo_rounded,
                            size: 15,
                            color: deleteAccent,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Tooltip(
                      message: AppLocalizations.of(context)!.acceptFile,
                      child: InkWell(
                        onTap: widget.onKeep,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: insertAccent.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: insertAccent.withValues(alpha: 0.32),
                            ),
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: insertAccent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (!_collapsed) ...[
            if (_hunks.isNotEmpty &&
                widget.isPending &&
                (widget.onRevertHunk != null || widget.onDiscussHunk != null))
              _buildHunkBody(
                context: context,
                isDark: isDark,
                insertFg: insertFg,
                deleteFg: deleteFg,
                insertAccent: insertAccent,
                deleteAccent: deleteAccent,
              )
            else if (visibleLines.isEmpty)
              Padding(
                padding: const EdgeInsets.all(11),
                child: Text(
                  widget.edit.existedBefore
                      ? AppLocalizations.of(context)!.roxumFileUpdatedNoDiff
                      : AppLocalizations.of(context)!.roxumNewFileCreated,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: widget.textColor.withValues(alpha: 0.6),
                  ),
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: constraints.maxWidth,
                        ),
                        child: IntrinsicWidth(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: visibleLines.map((dl) {
                              final bg = switch (dl.op) {
                                1 => insertAccent.withValues(
                                  alpha: isDark ? 0.16 : 0.12,
                                ),
                                -1 => deleteAccent.withValues(
                                  alpha: isDark ? 0.16 : 0.12,
                                ),
                                _ => Colors.transparent,
                              };
                              final gutterColor = switch (dl.op) {
                                1 => insertAccent,
                                -1 => deleteAccent,
                                _ => Colors.transparent,
                              };
                              final prefix = switch (dl.op) {
                                1 => '+',
                                -1 => '-',
                                _ => ' ',
                              };
                              final fg = switch (dl.op) {
                                1 => insertFg,
                                -1 => deleteFg,
                                _ => widget.textColor.withValues(alpha: 0.68),
                              };
                              return Container(
                                decoration: BoxDecoration(
                                  color: bg,
                                  border: Border(
                                    left: BorderSide(
                                      color: gutterColor,
                                      width: 2.5,
                                    ),
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 1.8,
                                ),
                                child: Text(
                                  '$prefix ${dl.text}',
                                  softWrap: false,
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 10.5,
                                    height: 1.38,
                                    color: fg,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (hiddenCount > 0 || (_showAllLines && _diffLines.length > 18))
                InkWell(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(12),
                  ),
                  onTap: () => setState(() => _showAllLines = !_showAllLines),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: widget.textColor.withValues(alpha: 0.03),
                      border: Border(
                        top: BorderSide(
                          color: widget.textColor.withValues(alpha: 0.08),
                        ),
                      ),
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(12),
                      ),
                    ),
                    child: Text(
                      hiddenCount > 0
                          ? AppLocalizations.of(
                              context,
                            )!.roxumShowMoreLines(hiddenCount)
                          : AppLocalizations.of(context)!.roxumCollapse,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF38BDF8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildHunkBody({
    required BuildContext context,
    required bool isDark,
    required Color insertFg,
    required Color deleteFg,
    required Color insertAccent,
    required Color deleteAccent,
  }) {
    final visibleHunks = _showAllLines ? _hunks : _hunks.take(3).toList();
    final hiddenHunks = _hunks.length - visibleHunks.length;
    final canRevertHunk = widget.onRevertHunk != null && widget.edit.existedBefore;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var idx = 0; idx < visibleHunks.length; idx++) ...[
          () {
            final hunk = visibleHunks[idx];
            final shownLines = _showAllLines
                ? hunk.lines
                : hunk.lines.take(16).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: widget.textColor.withValues(
                      alpha: isDark ? 0.05 : 0.035,
                    ),
                    border: Border(
                      top: idx == 0
                          ? BorderSide.none
                          : BorderSide(
                              color: widget.textColor.withValues(alpha: 0.08),
                            ),
                      bottom: BorderSide(
                        color: widget.textColor.withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '@@ ${hunk.rangeLabel} @@',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF38BDF8),
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (hunk.addedCount > 0)
                        Text(
                          '+${hunk.addedCount}',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: insertAccent,
                          ),
                        ),
                      if (hunk.removedCount > 0) ...[
                        const SizedBox(width: 4),
                        Text(
                          '-${hunk.removedCount}',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: deleteAccent,
                          ),
                        ),
                      ],
                      const Spacer(),
                      if (widget.onDiscussHunk != null)
                        Tooltip(
                          message: 'Прокомментировать блок ${hunk.rangeLabel}',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: () => widget.onDiscussHunk!(hunk),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.message_square,
                                    size: 11.5,
                                    color: widget.textColor.withValues(
                                      alpha: 0.65,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    'Обсудить',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                      color: widget.textColor.withValues(
                                        alpha: 0.72,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (canRevertHunk) ...[
                        const SizedBox(width: 4),
                        Tooltip(
                          message: 'Откатить только блок ${hunk.rangeLabel}',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: () => widget.onRevertHunk!(hunk),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: deleteAccent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: deleteAccent.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.undo_rounded,
                                    size: 11.5,
                                    color: deleteAccent,
                                  ),
                                  const SizedBox(width: 2.5),
                                  Text(
                                    'Блок',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: deleteAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: constraints.maxWidth,
                        ),
                        child: IntrinsicWidth(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final dl in shownLines)
                                Container(
                                  decoration: BoxDecoration(
                                    color: switch (dl.op) {
                                      1 => insertAccent.withValues(
                                        alpha: isDark ? 0.16 : 0.12,
                                      ),
                                      -1 => deleteAccent.withValues(
                                        alpha: isDark ? 0.16 : 0.12,
                                      ),
                                      _ => Colors.transparent,
                                    },
                                    border: Border(
                                      left: BorderSide(
                                        color: switch (dl.op) {
                                          1 => insertAccent,
                                          -1 => deleteAccent,
                                          _ => Colors.transparent,
                                        },
                                        width: 2.5,
                                      ),
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 1.7,
                                  ),
                                  child: Text(
                                    '${(dl.newLine ?? dl.oldLine ?? 0).toString().padLeft(3)} '
                                    '${dl.op == 1 ? '+' : (dl.op == -1 ? '-' : ' ')} ${dl.text}',
                                    softWrap: false,
                                    style: GoogleFonts.jetBrainsMono(
                                      fontSize: 10.5,
                                      height: 1.38,
                                      color: switch (dl.op) {
                                        1 => insertFg,
                                        -1 => deleteFg,
                                        _ => widget.textColor.withValues(
                                          alpha: 0.68,
                                        ),
                                      },
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            );
          }(),
        ],
        if (hiddenHunks > 0 ||
            (_showAllLines && _hunks.length > 3) ||
            (!_showAllLines && _hunks.any((h) => h.lines.length > 16)))
          InkWell(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(12),
            ),
            onTap: () => setState(() => _showAllLines = !_showAllLines),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: widget.textColor.withValues(alpha: 0.03),
                border: Border(
                  top: BorderSide(
                    color: widget.textColor.withValues(alpha: 0.08),
                  ),
                ),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(12),
                ),
              ),
              child: Text(
                _showAllLines
                    ? AppLocalizations.of(context)!.roxumCollapse
                    : (hiddenHunks > 0
                          ? 'Показать ещё блоков: $hiddenHunks'
                          : 'Показать все строки'),
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF38BDF8),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _statPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        text,
        style: GoogleFonts.jetBrainsMono(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  List<({int op, String text})> _computeDiffLines(String before, String after) {
    final rust = QuantumCoreBridge.instance.lineDiffSync(
      original: before,
      current: after,
      compact: true,
      maxLines: 200,
      contextLines: 2,
    );
    if (rust != null && rust.ok) {
      return [
        for (final l in rust.lines) (op: l.op, text: l.text),
      ];
    }
    final hunks = DiffHunkService.computeHunks(before, after, contextLines: 2);
    final result = <({int op, String text})>[];
    for (var i = 0; i < hunks.length; i++) {
      if (i > 0) result.add((op: 0, text: '...'));
      for (final l in hunks[i].lines) {
        result.add((op: l.op, text: l.text));
      }
    }
    return result;
  }
}

class RoxumCodeBlockCard extends StatefulWidget {
  final String code;
  final String language;
  final bool isTerminalCommand;
  final VoidCallback? onInsertIntoEditor;
  final VoidCallback? onRunInTerminal;
  final Color? surfaceColor;
  final Color? textColor;

  const RoxumCodeBlockCard({
    super.key,
    required this.code,
    required this.language,
    this.isTerminalCommand = false,
    this.onInsertIntoEditor,
    this.onRunInTerminal,
    this.surfaceColor,
    this.textColor,
  });

  @override
  State<RoxumCodeBlockCard> createState() => _RoxumCodeBlockCardState();
}

class _RoxumCodeBlockCardState extends State<RoxumCodeBlockCard> {
  bool _copied = false;
  Timer? _copyTimer;

  @override
  void dispose() {
    _copyTimer?.cancel();
    super.dispose();
  }

  void _handleCopy() {
    Clipboard.setData(ClipboardData(text: widget.code));
    _copyTimer?.cancel();
    setState(() => _copied = true);
    _copyTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseBg =
        widget.surfaceColor ??
        (isDark ? const Color(0xFF0A0D14) : const Color(0xFFF1F5F9));
    final bg = widget.surfaceColor != null
        ? (isDark
              ? Color.lerp(baseBg, Colors.black, 0.12)!
              : Color.lerp(baseBg, Colors.black, 0.04)!)
        : baseBg;
    final fg =
        widget.textColor ??
        (isDark ? const Color(0xFFE2E8F0) : const Color(0xFF0F172A));
    final accent = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    final muted = fg.withValues(alpha: 0.65);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: fg.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: fg.withValues(alpha: 0.05),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(9),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.isTerminalCommand
                            ? LucideIcons.terminal
                            : LucideIcons.code,
                        size: 12,
                        color: accent,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          widget.language.isEmpty
                              ? (widget.isTerminalCommand ? 'terminal' : 'code')
                              : widget.language,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (widget.isTerminalCommand &&
                    widget.onRunInTerminal != null) ...[
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: widget.onRunInTerminal,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.terminal, size: 13, color: accent),
                          const SizedBox(width: 4),
                          Text(
                            AppLocalizations.of(context)!.terminal,
                            style: TextStyle(
                              fontSize: 11,
                              color: accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ] else if (!widget.isTerminalCommand &&
                    widget.onInsertIntoEditor != null) ...[
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: widget.onInsertIntoEditor,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.input_rounded,
                            size: 13,
                            color: Color(0xFF22C55E),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            AppLocalizations.of(context)!.insert,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF22C55E),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: _handleCopy,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _copied ? LucideIcons.check : Icons.copy,
                          size: 13,
                          color: _copied ? const Color(0xFF22C55E) : muted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _copied
                              ? AppLocalizations.of(context)!.roxumCopiedCheck
                              : AppLocalizations.of(context)!.copy,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: _copied
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: _copied ? const Color(0xFF22C55E) : muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(10),
            // Syntax highlighting via unified re_highlight engine (shared
            // with code_forge). Very large blocks fall back to plain text to
            // avoid reparse jank while streaming.
            child: widget.code.length > 12000
                ? SelectableText(
                    widget.code.trimRight(),
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 11.5,
                      height: 1.45,
                      color: fg,
                    ),
                  )
                : SelectionArea(
                    child: ReHighlightCodeView(
                      code: widget.code.trimRight(),
                      language: widget.language.trim().isEmpty
                          ? null
                          : widget.language.trim().toLowerCase(),
                      isDark: isDark,
                      textStyle: GoogleFonts.jetBrainsMono(
                        fontSize: 11.5,
                        height: 1.45,
                        color: fg,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// True when [toolName] is a real MCP server tool invocation (`mcp__<srv>__<fn>`).
bool isMcpServerCall(String toolName) => toolName.startsWith('mcp__');

/// Live phase progress extracted from long-running build / test commands.
class BuildPhaseProgress {
  const BuildPhaseProgress({
    required this.step,
    required this.total,
    required this.label,
  });

  final int step;
  final int total;
  final String label;
}

/// Detects the current phase of long-running Flutter/Gradle, Rust Cargo,
/// Node/Vite, or test commands from the command string and live stdout/stderr.
BuildPhaseProgress? detectBuildPhase(String command, String output) {
  final cmd = command.toLowerCase();
  final out = output.toLowerCase();

  final isFlutterBuild =
      cmd.contains('flutter build') ||
      cmd.contains('gradlew') ||
      cmd.contains('adb install');
  if (isFlutterBuild) {
    if (out.contains('adb install') ||
        out.contains('performing streamed install') ||
        out.contains('success')) {
      return const BuildPhaseProgress(step: 4, total: 4, label: 'Install APK');
    }
    if (out.contains('running gradle') ||
        out.contains('assembledebug') ||
        out.contains('assemblerelease') ||
        out.contains('built build/app/outputs')) {
      return const BuildPhaseProgress(step: 3, total: 4, label: 'Gradle');
    }
    if (out.contains('compile') ||
        out.contains('kernel') ||
        out.contains('checking sdk') ||
        out.contains('проверка sdk')) {
      return const BuildPhaseProgress(step: 2, total: 4, label: 'Compile');
    }
    return const BuildPhaseProgress(step: 1, total: 4, label: 'pub get / SDK');
  }

  if (cmd.contains('cargo build') ||
      cmd.contains('cargo test') ||
      cmd.contains('cargo ndk')) {
    if (out.contains('running unittests') || out.contains('test result:')) {
      return const BuildPhaseProgress(step: 3, total: 3, label: 'Tests');
    }
    if (out.contains('compiling ')) {
      return const BuildPhaseProgress(step: 2, total: 3, label: 'Compiling');
    }
    return const BuildPhaseProgress(step: 1, total: 3, label: 'Resolving');
  }

  if (cmd.contains('npm run build') ||
      cmd.contains('vite build') ||
      cmd.contains('npm install')) {
    if (out.contains('built in') || out.contains('dist/')) {
      return const BuildPhaseProgress(step: 3, total: 3, label: 'Bundle');
    }
    if (out.contains('transforming') || out.contains('building')) {
      return const BuildPhaseProgress(step: 2, total: 3, label: 'Build');
    }
    return const BuildPhaseProgress(step: 1, total: 3, label: 'Deps');
  }

  if (cmd.contains('flutter test') || cmd.contains('dart test') || cmd.contains('pytest')) {
    if (out.contains('all tests passed') || out.contains('passed')) {
      return const BuildPhaseProgress(step: 2, total: 2, label: 'Running tests');
    }
    return const BuildPhaseProgress(step: 1, total: 2, label: 'Loading tests');
  }

  return null;
}

/// True when [toolName] accesses the live internet (`webSearch` / `fetchWebPage` / `fetchLlmsDocs`).
bool isWebToolName(String toolName) =>
    toolName == 'webSearch' ||
    toolName == 'web_search' ||
    toolName == 'fetchWebPage' ||
    toolName == 'fetchLlmsDocs';

/// Splits an MCP tool name (`mcp__<server>__<tool>`) into human-readable parts.
({String serverRaw, String serverLabel, String toolName}) parseMcpToolCall(
  String rawName, {
  Map<String, String> serverNamesById = const {},
}) {
  final parts = rawName.split('__');
  final rawServer = parts.length > 1 ? parts[1] : 'mcp';
  final fn = parts.length > 2 ? parts.sublist(2).join('__') : rawName;
  final fromDb = serverNamesById[rawServer]?.trim();
  final label = (fromDb != null && fromDb.isNotEmpty)
      ? fromDb
      : switch (rawServer) {
          'preset_dart_flutter_mcp' => 'Dart/Flutter',
          'preset_context7' => 'Context7',
          'preset_gitmcp_flutter' => 'Flutter Docs',
          'preset_gitmcp_dart' => 'Dart Docs',
          'preset_gitmcp_packages' => 'Packages',
          'preset_gitmcp_riverpod' => 'Riverpod',
          'preset_github' => 'GitHub',
          'preset_filesystem' => 'Filesystem',
          'preset_fetch' => 'Fetch',
          _ => rawServer
              .replaceFirst(RegExp(r'^preset_'), '')
              .replaceAll('_', ' ')
              .trim(),
        };
  return (
    serverRaw: rawServer,
    serverLabel: label.isEmpty ? 'MCP' : label,
    toolName: fn,
  );
}

String _compactArgPreview(Map<String, dynamic> args) {
  if (args.isEmpty) return '';
  final pieces = <String>[];
  for (final entry in args.entries) {
    final val = entry.value;
    if (val == null) continue;
    final raw = val is String ? val.trim() : jsonEncode(val);
    if (raw.isEmpty || raw == '{}' || raw == '[]') continue;
    final clipped = raw.length > 56 ? '${raw.substring(0, 56)}…' : raw;
    pieces.add('${entry.key}: $clipped');
    if (pieces.length >= 2) break;
  }
  return pieces.join(' · ');
}

/// Always-visible rich card rendered directly in the chat dialog whenever the
/// agent invokes an MCP server tool so the user can immediately see which MCP
/// server was called, with what arguments, and inspect its live output.
class RoxumMcpCallCard extends StatefulWidget {
  final RoxumToolCallRecord record;
  final Map<String, String> serverNamesById;
  final Color surfaceColor;
  final Color textColor;

  const RoxumMcpCallCard({
    super.key,
    required this.record,
    this.serverNamesById = const {},
    required this.surfaceColor,
    required this.textColor,
  });

  @override
  State<RoxumMcpCallCard> createState() => _RoxumMcpCallCardState();
}

class _RoxumMcpCallCardState extends State<RoxumMcpCallCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final tc = widget.record;
    final parsed = parseMcpToolCall(
      tc.name,
      serverNamesById: widget.serverNamesById,
    );
    final failed = !tc.isRunning && !tc.success;
    const mcpColor = Color(0xFF8B5CF6);
    const okColor = Color(0xFF22C55E);
    final accent = failed ? Colors.redAccent : mcpColor;
    final text = widget.textColor;
    final muted = text.withValues(alpha: 0.65);
    final argPreview = _compactArgPreview(tc.arguments);
    final hasDetails = tc.output.trim().isNotEmpty || tc.arguments.isNotEmpty;

    final statusColor = tc.isRunning
        ? mcpColor
        : (failed ? Colors.redAccent : okColor);
    final statusLabel = tc.isRunning
        ? 'Запрос…'
        : (failed ? 'Ошибка' : 'Готово');

    return Padding(
      padding: const EdgeInsets.only(top: 3, bottom: 5),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: 0.11),
              widget.surfaceColor.withValues(alpha: 0.85),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accent.withValues(alpha: 0.34)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: hasDetails
                  ? () => setState(() => _expanded = !_expanded)
                  : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          alignment: Alignment.center,
                          child: tc.isRunning
                              ? SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.8,
                                    color: accent,
                                  ),
                                )
                              : Icon(
                                  failed
                                      ? LucideIcons.circle_alert
                                      : LucideIcons.plug,
                                  size: 13,
                                  color: accent,
                                ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5.5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            'MCP',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                              color: accent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: text.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            parsed.serverLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: text.withValues(alpha: 0.9),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            parsed.toolName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: text.withValues(alpha: 0.92),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!tc.isRunning)
                                Padding(
                                  padding: const EdgeInsets.only(right: 3),
                                  child: Icon(
                                    failed
                                        ? LucideIcons.circle_alert
                                        : LucideIcons.circle_check,
                                    size: 10,
                                    color: statusColor,
                                  ),
                                ),
                              Text(
                                statusLabel,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: statusColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (hasDetails) ...[
                          const SizedBox(width: 2),
                          AnimatedRotation(
                            turns: _expanded ? 0.25 : 0,
                            duration: const Duration(milliseconds: 180),
                            child: Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (argPreview.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.only(left: 32),
                        child: Text(
                          argPreview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 10.5,
                            color: muted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: (_expanded && hasDetails)
                  ? Container(
                      margin: const EdgeInsets.fromLTRB(10, 0, 10, 9),
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: widget.surfaceColor.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (tc.arguments.isNotEmpty) ...[
                            Text(
                              'Параметры запроса',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 3),
                            SelectableText(
                              const JsonEncoder.withIndent(
                                '  ',
                              ).convert(tc.arguments),
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 10.5,
                                height: 1.35,
                                color: text.withValues(alpha: 0.78),
                              ),
                            ),
                            if (tc.output.trim().isNotEmpty)
                              Divider(
                                height: 14,
                                color: text.withValues(alpha: 0.1),
                              ),
                          ],
                          if (tc.output.trim().isNotEmpty) ...[
                            Text(
                              'Ответ MCP · ${parsed.serverLabel}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: failed ? Colors.redAccent : okColor,
                              ),
                            ),
                            const SizedBox(height: 3),
                            SelectableText(
                              tc.output.length > 2400
                                  ? '${tc.output.substring(0, 2400)}\n… [обрезано ${tc.output.length - 2400} симв.]'
                                  : tc.output,
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 10.5,
                                height: 1.38,
                                color: failed
                                    ? Colors.redAccent
                                    : text.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

/// Always-visible rich card rendered directly in the chat dialog whenever the
/// agent accesses the live internet (`webSearch` or `fetchWebPage`), displaying
/// the query/URL, live fetching state, extracted source domain chips, and
/// expandable results.
class RoxumWebCallCard extends StatefulWidget {
  final RoxumToolCallRecord record;
  final Color surfaceColor;
  final Color textColor;

  const RoxumWebCallCard({
    super.key,
    required this.record,
    required this.surfaceColor,
    required this.textColor,
  });

  @override
  State<RoxumWebCallCard> createState() => _RoxumWebCallCardState();
}

class _RoxumWebCallCardState extends State<RoxumWebCallCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final tc = widget.record;
    final isFetch = tc.name == 'fetchWebPage';
    final failed = !tc.isRunning && !tc.success;
    const webColor = Color(0xFF0EA5E9);
    const fetchColor = Color(0xFF06B6D4);
    const okColor = Color(0xFF22C55E);
    final accent = failed ? Colors.redAccent : (isFetch ? fetchColor : webColor);
    final text = widget.textColor;
    final muted = text.withValues(alpha: 0.65);

    final query = tc.arguments['query']?.toString().trim() ?? '';
    final rawUrl = tc.arguments['url']?.toString().trim() ?? '';
    final parsedUri = Uri.tryParse(rawUrl);
    final fetchHost = (parsedUri != null && parsedUri.host.isNotEmpty)
        ? parsedUri.host.replaceFirst(RegExp(r'^www\.'), '')
        : rawUrl;
    final headline = isFetch
        ? (fetchHost.isNotEmpty ? fetchHost : 'Веб-страница')
        : (query.isNotEmpty ? '«$query»' : 'Поиск в интернете');

    final sourceUrls = tc.output.isNotEmpty
        ? WebAgentTools.extractSourceUrls(tc.output, max: 5)
        : (rawUrl.isNotEmpty ? [rawUrl] : const <String>[]);
    final sourceHosts = <String>[
      for (final u in sourceUrls)
        () {
          final uri = Uri.tryParse(u);
          final h = uri?.host ?? '';
          return h.startsWith('www.') ? h.substring(4) : h;
        }(),
    ].where((h) => h.isNotEmpty).toSet().toList();

    final hasOutput = tc.output.trim().isNotEmpty;
    final statusColor = tc.isRunning
        ? accent
        : (failed ? Colors.redAccent : okColor);
    final statusLabel = tc.isRunning
        ? (isFetch ? 'Загружаю…' : 'Ищу…')
        : (failed
              ? 'Ошибка'
              : (!isFetch && sourceHosts.isNotEmpty
                    ? '${sourceHosts.length} источн.'
                    : 'Готово'));

    return Padding(
      padding: const EdgeInsets.only(top: 3, bottom: 5),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: 0.11),
              widget.surfaceColor.withValues(alpha: 0.85),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accent.withValues(alpha: 0.34)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: hasOutput
                  ? () => setState(() => _expanded = !_expanded)
                  : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          alignment: Alignment.center,
                          child: tc.isRunning
                              ? SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.8,
                                    color: accent,
                                  ),
                                )
                              : Icon(
                                  failed
                                      ? LucideIcons.circle_alert
                                      : LucideIcons.globe,
                                  size: 13,
                                  color: accent,
                                ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5.5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            isFetch ? 'ВЕБ' : 'ИНТЕРНЕТ',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                              color: accent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            headline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: text.withValues(alpha: 0.92),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!tc.isRunning)
                                Padding(
                                  padding: const EdgeInsets.only(right: 3),
                                  child: Icon(
                                    failed
                                        ? LucideIcons.circle_alert
                                        : LucideIcons.circle_check,
                                    size: 10,
                                    color: statusColor,
                                  ),
                                ),
                              Text(
                                statusLabel,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: statusColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (hasOutput) ...[
                          const SizedBox(width: 2),
                          AnimatedRotation(
                            turns: _expanded ? 0.25 : 0,
                            duration: const Duration(milliseconds: 180),
                            child: Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (sourceHosts.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.only(left: 32),
                        child: Wrap(
                          spacing: 5,
                          runSpacing: 4,
                          children: [
                            for (final host in sourceHosts)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: accent.withValues(alpha: 0.22),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      LucideIcons.link,
                                      size: 9.5,
                                      color: accent,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      host,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w500,
                                        color: text.withValues(alpha: 0.8),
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
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: (_expanded && hasOutput)
                  ? Container(
                      margin: const EdgeInsets.fromLTRB(10, 0, 10, 9),
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: widget.surfaceColor.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.22),
                        ),
                      ),
                      child: SelectableText(
                        tc.output.length > 2600
                            ? '${tc.output.substring(0, 2600)}\n… [обрезано ${tc.output.length - 2600} симв.]'
                            : tc.output,
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 10.5,
                          height: 1.4,
                          color: failed
                              ? Colors.redAccent
                              : text.withValues(alpha: 0.85),
                        ),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

/// True when [toolName] emits a `[UI_PREVIEW_FILE:...]` screenshot/image card.
bool isUiPreviewToolName(String toolName) =>
    toolName == 'captureUiPreview' ||
    toolName == 'captureWebPreview' ||
    toolName == 'webInteract' ||
    toolName == 'webAuditAllScreens' ||
    toolName == 'captureDeviceScreen' ||
    toolName == 'installAndLaunchApk' ||
    toolName == 'tapElement' ||
    toolName == 'deviceRunFlow' ||
    toolName == 'pixelDiff' ||
    toolName == 'inspectImage';

/// Extracts the rendered PNG path from `[UI_PREVIEW_FILE:<path>]`.
String? extractUiPreviewPath(String output) {
  final match = RegExp(r'\[UI_PREVIEW_FILE:([^\]]+)\]').firstMatch(output);
  final path = match?.group(1)?.trim();
  return (path != null && path.isNotEmpty) ? path : null;
}

/// Rich inline UI Preview card showing the screenshot rendered by
/// `captureUiPreview` inside a sleek device frame with tap-to-zoom modal.
class RoxumUiPreviewCard extends StatefulWidget {
  final RoxumToolCallRecord record;
  final Color surfaceColor;
  final Color textColor;

  const RoxumUiPreviewCard({
    super.key,
    required this.record,
    required this.surfaceColor,
    required this.textColor,
  });

  @override
  State<RoxumUiPreviewCard> createState() => _RoxumUiPreviewCardState();
}

class _RoxumUiPreviewCardState extends State<RoxumUiPreviewCard> {
  bool _showLog = false;

  void _openFullScreen(BuildContext context, File file, String title) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.88),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(LucideIcons.eye, size: 16, color: Color(0xFFEC4899)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Flexible(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: InteractiveViewer(
                  minScale: 0.6,
                  maxScale: 4.0,
                  child: Image.file(file, fit: BoxFit.contain),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tc = widget.record;
    final failed = !tc.isRunning && !tc.success;
    const pink = Color(0xFFEC4899);
    const okColor = Color(0xFF22C55E);
    final accent = failed ? Colors.redAccent : pink;
    final text = widget.textColor;
    final muted = text.withValues(alpha: 0.62);

    final widgetName =
        (tc.arguments['name'] ??
                tc.arguments['filePath'] ??
                tc.arguments['path'] ??
                tc.arguments['url'] ??
                tc.arguments['widgetName'] ??
                tc.arguments['widgetExpression'])
            ?.toString()
            .trim() ??
        '';
    final badgeLabel = switch (tc.name) {
      'captureWebPreview' => 'WEB ПРЕВЬЮ',
      'webInteract' => 'WEB QA',
      'captureDeviceScreen' => 'ЭКРАН',
      'inspectImage' => 'КАРТИНКА',
      _ => 'UI ПРЕВЬЮ',
    };
    final defaultTitle = switch (tc.name) {
      'captureWebPreview' => 'Веб-превью',
      'webInteract' => 'Веб QA-превью',
      'captureDeviceScreen' => 'Скриншот устройства',
      'inspectImage' => 'Изображение',
      _ => 'UI Превью',
    };
    final title = widgetName.isNotEmpty ? widgetName : defaultTitle;
    final imagePath = extractUiPreviewPath(tc.output);
    File? imageFile;
    if (imagePath != null) {
      try {
        final f = File(imagePath);
        if (f.existsSync()) imageFile = f;
      } catch (_) {}
    }

    final statusColor = tc.isRunning
        ? accent
        : (failed ? Colors.redAccent : okColor);
    final statusLabel = tc.isRunning
        ? 'Рендерю…'
        : (failed ? 'Ошибка' : 'Готово');

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: 0.12),
              widget.surfaceColor.withValues(alpha: 0.92),
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.36)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: tc.output.trim().isNotEmpty
                  ? () => setState(() => _showLog = !_showLog)
                  : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: tc.isRunning
                          ? SizedBox(
                              width: 13,
                              height: 13,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.8,
                                color: accent,
                              ),
                            )
                          : Icon(
                              failed
                                  ? LucideIcons.circle_alert
                                  : LucideIcons.eye,
                              size: 14,
                              color: accent,
                            ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        badgeLabel,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                          color: accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: text.withValues(alpha: 0.92),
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
                        color: statusColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                    if (tc.output.trim().isNotEmpty) ...[
                      const SizedBox(width: 3),
                      AnimatedRotation(
                        turns: _showLog ? 0.25 : 0,
                        duration: const Duration(milliseconds: 160),
                        child: Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (imageFile != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
                child: Center(
                  child: GestureDetector(
                    onTap: () => _openFullScreen(context, imageFile!, title),
                    child: Stack(
                      children: [
                        Container(
                          constraints: const BoxConstraints(
                            maxHeight: 340,
                            maxWidth: 220,
                          ),
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.16),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: Image.file(
                              imageFile,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => Padding(
                                padding: const EdgeInsets.all(14),
                                child: Text(
                                  'Не удалось загрузить превью',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: muted,
                                      ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 10,
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.68),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.zoom_in_rounded,
                                  size: 12,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 3),
                                Text(
                                  'Открыть',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: () {
                final cleanOutput = tc.output
                    .replaceAll(
                      RegExp(r'^\[UI_PREVIEW_FILE:[^\]]+\]\r?\n?'),
                      '',
                    )
                    .trim();
                if (!_showLog || cleanOutput.isEmpty) {
                  return const SizedBox(width: double.infinity);
                }
                return Container(
                  margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: widget.surfaceColor.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.22),
                    ),
                  ),
                  child: SelectableText(
                    cleanOutput.length > 2000
                        ? '${cleanOutput.substring(0, 2000)}\n…'
                        : cleanOutput,
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 10.5,
                      height: 1.38,
                      color: failed
                          ? Colors.redAccent
                          : text.withValues(alpha: 0.82),
                    ),
                  ),
                );
              }(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sleek collapsible execution/architect plan card placed cleanly at the bottom
/// of an assistant turn. Automatically collapses to a compact bar once all steps
/// finish (tap anytime to expand/inspect) and renders an interactive
/// "Утвердить и выполнить план" CTA button when awaiting approval in Plan mode.
class RoxumCollapsiblePlanCard extends StatefulWidget {
  final List<RoxumPlanItem> items;
  final bool isGenerating;
  final bool showApproveButton;
  final VoidCallback? onApprove;
  final VoidCallback? onAdjust;
  final Color surfaceColor;
  final Color textColor;
  final Color accentColor;

  const RoxumCollapsiblePlanCard({
    super.key,
    required this.items,
    required this.isGenerating,
    this.showApproveButton = false,
    this.onApprove,
    this.onAdjust,
    required this.surfaceColor,
    required this.textColor,
    required this.accentColor,
  });

  @override
  State<RoxumCollapsiblePlanCard> createState() =>
      _RoxumCollapsiblePlanCardState();
}

class _RoxumCollapsiblePlanCardState extends State<RoxumCollapsiblePlanCard> {
  /// Null = automatic (expanded while running or awaiting approval, collapsed
  /// once completed); non-null = explicit user toggle.
  bool? _userExpanded;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    if (items.isEmpty) return const SizedBox.shrink();

    final completed = items.where((e) => e.status == 'completed').length;
    final blocked = items.where((e) => e.status == 'blocked').length;
    final total = items.length;
    final allDone = completed == total && total > 0;
    final progress = total == 0 ? 0.0 : completed / total;
    final activeStep = items
        .where((e) => e.status == 'in_progress')
        .firstOrNull;

    final autoExpanded =
        widget.isGenerating || widget.showApproveButton || !allDone;
    final expanded = _userExpanded ?? autoExpanded;

    const okGreen = Color(0xFF22C55E);
    const planAmber = Color(0xFFF59E0B);
    final isDark =
        ThemeData.estimateBrightnessForColor(widget.surfaceColor) ==
        Brightness.dark;
    final muted = widget.textColor.withValues(alpha: 0.58);
    final headerAccent = blocked > 0
        ? Colors.redAccent
        : (allDone
              ? okGreen
              : (widget.showApproveButton ? planAmber : widget.accentColor));

    final String headerTitle;
    if (widget.isGenerating && activeStep != null) {
      headerTitle = activeStep.step;
    } else if (allDone) {
      headerTitle = 'План выполнен · $completed из $total';
    } else if (widget.showApproveButton) {
      headerTitle = 'План архитектуры · $total шагов';
    } else {
      headerTitle = 'План выполнения · $completed/$total';
    }

    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            headerAccent.withValues(alpha: isDark ? 0.11 : 0.07),
            widget.surfaceColor,
          ],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: headerAccent.withValues(alpha: expanded ? 0.38 : 0.24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _userExpanded = !expanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(11, 9, 10, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: headerAccent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        alignment: Alignment.center,
                        child: widget.isGenerating && !allDone
                            ? SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.8,
                                  color: headerAccent,
                                ),
                              )
                            : Icon(
                                allDone
                                    ? LucideIcons.circle_check
                                    : (widget.showApproveButton
                                          ? LucideIcons.compass
                                          : Icons.checklist_rounded),
                                size: 13.5,
                                color: headerAccent,
                              ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          headerTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: widget.textColor.withValues(alpha: 0.92),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: headerAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$completed/$total',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: headerAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: expanded ? 0.25 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: widget.showApproveButton && completed == 0
                          ? 0.08
                          : progress,
                      minHeight: 3,
                      backgroundColor: widget.textColor.withValues(alpha: 0.08),
                      valueColor: AlwaysStoppedAnimation<Color>(headerAccent),
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 2, 12, 11),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(
                          height: 12,
                          color: widget.textColor.withValues(alpha: 0.08),
                        ),
                        for (var i = 0; i < items.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 1.5),
                                  child: Icon(
                                    switch (items[i].status) {
                                      'completed' => Icons.check_circle_rounded,
                                      'in_progress' =>
                                        Icons.radio_button_checked_rounded,
                                      'blocked' => Icons.error_outline_rounded,
                                      _ => Icons.radio_button_unchecked_rounded,
                                    },
                                    size: 14.5,
                                    color: switch (items[i].status) {
                                      'completed' => okGreen,
                                      'in_progress' => widget.accentColor,
                                      'blocked' => Colors.redAccent,
                                      _ => muted,
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${i + 1}. ${items[i].step}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          height: 1.35,
                                          fontWeight:
                                              items[i].status == 'in_progress'
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: items[i].status == 'completed'
                                              ? muted
                                              : widget.textColor.withValues(
                                                  alpha: 0.92,
                                                ),
                                          decoration:
                                              items[i].status == 'completed'
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                      ),
                                      if (items[i].note != null &&
                                          items[i].note!.trim().isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 2,
                                          ),
                                          child: Text(
                                            items[i].note!.trim(),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: muted,
                                              height: 1.28,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (widget.showApproveButton &&
                            widget.onApprove != null) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: widget.onApprove,
                                style: FilledButton.styleFrom(
                                  backgroundColor: okGreen,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 18,
                                ),
                                label: const Text(
                                  'Утвердить и выполнить',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (widget.onAdjust != null)
                                OutlinedButton.icon(
                                  onPressed: widget.onAdjust,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: widget.textColor
                                        .withValues(alpha: 0.9),
                                    side: BorderSide(
                                      color: widget.textColor.withValues(
                                        alpha: 0.24,
                                      ),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 15,
                                  ),
                                  label: const Text(
                                    'Скорректировать',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

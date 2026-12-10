import 'dart:async';
import 'dart:convert';
import 'package:diff_match_patch/diff_match_patch.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/utils/file_icon_helper.dart';
import 'package:quantum_ide/features/agent/data/web_agent_tools.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_agentic_tools.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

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
                    labelWidget
                        .animate(onPlay: (c) => c.repeat())
                        .shimmer(
                          duration: 1300.ms,
                          color: widget.textColor.withValues(alpha: 0.9),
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
      '${tc.id}:${tc.isRunning}',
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
        'Executed' => l10n.roxumVerbExecuted,
        _ => verbKey,
      };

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

    final String title;
    if (running && current != null) {
      final info = _desc(current);
      title = '${_localizedVerb(info.verb, l10n)} ${info.primaryTarget}'.trim();
    } else {
      final base = failed > 0
          ? l10n.roxumCompletedStepsFailed(total, failed)
          : l10n.roxumCompletedSteps(total);
      title = elapsed.inMilliseconds >= 300 ? '$base · ${_fmt(elapsed)}' : base;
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

  Widget _buildStepRow(RoxumToolCallRecord tc, AppLocalizations l10n) {
    final isExpanded = _expandedIds.contains(tc.id);
    final info = _desc(tc);
    final text = widget.textColor;
    final muted = text.withValues(alpha: 0.62);
    final failed = !tc.isRunning && !tc.success;
    final isCmd = tc.name == 'runCommand';
    final hasOutput = tc.output.isNotEmpty;
    final expandable = hasOutput || isCmd;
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
      String shown;
      if (out.length <= 1600) {
        shown = out;
      } else if (isCmd) {
        shown =
            '${l10n.roxumOutputTruncated}\n${out.substring(out.length - 1600)}';
      } else {
        shown = '${out.substring(0, 1600)}\n${l10n.roxumOutputTruncated}';
      }
      return Container(
        margin: const EdgeInsets.only(top: 4, bottom: 4, left: 6),
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: failed
              ? Colors.redAccent.withValues(alpha: 0.08)
              : (isCmd
                    ? Colors.black.withValues(alpha: 0.35)
                    : widget.surfaceColor.withValues(alpha: 0.8)),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: failed
                ? Colors.redAccent.withValues(alpha: 0.35)
                : text.withValues(alpha: 0.09),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isCmd)
              SelectableText(
                '\$ ${info.primaryTarget}',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 10.5,
                  height: 1.38,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF22C55E),
                ),
              ),
            if (hasOutput)
              SelectableText(
                shown,
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 10.5,
                  height: 1.38,
                  color: failed
                      ? Colors.redAccent
                      : text.withValues(alpha: 0.8),
                ),
              )
            else if (tc.isRunning)
              Text(
                l10n.roxumRunningEllipsis,
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 10.5,
                  color: text.withValues(alpha: 0.5),
                ),
              ),
          ],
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
                    } else {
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
      child: row
          .animate()
          .fadeIn(duration: 200.ms)
          .slideY(
            begin: 0.1,
            end: 0,
            duration: 200.ms,
            curve: Curves.easeOutCubic,
          ),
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
        return _StepDescriptor(
          verb: 'Checked diagnostics',
          primaryTarget: base.isNotEmpty ? base : 'workspace',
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
          verb: 'Executed',
          primaryTarget: base.isNotEmpty ? '${tc.name} · $base' : tc.name,
          icon: LucideIcons.sparkles,
          iconColor: const Color(0xFF38BDF8),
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

  const RoxumFileDiffCard({
    super.key,
    required this.edit,
    required this.isPending,
    required this.surfaceColor,
    required this.textColor,
    this.onOpenFile,
    this.onKeep,
    this.onUndo,
  });

  @override
  State<RoxumFileDiffCard> createState() => _RoxumFileDiffCardState();
}

class _RoxumFileDiffCardState extends State<RoxumFileDiffCard> {
  bool _showAllLines = false;
  bool _collapsed = false;
  late List<({int op, String text})> _diffLines;

  @override
  void initState() {
    super.initState();
    _diffLines = _computeDiffLines(
      widget.edit.originalContent,
      widget.edit.updatedContent,
    );
  }

  @override
  void didUpdateWidget(covariant RoxumFileDiffCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.edit.originalContent != widget.edit.originalContent ||
        oldWidget.edit.updatedContent != widget.edit.updatedContent) {
      _diffLines = _computeDiffLines(
        widget.edit.originalContent,
        widget.edit.updatedContent,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleLines = _showAllLines
        ? _diffLines
        : _diffLines.take(16).toList();
    final hiddenCount = _diffLines.length - visibleLines.length;

    final isDark =
        ThemeData.estimateBrightnessForColor(widget.surfaceColor) ==
        Brightness.dark;
    final insertFg = isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D);
    final deleteFg = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: widget.surfaceColor,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: widget.isPending
              ? const Color(0xFF38BDF8).withValues(alpha: 0.45)
              : widget.textColor.withValues(alpha: 0.14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          InkWell(
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(11),
              bottom: _collapsed ? const Radius.circular(11) : Radius.zero,
            ),
            onTap: () => setState(() => _collapsed = !_collapsed),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: widget.surfaceColor,
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(10),
                  bottom: _collapsed ? const Radius.circular(10) : Radius.zero,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _collapsed
                        ? Icons.chevron_right
                        : Icons.keyboard_arrow_down,
                    size: 16,
                    color: widget.textColor.withValues(alpha: 0.55),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    LucideIcons.file_diff,
                    size: 14,
                    color: Color(0xFF38BDF8),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: InkWell(
                      onTap: widget.onOpenFile,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          p.basename(widget.edit.filePath),
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF38BDF8),
                            decoration: widget.onOpenFile != null
                                ? TextDecoration.underline
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _statPill(
                    '+${widget.edit.addedLines}',
                    const Color(0xFF22C55E),
                  ),
                  const SizedBox(width: 4),
                  _statPill('-${widget.edit.removedLines}', Colors.redAccent),
                  if (widget.isPending) ...[
                    const SizedBox(width: 8),
                    Tooltip(
                      message: AppLocalizations.of(context)!.revertFile,
                      child: InkWell(
                        onTap: widget.onUndo,
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 32,
                          height: 32,
                          child: Center(
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: const Icon(
                                Icons.undo,
                                size: 16,
                                color: Colors.redAccent,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: AppLocalizations.of(context)!.acceptFile,
                      child: InkWell(
                        onTap: widget.onKeep,
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 32,
                          height: 32,
                          child: Center(
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF22C55E,
                                ).withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: const Icon(
                                Icons.check,
                                size: 16,
                                color: Color(0xFF22C55E),
                              ),
                            ),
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
            if (visibleLines.isEmpty)
              Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  widget.edit.existedBefore
                      ? AppLocalizations.of(context)!.roxumFileUpdatedNoDiff
                      : AppLocalizations.of(context)!.roxumNewFileCreated,
                  style: TextStyle(
                    fontSize: 11,
                    color: widget.textColor.withValues(alpha: 0.6),
                  ),
                ),
              )
            else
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
                                DIFF_INSERT => const Color(
                                  0xFF22C55E,
                                ).withValues(alpha: 0.14),
                                DIFF_DELETE => Colors.redAccent.withValues(
                                  alpha: 0.14,
                                ),
                                _ => Colors.transparent,
                              };
                              final prefix = switch (dl.op) {
                                DIFF_INSERT => '+',
                                DIFF_DELETE => '-',
                                _ => ' ',
                              };
                              final fg = switch (dl.op) {
                                DIFF_INSERT => insertFg,
                                DIFF_DELETE => deleteFg,
                                _ => widget.textColor.withValues(alpha: 0.72),
                              };
                              return Container(
                                color: bg,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 1.5,
                                ),
                                child: Text(
                                  '$prefix ${dl.text}',
                                  softWrap: false,
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 10.5,
                                    height: 1.35,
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
            if (hiddenCount > 0 || (_showAllLines && _diffLines.length > 16))
              InkWell(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(11),
                ),
                onTap: () => setState(() => _showAllLines = !_showAllLines),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: widget.textColor.withValues(alpha: 0.08),
                      ),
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
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 200.ms);
  }

  Widget _statPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(4),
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
    final dmp = DiffMatchPatch();
    final diffs = dmp.diff(before, after);
    dmp.diffCleanupSemantic(diffs);

    final result = <({int op, String text})>[];
    for (final d in diffs) {
      final lines = d.text.split('\n');
      for (int i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (i == lines.length - 1 && line.isEmpty) continue;
        if (d.operation == DIFF_EQUAL && lines.length > 4) {
          if (i == 0 || i == lines.length - 2) {
            result.add((op: DIFF_EQUAL, text: line));
          } else if (i == 1) {
            result.add((op: DIFF_EQUAL, text: '...'));
          }
          continue;
        }
        result.add((op: d.operation, text: line));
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
            child: SelectableText(
              widget.code.trimRight(),
              style: GoogleFonts.jetBrainsMono(
                fontSize: 11.5,
                height: 1.45,
                color: fg,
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

/// True when [toolName] accesses the live internet (`webSearch` / `fetchWebPage`).
bool isWebToolName(String toolName) =>
    toolName == 'webSearch' ||
    toolName == 'web_search' ||
    toolName == 'fetchWebPage';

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
    ).animate().fadeIn(duration: 200.ms).slideY(
      begin: 0.08,
      end: 0,
      duration: 200.ms,
      curve: Curves.easeOutCubic,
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
    ).animate().fadeIn(duration: 200.ms).slideY(
      begin: 0.08,
      end: 0,
      duration: 200.ms,
      curve: Curves.easeOutCubic,
    );
  }
}

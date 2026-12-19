import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:quantum_ide/core/services/github_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';

Future<void> showRepoPullRequestsSheet(
  BuildContext context, {
  required String owner,
  required String repo,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: const Color(0xFF0D1117),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) => _RepoPrSheet(owner: owner, repo: repo),
  );
}

class _RepoPrSheet extends ConsumerStatefulWidget {
  const _RepoPrSheet({required this.owner, required this.repo});

  final String owner;
  final String repo;

  @override
  ConsumerState<_RepoPrSheet> createState() => _RepoPrSheetState();
}

class _RepoPrSheetState extends ConsumerState<_RepoPrSheet>
    with SingleTickerProviderStateMixin {
  final _gh = GitHubService();
  late final TabController _tabCtrl;

  List<Map<String, dynamic>> _prs = [];
  List<Map<String, dynamic>> _issues = [];
  bool _loading = true;
  String _stateFilter = 'open';

  Map<String, dynamic>? _selectedPr;
  List<Map<String, dynamic>> _prFiles = [];
  bool _loadingFiles = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final prs = await _gh.listPullRequests(widget.owner, widget.repo, state: _stateFilter);
    final issues = await _gh.listIssues(widget.owner, widget.repo, state: _stateFilter);
    if (mounted) {
      setState(() {
        _prs = prs;
        _issues = issues;
        _loading = false;
      });
    }
  }

  Future<void> _openPr(Map<String, dynamic> pr) async {
    final number = (pr['number'] as num?)?.toInt() ?? 0;
    setState(() {
      _selectedPr = pr;
      _prFiles = [];
      _loadingFiles = true;
    });
    final files = await _gh.getPullRequestFiles(widget.owner, widget.repo, number);
    if (mounted) {
      setState(() {
        _prFiles = files;
        _loadingFiles = false;
      });
    }
  }

  void _sendPrToAiReview(Map<String, dynamic> pr) {
    final num = pr['number'];
    final title = pr['title'] ?? '';
    final body = (pr['body'] ?? '').toString();
    final buf = StringBuffer()
      ..writeln('Сделай подробное code review Pull Request #$num в ${widget.owner}/${widget.repo}:')
      ..writeln('Заголовок: $title')
      ..writeln(body.isEmpty ? '' : 'Описание:\n$body\n')
      ..writeln('Изменённые файлы (${_prFiles.length}):');
    var budget = 12000;
    for (final f in _prFiles) {
      final patch = (f['patch'] ?? '').toString();
      final header = '\n--- ${f['filename']} (+${f['additions']}/-${f['deletions']}) ---\n';
      if (budget <= 0) break;
      final take = patch.length > budget ? '${patch.substring(0, budget)}\n...(truncated)' : patch;
      buf.write(header);
      buf.writeln(take);
      budget -= take.length;
    }
    ref.read(roxumChatProvider.notifier).sendPrompt(buf.toString());
    ref.read(rightAiPanelOpenProvider.notifier).state = true;
    Navigator.pop(context);
    context.go('/editor');
  }

  Future<void> _promptComment(int number) async {
    final ctrl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        title: Text('Комментарий #$number', style: const TextStyle(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'Ваш комментарий...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Отправить')),
        ],
      ),
    );
    ctrl.dispose();
    if (text == null || text.isEmpty) return;
    final ok = await _gh.commentOnIssueOrPr(widget.owner, widget.repo, number, text);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? 'Комментарий отправлен' : 'Ошибка отправки')),
      );
    }
  }

  Future<void> _mergePr(Map<String, dynamic> pr) async {
    final number = (pr['number'] as num?)?.toInt() ?? 0;
    final res = await _gh.mergePullRequest(widget.owner, widget.repo, number);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.ok ? 'PR #$number успешно смёржен!' : 'Ошибка merge: ${res.message}'),
        backgroundColor: res.ok ? const Color(0xFF238636) : Colors.redAccent,
      ),
    );
    if (res.ok) {
      setState(() => _selectedPr = null);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.86,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 4),
            child: Row(
              children: [
                if (_selectedPr != null)
                  IconButton(
                    icon: const Icon(LucideIcons.arrow_left, size: 18, color: Colors.white70),
                    onPressed: () => setState(() => _selectedPr = null),
                  ),
                const Icon(LucideIcons.git_pull_request, size: 16, color: Color(0xFF34D399)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _selectedPr != null
                        ? 'PR #${_selectedPr!['number']}'
                        : '${widget.owner}/${widget.repo}',
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(fontSize: 14.5, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
                ChoiceChip(
                  label: Text(_stateFilter == 'open' ? 'Open' : 'Closed', style: const TextStyle(fontSize: 10.5)),
                  selected: _stateFilter == 'open',
                  onSelected: (_) {
                    setState(() => _stateFilter = _stateFilter == 'open' ? 'closed' : 'open');
                    _load();
                  },
                ),
                IconButton(
                  icon: const Icon(LucideIcons.x, size: 18, color: Colors.white70),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          if (_selectedPr == null)
            TabBar(
              controller: _tabCtrl,
              indicatorColor: const Color(0xFF34D399),
              labelColor: const Color(0xFF34D399),
              unselectedLabelColor: Colors.white54,
              tabs: [
                Tab(text: 'Pull Requests (${_prs.length})'),
                Tab(text: 'Issues (${_issues.length})'),
              ],
            ),
          Expanded(
            child: _selectedPr != null
                ? _buildPrDetail(_selectedPr!)
                : (_loading
                    ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
                    : TabBarView(
                        controller: _tabCtrl,
                        children: [
                          _buildPrList(),
                          _buildIssuesList(),
                        ],
                      )),
          ),
        ],
      ),
    );
  }

  Widget _buildPrList() {
    if (_prs.isEmpty) {
      return const Center(child: Text('Нет Pull Requests', style: TextStyle(color: Colors.white38)));
    }
    return ListView.separated(
      itemCount: _prs.length,
      separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
      itemBuilder: (ctx, i) {
        final pr = _prs[i];
        return ListTile(
          leading: const Icon(LucideIcons.git_pull_request, color: Color(0xFF34D399), size: 18),
          title: Text(
            '#${pr['number']} ${pr['title']}',
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
          ),
          subtitle: Text(
            '${pr['user']?['login'] ?? ''} · ${pr['head']?['ref'] ?? ''} -> ${pr['base']?['ref'] ?? ''}',
            style: GoogleFonts.inter(fontSize: 11, color: Colors.white54),
          ),
          trailing: const Icon(LucideIcons.chevron_right, color: Colors.white24, size: 16),
          onTap: () => _openPr(pr),
        );
      },
    );
  }

  Widget _buildIssuesList() {
    if (_issues.isEmpty) {
      return const Center(child: Text('Нет Issues', style: TextStyle(color: Colors.white38)));
    }
    return ListView.separated(
      itemCount: _issues.length,
      separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
      itemBuilder: (ctx, i) {
        final issue = _issues[i];
        final number = (issue['number'] as num?)?.toInt() ?? 0;
        return ListTile(
          leading: const Icon(LucideIcons.circle_alert, color: Colors.amberAccent, size: 18),
          title: Text(
            '#$number ${issue['title']}',
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
          ),
          subtitle: Text(
            issue['body']?.toString() ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(fontSize: 11, color: Colors.white54),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Комментарий',
                icon: const Icon(LucideIcons.message_square, size: 16, color: Colors.white60),
                onPressed: () => _promptComment(number),
              ),
              IconButton(
                tooltip: 'Отдать ИИ-агенту',
                icon: const Icon(LucideIcons.sparkles, size: 16, color: Colors.cyanAccent),
                onPressed: () {
                  ref.read(roxumChatProvider.notifier).sendPrompt(
                        'Разбери и реши GitHub Issue #$number (${widget.owner}/${widget.repo}):\n'
                        'Заголовок: ${issue['title']}\n\n${issue['body'] ?? ''}',
                      );
                  ref.read(rightAiPanelOpenProvider.notifier).state = true;
                  Navigator.pop(context);
                  context.go('/editor');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPrDetail(Map<String, dynamic> pr) {
    final number = (pr['number'] as num?)?.toInt() ?? 0;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text(
          pr['title']?.toString() ?? '',
          style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
        ),
        if ((pr['body']?.toString() ?? '').isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(pr['body'].toString(), style: GoogleFonts.inter(fontSize: 12, color: Colors.white70)),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: _loadingFiles ? null : () => _sendPrToAiReview(pr),
              icon: const Icon(LucideIcons.sparkles, size: 14),
              label: const Text('ИИ-ревью PR'),
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF38BDF8), foregroundColor: Colors.black),
            ),
            OutlinedButton.icon(
              onPressed: () => _promptComment(number),
              icon: const Icon(LucideIcons.message_square, size: 14),
              label: const Text('Коммент'),
            ),
            if (pr['state'] == 'open')
              FilledButton.icon(
                onPressed: () => _mergePr(pr),
                icon: const Icon(LucideIcons.check, size: 14),
                label: const Text('Merge (Squash)'),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF238636)),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (_loadingFiles)
          const Center(child: CircularProgressIndicator())
        else
          for (final f in _prFiles) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF161B22),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            f['filename']?.toString() ?? '',
                            style: GoogleFonts.jetBrainsMono(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text('+${f['additions']} ', style: const TextStyle(fontSize: 10.5, color: Color(0xFF34D399))),
                        Text('-${f['deletions']}', style: const TextStyle(fontSize: 10.5, color: Colors.redAccent)),
                      ],
                    ),
                  ),
                  if ((f['patch']?.toString() ?? '').isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      color: const Color(0xFF0A0D14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final line in f['patch'].toString().split('\n').take(120))
                            Text(
                              line,
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 9.8,
                                color: line.startsWith('+')
                                    ? const Color(0xFF34D399)
                                    : (line.startsWith('-')
                                          ? Colors.redAccent.shade100
                                          : (line.startsWith('@@') ? Colors.cyanAccent : Colors.white60)),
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
    );
  }
}

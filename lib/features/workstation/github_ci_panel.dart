import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/services/secure_storage_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';

class GitHubCiPanel extends ConsumerStatefulWidget {
  const GitHubCiPanel({super.key});

  @override
  ConsumerState<GitHubCiPanel> createState() => _GitHubCiPanelState();
}

class _GitHubCiPanelState extends ConsumerState<GitHubCiPanel> {
  final _repoCtrl = TextEditingController();
  final _dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.github.com',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Accept': 'application/vnd.github+json'},
    ),
  );

  String? _token;
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _runs = const [];
  int? _busyRunId;

  @override
  void initState() {
    super.initState();
    _initAndLoad();
  }

  @override
  void dispose() {
    _repoCtrl.dispose();
    super.dispose();
  }

  Future<void> _initAndLoad() async {
    _token = (await SecureStorageService().retrieve('github_token'))?.trim();
    final ws = ref.read(workspaceProvider).currentPath ?? '';
    final detected = _detectOriginRepo(ws);
    if (detected != null && _repoCtrl.text.trim().isEmpty) {
      _repoCtrl.text = detected;
    }
    if (_repoCtrl.text.trim().isNotEmpty) {
      await _loadRuns();
    } else if (mounted) {
      setState(() {});
    }
  }

  static String? _detectOriginRepo(String workspace) {
    if (workspace.isEmpty) return null;
    try {
      final cfg = File(p.join(workspace, '.git', 'config'));
      if (!cfg.existsSync()) return null;
      final text = cfg.readAsStringSync();
      final m = RegExp(
        r'github\.com[:/]([A-Za-z0-9_.\-]+/[A-Za-z0-9_.\-]+?)(?:\.git)?\s*$',
        multiLine: true,
      ).firstMatch(text);
      return m?.group(1);
    } catch (_) {
      return null;
    }
  }

  Options _authOptions() => Options(
    headers: {
      if (_token != null && _token!.isNotEmpty)
        'Authorization': 'Bearer $_token',
    },
  );

  Future<void> _loadRuns() async {
    final slug = _repoCtrl.text.trim();
    if (!slug.contains('/')) {
      setState(() => _error = 'Укажите репозиторий в формате owner/repo');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final resp = await _dio.get<dynamic>(
        '/repos/$slug/actions/runs',
        queryParameters: {'per_page': 20},
        options: _authOptions(),
      );
      final data = resp.data;
      final raw = data is Map ? data['workflow_runs'] : null;
      final runs = raw is List
          ? raw
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() => _runs = runs);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Не удалось загрузить сборки: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<String> _fetchFailureLog(int runId) async {
    final slug = _repoCtrl.text.trim();
    final jobsResp = await _dio.get<dynamic>(
      '/repos/$slug/actions/runs/$runId/jobs',
      options: _authOptions(),
    );
    final jobsRaw = jobsResp.data is Map ? jobsResp.data['jobs'] : null;
    if (jobsRaw is! List) return 'Не удалось получить список шагов.';
    final failedJobs = jobsRaw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((j) => j['conclusion'] == 'failure')
        .toList();
    if (failedJobs.isEmpty) return 'Упавших job не найдено.';
    final job = failedJobs.first;
    final jobId = job['id'];
    final logResp = await _dio.get<String>(
      '/repos/$slug/actions/jobs/$jobId/logs',
      options: Options(
        responseType: ResponseType.plain,
        headers: {
          if (_token != null && _token!.isNotEmpty)
            'Authorization': 'Bearer $_token',
        },
      ),
    );
    final full = logResp.data ?? '';
    final lines = const LineSplitter().convert(full);
    final filtered = lines
        .where(
          (l) => RegExp(
            r'error|failed|exception|undefined|not found|exit code',
            caseSensitive: false,
          ).hasMatch(l),
        )
        .toList();
    final tail = filtered.isNotEmpty
        ? filtered.reversed.take(45).toList().reversed.join('\n')
        : lines.reversed.take(60).toList().reversed.join('\n');
    return 'Job: ${job['name']}\n\n$tail';
  }

  Future<void> _showLogSheet(Map<String, dynamic> run) async {
    final runId = (run['id'] as num?)?.toInt();
    if (runId == null) return;
    setState(() => _busyRunId = runId);
    try {
      final logText = await _fetchFailureLog(runId);
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          builder: (_, scrollCtrl) => Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${run['name']} #${run['run_number']}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _sendToAgent(run, logText);
                      },
                      icon: const Icon(LucideIcons.sparkles, size: 14),
                      label: const Text('Починить ИИ'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollCtrl,
                    child: SelectableText(
                      logText,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка загрузки логов: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyRunId = null);
    }
  }

  Future<void> _rerun(int runId) async {
    final slug = _repoCtrl.text.trim();
    setState(() => _busyRunId = runId);
    try {
      await _dio.post<dynamic>(
        '/repos/$slug/actions/runs/$runId/rerun',
        options: _authOptions(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Перезапуск сборки отправлен')),
      );
      await _loadRuns();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось перезапустить: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyRunId = null);
    }
  }

  void _sendToAgent(Map<String, dynamic> run, String logText) {
    final clipped = logText.length > 5000
        ? logText.substring(logText.length - 5000)
        : logText;
    ref.read(roxumChatProvider.notifier).sendPrompt(
      'Почини ошибку GitHub Actions в `${run['name']}` '
      '(#${run['run_number']}, ветка `${run['head_branch']}`):\n\n'
      '```\n$clipped\n```',
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Лог отправлен агенту в чат')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('GitHub Actions / CI'),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: _loading ? null : _loadRuns,
            icon: const Icon(LucideIcons.refresh_cw, size: 18),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _repoCtrl,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: 'Репозиторий (owner/repo)',
                      prefixIcon: const Icon(LucideIcons.globe, size: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onSubmitted: (_) => _loadRuns(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _loading ? null : _loadRuns,
                  child: const Text('Загрузить'),
                ),
              ],
            ),
          ),
          if (_token == null || _token!.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Text(
                'GitHub-токен не задан — доступны только публичные репозитории (добавьте токен в разделе GitHub).',
                style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                _error!,
                style: const TextStyle(color: Colors.redAccent, fontSize: 12.5),
              ),
            ),
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: _runs.isEmpty && !_loading
                ? const Center(
                    child: Text('Нет запусков workflow или не указан репозиторий.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
                    itemCount: _runs.length,
                    itemBuilder: (_, idx) {
                      final run = _runs[idx];
                      final runId = (run['id'] as num?)?.toInt() ?? 0;
                      final status = run['status']?.toString() ?? '';
                      final conc = run['conclusion']?.toString() ?? '';
                      final isOk = conc == 'success';
                      final isFail = conc == 'failure';
                      final isRunning = status == 'in_progress' || status == 'queued';
                      final color = isOk
                          ? const Color(0xFF22C55E)
                          : (isFail
                                ? Colors.redAccent
                                : (isRunning
                                      ? const Color(0xFFF59E0B)
                                      : scheme.onSurfaceVariant));
                      final icon = isOk
                          ? LucideIcons.circle_check
                          : (isFail
                                ? LucideIcons.shield_alert
                                : (isRunning
                                      ? LucideIcons.zap
                                      : LucideIcons.x));
                      final sha = (run['head_sha']?.toString() ?? '');
                      final shortSha = sha.length > 7 ? sha.substring(0, 7) : sha;
                      final busy = _busyRunId == runId;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(icon, size: 17, color: color),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${run['name']} #${run['run_number']}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    conc.isNotEmpty ? conc : status,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: color,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${run['head_branch']} · $shortSha · ${run['display_title'] ?? ''}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                children: [
                                  if (isFail)
                                    OutlinedButton.icon(
                                      onPressed: busy
                                          ? null
                                          : () => _showLogSheet(run),
                                      icon: const Icon(
                                        LucideIcons.terminal,
                                        size: 13.5,
                                      ),
                                      label: const Text('Лог / Починить ИИ'),
                                    ),
                                  TextButton.icon(
                                    onPressed: busy ? null : () => _rerun(runId),
                                    icon: const Icon(
                                      LucideIcons.refresh_cw,
                                      size: 13.5,
                                    ),
                                    label: const Text('Перезапустить'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

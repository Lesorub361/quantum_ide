import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

import 'package:quantum_ide/core/services/github_service.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/services/secure_storage_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/utils/share_utils.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_pro_suite_tools.dart';

class ReleaseStudioPage extends ConsumerStatefulWidget {
  const ReleaseStudioPage({super.key});

  @override
  ConsumerState<ReleaseStudioPage> createState() => _ReleaseStudioPageState();
}

class _ReleaseStudioPageState extends ConsumerState<ReleaseStudioPage>
    with SingleTickerProviderStateMixin {
  static const _vaultKey = 'workstation_keystore_vault_v1';

  late final TabController _tabCtrl;

  // Keystore Vault
  final _ksPathCtrl = TextEditingController(text: 'release.jks');
  final _aliasCtrl = TextEditingController(text: 'release');
  final _storePassCtrl = TextEditingController();
  final _keyPassCtrl = TextEditingController();
  final _cnCtrl = TextEditingController(text: 'Quantum Developer');
  final _orgCtrl = TextEditingController(text: 'QuantumIDE');
  final _countryCtrl = TextEditingController(text: 'RU');
  bool _busyKeystore = false;
  String? _apkReport;
  String? _selectedApkPath;
  List<String> _workspaceApks = [];

  // Deploy
  final _tagCtrl = TextEditingController(text: 'v1.0.0');
  final _distDirCtrl = TextEditingController(text: 'dist');
  final _projectSlugCtrl = TextEditingController();
  String _deployLog = '';
  bool _deploying = false;

  // GitHub Actions
  final _repoCtrl = TextEditingController();
  List<Map<String, dynamic>> _runs = [];
  List<Map<String, dynamic>> _releases = [];
  bool _loadingCi = false;
  String? _ciError;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initData();
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _ksPathCtrl.dispose();
    _aliasCtrl.dispose();
    _storePassCtrl.dispose();
    _keyPassCtrl.dispose();
    _cnCtrl.dispose();
    _orgCtrl.dispose();
    _countryCtrl.dispose();
    _tagCtrl.dispose();
    _distDirCtrl.dispose();
    _projectSlugCtrl.dispose();
    _repoCtrl.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    try {
      final raw = await SecureStorageService().retrieve(_vaultKey);
      if (raw != null && raw.isNotEmpty) {
        final m = jsonDecode(raw);
        if (m is Map) {
          _ksPathCtrl.text = m['path']?.toString() ?? _ksPathCtrl.text;
          _aliasCtrl.text = m['alias']?.toString() ?? _aliasCtrl.text;
          _storePassCtrl.text = m['storePass']?.toString() ?? '';
          _keyPassCtrl.text = m['keyPass']?.toString() ?? '';
        }
      }
    } catch (_) {}

    final ws = ref.read(workspaceProvider).currentPath;
    if (ws != null && ws.isNotEmpty) {
      _projectSlugCtrl.text = p.basename(ws).toLowerCase().replaceAll(RegExp(r'[^a-z0-9\-]'), '-');
      await _scanApks(ws);
      await _detectGitHubRepo(ws);
    }
    if (mounted) setState(() {});
  }

  Future<void> _scanApks(String ws) async {
    if (kIsWeb) return;
    final found = <String>[];
    try {
      await for (final entity in Directory(ws).list(recursive: true, followLinks: false)) {
        if (entity is File && entity.path.toLowerCase().endsWith('.apk')) {
          found.add(entity.path);
          if (found.length >= 20) break;
        }
      }
    } catch (_) {}
    if (mounted) {
      setState(() {
        _workspaceApks = found;
        _selectedApkPath ??= found.isNotEmpty ? found.first : null;
      });
    }
  }

  Future<void> _detectGitHubRepo(String ws) async {
    if (kIsWeb) return;
    try {
      final cfgFile = File(p.join(ws, '.git', 'config'));
      if (!await cfgFile.exists()) return;
      final content = await cfgFile.readAsString();
      final match = RegExp(r'url\s*=\s*(.+)').firstMatch(content);
      if (match != null) {
        final parsed = RoxumProSuite.parseGitHubRepoFromRemote(match.group(1)!.trim());
        if (parsed != null) {
          _repoCtrl.text = '${parsed.owner}/${parsed.repo}';
        }
      }
    } catch (_) {}
  }

  Future<void> _saveVault() async {
    await SecureStorageService().store(
      _vaultKey,
      jsonEncode({
        'path': _ksPathCtrl.text.trim(),
        'alias': _aliasCtrl.text.trim(),
        'storePass': _storePassCtrl.text,
        'keyPass': _keyPassCtrl.text,
      }),
    );
  }

  String _resolveKeystorePath() {
    final raw = _ksPathCtrl.text.trim();
    if (p.isAbsolute(raw)) return raw;
    final ws = ref.read(workspaceProvider).currentPath ?? '';
    return ws.isNotEmpty ? p.join(ws, raw) : raw;
  }

  Future<void> _generateKeystore() async {
    if (kIsWeb) return;
    final ws = ref.read(workspaceProvider).currentPath;
    if (ws == null || ws.isEmpty) {
      _toast('Откройте проект в редакторе.');
      return;
    }
    final storePass = _storePassCtrl.text;
    final keyPass = _keyPassCtrl.text.isEmpty ? storePass : _keyPassCtrl.text;
    final alias = _aliasCtrl.text.trim();
    if (storePass.length < 6 || alias.isEmpty) {
      _toast('Пароль минимум 6 символов и обязателен alias.');
      return;
    }
    setState(() => _busyKeystore = true);
    try {
      final ksPath = _resolveKeystorePath();
      final dname = 'CN=${_cnCtrl.text.trim()}, O=${_orgCtrl.text.trim()}, C=${_countryCtrl.text.trim()}';
      final cmd =
          'keytool -genkeypair -v -keystore "$ksPath" -alias "$alias" '
          '-keyalg RSA -keysize 2048 -validity 10000 '
          '-storepass "$storePass" -keypass "$keyPass" -dname "$dname"';
      final res = await ref.read(runtimeServiceProvider).runCommandDetailed(
            cmd,
            workingDirectory: ws,
            timeout: const Duration(seconds: 60),
          );
      await _saveVault();
      if (!mounted) return;
      _toast(
        res.exitCode == 0
            ? 'Keystore создан: $ksPath'
            : 'Ошибка keytool: ${res.combined.trim()}',
        isError: res.exitCode != 0,
      );
    } finally {
      if (mounted) setState(() => _busyKeystore = false);
    }
  }

  Future<void> _writeKeyProperties() async {
    if (kIsWeb) return;
    final ws = ref.read(workspaceProvider).currentPath;
    if (ws == null || ws.isEmpty) {
      _toast('Откройте проект.');
      return;
    }
    final androidDir = Directory(p.join(ws, 'android'));
    await androidDir.create(recursive: true);
    final ksPath = _resolveKeystorePath();
    final keyProps = File(p.join(androidDir.path, 'key.properties'));
    await keyProps.writeAsString(
      'storePassword=${_storePassCtrl.text}\n'
      'keyPassword=${_keyPassCtrl.text.isEmpty ? _storePassCtrl.text : _keyPassCtrl.text}\n'
      'keyAlias=${_aliasCtrl.text.trim()}\n'
      'storeFile=$ksPath\n',
    );
    final gi = File(p.join(ws, '.gitignore'));
    var giText = await gi.exists() ? await gi.readAsString() : '';
    for (final line in const ['key.properties', '*.jks', '*.keystore']) {
      if (!giText.contains(line)) giText += '\n$line';
    }
    await gi.writeAsString('${giText.trim()}\n');
    await _saveVault();
    _toast('Записан android/key.properties и защищён .gitignore');
  }

  Future<void> _copyKeystoreBase64() async {
    if (kIsWeb) return;
    final ksPath = _resolveKeystorePath();
    final file = File(ksPath);
    if (!await file.exists()) {
      _toast('Файл keystore не найден: $ksPath', isError: true);
      return;
    }
    final b64 = base64Encode(await file.readAsBytes());
    await Clipboard.setData(ClipboardData(text: b64));
    _toast('KEYSTORE_BASE64 скопирован (${b64.length} симв.)');
  }

  Future<void> _inspectApk([String? path]) async {
    final target = path ?? _selectedApkPath;
    if (target == null || target.isEmpty) return;
    setState(() => _apkReport = 'Анализ APK через Rust AXML...');
    final report = await RoxumProSuite.inspectApkFile(target);
    if (mounted) {
      setState(() {
        _selectedApkPath = target;
        _apkReport = report;
      });
    }
  }

  Future<void> _runDeployCmd(String title, String cmd) async {
    final ws = ref.read(workspaceProvider).currentPath;
    if (ws == null || ws.isEmpty) {
      _toast('Откройте проект.');
      return;
    }
    setState(() {
      _deploying = true;
      _deployLog = '>>> $title\n\$ $cmd\n';
    });
    final res = await ref.read(runtimeServiceProvider).runCommandDetailed(
          cmd,
          workingDirectory: ws,
          timeout: const Duration(minutes: 4),
        );
    if (!mounted) return;
    setState(() {
      _deploying = false;
      _deployLog += '\n${res.combined}\n[exit ${res.exitCode}]';
    });
  }

  Future<void> _loadCiData() async {
    final raw = _repoCtrl.text.trim();
    if (!raw.contains('/')) {
      setState(() => _ciError = 'Укажите репозиторий в формате owner/repo');
      return;
    }
    final parts = raw.split('/');
    final owner = parts[0].trim();
    final repo = parts[1].trim();
    setState(() {
      _loadingCi = true;
      _ciError = null;
    });
    final gh = GitHubService();
    await gh.init();
    final runs = await gh.listWorkflowRuns(owner, repo, perPage: 15);
    final rels = await gh.listReleases(owner, repo, perPage: 10);
    if (!mounted) return;
    setState(() {
      _runs = runs;
      _releases = rels;
      _loadingCi = false;
      if (runs.isEmpty && gh.lastError != null) {
        _ciError = gh.lastError;
      }
    });
  }

  Future<void> _rerunWorkflow(int runId) async {
    final parts = _repoCtrl.text.trim().split('/');
    if (parts.length < 2) return;
    final ok = await GitHubService().rerunWorkflowRun(parts[0], parts[1], runId);
    _toast(ok ? 'Workflow перезапущен' : 'Не удалось перезапустить', isError: !ok);
    if (ok) _loadCiData();
  }

  void _toast(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.redAccent : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D111A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF131926),
        elevation: 0,
        title: Row(
          children: [
            const Icon(LucideIcons.rocket, size: 17, color: Color(0xFFF97316)),
            const SizedBox(width: 8),
            Text(
              'Release Studio & Deploy',
              style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: const Color(0xFFF97316),
          labelColor: const Color(0xFFF97316),
          unselectedLabelColor: Colors.white54,
          labelStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700),
          tabs: const [
            Tab(icon: Icon(LucideIcons.key_round, size: 15), text: 'Подпись & APK'),
            Tab(icon: Icon(LucideIcons.rocket, size: 15), text: 'Деплой'),
            Tab(icon: Icon(LucideIcons.activity, size: 15), text: 'Actions'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildSigningTab(),
          _buildDeployTab(),
          _buildActionsTab(),
        ],
      ),
    );
  }

  Widget _buildSigningTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _card(
          title: 'Keystore Vault (Release-подпись Android)',
          icon: LucideIcons.shield_check,
          color: const Color(0xFF34D399),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: _field('Файл .jks', _ksPathCtrl)),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Выбрать существующий',
                    icon: const Icon(LucideIcons.folder_open, color: Colors.cyanAccent, size: 18),
                    onPressed: () async {
                      final picked = await FilePicker.pickFile();
                      if (picked?.path != null) {
                        setState(() => _ksPathCtrl.text = picked!.path!);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _field('Key Alias', _aliasCtrl)),
                  const SizedBox(width: 8),
                  Expanded(child: _field('Store Pass', _storePassCtrl, obscure: true)),
                  const SizedBox(width: 8),
                  Expanded(child: _field('Key Pass', _keyPassCtrl, obscure: true)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _field('CN', _cnCtrl)),
                  const SizedBox(width: 8),
                  Expanded(child: _field('Org', _orgCtrl)),
                  const SizedBox(width: 8),
                  SizedBox(width: 60, child: _field('C', _countryCtrl)),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _busyKeystore ? null : _generateKeystore,
                    icon: const Icon(LucideIcons.key, size: 14),
                    label: Text(_busyKeystore ? 'Создание...' : 'Создать .jks'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFF97316),
                      foregroundColor: Colors.white,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _writeKeyProperties,
                    icon: const Icon(LucideIcons.file_code, size: 14),
                    label: const Text('key.properties'),
                    style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF34D399)),
                  ),
                  OutlinedButton.icon(
                    onPressed: _copyKeystoreBase64,
                    icon: const Icon(LucideIcons.copy, size: 14),
                    label: const Text('KEYSTORE_BASE64'),
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.cyanAccent),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          title: 'Нативный инспектор APK (Rust AXML)',
          icon: LucideIcons.box,
          color: Colors.cyanAccent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await FilePicker.pickFile(
                        type: FileType.custom,
                        allowedExtensions: ['apk'],
                      );
                      if (picked?.path != null) await _inspectApk(picked!.path);
                    },
                    icon: const Icon(LucideIcons.folder_open, size: 14),
                    label: const Text('Выбрать .apk'),
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.cyanAccent),
                  ),
                  if (_selectedApkPath != null) ...[
                    FilledButton.icon(
                      onPressed: () => _inspectApk(),
                      icon: const Icon(LucideIcons.search, size: 14),
                      label: const Text('Проверить'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.cyanAccent,
                        foregroundColor: Colors.black,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => ShareUtils.shareFile(_selectedApkPath!),
                      icon: const Icon(LucideIcons.send, size: 14),
                      label: const Text('Поделиться'),
                    ),
                  ],
                ],
              ),
              if (_workspaceApks.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final apk in _workspaceApks)
                      ChoiceChip(
                        label: Text(p.basename(apk), style: const TextStyle(fontSize: 11)),
                        selected: _selectedApkPath == apk,
                        onSelected: (_) => _inspectApk(apk),
                      ),
                  ],
                ),
              ],
              if (_apkReport != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A0D14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: SelectableText(
                    _apkReport!,
                    style: GoogleFonts.jetBrainsMono(fontSize: 10.5, color: Colors.white70),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDeployTab() {
    final dist = _distDirCtrl.text.trim().isEmpty ? 'dist' : _distDirCtrl.text.trim();
    final slug = _projectSlugCtrl.text.trim().isEmpty ? 'my-site' : _projectSlugCtrl.text.trim();
    final tag = _tagCtrl.text.trim().isEmpty ? 'v1.0.0' : _tagCtrl.text.trim();
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _card(
          title: 'Параметры публикации',
          icon: LucideIcons.sliders_horizontal,
          color: const Color(0xFFF97316),
          child: Row(
            children: [
              Expanded(child: _field('Папка сборки', _distDirCtrl)),
              const SizedBox(width: 8),
              Expanded(child: _field('Slug проекта', _projectSlugCtrl)),
              const SizedBox(width: 8),
              Expanded(child: _field('Git Tag', _tagCtrl)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _deployTile(
          'Cloudflare Pages',
          'npx wrangler pages deploy "$dist" --project-name "$slug"',
          const Color(0xFFF97316),
        ),
        _deployTile(
          'Vercel Production',
          'npx vercel --prod --yes',
          Colors.white,
        ),
        _deployTile(
          'GitHub Pages',
          'npx gh-pages -d "$dist"',
          Colors.cyanAccent,
        ),
        _deployTile(
          'Git Release Tag ($tag)',
          'git tag -a "$tag" -m "Release $tag" && git push origin "$tag"',
          const Color(0xFF34D399),
        ),
        if (_deployLog.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0A0D14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: SelectableText(
              _deployLog,
              style: GoogleFonts.jetBrainsMono(fontSize: 10.5, color: Colors.white70),
            ),
          ),
        ],
      ],
    );
  }

  Widget _deployTile(String label, String cmd, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF151C2B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: ListTile(
        leading: Icon(LucideIcons.rocket, color: color, size: 18),
        title: Text(label, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
        subtitle: Text(cmd, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.jetBrainsMono(fontSize: 10, color: Colors.white54)),
        trailing: FilledButton(
          onPressed: _deploying ? null : () => _runDeployCmd(label, cmd),
          style: FilledButton.styleFrom(
            backgroundColor: color.withValues(alpha: 0.2),
            foregroundColor: color,
          ),
          child: const Text('Запуск', style: TextStyle(fontSize: 11.5)),
        ),
      ),
    );
  }

  Widget _buildActionsTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            Expanded(child: _field('Репозиторий (owner/repo)', _repoCtrl)),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: FilledButton.icon(
                onPressed: _loadingCi ? null : _loadCiData,
                icon: const Icon(LucideIcons.refresh_cw, size: 14),
                label: const Text('Загрузить'),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFF97316)),
              ),
            ),
          ],
        ),
        if (_ciError != null) ...[
          const SizedBox(height: 8),
          Text(_ciError!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
        ],
        const SizedBox(height: 12),
        Text(
          'Workflow Runs (${_runs.length})',
          style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white70),
        ),
        const SizedBox(height: 6),
        for (final run in _runs) _runTile(run),
        if (_releases.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'GitHub Releases (${_releases.length})',
            style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white70),
          ),
          const SizedBox(height: 6),
          for (final rel in _releases) _releaseTile(rel),
        ],
      ],
    );
  }

  Widget _runTile(Map<String, dynamic> run) {
    final status = run['status']?.toString() ?? '';
    final conclusion = run['conclusion']?.toString() ?? '';
    final color = conclusion == 'success'
        ? const Color(0xFF34D399)
        : (conclusion == 'failure' ? Colors.redAccent : Colors.amberAccent);
    final url = run['html_url']?.toString() ?? '';
    final id = (run['id'] as num?)?.toInt() ?? 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF151C2B),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: ListTile(
        dense: true,
        leading: Icon(
          conclusion == 'success'
              ? LucideIcons.circle_check
              : (conclusion == 'failure' ? LucideIcons.circle_alert : LucideIcons.activity),
          color: color,
          size: 18,
        ),
        title: Text(
          run['name']?.toString() ?? 'Workflow',
          style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white),
        ),
        subtitle: Text(
          '${run['head_branch']} · ${conclusion.isEmpty ? status : conclusion}',
          style: GoogleFonts.inter(fontSize: 10.5, color: Colors.white54),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (id > 0)
              IconButton(
                tooltip: 'Перезапустить',
                icon: const Icon(LucideIcons.refresh_cw, size: 15, color: Colors.cyanAccent),
                onPressed: () => _rerunWorkflow(id),
              ),
            if (url.isNotEmpty)
              IconButton(
                icon: const Icon(LucideIcons.external_link, size: 15, color: Colors.white60),
                onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
              ),
          ],
        ),
      ),
    );
  }

  Widget _releaseTile(Map<String, dynamic> rel) {
    final assets = (rel['assets'] as List?)?.whereType<Map>().toList() ?? const [];
    final url = rel['html_url']?.toString() ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF151C2B),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.box, size: 15, color: Color(0xFF34D399)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  rel['tag_name']?.toString() ?? rel['name']?.toString() ?? 'Release',
                  style: GoogleFonts.jetBrainsMono(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white),
                ),
              ),
              if (url.isNotEmpty)
                IconButton(
                  icon: const Icon(LucideIcons.external_link, size: 15, color: Colors.white60),
                  onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
                ),
            ],
          ),
          if (assets.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final a in assets.take(8))
                  ActionChip(
                    avatar: const Icon(LucideIcons.download, size: 12, color: Colors.cyanAccent),
                    label: Text(a['name']?.toString() ?? 'asset', style: const TextStyle(fontSize: 10.5)),
                    onPressed: () {
                      final dl = a['browser_download_url']?.toString() ?? '';
                      if (dl.isNotEmpty) {
                        launchUrl(Uri.parse(dl), mode: LaunchMode.externalApplication);
                      }
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _card({
    required String title,
    required IconData icon,
    required Color color,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF151C2B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, {bool obscure = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 10.5, color: Colors.white60)),
        const SizedBox(height: 4),
        TextField(
          controller: ctrl,
          obscureText: obscure,
          style: GoogleFonts.jetBrainsMono(color: Colors.white, fontSize: 11.5),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: const Color(0xFF0E1320),
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.white12),
            ),
          ),
        ),
      ],
    );
  }
}

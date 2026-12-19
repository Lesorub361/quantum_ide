import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;

import 'package:quantum_ide/core/services/background_process_service.dart';
import 'package:quantum_ide/core/services/project_service.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/services/secure_storage_service.dart';
import 'package:quantum_ide/core/services/shizuku_bridge.dart';
import 'package:quantum_ide/core/services/workspace_backup_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/utils/share_utils.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';

class ServicesEnvHubPage extends ConsumerStatefulWidget {
  const ServicesEnvHubPage({super.key, this.initialTab});

  final String? initialTab;

  @override
  ConsumerState<ServicesEnvHubPage> createState() => _ServicesEnvHubPageState();
}

class _ServicesEnvHubPageState extends ConsumerState<ServicesEnvHubPage>
    with SingleTickerProviderStateMixin {
  static const _envVaultKey = 'workstation_env_profiles_v1';
  static const _dbProfilesKey = 'workstation_db_profiles_v1';

  late final TabController _tabCtrl;

  // Ports & Services
  List<int> _listeningPorts = [];
  final _quickCmdCtrl = TextEditingController(text: 'python3 -m http.server 8080');
  bool _scanningPorts = false;

  // .env Vault
  String _activeEnvProfile = 'dev';
  Map<String, Map<String, String>> _envProfiles = {
    'dev': {},
    'staging': {},
    'prod': {},
  };
  final _envKeyCtrl = TextEditingController();
  final _envValCtrl = TextEditingController();
  bool _revealEnv = false;
  bool _gitignoreProtected = false;

  // Remote DB
  String _dbEngine = 'supabase';
  final _dbUriCtrl = TextEditingController();
  final _dbHostCtrl = TextEditingController(text: '127.0.0.1');
  final _dbPortCtrl = TextEditingController(text: '5432');
  final _dbUserCtrl = TextEditingController();
  final _dbPassCtrl = TextEditingController();
  final _dbNameCtrl = TextEditingController();
  final _dbTableCtrl = TextEditingController();
  final _dbQueryCtrl = TextEditingController(text: 'SELECT 1;');
  String _dbOutput = '';
  bool _runningDb = false;

  // System & Backups
  PhantomProcessStatus? _phantomStatus;
  bool _loadingPhantom = false;
  List<BackupEntry> _backups = [];
  bool _backingUp = false;

  @override
  void initState() {
    super.initState();
    final startIndex = switch (widget.initialTab) {
      'env' => 1,
      'db' => 2,
      'system' => 3,
      _ => 0,
    };
    _tabCtrl = TabController(length: 4, initialIndex: startIndex, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scanPorts();
      _loadEnvVault();
      _loadDbProfile();
      _refreshSystem();
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _quickCmdCtrl.dispose();
    _envKeyCtrl.dispose();
    _envValCtrl.dispose();
    _dbUriCtrl.dispose();
    _dbHostCtrl.dispose();
    _dbPortCtrl.dispose();
    _dbUserCtrl.dispose();
    _dbPassCtrl.dispose();
    _dbNameCtrl.dispose();
    _dbTableCtrl.dispose();
    _dbQueryCtrl.dispose();
    super.dispose();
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

  // --- Tab 1: Ports & Services ---

  Future<void> _scanPorts() async {
    if (kIsWeb) return;
    setState(() => _scanningPorts = true);
    final ports = <int>{};
    try {
      for (final procPath in const ['/proc/net/tcp', '/proc/net/tcp6']) {
        final f = File(procPath);
        if (!await f.exists()) continue;
        final lines = await f.readAsLines();
        for (final line in lines.skip(1)) {
          final cols = line.trim().split(RegExp(r'\s+'));
          if (cols.length < 4 || cols[3] != '0A') continue;
          final local = cols[1];
          final colon = local.lastIndexOf(':');
          if (colon > 0) {
            final port = int.tryParse(local.substring(colon + 1), radix: 16);
            if (port != null && port > 0 && port < 65536) ports.add(port);
          }
        }
      }
    } catch (_) {}
    final sorted = ports.toList()..sort();
    if (mounted) {
      setState(() {
        _listeningPorts = sorted;
        _scanningPorts = false;
      });
    }
  }

  void _startQuickService() {
    final cmd = _quickCmdCtrl.text.trim();
    if (cmd.isEmpty) return;
    final ws =
        ref.read(workspaceProvider).currentPath ??
        ref.read(runtimeServiceProvider).appDirectory;
    ref.read(backgroundProcessServiceProvider).start(
          ref.read(runtimeServiceProvider),
          command: cmd,
          workingDirectory: ws,
        );
    _toast('Сервис запущен в фоне');
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) _scanPorts();
    });
  }

  // --- Tab 2: .env Vault ---

  Future<void> _loadEnvVault() async {
    try {
      final raw = await SecureStorageService().retrieve(_envVaultKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final next = <String, Map<String, String>>{};
          for (final profile in const ['dev', 'staging', 'prod']) {
            final m = decoded[profile];
            next[profile] = m is Map
                ? m.map((k, v) => MapEntry(k.toString(), v.toString()))
                : <String, String>{};
          }
          if (mounted) setState(() => _envProfiles = next);
        }
      }
    } catch (_) {}
    final ws = ref.read(workspaceProvider).currentPath;
    if (ws != null && !kIsWeb) {
      final gi = File(p.join(ws, '.gitignore'));
      if (await gi.exists()) {
        final txt = await gi.readAsString();
        if (mounted) {
          setState(() => _gitignoreProtected = txt.contains('.env'));
        }
      }
    }
  }

  Future<void> _persistEnvVault() async {
    await SecureStorageService().store(_envVaultKey, jsonEncode(_envProfiles));
  }

  Future<void> _importWorkspaceEnv() async {
    if (kIsWeb) return;
    final ws = ref.read(workspaceProvider).currentPath;
    if (ws == null) return;
    final file = File(p.join(ws, '.env'));
    if (!await file.exists()) {
      _toast('Файл .env не найден в проекте.', isError: true);
      return;
    }
    final parsed = EnvVaultHelper.parseEnv(await file.readAsString());
    setState(() {
      _envProfiles[_activeEnvProfile] = {
        ...(_envProfiles[_activeEnvProfile] ?? {}),
        ...parsed,
      };
    });
    await _persistEnvVault();
    _toast('Импортировано ${parsed.length} переменных в «$_activeEnvProfile»');
  }

  Future<void> _applyEnvToWorkspace() async {
    if (kIsWeb) return;
    final ws = ref.read(workspaceProvider).currentPath;
    if (ws == null) {
      _toast('Откройте проект.');
      return;
    }
    final vars = _envProfiles[_activeEnvProfile] ?? const {};
    await File(p.join(ws, '.env')).writeAsString(EnvVaultHelper.formatEnv(vars));
    final protected = await EnvVaultHelper.ensureGitignoreProtectsEnv(ws);
    if (mounted) setState(() => _gitignoreProtected = protected);
    _toast('Профиль «$_activeEnvProfile» записан в .env (.gitignore защищён)');
  }

  // --- Tab 3: Remote DB ---

  Future<void> _loadDbProfile() async {
    try {
      final raw = await SecureStorageService().retrieve(_dbProfilesKey);
      if (raw != null && raw.isNotEmpty) {
        final m = jsonDecode(raw);
        if (m is Map) {
          _dbUriCtrl.text = m['uri']?.toString() ?? '';
          _dbHostCtrl.text = m['host']?.toString() ?? '127.0.0.1';
          _dbPortCtrl.text = m['port']?.toString() ?? '5432';
          _dbUserCtrl.text = m['user']?.toString() ?? '';
          _dbNameCtrl.text = m['name']?.toString() ?? '';
          _dbTableCtrl.text = m['table']?.toString() ?? '';
        }
      }
    } catch (_) {}
  }

  Future<void> _saveDbProfile() async {
    await SecureStorageService().store(
      _dbProfilesKey,
      jsonEncode({
        'uri': _dbUriCtrl.text.trim(),
        'host': _dbHostCtrl.text.trim(),
        'port': _dbPortCtrl.text.trim(),
        'user': _dbUserCtrl.text.trim(),
        'name': _dbNameCtrl.text.trim(),
        'table': _dbTableCtrl.text.trim(),
      }),
    );
  }

  Future<void> _executeRemoteDb() async {
    setState(() {
      _runningDb = true;
      _dbOutput = 'Выполнение запроса...';
    });
    await _saveDbProfile();
    try {
      if (_dbEngine == 'supabase') {
        final baseUrl = _dbUriCtrl.text.trim().replaceAll(RegExp(r'/+$'), '');
        final apiKey = _dbPassCtrl.text.trim();
        final table = _dbTableCtrl.text.trim();
        if (baseUrl.isEmpty || apiKey.isEmpty || table.isEmpty) {
          setState(() {
            _runningDb = false;
            _dbOutput = 'Укажите URL проекта, API key и имя таблицы.';
          });
          return;
        }
        final q = _dbQueryCtrl.text.trim().isEmpty
            ? 'select=*&limit=25'
            : _dbQueryCtrl.text.trim();
        final resp = await Dio().get<dynamic>(
          '$baseUrl/rest/v1/$table?$q',
          options: Options(
            headers: {
              'apikey': apiKey,
              'Authorization': 'Bearer $apiKey',
            },
          ),
        );
        const enc = JsonEncoder.withIndent('  ');
        if (mounted) {
          setState(() {
            _runningDb = false;
            _dbOutput = enc.convert(resp.data);
          });
        }
        return;
      }

      final query = _dbQueryCtrl.text.trim();
      String cmd;
      if (_dbEngine == 'postgres') {
        cmd = 'psql "${_dbUriCtrl.text.trim()}" -c "$query"';
      } else if (_dbEngine == 'mysql') {
        final passPart = _dbPassCtrl.text.isNotEmpty ? '-p"${_dbPassCtrl.text}"' : '';
        cmd =
            'mysql -h "${_dbHostCtrl.text.trim()}" -P "${_dbPortCtrl.text.trim()}" '
            '-u "${_dbUserCtrl.text.trim()}" $passPart "${_dbNameCtrl.text.trim()}" -e "$query"';
      } else {
        final passPart = _dbPassCtrl.text.isNotEmpty ? '-a "${_dbPassCtrl.text}"' : '';
        cmd =
            'redis-cli -h "${_dbHostCtrl.text.trim()}" -p "${_dbPortCtrl.text.trim()}" '
            '$passPart $query';
      }
      final res = await ref.read(runtimeServiceProvider).runCommandDetailed(
            cmd,
            timeout: const Duration(seconds: 30),
          );
      if (mounted) {
        setState(() {
          _runningDb = false;
          _dbOutput = res.combined.trim().isEmpty
              ? '(пустой ответ, exit ${res.exitCode})'
              : res.combined.trim();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _runningDb = false;
          _dbOutput = 'Ошибка: $e';
        });
      }
    }
  }

  // --- Tab 4: System & Backups ---

  Future<void> _refreshSystem() async {
    setState(() => _loadingPhantom = true);
    final status = await ShizukuBridge.instance.getPhantomProcessKillerStatus();
    final ws = ref.read(workspaceProvider).currentPath;
    final list = (ws != null && !kIsWeb)
        ? await WorkspaceBackupService.listBackups(ws)
        : const <BackupEntry>[];
    if (mounted) {
      setState(() {
        _phantomStatus = status;
        _backups = list;
        _loadingPhantom = false;
      });
    }
  }

  Future<void> _createBackup() async {
    final ws = ref.read(workspaceProvider).currentPath;
    if (ws == null || kIsWeb) {
      _toast('Откройте проект.');
      return;
    }
    setState(() => _backingUp = true);
    try {
      final res = await WorkspaceBackupService.createBackupZip(workspacePath: ws);
      final list = await WorkspaceBackupService.listBackups(ws);
      if (!mounted) return;
      setState(() {
        _backups = list;
        _backingUp = false;
      });
      _toast(
        'Бэкап создан: ${res.fileCount} файлов (${(res.zipBytes / 1024).toStringAsFixed(1)} КБ)',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _backingUp = false);
      _toast('Ошибка бэкапа: $e', isError: true);
    }
  }

  Future<void> _restoreBackup(String zipPath) async {
    final ws = ref.read(workspaceProvider).currentPath;
    if (ws == null || kIsWeb) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161927),
        title: const Text('Восстановить из архива?', style: TextStyle(color: Colors.white)),
        content: Text(
          'Файлы из ${p.basename(zipPath)} будут извлечены в текущий проект.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Восстановить')),
        ],
      ),
    );
    if (ok != true) return;
    final count = await WorkspaceBackupService.restoreBackupZip(
      zipPath: zipPath,
      targetDir: ws,
    );
    _toast('Восстановлено файлов: $count');
  }

  Future<void> _scaffoldTemplate(ProductionTemplateSpec spec) async {
    final ctrl = TextEditingController(text: spec.id);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161927),
        title: Text(spec.title, style: const TextStyle(color: Colors.white, fontSize: 15)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(labelText: 'Имя проекта'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Создать')),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty || kIsWeb) return;
    final runtime = ref.read(runtimeServiceProvider);
    final created = await WorkspaceBackupService.scaffoldProductionTemplate(
      templateId: spec.id,
      projectName: name,
      parentDir: p.join(runtime.appDirectory, 'projects'),
    );
    await ref.read(projectServiceProvider.notifier).importProject(created);
    await ref.read(workspaceProvider.notifier).setWorkspace(created);
    if (mounted) {
      _toast('Шаблон создан: $created');
      context.go('/editor');
    }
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
            const Icon(LucideIcons.layers, size: 17, color: Color(0xFF38BDF8)),
            const SizedBox(width: 8),
            Text(
              'Workstation Hub',
              style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          indicatorColor: const Color(0xFF38BDF8),
          labelColor: const Color(0xFF38BDF8),
          unselectedLabelColor: Colors.white54,
          labelStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700),
          tabs: const [
            Tab(icon: Icon(LucideIcons.server, size: 14), text: 'Порты'),
            Tab(icon: Icon(LucideIcons.lock, size: 14), text: '.env Сейф'),
            Tab(icon: Icon(LucideIcons.database, size: 14), text: 'Remote DB'),
            Tab(icon: Icon(LucideIcons.shield_check, size: 14), text: 'Система & Бэкапы'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildPortsTab(),
          _buildEnvTab(),
          _buildRemoteDbTab(),
          _buildSystemTab(),
        ],
      ),
    );
  }

  Widget _buildPortsTab() {
    final bg = ref.watch(backgroundProcessServiceProvider);
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _card(
          'Запустить фоновый сервис',
          LucideIcons.play,
          const Color(0xFF34D399),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _quickCmdCtrl,
                  style: GoogleFonts.jetBrainsMono(color: Colors.white, fontSize: 11.5),
                  decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _startQuickService,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF34D399),
                  foregroundColor: Colors.black,
                ),
                child: const Text('Старт'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          'Активные порты (${_listeningPorts.length})',
          LucideIcons.globe,
          Colors.cyanAccent,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OutlinedButton.icon(
                onPressed: _scanningPorts ? null : _scanPorts,
                icon: const Icon(LucideIcons.refresh_cw, size: 13),
                label: Text(_scanningPorts ? 'Сканирование...' : 'Обновить порты'),
              ),
              const SizedBox(height: 8),
              if (_listeningPorts.isEmpty)
                const Text('Открытые локальные TCP-порты не найдены.', style: TextStyle(color: Colors.white38, fontSize: 12))
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final port in _listeningPorts)
                      ActionChip(
                        avatar: const Icon(LucideIcons.external_link, size: 13, color: Colors.cyanAccent),
                        label: Text(':$port', style: GoogleFonts.jetBrainsMono(color: Colors.white, fontSize: 11.5)),
                        backgroundColor: const Color(0xFF1A2438),
                        onPressed: () {
                          ref.read(floatingPreviewUrlProvider.notifier).state = 'http://127.0.0.1:$port';
                          ref.read(floatingPreviewVisibleProvider.notifier).state = true;
                        },
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          'Фоновые процессы (${bg.entries.length})',
          LucideIcons.cpu,
          Colors.amberAccent,
          Column(
            children: [
              for (final e in bg.entries)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    e.command,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.jetBrainsMono(fontSize: 11, color: Colors.white),
                  ),
                  subtitle: Text(
                    e.isRunning ? 'running' : 'exit ${e.exitCode}',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: e.isRunning ? const Color(0xFF34D399) : Colors.white38,
                    ),
                  ),
                  trailing: e.isRunning
                      ? IconButton(
                          icon: const Icon(LucideIcons.square, size: 14, color: Colors.redAccent),
                          onPressed: () => bg.stop(e.id),
                        )
                      : null,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEnvTab() {
    final vars = _envProfiles[_activeEnvProfile] ?? const {};
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final prof in const ['dev', 'staging', 'prod'])
              ChoiceChip(
                label: Text(prof.toUpperCase()),
                selected: _activeEnvProfile == prof,
                onSelected: (_) => setState(() => _activeEnvProfile = prof),
              ),
            IconButton(
              tooltip: _revealEnv ? 'Скрыть значения' : 'Показать значения',
              icon: Icon(_revealEnv ? LucideIcons.eye_off : LucideIcons.eye, color: Colors.white70, size: 18),
              onPressed: () => setState(() => _revealEnv = !_revealEnv),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              _gitignoreProtected ? LucideIcons.shield_check : LucideIcons.triangle_alert,
              size: 15,
              color: _gitignoreProtected ? const Color(0xFF34D399) : Colors.amberAccent,
            ),
            const SizedBox(width: 6),
            Text(
              _gitignoreProtected ? '.gitignore защищает .env' : '.env ещё не добавлен в .gitignore',
              style: TextStyle(
                fontSize: 11.5,
                color: _gitignoreProtected ? const Color(0xFF34D399) : Colors.amberAccent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _envKeyCtrl,
                style: GoogleFonts.jetBrainsMono(color: Colors.white, fontSize: 11.5),
                decoration: const InputDecoration(hintText: 'API_KEY', isDense: true, border: OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _envValCtrl,
                style: GoogleFonts.jetBrainsMono(color: Colors.white, fontSize: 11.5),
                decoration: const InputDecoration(hintText: 'value', isDense: true, border: OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: 6),
            FilledButton(
              onPressed: () async {
                final k = _envKeyCtrl.text.trim();
                if (k.isEmpty) return;
                setState(() {
                  _envProfiles[_activeEnvProfile] = {
                    ...(_envProfiles[_activeEnvProfile] ?? {}),
                    k: _envValCtrl.text,
                  };
                  _envKeyCtrl.clear();
                  _envValCtrl.clear();
                });
                await _persistEnvVault();
              },
              child: const Icon(LucideIcons.plus, size: 15),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _importWorkspaceEnv,
              icon: const Icon(LucideIcons.download, size: 14),
              label: const Text('Импорт из .env'),
            ),
            FilledButton.icon(
              onPressed: _applyEnvToWorkspace,
              icon: const Icon(LucideIcons.check, size: 14),
              label: Text('Активировать $_activeEnvProfile -> .env'),
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.black),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final entry in vars.entries)
          ListTile(
            dense: true,
            tileColor: const Color(0xFF151C2B),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            title: Text(entry.key, style: GoogleFonts.jetBrainsMono(fontSize: 12, color: Colors.cyanAccent)),
            subtitle: Text(
              _revealEnv ? entry.value : '••••••••',
              style: GoogleFonts.jetBrainsMono(fontSize: 11, color: Colors.white70),
            ),
            trailing: IconButton(
              icon: const Icon(LucideIcons.trash_2, size: 15, color: Colors.white38),
              onPressed: () async {
                setState(() {
                  final next = Map<String, String>.from(vars)..remove(entry.key);
                  _envProfiles[_activeEnvProfile] = next;
                });
                await _persistEnvVault();
              },
            ),
          ),
      ],
    );
  }

  Widget _buildRemoteDbTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Wrap(
          spacing: 6,
          children: [
            for (final eng in const [
              (id: 'supabase', label: 'Supabase REST'),
              (id: 'postgres', label: 'PostgreSQL'),
              (id: 'mysql', label: 'MySQL'),
              (id: 'redis', label: 'Redis'),
            ])
              ChoiceChip(
                label: Text(eng.label, style: const TextStyle(fontSize: 11.5)),
                selected: _dbEngine == eng.id,
                onSelected: (_) => setState(() {
                  _dbEngine = eng.id;
                  if (eng.id == 'supabase') _dbQueryCtrl.text = 'select=*&limit=20';
                  if (eng.id == 'redis') _dbQueryCtrl.text = 'PING';
                  if (eng.id == 'postgres' || eng.id == 'mysql') _dbQueryCtrl.text = 'SELECT 1;';
                }),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (_dbEngine == 'supabase' || _dbEngine == 'postgres')
          _miniField(_dbEngine == 'supabase' ? 'Supabase Project URL' : 'PostgreSQL URI', _dbUriCtrl),
        if (_dbEngine == 'mysql' || _dbEngine == 'redis') ...[
          Row(
            children: [
              Expanded(flex: 3, child: _miniField('Host', _dbHostCtrl)),
              const SizedBox(width: 8),
              Expanded(child: _miniField('Port', _dbPortCtrl)),
            ],
          ),
          if (_dbEngine == 'mysql') ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _miniField('User', _dbUserCtrl)),
                const SizedBox(width: 8),
                Expanded(child: _miniField('Database', _dbNameCtrl)),
              ],
            ),
          ],
        ],
        const SizedBox(height: 8),
        _miniField(_dbEngine == 'supabase' ? 'anon / service API Key' : 'Password', _dbPassCtrl, obscure: true),
        if (_dbEngine == 'supabase') ...[
          const SizedBox(height: 8),
          _miniField('Таблица (например: users)', _dbTableCtrl),
        ],
        const SizedBox(height: 8),
        _miniField(_dbEngine == 'redis' ? 'Команда Redis' : (_dbEngine == 'supabase' ? 'Query Params' : 'SQL запрос'), _dbQueryCtrl),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _runningDb ? null : _executeRemoteDb,
          icon: const Icon(LucideIcons.play, size: 15),
          label: Text(_runningDb ? 'Выполнение...' : 'Выполнить'),
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF38BDF8), foregroundColor: Colors.black),
        ),
        if (_dbOutput.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0A0D14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: _dbOutput));
                    _toast('Ответ скопирован');
                  },
                  child: const Text('Копировать', style: TextStyle(color: Colors.cyanAccent, fontSize: 11)),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: SelectableText(
                    _dbOutput,
                    style: GoogleFonts.jetBrainsMono(fontSize: 10.5, color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSystemTab() {
    final st = _phantomStatus;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _card(
          'Android Unkillable Mode (Phantom Process Killer)',
          LucideIcons.shield_check,
          (st?.disabled ?? false) ? const Color(0xFF34D399) : Colors.amberAccent,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_loadingPhantom)
                const LinearProgressIndicator()
              else ...[
                Text(
                  st == null
                      ? 'Проверка статуса...'
                      : (st.disabled
                          ? 'Защищено (${st.source}): max=${st.maxProcesses}'
                          : 'Лимит активен (${st.source}): max=${st.maxProcesses}, monitor=${st.monitorEnabled}'),
                  style: GoogleFonts.inter(fontSize: 12.5, color: Colors.white),
                ),
                if (st?.note != null) ...[
                  const SizedBox(height: 4),
                  Text(st!.note!, style: const TextStyle(fontSize: 11, color: Colors.white54)),
                ],
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () async {
                      final res = await ShizukuBridge.instance
                          .setPhantomProcessKillerDisabled(true);
                      _toast(res.detail, isError: !res.success);
                      await _refreshSystem();
                    },
                    icon: const Icon(LucideIcons.zap, size: 14),
                    label: const Text('Отключить лимит 32 процессов'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.black,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _refreshSystem,
                    icon: const Icon(LucideIcons.refresh_cw, size: 13),
                    label: const Text('Проверить'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          'Бэкап и восстановление проекта (.zip)',
          LucideIcons.archive,
          Colors.cyanAccent,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _backingUp ? null : _createBackup,
                    icon: const Icon(LucideIcons.archive, size: 14),
                    label: Text(_backingUp ? 'Архивация...' : 'Создать бэкап .zip'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await FilePicker.pickFile(
                        type: FileType.custom,
                        allowedExtensions: ['zip'],
                      );
                      if (picked?.path != null) await _restoreBackup(picked!.path!);
                    },
                    icon: const Icon(LucideIcons.hard_drive_download, size: 14),
                    label: const Text('Импорт .zip'),
                  ),
                ],
              ),
              for (final b in _backups) ...[
                const SizedBox(height: 6),
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.folder_archive, size: 17, color: Colors.amberAccent),
                  title: Text(b.name, style: GoogleFonts.jetBrainsMono(fontSize: 10.5, color: Colors.white)),
                  subtitle: Text('${(b.bytes / 1024).toStringAsFixed(1)} КБ', style: const TextStyle(fontSize: 10, color: Colors.white54)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(LucideIcons.send, size: 15, color: Colors.cyanAccent),
                        onPressed: () => ShareUtils.shareFile(b.path),
                      ),
                      IconButton(
                        icon: const Icon(LucideIcons.hard_drive_download, size: 15, color: Color(0xFF34D399)),
                        onPressed: () => _restoreBackup(b.path),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          '2027 Production Шаблоны',
          LucideIcons.sparkles,
          const Color(0xFFA78BFA),
          Column(
            children: [
              for (final tpl in WorkspaceBackupService.templates)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.folder_code, size: 18, color: Color(0xFFA78BFA)),
                  title: Text(tpl.title, style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white)),
                  subtitle: Text('${tpl.stack} — ${tpl.subtitle}', style: const TextStyle(fontSize: 10.5, color: Colors.white54)),
                  trailing: const Icon(LucideIcons.chevron_right, size: 16, color: Colors.white38),
                  onTap: () => _scaffoldTemplate(tpl),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _card(String title, IconData icon, Color color, Widget child) {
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
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _miniField(String label, TextEditingController ctrl, {bool obscure = false}) {
    return TextField(
      controller: ctrl,
      obscureText: obscure,
      style: GoogleFonts.jetBrainsMono(color: Colors.white, fontSize: 11.5),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 11, color: Colors.white60),
        isDense: true,
        filled: true,
        fillColor: const Color(0xFF0E1320),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/utils/shell_utils.dart';
import 'package:quantum_ide/features/terminal/presentation/notifiers/terminal_tabs_notifier.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SshHostProfile {
  final String id;
  final String name;
  final String host;
  final int port;
  final String user;
  final String remotePath;
  final String keyPath;

  const _SshHostProfile({
    required this.id,
    required this.name,
    required this.host,
    this.port = 22,
    required this.user,
    this.remotePath = '~/project',
    this.keyPath = '',
  });

  String get target => '$user@$host';

  String sshBaseCommand() {
    final parts = <String>['ssh', '-p $port'];
    if (keyPath.trim().isNotEmpty) {
      parts.add('-i ${shellQuote(keyPath.trim())}');
    }
    parts.add(target);
    return parts.join(' ');
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'host': host,
    'port': port,
    'user': user,
    'remotePath': remotePath,
    'keyPath': keyPath,
  };

  factory _SshHostProfile.fromJson(Map<String, dynamic> json) =>
      _SshHostProfile(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        host: json['host']?.toString() ?? '',
        port: (json['port'] as num?)?.toInt() ?? 22,
        user: json['user']?.toString() ?? 'root',
        remotePath: json['remotePath']?.toString() ?? '~/project',
        keyPath: json['keyPath']?.toString() ?? '',
      );
}

class SshRemotePanel extends ConsumerStatefulWidget {
  const SshRemotePanel({super.key});

  @override
  ConsumerState<SshRemotePanel> createState() => _SshRemotePanelState();
}

class _SshRemotePanelState extends ConsumerState<SshRemotePanel> {
  static const _prefsKey = 'quantum_ssh_hosts_v1';
  List<_SshHostProfile> _hosts = [];

  @override
  void initState() {
    super.initState();
    _loadHosts();
  }

  Future<void> _loadHosts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw);
      if (list is List && mounted) {
        setState(() {
          _hosts = list
              .whereType<Map>()
              .map((e) => _SshHostProfile.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _saveHosts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode(_hosts.map((e) => e.toJson()).toList()),
    );
  }

  void _runInTerminal(String cmd) {
    final panel = ref.read(panelProvider.notifier);
    panel.selectTab(PanelTab.terminal);
    panel.openPanel();
    ref.read(terminalTabsProvider.notifier).sendCommand(cmd);
    Navigator.of(context).pop();
  }

  Future<void> _editHost([_SshHostProfile? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final hostCtrl = TextEditingController(text: existing?.host ?? '');
    final portCtrl = TextEditingController(
      text: (existing?.port ?? 22).toString(),
    );
    final userCtrl = TextEditingController(text: existing?.user ?? 'root');
    final pathCtrl = TextEditingController(
      text: existing?.remotePath ?? '~/project',
    );
    final keyCtrl = TextEditingController(text: existing?.keyPath ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Добавить SSH-хост' : 'Изменить хост'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Название'),
              ),
              TextField(
                controller: hostCtrl,
                decoration: const InputDecoration(labelText: 'IP или домен'),
              ),
              TextField(
                controller: portCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Порт (22)'),
              ),
              TextField(
                controller: userCtrl,
                decoration: const InputDecoration(labelText: 'Пользователь'),
              ),
              TextField(
                controller: pathCtrl,
                decoration: const InputDecoration(
                  labelText: 'Удалённая папка проекта',
                ),
              ),
              TextField(
                controller: keyCtrl,
                decoration: const InputDecoration(
                  labelText: 'Путь к ключу (необязательно)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );

    if (saved == true && hostCtrl.text.trim().isNotEmpty) {
      final profile = _SshHostProfile(
        id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: nameCtrl.text.trim().isEmpty
            ? hostCtrl.text.trim()
            : nameCtrl.text.trim(),
        host: hostCtrl.text.trim(),
        port: int.tryParse(portCtrl.text.trim()) ?? 22,
        user: userCtrl.text.trim().isEmpty ? 'root' : userCtrl.text.trim(),
        remotePath: pathCtrl.text.trim().isEmpty
            ? '~/project'
            : pathCtrl.text.trim(),
        keyPath: keyCtrl.text.trim(),
      );
      setState(() {
        if (existing == null) {
          _hosts.add(profile);
        } else {
          _hosts = [for (final h in _hosts) h.id == existing.id ? profile : h];
        }
      });
      await _saveHosts();
    }
    nameCtrl.dispose();
    hostCtrl.dispose();
    portCtrl.dispose();
    userCtrl.dispose();
    pathCtrl.dispose();
    keyCtrl.dispose();
  }

  Future<void> _runRemoteCmdDialog(_SshHostProfile h) async {
    final cmdCtrl = TextEditingController(text: 'git status && ls -la');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Команда на ${h.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: cmdCtrl,
              decoration: const InputDecoration(labelText: 'Shell-команда'),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final preset in const [
                  'git pull',
                  'flutter build apk --release',
                  'cargo build --release',
                  'npm run build',
                ])
                  ActionChip(
                    label: Text(preset, style: const TextStyle(fontSize: 11)),
                    onPressed: () => cmdCtrl.text = preset,
                  ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Запустить'),
          ),
        ],
      ),
    );
    final cmd = cmdCtrl.text.trim();
    cmdCtrl.dispose();
    if (ok == true && cmd.isNotEmpty) {
      final remote = 'cd ${shellQuote(h.remotePath)} && $cmd';
      _runInTerminal('${h.sshBaseCommand()} ${shellQuote(remote)}');
    }
  }

  void _syncProject(_SshHostProfile h) {
    final ws = ref.read(workspaceProvider).currentPath ?? '';
    if (ws.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала откройте проект')),
      );
      return;
    }
    final runtime = ref.read(runtimeServiceProvider);
    final guestWs = runtime.toProotPath(ws);
    final sshTransport = h.keyPath.trim().isNotEmpty
        ? 'ssh -p ${h.port} -i ${shellQuote(h.keyPath.trim())}'
        : 'ssh -p ${h.port}';
    final cmd =
        'rsync -avz --exclude .git --exclude build --exclude node_modules --exclude target --exclude .dart_tool '
        '-e ${shellQuote(sshTransport)} '
        '${shellQuote('$guestWs/')} ${shellQuote('${h.target}:${h.remotePath}/')}';
    _runInTerminal(cmd);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('SSH & Удалённая сборка'),
        actions: [
          IconButton(
            tooltip: 'Добавить хост',
            onPressed: () => _editHost(),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Подключайтесь к домашнему ПК или VPS для тяжёлых сборок Android/Rust/iOS. '
              'Если `ssh` или `rsync` не установлены — добавьте пакет «OpenSSH Client & rsync» в разделе Пакеты.',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 12),
          if (_hosts.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: FilledButton.icon(
                  onPressed: () => _editHost(),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Добавить первый SSH-хост'),
                ),
              ),
            )
          else
            for (final h in _hosts)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(LucideIcons.terminal, size: 17),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              h.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _editHost(h),
                            icon: const Icon(LucideIcons.settings_2, size: 16),
                          ),
                          IconButton(
                            onPressed: () async {
                              setState(() {
                                _hosts.removeWhere((x) => x.id == h.id);
                              });
                              await _saveHosts();
                            },
                            icon: const Icon(
                              LucideIcons.trash_2,
                              size: 16,
                              color: Colors.redAccent,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${h.target}:${h.port} → ${h.remotePath}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                          fontFamily: 'monospace',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: () => _runInTerminal(h.sshBaseCommand()),
                            icon: const Icon(LucideIcons.terminal, size: 14),
                            label: const Text('Открыть SSH'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _runRemoteCmdDialog(h),
                            icon: const Icon(LucideIcons.zap, size: 14),
                            label: const Text('Команда'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _syncProject(h),
                            icon: const Icon(LucideIcons.refresh_cw, size: 14),
                            label: const Text('Синхр. (rsync)'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

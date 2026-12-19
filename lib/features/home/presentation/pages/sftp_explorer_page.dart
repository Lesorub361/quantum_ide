import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';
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
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/services/secure_storage_service.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';

class _SshProfile {
  const _SshProfile({
    required this.id,
    required this.name,
    required this.host,
    required this.port,
    required this.username,
    required this.password,
    required this.privateKeyPem,
  });

  final String id;
  final String name;
  final String host;
  final int port;
  final String username;
  final String password;
  final String privateKeyPem;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'host': host,
        'port': port,
        'username': username,
        'password': password,
        'privateKeyPem': privateKeyPem,
      };

  static _SshProfile fromJson(Map<String, dynamic> json) => _SshProfile(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? json['host']?.toString() ?? 'Server',
        host: json['host']?.toString() ?? '',
        port: (json['port'] as num?)?.toInt() ?? 22,
        username: json['username']?.toString() ?? 'root',
        password: json['password']?.toString() ?? '',
        privateKeyPem: json['privateKeyPem']?.toString() ?? '',
      );
}

class _ActivePortForward {
  _ActivePortForward({
    required this.localPort,
    required this.remoteHost,
    required this.remotePort,
    required this.serverSocket,
  });

  final int localPort;
  final String remoteHost;
  final int remotePort;
  final ServerSocket serverSocket;
}

class SftpExplorerPage extends ConsumerStatefulWidget {
  const SftpExplorerPage({super.key});

  @override
  ConsumerState<SftpExplorerPage> createState() => _SftpExplorerPageState();
}

class _SftpExplorerPageState extends ConsumerState<SftpExplorerPage>
    with SingleTickerProviderStateMixin {
  static const _profilesKey = 'workstation_ssh_profiles_v1';

  final _profileNameCtrl = TextEditingController();
  final _hostCtrl = TextEditingController();
  final _portCtrl = TextEditingController(text: '22');
  final _userCtrl = TextEditingController(text: 'root');
  final _passCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  final _sshCmdCtrl = TextEditingController();
  final _localFwdPortCtrl = TextEditingController(text: '8081');
  final _remoteFwdHostCtrl = TextEditingController(text: '127.0.0.1');
  final _remoteFwdPortCtrl = TextEditingController(text: '8080');
  final _tunnelPortCtrl = TextEditingController(text: '8080');

  late final TabController _tabCtrl;

  List<_SshProfile> _profiles = [];
  SSHClient? _client;
  SftpClient? _sftp;
  bool _isConnected = false;
  bool _isLoading = false;
  bool _usePrivateKey = false;
  String _currentPath = '/';
  List<SftpName> _items = [];
  String? _errorMessage;

  // Tracked remote files opened in the IDE editor: localPath -> remotePath
  final Map<String, String> _syncedFiles = {};
  final List<String> _sshOutput = [];
  bool _runningCmd = false;
  final List<_ActivePortForward> _forwards = [];

  // Public HTTPS tunnel
  String? _tunnelProcessId;
  String? _publicTunnelUrl;
  String _tunnelStatus = '';
  Timer? _tunnelPollTimer;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _loadProfiles();
  }

  @override
  void dispose() {
    _tunnelPollTimer?.cancel();
    _tabCtrl.dispose();
    _profileNameCtrl.dispose();
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _keyCtrl.dispose();
    _sshCmdCtrl.dispose();
    _localFwdPortCtrl.dispose();
    _remoteFwdHostCtrl.dispose();
    _remoteFwdPortCtrl.dispose();
    _tunnelPortCtrl.dispose();
    _closeForwards();
    _sftp?.close();
    _client?.close();
    super.dispose();
  }

  Future<void> _loadProfiles() async {
    try {
      final raw = await SecureStorageService().retrieve(_profilesKey);
      if (raw == null || raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is List && mounted) {
        setState(() {
          _profiles = decoded
              .whereType<Map>()
              .map((m) => _SshProfile.fromJson(Map<String, dynamic>.from(m)))
              .toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _saveCurrentProfile() async {
    final host = _hostCtrl.text.trim();
    if (host.isEmpty) {
      setState(() => _errorMessage = 'Укажите Host / IP для сохранения профиля.');
      return;
    }
    final name = _profileNameCtrl.text.trim().isNotEmpty
        ? _profileNameCtrl.text.trim()
        : '${_userCtrl.text.trim()}@$host';
    final profile = _SshProfile(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      host: host,
      port: int.tryParse(_portCtrl.text.trim()) ?? 22,
      username: _userCtrl.text.trim().isEmpty ? 'root' : _userCtrl.text.trim(),
      password: _passCtrl.text,
      privateKeyPem: _keyCtrl.text.trim(),
    );
    final updated = [
      ..._profiles.where((p) => !(p.host == host && p.username == profile.username)),
      profile,
    ];
    await SecureStorageService().store(
      _profilesKey,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
    if (!mounted) return;
    setState(() => _profiles = updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Профиль «$name» сохранён в защищённом хранилище')),
    );
  }

  Future<void> _deleteProfile(_SshProfile profile) async {
    final updated = _profiles.where((p) => p.id != profile.id).toList();
    await SecureStorageService().store(
      _profilesKey,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
    if (mounted) setState(() => _profiles = updated);
  }

  void _applyProfile(_SshProfile profile) {
    setState(() {
      _profileNameCtrl.text = profile.name;
      _hostCtrl.text = profile.host;
      _portCtrl.text = '${profile.port}';
      _userCtrl.text = profile.username;
      _passCtrl.text = profile.password;
      _keyCtrl.text = profile.privateKeyPem;
      _usePrivateKey = profile.privateKeyPem.isNotEmpty;
      _errorMessage = null;
    });
  }

  List<SftpName> _sortSftpItems(List<SftpName> items) {
    return items
      ..sort((a, b) {
        if (a.attr.isDirectory && !b.attr.isDirectory) return -1;
        if (!a.attr.isDirectory && b.attr.isDirectory) return 1;
        return a.filename.compareTo(b.filename);
      });
  }

  Future<void> _connect() async {
    if (kIsWeb) {
      setState(() => _errorMessage = 'Прямые TCP SSH-сокеты недоступны в Web-версии.');
      return;
    }
    final host = _hostCtrl.text.trim();
    final port = int.tryParse(_portCtrl.text.trim()) ?? 22;
    final user = _userCtrl.text.trim().isEmpty ? 'root' : _userCtrl.text.trim();
    final pass = _passCtrl.text;
    final pem = _keyCtrl.text.trim();

    if (host.isEmpty) {
      setState(() => _errorMessage = 'Укажите Host / IP сервера.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final socket = await SSHSocket.connect(
        host,
        port,
        timeout: const Duration(seconds: 10),
      );
      List<SSHKeyPair>? identities;
      if (_usePrivateKey && pem.isNotEmpty) {
        identities = SSHKeyPair.fromPem(
          pem,
          pass.isNotEmpty ? pass : null,
        );
      }
      final client = SSHClient(
        socket,
        username: user,
        identities: identities,
        onPasswordRequest: () => pass,
      );
      final sftp = await client.sftp();
      final items = await sftp.listdir(_currentPath);
      if (!mounted) {
        sftp.close();
        client.close();
        return;
      }
      setState(() {
        _client = client;
        _sftp = sftp;
        _isConnected = true;
        _items = _sortSftpItems(items);
        _isLoading = false;
        _sshOutput
          ..clear()
          ..add('Подключено к $user@$host:$port');
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Ошибка SSH подключения: $e';
      });
    }
  }

  Future<void> _navigate(String path) async {
    if (_sftp == null) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final items = await _sftp!.listdir(path);
      if (!mounted) return;
      setState(() {
        _currentPath = path;
        _items = _sortSftpItems(items);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Ошибка перехода: $e';
      });
    }
  }

  void _closeForwards() {
    for (final fwd in _forwards) {
      try {
        fwd.serverSocket.close();
      } catch (_) {}
    }
    _forwards.clear();
  }

  void _disconnect() {
    _closeForwards();
    _sftp?.close();
    _client?.close();
    setState(() {
      _client = null;
      _sftp = null;
      _isConnected = false;
      _items = [];
      _syncedFiles.clear();
    });
  }

  String _joinRemote(String base, String name) {
    if (base == '/' || base.isEmpty) return '/$name';
    return base.endsWith('/') ? '$base$name' : '$base/$name';
  }

  Future<void> _openRemoteFileInEditor(String remotePath) async {
    if (_sftp == null) return;
    setState(() => _isLoading = true);
    try {
      final rf = await _sftp!.open(remotePath);
      final bytes = await rf.readBytes();
      await rf.close();

      final runtime = ref.read(runtimeServiceProvider);
      final safeHost = _hostCtrl.text.trim().replaceAll(RegExp(r'[^\w.\-]'), '_');
      final safeRel = remotePath.replaceFirst(RegExp(r'^/+'), '');
      final localPath = p.join(
        runtime.appDirectory,
        '.remote_cache',
        safeHost,
        safeRel,
      );
      final localFile = File(localPath);
      await localFile.parent.create(recursive: true);
      await localFile.writeAsBytes(bytes);

      _syncedFiles[localPath] = remotePath;
      await ref.read(editorProvider.notifier).openFile(localPath);
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Открыт $remotePath в редакторе'),
          action: SnackBarAction(
            label: 'В редактор',
            onPressed: () => context.go('/editor'),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка загрузки файла: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _pushSyncedFileBack(String localPath, String remotePath) async {
    if (_sftp == null) return;
    try {
      final file = File(localPath);
      if (!await file.exists()) return;
      final bytes = await file.readAsBytes();
      final wf = await _sftp!.open(
        remotePath,
        mode: SftpFileOpenMode.create |
            SftpFileOpenMode.write |
            SftpFileOpenMode.truncate,
      );
      await wf.writeBytes(Uint8List.fromList(bytes));
      await wf.close();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Отправлено на сервер: $remotePath (${bytes.length} Б)'),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка отправки SFTP: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _uploadLocalFile() async {
    if (_sftp == null) return;
    final picked = await FilePicker.pickFile();
    if (picked?.path == null) return;
    setState(() => _isLoading = true);
    try {
      final file = File(picked!.path!);
      final bytes = await file.readAsBytes();
      final remotePath = _joinRemote(_currentPath, p.basename(file.path));
      final wf = await _sftp!.open(
        remotePath,
        mode: SftpFileOpenMode.create |
            SftpFileOpenMode.write |
            SftpFileOpenMode.truncate,
      );
      await wf.writeBytes(Uint8List.fromList(bytes));
      await wf.close();
      await _navigate(_currentPath);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Загружен $remotePath')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка загрузки: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _createRemoteFolder() async {
    if (_sftp == null) return;
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161927),
        title: const Text('Новая папка', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'my-folder'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Создать')),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty) return;
    try {
      await _sftp!.mkdir(_joinRemote(_currentPath, name));
      await _navigate(_currentPath);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка mkdir: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _deleteRemoteItem(SftpName item) async {
    if (_sftp == null) return;
    final remotePath = _joinRemote(_currentPath, item.filename);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161927),
        title: const Text('Удалить на сервере?', style: TextStyle(color: Colors.white)),
        content: Text(remotePath, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      if (item.attr.isDirectory) {
        await _sftp!.rmdir(remotePath);
      } else {
        await _sftp!.remove(remotePath);
      }
      await _navigate(_currentPath);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка удаления: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _runSshCommand([String? overrideCmd]) async {
    if (_client == null || _runningCmd) return;
    final cmd = (overrideCmd ?? _sshCmdCtrl.text).trim();
    if (cmd.isEmpty) return;
    if (overrideCmd == null) _sshCmdCtrl.clear();
    setState(() {
      _runningCmd = true;
      _sshOutput.add('\n\$ $cmd');
    });
    try {
      final raw = await _client!.run(cmd);
      final out = utf8.decode(raw, allowMalformed: true).trimRight();
      if (!mounted) return;
      setState(() {
        _sshOutput.add(out.isEmpty ? '(пустой вывод)' : out);
        _runningCmd = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sshOutput.add('[ERR] $e');
        _runningCmd = false;
      });
    }
  }

  Future<void> _startLocalPortForward() async {
    if (_client == null) return;
    final localPort = int.tryParse(_localFwdPortCtrl.text.trim()) ?? 8081;
    final remoteHost = _remoteFwdHostCtrl.text.trim().isEmpty
        ? '127.0.0.1'
        : _remoteFwdHostCtrl.text.trim();
    final remotePort = int.tryParse(_remoteFwdPortCtrl.text.trim()) ?? 8080;

    try {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, localPort);
      final fwd = _ActivePortForward(
        localPort: localPort,
        remoteHost: remoteHost,
        remotePort: remotePort,
        serverSocket: server,
      );
      server.listen((localSocket) async {
        try {
          final remoteChannel = await _client!.forwardLocal(remoteHost, remotePort);
          remoteChannel.stream.listen(
            localSocket.add,
            onDone: () {
              try {
                localSocket.close();
              } catch (_) {}
            },
            onError: (_) => localSocket.destroy(),
          );
          localSocket.listen(
            remoteChannel.sink.add,
            onDone: () {
              try {
                remoteChannel.sink.close();
              } catch (_) {}
            },
            onError: (_) {
              try {
                remoteChannel.close();
              } catch (_) {}
            },
          );
        } catch (_) {
          localSocket.destroy();
        }
      });
      setState(() => _forwards.add(fwd));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Проброс активен: localhost:$localPort -> $remoteHost:$remotePort')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка проброса порта: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void _startPublicTunnel() {
    if (kIsWeb) return;
    final port = int.tryParse(_tunnelPortCtrl.text.trim()) ?? 8080;
    final runtime = ref.read(runtimeServiceProvider);
    final bg = ref.read(backgroundProcessServiceProvider);
    if (_tunnelProcessId != null) {
      bg.stop(_tunnelProcessId!);
    }
    final cmd =
        'if command -v cloudflared >/dev/null 2>&1; then '
        'cloudflared tunnel --no-autoupdate --url http://127.0.0.1:$port; '
        'else ssh -o StrictHostKeyChecking=no -o ServerAliveInterval=30 -R 80:localhost:$port nokey@localhost.run; fi';
    final id = bg.start(
      runtime,
      command: cmd,
      workingDirectory: runtime.appDirectory,
    );
    setState(() {
      _tunnelProcessId = id;
      _publicTunnelUrl = null;
      _tunnelStatus = 'Запуск туннеля для localhost:$port...';
    });
    _tunnelPollTimer?.cancel();
    final urlRe = RegExp(
      r'https://[a-zA-Z0-9\-]+\.(?:trycloudflare\.com|lhr\.life|localhost\.run)',
    );
    _tunnelPollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted) return;
      final entry = bg.byId(id);
      if (entry == null) return;
      final tail = entry.tail(40);
      final match = urlRe.firstMatch(tail);
      if (match != null) {
        setState(() {
          _publicTunnelUrl = match.group(0);
          _tunnelStatus = 'Публичный HTTPS-туннель активен';
        });
      } else if (!entry.isRunning) {
        _tunnelPollTimer?.cancel();
        setState(() {
          _tunnelStatus = 'Туннель завершился (exit ${entry.exitCode}):\n$tail';
        });
      }
    });
  }

  void _stopPublicTunnel() {
    _tunnelPollTimer?.cancel();
    if (_tunnelProcessId != null) {
      ref.read(backgroundProcessServiceProvider).stop(_tunnelProcessId!);
    }
    setState(() {
      _tunnelProcessId = null;
      _publicTunnelUrl = null;
      _tunnelStatus = 'Туннель остановлен';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1017),
      appBar: AppBar(
        backgroundColor: const Color(0xFF141724),
        elevation: 0,
        title: Row(
          children: [
            const Icon(LucideIcons.server, color: Color(0xFF00E5FF), size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _isConnected
                    ? 'SSH · ${_userCtrl.text}@${_hostCtrl.text}'
                    : 'Remote SSH / SFTP & Туннель',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (_isConnected)
            IconButton(
              icon: const Icon(LucideIcons.log_out, color: Colors.redAccent, size: 19),
              tooltip: 'Отключиться',
              onPressed: _disconnect,
            ),
        ],
        bottom: _isConnected
            ? TabBar(
                controller: _tabCtrl,
                indicatorColor: const Color(0xFF00E5FF),
                labelColor: const Color(0xFF00E5FF),
                unselectedLabelColor: Colors.white54,
                labelStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700),
                tabs: const [
                  Tab(icon: Icon(LucideIcons.folder, size: 15), text: 'Файлы'),
                  Tab(icon: Icon(LucideIcons.terminal, size: 15), text: 'SSH'),
                  Tab(icon: Icon(LucideIcons.radio, size: 15), text: 'Туннели'),
                ],
              )
            : null,
      ),
      body: _isConnected
          ? TabBarView(
              controller: _tabCtrl,
              children: [
                _buildExplorerView(),
                _buildSshConsoleView(),
                _buildTunnelsView(),
              ],
            )
          : _buildConnectAndTunnelView(),
    );
  }

  Widget _buildConnectAndTunnelView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              _buildConnectCard(),
              const SizedBox(height: 16),
              _buildPublicTunnelCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConnectCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF161927),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFF00E5FF).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(LucideIcons.globe, color: Color(0xFF00E5FF), size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Удалённый VPS / Сервер',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'SFTP + Редактирование в IDE + SSH + Порт-форвардинг',
                      style: GoogleFonts.inter(fontSize: 11, color: Colors.white54),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_profiles.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Сохранённые серверы',
              style: GoogleFonts.inter(fontSize: 11, color: Colors.white60),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final prof in _profiles)
                  InputChip(
                    label: Text(prof.name, style: const TextStyle(fontSize: 11.5)),
                    onPressed: () => _applyProfile(prof),
                    onDeleted: () => _deleteProfile(prof),
                    backgroundColor: const Color(0xFF1F2438),
                    labelStyle: const TextStyle(color: Colors.white),
                    deleteIconColor: Colors.white54,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          _inputField('Имя профиля (необязательно)', _profileNameCtrl, hint: 'Prod VPS'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _inputField('Host / IP', _hostCtrl, hint: '185.x.x.x или server.com'),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 1,
                child: _inputField('Port', _portCtrl, hint: '22'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _inputField('User', _userCtrl, hint: 'root / ubuntu'),
          const SizedBox(height: 10),
          SwitchListTile.adaptive(
            dense: true,
            contentPadding: EdgeInsets.zero,
            value: _usePrivateKey,
            onChanged: (v) => setState(() => _usePrivateKey = v),
            title: Text(
              'Вход по SSH-ключу (PEM)',
              style: GoogleFonts.inter(fontSize: 12, color: Colors.white70),
            ),
          ),
          _inputField(
            _usePrivateKey ? 'Passphrase (если есть)' : 'Password',
            _passCtrl,
            hint: '••••••••',
            obscure: true,
          ),
          if (_usePrivateKey) ...[
            const SizedBox(height: 10),
            Text('Приватный ключ PEM', style: GoogleFonts.inter(fontSize: 11, color: Colors.white60)),
            const SizedBox(height: 6),
            TextField(
              controller: _keyCtrl,
              maxLines: 4,
              style: GoogleFonts.jetBrainsMono(color: Colors.white, fontSize: 10.5),
              decoration: InputDecoration(
                hintText: '-----BEGIN OPENSSH PRIVATE KEY-----',
                hintStyle: const TextStyle(color: Colors.white24, fontSize: 10.5),
                filled: true,
                fillColor: const Color(0xFF1F2336),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.white12),
                ),
              ),
            ),
          ],
          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(_errorMessage!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _saveCurrentProfile,
                icon: const Icon(LucideIcons.key_round, size: 15),
                label: const Text('Сохранить'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white24),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _connect,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                        )
                      : const Icon(LucideIcons.zap, size: 16),
                  label: Text(_isLoading ? 'Подключение...' : 'Подключиться'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E5FF),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    textStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPublicTunnelCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF161927),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.radio, color: Color(0xFF34D399), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Публичный HTTPS-туннель (1 клик)',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Пробрасывает локальный dev-сервер в интернет (cloudflared или localhost.run).',
            style: GoogleFonts.inter(fontSize: 11.5, color: Colors.white60),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 110,
                child: _inputField('Лок. порт', _tunnelPortCtrl, hint: '8080'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: _tunnelProcessId == null
                      ? FilledButton.icon(
                          onPressed: _startPublicTunnel,
                          icon: const Icon(LucideIcons.globe, size: 15),
                          label: const Text('Открыть туннель'),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            foregroundColor: Colors.black,
                          ),
                        )
                      : FilledButton.icon(
                          onPressed: _stopPublicTunnel,
                          icon: const Icon(LucideIcons.square, size: 14),
                          label: const Text('Остановить'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            foregroundColor: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
          if (_tunnelStatus.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              _tunnelStatus,
              style: GoogleFonts.jetBrainsMono(fontSize: 11, color: Colors.white70),
            ),
          ],
          if (_publicTunnelUrl != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF0A241C),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _publicTunnelUrl!,
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 11.5,
                        color: const Color(0xFF34D399),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.copy, size: 16, color: Colors.white70),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _publicTunnelUrl!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('HTTPS-ссылка скопирована')),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.external_link, size: 16, color: Color(0xFF34D399)),
                    onPressed: () {
                      ref.read(floatingPreviewUrlProvider.notifier).state = _publicTunnelUrl!;
                      ref.read(floatingPreviewVisibleProvider.notifier).state = true;
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildExplorerView() {
    return Column(
      children: [
        if (_syncedFiles.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: const Color(0xFF102A24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Файлы в редакторе (${_syncedFiles.length}) — отправить правки обратно:',
                  style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF34D399)),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in _syncedFiles.entries)
                      ActionChip(
                        avatar: const Icon(LucideIcons.send, size: 12, color: Color(0xFF34D399)),
                        label: Text(
                          'Push ${p.basename(entry.value)}',
                          style: const TextStyle(fontSize: 11, color: Colors.white),
                        ),
                        backgroundColor: const Color(0xFF163D34),
                        onPressed: () => _pushSyncedFileBack(entry.key, entry.value),
                      ),
                  ],
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          color: const Color(0xFF161927),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(LucideIcons.arrow_up, color: Color(0xFF00E5FF), size: 18),
                onPressed: () {
                  if (_currentPath != '/' && _currentPath.isNotEmpty) {
                    final parent = _currentPath.substring(0, _currentPath.lastIndexOf('/'));
                    _navigate(parent.isEmpty ? '/' : parent);
                  }
                },
              ),
              Expanded(
                child: Text(
                  _currentPath,
                  style: GoogleFonts.jetBrainsMono(fontSize: 12, color: Colors.white70),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                tooltip: 'Новая папка',
                icon: const Icon(LucideIcons.plus, color: Colors.amberAccent, size: 17),
                onPressed: _createRemoteFolder,
              ),
              IconButton(
                tooltip: 'Загрузить файл на сервер',
                icon: const Icon(LucideIcons.send, color: Color(0xFF34D399), size: 16),
                onPressed: _uploadLocalFile,
              ),
              IconButton(
                icon: const Icon(LucideIcons.refresh_cw, color: Colors.white60, size: 16),
                onPressed: () => _navigate(_currentPath),
              ),
            ],
          ),
        ),
        if (_isLoading)
          const LinearProgressIndicator(
            color: Color(0xFF00E5FF),
            backgroundColor: Colors.transparent,
          ),
        Expanded(
          child: ListView.builder(
            itemCount: _items.length,
            itemBuilder: (context, index) {
              final item = _items[index];
              if (item.filename == '.' || item.filename == '..') {
                return const SizedBox.shrink();
              }
              final isDir = item.attr.isDirectory;
              final size = item.attr.size != null
                  ? '${(item.attr.size! / 1024).toStringAsFixed(1)} KB'
                  : '';
              final fullPath = _joinRemote(_currentPath, item.filename);
              return ListTile(
                leading: Icon(
                  isDir ? LucideIcons.folder : LucideIcons.file_code,
                  color: isDir ? Colors.amberAccent : const Color(0xFF00E5FF),
                  size: 19,
                ),
                title: Text(
                  item.filename,
                  style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
                ),
                subtitle: Text(
                  isDir ? 'Папка' : size,
                  style: GoogleFonts.inter(color: Colors.white38, fontSize: 11),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(LucideIcons.trash_2, size: 15, color: Colors.white38),
                      onPressed: () => _deleteRemoteItem(item),
                    ),
                    if (isDir)
                      const Icon(LucideIcons.chevron_right, color: Colors.white24, size: 16),
                  ],
                ),
                onTap: () {
                  if (isDir) {
                    _navigate(fullPath);
                  } else {
                    _openRemoteFileInEditor(fullPath);
                  }
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSshConsoleView() {
    const quickCmds = [
      'uname -a',
      'df -h',
      'free -m',
      'ps aux | head -n 15',
      'docker ps',
      'git status',
    ];
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              for (final cmd in quickCmds)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    label: Text(cmd, style: GoogleFonts.jetBrainsMono(fontSize: 10.5, color: Colors.cyanAccent)),
                    backgroundColor: const Color(0xFF1A2033),
                    onPressed: _runningCmd ? null : () => _runSshCommand(cmd),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0A0D14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                _sshOutput.join('\n'),
                style: GoogleFonts.jetBrainsMono(fontSize: 11.5, color: Colors.white70, height: 1.4),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _sshCmdCtrl,
                  style: GoogleFonts.jetBrainsMono(fontSize: 12.5, color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Введите команду SSH...',
                    hintStyle: const TextStyle(color: Colors.white24),
                    filled: true,
                    fillColor: const Color(0xFF181D2D),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Colors.white12),
                    ),
                  ),
                  onSubmitted: (_) => _runSshCommand(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Очистить',
                onPressed: () => setState(_sshOutput.clear),
                icon: const Icon(LucideIcons.trash_2, size: 17, color: Colors.white54),
              ),
              FilledButton(
                onPressed: _runningCmd ? null : () => _runSshCommand(),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF00E5FF),
                  foregroundColor: Colors.black,
                ),
                child: _runningCmd
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                      )
                    : const Icon(LucideIcons.play, size: 16),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTunnelsView() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF161927),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(LucideIcons.link, color: Color(0xFF00E5FF), size: 17),
                  const SizedBox(width: 8),
                  Text(
                    'SSH Local Port Forward (-L)',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _inputField('Local', _localFwdPortCtrl, hint: '8081')),
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: _inputField('Remote Host', _remoteFwdHostCtrl, hint: '127.0.0.1')),
                  const SizedBox(width: 8),
                  Expanded(child: _inputField('Port', _remoteFwdPortCtrl, hint: '8080')),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _startLocalPortForward,
                icon: const Icon(LucideIcons.plus, size: 15),
                label: const Text('Создать проброс'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF00E5FF),
                  foregroundColor: Colors.black,
                ),
              ),
              for (final fwd in _forwards) ...[
                const SizedBox(height: 8),
                ListTile(
                  dense: true,
                  tileColor: const Color(0xFF1F2438),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  title: Text(
                    'localhost:${fwd.localPort} -> ${fwd.remoteHost}:${fwd.remotePort}',
                    style: GoogleFonts.jetBrainsMono(fontSize: 11.5, color: const Color(0xFF34D399)),
                  ),
                  trailing: IconButton(
                    icon: const Icon(LucideIcons.x, size: 15, color: Colors.redAccent),
                    onPressed: () {
                      fwd.serverSocket.close();
                      setState(() => _forwards.remove(fwd));
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildPublicTunnelCard(),
      ],
    );
  }

  Widget _inputField(
    String label,
    TextEditingController ctrl, {
    String hint = '',
    bool obscure = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 10.5, color: Colors.white60)),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF1F2336),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white12),
          ),
          child: TextField(
            controller: ctrl,
            obscureText: obscure,
            style: GoogleFonts.inter(color: Colors.white, fontSize: 12.5),
            decoration: InputDecoration(
              border: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.white24, fontSize: 11.5),
            ),
          ),
        ),
      ],
    );
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/services/lsp/lsp_frame_parser.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/utils/path_mapper.dart';
import 'package:quantum_ide/core/utils/platform_utils.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';

import '../models/code_diagnostic.dart';

import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/services/runtime_service.dart';

final lspServiceProvider = Provider<LspService>((ref) {
  final lsp = LspService(ref);
  // Start the server
  lsp.start();

  ref.onDispose(() {
    lsp.dispose();
  });

  return lsp;
});

enum LspStatus { idle, starting, ready, error }

class LspStatusSnapshot {
  final LspStatus status;
  final String? serverKey;
  final String? message;

  const LspStatusSnapshot({
    required this.status,
    this.serverKey,
    this.message,
  });
}

class FileDiagnostics {
  final String path;
  final List<CodeDiagnostic> diagnostics;
  FileDiagnostics(this.path, this.diagnostics);
}

class LspService {
  final Ref ref;
  final Map<String, Process?> _processes = {};
  final Map<String, Future<bool>?> _startingServers = {};
  final Map<String, String> _runningProjectPaths = {};
  final Map<String, DateTime> _lastStartFailure = {};
  final Map<String, LspFrameParser> _frameParsers = {};
  final Map<String, bool> _binaryAvailabilityCache = {};
  int _id = 1;
  final Map<int, Completer> _pendingRequests = {};
  final StreamController<FileDiagnostics> _diagnosticController =
      StreamController.broadcast();

  final Map<String, int> _serverVersions = {};
  final Set<String> _openedDocs = {};
  final Map<String, Timer> _didChangeTimers = {};
  final Map<String, List<Map<String, dynamic>>> _lastRawDiagnostics = {};
  final Map<String, List<CodeDiagnostic>> _cachedDiagnostics = {};
  final ValueNotifier<LspStatusSnapshot> statusNotifier = ValueNotifier(
    const LspStatusSnapshot(status: LspStatus.idle),
  );

  LspService(this.ref);

  String get filesDirPath => ref.read(runtimeServiceProvider).appDirectory;
  String get initHostPath => ref.read(runtimeServiceProvider).prootCommand;
  String get fallbackProjectPath => p.join(filesDirPath, 'projects');

  Stream<FileDiagnostics> get diagnosticsStream => _diagnosticController.stream;

  String get activeProjectPath =>
      ref.read(workspaceProvider).currentPath ?? fallbackProjectPath;

  Future<bool> _isBinaryAvailable(String command) async {
    if (_binaryAvailabilityCache.containsKey(command)) {
      return _binaryAvailabilityCache[command]!;
    }

    if (!Platform.isAndroid && !Platform.isIOS) {
      try {
        final checkCmd = PlatformUtils.whichCommand;
        final result = await Process.run(checkCmd, [
          command,
        ], runInShell: Platform.isWindows);
        final available = result.exitCode == 0;
        if (available) {
          _binaryAvailabilityCache[command] = true;
          return true;
        }
      } catch (_) {}

      final hostSearchDirs = PlatformUtils.commonBinaryDirs;
      for (final dir in hostSearchDirs) {
        if (await File(p.join(dir, command)).exists() ||
            (Platform.isWindows &&
                await File(p.join(dir, '$command.cmd')).exists()) ||
            (Platform.isWindows &&
                await File(p.join(dir, '$command.exe')).exists())) {
          _binaryAvailabilityCache[command] = true;
          return true;
        }
      }
      // Not cached (see below): rechecked after in-app package installs.
      return false;
    }

    final searchDirs = [
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'usr', 'bin'),
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'usr', 'local', 'bin'),
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'bin'),
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'sbin'),
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'root', 'flutter', 'bin'),
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'root', '.local', 'bin'),
      p.join(
        filesDirPath,
        'rootfs',
        'ubuntu',
        'usr',
        'share',
        'kotlin-language-server',
        'server',
        'bin',
      ),
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'usr', 'share', 'lemminx'),
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'usr', 'share', 'jdtls'),
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'usr', 'local', 'lib', 'nodejs', 'bin'),
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'root', '.cargo', 'bin'),
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'root', 'go', 'bin'),
      p.join(
        filesDirPath,
        'rootfs',
        'ubuntu',
        'root',
        'android-sdk',
        'platform-tools',
      ),
    ];

    for (final dir in searchDirs) {
      if (await File(p.join(dir, command)).exists()) {
        _binaryAvailabilityCache[command] = true;
        return true;
      }
    }

    // Deliberately NOT cached: users install LSP packages at runtime, and a
    // cached "false" would keep the server disabled until an app restart.
    return false;
  }

  static const _extToServer = {
    'dart': 'dart',
    'js': 'ts', 'ts': 'ts', 'jsx': 'ts', 'tsx': 'ts',
    'mjs': 'ts', 'cjs': 'ts', 'mts': 'ts', 'cts': 'ts',
    'html': 'html', 'htm': 'html', 'css': 'css', 'scss': 'css', 'less': 'css',
    'yaml': 'yaml', 'yml': 'yaml',
    'json': 'json',
    'md': 'markdown', 'markdown': 'markdown',
    'java': 'java',
    'kt': 'kotlin', 'kts': 'kotlin', 'kotlin': 'kotlin',
    'xml': 'xml', 'xsd': 'xml', 'svg': 'xml', 'plist': 'xml',
    'vue': 'vue', 'php': 'php', 'py': 'python', 'pyw': 'python',
    'rs': 'rust', 'go': 'go',
    'c': 'cpp', 'cpp': 'cpp', 'cc': 'cpp', 'cxx': 'cpp',
    'h': 'cpp', 'hpp': 'cpp',
  };

  String _getServerKey(String path) =>
      _extToServer[path.split('.').last.toLowerCase()] ?? '';

  Future<void> start() async {
    // Warm-up is triggered when a workspace opens via warmUpForWorkspace().
  }

  /// Lazily warms up the appropriate LSP server in the background as soon as
  /// a project is opened, instead of waiting for the user to open the first file.
  Future<void> warmUpForWorkspace(String workspacePath) async {
    if (workspacePath.isEmpty || workspacePath == fallbackProjectPath) return;
    try {
      final pubspec = File(p.join(workspacePath, 'pubspec.yaml'));
      if (await pubspec.exists()) {
        unawaited(_ensureServerStarted('dart'));
      }
    } catch (_) {}
  }

  Future<void> _killServerProcess(String key, Process? proc) async {
    if (proc != null) {
      try {
        final pid = proc.pid;
        if (!Platform.isWindows) {
          await Process.run('pkill', [
            '-9',
            '-P',
            '$pid',
          ]).catchError((_) => ProcessResult(0, 0, '', ''));
        }
        proc.kill(ProcessSignal.sigkill);
      } catch (_) {}
    }
    if (Platform.isAndroid && key == 'dart') {
      try {
        await Process.run('pkill', [
          '-9',
          '-f',
          'language-server',
        ]).catchError((_) => ProcessResult(0, 0, '', ''));
      } catch (_) {}
    }
    // JVM servers hold workspace index locks; a previous timed-out instance
    // left running would block the fresh one from indexing/completing.
    const orphanPatterns = {
      'kotlin': 'kotlin-language-server',
      'java': 'jdtls',
      'xml': 'lemminx',
    };
    final pattern = orphanPatterns[key];
    if (Platform.isAndroid && pattern != null) {
      try {
        await Process.run('pkill', [
          '-9',
          '-f',
          pattern,
        ]).catchError((_) => ProcessResult(0, 0, '', ''));
      } catch (_) {}
    }
  }

  /// Resolves a server binary name to its absolute guest path inside the
  /// PRoot rootfs when present, so spawning does not depend on the guest
  /// shell PATH containing cargo/go/npm bin dirs. Returns null to fall
  /// back to PATH lookup by name.
  Future<String?> _resolveGuestCommand(String key, String binaryName) async {
    if (binaryName.contains('/')) return binaryName;
    const candidates = <(String, String)>[
      ('usr/local/bin', '/usr/local/bin'),
      ('usr/bin', '/usr/bin'),
      ('usr/local/lib/nodejs/bin', '/usr/local/lib/nodejs/bin'),
      ('root/.cargo/bin', '/root/.cargo/bin'),
      ('root/go/bin', '/root/go/bin'),
      ('root/.local/bin', '/root/.local/bin'),
      (
        'usr/share/kotlin-language-server/server/bin',
        '/usr/share/kotlin-language-server/server/bin',
      ),
      ('usr/share/jdtls', '/usr/share/jdtls'),
    ];
    for (final (relDir, guestDir) in candidates) {
      final hostPath = p.join(filesDirPath, 'rootfs', 'ubuntu', relDir, binaryName);
      if (await File(hostPath).exists()) {
        return '$guestDir/$binaryName';
      }
    }
    if (key == 'xml' && binaryName == 'lemminx') {
      // The release zip ships `lemminx-linux-<arch>`; find whatever binary
      // file landed in the install dir.
      final dir = Directory(
        p.join(filesDirPath, 'rootfs', 'ubuntu', 'usr', 'share', 'lemminx'),
      );
      if (await dir.exists()) {
        await for (final entity in dir.list(followLinks: false)) {
          if (entity is File &&
              p.basename(entity.path).startsWith('lemminx')) {
            return '/usr/share/lemminx/${p.basename(entity.path)}';
          }
        }
      }
    }
    return null;
  }

  Future<bool> _ensureServerStarted(String key) async {
    if (key.isEmpty) return false;
    // If server is already starting, wait for it
    if (_startingServers.containsKey(key)) {
      try {
        final success = await _startingServers[key]!;
        return success;
      } catch (_) {
        return false;
      }
    }

    final currentActivePath = activeProjectPath;
    // Never start LSP on the root /projects container directory (would scan all projects at once)
    if (currentActivePath == fallbackProjectPath || currentActivePath.isEmpty) {
      return false;
    }

    if (_processes.containsKey(key) && _processes[key] != null) {
      if (_runningProjectPaths[key] == currentActivePath) {
        return true;
      }
      debugPrint(
        'LSP: Workspace changed from ${_runningProjectPaths[key]} to $currentActivePath. Restarting $key server...',
      );
      await _killServerProcess(key, _processes[key]);
      _processes[key] = null;
      _lastStartFailure.remove(key);
    }

    // Prevent rapid re-spawn loops if server recently failed/timed out
    final lastFail = _lastStartFailure[key];
    if (lastFail != null &&
        DateTime.now().difference(lastFail).inSeconds < 45) {
      return false;
    }

    final completer = Completer<bool>();
    _startingServers[key] = completer.future;
    statusNotifier.value = LspStatusSnapshot(
      status: LspStatus.starting,
      serverKey: key,
      message: 'Запуск анализатора ($key)…',
    );

    try {
      _runningProjectPaths[key] = currentActivePath;
      final guestActivePath = PathMapper.mapToGuest(
        currentActivePath,
        filesDirPath,
      );

      const serverCommands = <String, List<String>>{
        'ts': ['typescript-language-server', '--stdio'],
        'html': ['vscode-html-language-server', '--stdio'],
        'css': ['vscode-css-language-server', '--stdio'],
        'yaml': ['yaml-language-server', '--stdio'],
        'json': ['vscode-json-language-server', '--stdio'],
        'markdown': ['marksman', 'server'],
        'java': ['jdtls'],
        'kotlin': ['kotlin-language-server'],
        'xml': ['lemminx'],
        'vue': ['vue-language-server', '--stdio'],
        'php': ['intelephense', '--stdio'],
        'python': ['pyright-langserver', '--stdio'],
        'rust': ['rust-analyzer'],
        'go': ['gopls'],
        'cpp': ['clangd'],
      };
      final commandArgs = serverCommands[key] ?? await _resolveDartLspCommand();

      final availabilityCheckBinary = key == 'dart' ? 'dart' : commandArgs[0];
      if (!await _isBinaryAvailable(availabilityCheckBinary)) {
        debugPrint(
          'LSP [$key]: Binary $availabilityCheckBinary not found. Skipping start.',
        );
        _lastStartFailure[key] = DateTime.now();
        statusNotifier.value = LspStatusSnapshot(
          status: LspStatus.error,
          serverKey: key,
          message: 'Анализатор $availabilityCheckBinary не найден',
        );
        completer.complete(false);
        return false;
      }

      // Clean up any orphaned language-server processes before spawning a new one
      await _killServerProcess(key, null);

      Process process;
      if ((Platform.isAndroid || Platform.isIOS) &&
          initHostPath.isNotEmpty &&
          await File(initHostPath).exists()) {
        debugPrint(
          'LSP: Starting $key server via init-host at $initHostPath for $guestActivePath',
        );
        final guestBinary = await _resolveGuestCommand(key, commandArgs[0]);
        final effectiveArgs = guestBinary != null
            ? [guestBinary, ...commandArgs.sublist(1)]
            : commandArgs;
        process = await Process.start('sh', [
          initHostPath,
          filesDirPath,
          guestActivePath,
          ...effectiveArgs,
        ]);
      } else {
        debugPrint(
          'LSP: Starting direct $key server: ${commandArgs.join(' ')} (cwd: $currentActivePath)',
        );
        process = await Process.start(
          commandArgs[0],
          commandArgs.sublist(1),
          workingDirectory: currentActivePath,
          runInShell: Platform.isWindows,
        );
      }

      _processes[key] = process;
      process.stdin.done.catchError((err) {
        debugPrint('LSP [$key] stdin error: $err');
      });

      process.stdout.listen((bytes) => _handleOutputBytesForServer(key, bytes));
      process.stderr.transform(utf8.decoder).listen((error) {
        debugPrint('LSP [$key] Error: $error');
      });

      try {
        final rootUri = Uri.file(guestActivePath).toString();
        // JVM servers (Kotlin/JDTLS) and Dart on mobile PRoot take well over
        // 45s to cold-start and index a Flutter project; give them a realistic budget.
        final initTimeout = (key == 'kotlin' ||
                key == 'java' ||
                (key == 'dart' && (Platform.isAndroid || Platform.isIOS)))
            ? const Duration(seconds: 120)
            : const Duration(seconds: 45);
        await _sendRequestForServer(key, 'initialize', {
          'processId': pid,
          'rootUri': rootUri,
          'workspaceFolders': [
            {'uri': rootUri, 'name': p.basename(guestActivePath)},
          ],
          'capabilities': {
            'textDocument': {
              'synchronization': {'didSave': true},
              'completion': {
                'completionItem': {'snippetSupport': true},
                'contextSupport': true,
              },
              'hover': {'contentFormat': ['markdown', 'plaintext']},
              'definition': {},
              'references': {},
              'publishDiagnostics': {'relatedInformationSupport': true},
            },
            'workspace': {
              'workspaceFolders': true,
              'configuration': true,
              'applyEdit': true,
            },
          },
          if (key == 'dart')
            'initializationOptions': {
              'onlyAnalyzeProjectsWithOpenFiles': true,
              'closingLabels': false,
              'outline': false,
              'flutterOutline': false,
            },
        }).timeout(initTimeout);

        _sendNotificationForServer(key, 'initialized', {});
        _openedDocs.removeWhere((d) => d.startsWith('$key|'));
        _lastStartFailure.remove(key);
        statusNotifier.value = LspStatusSnapshot(
          status: LspStatus.ready,
          serverKey: key,
          message: 'LSP активен ($key)',
        );
        debugPrint('LSP [$key]: Started and initialized');
        completer.complete(true);
      } catch (initErr) {
        debugPrint('LSP [$key]: Initialization request failed: $initErr');
        _lastStartFailure[key] = DateTime.now();
        statusNotifier.value = LspStatusSnapshot(
          status: LspStatus.error,
          serverKey: key,
          message: 'Ошибка инициализации LSP ($key)',
        );
        await _killServerProcess(key, process);
        _processes.remove(key);
        completer.complete(false);
      }
    } catch (e) {
      debugPrint('LSP [$key]: Failed to start: $e');
      _lastStartFailure[key] = DateTime.now();
      statusNotifier.value = LspStatusSnapshot(
        status: LspStatus.error,
        serverKey: key,
        message: 'Не удалось запустить LSP ($key)',
      );
      completer.complete(false);
    } finally {
      _startingServers.remove(key);
    }
    return completer.future;
  }

  void _handleOutputBytesForServer(String key, List<int> bytes) {
    final parser = _frameParsers.putIfAbsent(key, LspFrameParser.new);
    final payloads = parser.addBytes(bytes);
    for (final jsonContent in payloads) {
      unawaited(_decodeAndDispatch(key, jsonContent));
    }
  }

  Future<void> _decodeAndDispatch(String key, String jsonContent) async {
    try {
      // Offload large LSP payloads (e.g. workspace symbols or big diagnostics)
      // to a background isolate to keep UI frames smooth.
      final dynamic json = jsonContent.length > 16384
          ? await Isolate.run(() => jsonDecode(jsonContent))
          : jsonDecode(jsonContent);
      if (json is Map<String, dynamic>) {
        _handleMessage(json);
      }
    } catch (e) {
      debugPrint('LSP [$key]: Failed to parse JSON-RPC content: $e');
    }
  }

  void _handleMessage(Map<String, dynamic> json) {
    if (json.containsKey('id')) {
      final id = json['id'] as int;
      final completer = _pendingRequests.remove(id);
      if (completer != null) {
        completer.complete(json['result']);
      }
    } else if (json.containsKey('method')) {
      final method = json['method'] as String;
      if (method == 'textDocument/publishDiagnostics') {
        _handleDiagnostics(json['params']);
      }
    }
  }

  void _handleDiagnostics(Map<String, dynamic> params) {
    final uriStr = params['uri'];
    final rawList = params['diagnostics'];
    if (uriStr is! String || rawList is! List) return;
    final guestUri = Uri.parse(uriStr);
    final guestPath = guestUri.toFilePath();

    // Map back to host path
    final hostPath = PathMapper.mapToHost(
      guestPath,
      filesDirPath,
      activeWorkspacePath: activeProjectPath,
    );

    final cappedJson = rawList.length > 200 ? rawList.take(200) : rawList;

    _lastRawDiagnostics[hostPath] = [
      for (final item in cappedJson)
        if (item is Map) Map<String, dynamic>.from(item),
    ];

    final diagnostics = <CodeDiagnostic>[];
    for (final d in cappedJson) {
      if (d is! Map) continue;
      final range = d['range'];
      if (range is! Map) continue;
      final start = range['start'];
      final end = range['end'];
      if (start is! Map || end is! Map) continue;

      final startLine = ((start['line'] as num?)?.toInt() ?? 0).clamp(0, 1 << 30);
      final endLine = ((end['line'] as num?)?.toInt() ?? startLine).clamp(0, 1 << 30);
      final startChar = ((start['character'] as num?)?.toInt() ?? 0).clamp(0, 1 << 30);
      var endChar = ((end['character'] as num?)?.toInt() ?? startChar + 1).clamp(0, 1 << 30);
      // CodeLineRange is single-line: when a diagnostic spans multiple lines,
      // `end.character` belongs to `endLine` and can be smaller than `startChar`.
      if (endLine != startLine || endChar <= startChar) {
        endChar = startChar + 1;
      }

      // LSP `severity` is optional (1=Error, 2=Warning, 3=Info, 4=Hint).
      final rawSeverity = d['severity'];
      final severity = rawSeverity is num ? rawSeverity.toInt() : 3;
      final message = d['message']?.toString() ?? '';
      if (message.isEmpty) continue;

      diagnostics.add(CodeDiagnostic(
        range: CodeLineRange(
          index: startLine,
          start: startChar,
          end: endChar,
        ),
        message: message,
        severity: _mapSeverity(severity),
      ));
    }

    final normalizedHostPath = p.normalize(hostPath);
    _cachedDiagnostics[normalizedHostPath] = diagnostics;
    _diagnosticController.add(FileDiagnostics(hostPath, diagnostics));
  }

  CodeDiagnosticSeverity _mapSeverity(int severity) {
    switch (severity) {
      case 1:
        return CodeDiagnosticSeverity.error;
      case 2:
        return CodeDiagnosticSeverity.warning;
      default:
        return CodeDiagnosticSeverity.hint;
    }
  }

  void _writeLspMessage(String key, Map<String, dynamic> payload) {
    final process = _processes[key];
    if (process == null) throw StateError('No active LSP process for $key');
    final bytes = utf8.encode(jsonEncode(payload));
    process.stdin.write('Content-Length: ${bytes.length}\r\n\r\n');
    process.stdin.add(bytes);
  }

  Future<dynamic> _sendRequestForServer(
    String key,
    String method,
    Map<String, dynamic> params,
  ) {
    final id = _id++;
    final completer = Completer();
    _pendingRequests[id] = completer;

    if (_processes[key] != null) {
      try {
        _writeLspMessage(key, {
          'jsonrpc': '2.0',
          'id': id,
          'method': method,
          'params': params,
        });
      } catch (e) {
        debugPrint('LSP [$key]: Failed to write request to stdin: $e');
        completer.complete(null);
      }
    } else {
      completer.complete(null);
    }
    return completer.future;
  }

  void _sendNotificationForServer(
    String key,
    String method,
    Map<String, dynamic> params,
  ) {
    if (_processes[key] == null) return;
    try {
      _writeLspMessage(key, {
        'jsonrpc': '2.0',
        'method': method,
        'params': params,
      });
    } catch (e) {
      debugPrint('LSP [$key]: Failed to write notification to stdin: $e');
    }
  }

  static const _languageIds = {
    'ts': 'typescript',
    'html': 'html',
    'css': 'css',
    'yaml': 'yaml',
    'json': 'json',
    'markdown': 'markdown',
    'vue': 'vue',
    'php': 'php',
    'python': 'python',
    'java': 'java',
    'kotlin': 'kotlin',
    'xml': 'xml',
    'rust': 'rust',
    'go': 'go',
    'cpp': 'cpp',
  };

  String _getLanguageId(String key) => _languageIds[key] ?? 'dart';

  Future<void> onFileOpened(String path, String content) async {
    final key = _getServerKey(path);
    if (!await _ensureServerStarted(key)) return;

    final guestPath = PathMapper.mapToGuest(path, filesDirPath);
    final uri = Uri.file(guestPath).toString();
    final docKey = '$key|$uri';

    if (_openedDocs.contains(docKey)) {
      // Already open on this server instance: a second didOpen is rejected
      // or ignored by several servers; send a full-text didChange instead.
      _serverVersions[path] = (_serverVersions[path] ?? 1) + 1;
      _sendNotificationForServer(key, 'textDocument/didChange', {
        'textDocument': {'uri': uri, 'version': _serverVersions[path]},
        'contentChanges': [
          {'text': content},
        ],
      });
      return;
    }

    _serverVersions[path] = 1;
    _openedDocs.add(docKey);
    _sendNotificationForServer(key, 'textDocument/didOpen', {
      'textDocument': {
        'uri': uri,
        'languageId': _getLanguageId(key),
        'version': _serverVersions[path],
        'text': content,
      },
    });
  }

  Future<int> _dartLspHeapMb() async {
    try {
      final meminfo = File('/proc/meminfo');
      if (await meminfo.exists()) {
        for (final line in await meminfo.readAsLines()) {
          if (line.startsWith('MemTotal:')) {
            final kb = int.tryParse(line.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
            final mb = kb ~/ 1024;
            if (mb > 0 && mb < 3500) return 256;
            if (mb < 6000) return 384;
            if (mb < 7000) return 768;
            return 1024;
          }
        }
      }
    } catch (_) {}
    return 384;
  }

  Future<List<String>> _resolveDartLspCommand() async {
    final heapMb = await _dartLspHeapMb();
    if (Platform.isAndroid || Platform.isIOS) {
      final hostDartSdkBin = p.join(
        filesDirPath,
        'rootfs',
        'ubuntu',
        'root',
        'flutter',
        'bin',
        'cache',
        'dart-sdk',
        'bin',
      );
      final hostAot = File(p.join(hostDartSdkBin, 'dartaotruntime'));
      final hostSnapshot = File(
        p.join(
          hostDartSdkBin,
          'snapshots',
          'analysis_server_aot.dart.snapshot',
        ),
      );
      if (await hostAot.exists() && await hostSnapshot.exists()) {
        return [
          '/root/flutter/bin/cache/dart-sdk/bin/dartaotruntime',
          '--old_gen_heap_size=$heapMb',
          '/root/flutter/bin/cache/dart-sdk/bin/snapshots/analysis_server_aot.dart.snapshot',
          '--lsp',
        ];
      }
    }
    return [
      'dart',
      '--old_gen_heap_size=$heapMb',
      'language-server',
      '--protocol=lsp',
    ];
  }

  Future<void> onFileChanged(String path, String content) async {
    final key = _getServerKey(path);
    _didChangeTimers[path]?.cancel();
    _didChangeTimers[path] = Timer(const Duration(milliseconds: 180), () async {
      _didChangeTimers.remove(path);
      if (!await _ensureServerStarted(key)) return;

      final guestPath = PathMapper.mapToGuest(path, filesDirPath);
      if (!_openedDocs.contains('$key|${Uri.file(guestPath)}')) {
        // Never opened on this server instance (restarted meanwhile):
        // didChange would be dropped, so open it properly first.
        unawaited(onFileOpened(path, content));
        return;
      }

      _serverVersions[path] = (_serverVersions[path] ?? 1) + 1;
      _sendNotificationForServer(key, 'textDocument/didChange', {
        'textDocument': {
          'uri': Uri.file(guestPath).toString(),
          'version': _serverVersions[path],
        },
        'contentChanges': [
          {'text': content},
        ],
      });
    });
  }

  Future<List<Location>> getDefinition(
    String path,
    int line,
    int column,
  ) async {
    final key = _getServerKey(path);
    if (!await _ensureServerStarted(key)) return [];

    final guestPath = PathMapper.mapToGuest(path, filesDirPath);

    final result = await _sendRequestForServer(key, 'textDocument/definition', {
      'textDocument': {'uri': Uri.file(guestPath).toString()},
      'position': {'line': line, 'character': column},
    });

    if (result == null) return [];

    List<Location> locations = [];
    if (result is List) {
      locations = result.map((l) => _parseLocation(l)).toList();
    } else {
      locations = [_parseLocation(result)];
    }

    return locations.map((loc) {
      final guestUri = Uri.parse(loc.uri);
      if (guestUri.scheme == 'file') {
        final hostPath = PathMapper.mapToHost(
          guestUri.toFilePath(),
          filesDirPath,
          activeWorkspacePath: activeProjectPath,
        );
        return Location(uri: Uri.file(hostPath).toString(), range: loc.range);
      }
      return loc;
    }).toList();
  }

  Future<List<CompletionItem>> getCompletions(
    String path,
    int line,
    int column,
  ) async {
    final key = _getServerKey(path);
    if (!await _ensureServerStarted(key)) return [];

    final guestPath = PathMapper.mapToGuest(path, filesDirPath);

    final result = await _sendRequestForServer(key, 'textDocument/completion', {
      'textDocument': {'uri': Uri.file(guestPath).toString()},
      'position': {'line': line, 'character': column},
    });

    if (result == null) return [];

    List<dynamic> items = [];
    if (result is List) {
      items = result;
    } else if (result is Map && result.containsKey('items')) {
      items = result['items'] as List;
    }

    return items.map((item) {
      final map = item as Map<String, dynamic>;
      final label = map['label']?.toString() ?? '';
      String? documentation;
      if (map['documentation'] is String) {
        documentation = map['documentation'];
      } else if (map['documentation'] is Map) {
        documentation = (map['documentation'] as Map)['value'];
      }

      return CompletionItem(
        label: label,
        insertText: map['insertText']?.toString(),
        kind: (map['kind'] as num?)?.toInt(),
        detail: map['detail']?.toString(),
        documentation: documentation,
      );
    }).toList();
  }

  Future<Hover?> getHover(String path, int line, int column) async {
    final key = _getServerKey(path);
    if (!await _ensureServerStarted(key)) return null;

    final guestPath = PathMapper.mapToGuest(path, filesDirPath);

    final result = await _sendRequestForServer(key, 'textDocument/hover', {
      'textDocument': {'uri': Uri.file(guestPath).toString()},
      'position': {'line': line, 'character': column},
    });

    if (result == null || result is! Map) return null;

    final map = result as Map<String, dynamic>;
    String contents = '';

    final rawContents = map['contents'];
    if (rawContents is String) {
      contents = rawContents;
    } else if (rawContents is List) {
      contents = rawContents
          .map((c) {
            if (c is String) return c;
            if (c is Map && c.containsKey('value')) return c['value'];
            return '';
          })
          .join('\n');
    } else if (rawContents is Map && rawContents.containsKey('value')) {
      contents = rawContents['value'];
    }

    Range? range;
    if (map.containsKey('range')) {
      range = Range(
        start: Position(
          line: map['range']['start']['line'],
          character: map['range']['start']['character'],
        ),
        end: Position(
          line: map['range']['end']['line'],
          character: map['range']['end']['character'],
        ),
      );
    }

    return Hover(contents: contents, range: range);
  }

  Future<List<Location>> getReferences(
    String path,
    int line,
    int column,
  ) async {
    final key = _getServerKey(path);
    if (!await _ensureServerStarted(key)) return [];

    final guestPath = PathMapper.mapToGuest(path, filesDirPath);

    final result = await _sendRequestForServer(key, 'textDocument/references', {
      'textDocument': {'uri': Uri.file(guestPath).toString()},
      'position': {'line': line, 'character': column},
      'context': {'includeDeclaration': true},
    });

    if (result == null || result is! List) return [];

    return result.map((l) {
      final loc = _parseLocation(l as Map<String, dynamic>);
      final guestUri = Uri.parse(loc.uri);
      if (guestUri.scheme == 'file') {
        final hostPath = PathMapper.mapToHost(
          guestUri.toFilePath(),
          filesDirPath,
          activeWorkspacePath: activeProjectPath,
        );
        return Location(uri: Uri.file(hostPath).toString(), range: loc.range);
      }
      return loc;
    }).toList();
  }

  Future<List<DocumentSymbol>> getDocumentSymbols(String path) async {
    final key = _getServerKey(path);
    if (!await _ensureServerStarted(key)) return [];

    final guestPath = PathMapper.mapToGuest(path, filesDirPath);

    final result = await _sendRequestForServer(
      key,
      'textDocument/documentSymbol',
      {
        'textDocument': {'uri': Uri.file(guestPath).toString()},
      },
    );

    if (result == null || result is! List) return [];

    return result.map((s) {
      final map = s as Map<String, dynamic>;
      return DocumentSymbol(
        name: map['name'] as String? ?? '',
        kind: map['kind'] as int? ?? 0,
        range: Range(
          start: Position(
            line: map['range']['start']['line'] as int? ?? 0,
            character: map['range']['start']['character'] as int? ?? 0,
          ),
          end: Position(
            line: map['range']['end']['line'] as int? ?? 0,
            character: map['range']['end']['character'] as int? ?? 0,
          ),
        ),
        children: map['children'] != null
            ? (map['children'] as List).map((c) {
                final childMap = c as Map<String, dynamic>;
                return DocumentSymbol(
                  name: childMap['name'] as String? ?? '',
                  kind: childMap['kind'] as int? ?? 0,
                  range: Range(
                    start: Position(
                      line: childMap['range']['start']['line'] as int? ?? 0,
                      character:
                          childMap['range']['start']['character'] as int? ?? 0,
                    ),
                    end: Position(
                      line: childMap['range']['end']['line'] as int? ?? 0,
                      character:
                          childMap['range']['end']['character'] as int? ?? 0,
                    ),
                  ),
                );
              }).toList()
            : null,
      );
    }).toList();
  }

  Future<List<CodeAction>> getCodeActions(
    String path,
    int startLine,
    int startColumn,
    int endLine,
    int endColumn,
  ) async {
    final key = _getServerKey(path);
    if (!await _ensureServerStarted(key)) return [];

    final guestPath = PathMapper.mapToGuest(path, filesDirPath);

    final rawDiags = _lastRawDiagnostics[path] ?? const <Map<String, dynamic>>[];
    final matchingDiags = <Map<String, dynamic>>[];
    for (final d in rawDiags) {
      final range = d['range'];
      if (range is Map) {
        final ds = (range['start'] is Map ? range['start']['line'] : null) as num?;
        final de = (range['end'] is Map ? range['end']['line'] : null) as num?;
        if (ds != null && de != null) {
          if (de.toInt() >= startLine && ds.toInt() <= endLine) {
            matchingDiags.add(d);
          }
        }
      }
    }

    final result = await _sendRequestForServer(key, 'textDocument/codeAction', {
      'textDocument': {'uri': Uri.file(guestPath).toString()},
      'range': {
        'start': {'line': startLine, 'character': startColumn},
        'end': {'line': endLine, 'character': endColumn},
      },
      'context': {'diagnostics': matchingDiags},
    });

    if (result == null || result is! List) return [];

    return result.map((a) {
      final map = a as Map<String, dynamic>;
      return CodeAction(
        title: map['title'] as String? ?? '',
        kind: map['kind'] as String?,
        command: map['command'] is Map
            ? Map<String, dynamic>.from(map['command'] as Map)
            : null,
        edit: map['edit'] is Map
            ? Map<String, dynamic>.from(map['edit'] as Map)
            : null,
      );
    }).toList();
  }

  /// Resolves incoming/outgoing call hierarchy via LSP 3.16 (`prepareCallHierarchy`
  /// + `callHierarchy/incomingCalls` / `callHierarchy/outgoingCalls`).
  Future<List<Map<String, dynamic>>> getCallHierarchy(
    String path,
    int line,
    int column, {
    String direction = 'both',
  }) async {
    final key = _getServerKey(path);
    if (!await _ensureServerStarted(key)) return const [];
    final guestPath = PathMapper.mapToGuest(path, filesDirPath);
    try {
      final prepared = await _sendRequestForServer(
        key,
        'textDocument/prepareCallHierarchy',
        {
          'textDocument': {'uri': Uri.file(guestPath).toString()},
          'position': {'line': line, 'character': column},
        },
      );
      if (prepared is! List || prepared.isEmpty) return const [];
      final rootItem = prepared.first;
      if (rootItem is! Map) return const [];

      final out = <Map<String, dynamic>>[];

      String hostFileFromItem(Map item) {
        final rawUri = item['uri']?.toString() ?? '';
        if (rawUri.isEmpty) return '';
        try {
          final parsed = Uri.parse(rawUri);
          return PathMapper.mapToHost(
            parsed.toFilePath(),
            filesDirPath,
            activeWorkspacePath: activeProjectPath,
          );
        } catch (_) {
          return rawUri;
        }
      }

      int lineFromItem(Map item) {
        final range = item['selectionRange'] ?? item['range'];
        if (range is Map && range['start'] is Map) {
          return ((range['start']['line'] as num?)?.toInt() ?? 0) + 1;
        }
        return 1;
      }

      if (direction == 'incoming' || direction == 'both') {
        final inc = await _sendRequestForServer(
          key,
          'callHierarchy/incomingCalls',
          {'item': rootItem},
        );
        if (inc is List) {
          for (final entry in inc.take(30)) {
            if (entry is Map && entry['from'] is Map) {
              final from = entry['from'] as Map;
              out.add({
                'direction': 'incoming',
                'name': from['name']?.toString() ?? '',
                'detail': from['detail']?.toString() ?? '',
                'file': hostFileFromItem(from),
                'line': lineFromItem(from),
              });
            }
          }
        }
      }

      if (direction == 'outgoing' || direction == 'both') {
        final outg = await _sendRequestForServer(
          key,
          'callHierarchy/outgoingCalls',
          {'item': rootItem},
        );
        if (outg is List) {
          for (final entry in outg.take(30)) {
            if (entry is Map && entry['to'] is Map) {
              final to = entry['to'] as Map;
              out.add({
                'direction': 'outgoing',
                'name': to['name']?.toString() ?? '',
                'detail': to['detail']?.toString() ?? '',
                'file': hostFileFromItem(to),
                'line': lineFromItem(to),
              });
            }
          }
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// Apply workspace edits (used by rename and format operations)
  Future<void> applyWorkspaceEdit(Map<String, dynamic> workspaceEdit) async {
    final changes = workspaceEdit['changes'] as Map<String, dynamic>?;
    if (changes != null) {
      for (final entry in changes.entries) {
        final uriStr = entry.key;
        final guestUri = Uri.parse(uriStr);
        final guestPath = guestUri.toFilePath();
        final hostPath = PathMapper.mapToHost(
          guestPath,
          filesDirPath,
          activeWorkspacePath: activeProjectPath,
        );

        final edits = entry.value as List;
        _applyTextEdits(hostPath, edits);
      }
    }

    final documentChanges = workspaceEdit['documentChanges'] as List?;
    if (documentChanges != null) {
      for (final change in documentChanges) {
        final changeMap = change as Map<String, dynamic>;
        if (changeMap.containsKey('textDocument')) {
          final textDocument =
              changeMap['textDocument'] as Map<String, dynamic>;
          final uri = textDocument['uri'] as String;
          final guestUri = Uri.parse(uri);
          final guestPath = guestUri.toFilePath();
          final hostPath = PathMapper.mapToHost(
            guestPath,
            filesDirPath,
            activeWorkspacePath: activeProjectPath,
          );

          if (changeMap.containsKey('edits')) {
            final edits = changeMap['edits'] as List;
            _applyTextEdits(hostPath, edits);
          }
        }
      }
    }
  }

  void _applyTextEdits(String filePath, List<dynamic> edits) {
    // Notify editor to apply these edits
    final editor = ref.read(editorProvider.notifier);
    editor.applyLSPEdits(filePath, edits);
  }

  Future<void> rename(String path, int line, int column, String newName) async {
    final key = _getServerKey(path);
    if (!await _ensureServerStarted(key)) return;

    final guestPath = PathMapper.mapToGuest(path, filesDirPath);

    final result = await _sendRequestForServer(key, 'textDocument/rename', {
      'textDocument': {'uri': Uri.file(guestPath).toString()},
      'position': {'line': line, 'character': column},
      'newName': newName,
    });

    if (result == null) return;
    await applyWorkspaceEdit(result as Map<String, dynamic>);
    debugPrint('LSP: Rename completed for $newName');
  }

  Future<List<TextEdit>> format(String path) async {
    final key = _getServerKey(path);
    if (!await _ensureServerStarted(key)) return [];

    final guestPath = PathMapper.mapToGuest(path, filesDirPath);

    final result = await _sendRequestForServer(key, 'textDocument/formatting', {
      'textDocument': {'uri': Uri.file(guestPath).toString()},
      'options': {'tabSize': 2, 'insertSpaces': true},
    });

    if (result == null || result is! List) return [];

    final edits = result.map((edit) {
      final map = edit as Map<String, dynamic>;
      return TextEdit(
        range: Range(
          start: Position(
            line: map['range']['start']['line'] as int,
            character: map['range']['start']['character'] as int,
          ),
          end: Position(
            line: map['range']['end']['line'] as int,
            character: map['range']['end']['character'] as int,
          ),
        ),
        newText: map['newText'] as String,
      );
    }).toList();

    _applyTextEdits(
      path,
      edits
          .map(
            (e) => {
              'range': {
                'start': {
                  'line': e.range.start.line,
                  'character': e.range.start.character,
                },
                'end': {
                  'line': e.range.end.line,
                  'character': e.range.end.character,
                },
              },
              'newText': e.newText,
            },
          )
          .toList(),
    );

    debugPrint('LSP: Formatting applied ${edits.length} edits');
    return edits;
  }

  Location _parseLocation(Map<String, dynamic> json) {
    return Location(
      uri: json['uri'],
      range: Range(
        start: Position(
          line: json['range']['start']['line'],
          character: json['range']['start']['character'],
        ),
        end: Position(
          line: json['range']['end']['line'],
          character: json['range']['end']['character'],
        ),
      ),
    );
  }

  /// Returns whether an LSP server is currently running for the given file path.
  bool isServerRunningForFile(String path) {
    final key = _getServerKey(path);
    return _processes[key] != null;
  }

  /// Synchronous snapshot of the latest LSP diagnostics published for [path].
  List<CodeDiagnostic> getCachedDiagnostics(String path) {
    return List.unmodifiable(
      _cachedDiagnostics[p.normalize(path)] ?? const <CodeDiagnostic>[],
    );
  }

  Future<List<CodeDiagnostic>> getDiagnostics(String path) async {
    return getCachedDiagnostics(path);
  }

  /// Stops all running LSP server processes (e.g., on workspace switch)
  /// without closing [diagnosticsStream] so listeners remain active.
  void stop() {
    for (final entry in _processes.entries) {
      _killServerProcess(entry.key, entry.value);
    }
    _processes.clear();
    _startingServers.clear();
    _runningProjectPaths.clear();
    _lastStartFailure.clear();
    _frameParsers.clear();
    for (final completer in _pendingRequests.values) {
      if (!completer.isCompleted) completer.complete(null);
    }
    _pendingRequests.clear();
    _serverVersions.clear();
    _openedDocs.clear();
    _lastRawDiagnostics.clear();
    _cachedDiagnostics.clear();
    for (final timer in _didChangeTimers.values) {
      timer.cancel();
    }
    _didChangeTimers.clear();
    statusNotifier.value = const LspStatusSnapshot(status: LspStatus.idle);
  }

  /// Permanently shuts down the service and closes the diagnostic stream.
  void dispose() {
    stop();
    statusNotifier.dispose();
    if (!_diagnosticController.isClosed) _diagnosticController.close();
  }
}

class Position {
  final int line;
  final int character;
  const Position({required this.line, required this.character});
}

class Range {
  final Position start;
  final Position end;
  const Range({required this.start, required this.end});
}

class TextEdit {
  final Range range;
  final String newText;
  const TextEdit({required this.range, required this.newText});
}

class Location {
  final String uri;
  final Range range;
  const Location({required this.uri, required this.range});
}

class CompletionItem {
  final String label;
  final String? insertText;
  final int? kind;
  final String? detail;
  final String? documentation;

  CompletionItem({
    required this.label,
    this.insertText,
    this.kind,
    this.detail,
    this.documentation,
  });
}

class Hover {
  final String contents;
  final Range? range;
  Hover({required this.contents, this.range});
}

class TextDocumentIdentifier {
  final String uri;
  const TextDocumentIdentifier({required this.uri});
}

class DocumentSymbol {
  final String name;
  final int kind;
  final Range range;
  final List<DocumentSymbol>? children;

  const DocumentSymbol({
    required this.name,
    required this.kind,
    required this.range,
    this.children,
  });
}

class CodeAction {
  final String title;
  final String? kind;
  final Map<String, dynamic>? command;
  final Map<String, dynamic>? edit;

  const CodeAction({required this.title, this.kind, this.command, this.edit});
}

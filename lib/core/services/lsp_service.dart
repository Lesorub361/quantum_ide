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

import 'package:re_editor/re_editor.dart';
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
  final Map<String, Timer> _didChangeTimers = {};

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
      _binaryAvailabilityCache[command] = false;
      return false;
    }

    final searchDirs = [
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'usr', 'bin'),
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'usr', 'local', 'bin'),
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'bin'),
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'sbin'),
      p.join(filesDirPath, 'rootfs', 'ubuntu', 'root', 'flutter', 'bin'),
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

    _binaryAvailabilityCache[command] = false;
    return false;
  }

  String _getServerKey(String path) {
    final ext = path.split('.').last.toLowerCase();
    if (ext == 'dart') return 'dart';
    if (ext == 'js' || ext == 'ts' || ext == 'jsx' || ext == 'tsx') return 'ts';
    if (ext == 'html') return 'html';
    if (ext == 'css') return 'css';
    if (ext == 'yaml' || ext == 'yml') return 'yaml';
    if (ext == 'json') return 'json';
    if (ext == 'md' || ext == 'markdown') return 'markdown';
    if (ext == 'java') return 'java';
    if (ext == 'kt' || ext == 'kotlin') return 'kotlin';
    if (ext == 'vue') return 'vue';
    if (ext == 'php') return 'php';
    if (ext == 'py') return 'python';
    if (ext == 'rs') return 'rust';
    if (ext == 'go') return 'go';
    if (ext == 'c' || ext == 'cpp' || ext == 'h' || ext == 'hpp') return 'cpp';
    return '';
  }

  Future<void> start() async {
    // Dart server is started lazily on first file open via onFileOpened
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

    try {
      _runningProjectPaths[key] = currentActivePath;
      final guestActivePath = PathMapper.mapToGuest(
        currentActivePath,
        filesDirPath,
      );

      final List<String> commandArgs;
      if (key == 'ts') {
        commandArgs = ['typescript-language-server', '--stdio'];
      } else if (key == 'html') {
        commandArgs = ['vscode-html-language-server', '--stdio'];
      } else if (key == 'css') {
        commandArgs = ['vscode-css-language-server', '--stdio'];
      } else if (key == 'yaml') {
        commandArgs = ['yaml-language-server', '--stdio'];
      } else if (key == 'json') {
        commandArgs = ['vscode-json-language-server', '--stdio'];
      } else if (key == 'markdown') {
        commandArgs = ['marksman', 'server'];
      } else if (key == 'java') {
        commandArgs = ['jdtls'];
      } else if (key == 'kotlin') {
        commandArgs = ['kotlin-language-server'];
      } else if (key == 'vue') {
        commandArgs = ['vue-language-server', '--stdio'];
      } else if (key == 'php') {
        commandArgs = ['intelephense', '--stdio'];
      } else if (key == 'python') {
        commandArgs = ['pyright-langserver', '--stdio'];
      } else if (key == 'rust') {
        commandArgs = ['rust-analyzer'];
      } else if (key == 'go') {
        commandArgs = ['gopls'];
      } else if (key == 'cpp') {
        commandArgs = ['clangd'];
      } else {
        commandArgs = await _resolveDartLspCommand();
      }

      final availabilityCheckBinary = key == 'dart' ? 'dart' : commandArgs[0];
      if (!await _isBinaryAvailable(availabilityCheckBinary)) {
        debugPrint(
          'LSP [$key]: Binary $availabilityCheckBinary not found. Skipping start.',
        );
        _lastStartFailure[key] = DateTime.now();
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
        process = await Process.start('sh', [
          initHostPath,
          filesDirPath,
          guestActivePath,
          ...commandArgs,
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
        await _sendRequestForServer(key, 'initialize', {
          'processId': pid,
          'rootUri': Uri.file(guestActivePath).toString(),
          'capabilities': {},
        }).timeout(const Duration(seconds: 45));

        _sendNotificationForServer(key, 'initialized', {});
        _lastStartFailure.remove(key);
        debugPrint('LSP [$key]: Started and initialized');
        completer.complete(true);
      } catch (initErr) {
        debugPrint('LSP [$key]: Initialization request failed: $initErr');
        _lastStartFailure[key] = DateTime.now();
        await _killServerProcess(key, process);
        _processes.remove(key);
        completer.complete(false);
      }
    } catch (e) {
      debugPrint('LSP [$key]: Failed to start: $e');
      _lastStartFailure[key] = DateTime.now();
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
    final uriStr = params['uri'] as String;
    final guestUri = Uri.parse(uriStr);
    final guestPath = guestUri.toFilePath();

    // Map back to host path
    final hostPath = PathMapper.mapToHost(
      guestPath,
      filesDirPath,
      activeWorkspacePath: activeProjectPath,
    );

    final diagnosticsJson = params['diagnostics'] as List;

    final diagnostics = diagnosticsJson.map((d) {
      final start = d['range']['start'];
      final end = d['range']['end'];
      final severity = d['severity'] as int;

      return CodeDiagnostic(
        range: CodeLineRange(
          index: start['line'] as int,
          start: start['character'] as int,
          end: end['character'] as int,
        ),
        message: d['message'] as String,
        severity: _mapSeverity(severity),
      );
    }).toList();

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

  Future<dynamic> _sendRequestForServer(
    String key,
    String method,
    Map<String, dynamic> params,
  ) {
    final id = _id++;
    final completer = Completer();
    _pendingRequests[id] = completer;

    final message = jsonEncode({
      'jsonrpc': '2.0',
      'id': id,
      'method': method,
      'params': params,
    });

    final process = _processes[key];
    if (process != null) {
      try {
        final messageBytes = utf8.encode(message);
        process.stdin.write('Content-Length: ${messageBytes.length}\r\n\r\n');
        process.stdin.add(messageBytes);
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
    final message = jsonEncode({
      'jsonrpc': '2.0',
      'method': method,
      'params': params,
    });

    final process = _processes[key];
    try {
      final messageBytes = utf8.encode(message);
      process?.stdin.write('Content-Length: ${messageBytes.length}\r\n\r\n');
      process?.stdin.add(messageBytes);
    } catch (e) {
      debugPrint('LSP [$key]: Failed to write notification to stdin: $e');
    }
  }

  String _getLanguageId(String key) {
    switch (key) {
      case 'ts':
        return 'typescript';
      case 'html':
        return 'html';
      case 'css':
        return 'css';
      case 'yaml':
        return 'yaml';
      case 'json':
        return 'json';
      case 'markdown':
        return 'markdown';
      case 'vue':
        return 'vue';
      case 'php':
        return 'php';
      case 'python':
        return 'python';
      case 'java':
        return 'java';
      case 'kotlin':
        return 'kotlin';
      case 'rust':
        return 'rust';
      case 'go':
        return 'go';
      case 'cpp':
        return 'cpp';
      default:
        return 'dart';
    }
  }

  Future<void> onFileOpened(String path, String content) async {
    final key = _getServerKey(path);
    if (!await _ensureServerStarted(key)) return;

    final guestPath = PathMapper.mapToGuest(path, filesDirPath);

    _serverVersions[path] = 1;
    _sendNotificationForServer(key, 'textDocument/didOpen', {
      'textDocument': {
        'uri': Uri.file(guestPath).toString(),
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
      String? documentation;
      if (map['documentation'] is String) {
        documentation = map['documentation'];
      } else if (map['documentation'] is Map) {
        documentation = (map['documentation'] as Map)['value'];
      }

      return CompletionItem(
        label: map['label'] as String,
        insertText: map['insertText'] as String?,
        kind: map['kind'] as int?,
        detail: map['detail'] as String?,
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

    final result = await _sendRequestForServer(key, 'textDocument/codeAction', {
      'textDocument': {'uri': Uri.file(guestPath).toString()},
      'range': {
        'start': {'line': startLine, 'character': startColumn},
        'end': {'line': endLine, 'character': endColumn},
      },
      'context': {'diagnostics': []},
    });

    if (result == null || result is! List) return [];

    return result.map((a) {
      final map = a as Map<String, dynamic>;
      return CodeAction(
        title: map['title'] as String? ?? '',
        kind: map['kind'] as String?,
        command: map['command'] as Map<String, dynamic>?,
      );
    }).toList();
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

  Future<List<CodeDiagnostic>> getDiagnostics(String path) async {
    return [];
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
    for (final timer in _didChangeTimers.values) {
      timer.cancel();
    }
    _didChangeTimers.clear();
  }

  /// Permanently shuts down the service and closes the diagnostic stream.
  void dispose() {
    stop();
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

  const CodeAction({required this.title, this.kind, this.command});
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/utils/platform_utils.dart';

/// Lightweight loopback-only MCP Streamable HTTP bridge exposing Quantum IDE's
/// built-in workspace tools (project info, file tree, read/write, code search,
/// git status) to external CLI agents (`agy`, `claude`, `gemini`, `opencode`).
class CliBuiltinMcpBridge {
  CliBuiltinMcpBridge._();
  static final CliBuiltinMcpBridge instance = CliBuiltinMcpBridge._();

  HttpServer? _server;
  String _token = '';
  String _workspace = '';

  bool get isRunning => _server != null;
  int? get port => _server?.port;
  String get endpointUrl =>
      _server == null ? '' : 'http://127.0.0.1:${_server!.port}/mcp';
  String get authToken => _token;

  static String _generateToken() {
    final rng = Random.secure();
    final bytes = List<int>.generate(24, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Starts (or updates the active workspace for) the loopback MCP server.
  Future<String> ensureRunning({required String workspace}) async {
    _workspace = workspace.trim();
    if (_server != null) return endpointUrl;
    _token = _generateToken();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    unawaited(_serveLoop(server));
    return endpointUrl;
  }

  Future<void> stop() async {
    final s = _server;
    _server = null;
    if (s != null) {
      await s.close(force: true);
    }
  }

  Future<void> _serveLoop(HttpServer server) async {
    await for (final req in server) {
      try {
        await _handleRequest(req);
      } catch (e) {
        try {
          req.response.statusCode = HttpStatus.internalServerError;
          req.response.headers.contentType = ContentType.json;
          req.response.write(jsonEncode({
            'jsonrpc': '2.0',
            'error': {'code': -32603, 'message': '$e'},
          }));
          await req.response.close();
        } catch (_) {}
      }
    }
  }

  Future<void> _handleRequest(HttpRequest req) async {
    final auth = req.headers.value(HttpHeaders.authorizationHeader) ?? '';
    if (_token.isNotEmpty && auth != 'Bearer $_token') {
      req.response.statusCode = HttpStatus.unauthorized;
      req.response.write('Unauthorized');
      await req.response.close();
      return;
    }

    if (req.method == 'DELETE' || req.method == 'GET') {
      req.response.statusCode = HttpStatus.methodNotAllowed;
      await req.response.close();
      return;
    }

    final body = await utf8.decoder.bind(req).join();
    if (body.trim().isEmpty) {
      req.response.statusCode = HttpStatus.accepted;
      await req.response.close();
      return;
    }

    final decoded = jsonDecode(body);
    if (decoded is! Map) {
      req.response.statusCode = HttpStatus.badRequest;
      await req.response.close();
      return;
    }
    final rpc = Map<String, dynamic>.from(decoded);
    final id = rpc['id'];
    final method = rpc['method']?.toString() ?? '';
    final params = rpc['params'] is Map
        ? Map<String, dynamic>.from(rpc['params'] as Map)
        : const <String, dynamic>{};

    // Notifications (no id) return 202 Accepted without body.
    if (id == null) {
      req.response.statusCode = HttpStatus.accepted;
      await req.response.close();
      return;
    }

    Map<String, dynamic> reply;
    switch (method) {
      case 'initialize':
        reply = {
          'jsonrpc': '2.0',
          'id': id,
          'result': {
            'protocolVersion': '2025-03-26',
            'capabilities': {
              'tools': {'listChanged': false},
            },
            'serverInfo': {
              'name': 'quantum-ide-builtin',
              'version': '1.0.0',
            },
          },
        };
      case 'ping':
        reply = {'jsonrpc': '2.0', 'id': id, 'result': <String, dynamic>{}};
      case 'tools/list':
        reply = {
          'jsonrpc': '2.0',
          'id': id,
          'result': {'tools': _toolDefinitions},
        };
      case 'tools/call':
        final name = params['name']?.toString() ?? '';
        final args = params['arguments'] is Map
            ? Map<String, dynamic>.from(params['arguments'] as Map)
            : const <String, dynamic>{};
        final result = await _callTool(name, args);
        reply = {'jsonrpc': '2.0', 'id': id, 'result': result};
      default:
        reply = {
          'jsonrpc': '2.0',
          'id': id,
          'error': {'code': -32601, 'message': 'Method not found: $method'},
        };
    }

    req.response.statusCode = HttpStatus.ok;
    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode(reply));
    await req.response.close();
  }

  /// Registers `quantum-ide` in external CLI MCP configs without removing
  /// existing entries. Returns the list of updated config file paths.
  Future<List<String>> exportToCliConfigs({
    required String workspace,
    String? androidFilesDir,
  }) async {
    final url = await ensureRunning(workspace: workspace);
    final updated = <String>[];
    final homes = <String>{};
    final hostHome = PlatformUtils.userHomeDir;
    if (hostHome.trim().isNotEmpty && hostHome != '/') {
      homes.add(p.normalize(hostHome));
    }
    if (Platform.isAndroid) {
      for (final fd in <String>{
        if (androidFilesDir != null && androidFilesDir.trim().isNotEmpty)
          androidFilesDir.trim(),
        '/data/user/0/com.example.quantum_ide/files',
        '/data/data/com.example.quantum_ide/files',
      }) {
        final guestRoot = p.join(fd, 'rootfs', 'ubuntu', 'root');
        if (Directory(guestRoot).existsSync()) homes.add(guestRoot);
      }
    }

    final standardEntry = <String, dynamic>{
      'type': 'http',
      'url': url,
      'headers': {'Authorization': 'Bearer $_token'},
    };
    final opencodeEntry = <String, dynamic>{
      'type': 'remote',
      'url': url,
      'headers': {'Authorization': 'Bearer $_token'},
      'enabled': true,
    };

    for (final home in homes) {
      if (await _mergeJsonServer(
        File(p.join(home, '.claude.json')),
        rootKey: 'mcpServers',
        entry: standardEntry,
      )) {
        updated.add(p.join(home, '.claude.json'));
      }
      if (await _mergeJsonServer(
        File(p.join(home, '.gemini', 'settings.json')),
        rootKey: 'mcpServers',
        entry: standardEntry,
      )) {
        updated.add(p.join(home, '.gemini', 'settings.json'));
      }
      if (await _mergeJsonServer(
        File(p.join(home, '.gemini', 'config', 'mcp_config.json')),
        rootKey: 'mcpServers',
        entry: {'serverUrl': url, 'headers': {'Authorization': 'Bearer $_token'}},
      )) {
        updated.add(p.join(home, '.gemini', 'config', 'mcp_config.json'));
      }
      if (await _mergeJsonServer(
        File(p.join(home, '.config', 'opencode', 'opencode.json')),
        rootKey: 'mcp',
        entry: opencodeEntry,
      )) {
        updated.add(p.join(home, '.config', 'opencode', 'opencode.json'));
      }
    }
    return updated;
  }

  Future<bool> _mergeJsonServer(
    File file, {
    required String rootKey,
    required Map<String, dynamic> entry,
  }) async {
    try {
      await file.parent.create(recursive: true);
      Map<String, dynamic> doc = {};
      if (await file.exists()) {
        final text = (await file.readAsString()).trim();
        if (text.isNotEmpty) {
          final parsed = jsonDecode(text);
          if (parsed is Map) {
            doc = Map<String, dynamic>.from(parsed);
          }
        }
      }
      final existing = doc[rootKey] is Map
          ? Map<String, dynamic>.from(doc[rootKey] as Map)
          : <String, dynamic>{};
      existing['quantum-ide'] = entry;
      doc[rootKey] = existing;
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(doc));
      return true;
    } catch (_) {
      return false;
    }
  }

  String _resolveSafePath(String relPath) {
    final base = p.normalize(p.absolute(_workspace.isEmpty ? Directory.current.path : _workspace));
    final target = p.normalize(p.isAbsolute(relPath) ? relPath : p.join(base, relPath));
    if (target != base && !p.isWithin(base, target)) {
      throw StateError('Path outside workspace is not allowed: $relPath');
    }
    return target;
  }

  static const List<Map<String, dynamic>> _toolDefinitions = [
    {
      'name': 'quantum_project_info',
      'description': 'Returns the active Quantum IDE workspace path, manifest summary, and top-level files.',
      'inputSchema': {'type': 'object', 'properties': <String, dynamic>{}},
    },
    {
      'name': 'quantum_list_files',
      'description': 'Lists files and directories inside the active Quantum IDE workspace.',
      'inputSchema': {
        'type': 'object',
        'properties': {
          'path': {'type': 'string', 'description': 'Relative path inside workspace (default ".")'},
          'maxDepth': {'type': 'integer', 'description': 'Maximum traversal depth (1..4, default 2)'},
        },
      },
    },
    {
      'name': 'quantum_read_file',
      'description': 'Reads a UTF-8 text file inside the active Quantum IDE workspace.',
      'inputSchema': {
        'type': 'object',
        'required': ['path'],
        'properties': {
          'path': {'type': 'string'},
          'startLine': {'type': 'integer'},
          'endLine': {'type': 'integer'},
        },
      },
    },
    {
      'name': 'quantum_search_code',
      'description': 'Case-insensitive text search across workspace files.',
      'inputSchema': {
        'type': 'object',
        'required': ['query'],
        'properties': {
          'query': {'type': 'string'},
        },
      },
    },
    {
      'name': 'quantum_git_status',
      'description': 'Returns git status --short and git diff --stat for the active workspace.',
      'inputSchema': {'type': 'object', 'properties': <String, dynamic>{}},
    },
  ];

  static const _skipDirs = {
    '.git',
    'node_modules',
    'build',
    '.dart_tool',
    '__pycache__',
    'target',
  };

  Future<Map<String, dynamic>> _callTool(
    String name,
    Map<String, dynamic> args,
  ) async {
    try {
      String text;
      switch (name) {
        case 'quantum_project_info':
          final root = _resolveSafePath('.');
          final dir = Directory(root);
          final top = dir.existsSync()
              ? (dir
                    .listSync()
                    .map((e) => p.basename(e.path) + (e is Directory ? '/' : ''))
                    .toList()
                  ..sort())
              : const <String>[];
          final manifests = <String>[];
          for (final mf in ['pubspec.yaml', 'package.json', 'Cargo.toml']) {
            final f = File(p.join(root, mf));
            if (f.existsSync()) {
              final lines = f.readAsLinesSync().take(25).join('\n');
              manifests.add('--- $mf ---\n$lines');
            }
          }
          text = 'Workspace: $root\nTop-level: ${top.take(40).join(', ')}\n${manifests.join('\n\n')}';
        case 'quantum_list_files':
          final rel = args['path']?.toString() ?? '.';
          final maxDepth = ((args['maxDepth'] as num?)?.toInt() ?? 2).clamp(1, 4);
          final root = _resolveSafePath(rel);
          final base = _resolveSafePath('.');
          final out = <String>[];
          void walk(Directory d, int depth) {
            if (out.length >= 250 || depth > maxDepth) return;
            List<FileSystemEntity> entries;
            try {
              entries = d.listSync()..sort((a, b) => a.path.compareTo(b.path));
            } catch (_) {
              return;
            }
            for (final e in entries) {
              if (out.length >= 250) break;
              final b = p.basename(e.path);
              if (_skipDirs.contains(b)) continue;
              final r = p.relative(e.path, from: base);
              out.add(e is Directory ? '$r/' : r);
              if (e is Directory && depth < maxDepth) walk(e, depth + 1);
            }
          }
          walk(Directory(root), 1);
          text = out.isEmpty ? '(empty)' : out.join('\n');
        case 'quantum_read_file':
          final rel = args['path']?.toString() ?? '';
          final f = File(_resolveSafePath(rel));
          if (!f.existsSync()) throw StateError('File not found: $rel');
          final lines = await f.readAsLines();
          final start = (((args['startLine'] as num?)?.toInt() ?? 1) - 1)
              .clamp(0, lines.length);
          final end = ((args['endLine'] as num?)?.toInt() ?? (start + 300))
              .clamp(start, min(lines.length, start + 400));
          final buf = StringBuffer();
          for (var i = start; i < end; i++) {
            buf.writeln('${i + 1}: ${lines[i]}');
            if (buf.length > 40000) {
              buf.writeln('... [truncated]');
              break;
            }
          }
          text = buf.toString();
        case 'quantum_search_code':
          final q = (args['query']?.toString() ?? '').toLowerCase();
          if (q.isEmpty) throw StateError('Empty query');
          final base = _resolveSafePath('.');
          final hits = <String>[];
          void scan(Directory d) {
            if (hits.length >= 60) return;
            List<FileSystemEntity> entries;
            try {
              entries = d.listSync();
            } catch (_) {
              return;
            }
            for (final e in entries) {
              if (hits.length >= 60) break;
              final b = p.basename(e.path);
              if (_skipDirs.contains(b)) continue;
              if (e is Directory) {
                scan(e);
              } else if (e is File) {
                try {
                  if (e.lengthSync() > 512 * 1024) continue;
                  final lines = e.readAsLinesSync();
                  for (var i = 0; i < lines.length; i++) {
                    if (lines[i].toLowerCase().contains(q)) {
                      final r = p.relative(e.path, from: base);
                      final snip = lines[i].trim();
                      hits.add('$r:${i + 1}: ${snip.length > 140 ? '${snip.substring(0, 140)}…' : snip}');
                      if (hits.length >= 60) break;
                    }
                  }
                } catch (_) {}
              }
            }
          }
          scan(Directory(base));
          text = hits.isEmpty ? 'No matches for "$q"' : hits.join('\n');
        case 'quantum_git_status':
          final root = _resolveSafePath('.');
          final st = await Process.run('git', ['status', '--short'], workingDirectory: root);
          final df = await Process.run('git', ['diff', '--stat'], workingDirectory: root);
          final out = [
            'status:\n${st.stdout.toString().trim()}',
            if (df.stdout.toString().trim().isNotEmpty)
              'diff --stat:\n${df.stdout.toString().trim()}',
          ].join('\n\n');
          text = out.trim().isEmpty ? 'Clean working tree' : out;
        default:
          return {
            'isError': true,
            'content': [
              {'type': 'text', 'text': 'Unknown tool: $name'},
            ],
          };
      }
      return {
        'content': [
          {'type': 'text', 'text': text},
        ],
      };
    } catch (e) {
      return {
        'isError': true,
        'content': [
          {'type': 'text', 'text': 'Error: $e'},
        ],
      };
    }
  }
}

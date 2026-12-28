/// Minimal Model Context Protocol server (Streamable HTTP, JSON responses)
/// that exposes a *curated, read-only* subset of IDE tools to other agents
/// running on the same device.
///
/// Security model:
///  * binds to the loopback interface only;
///  * every request must carry `Authorization: Bearer <token>` (random per
///    start, compared in constant time);
///  * requests with a non-local `Origin` header are rejected (DNS-rebinding);
///  * only tools registered through [McpToolDef] are reachable.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

class McpToolDef {
  const McpToolDef({
    required this.name,
    required this.description,
    required this.handler,
    this.inputSchema = const {'type': 'object', 'properties': {}},
  });

  final String name;
  final String description;
  final Map<String, Object?> inputSchema;
  final Future<String> Function(Map<String, Object?> args) handler;
}

class LocalMcpServer {
  LocalMcpServer({
    required this.tools,
    this.serverName = 'quantum-ide',
    this.serverVersion = '2.0.0',
  });

  static const protocolVersion = '2025-03-26';

  final List<McpToolDef> tools;
  final String serverName;
  final String serverVersion;

  HttpServer? _server;
  String? _token;

  bool get isRunning => _server != null;
  String? get token => _token;
  int? get port => _server?.port;
  Uri? get endpoint => _server == null ? null : Uri.parse('http://127.0.0.1:${_server!.port}/mcp');

  static String generateToken() {
    final rnd = math.Random.secure();
    final bytes = List<int>.generate(24, (_) => rnd.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  Future<Uri> start({int port = 0, String? token}) async {
    if (_server != null) return endpoint!;
    _token = token ?? generateToken();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    _server = server;
    unawaited(() async {
      await for (final req in server) {
        unawaited(_handle(req));
      }
    }());
    return endpoint!;
  }

  Future<void> stop() async {
    final s = _server;
    _server = null;
    _token = null;
    await s?.close(force: true);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var r = 0;
    for (var i = 0; i < a.length; i++) {
      r |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return r == 0;
  }

  bool _originAllowed(HttpRequest req) {
    final origin = req.headers.value('origin');
    if (origin == null || origin.isEmpty) return true; // non-browser client
    final host = Uri.tryParse(origin)?.host ?? '';
    return host == 'localhost' || host == '127.0.0.1' || host == '::1';
  }

  Future<void> _reply(HttpResponse res, int status, Object? body) async {
    res.statusCode = status;
    res.headers.contentType = ContentType.json;
    if (body != null) res.write(jsonEncode(body));
    await res.close();
  }

  Future<void> _handle(HttpRequest req) async {
    final res = req.response;
    try {
      if (req.uri.path != '/mcp') {
        return await _reply(res, 404, {'error': 'not found'});
      }
      if (!_originAllowed(req)) {
        return await _reply(res, 403, {'error': 'forbidden origin'});
      }
      final auth = req.headers.value('authorization') ?? '';
      final expected = 'Bearer ${_token ?? ''}';
      if (_token == null || !_constantTimeEquals(auth, expected)) {
        res.headers.set('WWW-Authenticate', 'Bearer');
        return await _reply(res, 401, {'error': 'unauthorized'});
      }
      if (req.method != 'POST') {
        return await _reply(res, 405, {'error': 'use POST'});
      }
      final text = await utf8.decoder.bind(req).join();
      if (text.length > 1024 * 1024) {
        return await _reply(res, 413, {'error': 'too large'});
      }
      Object? decoded;
      try {
        decoded = jsonDecode(text);
      } on FormatException {
        return await _reply(res, 400, _error(null, -32700, 'Parse error'));
      }
      if (decoded is List) {
        final out = <Object?>[];
        for (final item in decoded) {
          final r = await _dispatch(item);
          if (r != null) out.add(r);
        }
        if (out.isEmpty) return await _reply(res, 202, null);
        return await _reply(res, 200, out);
      }
      final r = await _dispatch(decoded);
      if (r == null) return await _reply(res, 202, null);
      return await _reply(res, 200, r);
    } catch (e) {
      try {
        await _reply(res, 500, _error(null, -32603, 'Internal error'));
      } catch (_) {}
    }
  }

  Map<String, Object?> _error(Object? id, int code, String message) => {
        'jsonrpc': '2.0',
        'id': id,
        'error': {'code': code, 'message': message},
      };

  /// Returns the JSON-RPC response, or null for notifications.
  Future<Map<String, Object?>?> _dispatch(Object? msg) async {
    if (msg is! Map) return _error(null, -32600, 'Invalid Request');
    final id = msg['id'];
    final method = msg['method'];
    if (method is! String) return _error(id, -32600, 'Invalid Request');
    final isNotification = !msg.containsKey('id');
    final params = msg['params'] is Map ? Map<String, Object?>.from(msg['params'] as Map) : <String, Object?>{};

    Map<String, Object?> ok(Object? result) => {'jsonrpc': '2.0', 'id': id, 'result': result};

    switch (method) {
      case 'initialize':
        return ok({
          'protocolVersion': protocolVersion,
          'capabilities': {
            'tools': {'listChanged': false}
          },
          'serverInfo': {'name': serverName, 'version': serverVersion},
          'instructions': 'Read-only QuantumIDE tools. Paths are relative to the open workspace.',
        });
      case 'ping':
        return ok(<String, Object?>{});
      case 'tools/list':
        return ok({
          'tools': [
            for (final t in tools)
              {
                'name': t.name,
                'description': t.description,
                'inputSchema': t.inputSchema,
              },
          ],
        });
      case 'tools/call':
        final name = params['name']?.toString() ?? '';
        McpToolDef? tool;
        for (final t in tools) {
          if (t.name == name) {
            tool = t;
            break;
          }
        }
        if (tool == null) return _error(id, -32602, 'Unknown tool: $name');
        final args =
            params['arguments'] is Map ? Map<String, Object?>.from(params['arguments'] as Map) : <String, Object?>{};
        try {
          final out = await tool.handler(args).timeout(const Duration(seconds: 60));
          return ok({
            'content': [
              {'type': 'text', 'text': out},
            ],
            'isError': false,
          });
        } on TimeoutException {
          return ok({
            'content': [
              {'type': 'text', 'text': 'Tool timed out after 60s.'},
            ],
            'isError': true,
          });
        } catch (e) {
          return ok({
            'content': [
              {'type': 'text', 'text': 'Tool error: $e'},
            ],
            'isError': true,
          });
        }
      default:
        if (isNotification || method.startsWith('notifications/')) return null;
        return _error(id, -32601, 'Method not found: $method');
    }
  }
}

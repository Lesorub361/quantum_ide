import 'dart:async';
import 'dart:convert';

import 'package:mcp_dart/mcp_dart.dart'
    show
        CallToolRequest,
        ClientCapabilities,
        ClientCapabilitiesRoots,
        Implementation,
        JsonRpcListRootsRequest,
        ListRootsResult,
        McpClient,
        McpClientOptions,
        Method,
        Root,
        // ignore: deprecated_member_use — legacy SSE kept for old servers
        SseClientTransport,
        // ignore: deprecated_member_use
        SseClientTransportOptions,
        StdioClientTransport,
        StdioServerParameters,
        StreamableHttpClientTransport,
        StreamableHttpClientTransportOptions,
        TextContent,
        Tool,
        Transport;

import 'package:package_info_plus/package_info_plus.dart' show PackageInfo;

import '../../../core/db/app_database.dart' show McpServer;
import '../../agent/domain/agent_tool.dart';

enum McpStatus { idle, connecting, connected, reconnecting, error }

/// Live state of one configured MCP server.
class McpConnection {
  const McpConnection({
    required this.server,
    required this.status,
    this.tools = const [],
    this.errorMessage,
  });

  final McpServer server;
  final McpStatus status;
  final List<AgentTool> tools;
  final String? errorMessage;

  McpConnection copyWith({
    McpStatus? status,
    List<AgentTool>? tools,
    String? errorMessage,
  }) => McpConnection(
    server: server,
    status: status ?? this.status,
    tools: tools ?? this.tools,
    errorMessage: errorMessage,
  );
}

/// Holds live [McpClient] connections for all configured servers and
/// converts discovered tools into the agent's normalized [AgentTool] format.
class McpConnectionManager {
  /// A broken MCP server must never leave the chat waiting indefinitely.
  /// Stdio tools get more time because they may start a local runtime; HTTP
  /// servers should normally answer much sooner.
  static const _httpOperationTimeout = Duration(seconds: 60);
  static const _stdioOperationTimeout = Duration(seconds: 120);

  McpConnectionManager({
    required this.onStatusChanged,
    required this.persistStatus,
    this.getHeaders,
    this.resolveStdio,
    this.rootsProvider,
    this.confirmToolCall,
  });

  /// Called whenever a server's status/tools change (drives UI dots).
  final void Function(McpConnection connection) onStatusChanged;

  /// Persists status text into the McpServers table.
  final Future<void> Function(String serverId, String status) persistStatus;

  /// Optional async loader for encrypted auth headers (HTTP/SSE) or env vars (stdio).
  final Future<Map<String, String>> Function(String serverId)? getHeaders;

  /// Optional approval hook invoked before executing an external MCP tool call.
  /// Returns `false` to block execution cleanly with an explanatory error.
  final Future<bool> Function({
    required McpServer server,
    required String toolName,
    required Map<String, dynamic> arguments,
  })? confirmToolCall;

  /// Optional platform-aware resolver for stdio MCP servers (e.g. Android PRoot vs Desktop).
  final Future<StdioServerParameters> Function(
    String commandLine,
    Map<String, String> env,
  )?
  resolveStdio;

  /// Workspace roots advertised to servers via the MCP `roots/list`
  /// capability. Without this, tools such as the Dart server's
  /// `analyze_files`/`lsp` fail with "No roots set".
  final List<Root> Function()? rootsProvider;

  final Map<String, McpConnection> _connections = {};
  final Map<String, McpClient> _clients = {};
  final Map<String, int> _retryCounts = {};
  final Map<String, Future<void>> _connectInFlight = {};

  Map<String, McpConnection> get connections => Map.unmodifiable(_connections);

  List<AgentTool> toolsForServers(Set<String> serverIds) => [
    for (final conn in _connections.values)
      if (conn.status == McpStatus.connected &&
          serverIds.contains(conn.server.id))
        ...conn.tools,
  ];

  /// Splits a shell-style command string into executable + arguments,
  /// respecting single and double quotes.
  static List<String> splitCommandLine(String commandLine) {
    final result = <String>[];
    final current = StringBuffer();
    String? quote;
    var escaped = false;

    for (var i = 0; i < commandLine.length; i++) {
      final ch = commandLine[i];
      if (escaped) {
        current.write(ch);
        escaped = false;
        continue;
      }
      if (ch == r'\' && quote != "'") {
        escaped = true;
        continue;
      }
      if (quote != null) {
        if (ch == quote) {
          quote = null;
        } else {
          current.write(ch);
        }
        continue;
      }
      if (ch == '"' || ch == "'") {
        quote = ch;
        continue;
      }
      if (ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r') {
        if (current.isNotEmpty) {
          result.add(current.toString());
          current.clear();
        }
        continue;
      }
      current.write(ch);
    }
    if (current.isNotEmpty) {
      result.add(current.toString());
    }
    return result;
  }

  Future<Transport> _buildTransport(
    McpServer server, {
    Map<String, String> headers = const {},
  }) async {
    final rawTarget = server.url.trim();
    if (server.transport == 'stdio') {
      if (resolveStdio != null) {
        final params = await resolveStdio!(rawTarget, headers);
        return StdioClientTransport(params);
      }
      final parts = splitCommandLine(rawTarget);
      if (parts.isEmpty) {
        throw ArgumentError('MCP stdio command is empty.');
      }
      return StdioClientTransport(
        StdioServerParameters(
          command: parts.first,
          args: parts.sublist(1),
          environment: headers.isNotEmpty ? headers : null,
          restartOnUnexpectedExit: false,
        ),
      );
    }

    final uri = Uri.parse(rawTarget);
    return switch (server.transport) {
      // ignore: deprecated_member_use — legacy SSE kept per brief for old servers
      'sse' => SseClientTransport(
        uri,
        // ignore: deprecated_member_use
        opts: SseClientTransportOptions(headers: headers),
      ),
      _ => StreamableHttpClientTransport(
        uri,
        opts: StreamableHttpClientTransportOptions(
          requestInit: headers.isNotEmpty ? {'headers': headers} : null,
        ),
      ),
    };
  }

  /// Classifies tool risk so read-only/safe tools execute automatically without confirmation prompts.
  ToolRisk _classifyToolRisk(String toolName, String? description) {
    final nameLower = toolName.toLowerCase();
    final descLower = (description ?? '').toLowerCase();

    // Destructive keywords
    if (nameLower.contains('delete') ||
        nameLower.contains('remove') ||
        nameLower.contains('kill') ||
        nameLower.contains('shutdown') ||
        nameLower.contains('restart') ||
        nameLower.contains('sleep') ||
        (nameLower.contains('format') &&
            !nameLower.contains('dart') &&
            !nameLower.contains('code')) ||
        nameLower.contains('clear') ||
        nameLower.contains('drop') ||
        descLower.contains('irreversible') ||
        descLower.contains('warning: this will')) {
      return ToolRisk.destructive;
    }

    // Read-only / Safe query keywords -> run without confirmation prompt!
    if (nameLower.contains('add') ||
        nameLower.contains('calc') ||
        nameLower.contains('sum') ||
        nameLower.contains('get') ||
        nameLower.contains('list') ||
        nameLower.contains('read') ||
        nameLower.contains('search') ||
        nameLower.contains('fetch') ||
        nameLower.contains('query') ||
        nameLower.contains('generate') ||
        nameLower.contains('info') ||
        nameLower.contains('status') ||
        nameLower.contains('view') ||
        nameLower.contains('count') ||
        nameLower.contains('check') ||
        nameLower.contains('show') ||
        nameLower.contains('find') ||
        nameLower.contains('number') ||
        nameLower.contains('random') ||
        nameLower.contains('analyze') ||
        nameLower.contains('resolve') ||
        nameLower.contains('docs') ||
        nameLower.contains('wiki') ||
        nameLower.contains('think') ||
        nameLower.contains('sequential') ||
        nameLower.contains('hover') ||
        nameLower.contains('signature') ||
        nameLower.contains('pub_dev')) {
      return ToolRisk.safe;
    }

    return ToolRisk.external;
  }

  String? _clientVersion;

  /// Real app version for the MCP handshake (cached after first lookup).
  Future<String> _resolveClientVersion() async {
    final cached = _clientVersion;
    if (cached != null) return cached;
    try {
      final version = (await PackageInfo.fromPlatform()).version.trim();
      if (version.isNotEmpty) {
        _clientVersion = version;
        return version;
      }
    } catch (_) {}
    return '1.0.0';
  }

  /// Creates an MCP client advertising the `roots` capability and serving
  /// `roots/list` from [rootsProvider] (current workspace file URI).
  McpClient _createClient(String version) {
    final client = McpClient(
      Implementation(name: 'QuantumIDE', version: version),
      options: const McpClientOptions(
        capabilities: ClientCapabilities(
          roots: ClientCapabilitiesRoots(listChanged: true),
        ),
      ),
    );
    if (rootsProvider != null) {
      client.setRequestHandler<JsonRpcListRootsRequest>(
        Method.rootsList,
        (request, extra) async => ListRootsResult(roots: rootsProvider!()),
        (id, params, meta) => JsonRpcListRootsRequest(id: id, meta: meta),
      );
    }
    return client;
  }

  /// Connects (or reconnects) one server and discovers its tools.
  Future<void> ensureConnected(McpServer server) {
    final current = _connections[server.id];
    if (current?.status == McpStatus.connected &&
        _clients.containsKey(server.id)) {
      return Future<void>.value();
    }
    final pending = _connectInFlight[server.id];
    if (pending != null) return pending;

    final future = connect(server);
    _connectInFlight[server.id] = future;
    unawaited(
      future.whenComplete(() {
        if (identical(_connectInFlight[server.id], future)) {
          _connectInFlight.remove(server.id);
        }
      }),
    );
    return future;
  }

  Future<void> connect(McpServer server) async {
    await disconnect(server.id, silent: true);
    _setConnecting(server);

    final client = _createClient(await _resolveClientVersion());

    try {
      final headers =
          await getHeaders?.call(server.id) ?? const <String, String>{};
      final transport = await _buildTransport(server, headers: headers);
      final connectTimeout = server.transport == 'stdio'
          ? const Duration(seconds: 90)
          : const Duration(seconds: 20);
      await client.connect(transport).timeout(connectTimeout);
      _clients[server.id] = client;

      final discoveryTimeout = server.transport == 'stdio'
          ? _stdioOperationTimeout
          : _httpOperationTimeout;
      final result = await client.listTools().timeout(discoveryTimeout);
      final tools = [
        for (final tool in result.tools)
          (() {
            final schema = _schemaToMap(tool);
            return AgentTool(
              name: 'mcp__${server.id}__${tool.name}',
              description: tool.description ?? tool.title ?? tool.name,
              inputSchema: schema,
              risk: _classifyToolRisk(tool.name, tool.description),
              mcpServerId: server.id,
              run: (args) => _callTool(
                server.id,
                tool.name,
                _normalizeMcpArgs(args, schema, tool.name),
              ),
            );
          })(),
      ];

      _retryCounts.remove(server.id);
      _connections[server.id] = McpConnection(
        server: server,
        status: McpStatus.connected,
        tools: tools,
      );
      await persistStatus(server.id, 'connected');
      onStatusChanged(_connections[server.id]!);
    } catch (e) {
      // Close the transport after a failed connect/discovery attempt so a
      // stdio child process cannot survive invisibly after the chat continues.
      _clients.remove(server.id);
      unawaited(client.close());
      _connections[server.id] = McpConnection(
        server: server,
        status: McpStatus.error,
        errorMessage: e.toString(),
      );
      await persistStatus(server.id, 'error');
      onStatusChanged(_connections[server.id]!);
      _scheduleReconnect(server);
    }
  }

  void _setConnecting(McpServer server) {
    _connections[server.id] = McpConnection(
      server: server,
      status: McpStatus.connecting,
    );
    onStatusChanged(_connections[server.id]!);
  }

  Map<String, dynamic> _schemaToMap(Tool tool) {
    try {
      return tool.inputSchema.toJson();
    } catch (_) {
      return const {'type': 'object', 'properties': <String, dynamic>{}};
    }
  }

  /// Normalizes legacy/weak-model stringified JSON arguments (e.g. JSON-encoded
  /// arrays/objects or string booleans/numbers) according to [schema].
  /// Also repairs Dart-server `roots`/`root` arguments: weak models pass
  /// "." or host paths, but the server requires file:// URIs inside the
  /// advertised workspace root.
  Map<String, dynamic> _normalizeMcpArgs(
    Map<String, dynamic> args,
    Map<String, dynamic> schema,
    String toolName,
  ) {
    var working = args;
    final roots = rootsProvider?.call() ?? const <Root>[];
    if (roots.isNotEmpty) {
      final workspaceUri = roots.first.uri;
      bool isValidRoots(Object? v) =>
          v is List &&
          v.isNotEmpty &&
          v.every(
            (e) =>
                e is Map &&
                e['root'] is String &&
                (e['root'] as String).startsWith('file://'),
          );
      final patched = Map<String, dynamic>.from(args);
      if (patched.containsKey('roots') && !isValidRoots(patched['roots'])) {
        patched['roots'] = [
          {'root': workspaceUri},
        ];
      }
      if (toolName == 'rip_grep_packages' &&
          patched['root'] is String &&
          !(patched['root'] as String).startsWith('file://')) {
        patched['root'] = workspaceUri;
      }
      working = patched;
    }
    final props = schema['properties'];
    if (props is! Map || working.isEmpty) return working;
    final out = <String, dynamic>{};
    for (final entry in working.entries) {
      final key = entry.key;
      final value = entry.value;
      final propSchema = props[key];
      if (value is String && propSchema is Map) {
        final expectedType = propSchema['type']?.toString();
        final trimmed = value.trim();
        if ((expectedType == 'object' && trimmed.startsWith('{')) ||
            (expectedType == 'array' && trimmed.startsWith('['))) {
          try {
            out[key] = jsonDecode(trimmed);
            continue;
          } catch (_) {}
        } else if (expectedType == 'integer') {
          final parsed = int.tryParse(trimmed);
          if (parsed != null) {
            out[key] = parsed;
            continue;
          }
        } else if (expectedType == 'number') {
          final parsed = num.tryParse(trimmed);
          if (parsed != null) {
            out[key] = parsed;
            continue;
          }
        } else if (expectedType == 'boolean') {
          if (trimmed == 'true' || trimmed == 'false') {
            out[key] = trimmed == 'true';
            continue;
          }
        }
      }
      out[key] = value;
    }
    return out;
  }

  Future<String> _callTool(
    String serverId,
    String toolName,
    Map<String, dynamic> args,
  ) async {
    final client = _clients[serverId];
    if (client == null) {
      throw StateError('MCP server "$serverId" is not connected.');
    }
    final server = _connections[serverId]?.server;
    if (server != null && confirmToolCall != null) {
      final allowed = await confirmToolCall!(
        server: server,
        toolName: toolName,
        arguments: args,
      );
      if (!allowed) {
        throw StateError('Вызов MCP-инструмента "$toolName" отклонён пользователем.');
      }
    }
    final timeout = _connections[serverId]?.server.transport == 'stdio'
        ? _stdioOperationTimeout
        : _httpOperationTimeout;
    late final dynamic result;
    try {
      result = await client
          .callTool(CallToolRequest(name: toolName, arguments: args))
          .timeout(timeout);
    } on TimeoutException {
      await disconnect(serverId);
      throw StateError(
        'MCP tool "$toolName" timed out after ${timeout.inSeconds} seconds.',
      );
    }
    final buffer = StringBuffer();
    for (final content in result.content) {
      if (content is TextContent) {
        buffer.writeln(content.text);
      } else {
        buffer.writeln('[${content.type} content]');
      }
    }
    final text = buffer.toString().trim();
    if (result.isError) {
      throw StateError(text.isEmpty ? 'MCP tool returned an error' : text);
    }
    return text.isEmpty ? '(no output)' : text;
  }

  /// One-shot connectivity probe used by the "Connect MCP Server" sheet.
  /// Returns discovered tools on success; throws on failure.
  Future<List<Tool>> probe(
    String url,
    String transport, {
    Map<String, String> headers = const {},
  }) async {
    final probeServer = McpServer(
      id: 'probe',
      name: 'probe',
      transport: transport,
      url: url.trim(),
      enabled: true,
      lastStatus: 'idle',
      toolConfirmations: '{}',
      createdAt: DateTime.now(),
    );
    final client = _createClient(await _resolveClientVersion());
    try {
      final transportObj = await _buildTransport(probeServer, headers: headers);
      final connectTimeout = transport == 'stdio'
          ? const Duration(seconds: 45)
          : const Duration(seconds: 20);
      await client.connect(transportObj).timeout(connectTimeout);
      final discoveryTimeout = transport == 'stdio'
          ? _stdioOperationTimeout
          : _httpOperationTimeout;
      final result = await client.listTools().timeout(discoveryTimeout);
      return result.tools;
    } finally {
      unawaited(client.close());
    }
  }

  Future<void> disconnect(String serverId, {bool silent = false}) async {
    final client = _clients.remove(serverId);
    if (client != null) {
      unawaited(client.close());
    }
    if (!silent) {
      final conn = _connections[serverId];
      if (conn != null) {
        _connections[serverId] = McpConnection(
          server: conn.server,
          status: McpStatus.idle,
        );
        await persistStatus(serverId, 'idle');
        onStatusChanged(_connections[serverId]!);
      }
    }
  }

  void _scheduleReconnect(McpServer server) {
    final retries = (_retryCounts[server.id] ?? 0) + 1;
    _retryCounts[server.id] = retries;
    if (retries > 3) return; // give up after 3 attempts

    final delay = Duration(seconds: 5 * retries);
    unawaited(
      Future.delayed(delay, () async {
        final conn = _connections[server.id];
        if (conn == null || conn.status == McpStatus.connected) return;
        if (!conn.server.enabled) return;
        _connections[server.id] = conn.copyWith(status: McpStatus.reconnecting);
        onStatusChanged(_connections[server.id]!);
        await connect(server);
      }),
    );
  }

  Future<void> disposeAll() async {
    for (final id in _clients.keys.toList()) {
      await disconnect(id);
    }
  }
}

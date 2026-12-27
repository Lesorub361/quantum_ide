import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/utils/platform_utils.dart';

/// Parsed MCP server entry discovered from an external CLI config file
/// (Claude Code, Gemini CLI, OpenCode, or Codex CLI).
class DiscoveredCliMcpServer {
  final String name;
  final String source; // e.g. 'claude', 'gemini', 'opencode', 'codex'
  final String transport; // 'stdio' | 'sse' | 'streamableHttp'
  final String url;
  final Map<String, String> headers;

  const DiscoveredCliMcpServer({
    required this.name,
    required this.source,
    required this.transport,
    required this.url,
    this.headers = const {},
  });
}

/// Discovers MCP server definitions configured in external CLI agents so they
/// can be imported into QuantumIDE's built-in Roxum agent with `/mcp import`.
class CliMcpImporter {
  static List<String> _candidateHomes({String? androidFilesDir}) {
    final homes = <String>{};
    final hostHome = PlatformUtils.userHomeDir;
    if (hostHome.trim().isNotEmpty && hostHome != '/') {
      homes.add(p.normalize(hostHome));
    }
    if (Platform.isAndroid) {
      final fds = <String>{
        if (androidFilesDir != null && androidFilesDir.trim().isNotEmpty)
          androidFilesDir.trim(),
        '/data/user/0/com.example.quantum_ide/files',
        '/data/data/com.example.quantum_ide/files',
      };
      for (final fd in fds) {
        final guestRoot = p.join(fd, 'rootfs', 'ubuntu', 'root');
        if (Directory(guestRoot).existsSync()) homes.add(guestRoot);
      }
    }
    return homes.toList(growable: false);
  }

  /// Scans all known CLI config files and returns deduplicated MCP servers.
  /// Never prints or exposes secret header/env values in logs.
  static List<DiscoveredCliMcpServer> discoverAll({
    String workspace = '',
    String? androidFilesDir,
  }) {
    final byName = <String, DiscoveredCliMcpServer>{};

    void record(DiscoveredCliMcpServer s) {
      final key = s.name.trim().toLowerCase();
      if (key.isEmpty || s.url.trim().isEmpty) return;
      byName.putIfAbsent(key, () => s);
    }

    for (final home in _candidateHomes(androidFilesDir: androidFilesDir)) {
      _readJsonMcpServers(
        File(p.join(home, '.claude.json')),
        source: 'claude',
        record: record,
      );
      _readJsonMcpServers(
        File(p.join(home, '.gemini', 'settings.json')),
        source: 'gemini',
        record: record,
      );
      _readOpencodeMcp(
        File(p.join(home, '.config', 'opencode', 'opencode.json')),
        record: record,
      );
      _readOpencodeMcp(
        File(p.join(home, '.config', 'opencode', 'opencode.jsonc')),
        record: record,
      );
      _readCodexTomlMcp(
        File(p.join(home, '.codex', 'config.toml')),
        record: record,
      );
    }

    if (workspace.trim().isNotEmpty) {
      _readJsonMcpServers(
        File(p.join(workspace, '.mcp.json')),
        source: 'project',
        record: record,
      );
      _readJsonMcpServers(
        File(p.join(workspace, '.gemini', 'settings.json')),
        source: 'gemini-project',
        record: record,
      );
    }

    return byName.values.toList(growable: false);
  }

  static void _readJsonMcpServers(
    File file, {
    required String source,
    required void Function(DiscoveredCliMcpServer) record,
  }) {
    if (!file.existsSync()) return;
    try {
      final decoded = jsonDecode(_stripJsonComments(file.readAsStringSync()));
      if (decoded is! Map) return;
      final servers = decoded['mcpServers'];
      if (servers is! Map) return;
      for (final entry in servers.entries) {
        final name = entry.key.toString().trim();
        if (name.isEmpty || entry.value is! Map) continue;
        final cfg = Map<String, dynamic>.from(entry.value as Map);
        final rawUrl = (cfg['url'] ?? cfg['httpUrl'] ?? cfg['serverUrl'])
            ?.toString()
            .trim();
        final headers = _toStringMap(cfg['headers']);
        if (rawUrl != null && rawUrl.isNotEmpty) {
          final rawType = (cfg['type'] ?? '').toString().toLowerCase();
          final transport = rawType == 'sse' ? 'sse' : 'streamableHttp';
          record(
            DiscoveredCliMcpServer(
              name: name,
              source: source,
              transport: transport,
              url: rawUrl,
              headers: headers,
            ),
          );
          continue;
        }
        final cmd = cfg['command']?.toString().trim() ?? '';
        if (cmd.isEmpty) continue;
        final args = cfg['args'] is List
            ? (cfg['args'] as List).map((a) => _quoteIfNeeded('$a')).toList()
            : const <String>[];
        final fullCmd = [cmd, ...args].join(' ').trim();
        record(
          DiscoveredCliMcpServer(
            name: name,
            source: source,
            transport: 'stdio',
            url: fullCmd,
          ),
        );
      }
    } catch (_) {}
  }

  static void _readOpencodeMcp(
    File file, {
    required void Function(DiscoveredCliMcpServer) record,
  }) {
    if (!file.existsSync()) return;
    try {
      final decoded = jsonDecode(_stripJsonComments(file.readAsStringSync()));
      if (decoded is! Map) return;
      final mcp = decoded['mcp'];
      if (mcp is! Map) return;
      for (final entry in mcp.entries) {
        final name = entry.key.toString().trim();
        if (name.isEmpty || entry.value is! Map) continue;
        final cfg = Map<String, dynamic>.from(entry.value as Map);
        if (cfg['enabled'] == false) continue;
        final type = (cfg['type'] ?? '').toString().toLowerCase();
        if (type == 'remote' || cfg['url'] != null) {
          final url = cfg['url']?.toString().trim() ?? '';
          if (url.isEmpty) continue;
          record(
            DiscoveredCliMcpServer(
              name: name,
              source: 'opencode',
              transport: 'streamableHttp',
              url: url,
              headers: _toStringMap(cfg['headers']),
            ),
          );
        } else if (cfg['command'] is List) {
          final parts = (cfg['command'] as List)
              .map((a) => _quoteIfNeeded('$a'))
              .where((s) => s.isNotEmpty)
              .toList();
          if (parts.isEmpty) continue;
          record(
            DiscoveredCliMcpServer(
              name: name,
              source: 'opencode',
              transport: 'stdio',
              url: parts.join(' '),
            ),
          );
        }
      }
    } catch (_) {}
  }

  static void _readCodexTomlMcp(
    File file, {
    required void Function(DiscoveredCliMcpServer) record,
  }) {
    if (!file.existsSync()) return;
    try {
      final lines = file.readAsLinesSync();
      String? currentName;
      String currentCmd = '';
      String currentUrl = '';
      final currentArgs = <String>[];

      void flush() {
        final name = currentName;
        if (name == null || name.isEmpty) return;
        if (currentUrl.isNotEmpty) {
          record(
            DiscoveredCliMcpServer(
              name: name,
              source: 'codex',
              transport: 'streamableHttp',
              url: currentUrl,
            ),
          );
        } else if (currentCmd.isNotEmpty) {
          final full = [currentCmd, ...currentArgs].join(' ').trim();
          record(
            DiscoveredCliMcpServer(
              name: name,
              source: 'codex',
              transport: 'stdio',
              url: full,
            ),
          );
        }
        currentName = null;
        currentCmd = '';
        currentUrl = '';
        currentArgs.clear();
      }

      final sectionRe = RegExp(r'^\[mcp_servers\.([^\].\s]+)\]\s*$');
      final anySectionRe = RegExp(r'^\[[^\]]+\]\s*$');
      final strValRe = RegExp(r'^([a-zA-Z0-9_]+)\s*=\s*"([^"]*)"');
      final argsRe = RegExp(r'^args\s*=\s*\[(.*)\]');

      for (final rawLine in lines) {
        final line = rawLine.trim();
        if (line.isEmpty || line.startsWith('#')) continue;
        final secMatch = sectionRe.firstMatch(line);
        if (secMatch != null) {
          flush();
          currentName = secMatch.group(1)!.replaceAll('"', '').trim();
          continue;
        }
        if (anySectionRe.hasMatch(line)) {
          flush();
          continue;
        }
        if (currentName == null) continue;
        final aMatch = argsRe.firstMatch(line);
        if (aMatch != null) {
          final rawArgs = aMatch.group(1) ?? '';
          for (final m in RegExp(r'"([^"]*)"').allMatches(rawArgs)) {
            currentArgs.add(_quoteIfNeeded(m.group(1)!));
          }
          continue;
        }
        final kv = strValRe.firstMatch(line);
        if (kv != null) {
          final k = kv.group(1);
          final v = kv.group(2) ?? '';
          if (k == 'command') currentCmd = v.trim();
          if (k == 'url') currentUrl = v.trim();
        }
      }
      flush();
    } catch (_) {}
  }

  static Map<String, String> _toStringMap(dynamic raw) {
    if (raw is! Map) return const {};
    return {
      for (final e in raw.entries)
        if (e.value != null && e.value.toString().isNotEmpty)
          e.key.toString(): e.value.toString(),
    };
  }

  static String _quoteIfNeeded(String arg) {
    final s = arg.trim();
    if (s.isEmpty) return '';
    if (!s.contains(' ')) return s;
    return '"${s.replaceAll('"', r'\"')}"';
  }

  /// Strips `//` and `/* */` comments outside quoted strings for `.jsonc` files.
  static String _stripJsonComments(String input) {
    final out = StringBuffer();
    var inStr = false;
    var escape = false;
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (inStr) {
        out.write(ch);
        if (escape) {
          escape = false;
        } else if (ch == r'\') {
          escape = true;
        } else if (ch == '"') {
          inStr = false;
        }
        continue;
      }
      if (ch == '"') {
        inStr = true;
        out.write(ch);
        continue;
      }
      if (ch == '/' && i + 1 < input.length && input[i + 1] == '/') {
        while (i < input.length && input[i] != '\n') {
          i++;
        }
        if (i < input.length) out.write('\n');
        continue;
      }
      if (ch == '/' && i + 1 < input.length && input[i + 1] == '*') {
        i += 2;
        while (i + 1 < input.length &&
            !(input[i] == '*' && input[i + 1] == '/')) {
          i++;
        }
        i++;
        continue;
      }
      out.write(ch);
    }
    return out.toString();
  }
}

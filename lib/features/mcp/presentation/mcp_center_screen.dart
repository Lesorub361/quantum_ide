import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart' show McpServer;
import '../../../core/services/runtime_service.dart';
import '../../../l10n/app_localizations.dart';
import '../application/mcp_controller.dart';
import '../data/mcp_connection_manager.dart';

class _McpCatalogEntry {
  const _McpCatalogEntry({
    required this.id,
    required this.name,
    required this.description,
    required this.url,
    required this.transport,
    required this.category,
    required this.tags,
    this.authKey,
    this.authHint,
  });

  final String id;
  final String name;
  final String description;
  final String url;
  final String transport; // 'streamableHttp' | 'sse' | 'stdio'
  final String category;
  final List<String> tags;
  final String? authKey;
  final String? authHint;
}

class _McpComponentSpec {
  const _McpComponentSpec({
    required this.id,
    required this.catalogId,
    required this.name,
    required this.packageName,
    required this.checkCommand,
    this.installCommand,
  });

  final String id;
  final String catalogId;
  final String name;
  final String packageName;
  final String checkCommand;
  final String? installCommand;
}

const _mcpCategories = <String>[
  'all',
  'flutter',
  'reasoning',
  'search',
  'dev',
  'files',
  'cloud',
];

const _mcpCatalog = <_McpCatalogEntry>[
  _McpCatalogEntry(
    id: 'preset_dart_flutter_mcp',
    name: 'Dart & Flutter MCP',
    description: '',
    url: 'dart mcp-server',
    transport: 'stdio',
    category: 'flutter',
    tags: ['flutter', 'dart', 'analyze', 'local'],
  ),
  _McpCatalogEntry(
    id: 'preset_context7',
    name: 'Context7 Docs',
    description: '',
    url: 'https://mcp.context7.com/mcp',
    transport: 'streamableHttp',
    category: 'flutter',
    tags: ['flutter', 'dart', 'docs'],
  ),
  _McpCatalogEntry(
    id: 'preset_gitmcp_flutter',
    name: 'Flutter SDK (GitMCP)',
    description: '',
    url: 'https://gitmcp.io/flutter/flutter',
    transport: 'streamableHttp',
    category: 'flutter',
    tags: ['flutter', 'sdk', 'widgets', 'github'],
  ),
  _McpCatalogEntry(
    id: 'preset_gitmcp_dart',
    name: 'Dart SDK (GitMCP)',
    description: '',
    url: 'https://gitmcp.io/dart-lang/sdk',
    transport: 'streamableHttp',
    category: 'flutter',
    tags: ['dart', 'sdk', 'github'],
  ),
  _McpCatalogEntry(
    id: 'preset_gitmcp_packages',
    name: 'Flutter Packages (GitMCP)',
    description: '',
    url: 'https://gitmcp.io/flutter/packages',
    transport: 'streamableHttp',
    category: 'flutter',
    tags: ['flutter', 'packages', 'plugins'],
  ),
  _McpCatalogEntry(
    id: 'preset_gitmcp_riverpod',
    name: 'Riverpod (GitMCP)',
    description: '',
    url: 'https://gitmcp.io/rrousselGit/riverpod',
    transport: 'streamableHttp',
    category: 'flutter',
    tags: ['riverpod', 'flutter', 'state'],
  ),
  _McpCatalogEntry(
    id: 'preset_local_thinking',
    name: 'Sequential Thinking',
    description: '',
    url: 'npx -y @modelcontextprotocol/server-sequential-thinking',
    transport: 'stdio',
    category: 'reasoning',
    tags: ['reasoning', 'planning', 'local'],
  ),
  _McpCatalogEntry(
    id: 'preset_local_memory',
    name: 'Memory Graph',
    description: '',
    url: 'npx -y @modelcontextprotocol/server-memory',
    transport: 'stdio',
    category: 'reasoning',
    tags: ['memory', 'knowledge-graph', 'local'],
  ),
  _McpCatalogEntry(
    id: 'preset_exa',
    name: 'Exa Web & Code Search',
    description: '',
    url: 'https://mcp.exa.ai/mcp',
    transport: 'streamableHttp',
    category: 'search',
    tags: ['search', 'web', 'exa', 'code'],
  ),
  _McpCatalogEntry(
    id: 'preset_deepwiki',
    name: 'DeepWiki (GitHub)',
    description: '',
    url: 'https://mcp.deepwiki.com/mcp',
    transport: 'streamableHttp',
    category: 'dev',
    tags: ['github', 'wiki', 'architecture'],
  ),
  _McpCatalogEntry(
    id: 'preset_gitmcp_any',
    name: 'GitMCP',
    description: '',
    url: 'https://gitmcp.io/docs',
    transport: 'streamableHttp',
    category: 'dev',
    tags: ['github', 'docs', 'repos'],
  ),
  _McpCatalogEntry(
    id: 'preset_local_github',
    name: 'GitHub MCP',
    description: '',
    url: 'npx -y @modelcontextprotocol/server-github',
    transport: 'stdio',
    category: 'dev',
    tags: ['github', 'pr', 'issues', 'local'],
    authKey: 'GITHUB_PERSONAL_ACCESS_TOKEN',
    authHint: 'ghp_...',
  ),
  _McpCatalogEntry(
    id: 'preset_local_filesystem',
    name: 'Filesystem Access',
    description: '',
    url: 'npx -y @modelcontextprotocol/server-filesystem /root/projects',
    transport: 'stdio',
    category: 'files',
    tags: ['filesystem', 'storage', 'local'],
  ),
  _McpCatalogEntry(
    id: 'preset_local_firebase',
    name: 'Firebase MCP',
    description: '',
    url: 'npx -y firebase-tools@latest mcp',
    transport: 'stdio',
    category: 'cloud',
    tags: ['firebase', 'firestore', 'cloud', 'local'],
  ),
  _McpCatalogEntry(
    id: 'preset_stitch',
    name: 'Stitch UI MCP',
    description: '',
    url: 'https://stitch.googleapis.com/mcp',
    transport: 'streamableHttp',
    category: 'cloud',
    tags: ['ui', 'design', 'stitch', 'cloud'],
    authKey: 'X-Goog-Api-Key',
    authHint: 'AIza...',
  ),
  _McpCatalogEntry(
    id: 'preset_mslearn',
    name: 'Microsoft Learn Docs',
    description: '',
    url: 'https://learn.microsoft.com/api/mcp',
    transport: 'streamableHttp',
    category: 'cloud',
    tags: ['microsoft', 'docs', 'typescript'],
  ),
  _McpCatalogEntry(
    id: 'preset_coss_ui_mcp',
    name: 'coss ui MCP (Design System)',
    description:
        'On-demand coss ui components, props, install commands & Tailwind tokens (Zoot01/coss-ui-mcp).',
    url: 'coss-ui-mcp',
    transport: 'stdio',
    category: 'dev',
    tags: ['ui', 'design', 'coss', 'tailwind', 'local'],
  ),
  _McpCatalogEntry(
    id: 'preset_cloudflare_docs',
    name: 'Cloudflare Docs',
    description: '',
    url: 'https://docs.mcp.cloudflare.com/mcp',
    transport: 'streamableHttp',
    category: 'cloud',
    tags: ['cloudflare', 'workers', 'cloud'],
  ),
];

const _mcpComponents = <_McpComponentSpec>[
  _McpComponentSpec(
    id: 'dart',
    catalogId: 'preset_dart_flutter_mcp',
    name: 'Dart & Flutter MCP',
    packageName: '',
    checkCommand: 'command -v dart',
  ),
  _McpComponentSpec(
    id: 'thinking',
    catalogId: 'preset_local_thinking',
    name: 'Sequential Thinking',
    packageName: '@modelcontextprotocol/server-sequential-thinking',
    checkCommand:
        'npm list -g --depth=0 @modelcontextprotocol/server-sequential-thinking',
    installCommand:
        'npm install -g @modelcontextprotocol/server-sequential-thinking',
  ),
  _McpComponentSpec(
    id: 'memory',
    catalogId: 'preset_local_memory',
    name: 'Memory Graph',
    packageName: '@modelcontextprotocol/server-memory',
    checkCommand: 'npm list -g --depth=0 @modelcontextprotocol/server-memory',
    installCommand: 'npm install -g @modelcontextprotocol/server-memory',
  ),
  _McpComponentSpec(
    id: 'filesystem',
    catalogId: 'preset_local_filesystem',
    name: 'Filesystem Access',
    packageName: '@modelcontextprotocol/server-filesystem',
    checkCommand:
        'npm list -g --depth=0 @modelcontextprotocol/server-filesystem',
    installCommand: 'npm install -g @modelcontextprotocol/server-filesystem',
  ),
  _McpComponentSpec(
    id: 'github',
    catalogId: 'preset_local_github',
    name: 'GitHub MCP',
    packageName: '@modelcontextprotocol/server-github',
    checkCommand: 'npm list -g --depth=0 @modelcontextprotocol/server-github',
    installCommand: 'npm install -g @modelcontextprotocol/server-github',
  ),
  _McpComponentSpec(
    id: 'coss-ui-mcp',
    catalogId: 'preset_coss_ui_mcp',
    name: 'coss ui MCP',
    packageName: 'Zoot01/coss-ui-mcp',
    checkCommand: 'command -v coss-ui-mcp',
    installCommand:
        r'mkdir -p "$HOME/.local/share" "$HOME/.local/bin" && '
        r'if [ ! -d "$HOME/.local/share/coss-ui-mcp" ]; then '
        r'git clone --depth 1 https://github.com/Zoot01/coss-ui-mcp.git "$HOME/.local/share/coss-ui-mcp"; '
        r'else git -C "$HOME/.local/share/coss-ui-mcp" pull --ff-only || true; fi && '
        r'printf "#!/bin/sh\nexec node \"%s/.local/share/coss-ui-mcp/server.mjs\" \"\$@\"\n" "$HOME" > "$HOME/.local/bin/coss-ui-mcp" && '
        r'chmod +x "$HOME/.local/bin/coss-ui-mcp" && '
        r'(ln -sfn "$HOME/.local/bin/coss-ui-mcp" /usr/local/bin/coss-ui-mcp 2>/dev/null || true)',
  ),
  _McpComponentSpec(
    id: 'firebase',
    catalogId: 'preset_local_firebase',
    name: 'Firebase CLI MCP',
    packageName: 'firebase-tools',
    checkCommand: 'command -v firebase',
    installCommand: 'npm install -g firebase-tools',
  ),
];

/// Full-screen Leostryx-inspired MCP Catalog & Components manager.
class McpCenterScreen extends ConsumerStatefulWidget {
  const McpCenterScreen({super.key});

  @override
  ConsumerState<McpCenterScreen> createState() => _McpCenterScreenState();
}

class _McpCenterScreenState extends ConsumerState<McpCenterScreen> {
  int _activeTab = 0;
  String _selectedCategory = 'all';
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  String _categoryLabel(String key, AppLocalizations l10n) => switch (key) {
        'all' => l10n.mcpCatAll,
        'flutter' => 'Flutter / Dart',
        'reasoning' => l10n.mcpCatReasoning,
        'search' => l10n.mcpCatSearchWeb,
        'dev' => l10n.mcpCatDev,
        'files' => l10n.mcpCatFiles,
        'cloud' => l10n.mcpCatCloud,
        _ => key,
      };

  String _catalogName(_McpCatalogEntry entry, AppLocalizations l10n) =>
      switch (entry.id) {
        'preset_gitmcp_any' => l10n.mcpNameGitMcpAny,
        'preset_local_github' => l10n.mcpNameGithubToken,
        'preset_stitch' => l10n.mcpNameStitchUi,
        _ => entry.name,
      };

  String _catalogDescription(_McpCatalogEntry entry, AppLocalizations l10n) =>
      switch (entry.id) {
        'preset_dart_flutter_mcp' => l10n.mcpDescDartFlutter,
        'preset_context7' => l10n.mcpDescContext7,
        'preset_gitmcp_flutter' => l10n.mcpDescFlutterSdk,
        'preset_gitmcp_dart' => l10n.mcpDescDartSdk,
        'preset_gitmcp_packages' => l10n.mcpDescFlutterPackages,
        'preset_gitmcp_riverpod' => l10n.mcpDescRiverpod,
        'preset_local_thinking' => l10n.mcpDescSeqThinking,
        'preset_local_memory' => l10n.mcpDescMemoryGraph,
        'preset_exa' => l10n.mcpDescExa,
        'preset_deepwiki' => l10n.mcpDescDeepWiki,
        'preset_gitmcp_any' => l10n.mcpDescGitMcpAny,
        'preset_local_github' => l10n.mcpDescGithubToken,
        'preset_local_filesystem' => l10n.mcpDescFilesystem,
        'preset_local_firebase' => l10n.mcpDescFirebase,
        'preset_stitch' => l10n.mcpDescStitchUi,
        'preset_mslearn' => l10n.mcpDescMsLearn,
        'preset_cloudflare_docs' => l10n.mcpDescCloudflare,
        _ => entry.description,
      };

  String _componentPackageName(
    _McpComponentSpec spec,
    AppLocalizations l10n,
  ) =>
      spec.id == 'dart' ? l10n.mcpDartBuiltInPkg : spec.packageName;

  final Map<String, bool> _componentInstalled = {};
  bool _isCheckingComponents = false;
  bool _isInstallingAll = false;
  final Set<String> _installingIds = {};
  String? _componentBanner;

  @override
  void initState() {
    super.initState();
    Future.microtask(_refreshComponentStatus);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshComponentStatus() async {
    if (_isCheckingComponents) return;
    setState(() {
      _isCheckingComponents = true;
      _componentBanner = null;
    });
    try {
      final runtime = ref.read(runtimeServiceProvider);
      final checks = _mcpComponents
          .map((c) => '(${c.checkCommand} >/dev/null 2>&1 && echo "OK:${c.id}" || echo "MISS:${c.id}")')
          .join('; ');
      final res = await runtime.runCommandDetailed(
        checks,
        timeout: const Duration(seconds: 25),
      );
      if (!mounted) return;
      final next = <String, bool>{};
      for (final line in res.stdout.split('\n')) {
        final t = line.trim();
        if (t.startsWith('OK:')) {
          next[t.substring(3)] = true;
        } else if (t.startsWith('MISS:')) {
          next[t.substring(5)] = false;
        }
      }
      setState(() {
        _componentInstalled
          ..clear()
          ..addAll(next);
        _isCheckingComponents = false;
      });
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      setState(() {
        _isCheckingComponents = false;
        _componentBanner = l10n.mcpCheckComponentsFailed(e.toString());
      });
    }
  }

  /// Runs an npm-global install in the PRoot guest with a dedicated cache.
  /// The default ~/.npm cache repeatedly died with "rename ... ENOENT"
  /// between _cacache/tmp and content-v2 (PRoot bind mounts + leftovers
  /// from timed-out installs). A fresh cache dir on the rootfs filesystem
  /// plus one clean retry avoids the whole class of failures.
  Future<({int exitCode, String stdout, String stderr})> _runNpmInstall(
    String packages, {
    required Duration timeout,
  }) async {
    final runtime = ref.read(runtimeServiceProvider);
    Future<({int exitCode, String stdout, String stderr})> run(
      String cacheSetup,
    ) async {
      final res = await runtime.runCommandDetailed(
        '$cacheSetup; npm install -g --cache /root/.npm-quantum $packages',
        timeout: timeout,
      );
      return (
        exitCode: res.exitCode,
        stdout: res.stdout,
        stderr: res.stderr,
      );
    }

    var result = await run(
      'mkdir -p /root/.npm-quantum/_cacache/tmp && '
      'rm -rf /root/.npm-quantum/_cacache/tmp/* 2>/dev/null',
    );
    if (result.exitCode != 0) {
      final combined = '${result.stdout}\n${result.stderr}';
      if (combined.contains('ENOENT') ||
          combined.contains('rename') ||
          combined.contains('_cacache')) {
        result = await run('rm -rf /root/.npm-quantum && mkdir -p /root/.npm-quantum');
      }
    }
    return result;
  }

  Future<void> _installAllComponents() async {
    if (_isInstallingAll) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _isInstallingAll = true;
      _componentBanner = l10n.mcpInstallingStack;
    });
    try {
      final res = await _runNpmInstall(
        '@modelcontextprotocol/server-sequential-thinking '
        '@modelcontextprotocol/server-memory '
        '@modelcontextprotocol/server-filesystem '
        '@modelcontextprotocol/server-github',
        timeout: const Duration(seconds: 600),
      );
      if (!mounted) return;
      final out = (res.stderr.trim().isNotEmpty ? res.stderr : res.stdout).trim();
      setState(() {
        _isInstallingAll = false;
        _componentBanner = res.exitCode == 0
            ? l10n.mcpStackInstalled
            : l10n.mcpInstallErrorCode(res.exitCode, out);
      });
      await _refreshComponentStatus();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInstallingAll = false;
        _componentBanner = l10n.mcpInstallError(e.toString());
      });
    }
  }

  Future<void> _installSingleComponent(_McpComponentSpec spec) async {
    final cmd = spec.installCommand;
    if (cmd == null || _installingIds.contains(spec.id)) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _installingIds.add(spec.id);
      _componentBanner = l10n.mcpInstallingSingle(spec.name);
    });
    try {
      final packages = cmd.replaceFirst('npm install -g', '').trim();
      final res = await _runNpmInstall(
        packages,
        timeout: const Duration(seconds: 600),
      );
      if (!mounted) return;
      final out = (res.stderr.trim().isNotEmpty ? res.stderr : res.stdout).trim();
      setState(() {
        _installingIds.remove(spec.id);
        _componentBanner = res.exitCode == 0
            ? l10n.mcpSingleInstalled(spec.name)
            : l10n.mcpSingleInstallErrorCode(spec.name, res.exitCode, out);
      });
      await _refreshComponentStatus();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _installingIds.remove(spec.id);
        _componentBanner = l10n.mcpSingleInstallError(spec.name, e.toString());
      });
    }
  }

  Map<String, String> _parseHeadersOrEnv(String raw) {
    final map = <String, String>{};
    for (final rawLine in raw.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final eqIdx = line.indexOf('=');
      final colonIdx = line.indexOf(':');
      int sepIdx;
      if (eqIdx > 0 && (colonIdx < 0 || eqIdx < colonIdx)) {
        sepIdx = eqIdx;
      } else if (colonIdx > 0) {
        sepIdx = colonIdx;
      } else {
        continue;
      }
      final key = line.substring(0, sepIdx).trim();
      final value = line.substring(sepIdx + 1).trim();
      if (key.isNotEmpty && value.isNotEmpty) {
        map[key] = value;
      }
    }
    return map;
  }

  Future<void> _promptAuthAndEnable(_McpCatalogEntry entry) async {
    final l10n = AppLocalizations.of(context)!;
    final keyCtrl = TextEditingController();
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.mcpKeyForTitle(_catalogName(entry, l10n))),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                entry.transport == 'stdio'
                    ? l10n.mcpSpecifyEnvVar(entry.authKey ?? '')
                    : l10n.mcpSpecifyHttpHeader(entry.authKey ?? ''),
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: keyCtrl,
                obscureText: true,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: entry.authKey,
                  hintText: entry.authHint ?? '',
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(keyCtrl.text.trim()),
            child: Text(l10n.mcpConnectBtn),
          ),
        ],
      ),
    );
    keyCtrl.dispose();
    if (!mounted || saved == null || saved.isEmpty) return;
    await ref.read(mcpActionsProvider).saveServer(
          id: entry.id,
          name: _catalogName(entry, l10n),
          url: entry.url,
          transport: entry.transport,
          headers: {entry.authKey!: saved},
          connectNow: true,
        );
  }

  Future<void> _showAddCustomServerDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController(text: 'my-mcp');
    final urlCtrl = TextEditingController();
    final headersCtrl = TextEditingController();
    var transport = 'streamableHttp';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.mcpAddCustomServerTitle),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      for (final t in ['streamableHttp', 'sse', 'stdio'])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              t == 'streamableHttp' ? 'HTTP' : t.toUpperCase(),
                            ),
                            selected: transport == t,
                            onSelected: (_) =>
                                setDialogState(() => transport = t),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.mcpServerNameLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: urlCtrl,
                    decoration: InputDecoration(
                      labelText: transport == 'stdio'
                          ? l10n.mcpStdioCommandLabel
                          : l10n.mcpHttpUrlLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: headersCtrl,
                    minLines: 2,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: transport == 'stdio'
                          ? l10n.mcpEnvVarsLabel
                          : l10n.mcpAuthHeadersLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () async {
                final target = urlCtrl.text.trim();
                if (target.isEmpty) return;
                final headers = _parseHeadersOrEnv(headersCtrl.text);
                await ref.read(mcpActionsProvider).saveServer(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      name: nameCtrl.text.trim().isEmpty
                          ? 'mcp'
                          : nameCtrl.text.trim(),
                      url: target,
                      transport: transport,
                      headers: headers.isNotEmpty ? headers : null,
                      connectNow: true,
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(l10n.mcpAddAndConnectBtn),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    urlCtrl.dispose();
    headersCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final servers = ref.watch(mcpServersProvider).value ?? const <McpServer>[];
    final connections = ref.watch(mcpConnectionsProvider);

    final connectedCount = connections.values
        .where((c) => c.status == McpStatus.connected)
        .length;
    final totalToolsCount = connections.values
        .where((c) => c.status == McpStatus.connected)
        .fold<int>(0, (sum, c) => sum + c.tools.length);

    final serverById = {for (final s in servers) s.id: s};
    final serverByUrl = {for (final s in servers) s.url.trim(): s};
    final catalogIds = {for (final e in _mcpCatalog) e.id};
    final catalogUrls = {for (final e in _mcpCatalog) e.url.trim()};

    final customServers = servers
        .where(
          (s) => !catalogIds.contains(s.id) && !catalogUrls.contains(s.url.trim()),
        )
        .toList();

    final query = _searchQuery.trim().toLowerCase();
    final filteredCatalog = _mcpCatalog.where((entry) {
      if (_selectedCategory != 'all' && entry.category != _selectedCategory) {
        return false;
      }
      if (query.isEmpty) return true;
      return _catalogName(entry, l10n).toLowerCase().contains(query) ||
          _catalogDescription(entry, l10n).toLowerCase().contains(query) ||
          entry.tags.any((t) => t.toLowerCase().contains(query));
    }).toList();

    final cardBg = isDark
        ? Color.lerp(cs.surface, Colors.white, 0.04)!
        : cs.surfaceContainerLowest;
    final borderColor = cs.outlineVariant.withValues(alpha: 0.45);

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Flexible(
              child: Text(
                l10n.mcpCatalogAndServersTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: connectedCount > 0
                      ? const Color(0xFF22C55E).withValues(alpha: 0.16)
                      : cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  connectedCount > 0
                      ? l10n.mcpActiveToolsSummary(connectedCount, totalToolsCount)
                      : l10n.mcpNotConnectedBadge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: connectedCount > 0
                        ? const Color(0xFF22C55E)
                        : cs.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Text(
                  l10n.mcpEcosystemSubtitle,
                  style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                ),
              ),
              // Segmented tabs
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.05)
                        : cs.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      _buildTabButton(
                        label: l10n.mcpServersTab,
                        index: 0,
                        cs: cs,
                        isDark: isDark,
                      ),
                      _buildTabButton(
                        label: l10n.mcpComponentsTab,
                        index: 1,
                        cs: cs,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _activeTab == 0
                    ? _buildServersTab(
                        l10n: l10n,
                        cs: cs,
                        cardBg: cardBg,
                        borderColor: borderColor,
                        customServers: customServers,
                        filteredCatalog: filteredCatalog,
                        serverById: serverById,
                        serverByUrl: serverByUrl,
                        connections: connections,
                      )
                    : _buildComponentsTab(
                        l10n: l10n,
                        cs: cs,
                        cardBg: cardBg,
                        borderColor: borderColor,
                        serverById: serverById,
                        serverByUrl: serverByUrl,
                        connections: connections,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton({
    required String label,
    required int index,
    required ColorScheme cs,
    required bool isDark,
  }) {
    final selected = _activeTab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _activeTab = index),
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? (isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : cs.surface)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? cs.onSurface : cs.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildServersTab({
    required AppLocalizations l10n,
    required ColorScheme cs,
    required Color cardBg,
    required Color borderColor,
    required List<McpServer> customServers,
    required List<_McpCatalogEntry> filteredCatalog,
    required Map<String, McpServer> serverById,
    required Map<String, McpServer> serverByUrl,
    required Map<String, McpConnection> connections,
  }) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        // Search box
        TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: InputDecoration(
            hintText: l10n.mcpSearchHint,
            prefixIcon: const Icon(LucideIcons.search, size: 18),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            isDense: true,
            filled: true,
            fillColor: cardBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: borderColor),
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Category filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final cat in _mcpCategories)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(_categoryLabel(cat, l10n)),
                    selected: _selectedCategory == cat,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // "+ Add custom MCP server" card
        InkWell(
          onTap: _showAddCustomServerDialog,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: cs.primary.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.mcpAddCustomCardTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  l10n.mcpAddCustomCardSubtitle,
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        // Custom user servers
        if (customServers.isNotEmpty) ...[
          Text(
            l10n.mcpCustomServersHeader,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          for (final server in customServers)
            _buildServerCard(
              l10n: l10n,
              name: server.name,
              description: server.url,
              transport: server.transport,
              tags: const ['custom'],
              existing: server,
              conn: connections[server.id],
              cardBg: cardBg,
              borderColor: borderColor,
              cs: cs,
              isCustom: true,
              onToggle: (enabled) =>
                  ref.read(mcpActionsProvider).setEnabled(server, enabled),
              onReconnect: () => ref
                  .read(mcpConnectionsProvider.notifier)
                  .reconnect(server),
              onDelete: () =>
                  ref.read(mcpActionsProvider).deleteServer(server.id),
            ),
          const SizedBox(height: 10),
        ],
        // Catalog servers
        for (final entry in filteredCatalog)
          Builder(
            builder: (_) {
              final existing =
                  serverById[entry.id] ?? serverByUrl[entry.url.trim()];
              final conn = existing != null ? connections[existing.id] : null;
              final displayName = _catalogName(entry, l10n);
              return _buildServerCard(
                l10n: l10n,
                name: displayName,
                description: _catalogDescription(entry, l10n),
                transport: entry.transport,
                tags: entry.tags,
                existing: existing,
                conn: conn,
                cardBg: cardBg,
                borderColor: borderColor,
                cs: cs,
                isCustom: false,
                onToggle: (enabled) async {
                  if (enabled) {
                    if (existing != null) {
                      await ref
                          .read(mcpActionsProvider)
                          .setEnabled(existing, true);
                    } else if (entry.authKey != null) {
                      await _promptAuthAndEnable(entry);
                    } else {
                      await ref.read(mcpActionsProvider).saveServer(
                            id: entry.id,
                            name: displayName,
                            url: entry.url,
                            transport: entry.transport,
                            connectNow: true,
                          );
                    }
                  } else if (existing != null) {
                    await ref
                        .read(mcpActionsProvider)
                        .setEnabled(existing, false);
                  }
                },
                onReconnect: existing != null
                    ? () => ref
                        .read(mcpConnectionsProvider.notifier)
                        .reconnect(existing)
                    : null,
                onDelete: existing != null
                    ? () =>
                        ref.read(mcpActionsProvider).deleteServer(existing.id)
                    : null,
              );
            },
          ),
      ],
    );
  }

  Widget _buildServerCard({
    required AppLocalizations l10n,
    required String name,
    required String description,
    required String transport,
    required List<String> tags,
    required McpServer? existing,
    required McpConnection? conn,
    required Color cardBg,
    required Color borderColor,
    required ColorScheme cs,
    required bool isCustom,
    required ValueChanged<bool> onToggle,
    VoidCallback? onReconnect,
    VoidCallback? onDelete,
  }) {
    final isEnabled = existing?.enabled ?? false;
    final status = conn?.status ?? McpStatus.idle;
    final toolCount = conn?.tools.length ?? 0;

    final String statusText;
    final Color statusColor;
    if (!isEnabled) {
      statusText = l10n.mcpStatusDisconnected;
      statusColor = cs.onSurfaceVariant;
    } else {
      switch (status) {
        case McpStatus.connected:
          statusText = l10n.mcpStatusConnectedTools(toolCount);
          statusColor = const Color(0xFF22C55E);
        case McpStatus.connecting:
        case McpStatus.reconnecting:
          statusText = l10n.mcpStatusConnecting;
          statusColor = Colors.amber;
        case McpStatus.error:
          statusText = l10n.mcpStatusError;
          statusColor = Colors.redAccent;
        case McpStatus.idle:
          statusText = l10n.mcpStatusEnabled;
          statusColor = cs.primary;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: status == McpStatus.connected
              ? const Color(0xFF22C55E).withValues(alpha: 0.35)
              : borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            statusText,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: statusColor,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            transport == 'streamableHttp'
                                ? 'HTTP'
                                : transport.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (existing != null)
                IconButton(
                  tooltip: 'Всегда загружать схемы инструментов этого сервера',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    ref
                        .read(mcpConnectionsProvider.notifier)
                        .isAlwaysLoad(existing.id)
                        ? Icons.push_pin
                        : Icons.push_pin_outlined,
                    size: 18,
                    color: ref
                            .read(mcpConnectionsProvider.notifier)
                            .isAlwaysLoad(existing.id)
                        ? cs.primary
                        : cs.onSurfaceVariant,
                  ),
                  onPressed: () => ref
                      .read(mcpConnectionsProvider.notifier)
                      .toggleAlwaysLoad(existing.id),
                ),
              Switch(
                value: isEnabled,
                onChanged: onToggle,
              ),
            ],
          ),
          if (status == McpStatus.error && conn?.errorMessage != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      conn!.errorMessage!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Colors.redAccent,
                      ),
                    ),
                  ),
                  if (onReconnect != null)
                    TextButton(
                      onPressed: onReconnect,
                      child: Text(l10n.retryAction),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final tag in tags)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest
                              .withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (isEnabled && onReconnect != null)
                IconButton(
                  tooltip: l10n.mcpReconnectTooltip,
                  icon: const Icon(Icons.refresh, size: 17),
                  visualDensity: VisualDensity.compact,
                  onPressed: onReconnect,
                ),
              if (isCustom && onDelete != null)
                IconButton(
                  tooltip: l10n.delete,
                  icon: const Icon(Icons.delete_outline, size: 17),
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _toggleComponentServer(
    _McpComponentSpec spec,
    _McpCatalogEntry entry,
    McpServer? existing,
    bool enable,
    AppLocalizations l10n,
  ) async {
    final displayName = _catalogName(entry, l10n);
    if (enable) {
      if (existing != null) {
        await ref.read(mcpActionsProvider).setEnabled(existing, true);
      } else if (entry.authKey != null) {
        await _promptAuthAndEnable(entry);
      } else {
        await ref.read(mcpActionsProvider).saveServer(
              id: entry.id,
              name: displayName,
              url: entry.url,
              transport: entry.transport,
              connectNow: true,
            );
      }
    } else if (existing != null) {
      await ref.read(mcpActionsProvider).setEnabled(existing, false);
    }
  }

  Widget _buildComponentsTab({
    required AppLocalizations l10n,
    required ColorScheme cs,
    required Color cardBg,
    required Color borderColor,
    required Map<String, McpServer> serverById,
    required Map<String, McpServer> serverByUrl,
    required Map<String, McpConnection> connections,
  }) {
    final catalogById = {for (final e in _mcpCatalog) e.id: e};

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _isInstallingAll ? null : _installAllComponents,
                icon: _isInstallingAll
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download_outlined, size: 18),
                label: Text(l10n.mcpInstallAllBtn),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton(
              onPressed:
                  _isCheckingComponents ? null : _refreshComponentStatus,
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              child: Text(l10n.mcpRefreshStatusBtn),
            ),
          ],
        ),
        if (_componentBanner != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              _componentBanner!,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: _componentBanner!.contains('✓')
                    ? const Color(0xFF22C55E)
                    : cs.onSurfaceVariant,
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Установите пакет один раз, затем нажмите «Запустить», чтобы подключить его инструменты к Roxum ИИ.',
          style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        for (final spec in _mcpComponents)
          Builder(
            builder: (_) {
              final installed = _componentInstalled[spec.id];
              final isInstalling = _installingIds.contains(spec.id);
              final entry = catalogById[spec.catalogId];
              final existing = entry == null
                  ? null
                  : (serverById[entry.id] ?? serverByUrl[entry.url.trim()]);
              final conn = existing != null ? connections[existing.id] : null;
              final isEnabled = existing?.enabled ?? false;
              final connStatus = conn?.status ?? McpStatus.idle;
              final isConnected = isEnabled && connStatus == McpStatus.connected;
              final isConnecting =
                  isEnabled && connStatus == McpStatus.connecting;
              final isError = isEnabled && connStatus == McpStatus.error;

              final String statusLabel;
              final Color statusColor;
              if (_isCheckingComponents && installed == null) {
                statusLabel = l10n.mcpCheckingStatus;
                statusColor = cs.onSurfaceVariant;
              } else if (installed != true) {
                statusLabel = l10n.mcpMissingStatus;
                statusColor = cs.onSurfaceVariant;
              } else if (isConnected) {
                statusLabel = 'Запущен · ${conn!.tools.length} инстр.';
                statusColor = const Color(0xFF22C55E);
              } else if (isConnecting) {
                statusLabel = 'Запуск…';
                statusColor = cs.primary;
              } else if (isError) {
                statusLabel = 'Ошибка запуска';
                statusColor = Colors.redAccent;
              } else {
                statusLabel = 'Установлен · выкл.';
                statusColor = const Color(0xFFF59E0B);
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isConnected
                        ? const Color(0xFF22C55E).withValues(alpha: 0.45)
                        : borderColor,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    spec.name,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      statusLabel,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: statusColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _componentPackageName(spec, l10n),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: cs.onSurfaceVariant,
                                  fontFamily: 'JetBrainsMono',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (installed != true && spec.installCommand != null)
                          FilledButton(
                            onPressed: isInstalling
                                ? null
                                : () async {
                                    await _installSingleComponent(spec);
                                    if (!mounted) return;
                                    if (_componentInstalled[spec.id] == true &&
                                        entry != null &&
                                        entry.authKey == null) {
                                      await _toggleComponentServer(
                                        spec,
                                        entry,
                                        existing,
                                        true,
                                        l10n,
                                      );
                                    }
                                  },
                            child: isInstalling
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(l10n.mcpInstallBtn),
                          )
                        else if (installed == true && entry != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isError && existing != null) ...[
                                IconButton(
                                  tooltip: l10n.mcpReconnectTooltip,
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => ref
                                      .read(mcpConnectionsProvider.notifier)
                                      .reconnect(existing),
                                  icon: const Icon(Icons.refresh, size: 18),
                                ),
                              ],
                              if (isConnecting)
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 12),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              else if (isEnabled)
                                OutlinedButton(
                                  onPressed: () => _toggleComponentServer(
                                    spec,
                                    entry,
                                    existing,
                                    false,
                                    l10n,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  child: const Text('Выкл.'),
                                )
                              else
                                FilledButton.icon(
                                  onPressed: () => _toggleComponentServer(
                                    spec,
                                    entry,
                                    existing,
                                    true,
                                    l10n,
                                  ),
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: Icon(
                                    entry.authKey != null && existing == null
                                        ? LucideIcons.key_round
                                        : LucideIcons.play,
                                    size: 13,
                                  ),
                                  label: Text(
                                    entry.authKey != null && existing == null
                                        ? 'Ключ и запуск'
                                        : 'Запустить',
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                    if (isError && conn?.errorMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        conn!.errorMessage!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.redAccent,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

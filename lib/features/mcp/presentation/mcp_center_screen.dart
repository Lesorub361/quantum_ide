import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart' show McpServer;
import '../../../core/services/runtime_service.dart';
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
    required this.name,
    required this.packageName,
    required this.checkCommand,
    this.installCommand,
  });

  final String id;
  final String name;
  final String packageName;
  final String checkCommand;
  final String? installCommand;
}

const _mcpCategories = <String>[
  'Все',
  'Flutter / Dart',
  'Рассуждения',
  'Поиск и веб',
  'Разработка',
  'Файлы',
  'Облако',
];

const _mcpCatalog = <_McpCatalogEntry>[
  _McpCatalogEntry(
    id: 'preset_dart_flutter_mcp',
    name: 'Dart & Flutter MCP',
    description:
        'Официальный MCP-сервер Dart/Flutter: анализ кода, тесты, pub.dev, символы и форматирование (PRoot / Desktop).',
    url: 'dart mcp-server',
    transport: 'stdio',
    category: 'Flutter / Dart',
    tags: ['flutter', 'dart', 'analyze', 'local'],
  ),
  _McpCatalogEntry(
    id: 'preset_context7',
    name: 'Context7 Docs',
    description:
        'Актуальная документация и примеры API для Flutter, Dart, Riverpod, JS, Python и других библиотек.',
    url: 'https://mcp.context7.com/mcp',
    transport: 'streamableHttp',
    category: 'Flutter / Dart',
    tags: ['документация', 'flutter', 'dart', 'docs'],
  ),
  _McpCatalogEntry(
    id: 'preset_gitmcp_flutter',
    name: 'Flutter SDK (GitMCP)',
    description:
        'Прямой доступ к документации и исходникам flutter/flutter: виджеты, API, issues.',
    url: 'https://gitmcp.io/flutter/flutter',
    transport: 'streamableHttp',
    category: 'Flutter / Dart',
    tags: ['flutter', 'sdk', 'widgets', 'github'],
  ),
  _McpCatalogEntry(
    id: 'preset_gitmcp_dart',
    name: 'Dart SDK (GitMCP)',
    description:
        'Документация и исходники dart-lang/sdk: язык Dart, core-библиотеки и анализатор.',
    url: 'https://gitmcp.io/dart-lang/sdk',
    transport: 'streamableHttp',
    category: 'Flutter / Dart',
    tags: ['dart', 'sdk', 'github'],
  ),
  _McpCatalogEntry(
    id: 'preset_gitmcp_packages',
    name: 'Flutter Packages (GitMCP)',
    description:
        'Официальные пакеты flutter/packages: go_router, webview, camera, path_provider и др.',
    url: 'https://gitmcp.io/flutter/packages',
    transport: 'streamableHttp',
    category: 'Flutter / Dart',
    tags: ['flutter', 'packages', 'plugins'],
  ),
  _McpCatalogEntry(
    id: 'preset_gitmcp_riverpod',
    name: 'Riverpod (GitMCP)',
    description:
        'Документация и исходный код Riverpod — state management для Flutter.',
    url: 'https://gitmcp.io/rrousselGit/riverpod',
    transport: 'streamableHttp',
    category: 'Flutter / Dart',
    tags: ['riverpod', 'flutter', 'state'],
  ),
  _McpCatalogEntry(
    id: 'preset_local_thinking',
    name: 'Sequential Thinking',
    description:
        'Локальный сервер глубокого пошагового логического рассуждения, декомпозиции и планирования сложных задач.',
    url: 'npx -y @modelcontextprotocol/server-sequential-thinking',
    transport: 'stdio',
    category: 'Рассуждения',
    tags: ['мышление', 'планирование', 'reasoning', 'local'],
  ),
  _McpCatalogEntry(
    id: 'preset_local_memory',
    name: 'Memory Graph',
    description:
        'Граф знаний для долговременного сохранения фактов, сущностей и архитектурных решений между сессиями.',
    url: 'npx -y @modelcontextprotocol/server-memory',
    transport: 'stdio',
    category: 'Рассуждения',
    tags: ['память', 'граф знаний', 'memory', 'local'],
  ),
  _McpCatalogEntry(
    id: 'preset_exa',
    name: 'Exa Web & Code Search',
    description:
        'Живой нейропоиск по вебу, документации и примерам кода без необходимости локального запуска.',
    url: 'https://mcp.exa.ai/mcp',
    transport: 'streamableHttp',
    category: 'Поиск и веб',
    tags: ['поиск', 'веб', 'exa', 'code'],
  ),
  _McpCatalogEntry(
    id: 'preset_deepwiki',
    name: 'DeepWiki (GitHub)',
    description:
        'Изучение архитектуры, модулей и документации любых публичных GitHub-репозиториев.',
    url: 'https://mcp.deepwiki.com/mcp',
    transport: 'streamableHttp',
    category: 'Разработка',
    tags: ['github', 'wiki', 'архитектура'],
  ),
  _McpCatalogEntry(
    id: 'preset_gitmcp_any',
    name: 'GitMCP: любой репозиторий',
    description:
        'Динамический доступ к документации и исходникам любого репозитория на GitHub по запросу.',
    url: 'https://gitmcp.io/docs',
    transport: 'streamableHttp',
    category: 'Разработка',
    tags: ['github', 'docs', 'repos'],
  ),
  _McpCatalogEntry(
    id: 'preset_local_github',
    name: 'GitHub MCP (Токен)',
    description:
        'Работа с PR, issues, ветками и поиском кода на GitHub (требуется GITHUB_PERSONAL_ACCESS_TOKEN).',
    url: 'npx -y @modelcontextprotocol/server-github',
    transport: 'stdio',
    category: 'Разработка',
    tags: ['github', 'pr', 'issues', 'local'],
    authKey: 'GITHUB_PERSONAL_ACCESS_TOKEN',
    authHint: 'ghp_...',
  ),
  _McpCatalogEntry(
    id: 'preset_local_filesystem',
    name: 'Filesystem Access',
    description:
        'Стандартный локальный MCP-доступ к файлам проектов в каталоге /root/projects.',
    url: 'npx -y @modelcontextprotocol/server-filesystem /root/projects',
    transport: 'stdio',
    category: 'Файлы',
    tags: ['файлы', 'хранилище', 'filesystem', 'local'],
  ),
  _McpCatalogEntry(
    id: 'preset_local_firebase',
    name: 'Firebase MCP',
    description:
        'Управление Firestore, Authentication, Remote Config, Hosting и Crashlytics через Firebase CLI.',
    url: 'npx -y firebase-tools@latest mcp',
    transport: 'stdio',
    category: 'Облако',
    tags: ['firebase', 'firestore', 'cloud', 'local'],
  ),
  _McpCatalogEntry(
    id: 'preset_stitch',
    name: 'Stitch UI MCP (API-ключ)',
    description:
        'Генерация современных UI-экранов и дизайн-макетов через Google Stitch (требуется X-Goog-Api-Key).',
    url: 'https://stitch.googleapis.com/mcp',
    transport: 'streamableHttp',
    category: 'Облако',
    tags: ['ui', 'дизайн', 'stitch', 'cloud'],
    authKey: 'X-Goog-Api-Key',
    authHint: 'AIza...',
  ),
  _McpCatalogEntry(
    id: 'preset_mslearn',
    name: 'Microsoft Learn Docs',
    description:
        'Официальная документация Microsoft: Azure, .NET, TypeScript, Windows и инструменты разработки.',
    url: 'https://learn.microsoft.com/api/mcp',
    transport: 'streamableHttp',
    category: 'Облако',
    tags: ['microsoft', 'docs', 'typescript'],
  ),
  _McpCatalogEntry(
    id: 'preset_cloudflare_docs',
    name: 'Cloudflare Docs',
    description:
        'Документация Cloudflare Workers, Pages, R2 и D1 для деплоя веб-приложений и API.',
    url: 'https://docs.mcp.cloudflare.com/mcp',
    transport: 'streamableHttp',
    category: 'Облако',
    tags: ['cloudflare', 'workers', 'cloud'],
  ),
];

const _mcpComponents = <_McpComponentSpec>[
  _McpComponentSpec(
    id: 'dart',
    name: 'Dart & Flutter MCP',
    packageName: 'dart mcp-server (встроен в Flutter SDK)',
    checkCommand: 'command -v dart',
  ),
  _McpComponentSpec(
    id: 'thinking',
    name: 'Sequential Thinking',
    packageName: '@modelcontextprotocol/server-sequential-thinking',
    checkCommand:
        'npm list -g --depth=0 @modelcontextprotocol/server-sequential-thinking',
    installCommand:
        'npm install -g @modelcontextprotocol/server-sequential-thinking',
  ),
  _McpComponentSpec(
    id: 'memory',
    name: 'Memory Graph',
    packageName: '@modelcontextprotocol/server-memory',
    checkCommand: 'npm list -g --depth=0 @modelcontextprotocol/server-memory',
    installCommand: 'npm install -g @modelcontextprotocol/server-memory',
  ),
  _McpComponentSpec(
    id: 'filesystem',
    name: 'Filesystem Access',
    packageName: '@modelcontextprotocol/server-filesystem',
    checkCommand:
        'npm list -g --depth=0 @modelcontextprotocol/server-filesystem',
    installCommand: 'npm install -g @modelcontextprotocol/server-filesystem',
  ),
  _McpComponentSpec(
    id: 'github',
    name: 'GitHub MCP',
    packageName: '@modelcontextprotocol/server-github',
    checkCommand: 'npm list -g --depth=0 @modelcontextprotocol/server-github',
    installCommand: 'npm install -g @modelcontextprotocol/server-github',
  ),
  _McpComponentSpec(
    id: 'firebase',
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
  int _activeTab = 0; // 0 = MCP Серверы, 1 = Компоненты
  String _selectedCategory = 'Все';
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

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
      setState(() {
        _isCheckingComponents = false;
        _componentBanner = 'Не удалось проверить компоненты: $e';
      });
    }
  }

  Future<void> _installAllComponents() async {
    if (_isInstallingAll) return;
    setState(() {
      _isInstallingAll = true;
      _componentBanner = 'Установка стека MCP через npm (может занять 1-2 мин)…';
    });
    try {
      final runtime = ref.read(runtimeServiceProvider);
      final res = await runtime.runCommandDetailed(
        'npm install -g '
        '@modelcontextprotocol/server-sequential-thinking '
        '@modelcontextprotocol/server-memory '
        '@modelcontextprotocol/server-filesystem '
        '@modelcontextprotocol/server-github',
        timeout: const Duration(seconds: 240),
      );
      if (!mounted) return;
      setState(() {
        _isInstallingAll = false;
        _componentBanner = res.exitCode == 0
            ? 'Стек MCP успешно установлен ✓'
            : 'Ошибка установки (код ${res.exitCode}): ${(res.stderr.trim().isNotEmpty ? res.stderr : res.stdout).trim()}';
      });
      await _refreshComponentStatus();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInstallingAll = false;
        _componentBanner = 'Ошибка установки: $e';
      });
    }
  }

  Future<void> _installSingleComponent(_McpComponentSpec spec) async {
    final cmd = spec.installCommand;
    if (cmd == null || _installingIds.contains(spec.id)) return;
    setState(() {
      _installingIds.add(spec.id);
      _componentBanner = 'Установка ${spec.name}…';
    });
    try {
      final runtime = ref.read(runtimeServiceProvider);
      final res = await runtime.runCommandDetailed(
        cmd,
        timeout: const Duration(seconds: 180),
      );
      if (!mounted) return;
      setState(() {
        _installingIds.remove(spec.id);
        _componentBanner = res.exitCode == 0
            ? '${spec.name} установлен ✓'
            : 'Ошибка установки ${spec.name} (код ${res.exitCode}): ${(res.stderr.trim().isNotEmpty ? res.stderr : res.stdout).trim()}';
      });
      await _refreshComponentStatus();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _installingIds.remove(spec.id);
        _componentBanner = 'Ошибка установки ${spec.name}: $e';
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
    final keyCtrl = TextEditingController();
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Ключ для ${entry.name}'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                entry.transport == 'stdio'
                    ? 'Укажите переменную окружения ${entry.authKey}:'
                    : 'Укажите HTTP-заголовок ${entry.authKey}:',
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
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(keyCtrl.text.trim()),
            child: const Text('Подключить'),
          ),
        ],
      ),
    );
    keyCtrl.dispose();
    if (!mounted || saved == null || saved.isEmpty) return;
    await ref.read(mcpActionsProvider).saveServer(
          id: entry.id,
          name: entry.name,
          url: entry.url,
          transport: entry.transport,
          headers: {entry.authKey!: saved},
          connectNow: true,
        );
  }

  Future<void> _showAddCustomServerDialog() async {
    final nameCtrl = TextEditingController(text: 'my-mcp');
    final urlCtrl = TextEditingController();
    final headersCtrl = TextEditingController();
    var transport = 'streamableHttp';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Добавить свой MCP-сервер'),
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
                    decoration: const InputDecoration(
                      labelText: 'Название сервера',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: urlCtrl,
                    decoration: InputDecoration(
                      labelText: transport == 'stdio'
                          ? 'Команда (напр. dart mcp-server или npx -y ...)'
                          : 'URL (Streamable HTTP / SSE)',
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
                          ? 'Переменные окружения (KEY=VALUE, опционально)'
                          : 'Заголовки авторизации (Header: Value, опционально)',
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
              child: const Text('Отмена'),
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
              child: const Text('Добавить и подключить'),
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
      if (_selectedCategory != 'Все' && entry.category != _selectedCategory) {
        return false;
      }
      if (query.isEmpty) return true;
      return entry.name.toLowerCase().contains(query) ||
          entry.description.toLowerCase().contains(query) ||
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
            const Text(
              'Каталог и серверы MCP',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: connectedCount > 0
                    ? const Color(0xFF22C55E).withValues(alpha: 0.16)
                    : cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                connectedCount > 0
                    ? '$connectedCount активн. • $totalToolsCount инстр.'
                    : 'Не подключено',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: connectedCount > 0
                      ? const Color(0xFF22C55E)
                      : cs.onSurfaceVariant,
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
                  'Управление экосистемой Model Context Protocol: каталог серверов для Flutter и разработки, локальные компоненты и свои подключения.',
                  style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                ),
              ),
              // Segmented tabs (MCP Серверы | Компоненты)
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
                        label: 'MCP Серверы',
                        index: 0,
                        cs: cs,
                        isDark: isDark,
                      ),
                      _buildTabButton(
                        label: 'Компоненты',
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
                        cs: cs,
                        cardBg: cardBg,
                        borderColor: borderColor,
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
            hintText: 'Поиск серверов MCP (имя, теги, описание)…',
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
                    label: Text(cat),
                    selected: _selectedCategory == cat,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // "+ Добавить свой MCP-сервер" card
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
                  '+ Добавить свой MCP-сервер',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Подключите любой локальный скрипт (Dart / Node.js / Python) или удалённый HTTP / SSE-сервер.',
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
            'ПОЛЬЗОВАТЕЛЬСКИЕ СЕРВЕРЫ',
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
              return _buildServerCard(
                name: entry.name,
                description: entry.description,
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
                            name: entry.name,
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
      statusText = 'Отключён';
      statusColor = cs.onSurfaceVariant;
    } else {
      switch (status) {
        case McpStatus.connected:
          statusText = 'Включён • $toolCount инстр.';
          statusColor = const Color(0xFF22C55E);
        case McpStatus.connecting:
        case McpStatus.reconnecting:
          statusText = 'Подключение…';
          statusColor = Colors.amber;
        case McpStatus.error:
          statusText = 'Ошибка';
          statusColor = Colors.redAccent;
        case McpStatus.idle:
          statusText = 'Включён';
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
                      child: const Text('Повторить'),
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
                  tooltip: 'Переподключить',
                  icon: const Icon(Icons.refresh, size: 17),
                  visualDensity: VisualDensity.compact,
                  onPressed: onReconnect,
                ),
              if (isCustom && onDelete != null)
                IconButton(
                  tooltip: 'Удалить',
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

  Widget _buildComponentsTab({
    required ColorScheme cs,
    required Color cardBg,
    required Color borderColor,
  }) {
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
                label: const Text('Установить весь стек MCP в 1 клик'),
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
              child: const Text('Обновить статус'),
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
        const SizedBox(height: 14),
        for (final spec in _mcpComponents)
          Builder(
            builder: (_) {
              final installed = _componentInstalled[spec.id];
              final isInstalling = _installingIds.contains(spec.id);
              final statusLabel = _isCheckingComponents && installed == null
                  ? 'Проверка…'
                  : (installed == true ? 'Установлен' : 'Отсутствует');
              final statusColor = installed == true
                  ? const Color(0xFF22C55E)
                  : cs.onSurfaceVariant;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                spec.name,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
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
                            spec.packageName,
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                              fontFamily: 'JetBrainsMono',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (spec.installCommand != null)
                      FilledButton(
                        onPressed: isInstalling || installed == true
                            ? null
                            : () => _installSingleComponent(spec),
                        child: isInstalling
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(installed == true ? 'Готово' : 'Установить'),
                      ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

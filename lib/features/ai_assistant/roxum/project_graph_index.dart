import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quantum_agent/quantum_agent.dart' as qa;
import 'package:quantum_core_ffi/quantum_core_ffi.dart';

class _IndexedFileRecord {
  final int mtimeMs;
  final int sizeBytes;
  final List<String> imports;
  final List<String> screens;
  final List<String> uiLabels;
  final List<String> symbols;
  final List<String> routes;

  const _IndexedFileRecord({
    required this.mtimeMs,
    required this.sizeBytes,
    required this.imports,
    required this.screens,
    required this.uiLabels,
    required this.symbols,
    required this.routes,
  });

  Map<String, dynamic> toJson() => {
    'mtimeMs': mtimeMs,
    'sizeBytes': sizeBytes,
    'imports': imports,
    'screens': screens,
    'uiLabels': uiLabels,
    'symbols': symbols,
    'routes': routes,
  };

  factory _IndexedFileRecord.fromJson(Map<String, dynamic> j) =>
      _IndexedFileRecord(
        mtimeMs: (j['mtimeMs'] as num?)?.toInt() ?? 0,
        sizeBytes: (j['sizeBytes'] as num?)?.toInt() ?? 0,
        imports: (j['imports'] as List?)?.map((e) => e.toString()).toList() ??
            const [],
        screens: (j['screens'] as List?)?.map((e) => e.toString()).toList() ??
            const [],
        uiLabels: (j['uiLabels'] as List?)?.map((e) => e.toString()).toList() ??
            const [],
        symbols: (j['symbols'] as List?)?.map((e) => e.toString()).toList() ??
            const [],
        routes: (j['routes'] as List?)?.map((e) => e.toString()).toList() ??
            const [],
      );
}

/// Deterministic, incremental, mtime-cached project graph and persistent
/// `.quantum_ide/PROJECT_MAP.md` generator (inspired by Graphify).
///
/// Maps folders, screens/windows/tabs/sheets/dialogs, interactive buttons and
/// UI labels, routes, symbols, and file import dependencies so Roxum knows
/// immediately where everything lives on every new chat without rescanning the
/// entire repository or burning extra tokens.
class ProjectGraphIndex {
  ProjectGraphIndex._();
  static final ProjectGraphIndex instance = ProjectGraphIndex._();

  static const String metaDirName = '.quantum_ide';
  static const String graphFileName = 'project_graph.json';
  static const String mapFileName = 'PROJECT_MAP.md';
  static const String _notesStart = '<!-- CUSTOM_NOTES_START -->';
  static const String _notesEnd = '<!-- CUSTOM_NOTES_END -->';

  static const Set<String> _skipDirs = {
    '.git',
    '.dart_tool',
    '.gradle',
    '.idea',
    '.vscode',
    '.quantum_ide',
    '.quantum',
    'node_modules',
    'build',
    'dist',
    'target',
    '__pycache__',
    '.venv',
    'venv',
    'pods',
    'ephemeral',
  };

  static const Set<String> _sourceExts = {
    '.dart',
    '.ts',
    '.tsx',
    '.js',
    '.jsx',
    '.mjs',
    '.py',
    '.rs',
    '.go',
    '.kt',
    '.java',
    '.html',
    '.vue',
    '.svelte',
  };

  static final _dartImportRe = RegExp(
    r'''(?:import|export|part)\s+['"]([^'"]+)['"]''',
  );
  static final _jsImportRe = RegExp(
    r'''(?:import\s+[^'"]*from\s+|require\s*\(\s*|export\s+[^'"]*from\s+)['"]([^'"]+)['"]''',
  );
  static final _pyImportRe = RegExp(
    r'''^(?:from\s+([A-Za-z0-9_.]+)\s+import|import\s+([A-Za-z0-9_.]+))''',
    multiLine: true,
  );
  static final _screenClassRe = RegExp(
    r'\bclass\s+([A-Z][A-Za-z0-9_]*(?:Screen|Page|Sheet|Dialog|Panel|View|Modal|Tab|Drawer|Widget|Card))\b',
  );
  static final _jsCompRe = RegExp(
    r'\b(?:export\s+(?:default\s+)?function|function|const)\s+([A-Z][A-Za-z0-9_]*(?:Screen|Page|Sheet|Dialog|Panel|View|Modal|Tab|Drawer|Layout|Header|Sidebar))\b',
  );
  static final _classOrFnRe = RegExp(
    r'\b(?:class|enum|mixin|struct|interface)\s+([A-Z][A-Za-z0-9_]{2,})\b',
  );
  static final _uiTextRe = RegExp(
    r'''(?:Text\s*\(\s*|tooltip\s*:\s*|labelText\s*:\s*|hintText\s*:\s*|aria-label\s*=\s*|title\s*:\s*(?:const\s+)?Text\s*\(\s*|label\s*:\s*(?:const\s+)?Text\s*\(\s*)['"]([^'"\n\\]{2,42})['"]''',
  );
  static final _htmlBtnRe = RegExp(
    r'<(?:button|a)[^>]*>\s*([^<>\n]{2,36}?)\s*</(?:button|a)>',
    caseSensitive: false,
  );
  static final _routeRe = RegExp(
    r'''(?:path\s*:\s*|route\s*:\s*|GoRoute\([^)]*path\s*:\s*)['"](/[^'"\s]{0,40})['"]''',
  );

  final Map<String, Map<String, _IndexedFileRecord>> _memCache = {};
  Timer? _bgRefreshTimer;

  /// Clears the in-memory cache (used when switching workspaces or benchmarking).
  void clearCache() {
    _bgRefreshTimer?.cancel();
    _bgRefreshTimer = null;
    _memCache.clear();
  }

  /// Debounced, non-blocking background refresh of `.quantum_ide/project_graph.qbg`
  /// and `.quantum_ide/PROJECT_MAP.md` after agent file edits/creations.
  void scheduleBackgroundRefresh(String workspace) {
    final root = workspace.trim();
    if (root.isEmpty) return;
    _bgRefreshTimer?.cancel();
    _bgRefreshTimer = Timer(const Duration(milliseconds: 800), () {
      _bgRefreshTimer = null;
      if (!Directory(root).existsSync()) return;
      if (QuantumCoreBridge.instance.isAvailable) {
        QuantumCoreBridge.instance.refreshProjectGraph(
          workspace: root,
          includeRecords: false,
          persist: true,
        );
      } else {
        refreshWorkspace(root);
      }
    });
  }

  /// Ensures `.quantum_ide/project_graph.json` and `.quantum_ide/PROJECT_MAP.md`
  /// exist and are up to date (incremental by `mtime` + `sizeBytes`).
  ///
  /// Uses the parallel Rust engine (`QuantumCoreBridge.refreshProjectGraph`)
  /// when available, falling back to pure Dart otherwise.
  Future<Map<String, _IndexedFileRecord>> refreshWorkspace(
    String workspace, {
    bool forceClearCache = false,
  }) async {
    final root = workspace.trim();
    if (root.isEmpty || !Directory(root).existsSync()) return const {};

    if (QuantumCoreBridge.instance.isAvailable) {
      final native = await QuantumCoreBridge.instance.refreshProjectGraph(
        workspace: root,
        includeRecords: true,
        persist: true,
        forceClearCache: forceClearCache,
      );
      if (native != null && native.ok && native.records != null) {
        final mapped = <String, _IndexedFileRecord>{
          for (final e in native.records!.entries)
            e.key: _IndexedFileRecord(
              mtimeMs: e.value.mtimeMs,
              sizeBytes: e.value.sizeBytes,
              imports: e.value.imports,
              screens: e.value.screens,
              uiLabels: e.value.uiLabels,
              symbols: e.value.symbols,
              routes: e.value.routes,
            ),
        };
        _memCache[root] = mapped;
        return mapped;
      }
    }

    if (forceClearCache) _memCache.remove(root);

    final metaDir = Directory(p.join(root, metaDirName));
    final graphFile = File(p.join(metaDir.path, graphFileName));
    final mapFile = File(p.join(metaDir.path, mapFileName));

    Map<String, _IndexedFileRecord> records = _memCache[root] ?? {};
    if (records.isEmpty && graphFile.existsSync()) {
      try {
        final decoded = jsonDecode(await graphFile.readAsString());
        if (decoded is Map && decoded['files'] is Map) {
          final filesMap = decoded['files'] as Map;
          records = {
            for (final e in filesMap.entries)
              if (e.value is Map)
                e.key.toString(): _IndexedFileRecord.fromJson(
                  Map<String, dynamic>.from(e.value as Map),
                ),
          };
        }
      } catch (_) {}
    }

    final seen = <String>{};
    var changed = false;
    final maxFiles = 1200;

    void walk(Directory dir, int depth) {
      if (seen.length >= maxFiles || depth > 8) return;
      List<FileSystemEntity> entries;
      try {
        entries = dir.listSync(followLinks: false);
      } catch (_) {
        return;
      }
      for (final entity in entries) {
        if (seen.length >= maxFiles) break;
        final name = p.basename(entity.path);
        if (_skipDirs.contains(name)) continue;
        if (entity is Directory) {
          walk(entity, depth + 1);
        } else if (entity is File) {
          final ext = p.extension(name).toLowerCase();
          if (!_sourceExts.contains(ext)) continue;
          final rel = p.relative(entity.path, from: root).replaceAll('\\', '/');
          seen.add(rel);
          try {
            final stat = entity.statSync();
            if (stat.size > 384 * 1024) continue;
            final mtimeMs = stat.modified.millisecondsSinceEpoch;
            final cached = records[rel];
            if (cached != null &&
                cached.mtimeMs == mtimeMs &&
                cached.sizeBytes == stat.size) {
              continue;
            }
            final text = entity.readAsStringSync();
            records[rel] = _analyzeFile(ext, mtimeMs, stat.size, text);
            changed = true;
          } catch (_) {}
        }
      }
    }

    walk(Directory(root), 0);
    final removed = records.keys.where((k) => !seen.contains(k)).toList();
    if (removed.isNotEmpty) {
      for (final k in removed) {
        records.remove(k);
      }
      changed = true;
    }

    _memCache[root] = records;

    if (changed || !graphFile.existsSync() || !mapFile.existsSync()) {
      await _persist(root, records);
    }
    return records;
  }

  _IndexedFileRecord _analyzeFile(
    String ext,
    int mtimeMs,
    int sizeBytes,
    String text,
  ) {
    final imports = <String>{};
    if (ext == '.dart') {
      for (final m in _dartImportRe.allMatches(text)) {
        final v = m.group(1)?.trim() ?? '';
        if (v.isNotEmpty) imports.add(v);
      }
    } else if (ext == '.py') {
      for (final m in _pyImportRe.allMatches(text)) {
        final v = (m.group(1) ?? m.group(2) ?? '').trim();
        if (v.isNotEmpty) imports.add(v);
      }
    } else {
      for (final m in _jsImportRe.allMatches(text)) {
        final v = m.group(1)?.trim() ?? '';
        if (v.isNotEmpty) imports.add(v);
      }
    }

    final screens = <String>{};
    for (final m in _screenClassRe.allMatches(text)) {
      screens.add(m.group(1)!);
    }
    if (ext != '.dart') {
      for (final m in _jsCompRe.allMatches(text)) {
        screens.add(m.group(1)!);
      }
    }

    final symbols = <String>{};
    for (final m in _classOrFnRe.allMatches(text)) {
      final s = m.group(1)!;
      if (!screens.contains(s)) symbols.add(s);
      if (symbols.length >= 16) break;
    }

    final uiLabels = <String>{};
    for (final m in _uiTextRe.allMatches(text)) {
      final lbl = (m.group(1) ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
      if (lbl.length >= 2 &&
          !lbl.contains(r'$') &&
          !lbl.startsWith('http') &&
          RegExp(r'[A-Za-zА-Яа-яЁё]').hasMatch(lbl)) {
        uiLabels.add(lbl);
        if (uiLabels.length >= 18) break;
      }
    }
    if (ext == '.html' || ext == '.tsx' || ext == '.jsx' || ext == '.vue') {
      for (final m in _htmlBtnRe.allMatches(text)) {
        final lbl = (m.group(1) ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
        if (lbl.length >= 2 && !lbl.contains('{')) {
          uiLabels.add(lbl);
          if (uiLabels.length >= 20) break;
        }
      }
    }

    final routes = <String>{};
    for (final m in _routeRe.allMatches(text)) {
      final r = m.group(1)?.trim() ?? '';
      if (r.isNotEmpty) routes.add(r);
      if (routes.length >= 10) break;
    }

    return _IndexedFileRecord(
      mtimeMs: mtimeMs,
      sizeBytes: sizeBytes,
      imports: imports.take(24).toList(growable: false),
      screens: screens.take(12).toList(growable: false),
      uiLabels: uiLabels.take(18).toList(growable: false),
      symbols: symbols.take(16).toList(growable: false),
      routes: routes.take(10).toList(growable: false),
    );
  }

  String _extractCustomNotes(File mapFile) {
    if (!mapFile.existsSync()) return '';
    try {
      final content = mapFile.readAsStringSync();
      final s = content.indexOf(_notesStart);
      final e = content.indexOf(_notesEnd);
      if (s != -1 && e > s) {
        return content.substring(s + _notesStart.length, e).trim();
      }
    } catch (_) {}
    return '';
  }

  Future<void> _atomicWrite(File target, String content) async {
    await target.parent.create(recursive: true);
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsString(content);
    await tmp.rename(target.path);
  }

  Future<void> _persist(
    String root,
    Map<String, _IndexedFileRecord> records,
  ) async {
    final metaDir = Directory(p.join(root, metaDirName));
    final graphFile = File(p.join(metaDir.path, graphFileName));
    final mapFile = File(p.join(metaDir.path, mapFileName));
    final existingNotes = _extractCustomNotes(mapFile);

    await _atomicWrite(
      graphFile,
      jsonEncode({
        'version': 1,
        'updatedAt': DateTime.now().toIso8601String(),
        'fileCount': records.length,
        'files': {for (final e in records.entries) e.key: e.value.toJson()},
      }),
    );

    final md = _renderMarkdown(root, records, existingNotes);
    await _atomicWrite(mapFile, md);
  }

  String _renderMarkdown(
    String root,
    Map<String, _IndexedFileRecord> records,
    String customNotes,
  ) {
    final buf = StringBuffer();
    buf.writeln('# Project Map (auto-maintained by Quantum IDE Roxum)');
    buf.writeln();
    buf.writeln(
      'Generated: `${DateTime.now().toIso8601String().split('.').first}` · Files indexed: **${records.length}**',
    );
    buf.writeln(
      '> Read this file first on every new chat instead of rescanning the whole project.',
    );
    buf.writeln();

    // Folders summary
    final folderCounts = <String, int>{};
    for (final rel in records.keys) {
      final parts = rel.split('/');
      final top = parts.length >= 2 ? '${parts[0]}/${parts[1]}' : parts[0];
      folderCounts[top] = (folderCounts[top] ?? 0) + 1;
    }
    final topFolders = folderCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    buf.writeln('## Folders');
    for (final f in topFolders.take(24)) {
      buf.writeln('- `${f.key}` (${f.value} files)');
    }
    buf.writeln();

    // Routes
    final routes = <String>[];
    for (final e in records.entries) {
      for (final r in e.value.routes) {
        routes.add('- `$r` → `${e.key}`');
      }
    }
    if (routes.isNotEmpty) {
      buf.writeln('## Routes');
      for (final line in routes.take(30)) {
        buf.writeln(line);
      }
      buf.writeln();
    }

    // Screens, Windows, Tabs, Sheets, Buttons
    final uiFiles = records.entries
        .where((e) => e.value.screens.isNotEmpty || e.value.uiLabels.isNotEmpty)
        .toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    buf.writeln('## Screens, Windows, Tabs & Buttons');
    for (final e in uiFiles.take(80)) {
      final sc = e.value.screens.take(4).join(', ');
      final lb = e.value.uiLabels.take(8).map((x) => '"$x"').join(', ');
      final parts = <String>[
        if (sc.isNotEmpty) 'UI: $sc',
        if (lb.isNotEmpty) 'Labels: $lb',
      ];
      buf.writeln('- `${e.key}` — ${parts.join(' | ')}');
    }
    buf.writeln();

    // Key Symbols / Services
    final keyFiles = records.entries
        .where((e) => e.value.symbols.isNotEmpty)
        .toList()
      ..sort((a, b) => b.value.symbols.length.compareTo(a.value.symbols.length));
    buf.writeln('## Core Classes & Services');
    for (final e in keyFiles.take(40)) {
      buf.writeln(
        '- `${e.key}`: ${e.value.symbols.take(6).join(', ')}',
      );
    }
    buf.writeln();

    buf.writeln('## Custom Notes (persisted across chats)');
    buf.writeln(_notesStart);
    if (customNotes.isNotEmpty) {
      buf.writeln(customNotes);
    }
    buf.writeln(_notesEnd);
    return buf.toString();
  }

  /// Appends a persistent note (e.g. button location, tab name, architecture
  /// decision) to `.quantum_ide/PROJECT_MAP.md` so future chats remember it.
  Future<void> appendNote(String workspace, String note) async {
    final clean = note.trim();
    if (clean.isEmpty) return;
    final records = await refreshWorkspace(workspace);
    final mapFile = File(p.join(workspace, metaDirName, mapFileName));
    final prev = _extractCustomNotes(mapFile);
    final nextLines = <String>[
      if (prev.isNotEmpty) prev,
      '- $clean',
    ];
    // Cap notes softly to keep prompt injection concise (latest 40 lines).
    final merged = nextLines
        .join('\n')
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .toList();
    final kept = merged.length > 40 ? merged.sublist(merged.length - 40) : merged;
    await _atomicWrite(
      mapFile,
      _renderMarkdown(workspace, records, kept.join('\n')),
    );
  }

  /// Builds a token-compact summary of `.quantum_ide/PROJECT_MAP.md` for
  /// automatic injection into every new chat's system prompt.
  Future<String> buildPromptSummary(
    String workspace, {
    int maxChars = 3200,
  }) async {
    final root = workspace.trim();
    if (root.isEmpty || !Directory(root).existsSync()) return '';
    var refreshedByRust = false;
    if (QuantumCoreBridge.instance.isAvailable) {
      final native = await QuantumCoreBridge.instance.refreshProjectGraph(
        workspace: root,
        includeRecords: false,
        persist: true,
      );
      refreshedByRust = native != null && native.ok;
    }
    if (!refreshedByRust) {
      await refreshWorkspace(root);
    }
    final mapFile = File(p.join(root, metaDirName, mapFileName));
    if (!mapFile.existsSync()) return '';
    try {
      final text = await mapFile.readAsString();
      if (text.length <= maxChars) return text;
      final notes = _extractCustomNotes(mapFile);
      final head = text.substring(0, maxChars - (notes.isNotEmpty ? 600 : 80));
      if (notes.isNotEmpty) {
        final trimmedNotes =
            notes.length > 500 ? notes.substring(notes.length - 500) : notes;
        return '$head\n...\n## Custom Notes\n$trimmedNotes\n[Full map: .quantum_ide/PROJECT_MAP.md — use getProjectMap to query.]';
      }
      return '$head\n...\n[Full map: .quantum_ide/PROJECT_MAP.md — use getProjectMap to query.]';
    } catch (_) {
      return '';
    }
  }

  /// Looks up a specific UI label / button / screen / symbol / file path and
  /// its 1-2 hop import neighbors in the project graph.
  Future<String> query(
    String workspace, {
    String? filePath,
    String? search,
  }) async {
    final records = await refreshWorkspace(workspace);
    if (records.isEmpty) {
      return 'Project graph is empty for "$workspace".';
    }
    final targetPath = (filePath ?? '').trim().replaceAll('\\', '/');
    if (targetPath.isNotEmpty) {
      final rec = records[targetPath];
      if (rec == null) {
        final candidates = records.keys
            .where((k) => k.toLowerCase().contains(targetPath.toLowerCase()))
            .take(12)
            .toList();
        return candidates.isEmpty
            ? 'File "$targetPath" not found in project graph.'
            : 'Closest files:\n${candidates.map((c) => '- $c').join('\n')}';
      }
      final baseName = p.basenameWithoutExtension(targetPath);
      final incoming = records.entries
          .where(
            (e) =>
                e.key != targetPath &&
                e.value.imports.any(
                  (imp) => imp.contains(targetPath) || imp.endsWith('/$baseName.dart') || imp.contains(baseName),
                ),
          )
          .map((e) => e.key)
          .take(20)
          .toList();
      final buf = StringBuffer();
      buf.writeln('File: $targetPath');
      if (rec.screens.isNotEmpty) buf.writeln('Screens/Widgets: ${rec.screens.join(', ')}');
      if (rec.uiLabels.isNotEmpty) buf.writeln('Buttons/Labels: ${rec.uiLabels.map((l) => '"$l"').join(', ')}');
      if (rec.symbols.isNotEmpty) buf.writeln('Symbols: ${rec.symbols.join(', ')}');
      if (rec.routes.isNotEmpty) buf.writeln('Routes: ${rec.routes.join(', ')}');
      buf.writeln('Imports (${rec.imports.length}): ${rec.imports.take(15).join(', ')}');
      buf.writeln('Imported by (${incoming.length}): ${incoming.join(', ')}');
      return buf.toString();
    }

    final q = (search ?? '').trim().toLowerCase();
    if (q.isNotEmpty) {
      final hits = <String>[];
      for (final e in records.entries) {
        final r = e.value;
        final matchedLabels = r.uiLabels.where((l) => l.toLowerCase().contains(q)).toList();
        final matchedScreens = r.screens.where((s) => s.toLowerCase().contains(q)).toList();
        final matchedSyms = r.symbols.where((s) => s.toLowerCase().contains(q)).toList();
        final matchedRoutes = r.routes.where((s) => s.toLowerCase().contains(q)).toList();
        if (e.key.toLowerCase().contains(q) ||
            matchedLabels.isNotEmpty ||
            matchedScreens.isNotEmpty ||
            matchedSyms.isNotEmpty ||
            matchedRoutes.isNotEmpty) {
          final bits = <String>[
            if (matchedScreens.isNotEmpty) 'UI: ${matchedScreens.join(', ')}',
            if (matchedLabels.isNotEmpty) 'Labels: ${matchedLabels.map((l) => '"$l"').join(', ')}',
            if (matchedSyms.isNotEmpty) 'Symbols: ${matchedSyms.join(', ')}',
            if (matchedRoutes.isNotEmpty) 'Routes: ${matchedRoutes.join(', ')}',
          ];
          hits.add('- `${e.key}`${bits.isEmpty ? '' : ' — ${bits.join(' | ')}'}');
          if (hits.length >= 25) break;
        }
      }
      return hits.isEmpty
          ? 'No project map entries matched "$search".'
          : 'Matches for "$search":\n${hits.join('\n')}';
    }

    return buildPromptSummary(workspace, maxChars: 6000);
  }
}

/// Built-in agent tool exposing `.quantum_ide/PROJECT_MAP.md` & dependency graph.
class GetProjectMapTool extends qa.Tool {
  const GetProjectMapTool({required this.workspaceHostPath});

  final String workspaceHostPath;

  @override
  qa.ToolSpec get spec => const qa.ToolSpec(
    name: 'getProjectMap',
    description:
        'Queries the persistent `.quantum_ide/PROJECT_MAP.md` knowledge graph '
        'mapping folders, screens, tabs, buttons/labels, routes, symbols, and '
        'import relationships. Always use this before scanning multiple files '
        'so you jump straight to the right file and save tokens.',
    parameters: {
      'type': 'object',
      'properties': {
        'query': {
          'type': 'string',
          'description': 'Search term for a button label, screen, tab, route, or symbol name.',
        },
        'filePath': {
          'type': 'string',
          'description': 'Relative file path to inspect imports, reverse importers, UI widgets, and labels.',
        },
      },
    },
  );

  @override
  qa.ToolRisk get risk => qa.ToolRisk.read;

  @override
  bool get supportsParallelExecution => true;

  @override
  bool isExploratory(Map<String, Object?> args) => true;

  @override
  Duration get timeout => const Duration(seconds: 25);

  @override
  Future<qa.ToolOutcome> run(
    Map<String, Object?> args,
    qa.ToolContext ctx,
  ) async {
    if (workspaceHostPath.trim().isEmpty) {
      return const qa.ToolOutcome.error('No active workspace open.');
    }
    try {
      final out = await ProjectGraphIndex.instance.query(
        workspaceHostPath,
        filePath: args['filePath']?.toString(),
        search: args['query']?.toString(),
      );
      return qa.ToolOutcome.ok(out);
    } catch (e) {
      return qa.ToolOutcome.error('Failed to query project map: $e');
    }
  }
}

/// Lets Roxum record newly discovered UI/architecture facts into
/// `.quantum_ide/PROJECT_MAP.md` so future chats immediately know them.
class UpdateProjectMapNoteTool extends qa.Tool {
  const UpdateProjectMapNoteTool({required this.workspaceHostPath});

  final String workspaceHostPath;

  @override
  qa.ToolSpec get spec => const qa.ToolSpec(
    name: 'updateProjectMapNote',
    description:
        'Saves a concise note into `.quantum_ide/PROJECT_MAP.md` documenting '
        'where a button, tab, screen, service, or workflow lives so future '
        'chats jump straight there without rescanning the project.',
    parameters: {
      'type': 'object',
      'properties': {
        'note': {
          'type': 'string',
          'description':
              'One-line factual location note (e.g. "Settings -> GPU button is in lib/features/settings/ui/local_models_screen.dart").',
        },
      },
      'required': ['note'],
    },
  );

  @override
  qa.ToolRisk get risk => qa.ToolRisk.write;

  @override
  bool get supportsParallelExecution => false;

  @override
  bool isExploratory(Map<String, Object?> args) => false;

  @override
  Duration get timeout => const Duration(seconds: 15);

  @override
  Future<qa.ToolOutcome> run(
    Map<String, Object?> args,
    qa.ToolContext ctx,
  ) async {
    final note = args['note']?.toString().trim() ?? '';
    if (workspaceHostPath.trim().isEmpty) {
      return const qa.ToolOutcome.error('No active workspace open.');
    }
    if (note.isEmpty) {
      return const qa.ToolOutcome.error('Note cannot be empty.');
    }
    try {
      await ProjectGraphIndex.instance.appendNote(workspaceHostPath, note);
      return const qa.ToolOutcome.ok(
        'Saved note to .quantum_ide/PROJECT_MAP.md.',
      );
    } catch (e) {
      return qa.ToolOutcome.error('Failed to update PROJECT_MAP.md: $e');
    }
  }
}

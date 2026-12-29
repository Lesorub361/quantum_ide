import 'dart:collection';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:quantum_core_ffi/quantum_core_ffi.dart';

/// A single code symbol definition discovered by [CodeSymbolIndex].
class CodeSymbolEntry {
  const CodeSymbolEntry({
    required this.name,
    required this.kind,
    required this.relativePath,
    required this.line,
    required this.signature,
  });

  final String name;
  final String kind;
  final String relativePath;
  final int line;
  final String signature;
}

/// A single symbol reference / usage site discovered by [CodeSymbolIndex].
class CodeReferenceEntry {
  const CodeReferenceEntry({
    required this.relativePath,
    required this.line,
    required this.code,
    required this.isDefinition,
  });

  final String relativePath;
  final int line;
  final String code;
  final bool isDefinition;
}

/// Fast, offline, mtime-cached symbol index & reference finder for polyglot
/// workspaces (Dart/Flutter, TS/JS, Python, Kotlin, Java, Rust, Go, C/C++).
///
/// Gives the agent instant LSP-like `findSymbol` and `findReferences` without
/// running expensive repeated `grepInFiles` scans or loading external binaries.
class CodeSymbolIndex {
  CodeSymbolIndex._();

  static final CodeSymbolIndex instance = CodeSymbolIndex._();

  static const Set<String> _ignoredDirs = {
    '.git',
    '.dart_tool',
    '.idea',
    '.vscode',
    '.gradle',
    '.quantum',
    'build',
    'node_modules',
    'Pods',
    'dist',
    'target',
    '__pycache__',
    '.venv',
    'venv',
  };

  static const Set<String> _sourceExts = {
    '.dart',
    '.ts',
    '.tsx',
    '.js',
    '.jsx',
    '.mjs',
    '.py',
    '.kt',
    '.kts',
    '.java',
    '.rs',
    '.go',
    '.c',
    '.cc',
    '.cpp',
    '.h',
    '.hpp',
    '.swift',
  };

  static const int _maxCachedFiles = 2000;
  String? _lastWorkspace;
  final LinkedHashMap<String, ({int stampMs, List<CodeSymbolEntry> symbols})>
  _cache = LinkedHashMap();

  /// Clears cached symbols (call when switching or closing workspaces).
  void clearCache() {
    _cache.clear();
    _lastWorkspace = null;
  }

  void _touchCache(
    String path,
    ({int stampMs, List<CodeSymbolEntry> symbols}) value,
  ) {
    _cache.remove(path);
    _cache[path] = value;
    while (_cache.length > _maxCachedFiles) {
      _cache.remove(_cache.keys.first);
    }
  }

  static final List<({String kind, RegExp regex})> _patterns = [
    (
      kind: 'class',
      regex: RegExp(
        r'^\s*(?:abstract\s+|base\s+|final\s+|sealed\s+|interface\s+|export\s+|public\s+|private\s+|internal\s+|data\s+|open\s+|pub\s+)*'
        r'(?:class|struct|interface|trait)\s+([A-Za-z_][A-Za-z0-9_]*)',
      ),
    ),
    (
      kind: 'enum',
      regex: RegExp(
        r'^\s*(?:export\s+|public\s+|pub\s+)?enum\s+(?:class\s+)?([A-Za-z_][A-Za-z0-9_]*)',
      ),
    ),
    (
      kind: 'mixin',
      regex: RegExp(
        r'^\s*(?:base\s+)?mixin\s+([A-Za-z_][A-Za-z0-9_]*)',
      ),
    ),
    (
      kind: 'extension',
      regex: RegExp(
        r'^\s*extension\s+(?:type\s+)?([A-Za-z_][A-Za-z0-9_]*)',
      ),
    ),
    (
      kind: 'typedef',
      regex: RegExp(
        r'^\s*(?:export\s+|pub\s+)?(?:typedef|type)\s+([A-Za-z_][A-Za-z0-9_]*)\s*[=<]',
      ),
    ),
    (
      kind: 'provider',
      regex: RegExp(
        r'^\s*(?:final|const)\s+([a-zA-Z_][A-Za-z0-9_]*Provider)\s*=',
      ),
    ),
    (
      kind: 'function',
      regex: RegExp(
        r'^\s*(?:export\s+)?(?:async\s+)?(?:def|fn|func|fun|function)\s+([A-Za-z_][A-Za-z0-9_]*)',
      ),
    ),
    // Top-level / class methods in Dart/Java/Kotlin/C++: `ReturnType name(`
    (
      kind: 'method',
      regex: RegExp(
        r'^\s*(?:static\s+|external\s+|override\s+|Future<[^>]+>\s+|Stream<[^>]+>\s+|void\s+|bool\s+|int\s+|double\s+|String\s+|Widget\s+|[A-Z][A-Za-z0-9_<>, ?]*\s+)'
        r'(?:get\s+|set\s+)?([a-zA-Z_][A-Za-z0-9_]*)\s*(?:<[^>]+>)?\s*\(',
      ),
    ),
  ];

  static const Set<String> _nonSymbolKeywords = {
    'if',
    'for',
    'while',
    'switch',
    'catch',
    'return',
    'assert',
    'super',
    'this',
    'new',
    'const',
    'final',
    'var',
    'else',
    'case',
    'throw',
    'yield',
    'await',
  };

  /// Indexes (incrementally) and searches symbols matching [query] inside [workspace].
  Future<List<CodeSymbolEntry>> findSymbol(
    String workspace,
    String query, {
    String? kindFilter,
    int limit = 25,
  }) async {
    if (QuantumCoreBridge.instance.isAvailable) {
      final rustSyms = await QuantumCoreBridge.instance.indexWorkspaceSymbols(
        workspace: workspace,
        query: query,
        kind: kindFilter,
        limit: limit,
      );
      if (rustSyms != null) {
        return [
          for (final s in rustSyms)
            CodeSymbolEntry(
              name: s.name,
              kind: s.kind,
              relativePath: s.relativePath,
              line: s.startLine,
              signature: s.signature,
            ),
        ];
      }
    }

    if (_lastWorkspace != null && _lastWorkspace != workspace) {
      _cache.clear();
    }
    _lastWorkspace = workspace;

    final q = query.trim().toLowerCase();
    final files = await _listSourceFiles(workspace);
    final all = <CodeSymbolEntry>[];
    final toParse = <({String path, String rel, int stampMs})>[];

    for (final file in files) {
      try {
        final stat = await file.stat();
        if (stat.size > 512 * 1024) continue;
        final stampMs = stat.modified.millisecondsSinceEpoch ^ stat.size;
        final cached = _cache[file.path];
        if (cached != null && cached.stampMs == stampMs) {
          _touchCache(file.path, cached);
          all.addAll(cached.symbols);
        } else {
          final rel = p
              .relative(file.path, from: workspace)
              .replaceAll('\\', '/');
          toParse.add((path: file.path, rel: rel, stampMs: stampMs));
        }
      } catch (_) {}
    }

    if (toParse.isNotEmpty) {
      final parsed = await Isolate.run(() {
        final batch = <({String path, int stampMs, List<CodeSymbolEntry> symbols})>[];
        for (final item in toParse) {
          try {
            final content = File(item.path).readAsStringSync();
            final symbols = extractSymbolsFromText(item.rel, content);
            batch.add((
              path: item.path,
              stampMs: item.stampMs,
              symbols: symbols,
            ));
          } catch (_) {}
        }
        return batch;
      });
      for (final entry in parsed) {
        _touchCache(entry.path, (stampMs: entry.stampMs, symbols: entry.symbols));
        all.addAll(entry.symbols);
      }
    }

    final kindNorm = kindFilter?.trim().toLowerCase();
    final scored = <({int score, CodeSymbolEntry entry})>[];
    for (final s in all) {
      if (kindNorm != null &&
          kindNorm.isNotEmpty &&
          s.kind.toLowerCase() != kindNorm) {
        continue;
      }
      if (q.isEmpty) {
        scored.add((score: 10, entry: s));
        continue;
      }
      final nameLower = s.name.toLowerCase();
      final pathLower = s.relativePath.toLowerCase();
      int score = 0;
      if (nameLower == q) {
        score = 100;
      } else if (nameLower.startsWith(q)) {
        score = 80;
      } else if (nameLower.contains(q)) {
        score = 60;
      } else if (_subsequenceMatch(nameLower, q)) {
        score = 40;
      } else if (pathLower.contains(q)) {
        score = 20;
      }
      if (score > 0) {
        // Boost primary type declarations slightly over local methods.
        if (s.kind == 'class' ||
            s.kind == 'enum' ||
            s.kind == 'provider' ||
            s.kind == 'mixin') {
          score += 5;
        }
        scored.add((score: score, entry: s));
      }
    }

    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final byLen = a.entry.name.length.compareTo(b.entry.name.length);
      if (byLen != 0) return byLen;
      return a.entry.relativePath.compareTo(b.entry.relativePath);
    });
    return [for (final s in scored.take(limit)) s.entry];
  }

  /// Finds every definition and word-boundary reference to [symbol] in [workspace].
  Future<List<CodeReferenceEntry>> findReferences(
    String workspace,
    String symbol, {
    int limit = 50,
  }) async {
    final target = symbol.trim();
    if (target.isEmpty) return const [];

    if (QuantumCoreBridge.instance.isAvailable) {
      final grepRes = await QuantumCoreBridge.instance.grepPacked(
        workspace: workspace,
        query: target,
        isRegex: false,
        caseSensitive: true,
        wholeWord: true,
        maxMatches: limit * 2,
      );
      if (grepRes != null && grepRes.ok) {
        final defRe = RegExp(
          r'\b(?:class|struct|interface|trait|enum|mixin|extension|typedef|def|fn|func|fun|function)\s+'
          '${RegExp.escape(target)}\\b|'
          r'^\s*(?:final|const)\s+'
          '${RegExp.escape(target)}\\s*=',
        );
        final defs = <CodeReferenceEntry>[];
        final refs = <CodeReferenceEntry>[];
        for (final g in grepRes.groups) {
          for (final m in g.matches) {
            final trimmed = m.text.trim();
            final isDef = defRe.hasMatch(m.text);
            final entry = CodeReferenceEntry(
              relativePath: g.relativePath,
              line: m.line,
              code: trimmed.length > 140
                  ? '${trimmed.substring(0, 140)}…'
                  : trimmed,
              isDefinition: isDef,
            );
            if (isDef) {
              defs.add(entry);
            } else {
              refs.add(entry);
            }
          }
        }
        return [...defs, ...refs].take(limit).toList();
      }
    }

    final files = await _listSourceFiles(workspace);
    final paths = [for (final f in files) f.path];
    return Isolate.run(() {
      final wordRe = RegExp('\\b${RegExp.escape(target)}\\b');
      final defRe = RegExp(
        r'\b(?:class|struct|interface|trait|enum|mixin|extension|typedef|def|fn|func|fun|function)\s+'
        '${RegExp.escape(target)}\\b|'
        r'^\s*(?:final|const)\s+'
        '${RegExp.escape(target)}\\s*=',
      );
      final defs = <CodeReferenceEntry>[];
      final refs = <CodeReferenceEntry>[];
      for (final filePath in paths) {
        final file = File(filePath);
        String text;
        try {
          if (file.lengthSync() > 512 * 1024) continue;
          text = file.readAsStringSync();
        } catch (_) {
          continue;
        }
        if (!text.contains(target)) continue;
        final rel = p.relative(filePath, from: workspace).replaceAll('\\', '/');
        final lines = text.split('\n');
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (!wordRe.hasMatch(line)) continue;
          final trimmed = line.trim();
          final isDef = defRe.hasMatch(line);
          final entry = CodeReferenceEntry(
            relativePath: rel,
            line: i + 1,
            code: trimmed.length > 140
                ? '${trimmed.substring(0, 140)}…'
                : trimmed,
            isDefinition: isDef,
          );
          if (isDef) {
            defs.add(entry);
          } else {
            refs.add(entry);
          }
          if (defs.length + refs.length >= limit * 2) break;
        }
      }
      return [...defs, ...refs].take(limit).toList();
    });
  }

  /// Pure symbol extractor for a single file's contents (also used by unit tests).
  static List<CodeSymbolEntry> extractSymbolsFromText(
    String relativePath,
    String content,
  ) {
    final out = <CodeSymbolEntry>[];
    final lines = content.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final trimmed = line.trim();
      if (trimmed.isEmpty ||
          trimmed.startsWith('//') ||
          trimmed.startsWith('#') ||
          trimmed.startsWith('/*') ||
          trimmed.startsWith('*') ||
          trimmed.startsWith('import ') ||
          trimmed.startsWith('export ') && !trimmed.contains('class ') && !trimmed.contains('function ')) {
        continue;
      }
      for (final pat in _patterns) {
        final m = pat.regex.firstMatch(line);
        if (m != null) {
          final name = m.group(1) ?? '';
          if (name.isEmpty || _nonSymbolKeywords.contains(name)) break;
          // Skip obvious constructor calls / statements ending with `;` for method regex.
          if (pat.kind == 'method' &&
              trimmed.endsWith(';') &&
              !trimmed.contains('=>') &&
              !line.trimLeft().startsWith('abstract')) {
            break;
          }
          out.add(
            CodeSymbolEntry(
              name: name,
              kind: pat.kind,
              relativePath: relativePath,
              line: i + 1,
              signature: trimmed.length > 110
                  ? '${trimmed.substring(0, 110)}…'
                  : trimmed,
            ),
          );
          break;
        }
      }
    }
    return out;
  }

  Future<List<CodeSymbolEntry>> _symbolsForFile(
    String workspace,
    File file,
  ) async {
    try {
      final stat = await file.stat();
      if (stat.size > 512 * 1024) return const [];
      final stampMs = stat.modified.millisecondsSinceEpoch ^ stat.size;
      final cached = _cache[file.path];
      if (cached != null && cached.stampMs == stampMs) {
        return cached.symbols;
      }
      final content = await file.readAsString();
      final rel = p.relative(file.path, from: workspace).replaceAll('\\', '/');
      final symbols = extractSymbolsFromText(rel, content);
      _cache[file.path] = (stampMs: stampMs, symbols: symbols);
      return symbols;
    } catch (_) {
      return const [];
    }
  }

  Future<List<File>> _listSourceFiles(String workspace) async {
    final root = Directory(workspace);
    if (!await root.exists()) return const [];
    final out = <File>[];
    Future<void> walk(Directory dir, int depth) async {
      if (depth > 10 || out.length >= 1500) return;
      List<FileSystemEntity> entries;
      try {
        entries = await dir.list(followLinks: false).toList();
      } catch (_) {
        return;
      }
      for (final e in entries) {
        final base = p.basename(e.path);
        if (e is Directory) {
          if (_ignoredDirs.contains(base) || base.startsWith('.')) continue;
          await walk(e, depth + 1);
        } else if (e is File) {
          final ext = p.extension(base).toLowerCase();
          if (_sourceExts.contains(ext)) {
            out.add(e);
            if (out.length >= 1500) return;
          }
        }
      }
    }

    await walk(root, 0);
    return out;
  }

  /// Builds a compact, PageRank-weighted architectural map of [workspace]
  /// listing the most central files (by inbound import/symbol fan-in + entry
  /// points) and their primary declarations. Designed to be injected once into
  /// the frozen system prompt so the agent understands project architecture
  /// from Turn 1 without wasting 4-5 exploration calls.
  Future<String> buildRepoMap(
    String workspace, {
    int maxFiles = 26,
    int maxChars = 3400,
    String focus = '',
  }) async {
    if (workspace.trim().isEmpty) return '';
    if (QuantumCoreBridge.instance.isAvailable) {
      final native = await QuantumCoreBridge.instance.repoMap(
        workspace: workspace,
        focus: focus,
        maxFiles: maxFiles,
        maxChars: maxChars,
      );
      if (native != null && native.ok && native.mapText.isNotEmpty) {
        return native.mapText;
      }
    }
    final files = await _listSourceFiles(workspace);
    if (files.isEmpty) return '';

    final relToFile = <String, File>{};
    final relToSymbols = <String, List<CodeSymbolEntry>>{};
    final inboundScore = <String, int>{};

    for (final file in files) {
      final rel = p.relative(file.path, from: workspace).replaceAll('\\', '/');
      relToFile[rel] = file;
      final syms = await _symbolsForFile(workspace, file);
      relToSymbols[rel] = syms;
      var baseScore = 1;
      final lower = rel.toLowerCase();
      if (lower == 'lib/main.dart' ||
          lower == 'lib/app.dart' ||
          lower.endsWith('/main.dart') ||
          lower.contains('router') ||
          lower == 'src/main.ts' ||
          lower == 'src/index.ts' ||
          lower == 'main.py' ||
          lower == 'app.py') {
        baseScore += 18;
      } else if (lower.startsWith('lib/core/') ||
          lower.startsWith('lib/models/') ||
          lower.startsWith('lib/theme/')) {
        baseScore += 4;
      } else if (lower.startsWith('test/') || lower.endsWith('_test.dart')) {
        baseScore -= 2;
      }
      // Reward files exporting primary classes/providers/enums.
      final primaryCount = syms
          .where(
            (s) =>
                s.kind == 'class' ||
                s.kind == 'provider' ||
                s.kind == 'enum' ||
                s.kind == 'mixin',
          )
          .length;
      inboundScore[rel] = baseScore + primaryCount.clamp(0, 6);
    }

    // Lightweight import graph edges (reads header imports only).
    final basenameIndex = <String, List<String>>{};
    for (final rel in relToFile.keys) {
      basenameIndex.putIfAbsent(p.basename(rel), () => []).add(rel);
    }
    final outbound = <String, Set<String>>{
      for (final rel in relToFile.keys) rel: <String>{},
    };
    final importRe = RegExp(
      r'''(?:import|export|part|from)\s+['"]([^'"]+)['"]''',
    );
    for (final entry in relToFile.entries.take(350)) {
      try {
        if (entry.value.lengthSync() > 256 * 1024) continue;
        final text = await entry.value.readAsString();
        final head = text.length > 2600 ? text.substring(0, 2600) : text;
        for (final m in importRe.allMatches(head)) {
          final target = m.group(1) ?? '';
          if (target.isEmpty) continue;
          final targetBase = target.split('/').last;
          final matches = basenameIndex[targetBase];
          if (matches == null) continue;
          for (final cand in matches) {
            if (cand == entry.key) continue;
            if (target.endsWith(cand) ||
                cand.endsWith(target.replaceFirst(RegExp(r'^package:[^/]+/'), '')) ||
                matches.length == 1) {
              outbound[entry.key]!.add(cand);
            }
          }
        }
      } catch (_) {}
    }

    // Personalised ranking: boost files whose path or declarations match the
    // task keywords so the map surfaces what is relevant right now.
    final focusTerms = focus
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9\u0400-\u04ff]+'))
        .where((t) => t.length >= 3)
        .toSet();
    if (focusTerms.isNotEmpty) {
      for (final rel in relToFile.keys) {
        final lowerRel = rel.toLowerCase();
        var boost = 0;
        for (final t in focusTerms) {
          if (lowerRel.contains(t)) boost += 14;
        }
        for (final sym in relToSymbols[rel] ?? const <CodeSymbolEntry>[]) {
          final n = sym.name.toLowerCase();
          for (final t in focusTerms) {
            if (n.contains(t)) boost += 5;
          }
        }
        if (boost > 0) {
          inboundScore[rel] = (inboundScore[rel] ?? 0) + boost.clamp(0, 60);
        }
      }
    }

    // Iterative personalised PageRank across the import dependency graph.
    const damping = 0.85;
    final totalSeed = inboundScore.values.fold<double>(
      0.0,
      (s, v) => s + (v > 0 ? v.toDouble() : 0.5),
    );
    final seed = <String, double>{
      for (final rel in relToFile.keys)
        rel: (inboundScore[rel]! > 0 ? inboundScore[rel]!.toDouble() : 0.5) /
            (totalSeed > 0 ? totalSeed : 1.0),
    };
    var pageRank = Map<String, double>.from(seed);
    for (var iter = 0; iter < 4; iter++) {
      final next = <String, double>{
        for (final rel in relToFile.keys) rel: (1.0 - damping) * seed[rel]!,
      };
      var dangling = 0.0;
      for (final src in relToFile.keys) {
        final edges = outbound[src]!;
        if (edges.isEmpty) {
          dangling += pageRank[src]!;
        } else {
          final share = damping * pageRank[src]! / edges.length;
          for (final dst in edges) {
            next[dst] = next[dst]! + share;
          }
        }
      }
      if (dangling > 0) {
        for (final rel in relToFile.keys) {
          next[rel] = next[rel]! + damping * dangling * seed[rel]!;
        }
      }
      pageRank = next;
    }

    final ranked = relToFile.keys.toList()
      ..sort((a, b) {
        final cmp = (pageRank[b] ?? 0.0).compareTo(pageRank[a] ?? 0.0);
        return cmp != 0 ? cmp : a.compareTo(b);
      });

    final buf = StringBuffer(
      '[WORKSPACE REPO MAP (${files.length} source files — top architecture nodes)]:\n',
    );
    var shown = 0;
    for (final rel in ranked) {
      if (shown >= maxFiles || buf.length >= maxChars) break;
      final syms = relToSymbols[rel] ?? const <CodeSymbolEntry>[];
      final primary = syms
          .where(
            (s) =>
                s.kind == 'class' ||
                s.kind == 'provider' ||
                s.kind == 'enum' ||
                s.kind == 'mixin' ||
                s.kind == 'function',
          )
          .map((s) => s.name)
          .toSet()
          .take(6)
          .toList();
      final symStr = primary.isEmpty ? '' : ': ${primary.join(', ')}';
      final line = '- `$rel`$symStr\n';
      if (buf.length + line.length > maxChars) break;
      buf.write(line);
      shown++;
    }
    return buf.toString().trimRight();
  }

  static bool _subsequenceMatch(String haystack, String needle) {
    var j = 0;
    for (var i = 0; i < haystack.length && j < needle.length; i++) {
      if (haystack.codeUnitAt(i) == needle.codeUnitAt(j)) j++;
    }
    return j == needle.length;
  }
}

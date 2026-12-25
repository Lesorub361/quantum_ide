import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:quantum_agent/quantum_agent.dart'
    show HashedEmbedder, reciprocalRankFusion;
import 'package:quantum_core_ffi/quantum_core_ffi.dart';

/// Pure-Dart engines for QuantumIDE v1.9.0 "2027 Pro Suite":
/// - `parseAndroidUiTreeXml` (`androidUiTree`)
/// - `inspectApkFile` (`apkInspect`)
/// - `syncWebAssetsToAndroid` (`syncWebToAndroid`)
/// - `semanticSearchWorkspace` (`semanticSearch`)
/// - `runSecurityAudit` (`securityAudit`)
/// - `computeSizeReport` (`sizeDiff`)
/// - `parseGitHubRepoFromRemote` (`githubCi`)
class RoxumProSuite {
  const RoxumProSuite._();

  static const _skipDirs = {
    '.git',
    '.dart_tool',
    '.gradle',
    '.idea',
    '.kotlin',
    'node_modules',
    'build',
    'dist',
    'target',
    '__pycache__',
    '.pub-cache',
  };

  static const _textSourceExts = {
    '.dart',
    '.kt',
    '.kts',
    '.java',
    '.js',
    '.mjs',
    '.jsx',
    '.ts',
    '.tsx',
    '.html',
    '.htm',
    '.css',
    '.scss',
    '.rs',
    '.py',
    '.go',
    '.yaml',
    '.yml',
    '.json',
    '.xml',
    '.toml',
    '.md',
    '.sql',
    '.sh',
    '.gradle',
  };

  // ---------------------------------------------------------------------------
  // 1. Android UIAutomator XML parser
  // ---------------------------------------------------------------------------

  static String _xmlAttr(String attrs, String name) {
    final re = RegExp('$name\\s*=\\s*"([^"]*)"', caseSensitive: false);
    return re.firstMatch(attrs)?.group(1)?.trim() ?? '';
  }

  static String parseAndroidUiTreeXml(
    String xml, {
    String? filterText,
    int maxNodes = 60,
  }) {
    final nodeRe = RegExp(r'<node\b([^>]*)/?>', dotAll: true);
    final boundsRe = RegExp(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]');
    final filter = filterText?.trim().toLowerCase() ?? '';

    final rows = <String>[];
    var totalParsed = 0;

    for (final m in nodeRe.allMatches(xml)) {
      totalParsed++;
      final attrs = m.group(1) ?? '';
      final text = _xmlAttr(attrs, 'text');
      final desc = _xmlAttr(attrs, 'content-desc');
      final resIdRaw = _xmlAttr(attrs, 'resource-id');
      final resId = resIdRaw.contains(':id/')
          ? resIdRaw.split(':id/').last
          : resIdRaw;
      final clsRaw = _xmlAttr(attrs, 'class');
      final cls = clsRaw.contains('.') ? clsRaw.split('.').last : clsRaw;
      final clickable = _xmlAttr(attrs, 'clickable') == 'true';
      final enabled = _xmlAttr(attrs, 'enabled') != 'false';
      final focused = _xmlAttr(attrs, 'focused') == 'true';
      final boundsStr = _xmlAttr(attrs, 'bounds');

      if (text.isEmpty && desc.isEmpty && resId.isEmpty && !clickable) {
        continue;
      }

      if (filter.isNotEmpty) {
        final hay = '$text $desc $resId $cls'.toLowerCase();
        if (!hay.contains(filter)) continue;
      }

      final bm = boundsRe.firstMatch(boundsStr);
      String coord = '';
      if (bm != null) {
        final x1 = int.parse(bm.group(1)!);
        final y1 = int.parse(bm.group(2)!);
        final x2 = int.parse(bm.group(3)!);
        final y2 = int.parse(bm.group(4)!);
        final cx = (x1 + x2) ~/ 2;
        final cy = (y1 + y2) ~/ 2;
        coord = '(cx=$cx, cy=$cy)';
      }

      final flags = <String>[
        if (clickable) 'clickable',
        if (!enabled) 'disabled',
        if (focused) 'focused',
      ];
      final parts = <String>[
        '[${rows.length + 1}]',
        if (coord.isNotEmpty) coord,
        if (flags.isNotEmpty) '[${flags.join(',')}]',
        if (text.isNotEmpty) 'text="${text.replaceAll('"', "'")}"',
        if (desc.isNotEmpty) 'desc="${desc.replaceAll('"', "'")}"',
        if (resId.isNotEmpty) 'id="$resId"',
        if (cls.isNotEmpty) 'class="$cls"',
        if (boundsStr.isNotEmpty) 'bounds=$boundsStr',
      ];
      rows.add(parts.join(' '));
      if (rows.length >= maxNodes) break;
    }

    if (rows.isEmpty) {
      return 'Android UI tree parsed ($totalParsed raw nodes): no matching interactive/labeled nodes'
          '${filter.isNotEmpty ? ' for filter "$filterText"' : ''}.';
    }
    return 'Android UI Tree (${rows.length} of $totalParsed nodes${filter.isNotEmpty ? ', filter="$filterText"' : ''}) — tap centers ready for deviceTap(x, y):\n'
        '${rows.join('\n')}';
  }

  // ---------------------------------------------------------------------------
  // 2. APK Inspector
  // ---------------------------------------------------------------------------

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  static Future<String> inspectApkFile(
    String apkPath, {
    String? aapt2Badging,
  }) async {
    final file = File(apkPath);
    if (!await file.exists()) {
      return 'Error: APK file not found: $apkPath';
    }
    final listed = await QuantumCoreBridge.instance.zipList(apkPath);
    if (listed == null || !listed.ok) {
      return 'Error: could not decode APK archive "$apkPath": ${listed?.error ?? "native archive engine unavailable"}';
    }

    final fileLength = listed.archiveBytes > 0
        ? listed.archiveBytes
        : await file.length();
    var uncompressedTotal = 0;
    final abis = <String>{};
    var dexCount = 0;
    var dexBytes = 0;
    var hasManifest = false;
    var hasResources = false;
    var wwwCount = 0;
    var certCount = 0;
    var hasDebugCert = false;
    var fileCount = 0;
    List<int>? manifestBytes;
    final certEntryNames = <String>[];
    final largeEntries = <({String name, int size})>[];

    for (final entry in listed.entries) {
      if (entry.isDir) continue;
      fileCount++;
      final size = entry.size;
      uncompressedTotal += size;
      final name = entry.name;
      largeEntries.add((name: name, size: size));

      if (name == 'AndroidManifest.xml') {
        hasManifest = true;
      }
      if (name == 'resources.arsc') hasResources = true;
      if (name.startsWith('assets/www/')) wwwCount++;
      if (name.startsWith('lib/')) {
        final segs = name.split('/');
        if (segs.length >= 3 && segs[1].isNotEmpty) abis.add(segs[1]);
      }
      if (RegExp(r'^classes\d*\.dex$').hasMatch(name)) {
        dexCount++;
        dexBytes += size;
      }
      final upper = name.toUpperCase();
      if (upper.startsWith('META-INF/') &&
          (upper.endsWith('.RSA') ||
              upper.endsWith('.DSA') ||
              upper.endsWith('.EC'))) {
        certCount++;
        certEntryNames.add(name);
      }
    }

    if (hasManifest) {
      final res = await QuantumCoreBridge.instance.zipReadEntry(
        zipPath: apkPath,
        entryName: 'AndroidManifest.xml',
      );
      if (res != null && res.ok && res.base64.isNotEmpty) {
        try {
          manifestBytes = base64Decode(res.base64);
        } catch (_) {}
      }
    }
    for (final certName in certEntryNames) {
      final res = await QuantumCoreBridge.instance.zipReadEntry(
        zipPath: apkPath,
        entryName: certName,
        maxBytes: 256 * 1024,
      );
      if (res != null && res.ok && res.base64.isNotEmpty) {
        try {
          final ascii = latin1.decode(base64Decode(res.base64), allowInvalid: true);
          if (ascii.contains('Android Debug')) {
            hasDebugCert = true;
            break;
          }
        } catch (_) {}
      }
    }

    largeEntries.sort((a, b) => b.size.compareTo(a.size));

    final signatureStatus = certCount == 0
        ? 'UNSIGNED (cannot install on Android without signing)'
        : (hasDebugCert
              ? 'DEBUG-SIGNED (Android Debug keystore — NOT publishable to RuStore/Google Play!)'
              : 'RELEASE/CUSTOM SIGNED ($certCount cert entry)');

    final buf = StringBuffer()
      ..writeln('=== APK Inspect: ${p.basename(apkPath)} ===')
      ..writeln('Path: $apkPath')
      ..writeln(
        'Size: ${formatBytes(fileLength)} compressed / ${formatBytes(uncompressedTotal)} uncompressed ($fileCount files)',
      )
      ..writeln(
        'ABIs: ${abis.isEmpty ? '(none — pure Java/Kotlin/assets)' : (abis.toList()..sort()).join(', ')}',
      )
      ..writeln('DEX: $dexCount file(s), ${formatBytes(dexBytes)}')
      ..writeln(
        'Manifest/Resources: AndroidManifest.xml=${hasManifest ? 'OK' : 'MISSING'}, resources.arsc=${hasResources ? 'OK' : 'MISSING'}',
      )
      ..writeln('Signing: $signatureStatus');
    if (wwwCount > 0) {
      buf.writeln('WebView assets/www/: $wwwCount file(s)');
    }

    if (manifestBytes != null &&
        manifestBytes.isNotEmpty &&
        QuantumCoreBridge.instance.isAvailable) {
      final axml = QuantumCoreBridge.instance.parseAxmlSync(
        Uint8List.fromList(manifestBytes),
      );
      if (axml != null && axml.ok) {
        buf.writeln('\n--- Native AXML AndroidManifest ---');
        if (axml.packageName.isNotEmpty) {
          buf.writeln(
            'Package: ${axml.packageName} '
            '(versionCode=${axml.versionCode ?? '?'}, versionName=${axml.versionName.isEmpty ? '?' : axml.versionName})',
          );
        }
        buf.writeln(
          'SDK: minSdk=${axml.minSdk ?? '?'}, targetSdk=${axml.targetSdk ?? '?'}',
        );
        if (axml.label.isNotEmpty) buf.writeln('Label: ${axml.label}');
        buf.writeln(
          'Flags: debuggable=${axml.debuggable ?? false}, '
          'usesCleartextTraffic=${axml.usesCleartextTraffic ?? false}, '
          'allowBackup=${axml.allowBackup ?? true}',
        );
        if (axml.permissions.isNotEmpty) {
          buf.writeln(
            'Permissions (${axml.permissions.length}): ${axml.permissions.take(12).join(', ')}',
          );
        }
        if (axml.exportedComponents.isNotEmpty) {
          buf.writeln(
            'Exported components (${axml.exportedComponents.length}): ${axml.exportedComponents.take(8).join(', ')}',
          );
        }
      }
    }

    if (aapt2Badging != null && aapt2Badging.trim().isNotEmpty) {
      final interesting = aapt2Badging
          .split('\n')
          .where(
            (l) =>
                l.startsWith('package:') ||
                l.startsWith('sdkVersion:') ||
                l.startsWith('targetSdkVersion:') ||
                l.startsWith('application-label:') ||
                l.startsWith('uses-permission:'),
          )
          .take(16)
          .join('\n');
      if (interesting.isNotEmpty) {
        buf.writeln('\n--- aapt2 badging ---\n$interesting');
      }
    }

    buf.writeln('\n--- Largest entries inside APK (top 12) ---');
    for (final e in largeEntries.take(12)) {
      buf.writeln('- ${formatBytes(e.size).padLeft(9)}  ${e.name}');
    }
    return buf.toString().trimRight();
  }

  // ---------------------------------------------------------------------------
  // 3. Sync Web Assets -> Android WebView assets/www
  // ---------------------------------------------------------------------------

  static Future<({bool ok, String report, int copied, int unchanged})>
  syncWebAssetsToAndroid(
    String workspaceRoot, {
    String? targetWwwRel,
    bool dryRun = false,
  }) async {
    String? resolvedTargetRel = targetWwwRel?.trim().isNotEmpty == true
        ? targetWwwRel!.trim()
        : null;
    if (resolvedTargetRel == null) {
      if (await Directory(p.join(workspaceRoot, '.quantum_android_apk')).exists()) {
        resolvedTargetRel = '.quantum_android_apk/app/src/main/assets/www';
      } else if (await Directory(p.join(workspaceRoot, 'android')).exists()) {
        resolvedTargetRel = 'android/app/src/main/assets/www';
      }
    }
    if (resolvedTargetRel == null) {
      return (
        ok: false,
        report:
            'No Android wrapper directory found (.quantum_android_apk or android). Pass targetDir explicitly if needed.',
        copied: 0,
        unchanged: 0,
      );
    }

    final targetRoot = p.join(workspaceRoot, resolvedTargetRel);
    const rootWebExts = {
      '.html',
      '.htm',
      '.css',
      '.js',
      '.mjs',
      '.json',
      '.svg',
      '.ico',
      '.webmanifest',
      '.txt',
    };
    const webAssetDirs = {
      'images',
      'img',
      'assets',
      'fonts',
      'media',
      'css',
      'js',
      'icons',
    };

    final sources = <String>[];
    final rootDir = Directory(workspaceRoot);
    await for (final entity in rootDir.list(followLinks: false)) {
      final name = p.basename(entity.path);
      if (name.startsWith('.')) continue;
      if (entity is File) {
        final ext = p.extension(name).toLowerCase();
        if (rootWebExts.contains(ext) &&
            name != 'package-lock.json' &&
            name != 'tsconfig.json') {
          sources.add(entity.path);
        }
      } else if (entity is Directory && webAssetDirs.contains(name.toLowerCase())) {
        await for (final sub in entity.list(recursive: true, followLinks: false)) {
          if (sub is File && !p.basename(sub.path).startsWith('.')) {
            sources.add(sub.path);
          }
        }
      }
    }
    sources.sort();

    if (sources.isEmpty) {
      return (
        ok: false,
        report: 'No web files or asset directories found in workspace root.',
        copied: 0,
        unchanged: 0,
      );
    }

    var copied = 0;
    var unchanged = 0;
    final changedList = <String>[];

    for (final srcPath in sources) {
      final rel = p.relative(srcPath, from: workspaceRoot).replaceAll('\\', '/');
      final dstPath = p.join(targetRoot, rel);
      final srcBytes = await File(srcPath).readAsBytes();
      final dstFile = File(dstPath);
      var matches = false;
      if (await dstFile.exists()) {
        final dstBytes = await dstFile.readAsBytes();
        if (dstBytes.length == srcBytes.length) {
          matches = true;
          for (var i = 0; i < srcBytes.length; i++) {
            if (dstBytes[i] != srcBytes[i]) {
              matches = false;
              break;
            }
          }
        }
      }
      if (matches) {
        unchanged++;
      } else {
        copied++;
        changedList.add(rel);
        if (!dryRun) {
          await dstFile.parent.create(recursive: true);
          await dstFile.writeAsBytes(srcBytes, flush: true);
        }
      }
    }

    final buf = StringBuffer()
      ..writeln(
        'syncWebToAndroid (${dryRun ? 'DRY-RUN' : 'SYNCED'}) -> $resolvedTargetRel',
      )
      ..writeln('Updated/copied: $copied file(s), unchanged: $unchanged file(s).');
    if (changedList.isNotEmpty) {
      buf.writeln('Changed files:');
      for (final item in changedList.take(30)) {
        buf.writeln('- $item');
      }
      if (changedList.length > 30) {
        buf.writeln('... and ${changedList.length - 30} more.');
      }
    }
    return (
      ok: true,
      report: buf.toString().trimRight(),
      copied: copied,
      unchanged: unchanged,
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Semantic Code Search (Offline BM25 + Camel/Snake + RU<->EN Synonyms)
  // ---------------------------------------------------------------------------

  static const _synonymGroups = <List<String>>[
    ['auth', 'login', 'token', 'jwt', 'oauth', 'session', 'авторизац', 'токен', 'логин', 'вход', 'сесс'],
    ['pay', 'billing', 'price', 'tarif', 'pro', 'subscription', 'оплат', 'тариф', 'подписк', 'монет'],
    ['cache', 'store', 'prefs', 'storage', 'кэш', 'хранилищ', 'сохран'],
    ['preview', 'screenshot', 'webview', 'render', 'превью', 'скриншот', 'рендер', 'экран'],
    ['error', 'exception', 'fail', 'crash', 'bug', 'ошибк', 'исключен', 'краш', 'баг'],
    ['memory', 'soul', 'remember', 'памят', 'запомн'],
    ['notify', 'notification', 'push', 'alert', 'уведомлен', 'пуш'],
    ['db', 'database', 'sqlite', 'sql', 'query', 'баз', 'таблиц', 'запрос'],
    ['button', 'tap', 'click', 'action', 'кнопк', 'клик', 'нажат'],
    ['theme', 'color', 'dark', 'style', 'css', 'тем', 'цвет', 'стил'],
    ['route', 'router', 'nav', 'navigation', 'link', 'intent', 'маршрут', 'навигац', 'ссылк'],
    ['build', 'gradle', 'apk', 'compile', 'bundle', 'сборк', 'компил'],
    ['network', 'http', 'dio', 'dns', 'doh', 'localhost', 'сет', 'запрос'],
    ['search', 'grep', 'find', 'index', 'поиск', 'индекс'],
    ['file', 'explorer', 'drawer', 'tree', 'файл', 'проводник', 'дерев'],
    ['chat', 'agent', 'roxum', 'prompt', 'чат', 'агент', 'промпт'],
    ['tool', 'plugin', 'mcp', 'инструмент', 'плагин'],
    ['test', 'verify', 'analyze', 'check', 'тест', 'проверк', 'анализ'],
    ['git', 'commit', 'branch', 'diff', 'коммит', 'ветк'],
    ['icon', 'logo', 'favicon', 'image', 'decor', 'иконк', 'логотип', 'картинк', 'декор'],
    ['lightbox', 'modal', 'dialog', 'popup', 'лайтбокс', 'модал', 'диалог'],
    ['config', 'settings', 'manifest', 'конфиг', 'настройк', 'манифест'],
    ['counter', 'animate', 'scroll', 'счетчик', 'счётчик', 'анимац', 'скролл'],
  ];

  static final _tokenSplitRe = RegExp(
    r'[A-Z]?[a-z]+|[A-Z]+(?![a-z])|[0-9]+|[а-яА-ЯёЁ]+',
  );

  static List<String> _tokenizeCode(String text) {
    final out = <String>[];
    for (final m in _tokenSplitRe.allMatches(text)) {
      final t = m.group(0)!.toLowerCase().replaceAll('ё', 'е');
      if (t.length >= 2) out.add(t);
    }
    return out;
  }

  static Set<String> _expandQueryTerms(String query) {
    final base = _tokenizeCode(query);
    final expanded = <String>{...base};
    for (final tok in base) {
      for (final group in _synonymGroups) {
        final matched = group.any(
          (g) => tok == g || tok.startsWith(g) || g.startsWith(tok),
        );
        if (matched) {
          expanded.addAll(group);
        }
      }
    }
    return expanded;
  }

  static bool _isDeclLine(String line) => RegExp(
    r'^\s*(?:export\s+|async\s+|public\s+|private\s+|static\s+|override\s+)*'
    r'(?:class|enum|struct|impl|interface|fn|fun|def|function|const|final|Future|Widget|void|type)\b',
  ).hasMatch(line);

  static Future<String> semanticSearchWorkspace(
    String workspaceRoot,
    String query, {
    int maxResults = 10,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return 'Error: semanticSearch requires a non-empty query.';
    }

    if (QuantumCoreBridge.instance.isAvailable) {
      final native = await QuantumCoreBridge.instance.semanticSearch(
        workspace: workspaceRoot,
        query: trimmed,
        maxResults: maxResults,
      );
      if (native != null && native.ok) {
        if (native.hits.isEmpty) {
          return 'semanticSearch: no semantic matches found for "$query".';
        }
        final buf = StringBuffer(
          'Semantic search results for "$query" (${native.hits.length} matches across ${native.filesIndexed} files, '
          'Rust hybrid BM25 + embeddings, cache hits: ${native.cacheHits}):\n\n',
        );
        for (var i = 0; i < native.hits.length; i++) {
          final hit = native.hits[i];
          buf.writeln(
            '${i + 1}. ${hit.relPath}:${hit.bestLine} (score ${hit.score.toStringAsFixed(2)})',
          );
          buf.writeln(hit.snippet);
        }
        return buf.toString().trimRight();
      }
    }

    final terms = _expandQueryTerms(trimmed);
    if (terms.isEmpty) {
      return 'No searchable terms extracted from "$query".';
    }

    final embedder = HashedEmbedder();
    final files = <({
      String rel,
      List<String> lines,
      List<String> tokens,
      Set<String> unique,
      Float32List vec,
    })>[];
    Future<void> walk(Directory dir) async {
      if (files.length >= 500) return;
      List<FileSystemEntity> entities;
      try {
        entities = await dir.list(followLinks: false).toList();
      } catch (_) {
        return;
      }
      entities.sort((a, b) => a.path.compareTo(b.path));
      for (final e in entities) {
        if (files.length >= 500) break;
        final name = p.basename(e.path);
        if (e is Directory) {
          if (_skipDirs.contains(name) || name == '.quantum') continue;
          await walk(e);
        } else if (e is File) {
          final ext = p.extension(name).toLowerCase();
          if (!_textSourceExts.contains(ext)) continue;
          try {
            final stat = await e.stat();
            if (stat.size == 0 || stat.size > 256 * 1024) continue;
            final text = await e.readAsString();
            final lines = text.split('\n');
            final rel = p.relative(e.path, from: workspaceRoot).replaceAll('\\', '/');
            final tokens = _tokenizeCode('$rel\n$text');
            if (tokens.isEmpty) continue;
            files.add((
              rel: rel,
              lines: lines,
              tokens: tokens,
              unique: tokens.toSet(),
              vec: embedder.embed(
                '$rel\n${text.length > 12000 ? text.substring(0, 12000) : text}',
              ),
            ));
          } catch (_) {}
        }
      }
    }

    await walk(Directory(workspaceRoot));
    if (files.isEmpty) {
      return 'No indexed source files found in workspace.';
    }

    final nDocs = files.length;
    final avgDl =
        files.fold<int>(0, (s, f) => s + f.tokens.length) / math.max(1, nDocs);

    bool tokenMatchesTerm(String token, String term) =>
        token == term || (term.length >= 4 && token.startsWith(term));

    final df = <String, int>{};
    for (final term in terms) {
      var count = 0;
      for (final f in files) {
        if (f.unique.any((t) => tokenMatchesTerm(t, term))) count++;
      }
      if (count > 0) df[term] = count;
    }

    const k1 = 1.2;
    const b = 0.75;
    final scored = <({String rel, double score, int bestLine, String snippet})>[];

    for (final f in files) {
      var docScore = 0.0;
      final pathTokens = _tokenizeCode(f.rel);
      for (final entry in df.entries) {
        final term = entry.key;
        final docFreq = entry.value;
        final idf = math.log(1.0 + (nDocs - docFreq + 0.5) / (docFreq + 0.5));
        var tf = 0;
        for (final tok in f.tokens) {
          if (tokenMatchesTerm(tok, term)) tf++;
        }
        if (tf == 0) continue;
        final denom = tf + k1 * (1.0 - b + b * (f.tokens.length / avgDl));
        var termScore = idf * ((tf * (k1 + 1.0)) / denom);
        if (pathTokens.any((pt) => tokenMatchesTerm(pt, term))) {
          termScore *= 1.8;
        }
        docScore += termScore;
      }
      if (docScore <= 0) continue;

      // Locate best matching snippet inside the file.
      var bestLineIdx = 0;
      var bestLineScore = -1.0;
      for (var i = 0; i < f.lines.length; i++) {
        final lineTokens = _tokenizeCode(f.lines[i]);
        if (lineTokens.isEmpty) continue;
        var ls = 0.0;
        for (final term in df.keys) {
          if (lineTokens.any((lt) => tokenMatchesTerm(lt, term))) {
            ls += 1.0;
          }
        }
        if (ls > 0 && _isDeclLine(f.lines[i])) ls += 0.6;
        if (ls > bestLineScore) {
          bestLineScore = ls;
          bestLineIdx = i;
        }
      }

      final start = math.max(0, bestLineIdx - 1);
      final end = math.min(f.lines.length - 1, bestLineIdx + 1);
      final snippetLines = <String>[
        for (var i = start; i <= end; i++)
          '  ${i + 1}: ${f.lines[i].trimRight().length > 140 ? '${f.lines[i].trimRight().substring(0, 140)}…' : f.lines[i].trimRight()}',
      ];
      scored.add((
        rel: f.rel,
        score: docScore,
        bestLine: bestLineIdx + 1,
        snippet: snippetLines.join('\n'),
      ));
    }

    scored.sort((a, b) => b.score.compareTo(a.score));

    // Hybrid ranking: fuse the lexical BM25 order with an offline embedding
    // (hashed sub-word + n-gram) cosine order via reciprocal-rank fusion.
    final qVec = embedder.embed(trimmed);
    final cosByRel = <String, double>{
      for (final f in files) f.rel: HashedEmbedder.cosine(qVec, f.vec),
    };
    final semRanked = cosByRel.entries.where((e) => e.value >= 0.18).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final fused = reciprocalRankFusion([
      [for (final s in scored.take(40)) s.rel],
      [for (final e in semRanked.take(40)) e.key],
    ]);
    if (fused.isEmpty) {
      return 'semanticSearch: no semantic matches found for "$query".';
    }
    final scoredByRel = {for (final s in scored) s.rel: s};
    final top = <({String rel, double score, int bestLine, String snippet})>[];
    for (final e in fused.take(maxResults.clamp(1, 20))) {
      final existing = scoredByRel[e.key];
      if (existing != null) {
        top.add(existing);
        continue;
      }
      // Semantic-only hit (no lexical overlap): pick the closest line.
      final f = files.firstWhere((x) => x.rel == e.key);
      var bestIdx = 0;
      var bestCos = -2.0;
      for (var i = 0; i < f.lines.length; i++) {
        final line = f.lines[i].trim();
        if (line.length < 8) continue;
        final c = HashedEmbedder.cosine(qVec, embedder.embed(line));
        if (c > bestCos) {
          bestCos = c;
          bestIdx = i;
        }
      }
      final start = math.max(0, bestIdx - 1);
      final end = math.min(f.lines.length - 1, bestIdx + 1);
      top.add((
        rel: f.rel,
        score: cosByRel[f.rel] ?? 0.0,
        bestLine: bestIdx + 1,
        snippet: [
          for (var i = start; i <= end; i++)
            '  ${i + 1}: ${f.lines[i].trimRight().length > 140 ? '${f.lines[i].trimRight().substring(0, 140)}…' : f.lines[i].trimRight()}',
        ].join('\n'),
      ));
    }

    final buf = StringBuffer(
      'Semantic search results for "$query" (${top.length} matches across $nDocs files, hybrid BM25 + offline embeddings):\n\n',
    );
    for (var i = 0; i < top.length; i++) {
      final hit = top[i];
      buf.writeln(
        '${i + 1}. ${hit.rel}:${hit.bestLine} (score ${hit.score.toStringAsFixed(2)})',
      );
      buf.writeln(hit.snippet);
    }
    return buf.toString().trimRight();
  }

  // ---------------------------------------------------------------------------
  // 5. DevSecOps Security Audit
  // ---------------------------------------------------------------------------

  static String _maskSecret(String raw) {
    final clean = raw.trim();
    if (clean.length <= 8) return '****';
    return '${clean.substring(0, 4)}****${clean.substring(clean.length - 3)}';
  }

  static Future<({int critical, int high, int medium, String report})>
  runSecurityAudit(String workspaceRoot) async {
    if (QuantumCoreBridge.instance.isAvailable) {
      final native = await QuantumCoreBridge.instance.securityAudit(
        workspaceRoot,
      );
      if (native != null && native.ok) {
        final buf = StringBuffer()
          ..writeln('=== DevSecOps Security Audit (Rust Core) ===')
          ..writeln(
            'Scanned files: ${native.scannedFiles} | CRITICAL: ${native.critical} | HIGH: ${native.high} | MEDIUM: ${native.medium}',
          );
        if (native.findings.isEmpty) {
          buf.writeln(
            'No leaked secrets, insecure manifest flags, debug release signing, or dangerous sinks found.',
          );
        } else {
          buf.writeln();
          for (final f in native.findings.take(40)) {
            buf.writeln('[${f.severity}] ${f.detail}');
          }
          if (native.findings.length > 40) {
            buf.writeln(
              '… and ${native.findings.length - 40} more finding(s).',
            );
          }
        }
        return (
          critical: native.critical,
          high: native.high,
          medium: native.medium,
          report: buf.toString().trimRight(),
        );
      }
    }

    final findings = <({String severity, String detail})>[];
    var critical = 0;
    var high = 0;
    var medium = 0;
    var scannedFiles = 0;

    final secretRules = <({String label, RegExp re})>[
      (label: 'GitHub PAT', re: RegExp(r'\bghp_[A-Za-z0-9]{20,}\b')),
      (label: 'GitHub fine-grained PAT', re: RegExp(r'\bgithub_pat_[A-Za-z0-9_]{20,}\b')),
      (label: 'API Secret Key (sk-*)', re: RegExp(r'\bsk-(?:proj-|or-v1-)?[A-Za-z0-9_-]{20,}\b')),
      (label: 'Google API Key', re: RegExp(r'\bAIza[0-9A-Za-z_-]{30,}\b')),
      (label: 'AWS Access Key', re: RegExp(r'\bAKIA[0-9A-Z]{16}\b')),
      (
        label: 'Private Key Block',
        re: RegExp(r'-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----'),
      ),
    ];

    Future<void> walk(Directory dir) async {
      if (scannedFiles >= 450) return;
      List<FileSystemEntity> entities;
      try {
        entities = await dir.list(followLinks: false).toList();
      } catch (_) {
        return;
      }
      entities.sort((a, b) => a.path.compareTo(b.path));
      for (final e in entities) {
        if (scannedFiles >= 450) break;
        final name = p.basename(e.path);
        if (e is Directory) {
          if (_skipDirs.contains(name) || name == '.quantum') continue;
          await walk(e);
        } else if (e is File) {
          final ext = p.extension(name).toLowerCase();
          if (!_textSourceExts.contains(ext) &&
              name != '.env' &&
              !name.startsWith('.env.')) {
            continue;
          }
          try {
            final stat = await e.stat();
            if (stat.size == 0 || stat.size > 256 * 1024) continue;
            scannedFiles++;
            final text = await e.readAsString();
            final rel = p.relative(e.path, from: workspaceRoot).replaceAll('\\', '/');
            final lines = text.split('\n');
            final isTestFixture =
                rel.startsWith('test/') || rel.contains('/test/');

            for (var i = 0; i < lines.length; i++) {
              final line = lines[i];
              if (!isTestFixture) {
                for (final sr in secretRules) {
                  final m = sr.re.firstMatch(line);
                  if (m != null) {
                    critical++;
                    findings.add((
                      severity: 'CRITICAL',
                      detail: '$rel:${i + 1}: Hardcoded ${sr.label} (${_maskSecret(m.group(0)!)})',
                    ));
                  }
                }
              }

              if (name == 'AndroidManifest.xml') {
                if (line.contains('android:debuggable="true"')) {
                  high++;
                  findings.add((
                    severity: 'HIGH',
                    detail: '$rel:${i + 1}: android:debuggable="true" in manifest',
                  ));
                }
                if (line.contains('android:usesCleartextTraffic="true"')) {
                  medium++;
                  findings.add((
                    severity: 'MEDIUM',
                    detail: '$rel:${i + 1}: android:usesCleartextTraffic="true" allows unencrypted HTTP',
                  ));
                }
              }

              if (ext == '.kt' || ext == '.java') {
                if (line.contains('setAllowUniversalAccessFromFileURLs(true)')) {
                  high++;
                  findings.add((
                    severity: 'HIGH',
                    detail: '$rel:${i + 1}: WebView setAllowUniversalAccessFromFileURLs(true)',
                  ));
                }
                if (line.contains('handler?.proceed()') ||
                    line.contains('handler.proceed()')) {
                  high++;
                  findings.add((
                    severity: 'HIGH',
                    detail: '$rel:${i + 1}: SSL error handler.proceed() bypasses TLS verification',
                  ));
                }
              }

              if (ext == '.js' || ext == '.ts' || ext == '.jsx' || ext == '.tsx') {
                if (RegExp(r'\beval\s*\(|document\.write\s*\(').hasMatch(line)) {
                  high++;
                  findings.add((
                    severity: 'HIGH',
                    detail: '$rel:${i + 1}: Dangerous JS sink (eval / document.write)',
                  ));
                }
                if (RegExp(r'\.innerHTML\s*=(?!\s*["\x27]\s*["\x27])').hasMatch(line)) {
                  medium++;
                  findings.add((
                    severity: 'MEDIUM',
                    detail: '$rel:${i + 1}: Dynamic .innerHTML assignment (verify sanitization / prefer textContent)',
                  ));
                }
              }
            }

            if (name == 'build.gradle' || name == 'build.gradle.kts') {
              if (RegExp(
                r'release\s*\{[\s\S]{0,250}signingConfigs\.getByName\(\s*"debug"\s*\)',
              ).hasMatch(text)) {
                high++;
                findings.add((
                  severity: 'HIGH',
                  detail: '$rel: release buildType uses debug signingConfig (not publishable to stores)',
                ));
              }
            }
          } catch (_) {}
        }
      }
    }

    await walk(Directory(workspaceRoot));

    final buf = StringBuffer()
      ..writeln(
        'Security Audit ($scannedFiles files): $critical CRITICAL, $high HIGH, $medium MEDIUM',
      );
    if (findings.isEmpty) {
      buf.writeln('No obvious security risks or leaked secrets found.');
    } else {
      for (final f in findings.take(40)) {
        buf.writeln('- [${f.severity}] ${f.detail}');
      }
      if (findings.length > 40) {
        buf.writeln('... and ${findings.length - 40} more finding(s).');
      }
    }
    return (
      critical: critical,
      high: high,
      medium: medium,
      report: buf.toString().trimRight(),
    );
  }

  // ---------------------------------------------------------------------------
  // 6. Workspace / Bundle / APK Size & Dead Asset Profiler + Baseline Diff
  // ---------------------------------------------------------------------------

  static Future<String> computeSizeReport(
    String workspaceRoot, {
    bool saveBaseline = false,
    bool compareBaseline = true,
  }) async {
    var totalBytes = 0;
    var apkBytes = 0;
    var previewBytes = 0;
    var imageBytes = 0;
    var webCodeBytes = 0;
    var appCodeBytes = 0;
    final largest = <({String rel, int bytes})>[];
    final imageFiles = <({String rel, String name, int bytes})>[];
    final refSearchCorpus = StringBuffer();

    Future<void> walk(Directory dir) async {
      List<FileSystemEntity> entities;
      try {
        entities = await dir.list(followLinks: false).toList();
      } catch (_) {
        return;
      }
      for (final e in entities) {
        final name = p.basename(e.path);
        if (e is Directory) {
          if (_skipDirs.contains(name)) continue;
          await walk(e);
        } else if (e is File) {
          try {
            final stat = await e.stat();
            final size = stat.size;
            final rel = p.relative(e.path, from: workspaceRoot).replaceAll('\\', '/');
            final ext = p.extension(name).toLowerCase();

            if (!rel.startsWith('.quantum/checkpoints')) {
              totalBytes += size;
              largest.add((rel: rel, bytes: size));
            }
            if (ext == '.apk' || ext == '.aab') apkBytes += size;
            if (rel.startsWith('.quantum/previews/')) previewBytes += size;
            if (const {'.png', '.jpg', '.jpeg', '.webp', '.gif', '.svg'}.contains(ext)) {
              if (!rel.startsWith('.quantum/') &&
                  !rel.contains('/assets/www/') &&
                  !rel.contains('/res/')) {
                imageBytes += size;
                imageFiles.add((rel: rel, name: name, bytes: size));
              }
            }
            if (const {'.html', '.htm', '.css', '.js', '.mjs'}.contains(ext) &&
                !rel.contains('/assets/www/')) {
              webCodeBytes += size;
            }
            if (const {'.dart', '.kt', '.java', '.rs', '.py', '.go'}.contains(ext)) {
              appCodeBytes += size;
            }
            if (const {'.html', '.htm', '.css', '.js', '.dart', '.kt', '.xml', '.json'}
                    .contains(ext) &&
                !rel.startsWith('.quantum/') &&
                size <= 256 * 1024) {
              refSearchCorpus.writeln(await e.readAsString());
            }
          } catch (_) {}
        }
      }
    }

    await walk(Directory(workspaceRoot));
    largest.sort((a, b) => b.bytes.compareTo(a.bytes));

    final corpusStr = refSearchCorpus.toString();
    final deadImages = <({String rel, int bytes})>[];
    for (final img in imageFiles) {
      if (!corpusStr.contains(img.name)) {
        deadImages.add((rel: img.rel, bytes: img.bytes));
      }
    }
    final deadImageTotal = deadImages.fold<int>(0, (s, d) => s + d.bytes);

    final baselineFile = File(p.join(workspaceRoot, '.quantum', 'size_baseline.json'));
    String diffNote = '';
    if (compareBaseline && !saveBaseline && await baselineFile.exists()) {
      try {
        final prev = jsonDecode(await baselineFile.readAsString());
        if (prev is Map) {
          final prevTotal = (prev['totalBytes'] as num?)?.toInt() ?? totalBytes;
          final prevApk = (prev['apkBytes'] as num?)?.toInt() ?? apkBytes;
          String fmtDelta(int d) =>
              d == 0 ? '0 B' : '${d > 0 ? '+' : '-'}${formatBytes(d.abs())}';
          diffNote =
              '\nDelta vs baseline: total ${fmtDelta(totalBytes - prevTotal)}, APKs ${fmtDelta(apkBytes - prevApk)}';
        }
      } catch (_) {}
    }

    if (saveBaseline) {
      await baselineFile.parent.create(recursive: true);
      await baselineFile.writeAsString(
        jsonEncode({
          'totalBytes': totalBytes,
          'apkBytes': apkBytes,
          'previewBytes': previewBytes,
          'imageBytes': imageBytes,
          'webCodeBytes': webCodeBytes,
          'appCodeBytes': appCodeBytes,
          'savedAt': DateTime.now().toIso8601String(),
        }),
      );
      diffNote = '\nSaved new size baseline to .quantum/size_baseline.json.';
    }

    final buf = StringBuffer()
      ..writeln('=== Workspace Size Breakdown ===')
      ..writeln('Total (excl. build/node_modules/.git/checkpoints): ${formatBytes(totalBytes)}')
      ..writeln(
        'Categories: APKs=${formatBytes(apkBytes)} | Images=${formatBytes(imageBytes)} | Web(HTML/CSS/JS)=${formatBytes(webCodeBytes)} | AppCode=${formatBytes(appCodeBytes)} | .quantum/previews=${formatBytes(previewBytes)}',
      );
    if (diffNote.isNotEmpty) buf.writeln(diffNote.trimLeft());

    if (deadImages.isNotEmpty) {
      buf.writeln(
        '\nPotentially unreferenced images (${deadImages.length} file(s), ${formatBytes(deadImageTotal)}):',
      );
      for (final d in deadImages.take(10)) {
        buf.writeln('- ${formatBytes(d.bytes).padLeft(9)}  ${d.rel}');
      }
    }

    buf.writeln('\nLargest workspace files (top 10):');
    for (final f in largest.take(10)) {
      buf.writeln('- ${formatBytes(f.bytes).padLeft(9)}  ${f.rel}');
    }
    return buf.toString().trimRight();
  }

  // ---------------------------------------------------------------------------
  // 7. GitHub remote parser
  // ---------------------------------------------------------------------------

  static ({String owner, String repo})? parseGitHubRepoFromRemote(
    String remoteUrl,
  ) {
    final clean = remoteUrl.trim();
    if (clean.isEmpty) return null;
    final m = RegExp(
      r'github\.com[:/]([A-Za-z0-9_.-]+)/([A-Za-z0-9_.-]+?)(?:\.git)?/?$',
    ).firstMatch(clean);
    if (m == null) return null;
    return (owner: m.group(1)!, repo: m.group(2)!);
  }
}

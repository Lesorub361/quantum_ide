import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:quantum_agent/quantum_agent.dart'
    show
        CrashAnalyzer,
        DocsLookup,
        LocalMcpServer,
        McpToolDef,
        PixelDiff,
        StepCheckpointManager;
import 'package:quantum_core_ffi/quantum_core_ffi.dart';

import 'code_symbol_index.dart';
import 'roxum_pro_suite_tools.dart';

/// App-side glue for the "2027 Next-Gen" tools. The heavy logic lives in the
/// pure-Dart `quantum_agent` package (unit-tested there); this class only
/// resolves workspace paths and shapes the output for the agent.
class RoxumNextGen {
  const RoxumNextGen._();

  // -------------------------------------------------------------------------
  // repoMap
  // -------------------------------------------------------------------------

  static Future<String> repoMap(
    String workspace, {
    String focus = '',
    int maxFiles = 40,
    int maxChars = 6000,
  }) async {
    if (workspace.trim().isEmpty) return 'repoMap: no workspace is open.';
    final map = await CodeSymbolIndex.instance.buildRepoMap(
      workspace,
      maxFiles: maxFiles.clamp(5, 120),
      maxChars: maxChars.clamp(1000, 16000),
      focus: focus,
    );
    if (map.isEmpty) return 'repoMap: no source files found.';
    return focus.trim().isEmpty
        ? map
        : '$map\n\n(ranked with focus: "${focus.trim()}")';
  }

  // -------------------------------------------------------------------------
  // docsLookup
  // -------------------------------------------------------------------------

  static Future<String> docsLookup(String source, String name) =>
      DocsLookup.lookup(source, name);

  // -------------------------------------------------------------------------
  // pixelDiff
  // -------------------------------------------------------------------------

  static String _resolveInside(String workspace, String path) {
    final full = p.isAbsolute(path) ? p.normalize(path) : p.normalize(p.join(workspace, path));
    final root = p.normalize(workspace);
    if (full != root && !p.isWithin(root, full)) {
      throw FileSystemException('Path is outside the workspace', path);
    }
    return full;
  }

  static Future<String> pixelDiff(
    String workspace, {
    String before = '',
    String after = '',
    int threshold = 24,
  }) async {
    try {
      final previews = Directory(p.join(workspace, '.quantum', 'previews'));
      var beforePath = before.trim();
      var afterPath = after.trim();
      if (beforePath.isEmpty || afterPath.isEmpty) {
        if (!await previews.exists()) {
          return 'pixelDiff: pass `before` and `after` image paths, or capture '
              'two previews first (captureWebPreview) so the latest two can be compared.';
        }
        final pngs = <File>[
          await for (final e in previews.list())
            if (e is File &&
                e.path.toLowerCase().endsWith('.png') &&
                !p.basename(e.path).startsWith('diff_'))
              e,
        ]..sort((a, b) => a.lastModifiedSync().compareTo(b.lastModifiedSync()));
        if (pngs.length < 2) {
          return 'pixelDiff: need at least 2 screenshots in .quantum/previews '
              '(found ${pngs.length}). Capture "before", change the UI, capture "after".';
        }
        beforePath = pngs[pngs.length - 2].path;
        afterPath = pngs.last.path;
      }
      final bPath = _resolveInside(workspace, beforePath);
      final aPath = _resolveInside(workspace, afterPath);
      final bFile = File(bPath);
      final aFile = File(aPath);
      if (!await bFile.exists()) return 'pixelDiff: file not found: $beforePath';
      if (!await aFile.exists()) return 'pixelDiff: file not found: $afterPath';

      final bBytes = await bFile.readAsBytes();
      final aBytes = await aFile.readAsBytes();
      final tol = threshold.clamp(0, 255);

      await previews.create(recursive: true);
      final out = File(p.join(
        previews.path,
        'diff_${DateTime.now().millisecondsSinceEpoch}.png',
      ));

      if (QuantumCoreBridge.instance.isAvailable) {
        final decodedA = img.decodeImage(bBytes);
        var decodedB = img.decodeImage(aBytes);
        if (decodedA != null && decodedB != null) {
          var sizeMismatch = false;
          String? origSizes;
          if (decodedB.width != decodedA.width ||
              decodedB.height != decodedA.height) {
            sizeMismatch = true;
            origSizes =
                '${decodedA.width}x${decodedA.height} vs ${decodedB.width}x${decodedB.height}';
            decodedB = img.copyResize(
              decodedB,
              width: decodedA.width,
              height: decodedA.height,
            );
          }
          final rgbaA = decodedA
              .convert(format: img.Format.uint8, numChannels: 4)
              .getBytes(order: img.ChannelOrder.rgba);
          final rgbaB = decodedB
              .convert(format: img.Format.uint8, numChannels: 4)
              .getBytes(order: img.ChannelOrder.rgba);
          final native = await QuantumCoreBridge.instance.pixelDiffRgba(
            beforeRgba: rgbaA,
            afterRgba: rgbaB,
            width: decodedA.width,
            height: decodedA.height,
            threshold: tol,
            buildDiffRgba: true,
          );
          if (native != null && native.stats.ok && native.diffRgba != null) {
            final diffImg = img.Image.fromBytes(
              width: decodedA.width,
              height: decodedA.height,
              bytes: native.diffRgba!.buffer,
              order: img.ChannelOrder.rgba,
              numChannels: 4,
            );
            await out.writeAsBytes(img.encodePng(diffImg));
            final rel = p.relative(out.path, from: workspace);
            final s = native.stats;
            final rep = StringBuffer()
              ..writeln(
                'Pixel diff (Rust NEON): ${p.basename(bPath)} → ${p.basename(aPath)} (${s.width}x${s.height})',
              );
            if (sizeMismatch) {
              rep.writeln(
                '⚠ Image sizes differed ($origSizes) — "after" was resized to match.',
              );
            }
            if (s.identical) {
              rep.writeln('Result: IDENTICAL — 0 pixels changed.');
            } else {
              rep.writeln(
                'Changed: ${s.changedPixels} px (${s.changedPercent.toStringAsFixed(2)}%)',
              );
              if (s.bbox != null && s.bbox!.length == 4) {
                rep.writeln(
                  'Changed region bbox: x ${s.bbox![0]}..${s.bbox![2]}, y ${s.bbox![1]}..${s.bbox![3]}',
                );
              }
              const names = [
                'top-left',
                'top-center',
                'top-right',
                'middle-left',
                'center',
                'middle-right',
                'bottom-left',
                'bottom-center',
                'bottom-right',
              ];
              rep.writeln('Change by area:');
              for (var i = 0; i < 9 && i < s.gridPercent.length; i++) {
                if (s.gridPercent[i] >= 0.05) {
                  rep.writeln(
                    '- ${names[i]}: ${s.gridPercent[i].toStringAsFixed(1)}%',
                  );
                }
              }
            }
            rep
              ..writeln('Diff image (changes in red): $rel')
              ..write('[UI_PREVIEW_FILE:${out.path}]');
            return rep.toString();
          }
        }
      }

      final result = PixelDiff.compare(bBytes, aBytes, threshold: tol);
      await out.writeAsBytes(result.diffPng);
      final rel = p.relative(out.path, from: workspace);
      return '${result.report(beforeLabel: p.basename(bPath), afterLabel: p.basename(aPath))}\n'
          'Diff image (changes in red): $rel\n'
          '[UI_PREVIEW_FILE:${out.path}]';
    } on FormatException catch (e) {
      return 'pixelDiff: ${e.message}';
    } on FileSystemException catch (e) {
      return 'pixelDiff: ${e.message} ${e.path ?? ''}'.trim();
    }
  }

  // -------------------------------------------------------------------------
  // crashAnalyze
  // -------------------------------------------------------------------------

  static Future<String> crashAnalyze(
    String workspace, {
    String source = 'logcat',
    String text = '',
    String file = '',
    String packageName = '',
    int lines = 800,
  }) async {
    var log = text;
    if (log.trim().isEmpty && file.trim().isNotEmpty) {
      try {
        final f = File(_resolveInside(workspace, file));
        if (!await f.exists()) return 'crashAnalyze: file not found: $file';
        log = await f.readAsString();
      } on FileSystemException catch (e) {
        return 'crashAnalyze: ${e.message}';
      }
    }
    if (log.trim().isEmpty && source == 'logcat') {
      try {
        final res = await Process.run(
          'logcat',
          ['-d', '-t', '${lines.clamp(100, 5000)}'],
        ).timeout(const Duration(seconds: 15));
        log = '${res.stdout}\n${res.stderr}';
      } catch (e) {
        return 'crashAnalyze: could not read logcat ($e). Pass `file` (a saved '
            'log) or `text`, or run `agy-sys logcat` / `adb logcat -d` and pass the output.';
      }
    }
    if (log.trim().isEmpty) {
      return 'crashAnalyze: no log provided (use source=logcat, `file` or `text`).';
    }
    final pkg = packageName.trim();
    final filtered = pkg.isEmpty
        ? log
        : log
              .split('\n')
              .where((l) =>
                  l.contains(pkg) ||
                  l.contains('AndroidRuntime') ||
                  l.contains('FATAL') ||
                  l.contains('flutter') ||
                  l.contains('chromium') ||
                  l.startsWith('\tat ') ||
                  l.contains('Caused by'))
              .join('\n');
    if (QuantumCoreBridge.instance.isAvailable) {
      final native = await QuantumCoreBridge.instance.crashAnalyze(
        logText: filtered,
        packageName: pkg.isEmpty ? null : pkg,
      );
      if (native != null && native.ok) {
        final b = StringBuffer()
          ..writeln(
            'Crash analysis [Rust Core] (${native.totalLines} log lines, ${native.errorLines} error-level).',
          );
        if (native.findings.isEmpty) {
          b.writeln('No crash, ANR or fatal error found in this log.');
          return b.toString().trimRight();
        }
        var idx = 1;
        for (final f in native.findings) {
          b
            ..writeln()
            ..writeln('#$idx [${f.kind}] ${f.title}');
          if (f.message.isNotEmpty) b.writeln('  Message: ${f.message}');
          if (f.frames.isNotEmpty) {
            b.writeln('  Top frames:');
            for (final fr in f.frames.take(6)) {
              b.writeln('    at $fr');
            }
          }
          for (final h in f.hints) {
            b.writeln('  → $h');
          }
          idx++;
        }
        return b.toString().trimRight();
      }
    }
    return CrashAnalyzer.analyze(filtered, packageName: pkg.isEmpty ? null : pkg)
        .format();
  }

  // -------------------------------------------------------------------------
  // mcpServe — expose a read-only subset of IDE tools to other local agents
  // -------------------------------------------------------------------------

  static LocalMcpServer? _mcp;

  static Future<String> mcpServe(
    String workspace, {
    String action = 'status',
  }) async {
    switch (action.trim().toLowerCase()) {
      case 'start':
        if (_mcp?.isRunning ?? false) return _mcpStatus();
        if (workspace.trim().isEmpty) return 'mcpServe: open a workspace first.';
        _mcp = LocalMcpServer(tools: _mcpTools(workspace));
        await _mcp!.start();
        return 'MCP server started.\n${_mcpStatus()}';
      case 'stop':
        final s = _mcp;
        if (s == null || !s.isRunning) return 'MCP server is not running.';
        await s.stop();
        _mcp = null;
        return 'MCP server stopped; the previous token is now invalid.';
      case 'status':
        return _mcpStatus();
      default:
        return 'mcpServe: action must be start | stop | status.';
    }
  }

  static String _mcpStatus() {
    final s = _mcp;
    if (s == null || !s.isRunning) return 'MCP server: stopped.';
    final cfg = const JsonEncoder.withIndent('  ').convert({
      'mcpServers': {
        'quantum-ide': {
          'url': s.endpoint.toString(),
          'headers': {'Authorization': 'Bearer ${s.token}'},
        },
      },
    });
    return 'MCP server: running on ${s.endpoint} (loopback only, bearer token, '
        'read-only tools: ${s.tools.map((t) => t.name).join(', ')}).\n'
        'Client config:\n$cfg\n'
        'Stop it with mcpServe action=stop when finished.';
  }

  static List<McpToolDef> _mcpTools(String workspace) => [
    McpToolDef(
      name: 'repo_map',
      description: 'Ranked architecture map of the workspace (files and key symbols).',
      inputSchema: const {
        'type': 'object',
        'properties': {
          'focus': {'type': 'string', 'description': 'Optional keywords to rank by.'},
        },
      },
      handler: (a) => repoMap(workspace, focus: a['focus']?.toString() ?? ''),
    ),
    McpToolDef(
      name: 'semantic_search',
      description: 'Hybrid lexical + embedding search over workspace source files.',
      inputSchema: const {
        'type': 'object',
        'properties': {
          'query': {'type': 'string'},
        },
        'required': ['query'],
      },
      handler: (a) => RoxumProSuite.semanticSearchWorkspace(
        workspace,
        a['query']?.toString() ?? '',
      ),
    ),
    McpToolDef(
      name: 'docs_lookup',
      description: 'Look up current package versions/docs (pub, npm, maven, gmaven, crates, pypi, url).',
      inputSchema: const {
        'type': 'object',
        'properties': {
          'source': {'type': 'string'},
          'name': {'type': 'string'},
        },
        'required': ['source', 'name'],
      },
      handler: (a) => docsLookup(
        a['source']?.toString() ?? '',
        a['name']?.toString() ?? '',
      ),
    ),
    McpToolDef(
      name: 'security_audit',
      description: 'Scan the workspace for leaked secrets and risky Android/WebView flags.',
      handler: (_) async => (await RoxumProSuite.runSecurityAudit(workspace)).report,
    ),
    McpToolDef(
      name: 'crash_analyze',
      description: 'Analyse a pasted Android/Flutter log for crashes, ANRs and root causes.',
      inputSchema: const {
        'type': 'object',
        'properties': {
          'text': {'type': 'string'},
        },
        'required': ['text'],
      },
      handler: (a) => crashAnalyze(
        workspace,
        source: 'text',
        text: a['text']?.toString() ?? '',
      ),
    ),
  ];

  // -------------------------------------------------------------------------
  // stepCheckpoints — per-step list, diff and rollback to step N
  // -------------------------------------------------------------------------

  static Future<String> stepCheckpoints(
    String workspace, {
    String action = 'list',
    int? step,
    String? turnId,
  }) async {
    if (workspace.trim().isEmpty) {
      return 'stepCheckpoints: no workspace is open.';
    }
    final resolvedTurn = (turnId != null && turnId.trim().isNotEmpty)
        ? turnId.trim()
        : StepCheckpointManager.latestTurnId(workspace);
    if (resolvedTurn == null || resolvedTurn.isEmpty) {
      return 'stepCheckpoints: no per-step checkpoints found yet.';
    }
    final mgr = StepCheckpointManager(workspace, resolvedTurn);
    switch (action.trim().toLowerCase()) {
      case 'list':
        return mgr.formatList();
      case 'diff':
        final steps = mgr.listSteps();
        final target = step ?? (steps.isEmpty ? 1 : steps.last.step);
        return mgr.diffStep(target);
      case 'rollback':
        if (step == null || step < 0) {
          return 'stepCheckpoints rollback requires `step` (>= 0; 0 reverts the whole turn).';
        }
        final res = mgr.rollbackToStep(step);
        return 'Rolled back turn `$resolvedTurn` to step $step: '
            'restored ${res.restoredFiles} file(s), deleted ${res.deletedFiles} created file(s).';
      default:
        return 'stepCheckpoints: action must be list | diff | rollback.';
    }
  }

  // -------------------------------------------------------------------------
  // replaceSymbol — AST structural symbol replacement via Rust quantum_core
  // -------------------------------------------------------------------------

  static Future<({bool ok, String message, String? fullPath})> replaceSymbol(
    String workspace, {
    required String filePath,
    required String symbolName,
    required String replacement,
    bool dryRun = false,
  }) async {
    if (workspace.trim().isEmpty) {
      return (
        ok: false,
        message: 'replaceSymbol: no workspace is open.',
        fullPath: null,
      );
    }
    final String full;
    try {
      full = _resolveInside(workspace, filePath);
    } on FileSystemException catch (e) {
      return (
        ok: false,
        message: 'replaceSymbol: ${e.message}',
        fullPath: null,
      );
    }
    if (!QuantumCoreBridge.instance.isAvailable) {
      return (
        ok: false,
        message:
            'replaceSymbol requires native Rust core (libquantum_core). Use `editFile` or `applyPatch` instead.',
        fullPath: full,
      );
    }
    final res = await QuantumCoreBridge.instance.replaceSymbol(
      filePath: full,
      symbolName: symbolName,
      replacement: replacement,
      dryRun: dryRun,
    );
    if (res == null || !res.ok) {
      return (
        ok: false,
        message:
            'replaceSymbol failed: ${res?.error ?? 'unknown error'}',
        fullPath: full,
      );
    }
    return (
      ok: true,
      message:
          '${dryRun ? "[dryRun] Would replace" : "Replaced"} symbol `$symbolName` in $filePath '
          '(L${res.startLine}-L${res.endLine}: ${res.oldLines} -> ${res.newLines} lines).',
      fullPath: full,
    );
  }
}

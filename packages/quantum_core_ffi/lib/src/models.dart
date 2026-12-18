/// Typed immutable models for the native Rust `quantum_core` engine.
library;

class QcGrepMatch {
  const QcGrepMatch({
    required this.line,
    required this.start,
    required this.end,
    required this.text,
  });

  final int line;
  final int start;
  final int end;
  final String text;

  factory QcGrepMatch.fromJson(Map<String, dynamic> j) => QcGrepMatch(
    line: (j['line'] as num?)?.toInt() ?? 0,
    start: (j['start'] as num?)?.toInt() ?? 0,
    end: (j['end'] as num?)?.toInt() ?? 0,
    text: j['text']?.toString() ?? '',
  );
}

class QcGrepFileGroup {
  const QcGrepFileGroup({
    required this.path,
    required this.relativePath,
    required this.matches,
  });

  final String path;
  final String relativePath;
  final List<QcGrepMatch> matches;

  factory QcGrepFileGroup.fromJson(Map<String, dynamic> j) => QcGrepFileGroup(
    path: j['path']?.toString() ?? '',
    relativePath: j['relative_path']?.toString() ?? '',
    matches: [
      for (final m in (j['matches'] as List? ?? const []))
        if (m is Map) QcGrepMatch.fromJson(Map<String, dynamic>.from(m)),
    ],
  );
}

class QcGrepResult {
  const QcGrepResult({
    required this.ok,
    this.error,
    required this.cancelled,
    required this.truncated,
    required this.totalMatches,
    required this.filesScanned,
    required this.groups,
  });

  final bool ok;
  final String? error;
  final bool cancelled;
  final bool truncated;
  final int totalMatches;
  final int filesScanned;
  final List<QcGrepFileGroup> groups;

  factory QcGrepResult.fromJson(Map<String, dynamic> j) => QcGrepResult(
    ok: j['ok'] == true,
    error: j['error']?.toString(),
    cancelled: j['cancelled'] == true,
    truncated: j['truncated'] == true,
    totalMatches: (j['total_matches'] as num?)?.toInt() ?? 0,
    filesScanned: (j['files_scanned'] as num?)?.toInt() ?? 0,
    groups: [
      for (final g in (j['groups'] as List? ?? const []))
        if (g is Map) QcGrepFileGroup.fromJson(Map<String, dynamic>.from(g)),
    ],
  );
}

class QcGlobResult {
  const QcGlobResult({
    required this.ok,
    this.error,
    required this.truncated,
    required this.paths,
  });

  final bool ok;
  final String? error;
  final bool truncated;
  final List<String> paths;

  factory QcGlobResult.fromJson(Map<String, dynamic> j) => QcGlobResult(
    ok: j['ok'] == true,
    error: j['error']?.toString(),
    truncated: j['truncated'] == true,
    paths: [for (final p in (j['paths'] as List? ?? const [])) p.toString()],
  );
}

class QcDiskFile {
  const QcDiskFile({
    required this.name,
    required this.path,
    required this.sizeBytes,
  });

  final String name;
  final String path;
  final int sizeBytes;

  factory QcDiskFile.fromJson(Map<String, dynamic> j) => QcDiskFile(
    name: j['name']?.toString() ?? '',
    path: j['path']?.toString() ?? '',
    sizeBytes: (j['size_bytes'] as num?)?.toInt() ?? 0,
  );
}

class QcDiskUsage {
  const QcDiskUsage({
    required this.ok,
    required this.exists,
    required this.totalBytes,
    required this.rootFilesBytes,
    required this.folderSizes,
    required this.topFiles,
  });

  final bool ok;
  final bool exists;
  final int totalBytes;
  final int rootFilesBytes;
  final Map<String, int> folderSizes;
  final List<QcDiskFile> topFiles;

  factory QcDiskUsage.fromJson(Map<String, dynamic> j) {
    final rawFolders = j['folder_sizes'] as Map? ?? const {};
    return QcDiskUsage(
      ok: j['ok'] == true,
      exists: j['exists'] == true,
      totalBytes: (j['total_bytes'] as num?)?.toInt() ?? 0,
      rootFilesBytes: (j['root_files_bytes'] as num?)?.toInt() ?? 0,
      folderSizes: {
        for (final e in rawFolders.entries)
          e.key.toString(): (e.value as num?)?.toInt() ?? 0,
      },
      topFiles: [
        for (final f in (j['top_files'] as List? ?? const []))
          if (f is Map) QcDiskFile.fromJson(Map<String, dynamic>.from(f)),
      ],
    );
  }
}

class QcTodoItem {
  const QcTodoItem({
    required this.filePath,
    required this.absolutePath,
    required this.line,
    required this.text,
    required this.kind,
  });

  final String filePath;
  final String absolutePath;
  final int line;
  final String text;
  final String kind;

  factory QcTodoItem.fromJson(Map<String, dynamic> j) => QcTodoItem(
    filePath: j['file_path']?.toString() ?? '',
    absolutePath: j['absolute_path']?.toString() ?? '',
    line: (j['line'] as num?)?.toInt() ?? 0,
    text: j['text']?.toString() ?? '',
    kind: j['kind']?.toString() ?? 'TODO',
  );
}

class QcFuzzyHit {
  const QcFuzzyHit({
    required this.index,
    required this.score,
    required this.indices,
  });

  final int index;
  final int score;
  final List<int> indices;

  factory QcFuzzyHit.fromJson(Map<String, dynamic> j) => QcFuzzyHit(
    index: (j['index'] as num?)?.toInt() ?? 0,
    score: (j['score'] as num?)?.toInt() ?? 0,
    indices: [
      for (final x in (j['indices'] as List? ?? const [])) (x as num).toInt(),
    ],
  );
}

class QcAstSymbol {
  const QcAstSymbol({
    required this.name,
    required this.kind,
    this.parent,
    required this.relativePath,
    required this.startLine,
    required this.endLine,
    required this.signature,
  });

  final String name;
  final String kind;
  final String? parent;
  final String relativePath;
  final int startLine;
  final int endLine;
  final String signature;

  factory QcAstSymbol.fromJson(Map<String, dynamic> j) => QcAstSymbol(
    name: j['name']?.toString() ?? '',
    kind: j['kind']?.toString() ?? 'symbol',
    parent: j['parent']?.toString(),
    relativePath: j['relative_path']?.toString() ?? '',
    startLine: (j['start_line'] as num?)?.toInt() ?? 1,
    endLine: (j['end_line'] as num?)?.toInt() ?? 1,
    signature: j['signature']?.toString() ?? '',
  );
}

class QcOutlineResult {
  const QcOutlineResult({
    required this.ok,
    this.error,
    required this.language,
    required this.totalLines,
    required this.symbols,
  });

  final bool ok;
  final String? error;
  final String language;
  final int totalLines;
  final List<QcAstSymbol> symbols;

  factory QcOutlineResult.fromJson(Map<String, dynamic> j) => QcOutlineResult(
    ok: j['ok'] == true,
    error: j['error']?.toString(),
    language: j['language']?.toString() ?? 'unknown',
    totalLines: (j['total_lines'] as num?)?.toInt() ?? 0,
    symbols: [
      for (final s in (j['symbols'] as List? ?? const []))
        if (s is Map) QcAstSymbol.fromJson(Map<String, dynamic>.from(s)),
    ],
  );
}

class QcSymbolBody {
  const QcSymbolBody({
    required this.name,
    required this.kind,
    this.parent,
    required this.startLine,
    required this.endLine,
    required this.truncated,
    required this.body,
  });

  final String name;
  final String kind;
  final String? parent;
  final int startLine;
  final int endLine;
  final bool truncated;
  final String body;

  factory QcSymbolBody.fromJson(Map<String, dynamic> j) => QcSymbolBody(
    name: j['name']?.toString() ?? '',
    kind: j['kind']?.toString() ?? 'symbol',
    parent: j['parent']?.toString(),
    startLine: (j['start_line'] as num?)?.toInt() ?? 1,
    endLine: (j['end_line'] as num?)?.toInt() ?? 1,
    truncated: j['truncated'] == true,
    body: j['body']?.toString() ?? '',
  );
}

class QcDiagnostic {
  const QcDiagnostic({
    required this.line,
    required this.column,
    required this.severity,
    required this.message,
  });

  final int line;
  final int column;
  final String severity;
  final String message;

  factory QcDiagnostic.fromJson(Map<String, dynamic> j) => QcDiagnostic(
    line: (j['line'] as num?)?.toInt() ?? 1,
    column: (j['column'] as num?)?.toInt() ?? 1,
    severity: j['severity']?.toString() ?? 'error',
    message: j['message']?.toString() ?? '',
  );
}

class QcDiffMarker {
  const QcDiffMarker({required this.line, required this.kind});

  final int line;
  final String kind;

  factory QcDiffMarker.fromJson(Map<String, dynamic> j) => QcDiffMarker(
    line: (j['line'] as num?)?.toInt() ?? 0,
    kind: j['kind']?.toString() ?? 'modified',
  );
}

class QcDiffHunk {
  const QcDiffHunk({
    required this.index,
    required this.kind,
    required this.text,
    required this.startLine,
    required this.endLine,
  });

  final int index;
  final String kind;
  final String text;
  final int startLine;
  final int endLine;

  factory QcDiffHunk.fromJson(Map<String, dynamic> j) => QcDiffHunk(
    index: (j['index'] as num?)?.toInt() ?? 0,
    kind: j['kind']?.toString() ?? 'modified',
    text: j['text']?.toString() ?? '',
    startLine: (j['start_line'] as num?)?.toInt() ?? 0,
    endLine: (j['end_line'] as num?)?.toInt() ?? 0,
  );
}

class QcDiffResult {
  const QcDiffResult({
    required this.ok,
    required this.addedLines,
    required this.removedLines,
    required this.markers,
    required this.hunks,
    this.unified,
  });

  final bool ok;
  final int addedLines;
  final int removedLines;
  final List<QcDiffMarker> markers;
  final List<QcDiffHunk> hunks;
  final String? unified;

  factory QcDiffResult.fromJson(Map<String, dynamic> j) => QcDiffResult(
    ok: j['ok'] == true,
    addedLines: (j['added_lines'] as num?)?.toInt() ?? 0,
    removedLines: (j['removed_lines'] as num?)?.toInt() ?? 0,
    markers: [
      for (final m in (j['markers'] as List? ?? const []))
        if (m is Map) QcDiffMarker.fromJson(Map<String, dynamic>.from(m)),
    ],
    hunks: [
      for (final h in (j['hunks'] as List? ?? const []))
        if (h is Map) QcDiffHunk.fromJson(Map<String, dynamic>.from(h)),
    ],
    unified: j['unified']?.toString(),
  );
}

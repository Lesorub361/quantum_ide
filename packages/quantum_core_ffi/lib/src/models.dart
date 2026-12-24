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

class QcSemanticHit {
  const QcSemanticHit({
    required this.relPath,
    required this.bestLine,
    required this.score,
    required this.snippet,
  });

  final String relPath;
  final int bestLine;
  final double score;
  final String snippet;

  factory QcSemanticHit.fromJson(Map<String, dynamic> j) => QcSemanticHit(
    relPath: j['rel_path']?.toString() ?? '',
    bestLine: (j['best_line'] as num?)?.toInt() ?? 1,
    score: (j['score'] as num?)?.toDouble() ?? 0.0,
    snippet: j['snippet']?.toString() ?? '',
  );
}

class QcSemanticSearchResult {
  const QcSemanticSearchResult({
    required this.ok,
    required this.filesIndexed,
    required this.cacheHits,
    required this.hits,
    this.error,
  });

  final bool ok;
  final String? error;
  final int filesIndexed;
  final int cacheHits;
  final List<QcSemanticHit> hits;

  factory QcSemanticSearchResult.fromJson(Map<String, dynamic> j) =>
      QcSemanticSearchResult(
        ok: j['ok'] == true,
        error: j['error']?.toString(),
        filesIndexed: (j['files_indexed'] as num?)?.toInt() ?? 0,
        cacheHits: (j['cache_hits'] as num?)?.toInt() ?? 0,
        hits: [
          for (final h in (j['hits'] as List? ?? const []))
            if (h is Map) QcSemanticHit.fromJson(Map<String, dynamic>.from(h)),
        ],
      );
}

class QcRepoMapNode {
  const QcRepoMapNode({
    required this.relPath,
    required this.score,
    required this.symbols,
  });

  final String relPath;
  final double score;
  final List<String> symbols;

  factory QcRepoMapNode.fromJson(Map<String, dynamic> j) => QcRepoMapNode(
    relPath: j['rel_path']?.toString() ?? '',
    score: (j['score'] as num?)?.toDouble() ?? 0.0,
    symbols: [
      for (final s in (j['symbols'] as List? ?? const [])) s.toString(),
    ],
  );
}

class QcRepoMapResult {
  const QcRepoMapResult({
    required this.ok,
    required this.totalFiles,
    required this.mapText,
    required this.nodes,
    this.error,
  });

  final bool ok;
  final String? error;
  final int totalFiles;
  final String mapText;
  final List<QcRepoMapNode> nodes;

  factory QcRepoMapResult.fromJson(Map<String, dynamic> j) => QcRepoMapResult(
    ok: j['ok'] == true,
    error: j['error']?.toString(),
    totalFiles: (j['total_files'] as num?)?.toInt() ?? 0,
    mapText: j['map_text']?.toString() ?? '',
    nodes: [
      for (final n in (j['nodes'] as List? ?? const []))
        if (n is Map) QcRepoMapNode.fromJson(Map<String, dynamic>.from(n)),
    ],
  );
}

class QcReplaceSymbolResult {
  const QcReplaceSymbolResult({
    required this.ok,
    required this.startLine,
    required this.endLine,
    required this.oldLines,
    required this.newLines,
    this.error,
    this.updatedContent,
  });

  final bool ok;
  final String? error;
  final int startLine;
  final int endLine;
  final int oldLines;
  final int newLines;
  final String? updatedContent;

  factory QcReplaceSymbolResult.fromJson(Map<String, dynamic> j) =>
      QcReplaceSymbolResult(
        ok: j['ok'] == true,
        error: j['error']?.toString(),
        startLine: (j['start_line'] as num?)?.toInt() ?? 0,
        endLine: (j['end_line'] as num?)?.toInt() ?? 0,
        oldLines: (j['old_lines'] as num?)?.toInt() ?? 0,
        newLines: (j['new_lines'] as num?)?.toInt() ?? 0,
        updatedContent: j['updated_content']?.toString(),
      );
}

class QcSecurityFinding {
  const QcSecurityFinding({
    required this.severity,
    required this.relPath,
    required this.line,
    required this.rule,
    required this.detail,
  });

  final String severity;
  final String relPath;
  final int line;
  final String rule;
  final String detail;

  factory QcSecurityFinding.fromJson(Map<String, dynamic> j) =>
      QcSecurityFinding(
        severity: j['severity']?.toString() ?? 'MEDIUM',
        relPath: j['rel_path']?.toString() ?? '',
        line: (j['line'] as num?)?.toInt() ?? 0,
        rule: j['rule']?.toString() ?? '',
        detail: j['detail']?.toString() ?? '',
      );
}

class QcSecurityAuditResult {
  const QcSecurityAuditResult({
    required this.ok,
    required this.scannedFiles,
    required this.critical,
    required this.high,
    required this.medium,
    required this.findings,
    this.error,
  });

  final bool ok;
  final String? error;
  final int scannedFiles;
  final int critical;
  final int high;
  final int medium;
  final List<QcSecurityFinding> findings;

  factory QcSecurityAuditResult.fromJson(Map<String, dynamic> j) =>
      QcSecurityAuditResult(
        ok: j['ok'] == true,
        error: j['error']?.toString(),
        scannedFiles: (j['scanned_files'] as num?)?.toInt() ?? 0,
        critical: (j['critical'] as num?)?.toInt() ?? 0,
        high: (j['high'] as num?)?.toInt() ?? 0,
        medium: (j['medium'] as num?)?.toInt() ?? 0,
        findings: [
          for (final f in (j['findings'] as List? ?? const []))
            if (f is Map)
              QcSecurityFinding.fromJson(Map<String, dynamic>.from(f)),
        ],
      );
}

class QcCrashFinding {
  const QcCrashFinding({
    required this.kind,
    required this.title,
    required this.message,
    required this.frames,
    required this.hints,
  });

  final String kind;
  final String title;
  final String message;
  final List<String> frames;
  final List<String> hints;

  factory QcCrashFinding.fromJson(Map<String, dynamic> j) => QcCrashFinding(
    kind: j['kind']?.toString() ?? 'java',
    title: j['title']?.toString() ?? '',
    message: j['message']?.toString() ?? '',
    frames: [for (final f in (j['frames'] as List? ?? const [])) f.toString()],
    hints: [for (final h in (j['hints'] as List? ?? const [])) h.toString()],
  );
}

class QcCrashReport {
  const QcCrashReport({
    required this.ok,
    required this.totalLines,
    required this.errorLines,
    required this.findings,
    this.error,
  });

  final bool ok;
  final String? error;
  final int totalLines;
  final int errorLines;
  final List<QcCrashFinding> findings;

  factory QcCrashReport.fromJson(Map<String, dynamic> j) => QcCrashReport(
    ok: j['ok'] == true,
    error: j['error']?.toString(),
    totalLines: (j['total_lines'] as num?)?.toInt() ?? 0,
    errorLines: (j['error_lines'] as num?)?.toInt() ?? 0,
    findings: [
      for (final f in (j['findings'] as List? ?? const []))
        if (f is Map) QcCrashFinding.fromJson(Map<String, dynamic>.from(f)),
    ],
  );
}

class QcAxmlManifest {
  const QcAxmlManifest({
    required this.ok,
    required this.packageName,
    required this.versionName,
    required this.label,
    required this.permissions,
    required this.exportedComponents,
    this.versionCode,
    this.minSdk,
    this.targetSdk,
    this.debuggable,
    this.usesCleartextTraffic,
    this.allowBackup,
    this.error,
  });

  final bool ok;
  final String? error;
  final String packageName;
  final int? versionCode;
  final String versionName;
  final int? minSdk;
  final int? targetSdk;
  final String label;
  final bool? debuggable;
  final bool? usesCleartextTraffic;
  final bool? allowBackup;
  final List<String> permissions;
  final List<String> exportedComponents;

  factory QcAxmlManifest.fromJson(Map<String, dynamic> j) => QcAxmlManifest(
    ok: j['ok'] == true,
    error: j['error']?.toString(),
    packageName: j['package']?.toString() ?? '',
    versionCode: (j['version_code'] as num?)?.toInt(),
    versionName: j['version_name']?.toString() ?? '',
    minSdk: (j['min_sdk'] as num?)?.toInt(),
    targetSdk: (j['target_sdk'] as num?)?.toInt(),
    label: j['label']?.toString() ?? '',
    debuggable: j['debuggable'] as bool?,
    usesCleartextTraffic: j['uses_cleartext_traffic'] as bool?,
    allowBackup: j['allow_backup'] as bool?,
    permissions: [
      for (final p in (j['permissions'] as List? ?? const [])) p.toString(),
    ],
    exportedComponents: [
      for (final c in (j['exported_components'] as List? ?? const []))
        c.toString(),
    ],
  );
}

class QcPixelDiffStats {
  const QcPixelDiffStats({
    required this.ok,
    required this.width,
    required this.height,
    required this.changedPixels,
    required this.changedPercent,
    required this.identical,
    required this.gridPercent,
    this.bbox,
    this.error,
  });

  final bool ok;
  final String? error;
  final int width;
  final int height;
  final int changedPixels;
  final double changedPercent;
  final bool identical;
  final List<int>? bbox;
  final List<double> gridPercent;

  factory QcPixelDiffStats.fromJson(Map<String, dynamic> j) => QcPixelDiffStats(
    ok: j['ok'] == true,
    error: j['error']?.toString(),
    width: (j['width'] as num?)?.toInt() ?? 0,
    height: (j['height'] as num?)?.toInt() ?? 0,
    changedPixels: (j['changed_pixels'] as num?)?.toInt() ?? 0,
    changedPercent: (j['changed_percent'] as num?)?.toDouble() ?? 0.0,
    identical: j['identical'] == true,
    bbox: j['bbox'] is List
        ? [for (final v in (j['bbox'] as List)) (v as num).toInt()]
        : null,
    gridPercent: [
      for (final v in (j['grid_percent'] as List? ?? const []))
        (v as num).toDouble(),
    ],
  );
}

class QcGitFastInfo {
  const QcGitFastInfo({
    required this.ok,
    required this.isRepo,
    required this.branch,
    required this.headSha,
    required this.shortSha,
    required this.detached,
    required this.merging,
    required this.rebasing,
    required this.branches,
    required this.trackedCount,
    this.remoteUrl,
    this.userName,
    this.userEmail,
    this.error,
  });

  final bool ok;
  final bool isRepo;
  final String branch;
  final String headSha;
  final String shortSha;
  final bool detached;
  final bool merging;
  final bool rebasing;
  final List<String> branches;
  final int trackedCount;
  final String? remoteUrl;
  final String? userName;
  final String? userEmail;
  final String? error;

  factory QcGitFastInfo.fromJson(Map<String, dynamic> j) => QcGitFastInfo(
    ok: j['ok'] == true,
    isRepo: j['is_repo'] == true,
    branch: j['branch']?.toString() ?? '',
    headSha: j['head_sha']?.toString() ?? '',
    shortSha: j['short_sha']?.toString() ?? '',
    detached: j['detached'] == true,
    merging: j['merging'] == true,
    rebasing: j['rebasing'] == true,
    branches: [
      for (final b in (j['branches'] as List? ?? const [])) b.toString(),
    ],
    trackedCount: (j['tracked_count'] as num?)?.toInt() ?? 0,
    remoteUrl: j['remote_url']?.toString(),
    userName: j['user_name']?.toString(),
    userEmail: j['user_email']?.toString(),
    error: j['error']?.toString(),
  );
}

class QcAdbDevice {
  const QcAdbDevice({
    required this.id,
    required this.status,
    required this.model,
    required this.product,
    required this.device,
    this.transportId,
    required this.usb,
  });

  final String id;
  final String status;
  final String model;
  final String product;
  final String device;
  final String? transportId;
  final bool usb;

  factory QcAdbDevice.fromJson(Map<String, dynamic> j) => QcAdbDevice(
    id: j['id']?.toString() ?? '',
    status: j['status']?.toString() ?? 'unknown',
    model: j['model']?.toString() ?? '',
    product: j['product']?.toString() ?? '',
    device: j['device']?.toString() ?? '',
    transportId: j['transport_id']?.toString(),
    usb: j['usb'] == true,
  );
}

class QcAdbCommandResult {
  const QcAdbCommandResult({
    required this.ok,
    required this.output,
    required this.devices,
    required this.durationMs,
    this.error,
  });

  final bool ok;
  final String output;
  final List<QcAdbDevice> devices;
  final int durationMs;
  final String? error;

  factory QcAdbCommandResult.fromJson(Map<String, dynamic> j) =>
      QcAdbCommandResult(
        ok: j['ok'] == true,
        output: j['output']?.toString() ?? '',
        devices: [
          for (final d in (j['devices'] as List? ?? const []))
            if (d is Map) QcAdbDevice.fromJson(Map<String, dynamic>.from(d)),
        ],
        durationMs: (j['duration_ms'] as num?)?.toInt() ?? 0,
        error: j['error']?.toString(),
      );
}

class QcSysProcessInfo {
  const QcSysProcessInfo({
    required this.pid,
    required this.ppid,
    required this.name,
    required this.description,
    required this.category,
    required this.cpuPercent,
    required this.rssBytes,
    required this.threads,
    required this.state,
    required this.command,
    required this.isSelf,
  });

  final int pid;
  final int ppid;
  final String name;
  final String description;
  final String category;
  final double cpuPercent;
  final int rssBytes;
  final int threads;
  final String state;
  final String command;
  final bool isSelf;

  factory QcSysProcessInfo.fromJson(Map<String, dynamic> j) => QcSysProcessInfo(
    pid: (j['pid'] as num?)?.toInt() ?? 0,
    ppid: (j['ppid'] as num?)?.toInt() ?? 0,
    name: j['name']?.toString() ?? '',
    description: j['description']?.toString() ?? '',
    category: j['category']?.toString() ?? 'Процесс',
    cpuPercent: (j['cpu_percent'] as num?)?.toDouble() ?? 0.0,
    rssBytes: (j['rss_bytes'] as num?)?.toInt() ?? 0,
    threads: (j['threads'] as num?)?.toInt() ?? 1,
    state: j['state']?.toString() ?? '',
    command: j['command']?.toString() ?? '',
    isSelf: j['is_self'] == true,
  );
}

class QcSysmonSnapshot {
  const QcSysmonSnapshot({
    required this.ok,
    required this.supported,
    required this.selfPid,
    required this.cpuPercent,
    required this.cpuCores,
    required this.cpuFreqMhz,
    required this.tempCelsius,
    required this.memTotalKb,
    required this.memAvailableKb,
    required this.memUsedKb,
    required this.swapTotalKb,
    required this.swapUsedKb,
    required this.uptimeSecs,
    required this.selfRssBytes,
    required this.selfCpuPercent,
    required this.builderRssBytes,
    required this.builderCpuPercent,
    required this.totalProcesses,
    required this.totalThreads,
    required this.processes,
  });

  final bool ok;
  final bool supported;
  final int selfPid;
  final double cpuPercent;
  final int cpuCores;
  final int cpuFreqMhz;
  final double tempCelsius;
  final int memTotalKb;
  final int memAvailableKb;
  final int memUsedKb;
  final int swapTotalKb;
  final int swapUsedKb;
  final int uptimeSecs;
  final int selfRssBytes;
  final double selfCpuPercent;
  final int builderRssBytes;
  final double builderCpuPercent;
  final int totalProcesses;
  final int totalThreads;
  final List<QcSysProcessInfo> processes;

  factory QcSysmonSnapshot.fromJson(Map<String, dynamic> j) => QcSysmonSnapshot(
    ok: j['ok'] == true,
    supported: j['supported'] == true,
    selfPid: (j['self_pid'] as num?)?.toInt() ?? 0,
    cpuPercent: (j['cpu_percent'] as num?)?.toDouble() ?? 0.0,
    cpuCores: (j['cpu_cores'] as num?)?.toInt() ?? 4,
    cpuFreqMhz: (j['cpu_freq_mhz'] as num?)?.toInt() ?? 0,
    tempCelsius: (j['temp_celsius'] as num?)?.toDouble() ?? 0.0,
    memTotalKb: (j['mem_total_kb'] as num?)?.toInt() ?? 0,
    memAvailableKb: (j['mem_available_kb'] as num?)?.toInt() ?? 0,
    memUsedKb: (j['mem_used_kb'] as num?)?.toInt() ?? 0,
    swapTotalKb: (j['swap_total_kb'] as num?)?.toInt() ?? 0,
    swapUsedKb: (j['swap_used_kb'] as num?)?.toInt() ?? 0,
    uptimeSecs: (j['uptime_secs'] as num?)?.toInt() ?? 0,
    selfRssBytes: (j['self_rss_bytes'] as num?)?.toInt() ?? 0,
    selfCpuPercent: (j['self_cpu_percent'] as num?)?.toDouble() ?? 0.0,
    builderRssBytes: (j['builder_rss_bytes'] as num?)?.toInt() ?? 0,
    builderCpuPercent: (j['builder_cpu_percent'] as num?)?.toDouble() ?? 0.0,
    totalProcesses: (j['total_processes'] as num?)?.toInt() ?? 0,
    totalThreads: (j['total_threads'] as num?)?.toInt() ?? 0,
    processes: [
      for (final p in (j['processes'] as List? ?? const []))
        if (p is Map) QcSysProcessInfo.fromJson(Map<String, dynamic>.from(p)),
    ],
  );
}

class QcClusterNodeInfo {
  const QcClusterNodeInfo({
    required this.ip,
    required this.rpcPort,
    required this.rpcOpen,
    required this.llamaPort,
    required this.llamaOpen,
    required this.llamaHealthy,
    required this.latencyMs,
    required this.isSelf,
  });

  final String ip;
  final int rpcPort;
  final bool rpcOpen;
  final int llamaPort;
  final bool llamaOpen;
  final bool llamaHealthy;
  final int latencyMs;
  final bool isSelf;

  factory QcClusterNodeInfo.fromJson(Map<String, dynamic> j) =>
      QcClusterNodeInfo(
        ip: j['ip']?.toString() ?? '',
        rpcPort: (j['rpc_port'] as num?)?.toInt() ?? 50052,
        rpcOpen: j['rpc_open'] == true,
        llamaPort: (j['llama_port'] as num?)?.toInt() ?? 8080,
        llamaOpen: j['llama_open'] == true,
        llamaHealthy: j['llama_healthy'] == true,
        latencyMs: (j['latency_ms'] as num?)?.toInt() ?? 0,
        isSelf: j['is_self'] == true,
      );
}

class QcClusterScanResult {
  const QcClusterScanResult({
    required this.ok,
    required this.localIp,
    required this.subnetPrefix,
    required this.elapsedMs,
    required this.nodes,
  });

  final bool ok;
  final String localIp;
  final String subnetPrefix;
  final int elapsedMs;
  final List<QcClusterNodeInfo> nodes;

  factory QcClusterScanResult.fromJson(Map<String, dynamic> j) =>
      QcClusterScanResult(
        ok: j['ok'] == true,
        localIp: j['local_ip']?.toString() ?? '',
        subnetPrefix: j['subnet_prefix']?.toString() ?? '',
        elapsedMs: (j['elapsed_ms'] as num?)?.toInt() ?? 0,
        nodes: [
          for (final n in (j['nodes'] as List? ?? const []))
            if (n is Map)
              QcClusterNodeInfo.fromJson(Map<String, dynamic>.from(n)),
        ],
      );
}

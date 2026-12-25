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

// ── Compressed Atomic KV Storage (.qdb) ─────────────────────────────────────

class QcKvPutResult {
  const QcKvPutResult({
    required this.ok,
    required this.rawBytes,
    required this.compressedBytes,
    this.error,
  });

  final bool ok;
  final int rawBytes;
  final int compressedBytes;
  final String? error;

  factory QcKvPutResult.fromJson(Map<String, dynamic> j) => QcKvPutResult(
    ok: j['ok'] == true,
    rawBytes: (j['raw_bytes'] as num?)?.toInt() ?? 0,
    compressedBytes: (j['compressed_bytes'] as num?)?.toInt() ?? 0,
    error: j['error']?.toString(),
  );
}

class QcKvGetResult {
  const QcKvGetResult({
    required this.ok,
    required this.found,
    required this.compressedBytes,
    this.value,
    this.error,
  });

  final bool ok;
  final bool found;
  final String? value;
  final int compressedBytes;
  final String? error;

  factory QcKvGetResult.fromJson(Map<String, dynamic> j) => QcKvGetResult(
    ok: j['ok'] == true,
    found: j['found'] == true,
    value: j['value'] as String?,
    compressedBytes: (j['compressed_bytes'] as num?)?.toInt() ?? 0,
    error: j['error']?.toString(),
  );
}

class QcKvDeleteResult {
  const QcKvDeleteResult({
    required this.ok,
    required this.deleted,
    this.error,
  });

  final bool ok;
  final bool deleted;
  final String? error;

  factory QcKvDeleteResult.fromJson(Map<String, dynamic> j) => QcKvDeleteResult(
    ok: j['ok'] == true,
    deleted: j['deleted'] == true,
    error: j['error']?.toString(),
  );
}

class QcKvKeyEntry {
  const QcKvKeyEntry({
    required this.key,
    required this.bytes,
    required this.modifiedMs,
  });

  final String key;
  final int bytes;
  final int modifiedMs;

  factory QcKvKeyEntry.fromJson(Map<String, dynamic> j) => QcKvKeyEntry(
    key: j['key']?.toString() ?? '',
    bytes: (j['bytes'] as num?)?.toInt() ?? 0,
    modifiedMs: (j['modified_ms'] as num?)?.toInt() ?? 0,
  );
}

class QcKvListResult {
  const QcKvListResult({
    required this.ok,
    required this.keys,
    required this.totalBytes,
    this.error,
  });

  final bool ok;
  final List<QcKvKeyEntry> keys;
  final int totalBytes;
  final String? error;

  factory QcKvListResult.fromJson(Map<String, dynamic> j) => QcKvListResult(
    ok: j['ok'] == true,
    keys: [
      for (final k in (j['keys'] as List? ?? const []))
        if (k is Map) QcKvKeyEntry.fromJson(Map<String, dynamic>.from(k)),
    ],
    totalBytes: (j['total_bytes'] as num?)?.toInt() ?? 0,
    error: j['error']?.toString(),
  );
}

// ── Native Archive, Fast Dir Listing & SHA-256 ──────────────────────────────

class QcDirEntry {
  const QcDirEntry({
    required this.name,
    required this.path,
    required this.isDir,
    required this.size,
    required this.modifiedMs,
  });

  final String name;
  final String path;
  final bool isDir;
  final int size;
  final int modifiedMs;

  factory QcDirEntry.fromJson(Map<String, dynamic> j) => QcDirEntry(
    name: j['name']?.toString() ?? '',
    path: j['path']?.toString() ?? '',
    isDir: j['is_dir'] == true,
    size: (j['size'] as num?)?.toInt() ?? 0,
    modifiedMs: (j['modified_ms'] as num?)?.toInt() ?? 0,
  );
}

class QcListDirResult {
  const QcListDirResult({
    required this.ok,
    required this.entries,
    this.error,
  });

  final bool ok;
  final List<QcDirEntry> entries;
  final String? error;

  factory QcListDirResult.fromJson(Map<String, dynamic> j) => QcListDirResult(
    ok: j['ok'] == true,
    entries: [
      for (final e in (j['entries'] as List? ?? const []))
        if (e is Map) QcDirEntry.fromJson(Map<String, dynamic>.from(e)),
    ],
    error: j['error']?.toString(),
  );
}

class QcZipCreateResult {
  const QcZipCreateResult({
    required this.ok,
    required this.zipPath,
    required this.fileCount,
    required this.sourceBytes,
    required this.zipBytes,
    this.error,
  });

  final bool ok;
  final String zipPath;
  final int fileCount;
  final int sourceBytes;
  final int zipBytes;
  final String? error;

  factory QcZipCreateResult.fromJson(Map<String, dynamic> j) =>
      QcZipCreateResult(
        ok: j['ok'] == true,
        zipPath: j['zip_path']?.toString() ?? '',
        fileCount: (j['file_count'] as num?)?.toInt() ?? 0,
        sourceBytes: (j['source_bytes'] as num?)?.toInt() ?? 0,
        zipBytes: (j['zip_bytes'] as num?)?.toInt() ?? 0,
        error: j['error']?.toString(),
      );
}

class QcZipExtractResult {
  const QcZipExtractResult({
    required this.ok,
    required this.extractedFiles,
    required this.extractedBytes,
    this.strippedRoot,
    this.error,
  });

  final bool ok;
  final int extractedFiles;
  final int extractedBytes;
  final String? strippedRoot;
  final String? error;

  factory QcZipExtractResult.fromJson(Map<String, dynamic> j) =>
      QcZipExtractResult(
        ok: j['ok'] == true,
        extractedFiles: (j['extracted_files'] as num?)?.toInt() ?? 0,
        extractedBytes: (j['extracted_bytes'] as num?)?.toInt() ?? 0,
        strippedRoot: j['stripped_root']?.toString(),
        error: j['error']?.toString(),
      );
}

class QcTarExtractResult {
  const QcTarExtractResult({
    required this.ok,
    required this.extractedFiles,
    required this.extractedBytes,
    this.error,
  });

  final bool ok;
  final int extractedFiles;
  final int extractedBytes;
  final String? error;

  factory QcTarExtractResult.fromJson(Map<String, dynamic> j) =>
      QcTarExtractResult(
        ok: j['ok'] == true,
        extractedFiles: (j['extracted_files'] as num?)?.toInt() ?? 0,
        extractedBytes: (j['extracted_bytes'] as num?)?.toInt() ?? 0,
        error: j['error']?.toString(),
      );
}

class QcSha256Result {
  const QcSha256Result({
    required this.ok,
    required this.sha256,
    required this.bytes,
    this.error,
  });

  final bool ok;
  final String sha256;
  final int bytes;
  final String? error;

  factory QcSha256Result.fromJson(Map<String, dynamic> j) => QcSha256Result(
    ok: j['ok'] == true,
    sha256: j['sha256']?.toString() ?? '',
    bytes: (j['bytes'] as num?)?.toInt() ?? 0,
    error: j['error']?.toString(),
  );
}

// ── Pure-Rust Git Engine ────────────────────────────────────────────────────

class QcGitCommit {
  const QcGitCommit({
    required this.hash,
    required this.shortHash,
    required this.message,
    required this.author,
    required this.timestampSecs,
  });

  final String hash;
  final String shortHash;
  final String message;
  final String author;
  final int timestampSecs;

  factory QcGitCommit.fromJson(Map<String, dynamic> j) => QcGitCommit(
    hash: j['hash']?.toString() ?? '',
    shortHash: j['short_hash']?.toString() ?? '',
    message: j['message']?.toString() ?? '',
    author: j['author']?.toString() ?? '',
    timestampSecs: (j['timestamp_secs'] as num?)?.toInt() ?? 0,
  );
}

class QcGitTag {
  const QcGitTag({required this.name, required this.shortHash});

  final String name;
  final String shortHash;

  factory QcGitTag.fromJson(Map<String, dynamic> j) => QcGitTag(
    name: j['name']?.toString() ?? '',
    shortHash: j['short_hash']?.toString() ?? '',
  );
}

class QcGitStatusFull {
  const QcGitStatusFull({
    required this.ok,
    required this.isRepo,
    required this.branch,
    required this.headSha,
    required this.shortSha,
    required this.detached,
    required this.merging,
    required this.rebasing,
    required this.branches,
    required this.remoteBranches,
    required this.tags,
    required this.modified,
    required this.staged,
    required this.untracked,
    required this.conflicted,
    required this.fileStatusCodes,
    required this.trackedCount,
    required this.indexParsed,
    required this.recentCommits,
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
  final List<String> remoteBranches;
  final List<QcGitTag> tags;
  final List<String> modified;
  final List<String> staged;
  final List<String> untracked;
  final List<String> conflicted;
  final Map<String, String> fileStatusCodes;
  final int trackedCount;
  final bool indexParsed;
  final String? remoteUrl;
  final String? userName;
  final String? userEmail;
  final List<QcGitCommit> recentCommits;
  final String? error;

  factory QcGitStatusFull.fromJson(Map<String, dynamic> j) {
    final rawCodes = j['file_status_codes'];
    final codes = <String, String>{};
    if (rawCodes is Map) {
      for (final e in rawCodes.entries) {
        codes[e.key.toString()] = e.value.toString();
      }
    }
    return QcGitStatusFull(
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
      remoteBranches: [
        for (final b in (j['remote_branches'] as List? ?? const []))
          b.toString(),
      ],
      tags: [
        for (final t in (j['tags'] as List? ?? const []))
          if (t is Map) QcGitTag.fromJson(Map<String, dynamic>.from(t)),
      ],
      modified: [
        for (final f in (j['modified'] as List? ?? const [])) f.toString(),
      ],
      staged: [
        for (final f in (j['staged'] as List? ?? const [])) f.toString(),
      ],
      untracked: [
        for (final f in (j['untracked'] as List? ?? const [])) f.toString(),
      ],
      conflicted: [
        for (final f in (j['conflicted'] as List? ?? const [])) f.toString(),
      ],
      fileStatusCodes: codes,
      trackedCount: (j['tracked_count'] as num?)?.toInt() ?? 0,
      indexParsed: j['index_parsed'] == true,
      remoteUrl: j['remote_url']?.toString(),
      userName: j['user_name']?.toString(),
      userEmail: j['user_email']?.toString(),
      recentCommits: [
        for (final c in (j['recent_commits'] as List? ?? const []))
          if (c is Map) QcGitCommit.fromJson(Map<String, dynamic>.from(c)),
      ],
      error: j['error']?.toString(),
    );
  }
}

class QcGitHeadBlob {
  const QcGitHeadBlob({
    required this.ok,
    required this.found,
    required this.isBinary,
    this.content,
    this.error,
  });

  final bool ok;
  final bool found;
  final bool isBinary;
  final String? content;
  final String? error;

  factory QcGitHeadBlob.fromJson(Map<String, dynamic> j) => QcGitHeadBlob(
    ok: j['ok'] == true,
    found: j['found'] == true,
    isBinary: j['is_binary'] == true,
    content: j['content'] as String?,
    error: j['error']?.toString(),
  );
}

// ── Smart Edit, Line Diff, Hunk Apply & Text Delta Patch ────────────────────

class QcSmartEditResult {
  const QcSmartEditResult({
    required this.ok,
    required this.appliedCount,
    required this.stages,
    this.updatedContent,
    this.error,
    this.closestHint,
  });

  final bool ok;
  final int appliedCount;
  final List<int> stages;
  final String? updatedContent;
  final String? error;
  final String? closestHint;

  factory QcSmartEditResult.fromJson(Map<String, dynamic> j) =>
      QcSmartEditResult(
        ok: j['ok'] == true,
        appliedCount: (j['applied_count'] as num?)?.toInt() ?? 0,
        stages: [
          for (final s in (j['stages'] as List? ?? const []))
            (s as num).toInt(),
        ],
        updatedContent: j['updated_content'] as String?,
        error: j['error']?.toString(),
        closestHint: j['closest_hint']?.toString(),
      );
}

class QcLineDiffEntry {
  const QcLineDiffEntry({
    required this.op,
    required this.text,
    this.oldLine,
    this.newLine,
  });

  /// `-1` = deleted, `0` = equal/context, `1` = inserted.
  final int op;
  final String text;
  final int? oldLine;
  final int? newLine;

  factory QcLineDiffEntry.fromJson(Map<String, dynamic> j) => QcLineDiffEntry(
    op: (j['op'] as num?)?.toInt() ?? 0,
    text: j['text']?.toString() ?? '',
    oldLine: (j['old_line'] as num?)?.toInt(),
    newLine: (j['new_line'] as num?)?.toInt(),
  );
}

class QcLineDiffResult {
  const QcLineDiffResult({
    required this.ok,
    required this.addedLines,
    required this.removedLines,
    required this.lines,
    required this.compactLines,
  });

  final bool ok;
  final int addedLines;
  final int removedLines;
  final List<QcLineDiffEntry> lines;
  final List<String> compactLines;

  factory QcLineDiffResult.fromJson(Map<String, dynamic> j) => QcLineDiffResult(
    ok: j['ok'] == true,
    addedLines: (j['added_lines'] as num?)?.toInt() ?? 0,
    removedLines: (j['removed_lines'] as num?)?.toInt() ?? 0,
    lines: [
      for (final l in (j['lines'] as List? ?? const []))
        if (l is Map) QcLineDiffEntry.fromJson(Map<String, dynamic>.from(l)),
    ],
    compactLines: [
      for (final s in (j['compact_lines'] as List? ?? const [])) s.toString(),
    ],
  );
}

class QcApplyHunkResult {
  const QcApplyHunkResult({
    required this.ok,
    required this.updatedOriginal,
    required this.updatedCurrent,
    this.error,
  });

  final bool ok;
  final String updatedOriginal;
  final String updatedCurrent;
  final String? error;

  factory QcApplyHunkResult.fromJson(Map<String, dynamic> j) =>
      QcApplyHunkResult(
        ok: j['ok'] == true,
        updatedOriginal: j['updated_original']?.toString() ?? '',
        updatedCurrent: j['updated_current']?.toString() ?? '',
        error: j['error']?.toString(),
      );
}

class QcTextPatchApplyResult {
  const QcTextPatchApplyResult({
    required this.ok,
    required this.text,
    this.error,
  });

  final bool ok;
  final String text;
  final String? error;

  factory QcTextPatchApplyResult.fromJson(Map<String, dynamic> j) =>
      QcTextPatchApplyResult(
        ok: j['ok'] == true,
        text: j['text']?.toString() ?? '',
        error: j['error']?.toString(),
      );
}

// ── Ropey Text Buffer Engine ────────────────────────────────────────────────

class QcRopeDocInfo {
  const QcRopeDocInfo({
    required this.ok,
    required this.docId,
    required this.lineCount,
    required this.charCount,
    required this.byteCount,
    this.error,
  });

  final bool ok;
  final int docId;
  final int lineCount;
  final int charCount;
  final int byteCount;
  final String? error;

  factory QcRopeDocInfo.fromJson(Map<String, dynamic> j) => QcRopeDocInfo(
    ok: j['ok'] == true,
    docId: (j['doc_id'] as num?)?.toInt() ?? 0,
    lineCount: (j['line_count'] as num?)?.toInt() ?? 0,
    charCount: (j['char_count'] as num?)?.toInt() ?? 0,
    byteCount: (j['byte_count'] as num?)?.toInt() ?? 0,
    error: j['error']?.toString(),
  );
}

class QcRopeSliceLinesResult {
  const QcRopeSliceLinesResult({
    required this.ok,
    required this.totalLines,
    required this.lines,
    this.error,
  });

  final bool ok;
  final int totalLines;
  final List<String> lines;
  final String? error;

  factory QcRopeSliceLinesResult.fromJson(Map<String, dynamic> j) =>
      QcRopeSliceLinesResult(
        ok: j['ok'] == true,
        totalLines: (j['total_lines'] as num?)?.toInt() ?? 0,
        lines: [
          for (final l in (j['lines'] as List? ?? const [])) l.toString(),
        ],
        error: j['error']?.toString(),
      );
}

class QcRopeFindMatch {
  const QcRopeFindMatch({
    required this.line,
    required this.col,
    required this.startChar,
    required this.endChar,
    required this.lineText,
  });

  final int line;
  final int col;
  final int startChar;
  final int endChar;
  final String lineText;

  factory QcRopeFindMatch.fromJson(Map<String, dynamic> j) => QcRopeFindMatch(
    line: (j['line'] as num?)?.toInt() ?? 0,
    col: (j['col'] as num?)?.toInt() ?? 0,
    startChar: (j['start_char'] as num?)?.toInt() ?? 0,
    endChar: (j['end_char'] as num?)?.toInt() ?? 0,
    lineText: j['line_text']?.toString() ?? '',
  );
}

class QcRopeFindResult {
  const QcRopeFindResult({
    required this.ok,
    required this.matches,
    required this.totalMatches,
    this.error,
  });

  final bool ok;
  final List<QcRopeFindMatch> matches;
  final int totalMatches;
  final String? error;

  factory QcRopeFindResult.fromJson(Map<String, dynamic> j) => QcRopeFindResult(
    ok: j['ok'] == true,
    matches: [
      for (final m in (j['matches'] as List? ?? const []))
        if (m is Map) QcRopeFindMatch.fromJson(Map<String, dynamic>.from(m)),
    ],
    totalMatches: (j['total_matches'] as num?)?.toInt() ?? 0,
    error: j['error']?.toString(),
  );
}

// ── Stage 2: Native Image Engine ────────────────────────────────────────────

class QcGeneratedAssetItem {
  const QcGeneratedAssetItem({
    required this.relativePath,
    required this.width,
    required this.height,
    required this.bytes,
  });

  final String relativePath;
  final int width;
  final int height;
  final int bytes;

  factory QcGeneratedAssetItem.fromJson(Map<String, dynamic> j) =>
      QcGeneratedAssetItem(
        relativePath: j['relative_path']?.toString() ?? '',
        width: (j['width'] as num?)?.toInt() ?? 0,
        height: (j['height'] as num?)?.toInt() ?? 0,
        bytes: (j['bytes'] as num?)?.toInt() ?? 0,
      );
}

class QcGenerateIconsResult {
  const QcGenerateIconsResult({
    required this.ok,
    required this.generated,
    required this.summary,
    this.error,
  });

  final bool ok;
  final List<QcGeneratedAssetItem> generated;
  final String summary;
  final String? error;

  factory QcGenerateIconsResult.fromJson(Map<String, dynamic> j) =>
      QcGenerateIconsResult(
        ok: j['ok'] == true,
        generated: [
          for (final g in (j['generated'] as List? ?? const []))
            if (g is Map)
              QcGeneratedAssetItem.fromJson(Map<String, dynamic>.from(g)),
        ],
        summary: j['summary']?.toString() ?? '',
        error: j['error']?.toString(),
      );
}

class QcImageOptimizeItem {
  const QcImageOptimizeItem({
    required this.relativePath,
    required this.beforeBytes,
    required this.afterBytes,
    required this.resized,
  });

  final String relativePath;
  final int beforeBytes;
  final int afterBytes;
  final bool resized;

  factory QcImageOptimizeItem.fromJson(Map<String, dynamic> j) =>
      QcImageOptimizeItem(
        relativePath: j['relative_path']?.toString() ?? '',
        beforeBytes: (j['before_bytes'] as num?)?.toInt() ?? 0,
        afterBytes: (j['after_bytes'] as num?)?.toInt() ?? 0,
        resized: j['resized'] == true,
      );
}

class QcImageOptimizeDirResult {
  const QcImageOptimizeDirResult({
    required this.ok,
    required this.items,
    required this.totalBeforeBytes,
    required this.totalAfterBytes,
    required this.dryRun,
    this.error,
  });

  final bool ok;
  final List<QcImageOptimizeItem> items;
  final int totalBeforeBytes;
  final int totalAfterBytes;
  final bool dryRun;
  final String? error;

  factory QcImageOptimizeDirResult.fromJson(Map<String, dynamic> j) =>
      QcImageOptimizeDirResult(
        ok: j['ok'] == true,
        items: [
          for (final it in (j['items'] as List? ?? const []))
            if (it is Map)
              QcImageOptimizeItem.fromJson(Map<String, dynamic>.from(it)),
        ],
        totalBeforeBytes: (j['total_before_bytes'] as num?)?.toInt() ?? 0,
        totalAfterBytes: (j['total_after_bytes'] as num?)?.toInt() ?? 0,
        dryRun: j['dry_run'] == true,
        error: j['error']?.toString(),
      );
}

class QcPaletteSwatch {
  const QcPaletteSwatch({
    required this.hex,
    required this.r,
    required this.g,
    required this.b,
    required this.ratio,
  });

  final String hex;
  final int r;
  final int g;
  final int b;
  final double ratio;

  factory QcPaletteSwatch.fromJson(Map<String, dynamic> j) => QcPaletteSwatch(
    hex: j['hex']?.toString() ?? '#000000',
    r: (j['r'] as num?)?.toInt() ?? 0,
    g: (j['g'] as num?)?.toInt() ?? 0,
    b: (j['b'] as num?)?.toInt() ?? 0,
    ratio: (j['ratio'] as num?)?.toDouble() ?? 0.0,
  );
}

class QcPaletteResult {
  const QcPaletteResult({
    required this.ok,
    required this.swatches,
    this.error,
  });

  final bool ok;
  final List<QcPaletteSwatch> swatches;
  final String? error;

  factory QcPaletteResult.fromJson(Map<String, dynamic> j) => QcPaletteResult(
    ok: j['ok'] == true,
    swatches: [
      for (final s in (j['swatches'] as List? ?? const []))
        if (s is Map) QcPaletteSwatch.fromJson(Map<String, dynamic>.from(s)),
    ],
    error: j['error']?.toString(),
  );
}

class QcPixelDiffFilesResult {
  const QcPixelDiffFilesResult({
    required this.ok,
    required this.width,
    required this.height,
    required this.changedPixels,
    required this.changedPercent,
    required this.meanAbsDelta,
    required this.identical,
    required this.sizeMismatch,
    required this.gridPercent,
    this.originalSize,
    this.bbox,
    this.diffOutPath,
    this.error,
  });

  final bool ok;
  final int width;
  final int height;
  final int changedPixels;
  final double changedPercent;
  final double meanAbsDelta;
  final bool identical;
  final bool sizeMismatch;
  final String? originalSize;
  final List<int>? bbox;
  final List<double> gridPercent;
  final String? diffOutPath;
  final String? error;

  factory QcPixelDiffFilesResult.fromJson(Map<String, dynamic> j) =>
      QcPixelDiffFilesResult(
        ok: j['ok'] == true,
        width: (j['width'] as num?)?.toInt() ?? 0,
        height: (j['height'] as num?)?.toInt() ?? 0,
        changedPixels: (j['changed_pixels'] as num?)?.toInt() ?? 0,
        changedPercent: (j['changed_percent'] as num?)?.toDouble() ?? 0.0,
        meanAbsDelta: (j['mean_abs_delta'] as num?)?.toDouble() ?? 0.0,
        identical: j['identical'] == true,
        sizeMismatch: j['size_mismatch'] == true,
        originalSize: j['original_size']?.toString(),
        bbox: (j['bbox'] as List?)?.map((e) => (e as num).toInt()).toList(),
        gridPercent: [
          for (final g in (j['grid_percent'] as List? ?? const []))
            (g as num).toDouble(),
        ],
        diffOutPath: j['diff_out_path']?.toString(),
        error: j['error']?.toString(),
      );
}

class QcGenerateArtworkResult {
  const QcGenerateArtworkResult({
    required this.ok,
    required this.outputPath,
    required this.width,
    required this.height,
    required this.bytes,
    this.error,
  });

  final bool ok;
  final String outputPath;
  final int width;
  final int height;
  final int bytes;
  final String? error;

  factory QcGenerateArtworkResult.fromJson(Map<String, dynamic> j) =>
      QcGenerateArtworkResult(
        ok: j['ok'] == true,
        outputPath: j['output_path']?.toString() ?? '',
        width: (j['width'] as num?)?.toInt() ?? 0,
        height: (j['height'] as num?)?.toInt() ?? 0,
        bytes: (j['bytes'] as num?)?.toInt() ?? 0,
        error: j['error']?.toString(),
      );
}

// ── Stage 2: ZIP List/Read, XZ/DEB Extract, Text Hashes ─────────────────────

class QcZipEntryInfo {
  const QcZipEntryInfo({
    required this.name,
    required this.size,
    required this.compressedSize,
    required this.isDir,
  });

  final String name;
  final int size;
  final int compressedSize;
  final bool isDir;

  factory QcZipEntryInfo.fromJson(Map<String, dynamic> j) => QcZipEntryInfo(
    name: j['name']?.toString() ?? '',
    size: (j['size'] as num?)?.toInt() ?? 0,
    compressedSize: (j['compressed_size'] as num?)?.toInt() ?? 0,
    isDir: j['is_dir'] == true,
  );
}

class QcZipListResult {
  const QcZipListResult({
    required this.ok,
    required this.entries,
    required this.totalUncompressed,
    required this.archiveBytes,
    this.error,
  });

  final bool ok;
  final List<QcZipEntryInfo> entries;
  final int totalUncompressed;
  final int archiveBytes;
  final String? error;

  factory QcZipListResult.fromJson(Map<String, dynamic> j) => QcZipListResult(
    ok: j['ok'] == true,
    entries: [
      for (final e in (j['entries'] as List? ?? const []))
        if (e is Map) QcZipEntryInfo.fromJson(Map<String, dynamic>.from(e)),
    ],
    totalUncompressed: (j['total_uncompressed'] as num?)?.toInt() ?? 0,
    archiveBytes: (j['archive_bytes'] as num?)?.toInt() ?? 0,
    error: j['error']?.toString(),
  );
}

class QcZipReadEntryResult {
  const QcZipReadEntryResult({
    required this.ok,
    required this.base64,
    required this.bytes,
    this.error,
  });

  final bool ok;
  final String base64;
  final int bytes;
  final String? error;

  factory QcZipReadEntryResult.fromJson(Map<String, dynamic> j) =>
      QcZipReadEntryResult(
        ok: j['ok'] == true,
        base64: j['base64']?.toString() ?? '',
        bytes: (j['bytes'] as num?)?.toInt() ?? 0,
        error: j['error']?.toString(),
      );
}

class QcTarXzExtractResult {
  const QcTarXzExtractResult({
    required this.ok,
    required this.extractedEntries,
    required this.extractedBytes,
    this.error,
  });

  final bool ok;
  final int extractedEntries;
  final int extractedBytes;
  final String? error;

  factory QcTarXzExtractResult.fromJson(Map<String, dynamic> j) =>
      QcTarXzExtractResult(
        ok: j['ok'] == true,
        extractedEntries: (j['extracted_entries'] as num?)?.toInt() ?? 0,
        extractedBytes: (j['extracted_bytes'] as num?)?.toInt() ?? 0,
        error: j['error']?.toString(),
      );
}

class QcHashTextResult {
  const QcHashTextResult({
    required this.ok,
    required this.md5,
    required this.sha1,
    required this.sha256,
  });

  final bool ok;
  final String md5;
  final String sha1;
  final String sha256;

  factory QcHashTextResult.fromJson(Map<String, dynamic> j) => QcHashTextResult(
    ok: j['ok'] == true,
    md5: j['md5']?.toString() ?? '',
    sha1: j['sha1']?.toString() ?? '',
    sha256: j['sha256']?.toString() ?? '',
  );
}

// ── Stage 2: SSE Parser & LSP Framer ────────────────────────────────────────

class QcSseToolCallDelta {
  const QcSseToolCallDelta({
    required this.index,
    this.id,
    this.name,
    this.argumentsDelta,
  });

  final int index;
  final String? id;
  final String? name;
  final String? argumentsDelta;

  factory QcSseToolCallDelta.fromJson(Map<String, dynamic> j) =>
      QcSseToolCallDelta(
        index: (j['index'] as num?)?.toInt() ?? 0,
        id: j['id']?.toString(),
        name: j['name']?.toString(),
        argumentsDelta: j['arguments_delta']?.toString(),
      );
}

class QcSseEvent {
  const QcSseEvent({
    required this.kind,
    this.text,
    this.toolCall,
    this.promptTokens,
    this.completionTokens,
    this.finishReason,
  });

  final String kind;
  final String? text;
  final QcSseToolCallDelta? toolCall;
  final int? promptTokens;
  final int? completionTokens;
  final String? finishReason;

  factory QcSseEvent.fromJson(Map<String, dynamic> j) => QcSseEvent(
    kind: j['kind']?.toString() ?? '',
    text: j['text']?.toString(),
    toolCall: j['tool_call'] is Map
        ? QcSseToolCallDelta.fromJson(
            Map<String, dynamic>.from(j['tool_call'] as Map),
          )
        : null,
    promptTokens: (j['prompt_tokens'] as num?)?.toInt(),
    completionTokens: (j['completion_tokens'] as num?)?.toInt(),
    finishReason: j['finish_reason']?.toString(),
  );
}

class QcSseParseResult {
  const QcSseParseResult({
    required this.ok,
    required this.events,
    required this.remainder,
  });

  final bool ok;
  final List<QcSseEvent> events;
  final String remainder;

  factory QcSseParseResult.fromJson(Map<String, dynamic> j) => QcSseParseResult(
    ok: j['ok'] == true,
    events: [
      for (final e in (j['events'] as List? ?? const []))
        if (e is Map) QcSseEvent.fromJson(Map<String, dynamic>.from(e)),
    ],
    remainder: j['remainder']?.toString() ?? '',
  );
}

class QcLspFrameResult {
  const QcLspFrameResult({
    required this.ok,
    required this.messages,
    required this.consumedBytes,
  });

  final bool ok;
  final List<String> messages;
  final int consumedBytes;

  factory QcLspFrameResult.fromJson(Map<String, dynamic> j) => QcLspFrameResult(
    ok: j['ok'] == true,
    messages: [
      for (final m in (j['messages'] as List? ?? const [])) m.toString(),
    ],
    consumedBytes: (j['consumed_bytes'] as num?)?.toInt() ?? 0,
  );
}

// ── Stage 2: Sandboxed WASM Plugin Runtime ──────────────────────────────────

class QcWasmExportInfo {
  const QcWasmExportInfo({required this.name, required this.kind});

  final String name;
  final String kind;

  factory QcWasmExportInfo.fromJson(Map<String, dynamic> j) => QcWasmExportInfo(
    name: j['name']?.toString() ?? '',
    kind: j['kind']?.toString() ?? '',
  );
}

class QcWasmImportInfo {
  const QcWasmImportInfo({
    required this.module,
    required this.name,
    required this.kind,
  });

  final String module;
  final String name;
  final String kind;

  factory QcWasmImportInfo.fromJson(Map<String, dynamic> j) => QcWasmImportInfo(
    module: j['module']?.toString() ?? '',
    name: j['name']?.toString() ?? '',
    kind: j['kind']?.toString() ?? '',
  );
}

class QcWasmInspectResult {
  const QcWasmInspectResult({
    required this.ok,
    required this.fileBytes,
    required this.exports,
    required this.imports,
    required this.hasQuantumAbi,
    this.error,
  });

  final bool ok;
  final int fileBytes;
  final List<QcWasmExportInfo> exports;
  final List<QcWasmImportInfo> imports;
  final bool hasQuantumAbi;
  final String? error;

  factory QcWasmInspectResult.fromJson(Map<String, dynamic> j) =>
      QcWasmInspectResult(
        ok: j['ok'] == true,
        fileBytes: (j['file_bytes'] as num?)?.toInt() ?? 0,
        exports: [
          for (final e in (j['exports'] as List? ?? const []))
            if (e is Map)
              QcWasmExportInfo.fromJson(Map<String, dynamic>.from(e)),
        ],
        imports: [
          for (final i in (j['imports'] as List? ?? const []))
            if (i is Map)
              QcWasmImportInfo.fromJson(Map<String, dynamic>.from(i)),
        ],
        hasQuantumAbi: j['has_quantum_abi'] == true,
        error: j['error']?.toString(),
      );
}

class QcWasmExecResult {
  const QcWasmExecResult({
    required this.ok,
    required this.output,
    required this.fuelConsumed,
    required this.elapsedMs,
    this.returnI64,
    this.error,
  });

  final bool ok;
  final String output;
  final int? returnI64;
  final int fuelConsumed;
  final int elapsedMs;
  final String? error;

  factory QcWasmExecResult.fromJson(Map<String, dynamic> j) => QcWasmExecResult(
    ok: j['ok'] == true,
    output: j['output']?.toString() ?? '',
    returnI64: (j['return_i64'] as num?)?.toInt(),
    fuelConsumed: (j['fuel_consumed'] as num?)?.toInt() ?? 0,
    elapsedMs: (j['elapsed_ms'] as num?)?.toInt() ?? 0,
    error: j['error']?.toString(),
  );
}

// ── Native Embedded Rust LLM Engine (`quantum_llm`) ─────────────────────────

class QcLlmStatus {
  const QcLlmStatus({
    required this.ok,
    required this.loaded,
    required this.modelPath,
    required this.modelName,
    required this.sizeBytes,
    required this.nParams,
    required this.nLayers,
    required this.nCtx,
    required this.nCtxTrain,
    required this.threads,
    required this.gpuLayers,
    required this.useMmap,
    required this.flashAttention,
    required this.kvCacheType,
    required this.cpuMoe,
    required this.generating,
    required this.tokensGenerated,
    required this.promptTokens,
    required this.tokensPerSec,
    required this.serverRunning,
    required this.serverPort,
    this.error,
  });

  final bool ok;
  final bool loaded;
  final String modelPath;
  final String modelName;
  final int sizeBytes;
  final int nParams;
  final int nLayers;
  final int nCtx;
  final int nCtxTrain;
  final int threads;
  final int gpuLayers;
  final bool useMmap;
  final bool flashAttention;
  final String kvCacheType;
  final bool cpuMoe;
  final bool generating;
  final int tokensGenerated;
  final int promptTokens;
  final double tokensPerSec;
  final bool serverRunning;
  final int serverPort;
  final String? error;

  factory QcLlmStatus.fromJson(Map<String, dynamic> j) => QcLlmStatus(
    ok: j['ok'] == true,
    loaded: j['loaded'] == true,
    modelPath: j['model_path']?.toString() ?? '',
    modelName: j['model_name']?.toString() ?? '',
    sizeBytes: (j['size_bytes'] as num?)?.toInt() ?? 0,
    nParams: (j['n_params'] as num?)?.toInt() ?? 0,
    nLayers: (j['n_layers'] as num?)?.toInt() ?? 0,
    nCtx: (j['n_ctx'] as num?)?.toInt() ?? 0,
    nCtxTrain: (j['n_ctx_train'] as num?)?.toInt() ?? 0,
    threads: (j['threads'] as num?)?.toInt() ?? 0,
    gpuLayers: (j['gpu_layers'] as num?)?.toInt() ?? 0,
    useMmap: j['use_mmap'] != false,
    flashAttention: j['flash_attention'] != false,
    kvCacheType: j['kv_cache_type']?.toString() ?? 'q8_0',
    cpuMoe: j['cpu_moe'] == true,
    generating: j['generating'] == true,
    tokensGenerated: (j['tokens_generated'] as num?)?.toInt() ?? 0,
    promptTokens: (j['prompt_tokens'] as num?)?.toInt() ?? 0,
    tokensPerSec: (j['tokens_per_sec'] as num?)?.toDouble() ?? 0.0,
    serverRunning: j['server_running'] == true,
    serverPort: (j['server_port'] as num?)?.toInt() ?? 0,
    error: j['error']?.toString(),
  );
}

class QcLlmStartGenResult {
  const QcLlmStartGenResult({
    required this.ok,
    required this.sessionId,
    this.error,
  });

  final bool ok;
  final int sessionId;
  final String? error;

  factory QcLlmStartGenResult.fromJson(Map<String, dynamic> j) =>
      QcLlmStartGenResult(
        ok: j['ok'] == true,
        sessionId: (j['session_id'] as num?)?.toInt() ?? 0,
        error: j['error']?.toString(),
      );
}

class QcLlmPollGenResult {
  const QcLlmPollGenResult({
    required this.ok,
    required this.sessionId,
    required this.delta,
    required this.done,
    required this.tokensGenerated,
    required this.promptTokens,
    required this.tokensPerSec,
    this.finishReason,
    this.error,
  });

  final bool ok;
  final int sessionId;
  final String delta;
  final bool done;
  final int tokensGenerated;
  final int promptTokens;
  final double tokensPerSec;
  final String? finishReason;
  final String? error;

  factory QcLlmPollGenResult.fromJson(Map<String, dynamic> j) =>
      QcLlmPollGenResult(
        ok: j['ok'] == true,
        sessionId: (j['session_id'] as num?)?.toInt() ?? 0,
        delta: j['delta']?.toString() ?? '',
        done: j['done'] == true,
        tokensGenerated: (j['tokens_generated'] as num?)?.toInt() ?? 0,
        promptTokens: (j['prompt_tokens'] as num?)?.toInt() ?? 0,
        tokensPerSec: (j['tokens_per_sec'] as num?)?.toDouble() ?? 0.0,
        finishReason: j['finish_reason']?.toString(),
        error: j['error']?.toString(),
      );
}

class QcLlmServerStatus {
  const QcLlmServerStatus({
    required this.ok,
    required this.running,
    required this.port,
    required this.baseUrl,
    this.error,
  });

  final bool ok;
  final bool running;
  final int port;
  final String baseUrl;
  final String? error;

  factory QcLlmServerStatus.fromJson(Map<String, dynamic> j) =>
      QcLlmServerStatus(
        ok: j['ok'] == true,
        running: j['running'] == true,
        port: (j['port'] as num?)?.toInt() ?? 0,
        baseUrl: j['base_url']?.toString() ?? '',
        error: j['error']?.toString(),
      );
}

import 'dart:typed_data';

import 'models.dart';

/// Web / non-FFI stub implementation — always returns `null` / `isAvailable = false`
/// so callers automatically use their pure-Dart fallback without breaking dart2js
/// or dart2wasm compilation.
class QuantumCoreBridge {
  QuantumCoreBridge._();

  static final QuantumCoreBridge instance = QuantumCoreBridge._();

  void configureLibraryPath(String? path) {}

  bool get isAvailable => false;

  String? get version => null;

  int createCancelToken() => 0;

  void cancelToken(int id) {}

  void freeCancelToken(int id) {}

  Future<QcGrepResult?> grep({
    required String workspace,
    required String query,
    bool isRegex = false,
    bool caseSensitive = false,
    bool wholeWord = false,
    String? directory,
    String? glob,
    int maxMatches = 5000,
    int maxFiles = 500,
    int cancelTokenId = 0,
  }) async => null;

  Future<QcGlobResult?> glob({
    required String workspace,
    required String pattern,
    String? directory,
    int maxResults = 1000,
    int cancelTokenId = 0,
  }) async => null;

  Future<QcDiskUsage?> diskUsage(
    String workspacePath, {
    int topFilesLimit = 10,
  }) async => null;

  Future<List<QcTodoItem>?> scanTodos(String workspacePath) async => null;

  Future<List<QcFuzzyHit>?> fuzzyMatch({
    required String query,
    required List<String> items,
    int limit = 50,
    bool caseSensitive = false,
  }) async => null;

  Future<QcOutlineResult?> outline(String filePath, {String? content}) async =>
      null;

  Future<List<QcSymbolBody>?> readSymbol(
    String filePath,
    String symbolName, {
    int maxLines = 250,
  }) async => null;

  Future<List<QcAstSymbol>?> indexWorkspaceSymbols({
    required String workspace,
    String query = '',
    String? kind,
    int limit = 40,
  }) async => null;

  List<QcDiagnostic>? diagnosticsSync(String filePath, String content) => null;

  Future<QcDiffResult?> diff({
    required String original,
    required String current,
    bool includeUnified = false,
    int contextLines = 3,
  }) async => null;

  List<Map<String, dynamic>>? parseVtBatchSync(Uint8List bytes) => null;

  Uint8List? parseVtBatchPackedSync(Uint8List bytes) => null;

  Future<QcSemanticSearchResult?> semanticSearch({
    required String workspace,
    required String query,
    int maxResults = 10,
  }) async => null;

  Future<QcRepoMapResult?> repoMap({
    required String workspace,
    String focus = '',
    int maxFiles = 30,
    int maxChars = 4000,
  }) async => null;

  Future<QcReplaceSymbolResult?> replaceSymbol({
    required String filePath,
    required String symbolName,
    required String replacement,
    bool dryRun = false,
  }) async => null;

  Future<QcSecurityAuditResult?> securityAudit(String workspacePath) async =>
      null;

  Future<QcCrashReport?> crashAnalyze({
    required String logText,
    String? packageName,
    int maxFindings = 6,
  }) async => null;

  QcAxmlManifest? parseAxmlSync(Uint8List bytes) => null;

  Future<({QcPixelDiffStats stats, Uint8List? diffRgba})?> pixelDiffRgba({
    required Uint8List beforeRgba,
    required Uint8List afterRgba,
    required int width,
    required int height,
    int threshold = 24,
    bool buildDiffRgba = true,
  }) async => null;

  Future<QcGitFastInfo?> gitFastInfo(String workspacePath) async => null;

  Future<List<QcAdbDevice>?> adbDevices({
    String host = '127.0.0.1',
    int port = 5037,
    int timeoutMs = 3000,
  }) async => null;

  Future<QcAdbCommandResult?> adbConnect(
    String target, {
    String host = '127.0.0.1',
    int port = 5037,
    int timeoutMs = 8000,
  }) async => null;

  Future<QcAdbCommandResult?> adbDisconnect(
    String target, {
    String host = '127.0.0.1',
    int port = 5037,
    int timeoutMs = 3000,
  }) async => null;

  Future<QcAdbCommandResult?> adbShell({
    required String serial,
    required String command,
    String host = '127.0.0.1',
    int port = 5037,
    int timeoutMs = 8000,
    int maxBytes = 1048576,
  }) async => null;

  Future<QcAdbCommandResult?> adbLogcat({
    required String serial,
    int lines = 120,
    String filter = '',
    String host = '127.0.0.1',
    int port = 5037,
    int timeoutMs = 6000,
  }) async => null;

  Future<QcAdbCommandResult?> adbUiDump({
    required String serial,
    String host = '127.0.0.1',
    int port = 5037,
    int timeoutMs = 12000,
  }) async => null;

  Future<Uint8List?> adbScreencapPng({
    required String serial,
    String host = '127.0.0.1',
    int port = 5037,
    int timeoutMs = 5000,
  }) async => null;

  Uint32List? highlightLinePackedSync(String langId, String line) => null;

  Future<QcSysmonSnapshot?> sysmonSnapshot({bool includeAll = false}) async =>
      null;

  Future<QcClusterScanResult?> clusterScanLan({
    String subnetPrefix = '',
    int rpcPort = 50052,
    int llamaPort = 8080,
    int timeoutMs = 200,
    List<String> extraHosts = const [],
  }) async => null;

  // ── Compressed Atomic KV Storage (.qdb) ───────────────────────────────────

  Future<QcKvPutResult?> kvPut({
    required String dir,
    required String key,
    required String value,
  }) async => null;

  Future<QcKvGetResult?> kvGet({
    required String dir,
    required String key,
  }) async => null;

  Future<QcKvDeleteResult?> kvDelete({
    required String dir,
    required String key,
  }) async => null;

  Future<QcKvListResult?> kvList(String dir) async => null;

  // ── Native Archive, Fast Dir Listing & SHA-256 ────────────────────────────

  Future<QcListDirResult?> listDir({
    required String path,
    String sortBy = 'name',
    bool includeHidden = true,
  }) async => null;

  Future<QcZipCreateResult?> zipCreate({
    required List<String> sources,
    required String outputZip,
    String? baseDir,
    List<String> excludeDirs = const [],
    List<String> excludeRelPaths = const [],
    int? maxSingleFileBytes,
    int? compressionLevel,
  }) async => null;

  Future<QcZipExtractResult?> zipExtract({
    required String zipPath,
    required String targetDir,
    List<String> stripSingleRootIfMatches = const [],
  }) async => null;

  Future<QcTarExtractResult?> tarExtract({
    required String archivePath,
    required String targetDir,
    bool? gzip,
  }) async => null;

  Future<QcSha256Result?> sha256File(String filePath) async => null;

  // ── Pure-Rust Git Engine ──────────────────────────────────────────────────

  Future<QcGitStatusFull?> gitStatusFull(String workspacePath) async => null;

  Future<QcGitHeadBlob?> gitHeadBlob({
    required String workspace,
    required String relPath,
  }) async => null;

  // ── Smart Edit, Line Diff, Hunk Apply & Text Delta Patch ──────────────────

  Future<QcSmartEditResult?> smartEdit({
    required String content,
    required List<({String oldText, String newText})> edits,
  }) async => null;

  QcLineDiffResult? lineDiffSync({
    required String original,
    required String current,
    bool compact = false,
    int maxLines = 50000,
    int contextLines = 2,
  }) => null;

  Future<QcLineDiffResult?> lineDiff({
    required String original,
    required String current,
    bool compact = false,
    int maxLines = 50000,
    int contextLines = 2,
  }) async => null;

  QcApplyHunkResult? applyHunkSync({
    required String original,
    required String current,
    required int hunkIndex,
    required bool keep,
  }) => null;

  String? textPatchMakeSync({
    required String oldText,
    required String newText,
  }) => null;

  QcTextPatchApplyResult? textPatchApplySync({
    required String baseText,
    required String patch,
  }) => null;

  // ── Ropey Text Buffer Engine ──────────────────────────────────────────────

  QcRopeDocInfo? ropeOpenSync({String? text, String? filePath}) => null;

  QcRopeDocInfo? ropeEditSync({
    required int docId,
    required int startChar,
    required int endChar,
    required String replacement,
  }) => null;

  QcRopeSliceLinesResult? ropeSliceLinesSync({
    required int docId,
    required int startLine,
    required int lineCount,
  }) => null;

  QcRopeFindResult? ropeFindSync({
    required int docId,
    required String query,
    bool caseSensitive = false,
    int maxMatches = 500,
  }) => null;

  Uint32List? ropeFindPackedSync({
    required int docId,
    required String query,
    bool caseSensitive = false,
    int maxMatches = 5000,
  }) => null;

  void ropeClose(int docId) {}

  // ── Stage 2: Native Image Engine ──────────────────────────────────────────

  Future<QcGenerateIconsResult?> imageGenerateIcons({
    required String sourceImagePath,
    required String workspacePath,
    bool androidMipmaps = true,
    bool webFavicons = true,
  }) async => null;

  Future<QcImageOptimizeDirResult?> imageOptimizeDir({
    required String workspacePath,
    int jpegQuality = 82,
    int maxDimension = 1920,
    bool dryRun = false,
  }) async => null;

  Future<QcPaletteResult?> imagePalette({
    required String imagePath,
    int maxColors = 6,
  }) async => null;

  Future<QcPixelDiffFilesResult?> imagePixelDiffFiles({
    required String beforePath,
    required String afterPath,
    String? diffOutPath,
    int threshold = 24,
  }) async => null;

  Future<QcGenerateArtworkResult?> imageGenerateArtwork({
    required String prompt,
    String aspectRatio = '1:1',
    required String outputPath,
  }) async => null;

  // ── Stage 2: ZIP List/Read, XZ/DEB Extract, Text Hashes ───────────────────

  Future<QcZipListResult?> zipList(String zipPath) async => null;

  QcZipListResult? zipListSync(String zipPath) => null;

  Future<QcZipReadEntryResult?> zipReadEntry({
    required String zipPath,
    required String entryName,
    int maxBytes = 8 * 1024 * 1024,
  }) async => null;

  Future<QcTarXzExtractResult?> tarXzExtract({
    required String archivePath,
    required String targetDir,
    String? prefixFilter,
    String? prependPrefix,
    bool isDeb = false,
  }) async => null;

  QcHashTextResult? hashTextSync(String text) => null;

  // ── Stage 2: Protocol Parsers (SSE + LSP/MCP Framer) ──────────────────────

  QcSseParseResult? sseParseSync({
    required String chunk,
    String carry = '',
  }) => null;

  QcLspFrameResult? lspFrameExtractSync(Uint8List bytes) => null;

  // ── Stage 2: Sandboxed WASM Plugin Runtime ────────────────────────────────

  Future<QcWasmInspectResult?> wasmInspect(String wasmPath) async => null;

  Future<QcWasmExecResult?> wasmExec({
    required String wasmPath,
    required String function,
    String inputJson = '',
    List<int> argsI32 = const [],
    int maxFuel = 10000000,
  }) async => null;

  // ── Project Knowledge Graph ───────────────────────────────────────────────

  Future<QcProjectGraphResult?> refreshProjectGraph({
    required String workspace,
    int maxFiles = 1200,
    int maxDepth = 8,
    bool includeRecords = true,
    bool persist = true,
    bool forceClearCache = false,
  }) async => null;

  // ── Zero-JSON Binary Grep ─────────────────────────────────────────────────

  Future<QcGrepResult?> grepPacked({
    required String workspace,
    required String query,
    bool isRegex = false,
    bool caseSensitive = false,
    bool wholeWord = false,
    String? directory,
    String? glob,
    int maxMatches = 5000,
    int maxFiles = 500,
    int cancelTokenId = 0,
  }) async => null;

  // ── Native Rust VT100/ANSI Screen Grid ────────────────────────────────────

  int? vtGridCreate({required int rows, required int cols}) => null;

  void vtGridWrite(int gridId, Uint8List bytes) {}

  void vtGridResize(int gridId, {required int rows, required int cols}) {}

  Uint32List? vtGridTakeDirtyPacked(int gridId) => null;

  void vtGridFree(int gridId) {}

  String? vtGridSnapshotText(int gridId) => null;

  int vtGridScrollbackLen(int gridId) => 0;

  bool vtGridIsAltScreen(int gridId) => false;

  // ── True Zero-Copy SIMD Rope Search ───────────────────────────────────────

  Uint32List? ropeFindPackedZcSync({
    required int docId,
    required String query,
    bool caseSensitive = false,
    int maxMatches = 5000,
  }) => null;

  // ── Embedded Pure-Rust ACID B-tree Database (redb) ────────────────────────

  bool redbPutSync({
    required String dbPath,
    required String key,
    required String value,
  }) => false;

  String? redbGetSync({
    required String dbPath,
    required String key,
  }) => null;

  bool redbDeleteSync({
    required String dbPath,
    required String key,
  }) => false;

  List<String>? redbListSync({
    required String dbPath,
    String prefix = '',
    int limit = 200,
  }) => null;

  Future<bool> redbPut({
    required String dbPath,
    required String key,
    required String value,
  }) async => false;

  Future<String?> redbGet({
    required String dbPath,
    required String key,
  }) async => null;

  Future<bool> redbDelete({
    required String dbPath,
    required String key,
  }) async => false;

  Future<List<String>?> redbList({
    required String dbPath,
    String prefix = '',
    int limit = 200,
  }) async => null;

  // ── Virtual 1M+ Token Infinite Context Engine ─────────────────────────────

  Future<Map<String, dynamic>?> infiniteCtxRemember({
    required String dbPath,
    required String workspace,
    String kind = 'note',
    required String text,
  }) async => null;

  Future<Map<String, dynamic>?> infiniteCtxQuery({
    required String dbPath,
    required String workspace,
    required String query,
    int maxTokens = 1400,
    int maxMemories = 6,
    int maxCodeHits = 12,
  }) async => null;

  Future<Map<String, dynamic>?> infiniteCtxStats({
    required String dbPath,
    String workspace = '',
  }) async => null;
}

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
}

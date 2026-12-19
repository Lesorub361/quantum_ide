import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'bindings.g.dart';
import 'models.dart';

/// Opens `libquantum_core` dynamically across Android, Linux, Windows, macOS,
/// and iOS. Returns `null` if the native library is not bundled (e.g. during
/// pure-Dart unit tests), allowing callers to seamlessly use Dart fallbacks.
ffi.DynamicLibrary? _openLibrary({String? overridePath}) {
  final candidates = <String>[
    if (overridePath != null && overridePath.isNotEmpty) overridePath,
  ];
  if (Platform.isAndroid || Platform.isLinux) {
    candidates.addAll([
      'libquantum_core.so',
      '${File(Platform.resolvedExecutable).parent.path}/lib/libquantum_core.so',
      '${Directory.current.path}/rust/quantum_core/target/release/libquantum_core.so',
    ]);
  } else if (Platform.isMacOS) {
    candidates.addAll([
      'libquantum_core.dylib',
      '${File(Platform.resolvedExecutable).parent.path}/../Frameworks/libquantum_core.dylib',
      '${Directory.current.path}/rust/quantum_core/target/release/libquantum_core.dylib',
    ]);
  } else if (Platform.isWindows) {
    candidates.addAll([
      'quantum_core.dll',
      '${File(Platform.resolvedExecutable).parent.path}\\quantum_core.dll',
      '${Directory.current.path}\\rust\\quantum_core\\target\\release\\quantum_core.dll',
    ]);
  } else if (Platform.isIOS) {
    try {
      final proc = ffi.DynamicLibrary.process();
      proc.lookup<ffi.Void>('qc_version');
      return proc;
    } catch (_) {
      candidates.addAll([
        'libquantum_core.dylib',
        '${File(Platform.resolvedExecutable).parent.path}/Frameworks/libquantum_core.dylib',
      ]);
    }
  }

  for (final path in candidates) {
    try {
      final lib = ffi.DynamicLibrary.open(path);
      lib.lookup<ffi.Void>('qc_version');
      return lib;
    } catch (_) {}
  }
  return null;
}

class QuantumCoreBridge {
  QuantumCoreBridge._();

  static final QuantumCoreBridge instance = QuantumCoreBridge._();

  String? _overrideLibraryPath;
  QuantumCoreBindings? _bindings;
  bool _probed = false;

  /// Optional explicit `.so` / `.dylib` / `.dll` path (useful in tests/dev).
  void configureLibraryPath(String? path) {
    _overrideLibraryPath = path;
    _bindings = null;
    _probed = false;
  }

  QuantumCoreBindings? _ensureBindings() {
    if (!_probed) {
      _probed = true;
      final lib = _openLibrary(overridePath: _overrideLibraryPath);
      if (lib != null) {
        _bindings = QuantumCoreBindings(lib);
      }
    }
    return _bindings;
  }

  bool get isAvailable => _ensureBindings() != null;

  String? get version {
    final b = _ensureBindings();
    if (b == null) return null;
    final ptr = b.qc_version();
    if (ptr == ffi.nullptr) return null;
    try {
      return ptr.cast<Utf8>().toDartString();
    } finally {
      b.qc_free_string(ptr);
    }
  }

  int createCancelToken() => _ensureBindings()?.qc_cancel_token_new() ?? 0;

  void cancelToken(int id) {
    if (id != 0) _ensureBindings()?.qc_cancel_token_cancel(id);
  }

  void freeCancelToken(int id) {
    if (id != 0) _ensureBindings()?.qc_cancel_token_free(id);
  }

  static String? _callOneArg(
    String? overridePath,
    String arg,
    ffi.Pointer<ffi.Char> Function(QuantumCoreBindings, ffi.Pointer<ffi.Char>) fn,
  ) {
    final lib = _openLibrary(overridePath: overridePath);
    if (lib == null) return null;
    final b = QuantumCoreBindings(lib);
    final argPtr = arg.toNativeUtf8().cast<ffi.Char>();
    try {
      final outPtr = fn(b, argPtr);
      if (outPtr == ffi.nullptr) return null;
      try {
        return outPtr.cast<Utf8>().toDartString();
      } finally {
        b.qc_free_string(outPtr);
      }
    } finally {
      calloc.free(argPtr);
    }
  }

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
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'workspace': workspace,
      'query': query,
      'is_regex': isRegex,
      'case_sensitive': caseSensitive,
      'whole_word': wholeWord,
      if (directory != null) 'directory': directory,
      if (glob != null) 'glob': glob,
      'max_matches': maxMatches,
      'max_files': maxFiles,
    });
    final libPath = _overrideLibraryPath;
    final raw = await Isolate.run(
      () => _callOneArg(
        libPath,
        payload,
        (b, p) => b.qc_grep_json(p, cancelTokenId),
      ),
    );
    if (raw == null) return null;
    return QcGrepResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<QcGlobResult?> glob({
    required String workspace,
    required String pattern,
    String? directory,
    int maxResults = 1000,
    int cancelTokenId = 0,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'workspace': workspace,
      'pattern': pattern,
      if (directory != null) 'directory': directory,
      'max_results': maxResults,
    });
    final libPath = _overrideLibraryPath;
    final raw = await Isolate.run(
      () => _callOneArg(
        libPath,
        payload,
        (b, p) => b.qc_glob_json(p, cancelTokenId),
      ),
    );
    if (raw == null) return null;
    return QcGlobResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<QcDiskUsage?> diskUsage(
    String workspacePath, {
    int topFilesLimit = 10,
  }) async {
    if (!isAvailable) return null;
    final libPath = _overrideLibraryPath;
    final raw = await Isolate.run(
      () => _callOneArg(
        libPath,
        workspacePath,
        (b, p) => b.qc_disk_usage_json(p, topFilesLimit),
      ),
    );
    if (raw == null) return null;
    return QcDiskUsage.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<List<QcTodoItem>?> scanTodos(String workspacePath) async {
    if (!isAvailable) return null;
    final libPath = _overrideLibraryPath;
    final raw = await Isolate.run(
      () => _callOneArg(libPath, workspacePath, (b, p) => b.qc_todo_scan_json(p)),
    );
    if (raw == null) return null;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    if (j['ok'] != true) return null;
    return [
      for (final item in (j['items'] as List? ?? const []))
        if (item is Map) QcTodoItem.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  Future<List<QcFuzzyHit>?> fuzzyMatch({
    required String query,
    required List<String> items,
    int limit = 50,
    bool caseSensitive = false,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'query': query,
      'items': items,
      'limit': limit,
      'case_sensitive': caseSensitive,
    });
    final libPath = _overrideLibraryPath;
    final raw = items.length > 500
        ? await Isolate.run(
            () => _callOneArg(
              libPath,
              payload,
              (b, p) => b.qc_fuzzy_match_json(p),
            ),
          )
        : _callOneArg(libPath, payload, (b, p) => b.qc_fuzzy_match_json(p));
    if (raw == null) return null;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    if (j['ok'] != true) return null;
    return [
      for (final hit in (j['hits'] as List? ?? const []))
        if (hit is Map) QcFuzzyHit.fromJson(Map<String, dynamic>.from(hit)),
    ];
  }

  Future<QcOutlineResult?> outline(String filePath, {String? content}) async {
    if (!isAvailable) return null;
    final libPath = _overrideLibraryPath;
    final raw = await Isolate.run(() {
      final lib = _openLibrary(overridePath: libPath);
      if (lib == null) return null;
      final b = QuantumCoreBindings(lib);
      final pathPtr = filePath.toNativeUtf8().cast<ffi.Char>();
      final contentPtr = content == null
          ? ffi.nullptr
          : content.toNativeUtf8().cast<ffi.Char>();
      try {
        final outPtr = b.qc_outline_json(pathPtr, contentPtr);
        if (outPtr == ffi.nullptr) return null;
        try {
          return outPtr.cast<Utf8>().toDartString();
        } finally {
          b.qc_free_string(outPtr);
        }
      } finally {
        calloc.free(pathPtr);
        if (contentPtr != ffi.nullptr) calloc.free(contentPtr);
      }
    });
    if (raw == null) return null;
    return QcOutlineResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<List<QcSymbolBody>?> readSymbol(
    String filePath,
    String symbolName, {
    int maxLines = 250,
  }) async {
    if (!isAvailable) return null;
    final libPath = _overrideLibraryPath;
    final raw = await Isolate.run(() {
      final lib = _openLibrary(overridePath: libPath);
      if (lib == null) return null;
      final b = QuantumCoreBindings(lib);
      final pathPtr = filePath.toNativeUtf8().cast<ffi.Char>();
      final symPtr = symbolName.toNativeUtf8().cast<ffi.Char>();
      try {
        final outPtr = b.qc_read_symbol_json(pathPtr, symPtr, maxLines);
        if (outPtr == ffi.nullptr) return null;
        try {
          return outPtr.cast<Utf8>().toDartString();
        } finally {
          b.qc_free_string(outPtr);
        }
      } finally {
        calloc.free(pathPtr);
        calloc.free(symPtr);
      }
    });
    if (raw == null) return null;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    if (j['ok'] != true) return null;
    return [
      for (final m in (j['matches'] as List? ?? const []))
        if (m is Map) QcSymbolBody.fromJson(Map<String, dynamic>.from(m)),
    ];
  }

  Future<List<QcAstSymbol>?> indexWorkspaceSymbols({
    required String workspace,
    String query = '',
    String? kind,
    int limit = 40,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'workspace': workspace,
      'query': query,
      if (kind != null) 'kind': kind,
      'limit': limit,
    });
    final libPath = _overrideLibraryPath;
    final raw = await Isolate.run(
      () => _callOneArg(
        libPath,
        payload,
        (b, p) => b.qc_index_workspace_symbols_json(p),
      ),
    );
    if (raw == null) return null;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    if (j['ok'] != true) return null;
    return [
      for (final s in (j['symbols'] as List? ?? const []))
        if (s is Map) QcAstSymbol.fromJson(Map<String, dynamic>.from(s)),
    ];
  }

  /// Synchronous ultra-fast lexical/structural diagnostics (<1ms per file).
  List<QcDiagnostic>? diagnosticsSync(String filePath, String content) {
    final b = _ensureBindings();
    if (b == null) return null;
    final pathPtr = filePath.toNativeUtf8().cast<ffi.Char>();
    final contentPtr = content.toNativeUtf8().cast<ffi.Char>();
    try {
      final outPtr = b.qc_diagnostics_json(pathPtr, contentPtr);
      if (outPtr == ffi.nullptr) return null;
      final raw = outPtr.cast<Utf8>().toDartString();
      b.qc_free_string(outPtr);
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['ok'] != true) return null;
      return [
        for (final d in (j['diagnostics'] as List? ?? const []))
          if (d is Map) QcDiagnostic.fromJson(Map<String, dynamic>.from(d)),
      ];
    } finally {
      calloc.free(pathPtr);
      calloc.free(contentPtr);
    }
  }

  Future<QcDiffResult?> diff({
    required String original,
    required String current,
    bool includeUnified = false,
    int contextLines = 3,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'original': original,
      'current': current,
      'include_unified': includeUnified,
      'context_lines': contextLines,
    });
    final libPath = _overrideLibraryPath;
    final raw = (original.length + current.length) > 16000
        ? await Isolate.run(
            () => _callOneArg(libPath, payload, (b, p) => b.qc_diff_json(p)),
          )
        : _callOneArg(libPath, payload, (b, p) => b.qc_diff_json(p));
    if (raw == null) return null;
    return QcDiffResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  List<Map<String, dynamic>>? parseVtBatchSync(Uint8List bytes) {
    final b = _ensureBindings();
    if (b == null || bytes.isEmpty) return null;
    final ptr = calloc<ffi.Uint8>(bytes.length);
    try {
      ptr.asTypedList(bytes.length).setAll(0, bytes);
      final outPtr = b.qc_vt_parse_batch_json(ptr, bytes.length);
      if (outPtr == ffi.nullptr) return null;
      final raw = outPtr.cast<Utf8>().toDartString();
      b.qc_free_string(outPtr);
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['ok'] != true) return null;
      return [
        for (final op in (j['ops'] as List? ?? const []))
          if (op is Map) Map<String, dynamic>.from(op),
      ];
    } finally {
      calloc.free(ptr);
    }
  }

  Future<QcSemanticSearchResult?> semanticSearch({
    required String workspace,
    required String query,
    int maxResults = 10,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'workspace': workspace,
      'query': query,
      'max_results': maxResults,
    });
    final libPath = _overrideLibraryPath;
    final raw = await Isolate.run(
      () => _callOneArg(
        libPath,
        payload,
        (b, p) => b.qc_semantic_search_json(p),
      ),
    );
    if (raw == null) return null;
    return QcSemanticSearchResult.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }

  Future<QcRepoMapResult?> repoMap({
    required String workspace,
    String focus = '',
    int maxFiles = 30,
    int maxChars = 4000,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'workspace': workspace,
      'focus': focus,
      'max_files': maxFiles,
      'max_chars': maxChars,
    });
    final libPath = _overrideLibraryPath;
    final raw = await Isolate.run(
      () => _callOneArg(libPath, payload, (b, p) => b.qc_repo_map_json(p)),
    );
    if (raw == null) return null;
    return QcRepoMapResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<QcReplaceSymbolResult?> replaceSymbol({
    required String filePath,
    required String symbolName,
    required String replacement,
    bool dryRun = false,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'file_path': filePath,
      'symbol_name': symbolName,
      'replacement': replacement,
      'dry_run': dryRun,
    });
    final libPath = _overrideLibraryPath;
    final raw = await Isolate.run(
      () => _callOneArg(
        libPath,
        payload,
        (b, p) => b.qc_replace_symbol_json(p),
      ),
    );
    if (raw == null) return null;
    return QcReplaceSymbolResult.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }

  Future<QcSecurityAuditResult?> securityAudit(String workspacePath) async {
    if (!isAvailable) return null;
    final libPath = _overrideLibraryPath;
    final raw = await Isolate.run(
      () => _callOneArg(
        libPath,
        workspacePath,
        (b, p) => b.qc_security_audit_json(p),
      ),
    );
    if (raw == null) return null;
    return QcSecurityAuditResult.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }

  Future<QcCrashReport?> crashAnalyze({
    required String logText,
    String? packageName,
    int maxFindings = 6,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'log_text': logText,
      if (packageName != null && packageName.isNotEmpty)
        'package_name': packageName,
      'max_findings': maxFindings,
    });
    final libPath = _overrideLibraryPath;
    final raw = await Isolate.run(
      () =>
          _callOneArg(libPath, payload, (b, p) => b.qc_crash_analyze_json(p)),
    );
    if (raw == null) return null;
    return QcCrashReport.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  QcAxmlManifest? parseAxmlSync(Uint8List bytes) {
    final b = _ensureBindings();
    if (b == null || bytes.isEmpty) return null;
    final ptr = calloc<ffi.Uint8>(bytes.length);
    try {
      ptr.asTypedList(bytes.length).setAll(0, bytes);
      final outPtr = b.qc_axml_parse_json(ptr, bytes.length);
      if (outPtr == ffi.nullptr) return null;
      final raw = outPtr.cast<Utf8>().toDartString();
      b.qc_free_string(outPtr);
      return QcAxmlManifest.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } finally {
      calloc.free(ptr);
    }
  }

  Future<({QcPixelDiffStats stats, Uint8List? diffRgba})?> pixelDiffRgba({
    required Uint8List beforeRgba,
    required Uint8List afterRgba,
    required int width,
    required int height,
    int threshold = 24,
    bool buildDiffRgba = true,
  }) async {
    if (!isAvailable) return null;
    final expected = width * height * 4;
    if (expected <= 0 ||
        beforeRgba.length != expected ||
        afterRgba.length != expected) {
      return null;
    }
    final libPath = _overrideLibraryPath;
    return Isolate.run(() {
      final lib = _openLibrary(overridePath: libPath);
      if (lib == null) return null;
      final b = QuantumCoreBindings(lib);
      final bPtr = calloc<ffi.Uint8>(expected);
      final aPtr = calloc<ffi.Uint8>(expected);
      final outPtr = buildDiffRgba ? calloc<ffi.Uint8>(expected) : ffi.nullptr;
      try {
        bPtr.asTypedList(expected).setAll(0, beforeRgba);
        aPtr.asTypedList(expected).setAll(0, afterRgba);
        final jsonPtr = b.qc_pixel_diff_rgba_json(
          bPtr,
          aPtr,
          width,
          height,
          threshold.clamp(0, 255),
          outPtr,
        );
        if (jsonPtr == ffi.nullptr) return null;
        final raw = jsonPtr.cast<Utf8>().toDartString();
        b.qc_free_string(jsonPtr);
        final stats = QcPixelDiffStats.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        Uint8List? diffBytes;
        if (buildDiffRgba && outPtr != ffi.nullptr) {
          diffBytes = Uint8List.fromList(outPtr.asTypedList(expected));
        }
        return (stats: stats, diffRgba: diffBytes);
      } finally {
        calloc.free(bPtr);
        calloc.free(aPtr);
        if (outPtr != ffi.nullptr) calloc.free(outPtr);
      }
    });
  }

  Future<QcGitFastInfo?> gitFastInfo(String workspacePath) async {
    if (!isAvailable) return null;
    final libPath = _overrideLibraryPath;
    final raw = await Isolate.run(
      () => _callOneArg(
        libPath,
        workspacePath,
        (b, p) => b.qc_git_fast_info_json(p),
      ),
    );
    if (raw == null) return null;
    return QcGitFastInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<QcAdbCommandResult?> _adbCommand(Map<String, dynamic> payload) async {
    if (!isAvailable) return null;
    final libPath = _overrideLibraryPath;
    final reqJson = jsonEncode(payload);
    final raw = await Isolate.run(
      () => _callOneArg(libPath, reqJson, (b, p) => b.qc_adb_command_json(p)),
    );
    if (raw == null) return null;
    return QcAdbCommandResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<List<QcAdbDevice>?> adbDevices({
    String host = '127.0.0.1',
    int port = 5037,
    int timeoutMs = 3000,
  }) async {
    final res = await _adbCommand({
      'action': 'devices',
      'host': host,
      'port': port,
      'timeout_ms': timeoutMs,
    });
    if (res == null || !res.ok) return null;
    return res.devices;
  }

  Future<QcAdbCommandResult?> adbConnect(
    String target, {
    String host = '127.0.0.1',
    int port = 5037,
    int timeoutMs = 8000,
  }) => _adbCommand({
    'action': 'connect',
    'host': host,
    'port': port,
    'target': target,
    'timeout_ms': timeoutMs,
  });

  Future<QcAdbCommandResult?> adbDisconnect(
    String target, {
    String host = '127.0.0.1',
    int port = 5037,
    int timeoutMs = 3000,
  }) => _adbCommand({
    'action': 'disconnect',
    'host': host,
    'port': port,
    'target': target,
    'timeout_ms': timeoutMs,
  });

  Future<QcAdbCommandResult?> adbShell({
    required String serial,
    required String command,
    String host = '127.0.0.1',
    int port = 5037,
    int timeoutMs = 8000,
    int maxBytes = 1048576,
  }) => _adbCommand({
    'action': 'shell',
    'host': host,
    'port': port,
    'serial': serial,
    'command': command,
    'timeout_ms': timeoutMs,
    'max_bytes': maxBytes,
  });

  Future<QcAdbCommandResult?> adbLogcat({
    required String serial,
    int lines = 120,
    String filter = '',
    String host = '127.0.0.1',
    int port = 5037,
    int timeoutMs = 6000,
  }) => _adbCommand({
    'action': 'logcat',
    'host': host,
    'port': port,
    'serial': serial,
    'lines': lines,
    'filter': filter,
    'timeout_ms': timeoutMs,
  });

  Future<QcAdbCommandResult?> adbUiDump({
    required String serial,
    String host = '127.0.0.1',
    int port = 5037,
    int timeoutMs = 12000,
  }) => _adbCommand({
    'action': 'ui_dump',
    'host': host,
    'port': port,
    'serial': serial,
    'timeout_ms': timeoutMs,
  });

  Future<Uint8List?> adbScreencapPng({
    required String serial,
    String host = '127.0.0.1',
    int port = 5037,
    int timeoutMs = 5000,
  }) async {
    if (!isAvailable) return null;
    final libPath = _overrideLibraryPath;
    return Isolate.run(() {
      final lib = _openLibrary(overridePath: libPath);
      if (lib == null) return null;
      final b = QuantumCoreBindings(lib);
      final serialPtr = serial.toNativeUtf8().cast<ffi.Char>();
      final hostPtr = host.toNativeUtf8().cast<ffi.Char>();
      final lenPtr = calloc<ffi.Size>();
      ffi.Pointer<ffi.Uint8> outPtr = ffi.nullptr;
      try {
        outPtr = b.qc_adb_screencap_png(serialPtr, hostPtr, port, timeoutMs, lenPtr);
        final len = lenPtr.value;
        if (outPtr == ffi.nullptr || len <= 0) return null;
        return Uint8List.fromList(outPtr.asTypedList(len));
      } finally {
        if (outPtr != ffi.nullptr) {
          b.qc_free_bytes(outPtr, lenPtr.value);
        }
        calloc.free(serialPtr);
        calloc.free(hostPtr);
        calloc.free(lenPtr);
      }
    });
  }
}

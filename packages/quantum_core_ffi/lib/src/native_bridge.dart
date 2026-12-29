import 'dart:async';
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

/// Persistent hot background Isolate that keeps `libquantum_core` and its FFI
/// symbol table open once in memory instead of spawning a cold `Isolate.run` +
/// `dlopen`/`dlsym` on every call.
class _PersistentRustWorker {
  final String? _overridePath;
  Isolate? _isolate;
  SendPort? _sendPort;
  ReceivePort? _receivePort;
  Future<SendPort>? _starting;
  int _nextId = 1;
  final Map<int, Completer<Object?>> _pending = {};

  _PersistentRustWorker(this._overridePath);

  Future<SendPort> _ensurePort() {
    final existing = _sendPort;
    if (existing != null) return Future.value(existing);
    return _starting ??= _spawn();
  }

  Future<SendPort> _spawn() async {
    final ready = Completer<SendPort>();
    final rp = ReceivePort();
    _receivePort = rp;
    rp.listen((msg) {
      if (msg is SendPort) {
        _sendPort = msg;
        if (!ready.isCompleted) ready.complete(msg);
      } else if (msg is List && msg.length >= 2) {
        final id = msg[0] as int;
        final c = _pending.remove(id);
        if (c != null && !c.isCompleted) {
          c.complete(msg[1]);
        }
      }
    });
    _isolate = await Isolate.spawn(_workerMain, [rp.sendPort, _overridePath]);
    return ready.future;
  }

  Future<T?> request<T>(String op, List<Object?> args) async {
    final port = await _ensurePort();
    final id = _nextId++;
    final c = Completer<Object?>();
    _pending[id] = c;
    port.send([id, op, args]);
    final res = await c.future;
    return res as T?;
  }

  void dispose() {
    for (final c in _pending.values) {
      if (!c.isCompleted) c.complete(null);
    }
    _pending.clear();
    _receivePort?.close();
    _isolate?.kill(priority: Isolate.immediate);
    _receivePort = null;
    _isolate = null;
    _sendPort = null;
    _starting = null;
  }

  static void _workerMain(List<Object?> init) {
    final mainPort = init[0] as SendPort;
    final overridePath = init[1] as String?;
    final lib = _openLibrary(overridePath: overridePath);
    final bindings = lib != null ? QuantumCoreBindings(lib) : null;

    final workerRp = ReceivePort();
    mainPort.send(workerRp.sendPort);

    workerRp.listen((msg) {
      if (msg is! List || msg.length < 3) return;
      final id = msg[0] as int;
      final op = msg[1] as String;
      final args = msg[2] as List<Object?>;
      if (bindings == null) {
        mainPort.send([id, null]);
        return;
      }
      try {
        final result = _dispatch(bindings, op, args);
        mainPort.send([id, result]);
      } catch (_) {
        mainPort.send([id, null]);
      }
    });
  }

  static String? _readAndFree(
    QuantumCoreBindings b,
    ffi.Pointer<ffi.Char> outPtr,
  ) {
    if (outPtr == ffi.nullptr) return null;
    try {
      return outPtr.cast<Utf8>().toDartString();
    } finally {
      b.qc_free_string(outPtr);
    }
  }

  static String? _callOneArgWith(
    QuantumCoreBindings b,
    String arg,
    ffi.Pointer<ffi.Char> Function(QuantumCoreBindings, ffi.Pointer<ffi.Char>) fn,
  ) {
    final argPtr = arg.toNativeUtf8().cast<ffi.Char>();
    try {
      return _readAndFree(b, fn(b, argPtr));
    } finally {
      calloc.free(argPtr);
    }
  }

  static Object? _dispatch(
    QuantumCoreBindings b,
    String op,
    List<Object?> args,
  ) {
    switch (op) {
      case 'grep':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_grep_json(p, args[1] as int),
        );
      case 'glob':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_glob_json(p, args[1] as int),
        );
      case 'diskUsage':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_disk_usage_json(p, args[1] as int),
        );
      case 'scanTodos':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_todo_scan_json(p),
        );
      case 'fuzzyMatch':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_fuzzy_match_json(p),
        );
      case 'outline':
        final filePath = args[0] as String;
        final content = args[1] as String?;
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
      case 'readSymbol':
        final filePath = args[0] as String;
        final symbolName = args[1] as String;
        final maxLines = args[2] as int;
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
      case 'indexWorkspaceSymbols':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_index_workspace_symbols_json(p),
        );
      case 'grepPacked': {
        final reqPtr = (args[0] as String).toNativeUtf8().cast<ffi.Char>();
        final token = args[1] as int;
        final outLenPtr = calloc<ffi.Size>();
        ffi.Pointer<ffi.Uint8> outPtr = ffi.nullptr;
        try {
          outPtr = b.qc_grep_packed(reqPtr, token, outLenPtr);
          final outLen = outLenPtr.value;
          if (outPtr == ffi.nullptr || outLen <= 0) return null;
          return Uint8List.fromList(outPtr.asTypedList(outLen));
        } finally {
          if (outPtr != ffi.nullptr) {
            b.qc_free_bytes(outPtr, outLenPtr.value);
          }
          calloc.free(reqPtr);
          calloc.free(outLenPtr);
        }
      }
      case 'diff':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_diff_json(p),
        );
      case 'semanticSearch':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_semantic_search_json(p),
        );
      case 'repoMap':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_repo_map_json(p),
        );
      case 'replaceSymbol':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_replace_symbol_json(p),
        );
      case 'securityAudit':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_security_audit_json(p),
        );
      case 'crashAnalyze':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_crash_analyze_json(p),
        );
      case 'gitFastInfo':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_git_fast_info_json(p),
        );
      case 'adbCommand':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_adb_command_json(p),
        );
      case 'adbScreencapPng':
        final serial = args[0] as String;
        final host = args[1] as String;
        final port = args[2] as int;
        final timeoutMs = args[3] as int;
        final serialPtr = serial.toNativeUtf8().cast<ffi.Char>();
        final hostPtr = host.toNativeUtf8().cast<ffi.Char>();
        final lenPtr = calloc<ffi.Size>();
        ffi.Pointer<ffi.Uint8> outPtr = ffi.nullptr;
        try {
          outPtr = b.qc_adb_screencap_png(
            serialPtr,
            hostPtr,
            port,
            timeoutMs,
            lenPtr,
          );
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
      case 'pixelDiffRgba':
        final beforeRgba = args[0] as Uint8List;
        final afterRgba = args[1] as Uint8List;
        final width = args[2] as int;
        final height = args[3] as int;
        final threshold = args[4] as int;
        final buildDiffRgba = args[5] as bool;
        final expected = width * height * 4;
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
          Uint8List? diffBytes;
          if (buildDiffRgba && outPtr != ffi.nullptr) {
            diffBytes = Uint8List.fromList(outPtr.asTypedList(expected));
          }
          return [raw, diffBytes];
        } finally {
          calloc.free(bPtr);
          calloc.free(aPtr);
          if (outPtr != ffi.nullptr) calloc.free(outPtr);
        }
      case 'sysmonSnapshot':
        final includeAll = (args[0] as bool) ? 1 : 0;
        final outPtr = b.qc_sysmon_snapshot_json(includeAll);
        if (outPtr == ffi.nullptr) return null;
        try {
          return outPtr.cast<Utf8>().toDartString();
        } finally {
          b.qc_free_string(outPtr);
        }
      case 'clusterScanLan':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_cluster_scan_lan_json(p),
        );
      case 'kvPut':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_kv_put_json(p),
        );
      case 'kvGet':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_kv_get_json(p),
        );
      case 'kvDelete':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_kv_delete_json(p),
        );
      case 'kvList':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_kv_list_json(p),
        );
      case 'listDir':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_list_dir_json(p),
        );
      case 'zipCreate':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_zip_create_json(p),
        );
      case 'zipExtract':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_zip_extract_json(p),
        );
      case 'tarExtract':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_tar_extract_json(p),
        );
      case 'sha256File':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_sha256_file_json(p),
        );
      case 'gitStatusFull':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_git_status_full_json(p),
        );
      case 'gitHeadBlob':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_git_head_blob_json(p),
        );
      case 'smartEdit':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_smart_edit_json(p),
        );
      case 'lineDiff':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_line_diff_json(p),
        );
      case 'applyHunk':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_apply_hunk_json(p),
        );
      case 'textPatchMake':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_text_patch_make_json(p),
        );
      case 'textPatchApply':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_text_patch_apply_json(p),
        );
      case 'ropeOpen':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_rope_open_json(p),
        );
      case 'ropeEdit':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_rope_edit_json(p),
        );
      case 'ropeSliceLines':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_rope_slice_lines_json(p),
        );
      case 'ropeFind':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_rope_find_json(p),
        );
      case 'imageGenerateIcons':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_image_generate_icons_json(p),
        );
      case 'imageOptimizeDir':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_image_optimize_dir_json(p),
        );
      case 'imagePalette':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_image_palette_json(p),
        );
      case 'imagePixelDiffFiles':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_image_pixel_diff_files_json(p),
        );
      case 'imageGenerateArtwork':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_image_generate_artwork_json(p),
        );
      case 'zipList':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_zip_list_json(p),
        );
      case 'zipReadEntry':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_zip_read_entry_json(p),
        );
      case 'tarXzExtract':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_tar_xz_extract_json(p),
        );
      case 'wasmInspect':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_wasm_inspect_json(p),
        );
      case 'wasmExec':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_wasm_exec_json(p),
        );
      case 'projectGraphRefresh':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_project_graph_refresh_json(p),
        );
      case 'infiniteCtxRemember':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_infinite_ctx_remember_json(p),
        );
      case 'infiniteCtxQuery':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_infinite_ctx_query_json(p),
        );
      case 'redbPut':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_redb_put_json(p),
        );
      case 'redbGet':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_redb_get_json(p),
        );
      case 'redbDelete':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_redb_delete_json(p),
        );
      case 'redbList':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_redb_list_json(p),
        );
      case 'infiniteCtxStats':
        return _callOneArgWith(
          b,
          args[0] as String,
          (bb, p) => bb.qc_infinite_ctx_stats_json(p),
        );
      default:
        return null;
    }
  }
}

class QuantumCoreBridge {
  QuantumCoreBridge._();

  static final QuantumCoreBridge instance = QuantumCoreBridge._();

  String? _overrideLibraryPath;
  QuantumCoreBindings? _bindings;
  bool _probed = false;
  bool _highlightSymbolMissing = false;
  bool _vtPackedSymbolMissing = false;
  bool _ropeFindPackedMissing = false;

  _PersistentRustWorker? _computeWorker;
  _PersistentRustWorker? _adbWorker;

  _PersistentRustWorker _getComputeWorker() =>
      _computeWorker ??= _PersistentRustWorker(_overrideLibraryPath);

  _PersistentRustWorker _getAdbWorker() =>
      _adbWorker ??= _PersistentRustWorker(_overrideLibraryPath);

  /// Optional explicit `.so` / `.dylib` / `.dll` path (useful in tests/dev).
  void configureLibraryPath(String? path) {
    _overrideLibraryPath = path;
    _bindings = null;
    _probed = false;
    _highlightSymbolMissing = false;
    _computeWorker?.dispose();
    _adbWorker?.dispose();
    _computeWorker = null;
    _adbWorker = null;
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

  String? _callOneArgSync(
    String arg,
    ffi.Pointer<ffi.Char> Function(QuantumCoreBindings, ffi.Pointer<ffi.Char>) fn,
  ) {
    final b = _ensureBindings();
    if (b == null) return null;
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

  /// Zero-regex native Rust syntax tokenizer for a single source line.
  /// Returns packed `Uint32List` of `[utf16_start, utf16_end, kind]` triplets,
  /// empty `Uint32List(0)` if the language is supported with no tokens, or `null`
  /// if unsupported/unavailable (caller falls back to `re_highlight`).
  Uint32List? highlightLinePackedSync(String langId, String line) {
    if (_highlightSymbolMissing) return null;
    final b = _ensureBindings();
    if (b == null) return null;
    final langPtr = langId.toNativeUtf8().cast<ffi.Char>();
    final linePtr = line.toNativeUtf8().cast<ffi.Char>();
    final lenPtr = calloc<ffi.Size>();
    ffi.Pointer<ffi.Uint32> outPtr = ffi.nullptr;
    try {
      outPtr = b.qc_highlight_line_packed(langPtr, linePtr, lenPtr);
      final len = lenPtr.value;
      if (outPtr == ffi.nullptr) {
        return len == 0 ? Uint32List(0) : null;
      }
      if (len <= 0) return Uint32List(0);
      return Uint32List.fromList(outPtr.asTypedList(len));
    } on ArgumentError {
      _highlightSymbolMissing = true;
      return null;
    } catch (_) {
      return null;
    } finally {
      if (outPtr != ffi.nullptr) {
        b.qc_free_u32(outPtr, lenPtr.value);
      }
      calloc.free(langPtr);
      calloc.free(linePtr);
      calloc.free(lenPtr);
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
    final raw = await _getComputeWorker().request<String>(
      'grep',
      [payload, cancelTokenId],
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
    final raw = await _getComputeWorker().request<String>(
      'glob',
      [payload, cancelTokenId],
    );
    if (raw == null) return null;
    return QcGlobResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<QcDiskUsage?> diskUsage(
    String workspacePath, {
    int topFilesLimit = 10,
  }) async {
    if (!isAvailable) return null;
    final raw = await _getComputeWorker().request<String>(
      'diskUsage',
      [workspacePath, topFilesLimit],
    );
    if (raw == null) return null;
    return QcDiskUsage.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<List<QcTodoItem>?> scanTodos(String workspacePath) async {
    if (!isAvailable) return null;
    final raw = await _getComputeWorker().request<String>(
      'scanTodos',
      [workspacePath],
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
    final raw = items.length > 500
        ? await _getComputeWorker().request<String>('fuzzyMatch', [payload])
        : _callOneArgSync(payload, (b, p) => b.qc_fuzzy_match_json(p));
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
    final raw = await _getComputeWorker().request<String>(
      'outline',
      [filePath, content],
    );
    if (raw == null) return null;
    return QcOutlineResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<List<QcSymbolBody>?> readSymbol(
    String filePath,
    String symbolName, {
    int maxLines = 250,
  }) async {
    if (!isAvailable) return null;
    final raw = await _getComputeWorker().request<String>(
      'readSymbol',
      [filePath, symbolName, maxLines],
    );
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
    final raw = await _getComputeWorker().request<String>(
      'indexWorkspaceSymbols',
      [payload],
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
    final raw = (original.length + current.length) > 16000
        ? await _getComputeWorker().request<String>('diff', [payload])
        : _callOneArgSync(payload, (b, p) => b.qc_diff_json(p));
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

  /// Zero-JSON binary packed ANSI/VT100 batch parser (`qc_vt_parse_batch_packed`).
  /// Format:
  ///   0x01 TEXT: [1, is_utf8_u8, len_u32_le, bytes[len]]
  ///   0x02 EXEC: [2, byte_u8]
  ///   0x03 CSI : [3, action_u8, p_count_u8, p_u16_le[p_count], i_count_u8, interm[i_count]]
  ///   0x04 OSC : [4, p_count_u8, (len_u32_le, bytes[len]) * p_count]
  ///   0x05 ESC : [5, byte_u8, i_count_u8, interm[i_count]]
  Uint8List? parseVtBatchPackedSync(Uint8List bytes) {
    if (_vtPackedSymbolMissing) return null;
    final b = _ensureBindings();
    if (b == null || bytes.isEmpty) return null;
    final inPtr = calloc<ffi.Uint8>(bytes.length);
    final outLenPtr = calloc<ffi.Size>();
    ffi.Pointer<ffi.Uint8> outPtr = ffi.nullptr;
    try {
      inPtr.asTypedList(bytes.length).setAll(0, bytes);
      outPtr = b.qc_vt_parse_batch_packed(inPtr, bytes.length, outLenPtr);
      final outLen = outLenPtr.value;
      if (outPtr == ffi.nullptr || outLen <= 0) {
        return outLen == 0 ? Uint8List(0) : null;
      }
      return Uint8List.fromList(outPtr.asTypedList(outLen));
    } on ArgumentError {
      _vtPackedSymbolMissing = true;
      return null;
    } catch (_) {
      return null;
    } finally {
      if (outPtr != ffi.nullptr) {
        b.qc_free_bytes(outPtr, outLenPtr.value);
      }
      calloc.free(inPtr);
      calloc.free(outLenPtr);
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
    final raw = await _getComputeWorker().request<String>(
      'semanticSearch',
      [payload],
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
    final raw = await _getComputeWorker().request<String>('repoMap', [payload]);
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
    final raw = await _getComputeWorker().request<String>(
      'replaceSymbol',
      [payload],
    );
    if (raw == null) return null;
    return QcReplaceSymbolResult.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }

  Future<QcSecurityAuditResult?> securityAudit(String workspacePath) async {
    if (!isAvailable) return null;
    final raw = await _getComputeWorker().request<String>(
      'securityAudit',
      [workspacePath],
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
    final raw = await _getComputeWorker().request<String>(
      'crashAnalyze',
      [payload],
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
    final res = await _getComputeWorker().request<List<Object?>>(
      'pixelDiffRgba',
      [beforeRgba, afterRgba, width, height, threshold, buildDiffRgba],
    );
    if (res == null || res.isEmpty || res[0] == null) return null;
    final stats = QcPixelDiffStats.fromJson(
      jsonDecode(res[0] as String) as Map<String, dynamic>,
    );
    return (stats: stats, diffRgba: res[1] as Uint8List?);
  }

  Future<QcGitFastInfo?> gitFastInfo(String workspacePath) async {
    if (!isAvailable) return null;
    final raw = await _getComputeWorker().request<String>(
      'gitFastInfo',
      [workspacePath],
    );
    if (raw == null) return null;
    return QcGitFastInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<QcAdbCommandResult?> _adbCommand(Map<String, dynamic> payload) async {
    if (!isAvailable) return null;
    final reqJson = jsonEncode(payload);
    final raw = await _getAdbWorker().request<String>(
      'adbCommand',
      [reqJson],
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
    return _getAdbWorker().request<Uint8List>(
      'adbScreencapPng',
      [serial, host, port, timeoutMs],
    );
  }

  /// Native Rust `/proc` + `/sys` system telemetry & process list snapshot.
  Future<QcSysmonSnapshot?> sysmonSnapshot({bool includeAll = false}) async {
    if (!isAvailable) return null;
    final raw = await _getComputeWorker().request<String>(
      'sysmonSnapshot',
      [includeAll],
    );
    if (raw == null) return null;
    try {
      return QcSysmonSnapshot.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Parallel Rayon LAN scan for distributed `llama.cpp` RPC & server nodes.
  Future<QcClusterScanResult?> clusterScanLan({
    String subnetPrefix = '',
    int rpcPort = 50052,
    int llamaPort = 8080,
    int timeoutMs = 200,
    List<String> extraHosts = const [],
  }) async {
    if (!isAvailable) return null;
    final reqJson = jsonEncode({
      'subnet_prefix': subnetPrefix,
      'rpc_port': rpcPort,
      'llama_port': llamaPort,
      'timeout_ms': timeoutMs,
      'extra_hosts': extraHosts,
    });
    final raw = await _getAdbWorker().request<String>(
      'clusterScanLan',
      [reqJson],
    );
    if (raw == null) return null;
    try {
      return QcClusterScanResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  // ── Compressed Atomic KV Storage (.qdb) ───────────────────────────────────

  Future<QcKvPutResult?> kvPut({
    required String dir,
    required String key,
    required String value,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({'dir': dir, 'key': key, 'value': value});
    try {
      final raw = await _getComputeWorker().request<String>('kvPut', [payload]);
      if (raw == null) return null;
      return QcKvPutResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<QcKvGetResult?> kvGet({
    required String dir,
    required String key,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({'dir': dir, 'key': key});
    try {
      final raw = await _getComputeWorker().request<String>('kvGet', [payload]);
      if (raw == null) return null;
      return QcKvGetResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<QcKvDeleteResult?> kvDelete({
    required String dir,
    required String key,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({'dir': dir, 'key': key});
    try {
      final raw = await _getComputeWorker().request<String>(
        'kvDelete',
        [payload],
      );
      if (raw == null) return null;
      return QcKvDeleteResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<QcKvListResult?> kvList(String dir) async {
    if (!isAvailable) return null;
    try {
      final raw = await _getComputeWorker().request<String>('kvList', [dir]);
      if (raw == null) return null;
      return QcKvListResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // ── Native Archive, Fast Dir Listing & SHA-256 ────────────────────────────

  Future<QcListDirResult?> listDir({
    required String path,
    String sortBy = 'name',
    bool includeHidden = true,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'path': path,
      'sort_by': sortBy,
      'include_hidden': includeHidden,
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'listDir',
        [payload],
      );
      if (raw == null) return null;
      return QcListDirResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<QcZipCreateResult?> zipCreate({
    required List<String> sources,
    required String outputZip,
    String? baseDir,
    List<String> excludeDirs = const [],
    List<String> excludeRelPaths = const [],
    int? maxSingleFileBytes,
    int? compressionLevel,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'sources': sources,
      'output_zip': outputZip,
      if (baseDir != null) 'base_dir': baseDir,
      if (excludeDirs.isNotEmpty) 'exclude_dirs': excludeDirs,
      if (excludeRelPaths.isNotEmpty) 'exclude_rel_paths': excludeRelPaths,
      if (maxSingleFileBytes != null)
        'max_single_file_bytes': maxSingleFileBytes,
      if (compressionLevel != null) 'compression_level': compressionLevel,
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'zipCreate',
        [payload],
      );
      if (raw == null) return null;
      return QcZipCreateResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<QcZipExtractResult?> zipExtract({
    required String zipPath,
    required String targetDir,
    List<String> stripSingleRootIfMatches = const [],
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'zip_path': zipPath,
      'target_dir': targetDir,
      if (stripSingleRootIfMatches.isNotEmpty)
        'strip_single_root_if_matches': stripSingleRootIfMatches,
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'zipExtract',
        [payload],
      );
      if (raw == null) return null;
      return QcZipExtractResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<QcTarExtractResult?> tarExtract({
    required String archivePath,
    required String targetDir,
    bool? gzip,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'archive_path': archivePath,
      'target_dir': targetDir,
      if (gzip != null) 'gzip': gzip,
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'tarExtract',
        [payload],
      );
      if (raw == null) return null;
      return QcTarExtractResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<QcSha256Result?> sha256File(String filePath) async {
    if (!isAvailable) return null;
    try {
      final raw = await _getComputeWorker().request<String>(
        'sha256File',
        [filePath],
      );
      if (raw == null) return null;
      return QcSha256Result.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // ── Pure-Rust Git Engine ──────────────────────────────────────────────────

  Future<QcGitStatusFull?> gitStatusFull(String workspacePath) async {
    if (!isAvailable) return null;
    try {
      final raw = await _getComputeWorker().request<String>(
        'gitStatusFull',
        [workspacePath],
      );
      if (raw == null) return null;
      return QcGitStatusFull.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<QcGitHeadBlob?> gitHeadBlob({
    required String workspace,
    required String relPath,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({'workspace': workspace, 'rel_path': relPath});
    try {
      final raw = await _getComputeWorker().request<String>(
        'gitHeadBlob',
        [payload],
      );
      if (raw == null) return null;
      return QcGitHeadBlob.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // ── Smart Edit, Line Diff, Hunk Apply & Text Delta Patch ──────────────────

  Future<QcSmartEditResult?> smartEdit({
    required String content,
    required List<({String oldText, String newText})> edits,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'content': content,
      'edits': [
        for (final e in edits) {'old_text': e.oldText, 'new_text': e.newText},
      ],
    });
    try {
      final raw = content.length > 32000
          ? await _getComputeWorker().request<String>('smartEdit', [payload])
          : _callOneArgSync(payload, (b, p) => b.qc_smart_edit_json(p));
      if (raw == null) return null;
      return QcSmartEditResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  QcLineDiffResult? lineDiffSync({
    required String original,
    required String current,
    bool compact = false,
    int maxLines = 50000,
    int contextLines = 2,
  }) {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'original': original,
      'current': current,
      'compact': compact,
      'max_lines': maxLines,
      'context_lines': contextLines,
    });
    try {
      final raw = _callOneArgSync(payload, (b, p) => b.qc_line_diff_json(p));
      if (raw == null) return null;
      return QcLineDiffResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<QcLineDiffResult?> lineDiff({
    required String original,
    required String current,
    bool compact = false,
    int maxLines = 50000,
    int contextLines = 2,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'original': original,
      'current': current,
      'compact': compact,
      'max_lines': maxLines,
      'context_lines': contextLines,
    });
    try {
      final raw = (original.length + current.length) > 16000
          ? await _getComputeWorker().request<String>('lineDiff', [payload])
          : _callOneArgSync(payload, (b, p) => b.qc_line_diff_json(p));
      if (raw == null) return null;
      return QcLineDiffResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  QcApplyHunkResult? applyHunkSync({
    required String original,
    required String current,
    required int hunkIndex,
    required bool keep,
  }) {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'original': original,
      'current': current,
      'hunk_index': hunkIndex,
      'keep': keep,
    });
    try {
      final raw = _callOneArgSync(payload, (b, p) => b.qc_apply_hunk_json(p));
      if (raw == null) return null;
      return QcApplyHunkResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  String? textPatchMakeSync({
    required String oldText,
    required String newText,
  }) {
    if (!isAvailable) return null;
    final payload = jsonEncode({'old_text': oldText, 'new_text': newText});
    try {
      final raw = _callOneArgSync(
        payload,
        (b, p) => b.qc_text_patch_make_json(p),
      );
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['ok'] != true) return null;
      return j['patch']?.toString();
    } catch (_) {
      return null;
    }
  }

  QcTextPatchApplyResult? textPatchApplySync({
    required String baseText,
    required String patch,
  }) {
    if (!isAvailable) return null;
    final payload = jsonEncode({'base_text': baseText, 'patch': patch});
    try {
      final raw = _callOneArgSync(
        payload,
        (b, p) => b.qc_text_patch_apply_json(p),
      );
      if (raw == null) return null;
      return QcTextPatchApplyResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  // ── Ropey Text Buffer Engine ──────────────────────────────────────────────

  QcRopeDocInfo? ropeOpenSync({String? text, String? filePath}) {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      if (text != null) 'text': text,
      if (filePath != null) 'file_path': filePath,
    });
    try {
      final raw = _callOneArgSync(payload, (b, p) => b.qc_rope_open_json(p));
      if (raw == null) return null;
      return QcRopeDocInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  QcRopeDocInfo? ropeEditSync({
    required int docId,
    required int startChar,
    required int endChar,
    required String replacement,
  }) {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'doc_id': docId,
      'start_char': startChar,
      'end_char': endChar,
      'replacement': replacement,
    });
    try {
      final raw = _callOneArgSync(payload, (b, p) => b.qc_rope_edit_json(p));
      if (raw == null) return null;
      return QcRopeDocInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  QcRopeSliceLinesResult? ropeSliceLinesSync({
    required int docId,
    required int startLine,
    required int lineCount,
  }) {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'doc_id': docId,
      'start_line': startLine,
      'line_count': lineCount,
    });
    try {
      final raw = _callOneArgSync(
        payload,
        (b, p) => b.qc_rope_slice_lines_json(p),
      );
      if (raw == null) return null;
      return QcRopeSliceLinesResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  QcRopeFindResult? ropeFindSync({
    required int docId,
    required String query,
    bool caseSensitive = false,
    int maxMatches = 500,
  }) {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'doc_id': docId,
      'query': query,
      'case_sensitive': caseSensitive,
      'max_matches': maxMatches,
    });
    try {
      final raw = _callOneArgSync(payload, (b, p) => b.qc_rope_find_json(p));
      if (raw == null) return null;
      return QcRopeFindResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Zero-JSON SIMD (`memchr::memmem`) rope substring search returning packed
  /// `[startChar, endChar, ...]` pairs.
  Uint32List? ropeFindPackedSync({
    required int docId,
    required String query,
    bool caseSensitive = false,
    int maxMatches = 5000,
  }) {
    if (_ropeFindPackedMissing || docId <= 0 || query.isEmpty) return null;
    final b = _ensureBindings();
    if (b == null) return null;
    final qPtr = query.toNativeUtf8().cast<ffi.Char>();
    final outLenPtr = calloc<ffi.Size>();
    ffi.Pointer<ffi.Uint32> outPtr = ffi.nullptr;
    try {
      outPtr = b.qc_rope_find_packed(
        docId,
        qPtr,
        caseSensitive ? 1 : 0,
        maxMatches,
        outLenPtr,
      );
      final outLen = outLenPtr.value;
      if (outPtr == ffi.nullptr || outLen <= 0) {
        return outLen == 0 ? Uint32List(0) : null;
      }
      return Uint32List.fromList(outPtr.asTypedList(outLen));
    } on ArgumentError {
      _ropeFindPackedMissing = true;
      return null;
    } catch (_) {
      return null;
    } finally {
      if (outPtr != ffi.nullptr) {
        b.qc_free_u32(outPtr, outLenPtr.value);
      }
      calloc.free(qPtr);
      calloc.free(outLenPtr);
    }
  }

  void ropeClose(int docId) {
    if (docId <= 0) return;
    try {
      _ensureBindings()?.qc_rope_close(docId);
    } catch (_) {}
  }

  // ── Stage 2: Native Image Engine ──────────────────────────────────────────

  Future<QcGenerateIconsResult?> imageGenerateIcons({
    required String sourceImagePath,
    required String workspacePath,
    bool androidMipmaps = true,
    bool webFavicons = true,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'source_image_path': sourceImagePath,
      'workspace_path': workspacePath,
      'android_mipmaps': androidMipmaps,
      'web_favicons': webFavicons,
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'imageGenerateIcons',
        [payload],
      );
      if (raw == null) return null;
      return QcGenerateIconsResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<QcImageOptimizeDirResult?> imageOptimizeDir({
    required String workspacePath,
    int jpegQuality = 82,
    int maxDimension = 1920,
    bool dryRun = false,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'workspace_path': workspacePath,
      'jpeg_quality': jpegQuality,
      'max_dimension': maxDimension,
      'dry_run': dryRun,
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'imageOptimizeDir',
        [payload],
      );
      if (raw == null) return null;
      return QcImageOptimizeDirResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<QcPaletteResult?> imagePalette({
    required String imagePath,
    int maxColors = 6,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'image_path': imagePath,
      'max_colors': maxColors,
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'imagePalette',
        [payload],
      );
      if (raw == null) return null;
      return QcPaletteResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<QcPixelDiffFilesResult?> imagePixelDiffFiles({
    required String beforePath,
    required String afterPath,
    String? diffOutPath,
    int threshold = 24,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'before_path': beforePath,
      'after_path': afterPath,
      if (diffOutPath != null) 'diff_out_path': diffOutPath,
      'threshold': threshold.clamp(0, 255),
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'imagePixelDiffFiles',
        [payload],
      );
      if (raw == null) return null;
      return QcPixelDiffFilesResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<QcGenerateArtworkResult?> imageGenerateArtwork({
    required String prompt,
    String aspectRatio = '1:1',
    required String outputPath,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'prompt': prompt,
      'aspect_ratio': aspectRatio,
      'output_path': outputPath,
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'imageGenerateArtwork',
        [payload],
      );
      if (raw == null) return null;
      return QcGenerateArtworkResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  // ── Stage 2: ZIP List/Read, XZ/DEB Extract, Text Hashes ───────────────────

  Future<QcZipListResult?> zipList(String zipPath) async {
    if (!isAvailable) return null;
    try {
      final raw = await _getComputeWorker().request<String>(
        'zipList',
        [zipPath],
      );
      if (raw == null) return null;
      return QcZipListResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  QcZipListResult? zipListSync(String zipPath) {
    if (!isAvailable) return null;
    try {
      final raw = _callOneArgSync(zipPath, (b, p) => b.qc_zip_list_json(p));
      if (raw == null) return null;
      return QcZipListResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<QcZipReadEntryResult?> zipReadEntry({
    required String zipPath,
    required String entryName,
    int maxBytes = 8 * 1024 * 1024,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'zip_path': zipPath,
      'entry_name': entryName,
      'max_bytes': maxBytes,
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'zipReadEntry',
        [payload],
      );
      if (raw == null) return null;
      return QcZipReadEntryResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<QcTarXzExtractResult?> tarXzExtract({
    required String archivePath,
    required String targetDir,
    String? prefixFilter,
    String? prependPrefix,
    bool isDeb = false,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'archive_path': archivePath,
      'target_dir': targetDir,
      if (prefixFilter != null) 'prefix_filter': prefixFilter,
      if (prependPrefix != null) 'prepend_prefix': prependPrefix,
      'is_deb': isDeb,
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'tarXzExtract',
        [payload],
      );
      if (raw == null) return null;
      return QcTarXzExtractResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  QcHashTextResult? hashTextSync(String text) {
    if (!isAvailable) return null;
    try {
      final raw = _callOneArgSync(text, (b, p) => b.qc_hash_text_json(p));
      if (raw == null) return null;
      return QcHashTextResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // ── Stage 2: Protocol Parsers (SSE + LSP/MCP Framer) ──────────────────────

  QcSseParseResult? sseParseSync({
    required String chunk,
    String carry = '',
  }) {
    if (!isAvailable) return null;
    final payload = jsonEncode({'chunk': chunk, 'carry': carry});
    try {
      final raw = _callOneArgSync(payload, (b, p) => b.qc_sse_parse_json(p));
      if (raw == null) return null;
      return QcSseParseResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  QcLspFrameResult? lspFrameExtractSync(Uint8List bytes) {
    final b = _ensureBindings();
    if (b == null || bytes.isEmpty) return null;
    final ptr = calloc<ffi.Uint8>(bytes.length);
    try {
      ptr.asTypedList(bytes.length).setAll(0, bytes);
      final outPtr = b.qc_lsp_frame_extract_json(ptr, bytes.length);
      if (outPtr == ffi.nullptr) return null;
      final raw = outPtr.cast<Utf8>().toDartString();
      b.qc_free_string(outPtr);
      return QcLspFrameResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    } finally {
      calloc.free(ptr);
    }
  }

  // ── Stage 2: Sandboxed WASM Plugin Runtime ────────────────────────────────

  Future<QcWasmInspectResult?> wasmInspect(String wasmPath) async {
    if (!isAvailable) return null;
    try {
      final raw = await _getComputeWorker().request<String>(
        'wasmInspect',
        [wasmPath],
      );
      if (raw == null) return null;
      return QcWasmInspectResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<QcWasmExecResult?> wasmExec({
    required String wasmPath,
    required String function,
    String inputJson = '',
    List<int> argsI32 = const [],
    int maxFuel = 10000000,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'wasm_path': wasmPath,
      'function': function,
      'input_json': inputJson,
      'args_i32': argsI32,
      'max_fuel': maxFuel,
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'wasmExec',
        [payload],
      );
      if (raw == null) return null;
      return QcWasmExecResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // ── Project Knowledge Graph ───────────────────────────────────────────────

  Future<QcProjectGraphResult?> refreshProjectGraph({
    required String workspace,
    int maxFiles = 1200,
    int maxDepth = 8,
    bool includeRecords = true,
    bool persist = true,
    bool forceClearCache = false,
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({
      'workspace': workspace,
      'max_files': maxFiles,
      'max_depth': maxDepth,
      'include_records': includeRecords,
      'persist': persist,
      'force_clear_cache': forceClearCache,
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'projectGraphRefresh',
        [payload],
      );
      if (raw == null) return null;
      return QcProjectGraphResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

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
    try {
      final bytes = await _getComputeWorker().request<Uint8List>(
        'grepPacked',
        [payload, cancelTokenId],
      );
      if (bytes == null || bytes.length < 14) return null;
      return _decodeGrepPacked(bytes, workspace);
    } catch (_) {
      return null;
    }
  }

  static QcGrepResult? _decodeGrepPacked(Uint8List buf, String workspace) {
    final bd = ByteData.sublistView(buf);
    final totalLen = buf.length;
    var pos = 0;
    final ok = buf[pos++] != 0;
    final flags = buf[pos++];
    final cancelled = (flags & 1) != 0;
    final truncated = (flags & 2) != 0;
    final filesScanned = bd.getUint32(pos, Endian.little);
    pos += 4;
    final totalMatches = bd.getUint32(pos, Endian.little);
    pos += 4;
    final groupCount = bd.getUint32(pos, Endian.little);
    pos += 4;

    final sep = Platform.pathSeparator;
    final groups = <QcGrepFileGroup>[];
    for (var g = 0; g < groupCount; g++) {
      if (pos + 4 > totalLen) return null;
      final pathLen = bd.getUint32(pos, Endian.little);
      pos += 4;
      if (pos + pathLen + 4 > totalLen) return null;
      final relPath = utf8.decode(
        Uint8List.sublistView(buf, pos, pos + pathLen),
        allowMalformed: true,
      );
      pos += pathLen;
      final matchCount = bd.getUint32(pos, Endian.little);
      pos += 4;
      final matches = <QcGrepMatch>[];
      for (var m = 0; m < matchCount; m++) {
        if (pos + 16 > totalLen) return null;
        final line = bd.getUint32(pos, Endian.little);
        final start = bd.getUint32(pos + 4, Endian.little);
        final end = bd.getUint32(pos + 8, Endian.little);
        final textLen = bd.getUint32(pos + 12, Endian.little);
        pos += 16;
        if (pos + textLen > totalLen) return null;
        final text = utf8.decode(
          Uint8List.sublistView(buf, pos, pos + textLen),
          allowMalformed: true,
        );
        pos += textLen;
        matches.add(QcGrepMatch(line: line, start: start, end: end, text: text));
      }
      groups.add(
        QcGrepFileGroup(
          path: '$workspace$sep${relPath.replaceAll('/', sep)}',
          relativePath: relPath,
          matches: matches,
        ),
      );
    }

    return QcGrepResult(
      ok: ok,
      cancelled: cancelled,
      truncated: truncated,
      totalMatches: totalMatches,
      filesScanned: filesScanned,
      groups: groups,
    );
  }

  // ── Native Rust VT100/ANSI Screen Grid ────────────────────────────────────

  int? vtGridCreate({required int rows, required int cols}) {
    final b = _ensureBindings();
    if (b == null) return null;
    try {
      final id = b.qc_vt_grid_create(rows, cols);
      return id > 0 ? id : null;
    } catch (_) {
      return null;
    }
  }

  void vtGridWrite(int gridId, Uint8List bytes) {
    if (gridId <= 0 || bytes.isEmpty) return;
    final b = _ensureBindings();
    if (b == null) return;
    final ptr = calloc<ffi.Uint8>(bytes.length);
    try {
      ptr.asTypedList(bytes.length).setAll(0, bytes);
      b.qc_vt_grid_write(gridId, ptr, bytes.length);
    } catch (_) {
    } finally {
      calloc.free(ptr);
    }
  }

  void vtGridResize(int gridId, {required int rows, required int cols}) {
    if (gridId <= 0) return;
    try {
      _ensureBindings()?.qc_vt_grid_resize(gridId, rows, cols);
    } catch (_) {}
  }

  Uint32List? vtGridTakeDirtyPacked(int gridId) {
    if (gridId <= 0) return null;
    final b = _ensureBindings();
    if (b == null) return null;
    final outLenPtr = calloc<ffi.Size>();
    ffi.Pointer<ffi.Uint32> outPtr = ffi.nullptr;
    try {
      outPtr = b.qc_vt_grid_take_dirty_packed(gridId, outLenPtr);
      final outLen = outLenPtr.value;
      if (outPtr == ffi.nullptr || outLen <= 0) return Uint32List(0);
      return Uint32List.fromList(outPtr.asTypedList(outLen));
    } catch (_) {
      return null;
    } finally {
      if (outPtr != ffi.nullptr) {
        b.qc_free_u32(outPtr, outLenPtr.value);
      }
      calloc.free(outLenPtr);
    }
  }

  void vtGridFree(int gridId) {
    if (gridId <= 0) return;
    try {
      _ensureBindings()?.qc_vt_grid_free(gridId);
    } catch (_) {}
  }

  String? vtGridSnapshotText(int gridId) {
    if (gridId <= 0) return null;
    final b = _ensureBindings();
    if (b == null) return null;
    try {
      final ptr = b.qc_vt_grid_snapshot_text(gridId);
      if (ptr == ffi.nullptr) return null;
      final out = ptr.cast<Utf8>().toDartString();
      b.qc_free_string(ptr);
      return out;
    } catch (_) {
      return null;
    }
  }

  int vtGridScrollbackLen(int gridId) {
    if (gridId <= 0) return 0;
    try {
      return _ensureBindings()?.qc_vt_grid_scrollback_len(gridId) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  bool vtGridIsAltScreen(int gridId) {
    if (gridId <= 0) return false;
    try {
      return (_ensureBindings()?.qc_vt_grid_is_alt_screen(gridId) ?? 0) != 0;
    } catch (_) {
      return false;
    }
  }

  // ── True Zero-Copy SIMD Rope Search (NativeFinalizer, 0 memcpy!) ──────────

  Uint32List? ropeFindPackedZcSync({
    required int docId,
    required String query,
    bool caseSensitive = false,
    int maxMatches = 5000,
  }) {
    if (docId <= 0 || query.isEmpty) return null;
    final b = _ensureBindings();
    if (b == null) return null;
    final qPtr = query.toNativeUtf8().cast<ffi.Char>();
    final outLenPtr = calloc<ffi.Size>();
    try {
      final outPtr = b.qc_rope_find_packed_zc(
        docId,
        qPtr,
        caseSensitive ? 1 : 0,
        maxMatches,
        outLenPtr,
      );
      final outLen = outLenPtr.value;
      if (outPtr == ffi.nullptr || outLen <= 0) {
        return outLen == 0 ? Uint32List(0) : null;
      }
      // True zero-copy view: Dart GC invokes `qc_zc_free` automatically!
      return outPtr.asTypedList(outLen, finalizer: b.qc_zc_freePtr);
    } catch (_) {
      return null;
    } finally {
      calloc.free(qPtr);
      calloc.free(outLenPtr);
    }
  }

  // ── Embedded Pure-Rust ACID B-tree Database (redb) ────────────────────────

  bool redbPutSync({
    required String dbPath,
    required String key,
    required String value,
  }) {
    if (!isAvailable) return false;
    try {
      final payload = jsonEncode({'db_path': dbPath, 'key': key, 'value': value});
      final raw = _callOneArgSync(payload, (b, p) => b.qc_redb_put_json(p));
      if (raw == null) return false;
      return (jsonDecode(raw) as Map<String, dynamic>)['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  String? redbGetSync({
    required String dbPath,
    required String key,
  }) {
    if (!isAvailable) return null;
    try {
      final payload = jsonEncode({'db_path': dbPath, 'key': key});
      final raw = _callOneArgSync(payload, (b, p) => b.qc_redb_get_json(p));
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['ok'] == true && j['found'] == true) {
        return j['value']?.toString();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  bool redbDeleteSync({
    required String dbPath,
    required String key,
  }) {
    if (!isAvailable) return false;
    try {
      final payload = jsonEncode({'db_path': dbPath, 'key': key});
      final raw = _callOneArgSync(payload, (b, p) => b.qc_redb_delete_json(p));
      if (raw == null) return false;
      return (jsonDecode(raw) as Map<String, dynamic>)['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  List<String>? redbListSync({
    required String dbPath,
    String prefix = '',
    int limit = 200,
  }) {
    if (!isAvailable) return null;
    try {
      final payload = jsonEncode({
        'db_path': dbPath,
        'prefix': prefix,
        'limit': limit,
      });
      final raw = _callOneArgSync(payload, (b, p) => b.qc_redb_list_json(p));
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['ok'] != true) return null;
      return [for (final k in (j['keys'] as List? ?? const [])) k.toString()];
    } catch (_) {
      return null;
    }
  }

  /// Off-thread ACID put into `redb` (never blocks UI thread).
  Future<bool> redbPut({
    required String dbPath,
    required String key,
    required String value,
  }) async {
    if (!isAvailable) return false;
    try {
      final payload = jsonEncode({'db_path': dbPath, 'key': key, 'value': value});
      final raw = await _getComputeWorker().request<String>('redbPut', [payload]);
      if (raw == null) return false;
      return (jsonDecode(raw) as Map<String, dynamic>)['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Off-thread ACID get from `redb` (never blocks UI thread).
  Future<String?> redbGet({
    required String dbPath,
    required String key,
  }) async {
    if (!isAvailable) return null;
    try {
      final payload = jsonEncode({'db_path': dbPath, 'key': key});
      final raw = await _getComputeWorker().request<String>('redbGet', [payload]);
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['ok'] == true && j['found'] == true) {
        return j['value']?.toString();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Off-thread ACID delete from `redb`.
  Future<bool> redbDelete({
    required String dbPath,
    required String key,
  }) async {
    if (!isAvailable) return false;
    try {
      final payload = jsonEncode({'db_path': dbPath, 'key': key});
      final raw = await _getComputeWorker().request<String>('redbDelete', [payload]);
      if (raw == null) return false;
      return (jsonDecode(raw) as Map<String, dynamic>)['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Off-thread prefix key listing from `redb`.
  Future<List<String>?> redbList({
    required String dbPath,
    String prefix = '',
    int limit = 200,
  }) async {
    if (!isAvailable) return null;
    try {
      final payload = jsonEncode({
        'db_path': dbPath,
        'prefix': prefix,
        'limit': limit,
      });
      final raw = await _getComputeWorker().request<String>('redbList', [payload]);
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['ok'] != true) return null;
      return [for (final k in (j['keys'] as List? ?? const [])) k.toString()];
    } catch (_) {
      return null;
    }
  }

  // ── Virtual 1M+ Token Infinite Context Engine ─────────────────────────────

  Future<Map<String, dynamic>?> infiniteCtxRemember({
    required String dbPath,
    required String workspace,
    String kind = 'note',
    required String text,
  }) async {
    if (!isAvailable || text.trim().isEmpty) return null;
    final payload = jsonEncode({
      'db_path': dbPath,
      'workspace': workspace,
      'kind': kind,
      'text': text,
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'infiniteCtxRemember',
        [payload],
      );
      if (raw == null) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> infiniteCtxQuery({
    required String dbPath,
    required String workspace,
    required String query,
    int maxTokens = 1400,
    int maxMemories = 6,
    int maxCodeHits = 12,
  }) async {
    if (!isAvailable || query.trim().isEmpty) return null;
    final payload = jsonEncode({
      'db_path': dbPath,
      'workspace': workspace,
      'query': query,
      'max_tokens': maxTokens,
      'max_memories': maxMemories,
      'max_code_hits': maxCodeHits,
    });
    try {
      final raw = await _getComputeWorker().request<String>(
        'infiniteCtxQuery',
        [payload],
      );
      if (raw == null) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> infiniteCtxStats({
    required String dbPath,
    String workspace = '',
  }) async {
    if (!isAvailable) return null;
    final payload = jsonEncode({'db_path': dbPath, 'workspace': workspace});
    try {
      final raw = await _getComputeWorker().request<String>(
        'infiniteCtxStats',
        [payload],
      );
      if (raw == null) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}

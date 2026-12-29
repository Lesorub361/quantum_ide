// ignore_for_file: type=lint, always_specify_types, camel_case_types, non_constant_identifier_names

// GENERATED CODE - matches rust/quantum_core/include/quantum_core.h
// Regenerate via: `cd packages/quantum_core_ffi && dart run ffigen --config ffigen.yaml`

import 'dart:ffi' as ffi;

/// Low-level C-ABI bindings to `libquantum_core`.
class QuantumCoreBindings {
  final ffi.Pointer<T> Function<T extends ffi.NativeType>(String symbolName)
  _lookup;

  QuantumCoreBindings(ffi.DynamicLibrary dynamicLibrary)
    : _lookup = dynamicLibrary.lookup;

  QuantumCoreBindings.fromLookup(
    ffi.Pointer<T> Function<T extends ffi.NativeType>(String symbolName) lookup,
  ) : _lookup = lookup;

  ffi.Pointer<ffi.Char> qc_version() => _qc_version();
  late final _qc_versionPtr =
      _lookup<ffi.NativeFunction<ffi.Pointer<ffi.Char> Function()>>(
        'qc_version',
      );
  late final _qc_version = _qc_versionPtr
      .asFunction<ffi.Pointer<ffi.Char> Function()>();

  void qc_free_string(ffi.Pointer<ffi.Char> ptr) => _qc_free_string(ptr);
  late final _qc_free_stringPtr =
      _lookup<ffi.NativeFunction<ffi.Void Function(ffi.Pointer<ffi.Char>)>>(
        'qc_free_string',
      );
  late final _qc_free_string = _qc_free_stringPtr
      .asFunction<void Function(ffi.Pointer<ffi.Char>)>();

  int qc_cancel_token_new() => _qc_cancel_token_new();
  late final _qc_cancel_token_newPtr =
      _lookup<ffi.NativeFunction<ffi.Uint64 Function()>>('qc_cancel_token_new');
  late final _qc_cancel_token_new = _qc_cancel_token_newPtr
      .asFunction<int Function()>();

  void qc_cancel_token_cancel(int token_id) =>
      _qc_cancel_token_cancel(token_id);
  late final _qc_cancel_token_cancelPtr =
      _lookup<ffi.NativeFunction<ffi.Void Function(ffi.Uint64)>>(
        'qc_cancel_token_cancel',
      );
  late final _qc_cancel_token_cancel = _qc_cancel_token_cancelPtr
      .asFunction<void Function(int)>();

  void qc_cancel_token_free(int token_id) => _qc_cancel_token_free(token_id);
  late final _qc_cancel_token_freePtr =
      _lookup<ffi.NativeFunction<ffi.Void Function(ffi.Uint64)>>(
        'qc_cancel_token_free',
      );
  late final _qc_cancel_token_free = _qc_cancel_token_freePtr
      .asFunction<void Function(int)>();

  ffi.Pointer<ffi.Char> qc_grep_json(
    ffi.Pointer<ffi.Char> request_json,
    int cancel_token_id,
  ) => _qc_grep_json(request_json, cancel_token_id);
  late final _qc_grep_jsonPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>, ffi.Uint64)
    >
  >('qc_grep_json');
  late final _qc_grep_json = _qc_grep_jsonPtr
      .asFunction<
        ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>, int)
      >();

  ffi.Pointer<ffi.Char> qc_glob_json(
    ffi.Pointer<ffi.Char> request_json,
    int cancel_token_id,
  ) => _qc_glob_json(request_json, cancel_token_id);
  late final _qc_glob_jsonPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>, ffi.Uint64)
    >
  >('qc_glob_json');
  late final _qc_glob_json = _qc_glob_jsonPtr
      .asFunction<
        ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>, int)
      >();

  ffi.Pointer<ffi.Char> qc_disk_usage_json(
    ffi.Pointer<ffi.Char> workspace_path,
    int top_files_limit,
  ) => _qc_disk_usage_json(workspace_path, top_files_limit);
  late final _qc_disk_usage_jsonPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>, ffi.Uint32)
    >
  >('qc_disk_usage_json');
  late final _qc_disk_usage_json = _qc_disk_usage_jsonPtr
      .asFunction<
        ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>, int)
      >();

  ffi.Pointer<ffi.Char> qc_todo_scan_json(
    ffi.Pointer<ffi.Char> workspace_path,
  ) => _qc_todo_scan_json(workspace_path);
  late final _qc_todo_scan_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_todo_scan_json');
  late final _qc_todo_scan_json = _qc_todo_scan_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_fuzzy_match_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_fuzzy_match_json(request_json);
  late final _qc_fuzzy_match_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_fuzzy_match_json');
  late final _qc_fuzzy_match_json = _qc_fuzzy_match_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_outline_json(
    ffi.Pointer<ffi.Char> file_path,
    ffi.Pointer<ffi.Char> content_opt,
  ) => _qc_outline_json(file_path, content_opt);
  late final _qc_outline_jsonPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Char> Function(
        ffi.Pointer<ffi.Char>,
        ffi.Pointer<ffi.Char>,
      )
    >
  >('qc_outline_json');
  late final _qc_outline_json = _qc_outline_jsonPtr
      .asFunction<
        ffi.Pointer<ffi.Char> Function(
          ffi.Pointer<ffi.Char>,
          ffi.Pointer<ffi.Char>,
        )
      >();

  ffi.Pointer<ffi.Char> qc_read_symbol_json(
    ffi.Pointer<ffi.Char> file_path,
    ffi.Pointer<ffi.Char> symbol_name,
    int max_lines,
  ) => _qc_read_symbol_json(file_path, symbol_name, max_lines);
  late final _qc_read_symbol_jsonPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Char> Function(
        ffi.Pointer<ffi.Char>,
        ffi.Pointer<ffi.Char>,
        ffi.Uint32,
      )
    >
  >('qc_read_symbol_json');
  late final _qc_read_symbol_json = _qc_read_symbol_jsonPtr
      .asFunction<
        ffi.Pointer<ffi.Char> Function(
          ffi.Pointer<ffi.Char>,
          ffi.Pointer<ffi.Char>,
          int,
        )
      >();

  ffi.Pointer<ffi.Char> qc_index_workspace_symbols_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_index_workspace_symbols_json(request_json);
  late final _qc_index_workspace_symbols_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_index_workspace_symbols_json');
  late final _qc_index_workspace_symbols_json =
      _qc_index_workspace_symbols_jsonPtr
          .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_diagnostics_json(
    ffi.Pointer<ffi.Char> file_path,
    ffi.Pointer<ffi.Char> content,
  ) => _qc_diagnostics_json(file_path, content);
  late final _qc_diagnostics_jsonPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Char> Function(
        ffi.Pointer<ffi.Char>,
        ffi.Pointer<ffi.Char>,
      )
    >
  >('qc_diagnostics_json');
  late final _qc_diagnostics_json = _qc_diagnostics_jsonPtr
      .asFunction<
        ffi.Pointer<ffi.Char> Function(
          ffi.Pointer<ffi.Char>,
          ffi.Pointer<ffi.Char>,
        )
      >();

  ffi.Pointer<ffi.Char> qc_diff_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_diff_json(request_json);
  late final _qc_diff_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_diff_json');
  late final _qc_diff_json = _qc_diff_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_vt_parse_batch_json(
    ffi.Pointer<ffi.Uint8> data,
    int len,
  ) => _qc_vt_parse_batch_json(data, len);
  late final _qc_vt_parse_batch_jsonPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Uint8>, ffi.Size)
    >
  >('qc_vt_parse_batch_json');
  late final _qc_vt_parse_batch_json = _qc_vt_parse_batch_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Uint8>, int)>();

  ffi.Pointer<ffi.Uint8> qc_vt_parse_batch_packed(
    ffi.Pointer<ffi.Uint8> data,
    int len,
    ffi.Pointer<ffi.Size> out_len,
  ) => _qc_vt_parse_batch_packed(data, len, out_len);
  late final _qc_vt_parse_batch_packedPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Uint8> Function(
        ffi.Pointer<ffi.Uint8>,
        ffi.Size,
        ffi.Pointer<ffi.Size>,
      )
    >
  >('qc_vt_parse_batch_packed');
  late final _qc_vt_parse_batch_packed = _qc_vt_parse_batch_packedPtr
      .asFunction<
        ffi.Pointer<ffi.Uint8> Function(
          ffi.Pointer<ffi.Uint8>,
          int,
          ffi.Pointer<ffi.Size>,
        )
      >();

  ffi.Pointer<ffi.Char> qc_semantic_search_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_semantic_search_json(request_json);
  late final _qc_semantic_search_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_semantic_search_json');
  late final _qc_semantic_search_json = _qc_semantic_search_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_repo_map_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_repo_map_json(request_json);
  late final _qc_repo_map_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_repo_map_json');
  late final _qc_repo_map_json = _qc_repo_map_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_replace_symbol_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_replace_symbol_json(request_json);
  late final _qc_replace_symbol_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_replace_symbol_json');
  late final _qc_replace_symbol_json = _qc_replace_symbol_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_security_audit_json(
    ffi.Pointer<ffi.Char> workspace_path,
  ) => _qc_security_audit_json(workspace_path);
  late final _qc_security_audit_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_security_audit_json');
  late final _qc_security_audit_json = _qc_security_audit_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_crash_analyze_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_crash_analyze_json(request_json);
  late final _qc_crash_analyze_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_crash_analyze_json');
  late final _qc_crash_analyze_json = _qc_crash_analyze_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_axml_parse_json(
    ffi.Pointer<ffi.Uint8> data,
    int len,
  ) => _qc_axml_parse_json(data, len);
  late final _qc_axml_parse_jsonPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Uint8>, ffi.Size)
    >
  >('qc_axml_parse_json');
  late final _qc_axml_parse_json = _qc_axml_parse_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Uint8>, int)>();

  ffi.Pointer<ffi.Char> qc_pixel_diff_rgba_json(
    ffi.Pointer<ffi.Uint8> before_rgba,
    ffi.Pointer<ffi.Uint8> after_rgba,
    int width,
    int height,
    int threshold,
    ffi.Pointer<ffi.Uint8> diff_rgba_out,
  ) => _qc_pixel_diff_rgba_json(
    before_rgba,
    after_rgba,
    width,
    height,
    threshold,
    diff_rgba_out,
  );
  late final _qc_pixel_diff_rgba_jsonPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Char> Function(
        ffi.Pointer<ffi.Uint8>,
        ffi.Pointer<ffi.Uint8>,
        ffi.Uint32,
        ffi.Uint32,
        ffi.Uint8,
        ffi.Pointer<ffi.Uint8>,
      )
    >
  >('qc_pixel_diff_rgba_json');
  late final _qc_pixel_diff_rgba_json = _qc_pixel_diff_rgba_jsonPtr
      .asFunction<
        ffi.Pointer<ffi.Char> Function(
          ffi.Pointer<ffi.Uint8>,
          ffi.Pointer<ffi.Uint8>,
          int,
          int,
          int,
          ffi.Pointer<ffi.Uint8>,
        )
      >();

  ffi.Pointer<ffi.Char> qc_git_fast_info_json(
    ffi.Pointer<ffi.Char> workspace_path,
  ) => _qc_git_fast_info_json(workspace_path);
  late final _qc_git_fast_info_jsonPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)
    >
  >('qc_git_fast_info_json');
  late final _qc_git_fast_info_json = _qc_git_fast_info_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_adb_command_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_adb_command_json(request_json);
  late final _qc_adb_command_jsonPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)
    >
  >('qc_adb_command_json');
  late final _qc_adb_command_json = _qc_adb_command_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Uint8> qc_adb_screencap_png(
    ffi.Pointer<ffi.Char> serial,
    ffi.Pointer<ffi.Char> host,
    int port,
    int timeout_ms,
    ffi.Pointer<ffi.Size> out_len,
  ) => _qc_adb_screencap_png(serial, host, port, timeout_ms, out_len);
  late final _qc_adb_screencap_pngPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Uint8> Function(
        ffi.Pointer<ffi.Char>,
        ffi.Pointer<ffi.Char>,
        ffi.Uint16,
        ffi.Uint32,
        ffi.Pointer<ffi.Size>,
      )
    >
  >('qc_adb_screencap_png');
  late final _qc_adb_screencap_png = _qc_adb_screencap_pngPtr
      .asFunction<
        ffi.Pointer<ffi.Uint8> Function(
          ffi.Pointer<ffi.Char>,
          ffi.Pointer<ffi.Char>,
          int,
          int,
          ffi.Pointer<ffi.Size>,
        )
      >();

  void qc_free_bytes(ffi.Pointer<ffi.Uint8> ptr, int len) =>
      _qc_free_bytes(ptr, len);
  late final _qc_free_bytesPtr = _lookup<
    ffi.NativeFunction<ffi.Void Function(ffi.Pointer<ffi.Uint8>, ffi.Size)>
  >('qc_free_bytes');
  late final _qc_free_bytes = _qc_free_bytesPtr
      .asFunction<void Function(ffi.Pointer<ffi.Uint8>, int)>();

  ffi.Pointer<ffi.Uint32> qc_highlight_line_packed(
    ffi.Pointer<ffi.Char> lang,
    ffi.Pointer<ffi.Char> line,
    ffi.Pointer<ffi.Size> out_len,
  ) => _qc_highlight_line_packed(lang, line, out_len);
  late final _qc_highlight_line_packedPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Uint32> Function(
        ffi.Pointer<ffi.Char>,
        ffi.Pointer<ffi.Char>,
        ffi.Pointer<ffi.Size>,
      )
    >
  >('qc_highlight_line_packed');
  late final _qc_highlight_line_packed = _qc_highlight_line_packedPtr
      .asFunction<
        ffi.Pointer<ffi.Uint32> Function(
          ffi.Pointer<ffi.Char>,
          ffi.Pointer<ffi.Char>,
          ffi.Pointer<ffi.Size>,
        )
      >();

  void qc_free_u32(ffi.Pointer<ffi.Uint32> ptr, int len) =>
      _qc_free_u32(ptr, len);
  late final _qc_free_u32Ptr = _lookup<
    ffi.NativeFunction<ffi.Void Function(ffi.Pointer<ffi.Uint32>, ffi.Size)>
  >('qc_free_u32');
  late final _qc_free_u32 = _qc_free_u32Ptr
      .asFunction<void Function(ffi.Pointer<ffi.Uint32>, int)>();

  ffi.Pointer<ffi.Char> qc_sysmon_snapshot_json(int include_all) =>
      _qc_sysmon_snapshot_json(include_all);
  late final _qc_sysmon_snapshot_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Uint8)>
  >('qc_sysmon_snapshot_json');
  late final _qc_sysmon_snapshot_json = _qc_sysmon_snapshot_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(int)>();

  ffi.Pointer<ffi.Char> qc_cluster_scan_lan_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_cluster_scan_lan_json(request_json);
  late final _qc_cluster_scan_lan_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_cluster_scan_lan_json');
  late final _qc_cluster_scan_lan_json = _qc_cluster_scan_lan_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  // ── Compressed Atomic KV Storage (.qdb) ───────────────────────────────────

  ffi.Pointer<ffi.Char> qc_kv_put_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_kv_put_json(request_json);
  late final _qc_kv_put_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_kv_put_json');
  late final _qc_kv_put_json = _qc_kv_put_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_kv_get_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_kv_get_json(request_json);
  late final _qc_kv_get_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_kv_get_json');
  late final _qc_kv_get_json = _qc_kv_get_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_kv_delete_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_kv_delete_json(request_json);
  late final _qc_kv_delete_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_kv_delete_json');
  late final _qc_kv_delete_json = _qc_kv_delete_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_kv_list_json(ffi.Pointer<ffi.Char> dir) =>
      _qc_kv_list_json(dir);
  late final _qc_kv_list_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_kv_list_json');
  late final _qc_kv_list_json = _qc_kv_list_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  // ── Native Archive, Dir Listing & SHA-256 ─────────────────────────────────

  ffi.Pointer<ffi.Char> qc_list_dir_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_list_dir_json(request_json);
  late final _qc_list_dir_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_list_dir_json');
  late final _qc_list_dir_json = _qc_list_dir_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_zip_create_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_zip_create_json(request_json);
  late final _qc_zip_create_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_zip_create_json');
  late final _qc_zip_create_json = _qc_zip_create_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_zip_extract_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_zip_extract_json(request_json);
  late final _qc_zip_extract_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_zip_extract_json');
  late final _qc_zip_extract_json = _qc_zip_extract_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_tar_extract_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_tar_extract_json(request_json);
  late final _qc_tar_extract_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_tar_extract_json');
  late final _qc_tar_extract_json = _qc_tar_extract_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_sha256_file_json(ffi.Pointer<ffi.Char> file_path) =>
      _qc_sha256_file_json(file_path);
  late final _qc_sha256_file_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_sha256_file_json');
  late final _qc_sha256_file_json = _qc_sha256_file_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  // ── Pure-Rust Git Engine ──────────────────────────────────────────────────

  ffi.Pointer<ffi.Char> qc_git_status_full_json(
    ffi.Pointer<ffi.Char> workspace_path,
  ) => _qc_git_status_full_json(workspace_path);
  late final _qc_git_status_full_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_git_status_full_json');
  late final _qc_git_status_full_json = _qc_git_status_full_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_git_head_blob_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_git_head_blob_json(request_json);
  late final _qc_git_head_blob_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_git_head_blob_json');
  late final _qc_git_head_blob_json = _qc_git_head_blob_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  // ── Smart Edit, Line Diff, Hunk Apply & Text Delta Patch ──────────────────

  ffi.Pointer<ffi.Char> qc_smart_edit_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_smart_edit_json(request_json);
  late final _qc_smart_edit_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_smart_edit_json');
  late final _qc_smart_edit_json = _qc_smart_edit_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_line_diff_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_line_diff_json(request_json);
  late final _qc_line_diff_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_line_diff_json');
  late final _qc_line_diff_json = _qc_line_diff_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_apply_hunk_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_apply_hunk_json(request_json);
  late final _qc_apply_hunk_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_apply_hunk_json');
  late final _qc_apply_hunk_json = _qc_apply_hunk_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_text_patch_make_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_text_patch_make_json(request_json);
  late final _qc_text_patch_make_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_text_patch_make_json');
  late final _qc_text_patch_make_json = _qc_text_patch_make_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_text_patch_apply_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_text_patch_apply_json(request_json);
  late final _qc_text_patch_apply_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_text_patch_apply_json');
  late final _qc_text_patch_apply_json = _qc_text_patch_apply_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  // ── Ropey Text Buffer Engine ──────────────────────────────────────────────

  ffi.Pointer<ffi.Char> qc_rope_open_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_rope_open_json(request_json);
  late final _qc_rope_open_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_rope_open_json');
  late final _qc_rope_open_json = _qc_rope_open_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_rope_edit_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_rope_edit_json(request_json);
  late final _qc_rope_edit_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_rope_edit_json');
  late final _qc_rope_edit_json = _qc_rope_edit_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_rope_slice_lines_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_rope_slice_lines_json(request_json);
  late final _qc_rope_slice_lines_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_rope_slice_lines_json');
  late final _qc_rope_slice_lines_json = _qc_rope_slice_lines_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_rope_find_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_rope_find_json(request_json);
  late final _qc_rope_find_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_rope_find_json');
  late final _qc_rope_find_json = _qc_rope_find_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Uint32> qc_rope_find_packed(
    int doc_id,
    ffi.Pointer<ffi.Char> query,
    int case_sensitive,
    int max_matches,
    ffi.Pointer<ffi.Size> out_len,
  ) => _qc_rope_find_packed(doc_id, query, case_sensitive, max_matches, out_len);
  late final _qc_rope_find_packedPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Uint32> Function(
        ffi.Uint64,
        ffi.Pointer<ffi.Char>,
        ffi.Uint8,
        ffi.Uint32,
        ffi.Pointer<ffi.Size>,
      )
    >
  >('qc_rope_find_packed');
  late final _qc_rope_find_packed = _qc_rope_find_packedPtr
      .asFunction<
        ffi.Pointer<ffi.Uint32> Function(
          int,
          ffi.Pointer<ffi.Char>,
          int,
          int,
          ffi.Pointer<ffi.Size>,
        )
      >();

  void qc_rope_close(int doc_id) => _qc_rope_close(doc_id);
  late final _qc_rope_closePtr = _lookup<
    ffi.NativeFunction<ffi.Void Function(ffi.Uint64)>
  >('qc_rope_close');
  late final _qc_rope_close = _qc_rope_closePtr
      .asFunction<void Function(int)>();

  // ── Stage 2: Native Image Engine ──────────────────────────────────────────

  ffi.Pointer<ffi.Char> qc_image_generate_icons_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_image_generate_icons_json(request_json);
  late final _qc_image_generate_icons_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_image_generate_icons_json');
  late final _qc_image_generate_icons_json = _qc_image_generate_icons_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_image_optimize_dir_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_image_optimize_dir_json(request_json);
  late final _qc_image_optimize_dir_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_image_optimize_dir_json');
  late final _qc_image_optimize_dir_json = _qc_image_optimize_dir_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_image_palette_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_image_palette_json(request_json);
  late final _qc_image_palette_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_image_palette_json');
  late final _qc_image_palette_json = _qc_image_palette_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_image_pixel_diff_files_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_image_pixel_diff_files_json(request_json);
  late final _qc_image_pixel_diff_files_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_image_pixel_diff_files_json');
  late final _qc_image_pixel_diff_files_json =
      _qc_image_pixel_diff_files_jsonPtr
          .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_image_generate_artwork_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_image_generate_artwork_json(request_json);
  late final _qc_image_generate_artwork_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_image_generate_artwork_json');
  late final _qc_image_generate_artwork_json =
      _qc_image_generate_artwork_jsonPtr
          .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  // ── Stage 2: ZIP List/Read, XZ/DEB Extract, Text Hashes ───────────────────

  ffi.Pointer<ffi.Char> qc_zip_list_json(ffi.Pointer<ffi.Char> zip_path) =>
      _qc_zip_list_json(zip_path);
  late final _qc_zip_list_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_zip_list_json');
  late final _qc_zip_list_json = _qc_zip_list_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_zip_read_entry_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_zip_read_entry_json(request_json);
  late final _qc_zip_read_entry_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_zip_read_entry_json');
  late final _qc_zip_read_entry_json = _qc_zip_read_entry_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_tar_xz_extract_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_tar_xz_extract_json(request_json);
  late final _qc_tar_xz_extract_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_tar_xz_extract_json');
  late final _qc_tar_xz_extract_json = _qc_tar_xz_extract_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_hash_text_json(ffi.Pointer<ffi.Char> text) =>
      _qc_hash_text_json(text);
  late final _qc_hash_text_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_hash_text_json');
  late final _qc_hash_text_json = _qc_hash_text_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  // ── Stage 2: Protocol Parsers (SSE + LSP/MCP Framer) ──────────────────────

  ffi.Pointer<ffi.Char> qc_sse_parse_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_sse_parse_json(request_json);
  late final _qc_sse_parse_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_sse_parse_json');
  late final _qc_sse_parse_json = _qc_sse_parse_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_lsp_frame_extract_json(
    ffi.Pointer<ffi.Uint8> data,
    int len,
  ) => _qc_lsp_frame_extract_json(data, len);
  late final _qc_lsp_frame_extract_jsonPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Uint8>, ffi.Size)
    >
  >('qc_lsp_frame_extract_json');
  late final _qc_lsp_frame_extract_json = _qc_lsp_frame_extract_jsonPtr
      .asFunction<
        ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Uint8>, int)
      >();

  // ── Stage 2: Sandboxed WASM Plugin Runtime ────────────────────────────────

  ffi.Pointer<ffi.Char> qc_wasm_inspect_json(ffi.Pointer<ffi.Char> wasm_path) =>
      _qc_wasm_inspect_json(wasm_path);
  late final _qc_wasm_inspect_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_wasm_inspect_json');
  late final _qc_wasm_inspect_json = _qc_wasm_inspect_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_wasm_exec_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_wasm_exec_json(request_json);
  late final _qc_wasm_exec_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_wasm_exec_json');
  late final _qc_wasm_exec_json = _qc_wasm_exec_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  // ── Project Knowledge Graph ───────────────────────────────────────────────

  ffi.Pointer<ffi.Char> qc_project_graph_refresh_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_project_graph_refresh_json(request_json);
  late final _qc_project_graph_refresh_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_project_graph_refresh_json');
  late final _qc_project_graph_refresh_json = _qc_project_graph_refresh_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  // ── Zero-JSON Binary Grep ─────────────────────────────────────────────────

  ffi.Pointer<ffi.Uint8> qc_grep_packed(
    ffi.Pointer<ffi.Char> request_json,
    int cancel_token_id,
    ffi.Pointer<ffi.Size> out_len,
  ) => _qc_grep_packed(request_json, cancel_token_id, out_len);
  late final _qc_grep_packedPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Uint8> Function(
        ffi.Pointer<ffi.Char>,
        ffi.Uint64,
        ffi.Pointer<ffi.Size>,
      )
    >
  >('qc_grep_packed');
  late final _qc_grep_packed = _qc_grep_packedPtr
      .asFunction<
        ffi.Pointer<ffi.Uint8> Function(
          ffi.Pointer<ffi.Char>,
          int,
          ffi.Pointer<ffi.Size>,
        )
      >();

  // ── Native Rust VT100/ANSI Screen Grid ────────────────────────────────────

  int qc_vt_grid_create(int rows, int cols) => _qc_vt_grid_create(rows, cols);
  late final _qc_vt_grid_createPtr = _lookup<
    ffi.NativeFunction<ffi.Uint64 Function(ffi.Uint32, ffi.Uint32)>
  >('qc_vt_grid_create');
  late final _qc_vt_grid_create = _qc_vt_grid_createPtr
      .asFunction<int Function(int, int)>();

  void qc_vt_grid_write(int grid_id, ffi.Pointer<ffi.Uint8> data, int len) =>
      _qc_vt_grid_write(grid_id, data, len);
  late final _qc_vt_grid_writePtr = _lookup<
    ffi.NativeFunction<
      ffi.Void Function(ffi.Uint64, ffi.Pointer<ffi.Uint8>, ffi.Size)
    >
  >('qc_vt_grid_write');
  late final _qc_vt_grid_write = _qc_vt_grid_writePtr
      .asFunction<void Function(int, ffi.Pointer<ffi.Uint8>, int)>();

  void qc_vt_grid_resize(int grid_id, int rows, int cols) =>
      _qc_vt_grid_resize(grid_id, rows, cols);
  late final _qc_vt_grid_resizePtr = _lookup<
    ffi.NativeFunction<ffi.Void Function(ffi.Uint64, ffi.Uint32, ffi.Uint32)>
  >('qc_vt_grid_resize');
  late final _qc_vt_grid_resize = _qc_vt_grid_resizePtr
      .asFunction<void Function(int, int, int)>();

  ffi.Pointer<ffi.Uint32> qc_vt_grid_take_dirty_packed(
    int grid_id,
    ffi.Pointer<ffi.Size> out_len,
  ) => _qc_vt_grid_take_dirty_packed(grid_id, out_len);
  late final _qc_vt_grid_take_dirty_packedPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Uint32> Function(ffi.Uint64, ffi.Pointer<ffi.Size>)
    >
  >('qc_vt_grid_take_dirty_packed');
  late final _qc_vt_grid_take_dirty_packed = _qc_vt_grid_take_dirty_packedPtr
      .asFunction<
        ffi.Pointer<ffi.Uint32> Function(int, ffi.Pointer<ffi.Size>)
      >();

  void qc_vt_grid_free(int grid_id) => _qc_vt_grid_free(grid_id);
  late final _qc_vt_grid_freePtr = _lookup<
    ffi.NativeFunction<ffi.Void Function(ffi.Uint64)>
  >('qc_vt_grid_free');
  late final _qc_vt_grid_free = _qc_vt_grid_freePtr
      .asFunction<void Function(int)>();

  ffi.Pointer<ffi.Char> qc_vt_grid_snapshot_text(int grid_id) =>
      _qc_vt_grid_snapshot_text(grid_id);
  late final _qc_vt_grid_snapshot_textPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Uint64)>
  >('qc_vt_grid_snapshot_text');
  late final _qc_vt_grid_snapshot_text = _qc_vt_grid_snapshot_textPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(int)>();

  int qc_vt_grid_scrollback_len(int grid_id) =>
      _qc_vt_grid_scrollback_len(grid_id);
  late final _qc_vt_grid_scrollback_lenPtr = _lookup<
    ffi.NativeFunction<ffi.Uint32 Function(ffi.Uint64)>
  >('qc_vt_grid_scrollback_len');
  late final _qc_vt_grid_scrollback_len = _qc_vt_grid_scrollback_lenPtr
      .asFunction<int Function(int)>();

  int qc_vt_grid_is_alt_screen(int grid_id) =>
      _qc_vt_grid_is_alt_screen(grid_id);
  late final _qc_vt_grid_is_alt_screenPtr = _lookup<
    ffi.NativeFunction<ffi.Uint8 Function(ffi.Uint64)>
  >('qc_vt_grid_is_alt_screen');
  late final _qc_vt_grid_is_alt_screen = _qc_vt_grid_is_alt_screenPtr
      .asFunction<int Function(int)>();

  // ── Zero-Copy NativeFinalizer & SIMD Rope Find ZC ─────────────────────────

  late final ffi.Pointer<ffi.NativeFinalizerFunction> qc_zc_freePtr = _lookup<
    ffi.NativeFunction<ffi.Void Function(ffi.Pointer<ffi.Void>)>
  >('qc_zc_free');

  void qc_zc_free(ffi.Pointer<ffi.Void> data_ptr) => _qc_zc_free(data_ptr);
  late final _qc_zc_free = qc_zc_freePtr
      .asFunction<void Function(ffi.Pointer<ffi.Void>)>();

  ffi.Pointer<ffi.Uint32> qc_rope_find_packed_zc(
    int doc_id,
    ffi.Pointer<ffi.Char> query,
    int case_sensitive,
    int max_matches,
    ffi.Pointer<ffi.Size> out_len,
  ) => _qc_rope_find_packed_zc(
    doc_id,
    query,
    case_sensitive,
    max_matches,
    out_len,
  );
  late final _qc_rope_find_packed_zcPtr = _lookup<
    ffi.NativeFunction<
      ffi.Pointer<ffi.Uint32> Function(
        ffi.Uint64,
        ffi.Pointer<ffi.Char>,
        ffi.Uint8,
        ffi.Uint32,
        ffi.Pointer<ffi.Size>,
      )
    >
  >('qc_rope_find_packed_zc');
  late final _qc_rope_find_packed_zc = _qc_rope_find_packed_zcPtr
      .asFunction<
        ffi.Pointer<ffi.Uint32> Function(
          int,
          ffi.Pointer<ffi.Char>,
          int,
          int,
          ffi.Pointer<ffi.Size>,
        )
      >();

  // ── Embedded ACID B-tree Database (redb) ──────────────────────────────────

  ffi.Pointer<ffi.Char> qc_redb_put_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_redb_put_json(request_json);
  late final _qc_redb_put_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_redb_put_json');
  late final _qc_redb_put_json = _qc_redb_put_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_redb_get_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_redb_get_json(request_json);
  late final _qc_redb_get_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_redb_get_json');
  late final _qc_redb_get_json = _qc_redb_get_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_redb_delete_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_redb_delete_json(request_json);
  late final _qc_redb_delete_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_redb_delete_json');
  late final _qc_redb_delete_json = _qc_redb_delete_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_redb_list_json(ffi.Pointer<ffi.Char> request_json) =>
      _qc_redb_list_json(request_json);
  late final _qc_redb_list_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_redb_list_json');
  late final _qc_redb_list_json = _qc_redb_list_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  // ── Virtual 1M+ Token Infinite Context Engine ─────────────────────────────

  ffi.Pointer<ffi.Char> qc_infinite_ctx_remember_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_infinite_ctx_remember_json(request_json);
  late final _qc_infinite_ctx_remember_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_infinite_ctx_remember_json');
  late final _qc_infinite_ctx_remember_json = _qc_infinite_ctx_remember_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_infinite_ctx_query_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_infinite_ctx_query_json(request_json);
  late final _qc_infinite_ctx_query_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_infinite_ctx_query_json');
  late final _qc_infinite_ctx_query_json = _qc_infinite_ctx_query_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();

  ffi.Pointer<ffi.Char> qc_infinite_ctx_stats_json(
    ffi.Pointer<ffi.Char> request_json,
  ) => _qc_infinite_ctx_stats_json(request_json);
  late final _qc_infinite_ctx_stats_jsonPtr = _lookup<
    ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>
  >('qc_infinite_ctx_stats_json');
  late final _qc_infinite_ctx_stats_json = _qc_infinite_ctx_stats_jsonPtr
      .asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<ffi.Char>)>();
}

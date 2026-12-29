pub mod adb;
pub mod archive_fs;
pub mod ast;
pub mod audit;
pub mod binary;
pub mod cluster;
pub mod diff;
pub mod edit_engine;
pub mod fuzzy;
pub mod git_engine;
pub mod highlight;
pub mod hnsw_index;
pub mod image_ops;
pub mod infinite_context;
pub mod intel;
pub mod mmap_cache;
pub mod project_graph;
pub mod protocol;
pub mod redb_store;
pub mod rope_doc;
pub mod search;
pub mod storage;
pub mod sysmon;
pub mod trigram_index;
pub mod vt_batch;
pub mod vt_grid;
pub mod wasm_runtime;
pub mod zerocopy;

use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::panic::{catch_unwind, AssertUnwindSafe};
use std::slice;

use serde::Serialize;

const VERSION: &str = concat!("quantum_core/", env!("CARGO_PKG_VERSION"));

fn to_c_string(s: String) -> *mut c_char {
    match CString::new(s) {
        Ok(cs) => cs.into_raw(),
        Err(_) => CString::new(r#"{"ok":false,"error":"NUL byte in output"}"#)
            .unwrap()
            .into_raw(),
    }
}

fn json_ok<T: Serialize>(value: &T) -> *mut c_char {
    match serde_json::to_string(value) {
        Ok(s) => to_c_string(s),
        Err(e) => to_c_string(format!(r#"{{"ok":false,"error":"Serialization error: {e}"}}"#)),
    }
}

fn json_err(msg: &str) -> *mut c_char {
    #[derive(Serialize)]
    struct ErrResp<'a> {
        ok: bool,
        error: &'a str,
    }
    json_ok(&ErrResp {
        ok: false,
        error: msg,
    })
}

unsafe fn cstr_to_str<'a>(ptr: *const c_char) -> Option<&'a str> {
    if ptr.is_null() {
        return None;
    }
    CStr::from_ptr(ptr).to_str().ok()
}

fn ffi_guard<F: FnOnce() -> *mut c_char>(f: F) -> *mut c_char {
    match catch_unwind(AssertUnwindSafe(f)) {
        Ok(ptr) => ptr,
        Err(_) => json_err("Internal panic inside quantum_core"),
    }
}

#[no_mangle]
pub extern "C" fn qc_version() -> *mut c_char {
    to_c_string(VERSION.to_string())
}

#[no_mangle]
pub unsafe extern "C" fn qc_free_string(ptr: *mut c_char) {
    if !ptr.is_null() {
        drop(CString::from_raw(ptr));
    }
}

#[no_mangle]
pub extern "C" fn qc_cancel_token_new() -> u64 {
    search::create_cancel_token()
}

#[no_mangle]
pub extern "C" fn qc_cancel_token_cancel(token_id: u64) {
    search::signal_cancel_token(token_id);
}

#[no_mangle]
pub extern "C" fn qc_cancel_token_free(token_id: u64) {
    search::free_cancel_token(token_id);
}

#[no_mangle]
pub unsafe extern "C" fn qc_grep_json(
    request_json: *const c_char,
    cancel_token_id: u64,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<search::GrepRequest>(raw) {
            Ok(req) => json_ok(&search::run_grep(req, cancel_token_id)),
            Err(e) => json_err(&format!("Invalid grep request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_glob_json(
    request_json: *const c_char,
    cancel_token_id: u64,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<search::GlobRequest>(raw) {
            Ok(req) => json_ok(&search::run_glob(req, cancel_token_id)),
            Err(e) => json_err(&format!("Invalid glob request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_disk_usage_json(
    workspace_path: *const c_char,
    top_files_limit: u32,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(path) = cstr_to_str(workspace_path) else {
            return json_err("workspace_path is null or invalid UTF-8");
        };
        json_ok(&search::run_disk_usage(path, top_files_limit as usize))
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_todo_scan_json(workspace_path: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(path) = cstr_to_str(workspace_path) else {
            return json_err("workspace_path is null or invalid UTF-8");
        };
        json_ok(&search::run_todo_scan(path))
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_fuzzy_match_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<fuzzy::FuzzyRequest>(raw) {
            Ok(req) => json_ok(&fuzzy::run_fuzzy_match(req)),
            Err(e) => json_err(&format!("Invalid fuzzy request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_outline_json(
    file_path: *const c_char,
    content_opt: *const c_char,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(path) = cstr_to_str(file_path) else {
            return json_err("file_path is null or invalid UTF-8");
        };
        let content = cstr_to_str(content_opt);
        json_ok(&ast::run_outline(path, content))
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_read_symbol_json(
    file_path: *const c_char,
    symbol_name: *const c_char,
    max_lines: u32,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(path) = cstr_to_str(file_path) else {
            return json_err("file_path is null or invalid UTF-8");
        };
        let Some(sym) = cstr_to_str(symbol_name) else {
            return json_err("symbol_name is null or invalid UTF-8");
        };
        json_ok(&ast::run_read_symbol(path, sym, max_lines as usize))
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_index_workspace_symbols_json(
    request_json: *const c_char,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<ast::WorkspaceSymbolRequest>(raw) {
            Ok(req) => json_ok(&ast::run_index_workspace_symbols(req)),
            Err(e) => json_err(&format!("Invalid symbol index request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_diagnostics_json(
    file_path: *const c_char,
    content: *const c_char,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(path) = cstr_to_str(file_path) else {
            return json_err("file_path is null or invalid UTF-8");
        };
        let Some(src) = cstr_to_str(content) else {
            return json_err("content is null or invalid UTF-8");
        };
        json_ok(&ast::run_diagnostics(path, src))
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_diff_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<diff::DiffRequest>(raw) {
            Ok(req) => json_ok(&diff::run_diff(req)),
            Err(e) => json_err(&format!("Invalid diff request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_vt_parse_batch_json(data: *const u8, len: usize) -> *mut c_char {
    ffi_guard(|| {
        if data.is_null() || len == 0 {
            return json_ok(&vt_batch::VtBatchResponse {
                ok: true,
                ops: Vec::new(),
            });
        }
        let bytes = slice::from_raw_parts(data, len);
        json_ok(&vt_batch::parse_vt_batch(bytes))
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_vt_parse_batch_packed(
    data: *const u8,
    len: usize,
    out_len: *mut usize,
) -> *mut u8 {
    let res = catch_unwind(AssertUnwindSafe(|| {
        if !out_len.is_null() {
            *out_len = 0;
        }
        if data.is_null() || len == 0 {
            return std::ptr::null_mut();
        }
        let bytes = slice::from_raw_parts(data, len);
        let packed = vt_batch::parse_vt_batch_packed(bytes);
        if packed.is_empty() {
            return std::ptr::null_mut();
        }
        let mut boxed = packed.into_boxed_slice();
        let ptr = boxed.as_mut_ptr();
        let n = boxed.len();
        std::mem::forget(boxed);
        if !out_len.is_null() {
            *out_len = n;
        }
        ptr
    }));
    res.unwrap_or(std::ptr::null_mut())
}

#[no_mangle]
pub unsafe extern "C" fn qc_semantic_search_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<intel::SemanticSearchRequest>(raw) {
            Ok(req) => json_ok(&intel::run_semantic_search(req)),
            Err(e) => json_err(&format!("Invalid semantic search request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_repo_map_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<intel::RepoMapRequest>(raw) {
            Ok(req) => json_ok(&intel::run_repo_map(req)),
            Err(e) => json_err(&format!("Invalid repo map request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_replace_symbol_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<intel::ReplaceSymbolRequest>(raw) {
            Ok(req) => json_ok(&intel::run_replace_symbol(req)),
            Err(e) => json_err(&format!("Invalid replace symbol request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_security_audit_json(workspace_path: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(path) = cstr_to_str(workspace_path) else {
            return json_err("workspace_path is null or invalid UTF-8");
        };
        json_ok(&audit::run_security_audit(path))
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_crash_analyze_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<audit::CrashAnalyzeRequest>(raw) {
            Ok(req) => json_ok(&audit::run_crash_analyze(req)),
            Err(e) => json_err(&format!("Invalid crash analyze request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_axml_parse_json(data: *const u8, len: usize) -> *mut c_char {
    ffi_guard(|| {
        if data.is_null() || len == 0 {
            return json_err("AXML buffer is empty");
        }
        let bytes = slice::from_raw_parts(data, len);
        json_ok(&binary::parse_android_axml(bytes))
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_pixel_diff_rgba_json(
    before_rgba: *const u8,
    after_rgba: *const u8,
    width: u32,
    height: u32,
    threshold: u8,
    diff_rgba_out: *mut u8,
) -> *mut c_char {
    ffi_guard(|| {
        let expected = (width as usize)
            .saturating_mul(height as usize)
            .saturating_mul(4);
        if before_rgba.is_null() || after_rgba.is_null() || expected == 0 {
            return json_err("Invalid RGBA pointer or zero image dimensions");
        }
        let before = slice::from_raw_parts(before_rgba, expected);
        let after = slice::from_raw_parts(after_rgba, expected);
        if diff_rgba_out.is_null() {
            json_ok(&binary::run_pixel_diff_rgba(
                before, after, width, height, threshold, None,
            ))
        } else {
            let out = slice::from_raw_parts_mut(diff_rgba_out, expected);
            json_ok(&binary::run_pixel_diff_rgba(
                before,
                after,
                width,
                height,
                threshold,
                Some(out),
            ))
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_git_fast_info_json(workspace_path: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(path) = cstr_to_str(workspace_path) else {
            return json_err("workspace_path is null or invalid UTF-8");
        };
        json_ok(&audit::run_git_fast_info(path))
    })
}

/// Frees a byte buffer returned by `qc_adb_screencap_png`.
#[no_mangle]
pub unsafe extern "C" fn qc_free_bytes(ptr: *mut u8, len: usize) {
    if !ptr.is_null() && len > 0 {
        let slice_ptr = std::ptr::slice_from_raw_parts_mut(ptr, len);
        drop(Box::from_raw(slice_ptr));
    }
}

#[no_mangle]
pub unsafe extern "C" fn qc_adb_command_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<adb::AdbCommandRequest>(raw) {
            Ok(req) => json_ok(&adb::run_adb_command(req)),
            Err(e) => json_err(&format!("Invalid ADB request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_adb_screencap_png(
    serial: *const c_char,
    host: *const c_char,
    port: u16,
    timeout_ms: u32,
    out_len: *mut usize,
) -> *mut u8 {
    if !out_len.is_null() {
        *out_len = 0;
    }
    let res = catch_unwind(AssertUnwindSafe(|| {
        let serial_s = cstr_to_str(serial).unwrap_or("");
        let host_s = cstr_to_str(host).unwrap_or("127.0.0.1");
        let safe_port = if port == 0 { 5037 } else { port };
        let safe_timeout = if timeout_ms == 0 { 5000 } else { timeout_ms as u64 };
        adb::run_adb_screencap_png(host_s, safe_port, serial_s, safe_timeout)
    }));
    match res {
        Ok(Ok(bytes)) if !bytes.is_empty() => {
            let boxed = bytes.into_boxed_slice();
            let len = boxed.len();
            if !out_len.is_null() {
                *out_len = len;
            }
            Box::into_raw(boxed) as *mut u8
        }
        _ => std::ptr::null_mut(),
    }
}

/// Frees a `u32` buffer returned by `qc_highlight_line_packed`.
#[no_mangle]
pub unsafe extern "C" fn qc_free_u32(ptr: *mut u32, len: usize) {
    if !ptr.is_null() && len > 0 {
        let slice_ptr = std::ptr::slice_from_raw_parts_mut(ptr, len);
        drop(Box::from_raw(slice_ptr));
    }
}

/// Zero-regex native Rust syntax highlighter for a single line.
/// Returns a heap-allocated `u32` array of `[utf16_start, utf16_end, kind]` triplets
/// (free with `qc_free_u32(ptr, out_len)`), or NULL if language is unsupported.
/// If language is supported and line has 0 tokens, sets `*out_len = 0` and returns a non-null sentinel?
/// Better: returns NULL only if unsupported/error; for supported empty lines allocates a 0-token marker?
/// Wait: we pass `*out_supported` or let `*out_len` be `usize::MAX` on unsupported and `0` on empty!
#[no_mangle]
pub unsafe extern "C" fn qc_highlight_line_packed(
    lang: *const c_char,
    line: *const c_char,
    out_len: *mut usize,
) -> *mut u32 {
    if !out_len.is_null() {
        *out_len = usize::MAX;
    }
    let res = catch_unwind(AssertUnwindSafe(|| {
        let lang_s = cstr_to_str(lang)?;
        let line_s = cstr_to_str(line)?;
        highlight::highlight_line_packed(lang_s, line_s)
    }));
    match res {
        Ok(Some(tokens)) => {
            if tokens.is_empty() {
                if !out_len.is_null() {
                    *out_len = 0;
                }
                return std::ptr::null_mut();
            }
            let boxed = tokens.into_boxed_slice();
            let len = boxed.len();
            if !out_len.is_null() {
                *out_len = len;
            }
            Box::into_raw(boxed) as *mut u32
        }
        _ => std::ptr::null_mut(),
    }
}

/// Native Linux/Android `/proc` + `/sys` system & process telemetry snapshot.
#[no_mangle]
pub unsafe extern "C" fn qc_sysmon_snapshot_json(include_all: u8) -> *mut c_char {
    ffi_guard(|| json_ok(&sysmon::run_sysmon_snapshot(include_all != 0)))
}

/// Parallel Rayon LAN scanner for distributed multi-device `llama.cpp` RPC clusters.
#[no_mangle]
pub unsafe extern "C" fn qc_cluster_scan_lan_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<cluster::ClusterScanRequest>(raw) {
            Ok(req) => json_ok(&cluster::run_cluster_scan(req)),
            Err(e) => json_err(&format!("Invalid cluster scan request JSON: {e}")),
        }
    })
}

// ── Compressed Atomic KV Storage (.qdb) ─────────────────────────────────────

#[no_mangle]
pub unsafe extern "C" fn qc_kv_put_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<storage::KvPutRequest>(raw) {
            Ok(req) => json_ok(&storage::run_kv_put(req)),
            Err(e) => json_err(&format!("Invalid kv put request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_kv_get_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<storage::KvGetRequest>(raw) {
            Ok(req) => json_ok(&storage::run_kv_get(req)),
            Err(e) => json_err(&format!("Invalid kv get request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_kv_delete_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<storage::KvDeleteRequest>(raw) {
            Ok(req) => json_ok(&storage::run_kv_delete(req)),
            Err(e) => json_err(&format!("Invalid kv delete request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_kv_list_json(dir: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(dir_s) = cstr_to_str(dir) else {
            return json_err("dir is null or invalid UTF-8");
        };
        json_ok(&storage::run_kv_list(dir_s))
    })
}

// ── Native Archive, Fast Dir Listing & SHA-256 ──────────────────────────────

#[no_mangle]
pub unsafe extern "C" fn qc_list_dir_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<archive_fs::ListDirRequest>(raw) {
            Ok(req) => json_ok(&archive_fs::run_list_dir(req)),
            Err(e) => json_err(&format!("Invalid list dir request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_zip_create_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<archive_fs::ZipCreateRequest>(raw) {
            Ok(req) => json_ok(&archive_fs::run_zip_create(req)),
            Err(e) => json_err(&format!("Invalid zip create request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_zip_extract_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<archive_fs::ZipExtractRequest>(raw) {
            Ok(req) => json_ok(&archive_fs::run_zip_extract(req)),
            Err(e) => json_err(&format!("Invalid zip extract request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_tar_extract_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<archive_fs::TarExtractRequest>(raw) {
            Ok(req) => json_ok(&archive_fs::run_tar_extract(req)),
            Err(e) => json_err(&format!("Invalid tar extract request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_sha256_file_json(file_path: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(path_s) = cstr_to_str(file_path) else {
            return json_err("file_path is null or invalid UTF-8");
        };
        json_ok(&archive_fs::run_sha256_file(path_s))
    })
}

// ── Pure-Rust Git Engine (Zero-PRoot Status, Commits, HEAD Blob) ────────────

#[no_mangle]
pub unsafe extern "C" fn qc_git_status_full_json(workspace_path: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(ws) = cstr_to_str(workspace_path) else {
            return json_err("workspace_path is null or invalid UTF-8");
        };
        json_ok(&git_engine::run_git_status_full(ws))
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_git_head_blob_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<git_engine::GitHeadBlobRequest>(raw) {
            Ok(req) => json_ok(&git_engine::run_git_head_blob(req)),
            Err(e) => json_err(&format!("Invalid git head blob request JSON: {e}")),
        }
    })
}

// ── Smart Edit, Line Diff, Hunk Apply & Text Delta Patch ────────────────────

#[no_mangle]
pub unsafe extern "C" fn qc_smart_edit_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<edit_engine::SmartEditRequest>(raw) {
            Ok(req) => json_ok(&edit_engine::run_smart_edit(req)),
            Err(e) => json_err(&format!("Invalid smart edit request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_line_diff_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<edit_engine::LineDiffRequest>(raw) {
            Ok(req) => json_ok(&edit_engine::run_line_diff(req)),
            Err(e) => json_err(&format!("Invalid line diff request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_apply_hunk_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<edit_engine::ApplyHunkRequest>(raw) {
            Ok(req) => json_ok(&edit_engine::run_apply_hunk(req)),
            Err(e) => json_err(&format!("Invalid apply hunk request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_text_patch_make_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<edit_engine::TextPatchMakeRequest>(raw) {
            Ok(req) => json_ok(&edit_engine::run_text_patch_make(req)),
            Err(e) => json_err(&format!("Invalid text patch make request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_text_patch_apply_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<edit_engine::TextPatchApplyRequest>(raw) {
            Ok(req) => json_ok(&edit_engine::run_text_patch_apply(req)),
            Err(e) => json_err(&format!("Invalid text patch apply request JSON: {e}")),
        }
    })
}

// ── Ropey Text Buffer Engine ────────────────────────────────────────────────

#[no_mangle]
pub unsafe extern "C" fn qc_rope_open_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<rope_doc::RopeOpenRequest>(raw) {
            Ok(req) => json_ok(&rope_doc::run_rope_open(req)),
            Err(e) => json_err(&format!("Invalid rope open request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_rope_edit_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<rope_doc::RopeEditRequest>(raw) {
            Ok(req) => json_ok(&rope_doc::run_rope_edit(req)),
            Err(e) => json_err(&format!("Invalid rope edit request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_rope_slice_lines_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<rope_doc::RopeSliceLinesRequest>(raw) {
            Ok(req) => json_ok(&rope_doc::run_rope_slice_lines(req)),
            Err(e) => json_err(&format!("Invalid rope slice lines request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_rope_find_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<rope_doc::RopeFindRequest>(raw) {
            Ok(req) => json_ok(&rope_doc::run_rope_find(req)),
            Err(e) => json_err(&format!("Invalid rope find request JSON: {e}")),
        }
    })
}

/// Zero-JSON SIMD (`memchr::memmem`) rope substring search returning packed
/// `u32` pairs `[start_char, end_char, ...]` (free via `qc_free_u32`).
#[no_mangle]
pub unsafe extern "C" fn qc_rope_find_packed(
    doc_id: u64,
    query: *const c_char,
    case_sensitive: u8,
    max_matches: u32,
    out_len: *mut usize,
) -> *mut u32 {
    let res = catch_unwind(AssertUnwindSafe(|| {
        if !out_len.is_null() {
            *out_len = 0;
        }
        let Some(q) = cstr_to_str(query) else {
            return std::ptr::null_mut();
        };
        let Some(pairs) = rope_doc::run_rope_find_packed(
            doc_id,
            q,
            case_sensitive != 0,
            max_matches as usize,
        ) else {
            return std::ptr::null_mut();
        };
        if pairs.is_empty() {
            return std::ptr::null_mut();
        }
        let mut boxed = pairs.into_boxed_slice();
        let ptr = boxed.as_mut_ptr();
        let n = boxed.len();
        std::mem::forget(boxed);
        if !out_len.is_null() {
            *out_len = n;
        }
        ptr
    }));
    res.unwrap_or(std::ptr::null_mut())
}

#[no_mangle]
pub extern "C" fn qc_rope_close(doc_id: u64) {
    let _ = catch_unwind(AssertUnwindSafe(|| {
        rope_doc::run_rope_close(doc_id);
    }));
}

// ── Stage 2: Native Image Engine (PNG/JPEG/WebP) ────────────────────────────

#[no_mangle]
pub unsafe extern "C" fn qc_image_generate_icons_json(
    request_json: *const c_char,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<image_ops::GenerateIconsRequest>(raw) {
            Ok(req) => json_ok(&image_ops::run_generate_icons(req)),
            Err(e) => json_err(&format!("Invalid generate icons request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_image_optimize_dir_json(
    request_json: *const c_char,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<image_ops::OptimizeDirRequest>(raw) {
            Ok(req) => json_ok(&image_ops::run_optimize_dir(req)),
            Err(e) => json_err(&format!("Invalid optimize dir request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_image_palette_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<image_ops::PaletteRequest>(raw) {
            Ok(req) => json_ok(&image_ops::run_extract_palette(req)),
            Err(e) => json_err(&format!("Invalid palette request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_image_pixel_diff_files_json(
    request_json: *const c_char,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<image_ops::PixelDiffFilesRequest>(raw) {
            Ok(req) => json_ok(&image_ops::run_pixel_diff_files(req)),
            Err(e) => json_err(&format!("Invalid pixel diff files request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_image_generate_artwork_json(
    request_json: *const c_char,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<image_ops::GenerateArtworkRequest>(raw) {
            Ok(req) => json_ok(&image_ops::run_generate_artwork(req)),
            Err(e) => json_err(&format!("Invalid generate artwork request JSON: {e}")),
        }
    })
}

// ── Stage 2: ZIP List/Read, Pure-Rust XZ/DEB, Text Hashes ───────────────────

#[no_mangle]
pub unsafe extern "C" fn qc_zip_list_json(zip_path: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(path) = cstr_to_str(zip_path) else {
            return json_err("zip_path is null or invalid UTF-8");
        };
        json_ok(&archive_fs::run_zip_list(path))
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_zip_read_entry_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<archive_fs::ZipReadEntryRequest>(raw) {
            Ok(req) => json_ok(&archive_fs::run_zip_read_entry(req)),
            Err(e) => json_err(&format!("Invalid zip read entry request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_tar_xz_extract_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<archive_fs::TarXzExtractRequest>(raw) {
            Ok(req) => json_ok(&archive_fs::run_tar_xz_extract(req)),
            Err(e) => json_err(&format!("Invalid tar xz extract request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_hash_text_json(text: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(s) = cstr_to_str(text) else {
            return json_err("text is null or invalid UTF-8");
        };
        json_ok(&archive_fs::run_hash_text(s))
    })
}

// ── Stage 2: Streaming Protocol Engine (SSE + LSP/MCP Framer) ───────────────

#[no_mangle]
pub unsafe extern "C" fn qc_sse_parse_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<protocol::SseParseRequest>(raw) {
            Ok(req) => json_ok(&protocol::run_sse_parse(req)),
            Err(e) => json_err(&format!("Invalid SSE parse request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_lsp_frame_extract_json(data: *const u8, len: usize) -> *mut c_char {
    ffi_guard(|| {
        if data.is_null() || len == 0 {
            return json_ok(&protocol::LspFrameExtractResponse {
                ok: true,
                messages: Vec::new(),
                consumed_bytes: 0,
            });
        }
        let bytes = slice::from_raw_parts(data, len);
        json_ok(&protocol::run_lsp_frame_extract(bytes))
    })
}

// ── Stage 2: Sandboxed WASM Plugin Runtime (wasmi) ──────────────────────────

#[no_mangle]
pub unsafe extern "C" fn qc_wasm_inspect_json(wasm_path: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(path) = cstr_to_str(wasm_path) else {
            return json_err("wasm_path is null or invalid UTF-8");
        };
        json_ok(&wasm_runtime::run_wasm_inspect(path))
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_wasm_exec_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<wasm_runtime::WasmExecRequest>(raw) {
            Ok(req) => json_ok(&wasm_runtime::run_wasm_exec(req)),
            Err(e) => json_err(&format!("Invalid WASM exec request JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_project_graph_refresh_json(
    request_json: *const c_char,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<project_graph::ProjectGraphRequest>(raw) {
            Ok(req) => json_ok(&project_graph::run_project_graph_refresh(req)),
            Err(e) => json_err(&format!("Invalid project graph request JSON: {e}")),
        }
    })
}

/// Zero-JSON binary packed grep returning match stream (free via `qc_free_bytes`).
#[no_mangle]
pub unsafe extern "C" fn qc_grep_packed(
    request_json: *const c_char,
    cancel_token_id: u64,
    out_len: *mut usize,
) -> *mut u8 {
    let res = catch_unwind(AssertUnwindSafe(|| {
        if !out_len.is_null() {
            *out_len = 0;
        }
        let Some(raw) = cstr_to_str(request_json) else {
            return std::ptr::null_mut();
        };
        let Ok(req) = serde_json::from_str::<search::GrepRequest>(raw) else {
            return std::ptr::null_mut();
        };
        let packed = search::run_grep_packed(req, cancel_token_id);
        let mut boxed = packed.into_boxed_slice();
        let ptr = boxed.as_mut_ptr();
        let n = boxed.len();
        std::mem::forget(boxed);
        if !out_len.is_null() {
            *out_len = n;
        }
        ptr
    }));
    res.unwrap_or(std::ptr::null_mut())
}

// ── Native Rust VT100/ANSI Screen Grid (Dirty-Row Binary Export) ────────────

#[no_mangle]
pub extern "C" fn qc_vt_grid_create(rows: u32, cols: u32) -> u64 {
    vt_grid::create_grid(rows as usize, cols as usize)
}

#[no_mangle]
pub unsafe extern "C" fn qc_vt_grid_write(grid_id: u64, data: *const u8, len: usize) {
    if data.is_null() || len == 0 {
        return;
    }
    let _ = catch_unwind(AssertUnwindSafe(|| {
        let bytes = slice::from_raw_parts(data, len);
        vt_grid::write_grid(grid_id, bytes);
    }));
}

#[no_mangle]
pub extern "C" fn qc_vt_grid_resize(grid_id: u64, rows: u32, cols: u32) {
    vt_grid::resize_grid(grid_id, rows as usize, cols as usize);
}

#[no_mangle]
pub unsafe extern "C" fn qc_vt_grid_take_dirty_packed(
    grid_id: u64,
    out_len: *mut usize,
) -> *mut u32 {
    let res = catch_unwind(AssertUnwindSafe(|| {
        if !out_len.is_null() {
            *out_len = 0;
        }
        let Some(packed) = vt_grid::take_dirty_packed(grid_id) else {
            return std::ptr::null_mut();
        };
        if packed.is_empty() {
            return std::ptr::null_mut();
        }
        let mut boxed = packed.into_boxed_slice();
        let ptr = boxed.as_mut_ptr();
        let n = boxed.len();
        std::mem::forget(boxed);
        if !out_len.is_null() {
            *out_len = n;
        }
        ptr
    }));
    res.unwrap_or(std::ptr::null_mut())
}

#[no_mangle]
pub extern "C" fn qc_vt_grid_free(grid_id: u64) {
    vt_grid::free_grid(grid_id);
}

#[no_mangle]
pub extern "C" fn qc_vt_grid_snapshot_text(grid_id: u64) -> *mut c_char {
    ffi_guard(|| match vt_grid::snapshot_text(grid_id) {
        Some(text) => to_c_string(text),
        None => std::ptr::null_mut(),
    })
}

#[no_mangle]
pub extern "C" fn qc_vt_grid_scrollback_len(grid_id: u64) -> u32 {
    vt_grid::scrollback_len(grid_id) as u32
}

#[no_mangle]
pub extern "C" fn qc_vt_grid_is_alt_screen(grid_id: u64) -> u8 {
    u8::from(vt_grid::is_alt_screen(grid_id))
}

/// True Zero-Copy SIMD rope find returning `u32` buffer managed by `qc_zc_free`.
#[no_mangle]
pub unsafe extern "C" fn qc_rope_find_packed_zc(
    doc_id: u64,
    query: *const c_char,
    case_sensitive: u8,
    max_matches: u32,
    out_len: *mut usize,
) -> *mut u32 {
    let res = catch_unwind(AssertUnwindSafe(|| {
        if !out_len.is_null() {
            *out_len = 0;
        }
        let Some(q) = cstr_to_str(query) else {
            return std::ptr::null_mut();
        };
        let Some(pairs) = rope_doc::run_rope_find_packed(
            doc_id,
            q,
            case_sensitive != 0,
            max_matches as usize,
        ) else {
            return std::ptr::null_mut();
        };
        let (ptr, len) = zerocopy::into_zc_u32_ptr(pairs);
        if !out_len.is_null() {
            *out_len = len;
        }
        ptr
    }));
    res.unwrap_or(std::ptr::null_mut())
}

// ── Embedded ACID B-tree Database (redb) ────────────────────────────────────

#[no_mangle]
pub unsafe extern "C" fn qc_redb_put_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<redb_store::RedbPutRequest>(raw) {
            Ok(req) => json_ok(&redb_store::run_redb_put(req)),
            Err(e) => json_err(&format!("Invalid redb put JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_redb_get_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<redb_store::RedbGetRequest>(raw) {
            Ok(req) => json_ok(&redb_store::run_redb_get(req)),
            Err(e) => json_err(&format!("Invalid redb get JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_redb_delete_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<redb_store::RedbGetRequest>(raw) {
            Ok(req) => json_ok(&redb_store::run_redb_delete(req)),
            Err(e) => json_err(&format!("Invalid redb delete JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_redb_list_json(request_json: *const c_char) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<redb_store::RedbListRequest>(raw) {
            Ok(req) => json_ok(&redb_store::run_redb_list(req)),
            Err(e) => json_err(&format!("Invalid redb list JSON: {e}")),
        }
    })
}

// ── Virtual 1M+ Token Infinite Context Engine (redb + HNSW + Trigram + mmap) ─

#[no_mangle]
pub unsafe extern "C" fn qc_infinite_ctx_remember_json(
    request_json: *const c_char,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<infinite_context::RememberRequest>(raw) {
            Ok(req) => json_ok(&infinite_context::run_remember(req)),
            Err(e) => json_err(&format!("Invalid infinite ctx remember JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_infinite_ctx_query_json(
    request_json: *const c_char,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<infinite_context::InfiniteQueryRequest>(raw) {
            Ok(req) => json_ok(&infinite_context::run_infinite_query(req)),
            Err(e) => json_err(&format!("Invalid infinite ctx query JSON: {e}")),
        }
    })
}

#[no_mangle]
pub unsafe extern "C" fn qc_infinite_ctx_stats_json(
    request_json: *const c_char,
) -> *mut c_char {
    ffi_guard(|| {
        let Some(raw) = cstr_to_str(request_json) else {
            return json_err("request_json is null or invalid UTF-8");
        };
        match serde_json::from_str::<infinite_context::InfiniteStatsRequest>(raw) {
            Ok(req) => json_ok(&infinite_context::run_infinite_stats(req)),
            Err(e) => json_err(&format!("Invalid infinite ctx stats JSON: {e}")),
        }
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;
    use std::time::{Instant, SystemTime, UNIX_EPOCH};

    fn make_temp_dir(label: &str) -> std::path::PathBuf {
        let nanos = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_nanos();
        let dir = std::env::temp_dir().join(format!("qc_test_{label}_{nanos}"));
        fs::create_dir_all(&dir).unwrap();
        dir
    }

    #[test]
    fn test_project_graph_incremental_and_notes() {
        let dir = make_temp_dir("project_graph");
        let lib = dir.join("lib");
        fs::create_dir_all(&lib).unwrap();
        let file = lib.join("home_screen.dart");
        fs::write(
            &file,
            "import 'package:flutter/material.dart';\n\
             class HomeScreen extends StatelessWidget {\n\
               Widget build(ctx) => Text('Open Settings');\n\
             }\n\
             class HomeController {}\n\
             final r = GoRoute(path: '/home');\n",
        )
        .unwrap();

        let map_path = dir.join(".quantum_ide").join("PROJECT_MAP.md");
        fs::create_dir_all(map_path.parent().unwrap()).unwrap();
        fs::write(
            &map_path,
            "# old\n<!-- CUSTOM_NOTES_START -->\n- keep me\n<!-- CUSTOM_NOTES_END -->\n",
        )
        .unwrap();

        let r1 = project_graph::run_project_graph_refresh(project_graph::ProjectGraphRequest {
            workspace: dir.to_string_lossy().to_string(),
            max_files: 1200,
            max_depth: 8,
            include_records: true,
            persist: true,
            force_clear_cache: true,
        });
        assert!(r1.ok);
        assert!(r1.changed);
        assert_eq!(r1.files_indexed, 1);
        let recs = r1.records.unwrap();
        let rec = recs.get("lib/home_screen.dart").unwrap();
        assert!(rec.imports.contains(&"package:flutter/material.dart".to_string()));
        assert!(rec.screens.contains(&"HomeScreen".to_string()));
        assert!(rec.ui_labels.contains(&"Open Settings".to_string()));
        assert!(rec.symbols.contains(&"HomeController".to_string()));
        assert!(rec.routes.contains(&"/home".to_string()));

        let md = fs::read_to_string(&map_path).unwrap();
        assert!(md.contains("- keep me"));

        // Second call hits cache with changed=false
        let r2 = project_graph::run_project_graph_refresh(project_graph::ProjectGraphRequest {
            workspace: dir.to_string_lossy().to_string(),
            max_files: 1200,
            max_depth: 8,
            include_records: false,
            persist: true,
            force_clear_cache: false,
        });
        assert!(r2.ok);
        assert!(!r2.changed);
        assert_eq!(r2.files_indexed, 1);

        let _ = fs::remove_dir_all(&dir);
    }

    #[test]
    fn test_project_graph_binary_cache_roundtrip() {
        let mut map = std::collections::BTreeMap::new();
        map.insert(
            "lib/main.dart".to_string(),
            project_graph::IndexedFileRecord {
                mtime_ms: 1700000123456,
                size_bytes: 4096,
                imports: vec!["package:flutter/material.dart".to_string()],
                screens: vec!["MainScreen".to_string()],
                ui_labels: vec!["Запуск".to_string()],
                symbols: vec!["AppState".to_string()],
                routes: vec!["/".to_string()],
            },
        );
        let bin = project_graph::encode_binary_cache(&map);
        let decoded = project_graph::decode_binary_cache(&bin).unwrap();
        assert_eq!(decoded.len(), 1);
        let r = decoded.get("lib/main.dart").unwrap();
        assert_eq!(r.mtime_ms, 1700000123456);
        assert_eq!(r.size_bytes, 4096);
        assert_eq!(r.ui_labels, vec!["Запуск".to_string()]);
    }

    #[test]
    fn test_rope_find_packed_simd() {
        let info = rope_doc::run_rope_open(rope_doc::RopeOpenRequest {
            text: Some("alpha beta ALPHA gamma alpha".to_string()),
            file_path: None,
        });
        assert!(info.ok);
        let pairs_cs = rope_doc::run_rope_find_packed(info.doc_id, "alpha", true, 100).unwrap();
        assert_eq!(pairs_cs, vec![0, 5, 23, 28]);
        let pairs_ci = rope_doc::run_rope_find_packed(info.doc_id, "alpha", false, 100).unwrap();
        assert_eq!(pairs_ci, vec![0, 5, 11, 16, 23, 28]);
        rope_doc::run_rope_close(info.doc_id);
    }

    #[test]
    fn test_vt_batch_packed_roundtrip() {
        let sample = b"\x1b[32;1mHello\x1b[0m \xd0\xbc\xd0\xb8\xd1\x80\r\n\x1b]0;Title\x07\x1b(B";
        let packed = vt_batch::parse_vt_batch_packed(sample);
        assert!(!packed.is_empty());
        // First op: CSI 32;1 m
        assert_eq!(packed[0], 3);
        assert_eq!(packed[1], b'm');
        assert_eq!(packed[2], 2);
        // Verify ASCII "Hello" text op exists with is_utf8 == 0
        let pos = 3 + 4 + 1;
        assert_eq!(packed[pos], 1);
        assert_eq!(packed[pos + 1], 0);
        let len = u32::from_le_bytes(packed[pos + 2..pos + 6].try_into().unwrap()) as usize;
        assert_eq!(&packed[pos + 6..pos + 6 + len], b"Hello");
    }

    #[test]
    fn test_fuzzy_nucleo_ranking() {
        let resp = fuzzy::run_fuzzy_match(fuzzy::FuzzyRequest {
            query: "rcn".into(),
            items: vec![
                "lib/main.dart".into(),
                "lib/features/ai_assistant/roxum/roxum_chat_notifier.dart".into(),
                "lib/core/services/runtime_service.dart".into(),
            ],
            limit: 10,
            case_sensitive: false,
        });
        assert!(resp.ok);
        assert!(!resp.hits.is_empty());
        assert_eq!(resp.hits[0].index, 1);
    }

    #[test]
    fn test_ast_outline_and_read_symbol_dart() {
        let dir = make_temp_dir("ast");
        let file = dir.join("sample.dart");
        let src = r#"
class MyService {
  // class FakeInComment {}
  Future<void> runTask(String name) async {
    final msg = "class FakeInString {}";
    if (name.isNotEmpty) {
      print(msg);
    }
  }
}

final myServiceProvider = Provider((ref) => MyService());
"#;
        fs::write(&file, src).unwrap();
        let outline = ast::run_outline(file.to_str().unwrap(), None);
        assert!(outline.ok);
        assert_eq!(outline.language, "dart");
        let names: Vec<&str> = outline.symbols.iter().map(|s| s.name.as_str()).collect();
        assert!(names.contains(&"MyService"));
        assert!(names.contains(&"runTask"));
        assert!(names.contains(&"myServiceProvider"));
        assert!(!names.contains(&"FakeInComment"));
        assert!(!names.contains(&"FakeInString"));

        let read = ast::run_read_symbol(file.to_str().unwrap(), "MyService.runTask", 100);
        assert!(read.ok);
        assert_eq!(read.matches.len(), 1);
        assert_eq!(read.matches[0].start_line, 4);
        assert_eq!(read.matches[0].end_line, 9);
        assert!(read.matches[0].body.contains("print(msg);"));
        let _ = fs::remove_dir_all(&dir);
    }

    #[test]
    fn test_diff_markers_and_unified() {
        let resp = diff::run_diff(diff::DiffRequest {
            original: "line1\nline2\nline3\n".into(),
            current: "line1\nline2_mod\nline3\nline4\n".into(),
            include_unified: true,
            context_lines: 2,
        });
        assert!(resp.ok);
        assert_eq!(resp.added_lines, 2);
        assert_eq!(resp.removed_lines, 1);
        assert!(resp.unified.unwrap().contains("+line4"));
    }

    #[test]
    fn test_diagnostics_brackets_and_json() {
        let d_dart = ast::run_diagnostics("broken.dart", "void main() {\n  if (true) {\n}\n");
        assert!(d_dart.ok);
        assert!(!d_dart.diagnostics.is_empty());

        let d_json = ast::run_diagnostics("bad.json", r#"{"a": 1,}"#);
        assert!(d_json.ok);
        assert_eq!(d_json.diagnostics.len(), 1);
    }

    #[test]
    fn test_vt_batch_parser() {
        let resp = vt_batch::parse_vt_batch(b"\x1b[32mHello\x1b[0m\r\n");
        assert!(resp.ok);
        assert!(resp.ops.len() >= 4);
    }

    #[test]
    fn test_grep_and_cancel_token() {
        let dir = make_temp_dir("grep");
        fs::write(dir.join("a.dart"), "void alpha() {}\n// TODO: fix alpha\n").unwrap();
        let tok = search::create_cancel_token();
        let resp = search::run_grep(
            search::GrepRequest {
                workspace: dir.to_string_lossy().to_string(),
                query: "alpha".into(),
                is_regex: false,
                case_sensitive: false,
                whole_word: true,
                directory: None,
                glob: Some("*.dart".into()),
                max_matches: 100,
                max_files: 100,
            },
            tok,
        );
        search::free_cancel_token(tok);
        assert!(resp.ok);
        assert_eq!(resp.total_matches, 2);

        let todos = search::run_todo_scan(dir.to_str().unwrap());
        assert_eq!(todos.items.len(), 1);
        assert_eq!(todos.items[0].kind, "TODO");
        let _ = fs::remove_dir_all(&dir);
    }

    #[test]
    fn test_benchmark_on_quantum_ide_if_present() {
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR"))
            .parent()
            .and_then(|p| p.parent());
        if let Some(ws) = root {
            let ws_str = ws.to_string_lossy().to_string();
            let t0 = Instant::now();
            let g = search::run_grep(
                search::GrepRequest {
                    workspace: ws_str.clone(),
                    query: "ScrollController".into(),
                    is_regex: false,
                    case_sensitive: true,
                    whole_word: true,
                    directory: None,
                    glob: Some("*.dart".into()),
                    max_matches: 2000,
                    max_files: 500,
                },
                0,
            );
            let grep_ms = t0.elapsed().as_millis();

            let t1 = Instant::now();
            let syms = ast::run_index_workspace_symbols(ast::WorkspaceSymbolRequest {
                workspace: ws_str,
                query: "RoxumChat".into(),
                kind: None,
                limit: 20,
            });
            let sym_ms = t1.elapsed().as_millis();

            eprintln!(
                "[BENCH quantum_core] grep 'ScrollController' ({} files, {} hits): {} ms | AST symbol index ({} files, {} symbols): {} ms",
                g.files_scanned, g.total_matches, grep_ms, syms.files_indexed, syms.total_symbols, sym_ms
            );
            assert!(g.ok);
            assert!(syms.ok);
        }
    }

    #[test]
    fn test_workspace_symbol_index_scale_and_incremental_updates() {
        for file_count in [100, 1_000] {
            let dir = make_temp_dir(&format!("symbol-scale-{file_count}"));
            for idx in 0..file_count {
                let path = dir.join(format!("src_{idx:05}.dart"));
                fs::write(
                    path,
                    format!("class ScaleSymbol{idx} {{\n  void execute() {{}}\n}}\n"),
                )
                .unwrap();
            }

            let request = || ast::WorkspaceSymbolRequest {
                workspace: dir.to_string_lossy().to_string(),
                query: "Symbol".into(),
                kind: Some("class".into()),
                limit: 1_100,
            };
            let cold_started = Instant::now();
            let cold = ast::run_index_workspace_symbols(request());
            let cold_elapsed = cold_started.elapsed();
            let warm_started = Instant::now();
            let warm = ast::run_index_workspace_symbols(request());
            let warm_elapsed = warm_started.elapsed();

            assert!(cold.ok, "{:?}", cold.error);
            assert_eq!(cold.files_indexed, file_count);
            assert_eq!(cold.total_symbols, file_count * 2);
            assert_eq!(warm.total_symbols, file_count * 2);
            assert_eq!(warm.symbols.len(), file_count);

            let changed = dir.join("src_00000.dart");
            fs::write(
                &changed,
                "class IncrementallyUpdatedSymbol {\n  void execute() {}\n}\n",
            )
            .unwrap();
            let updated = ast::run_index_workspace_symbols(request());
            assert!(updated
                .symbols
                .iter()
                .any(|s| s.name == "IncrementallyUpdatedSymbol"));

            fs::remove_file(dir.join(format!("src_{:05}.dart", file_count - 1))).unwrap();
            let removed = ast::run_index_workspace_symbols(request());
            assert_eq!(removed.files_indexed, file_count - 1);
            assert_eq!(removed.total_symbols, (file_count - 1) * 2);

            eprintln!(
                "[SCALE BENCH] symbol index {file_count} files: cold={}ms warm={}ms",
                cold_elapsed.as_millis(),
                warm_elapsed.as_millis(),
            );
            fs::remove_dir_all(dir).unwrap();
        }
    }

    #[test]
    fn test_intel_semantic_search_repo_map_and_replace_symbol() {
        let dir = make_temp_dir("intel");
        fs::create_dir_all(dir.join("lib")).unwrap();
        let auth = dir.join("lib").join("auth_service.dart");
        fs::write(
            &auth,
            "class AuthService {\n  Future<String> refreshAccessToken() async {\n    return 'old';\n  }\n}\n",
        )
        .unwrap();
        fs::write(
            dir.join("lib").join("main.dart"),
            "import 'auth_service.dart';\nvoid main() {\n  AuthService().refreshAccessToken();\n}\n",
        )
        .unwrap();

        let ws = dir.to_string_lossy().to_string();
        let s1 = intel::run_semantic_search(intel::SemanticSearchRequest {
            workspace: ws.clone(),
            query: "обновление токена авторизации".into(),
            max_results: 5,
        });
        assert!(s1.ok);
        assert!(!s1.hits.is_empty());
        assert_eq!(s1.hits[0].rel_path, "lib/auth_service.dart");

        let s2 = intel::run_semantic_search(intel::SemanticSearchRequest {
            workspace: ws.clone(),
            query: "refreshAccessToken".into(),
            max_results: 5,
        });
        assert!(s2.ok);
        assert_eq!(s2.cache_hits, 2);

        let rm = intel::run_repo_map(intel::RepoMapRequest {
            workspace: ws,
            focus: "auth token".into(),
            max_files: 10,
            max_chars: 2000,
        });
        assert!(rm.ok);
        assert!(rm.map_text.contains("lib/auth_service.dart"));
        assert!(rm.map_text.contains("AuthService"));

        let rep = intel::run_replace_symbol(intel::ReplaceSymbolRequest {
            file_path: auth.to_string_lossy().to_string(),
            symbol_name: "AuthService.refreshAccessToken".into(),
            replacement: "  Future<String> refreshAccessToken() async {\n    return 'new_v2';\n  }".into(),
            dry_run: false,
        });
        assert!(rep.ok, "replace_symbol failed: {:?}", rep.error);
        let updated = fs::read_to_string(&auth).unwrap();
        assert!(updated.contains("new_v2"));
        assert!(!updated.contains("'old'"));
        let _ = fs::remove_dir_all(&dir);
    }

    #[test]
    fn test_audit_security_crash_and_git_fast_info() {
        let dir = make_temp_dir("audit");
        let fake_ghp = format!("{}{}", "ghp_", "1234567890abcdefghijklmnop");
        let fake_entropy = format!("{}{}", "aB9kL2pQ7mX4zR8vT1wN", "6yC3jF5hD0sG");
        fs::write(
            dir.join("secrets.dart"),
            format!("const a = '{fake_ghp}';\nconst api_secret = '{fake_entropy}';\n"),
        )
        .unwrap();
        fs::write(
            dir.join("AndroidManifest.xml"),
            "<application android:usesCleartextTraffic=\"true\"/>",
        )
        .unwrap();

        let sec = audit::run_security_audit(dir.to_str().unwrap());
        assert!(sec.ok);
        assert_eq!(sec.critical, 1);
        assert!(sec.high >= 2);
        assert!(!sec.findings.iter().any(|f| f.detail.contains(&fake_ghp)));

        let crash = audit::run_crash_analyze(audit::CrashAnalyzeRequest {
            log_text: "E AndroidRuntime: FATAL EXCEPTION: main\nE AndroidRuntime: Caused by: java.lang.NullPointerException: missing\nE AndroidRuntime: \tat com.example.app.Main.onCreate(Main.kt:12)\n".into(),
            package_name: Some("com.example.app".into()),
            max_findings: 5,
        });
        assert!(crash.ok);
        assert_eq!(crash.findings.len(), 1);
        assert_eq!(crash.findings[0].kind, "java");
        assert!(crash.findings[0].frames[0].contains("com.example.app.Main.onCreate"));

        // Minimal synthetic .git directory
        fs::create_dir_all(dir.join(".git/refs/heads")).unwrap();
        fs::write(dir.join(".git/HEAD"), "ref: refs/heads/main\n").unwrap();
        fs::write(
            dir.join(".git/refs/heads/main"),
            "0123456789abcdef0123456789abcdef01234567\n",
        )
        .unwrap();
        fs::write(
            dir.join(".git/config"),
            "[remote \"origin\"]\n\turl = https://github.com/Lesorub361/quantum_ide.git\n[user]\n\tname = Tester\n\temail = t@example.com\n",
        )
        .unwrap();
        let mut idx = b"DIRC".to_vec();
        idx.extend_from_slice(&2u32.to_be_bytes());
        idx.extend_from_slice(&42u32.to_be_bytes());
        fs::write(dir.join(".git/index"), idx).unwrap();

        let gi = audit::run_git_fast_info(dir.to_str().unwrap());
        assert!(gi.ok && gi.is_repo);
        assert_eq!(gi.branch, "main");
        assert_eq!(gi.short_sha, "0123456");
        assert_eq!(gi.tracked_count, 42);
        assert_eq!(gi.user_name.as_deref(), Some("Tester"));
        let _ = fs::remove_dir_all(&dir);
    }

    #[test]
    fn test_binary_axml_and_pixel_diff_rgba() {
        // Pixel diff 4x4 RGBA
        let mut before = vec![0u8; 4 * 4 * 4];
        for px in before.chunks_exact_mut(4) {
            px[0] = 100;
            px[1] = 100;
            px[2] = 100;
            px[3] = 255;
        }
        let mut after = before.clone();
        // Change pixel (0, 0) and (1, 0)
        after[0] = 250;
        after[4] = 250;
        let mut out_rgba = vec![0u8; 4 * 4 * 4];
        let diff = binary::run_pixel_diff_rgba(&before, &after, 4, 4, 24, Some(&mut out_rgba));
        assert!(diff.ok);
        assert_eq!(diff.changed_pixels, 2);
        assert_eq!(diff.bbox, Some([0, 0, 1, 0]));
        assert_eq!(&out_rgba[0..4], &[255, 40, 40, 255]);

        // Synthetic UTF-8 AXML buffer with <manifest package="com.test.app" versionCode="7">
        let strs = ["manifest", "package", "versionCode", "com.test.app"];
        let mut str_data = Vec::new();
        let mut offsets = Vec::new();
        for s in strs {
            offsets.push(str_data.len() as u32);
            str_data.push(s.len() as u8);
            str_data.push(s.len() as u8);
            str_data.extend_from_slice(s.as_bytes());
            str_data.push(0);
        }
        while str_data.len() % 4 != 0 {
            str_data.push(0);
        }
        let pool_hdr_size = 28u32 + (strs.len() as u32) * 4;
        let pool_size = pool_hdr_size + (str_data.len() as u32);
        let mut pool = Vec::new();
        pool.extend_from_slice(&0x0001u16.to_le_bytes());
        pool.extend_from_slice(&28u16.to_le_bytes());
        pool.extend_from_slice(&pool_size.to_le_bytes());
        pool.extend_from_slice(&(strs.len() as u32).to_le_bytes());
        pool.extend_from_slice(&0u32.to_le_bytes());
        pool.extend_from_slice(&0x0100u32.to_le_bytes()); // UTF-8 flag
        pool.extend_from_slice(&pool_hdr_size.to_le_bytes());
        pool.extend_from_slice(&0u32.to_le_bytes());
        for o in offsets {
            pool.extend_from_slice(&o.to_le_bytes());
        }
        pool.extend_from_slice(&str_data);

        // Start element chunk: header(16) + ext(20) + 2 attrs(40) = 76 bytes
        let mut elem = Vec::new();
        elem.extend_from_slice(&0x0102u16.to_le_bytes());
        elem.extend_from_slice(&16u16.to_le_bytes());
        elem.extend_from_slice(&76u32.to_le_bytes());
        elem.extend_from_slice(&1u32.to_le_bytes()); // line
        elem.extend_from_slice(&0xFFFF_FFFFu32.to_le_bytes()); // comment
        elem.extend_from_slice(&0xFFFF_FFFFu32.to_le_bytes()); // ns
        elem.extend_from_slice(&0u32.to_le_bytes()); // name = "manifest" (0)
        elem.extend_from_slice(&20u16.to_le_bytes()); // attrStart
        elem.extend_from_slice(&20u16.to_le_bytes()); // attrSize
        elem.extend_from_slice(&2u16.to_le_bytes()); // attrCount
        elem.extend_from_slice(&[0u8; 6]); // id/class/style
        // attr 0: package = "com.test.app" (string=0x03, idx 3)
        elem.extend_from_slice(&0xFFFF_FFFFu32.to_le_bytes());
        elem.extend_from_slice(&1u32.to_le_bytes()); // "package"
        elem.extend_from_slice(&3u32.to_le_bytes()); // raw
        elem.extend_from_slice(&[8, 0, 0, 0x03]);
        elem.extend_from_slice(&3u32.to_le_bytes());
        // attr 1: versionCode = 7 (int=0x10)
        elem.extend_from_slice(&0xFFFF_FFFFu32.to_le_bytes());
        elem.extend_from_slice(&2u32.to_le_bytes()); // "versionCode"
        elem.extend_from_slice(&0xFFFF_FFFFu32.to_le_bytes());
        elem.extend_from_slice(&[8, 0, 0, 0x10]);
        elem.extend_from_slice(&7u32.to_le_bytes());

        let total = 8 + pool.len() + elem.len();
        let mut axml = Vec::new();
        axml.extend_from_slice(&0x0003u16.to_le_bytes());
        axml.extend_from_slice(&8u16.to_le_bytes());
        axml.extend_from_slice(&(total as u32).to_le_bytes());
        axml.extend_from_slice(&pool);
        axml.extend_from_slice(&elem);

        let parsed = binary::parse_android_axml(&axml);
        assert!(parsed.ok, "axml failed: {:?}", parsed.error);
        assert_eq!(parsed.package, "com.test.app");
        assert_eq!(parsed.version_code, Some(7));
    }
}

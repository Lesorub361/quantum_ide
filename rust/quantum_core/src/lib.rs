pub mod ast;
pub mod diff;
pub mod fuzzy;
pub mod search;
pub mod vt_batch;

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
}

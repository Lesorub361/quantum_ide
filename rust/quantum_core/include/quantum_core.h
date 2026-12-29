/* C-ABI header for QuantumIDE Rust Core (libquantum_core).
 * Used directly by Dart package:ffigen (packages/quantum_core_ffi/ffigen.yaml).
 */
#ifndef QUANTUM_CORE_H
#define QUANTUM_CORE_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/** Returns static/allocated version string (free with qc_free_string). */
char* qc_version(void);

/** Frees any string returned by qc_* functions. Safe to pass NULL. */
void qc_free_string(char* ptr);

/** Creates a cooperative cancellation token ID for long-running scans. */
uint64_t qc_cancel_token_new(void);

/** Signals cancellation for the given token ID. */
void qc_cancel_token_cancel(uint64_t token_id);

/** Removes the cancellation token ID from the active registry. */
void qc_cancel_token_free(uint64_t token_id);

/**
 * Multi-threaded ripgrep workspace search.
 * Request JSON: { workspace, query, is_regex, case_sensitive, whole_word,
 *   directory?, glob?, max_matches?, max_files?, context_lines? }
 */
char* qc_grep_json(const char* request_json, uint64_t cancel_token_id);

/**
 * Parallel .gitignore-aware workspace glob search.
 * Request JSON: { workspace, pattern, directory?, max_results? }
 */
char* qc_glob_json(const char* request_json, uint64_t cancel_token_id);

/**
 * Parallel workspace disk usage analyzer (top folders + top largest files).
 */
char* qc_disk_usage_json(const char* workspace_path, uint32_t top_files_limit);

/**
 * Parallel comment-aware TODO/FIXME/BUG/HACK/XXX workspace scanner.
 */
char* qc_todo_scan_json(const char* workspace_path);

/**
 * Helix nucleo-matcher fuzzy ranking over candidate strings.
 * Request JSON: { query, items: [string], limit?, case_sensitive? }
 */
char* qc_fuzzy_match_json(const char* request_json);

/**
 * Polyglot structural AST outline for a file (exact start_line..end_line).
 * If content_opt is NULL, reads file_path from disk.
 */
char* qc_outline_json(const char* file_path, const char* content_opt);

/**
 * Extracts exact symbol definition body (with line numbers) from file_path.
 */
char* qc_read_symbol_json(
    const char* file_path,
    const char* symbol_name,
    uint32_t max_lines);

/**
 * Parallel rayon workspace symbol indexer + nucleo fuzzy search.
 * Request JSON: { workspace, query, kind?, limit? }
 */
char* qc_index_workspace_symbols_json(const char* request_json);

/**
 * Fast native lexical/structural diagnostics (brackets, strings, comments, JSON/YAML).
 */
char* qc_diagnostics_json(const char* file_path, const char* content);

/**
 * Myers/Patience line diff (markers, hunks, unified patch).
 * Request JSON: { original, current, include_unified?, context_lines? }
 */
char* qc_diff_json(const char* request_json);

/**
 * High-throughput ANSI/VT100 batch parser using Alacritty's vte state machine.
 */
char* qc_vt_parse_batch_json(const uint8_t* data, size_t len);

/**
 * Zero-JSON binary packed ANSI/VT100 batch parser using Alacritty's vte state machine.
 * Returns heap-allocated byte buffer (free with `qc_free_bytes(ptr, out_len)`), or NULL.
 */
uint8_t* qc_vt_parse_batch_packed(
    const uint8_t* data,
    size_t len,
    size_t* out_len);

/**
 * Multi-threaded hybrid BM25 + 384-d hashed-embedding search with mtime cache.
 * Request JSON: { workspace, query, max_results? }
 */
char* qc_semantic_search_json(const char* request_json);

/**
 * Multi-threaded AST + import graph PageRank repo map.
 * Request JSON: { workspace, focus?, max_files?, max_chars? }
 */
char* qc_repo_map_json(const char* request_json);

/**
 * Structural AST symbol body replacement by name.
 * Request JSON: { file_path, symbol_name, replacement, dry_run? }
 */
char* qc_replace_symbol_json(const char* request_json);

/**
 * Multi-threaded DevSecOps scanner (secrets + Shannon entropy + manifest/gradle/WebView).
 */
char* qc_security_audit_json(const char* workspace_path);

/**
 * Native logcat/ANR/SIGSEGV/Flutter/WebView crash analyzer.
 * Request JSON: { log_text, package_name?, max_findings? }
 */
char* qc_crash_analyze_json(const char* request_json);

/**
 * Native binary AndroidManifest.xml (AXML) parser from APK bytes.
 */
char* qc_axml_parse_json(const uint8_t* data, size_t len);

/**
 * Parallel RGBA pixel diff + optional RGBA red-highlight output buffer.
 */
char* qc_pixel_diff_rgba_json(
    const uint8_t* before_rgba,
    const uint8_t* after_rgba,
    uint32_t width,
    uint32_t height,
    uint8_t threshold,
    uint8_t* diff_rgba_out);

/**
 * Fast zero-subprocess `.git` metadata reader (HEAD, branch, branches, remote, index count).
 */
char* qc_git_fast_info_json(const char* workspace_path);

/**
 * Direct TCP smart-socket ADB client (devices, connect, disconnect, kill, shell, logcat, ui_dump, device_info).
 */
char* qc_adb_command_json(const char* request_json);

/**
 * Direct binary PNG screencap over ADB smart-socket (`exec:screencap -p`).
 * Returns heap-allocated PNG bytes (free with `qc_free_bytes(ptr, out_len)`), or NULL on failure.
 */
uint8_t* qc_adb_screencap_png(
    const char* serial,
    const char* host,
    uint16_t port,
    uint32_t timeout_ms,
    size_t* out_len);

/**
 * Frees any byte buffer allocated by `qc_adb_screencap_png`. Safe to pass NULL.
 */
void qc_free_bytes(uint8_t* ptr, size_t len);

/**
 * Zero-regex single-line Rust syntax tokenizer returning packed u32 triplets
 * `[utf16_start, utf16_end, kind]`. Sets `*out_len = SIZE_MAX` if language is unsupported,
 * `0` if supported with no tokens, or `3 * N` with heap buffer (free via `qc_free_u32`).
 */
uint32_t* qc_highlight_line_packed(
    const char* lang,
    const char* line,
    size_t* out_len);

/**
 * Frees any uint32_t buffer allocated by `qc_highlight_line_packed`. Safe to pass NULL.
 */
void qc_free_u32(uint32_t* ptr, size_t len);

/**
 * Native Linux/Android `/proc` + `/sys` system & process telemetry snapshot.
 * If `include_all != 0`, returns all visible userland processes (up to 140).
 */
char* qc_sysmon_snapshot_json(uint8_t include_all);

/**
 * Parallel Rayon LAN scanner for distributed `llama.cpp` RPC clusters.
 * Request JSON: { subnet_prefix?, rpc_port?, llama_port?, timeout_ms?, extra_hosts? }
 */
char* qc_cluster_scan_lan_json(const char* request_json);

/** Compressed atomic KV storage (.qdb) replacing large SharedPreferences XML blobs. */
char* qc_kv_put_json(const char* request_json);
char* qc_kv_get_json(const char* request_json);
char* qc_kv_delete_json(const char* request_json);
char* qc_kv_list_json(const char* dir);

/** Native filesystem directory listing, streaming ZIP/TAR archive ops, and SHA-256 hashing. */
char* qc_list_dir_json(const char* request_json);
char* qc_zip_create_json(const char* request_json);
char* qc_zip_extract_json(const char* request_json);
char* qc_tar_extract_json(const char* request_json);
char* qc_sha256_file_json(const char* file_path);

/** Pure-Rust zero-PRoot Git engine (full status, index diff, commits, HEAD blob). */
char* qc_git_status_full_json(const char* workspace_path);
char* qc_git_head_blob_json(const char* request_json);

/** 4-stage smart edit, line-by-line diff, hunk accept/reject, and compact text delta patches. */
char* qc_smart_edit_json(const char* request_json);
char* qc_line_diff_json(const char* request_json);
char* qc_apply_hunk_json(const char* request_json);
char* qc_text_patch_make_json(const char* request_json);
char* qc_text_patch_apply_json(const char* request_json);

/** Ropey B-tree large-document text buffer engine. */
char* qc_rope_open_json(const char* request_json);
char* qc_rope_edit_json(const char* request_json);
char* qc_rope_slice_lines_json(const char* request_json);
char* qc_rope_find_json(const char* request_json);
uint32_t* qc_rope_find_packed(
    uint64_t doc_id,
    const char* query,
    uint8_t case_sensitive,
    uint32_t max_matches,
    size_t* out_len);
void qc_rope_close(uint64_t doc_id);

/** Native PNG/JPEG/WebP image studio (icons, optimize, palette, pixel diff, artwork). */
char* qc_image_generate_icons_json(const char* request_json);
char* qc_image_optimize_dir_json(const char* request_json);
char* qc_image_palette_json(const char* request_json);
char* qc_image_pixel_diff_files_json(const char* request_json);
char* qc_image_generate_artwork_json(const char* request_json);

/** ZIP central directory listing, entry read (base64), pure-Rust XZ/DEB extraction, MD5/SHA1/SHA256 text hashing. */
char* qc_zip_list_json(const char* zip_path);
char* qc_zip_read_entry_json(const char* request_json);
char* qc_tar_xz_extract_json(const char* request_json);
char* qc_hash_text_json(const char* text);

/** High-throughput multi-provider AI SSE parser & LSP/MCP Content-Length JSON-RPC framer. */
char* qc_sse_parse_json(const char* request_json);
char* qc_lsp_frame_extract_json(const uint8_t* data, size_t len);

/** Sandboxed pure-Rust WebAssembly (wasmi) plugin inspector & fuel-metered executor. */
char* qc_wasm_inspect_json(const char* wasm_path);
char* qc_wasm_exec_json(const char* request_json);

/** Parallel incremental project knowledge graph & PROJECT_MAP.md generator. */
char* qc_project_graph_refresh_json(const char* request_json);

/** Zero-JSON binary packed grep stream (free with `qc_free_bytes`). */
uint8_t* qc_grep_packed(
    const char* request_json,
    uint64_t cancel_token_id,
    size_t* out_len);

/** Native Rust VT100/ANSI screen grid with dirty-row binary u32 export. */
uint64_t qc_vt_grid_create(uint32_t rows, uint32_t cols);
void qc_vt_grid_write(uint64_t grid_id, const uint8_t* data, size_t len);
void qc_vt_grid_resize(uint64_t grid_id, uint32_t rows, uint32_t cols);
uint32_t* qc_vt_grid_take_dirty_packed(uint64_t grid_id, size_t* out_len);
void qc_vt_grid_free(uint64_t grid_id);
char* qc_vt_grid_snapshot_text(uint64_t grid_id);
uint32_t qc_vt_grid_scrollback_len(uint64_t grid_id);
uint8_t qc_vt_grid_is_alt_screen(uint64_t grid_id);

/** Zero-Copy NativeFinalizer destructor & SIMD rope search returning ZC u32 buffer. */
void qc_zc_free(void* data_ptr);
uint32_t* qc_rope_find_packed_zc(
    uint64_t doc_id,
    const char* query,
    uint8_t case_sensitive,
    uint32_t max_matches,
    size_t* out_len);

/** Embedded pure-Rust ACID B-tree key-value database (redb). */
char* qc_redb_put_json(const char* request_json);
char* qc_redb_get_json(const char* request_json);
char* qc_redb_delete_json(const char* request_json);
char* qc_redb_list_json(const char* request_json);

/** Virtual 1M+ token Infinite Context Engine (redb + HNSW + Trigram + mmap ProjectGraph). */
char* qc_infinite_ctx_remember_json(const char* request_json);
char* qc_infinite_ctx_query_json(const char* request_json);
char* qc_infinite_ctx_stats_json(const char* request_json);

#ifdef __cplusplus
}
#endif

#endif /* QUANTUM_CORE_H */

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

#ifdef __cplusplus
}
#endif

#endif /* QUANTUM_CORE_H */

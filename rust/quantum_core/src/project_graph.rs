//! High-performance incremental project knowledge graph & `PROJECT_MAP.md` generator.
//!
//! Uses parallel `rayon` scanning + zero-backtracking linear scanners (no regex engine
//! overhead) + in-memory and on-disk `mtimeMs` / `sizeBytes` caching.

use std::collections::{BTreeMap, BTreeSet, HashMap};
use std::fs;
use std::path::{Path, PathBuf};
use std::sync::{Mutex, OnceLock};
use std::time::{SystemTime, UNIX_EPOCH};

use rayon::prelude::*;
use serde::{Deserialize, Serialize};

const META_DIR_NAME: &str = ".quantum_ide";
const GRAPH_FILE_NAME: &str = "project_graph.json";
const MAP_FILE_NAME: &str = "PROJECT_MAP.md";
const NOTES_START: &str = "<!-- CUSTOM_NOTES_START -->";
const NOTES_END: &str = "<!-- CUSTOM_NOTES_END -->";
const MAX_FILE_BYTES: u64 = 384 * 1024;

const SKIP_DIRS: &[&str] = &[
    ".git",
    ".dart_tool",
    ".gradle",
    ".idea",
    ".vscode",
    ".quantum_ide",
    ".quantum",
    "node_modules",
    "build",
    "dist",
    "target",
    "__pycache__",
    ".venv",
    "venv",
    "pods",
    "ephemeral",
];

const SOURCE_EXTS: &[&str] = &[
    "dart", "ts", "tsx", "js", "jsx", "mjs", "py", "rs", "go", "kt", "java", "html", "vue",
    "svelte",
];

const SCREEN_SUFFIXES: &[&str] = &[
    "Screen", "Page", "Sheet", "Dialog", "Panel", "View", "Modal", "Tab", "Drawer", "Widget",
    "Card",
];

const JS_COMP_SUFFIXES: &[&str] = &[
    "Screen", "Page", "Sheet", "Dialog", "Panel", "View", "Modal", "Tab", "Drawer", "Layout",
    "Header", "Sidebar",
];

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct IndexedFileRecord {
    #[serde(rename = "mtimeMs", default)]
    pub mtime_ms: i64,
    #[serde(rename = "sizeBytes", default)]
    pub size_bytes: u64,
    #[serde(default)]
    pub imports: Vec<String>,
    #[serde(default)]
    pub screens: Vec<String>,
    #[serde(rename = "uiLabels", default)]
    pub ui_labels: Vec<String>,
    #[serde(default)]
    pub symbols: Vec<String>,
    #[serde(default)]
    pub routes: Vec<String>,
}

#[derive(Debug, Serialize, Deserialize)]
struct PersistedGraph {
    version: u32,
    #[serde(rename = "updatedAt")]
    updated_at: String,
    #[serde(rename = "fileCount")]
    file_count: usize,
    files: BTreeMap<String, IndexedFileRecord>,
}

#[derive(Debug, Deserialize)]
pub struct ProjectGraphRequest {
    pub workspace: String,
    #[serde(default = "default_max_files")]
    pub max_files: usize,
    #[serde(default = "default_max_depth")]
    pub max_depth: usize,
    #[serde(default = "default_true")]
    pub include_records: bool,
    #[serde(default)]
    pub persist: bool,
    #[serde(default)]
    pub force_clear_cache: bool,
}

fn default_max_files() -> usize {
    1200
}
fn default_max_depth() -> usize {
    8
}
fn default_true() -> bool {
    true
}

#[derive(Debug, Serialize)]
pub struct ProjectGraphResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    pub files_indexed: usize,
    pub changed: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub records: Option<BTreeMap<String, IndexedFileRecord>>,
}

fn graph_cache() -> &'static Mutex<HashMap<PathBuf, BTreeMap<String, IndexedFileRecord>>> {
    static CACHE: OnceLock<Mutex<HashMap<PathBuf, BTreeMap<String, IndexedFileRecord>>>> =
        OnceLock::new();
    CACHE.get_or_init(|| Mutex::new(HashMap::new()))
}

#[inline]
fn is_ident_start(b: u8) -> bool {
    b.is_ascii_alphabetic() || b == b'_'
}

#[inline]
fn is_ident_cont(b: u8) -> bool {
    b.is_ascii_alphanumeric() || b == b'_'
}

#[inline]
fn is_word_boundary_before(bytes: &[u8], idx: usize) -> bool {
    idx == 0 || !is_ident_cont(bytes[idx - 1])
}

#[inline]
fn skip_ws(bytes: &[u8], mut i: usize) -> usize {
    while i < bytes.len() && bytes[i].is_ascii_whitespace() {
        i += 1;
    }
    i
}

#[inline]
fn match_keyword_at(bytes: &[u8], i: usize, kw: &[u8]) -> bool {
    bytes.len() >= i + kw.len()
        && &bytes[i..i + kw.len()] == kw
        && (i + kw.len() == bytes.len() || !is_ident_cont(bytes[i + kw.len()]))
}

#[inline]
fn parse_quoted_str(bytes: &[u8], i: usize, max_len: usize) -> Option<(String, usize)> {
    if i >= bytes.len() {
        return None;
    }
    let q = bytes[i];
    if q != b'\'' && q != b'"' {
        return None;
    }
    let start = i + 1;
    let mut end = start;
    while end < bytes.len() && end - start <= max_len {
        let b = bytes[end];
        if b == q {
            if let Ok(s) = std::str::from_utf8(&bytes[start..end]) {
                return Some((s.to_string(), end + 1));
            }
            return None;
        }
        if b == b'\n' || b == b'\\' {
            return None;
        }
        end += 1;
    }
    None
}

#[inline]
fn parse_ident(bytes: &[u8], i: usize) -> Option<(&str, usize)> {
    if i >= bytes.len() || !is_ident_start(bytes[i]) {
        return None;
    }
    let mut end = i + 1;
    while end < bytes.len() && is_ident_cont(bytes[end]) {
        end += 1;
    }
    std::str::from_utf8(&bytes[i..end])
        .ok()
        .map(|s| (s, end))
}

#[inline]
fn push_unique_capped(vec: &mut Vec<String>, seen: &mut BTreeSet<String>, val: String, cap: usize) {
    if vec.len() >= cap || val.is_empty() {
        return;
    }
    if seen.insert(val.clone()) {
        vec.push(val);
    }
}

#[inline]
fn has_letter(s: &str) -> bool {
    s.chars().any(|c| c.is_ascii_alphabetic() || ('\u{0400}'..='\u{04FF}').contains(&c))
}

#[inline]
fn collapse_ws(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    let mut prev_ws = true;
    for c in s.chars() {
        if c.is_whitespace() {
            if !prev_ws {
                out.push(' ');
                prev_ws = true;
            }
        } else {
            out.push(c);
            prev_ws = false;
        }
    }
    if out.ends_with(' ') {
        out.pop();
    }
    out
}

fn has_any_suffix(name: &str, suffixes: &[&str]) -> bool {
    suffixes.iter().any(|s| name.ends_with(s))
}

fn is_source_ext(ext: &str) -> bool {
    SOURCE_EXTS.iter().any(|e| e.eq_ignore_ascii_case(ext))
}

fn analyze_file_content(ext: &str, mtime_ms: i64, size_bytes: u64, text: &str) -> IndexedFileRecord {
    let bytes = text.as_bytes();
    let is_dart = ext == "dart";
    let is_py = ext == "py";
    let is_markup = matches!(ext, "html" | "tsx" | "jsx" | "vue");

    let mut imports = Vec::new();
    let mut imports_seen = BTreeSet::new();
    let mut screens = Vec::new();
    let mut screens_seen = BTreeSet::new();
    let mut symbols = Vec::new();
    let mut symbols_seen = BTreeSet::new();
    let mut ui_labels = Vec::new();
    let mut ui_seen = BTreeSet::new();
    let mut routes = Vec::new();
    let mut routes_seen = BTreeSet::new();

    let mut i = 0;
    let len = bytes.len();
    let mut at_line_start = true;

    while i < len {
        let b = bytes[i];
        if b == b'\n' {
            at_line_start = true;
            i += 1;
            continue;
        }
        let line_start = at_line_start;
        if !b.is_ascii_whitespace() {
            at_line_start = false;
        }

        // Fast skip for irrelevant bytes
        if !matches!(
            b,
            b'i' | b'e' | b'p' | b'r' | b'f' | b'c' | b'm' | b's' | b'T' | b't' | b'l' | b'h'
                | b'a' | b'<' | b'G'
        ) {
            i += 1;
            continue;
        }

        let wb = is_word_boundary_before(bytes, i);

        // 1. Imports
        if imports.len() < 24 && wb {
            if is_dart {
                if match_keyword_at(bytes, i, b"import")
                    || match_keyword_at(bytes, i, b"export")
                    || match_keyword_at(bytes, i, b"part")
                {
                    let kw_len = if b == b'p' { 4 } else { 6 };
                    let j = skip_ws(bytes, i + kw_len);
                    if let Some((s, _)) = parse_quoted_str(bytes, j, 256) {
                        push_unique_capped(&mut imports, &mut imports_seen, s.trim().to_string(), 24);
                    }
                }
            } else if is_py && line_start {
                if match_keyword_at(bytes, i, b"from") {
                    let j = skip_ws(bytes, i + 4);
                    let start = j;
                    let mut end = j;
                    while end < len
                        && (bytes[end].is_ascii_alphanumeric()
                            || bytes[end] == b'_'
                            || bytes[end] == b'.')
                    {
                        end += 1;
                    }
                    if end > start {
                        let k = skip_ws(bytes, end);
                        if match_keyword_at(bytes, k, b"import") {
                            if let Ok(mod_name) = std::str::from_utf8(&bytes[start..end]) {
                                push_unique_capped(
                                    &mut imports,
                                    &mut imports_seen,
                                    mod_name.to_string(),
                                    24,
                                );
                            }
                        }
                    }
                } else if match_keyword_at(bytes, i, b"import") {
                    let j = skip_ws(bytes, i + 6);
                    let start = j;
                    let mut end = j;
                    while end < len
                        && (bytes[end].is_ascii_alphanumeric()
                            || bytes[end] == b'_'
                            || bytes[end] == b'.')
                    {
                        end += 1;
                    }
                    if end > start {
                        if let Ok(mod_name) = std::str::from_utf8(&bytes[start..end]) {
                            push_unique_capped(
                                &mut imports,
                                &mut imports_seen,
                                mod_name.to_string(),
                                24,
                            );
                        }
                    }
                }
            } else if !is_py {
                if match_keyword_at(bytes, i, b"require") {
                    let j = skip_ws(bytes, i + 7);
                    if j < len && bytes[j] == b'(' {
                        let k = skip_ws(bytes, j + 1);
                        if let Some((s, _)) = parse_quoted_str(bytes, k, 256) {
                            push_unique_capped(
                                &mut imports,
                                &mut imports_seen,
                                s.trim().to_string(),
                                24,
                            );
                        }
                    }
                } else if match_keyword_at(bytes, i, b"import")
                    || match_keyword_at(bytes, i, b"export")
                {
                    // Scan to 'from' on the same line or directly quoted string
                    let mut j = i + 6;
                    let line_limit = (j + 160).min(len);
                    while j < line_limit && bytes[j] != b'\n' && bytes[j] != b';' {
                        if is_word_boundary_before(bytes, j) && match_keyword_at(bytes, j, b"from") {
                            let k = skip_ws(bytes, j + 4);
                            if let Some((s, _)) = parse_quoted_str(bytes, k, 256) {
                                push_unique_capped(
                                    &mut imports,
                                    &mut imports_seen,
                                    s.trim().to_string(),
                                    24,
                                );
                            }
                            break;
                        }
                        j += 1;
                    }
                }
            }
        }

        // 2. Classes / screens / symbols
        if wb {
            let mut type_kw_len = 0;
            let mut is_class_kw = false;
            if b == b'c' && match_keyword_at(bytes, i, b"class") {
                type_kw_len = 5;
                is_class_kw = true;
            } else if b == b'e' && match_keyword_at(bytes, i, b"enum") {
                type_kw_len = 4;
            } else if b == b'm' && match_keyword_at(bytes, i, b"mixin") {
                type_kw_len = 5;
            } else if b == b's' && match_keyword_at(bytes, i, b"struct") {
                type_kw_len = 6;
            } else if b == b'i' && match_keyword_at(bytes, i, b"interface") {
                type_kw_len = 9;
            }

            if type_kw_len > 0 {
                let j = skip_ws(bytes, i + type_kw_len);
                if let Some((name, _)) = parse_ident(bytes, j) {
                    if name.as_bytes()[0].is_ascii_uppercase() {
                        if is_class_kw && has_any_suffix(name, SCREEN_SUFFIXES) {
                            push_unique_capped(
                                &mut screens,
                                &mut screens_seen,
                                name.to_string(),
                                12,
                            );
                        } else if name.len() >= 3 && !screens_seen.contains(name) {
                            push_unique_capped(
                                &mut symbols,
                                &mut symbols_seen,
                                name.to_string(),
                                16,
                            );
                        }
                    }
                }
            } else if !is_dart && screens.len() < 12 {
                let kw_len = if b == b'f' && match_keyword_at(bytes, i, b"function") {
                    8
                } else if b == b'c' && match_keyword_at(bytes, i, b"const") {
                    5
                } else {
                    0
                };
                if kw_len > 0 {
                    let j = skip_ws(bytes, i + kw_len);
                    if let Some((name, _)) = parse_ident(bytes, j) {
                        if name.as_bytes()[0].is_ascii_uppercase()
                            && has_any_suffix(name, JS_COMP_SUFFIXES)
                        {
                            push_unique_capped(
                                &mut screens,
                                &mut screens_seen,
                                name.to_string(),
                                12,
                            );
                        }
                    }
                }
            }
        }

        // 3. UI Labels (Text('...'), tooltip: '...', labelText: '...', hintText: '...', aria-label='...', title: Text('...'), label: Text('...'))
        if ui_labels.len() < 18 && wb {
            let label_after_ws = if b == b'T' && match_keyword_at(bytes, i, b"Text") {
                let j = skip_ws(bytes, i + 4);
                if j < len && bytes[j] == b'(' {
                    Some(skip_ws(bytes, j + 1))
                } else {
                    None
                }
            } else if (b == b't' && match_keyword_at(bytes, i, b"tooltip"))
                || (b == b'l' && match_keyword_at(bytes, i, b"labelText"))
                || (b == b'h' && match_keyword_at(bytes, i, b"hintText"))
            {
                let kw_len = if b == b't' {
                    7
                } else if b == b'l' {
                    9
                } else {
                    8
                };
                let j = skip_ws(bytes, i + kw_len);
                if j < len && bytes[j] == b':' {
                    Some(skip_ws(bytes, j + 1))
                } else {
                    None
                }
            } else if b == b'a' && bytes[i..].starts_with(b"aria-label") {
                let j = skip_ws(bytes, i + 10);
                if j < len && bytes[j] == b'=' {
                    Some(skip_ws(bytes, j + 1))
                } else {
                    None
                }
            } else {
                None
            };

            if let Some(pos) = label_after_ws {
                if let Some((raw, _)) = parse_quoted_str(bytes, pos, 42) {
                    let lbl = collapse_ws(&raw);
                    if lbl.chars().count() >= 2
                        && !lbl.contains('$')
                        && !lbl.starts_with("http")
                        && has_letter(&lbl)
                    {
                        push_unique_capped(&mut ui_labels, &mut ui_seen, lbl, 18);
                    }
                }
            }
        }

        // 4. HTML/JSX <button>...</button> and <a>...</a>
        if is_markup && ui_labels.len() < 20 && b == b'<' {
            let tag_len = if bytes[i..].len() > 7
                && bytes[i + 1..i + 7].eq_ignore_ascii_case(b"button")
                && (bytes[i + 7].is_ascii_whitespace() || bytes[i + 7] == b'>')
            {
                6
            } else if bytes[i..].len() > 2
                && (bytes[i + 1] == b'a' || bytes[i + 1] == b'A')
                && (bytes[i + 2].is_ascii_whitespace() || bytes[i + 2] == b'>')
            {
                1
            } else {
                0
            };
            if tag_len > 0 {
                if let Some(close_rel) = bytes[i + 1 + tag_len..].iter().position(|&c| c == b'>') {
                    let text_start = i + 1 + tag_len + close_rel + 1;
                    let text_limit = (text_start + 80).min(len);
                    if let Some(next_lt) = bytes[text_start..text_limit]
                        .iter()
                        .position(|&c| c == b'<' || c == b'\n')
                    {
                        let inner_bytes = &bytes[text_start..text_start + next_lt];
                        let after_lt = text_start + next_lt;
                        let is_close = if tag_len == 6 {
                            bytes[after_lt..].len() >= 9
                                && bytes[after_lt..after_lt + 9]
                                    .eq_ignore_ascii_case(b"</button>")
                        } else {
                            bytes[after_lt..].len() >= 4
                                && bytes[after_lt..after_lt + 4].eq_ignore_ascii_case(b"</a>")
                        };
                        if is_close {
                            if let Ok(inner) = std::str::from_utf8(inner_bytes) {
                                let lbl = collapse_ws(inner);
                                let char_len = lbl.chars().count();
                                if (2..=36).contains(&char_len) && !lbl.contains('{') {
                                    push_unique_capped(&mut ui_labels, &mut ui_seen, lbl, 20);
                                }
                            }
                        }
                    }
                }
            }
        }

        // 5. Routes: path: '/...', route: '/...'
        if routes.len() < 10 && wb {
            let kw_len = if b == b'p' && match_keyword_at(bytes, i, b"path") {
                4
            } else if b == b'r' && match_keyword_at(bytes, i, b"route") {
                5
            } else {
                0
            };
            if kw_len > 0 {
                let j = skip_ws(bytes, i + kw_len);
                if j < len && bytes[j] == b':' {
                    let k = skip_ws(bytes, j + 1);
                    if let Some((raw, _)) = parse_quoted_str(bytes, k, 41) {
                        let r = raw.trim();
                        if r.starts_with('/') && !r.chars().any(|c| c.is_whitespace()) {
                            push_unique_capped(
                                &mut routes,
                                &mut routes_seen,
                                r.to_string(),
                                10,
                            );
                        }
                    }
                }
            }
        }

        i += 1;
    }

    // Ensure symbols never duplicate screens (matching Dart order where screens are parsed first)
    symbols.retain(|s| !screens_seen.contains(s));

    IndexedFileRecord {
        mtime_ms,
        size_bytes,
        imports,
        screens,
        ui_labels,
        symbols,
        routes,
    }
}

fn collect_source_paths(
    dir: &Path,
    root: &Path,
    depth: usize,
    max_depth: usize,
    max_files: usize,
    out: &mut Vec<(String, PathBuf, String)>,
) {
    if out.len() >= max_files || depth > max_depth {
        return;
    }
    let Ok(entries) = fs::read_dir(dir) else {
        return;
    };
    for entry in entries.flatten() {
        if out.len() >= max_files {
            break;
        }
        let path = entry.path();
        let Ok(file_type) = entry.file_type() else {
            continue;
        };
        if file_type.is_symlink() {
            continue;
        }
        let Some(name) = entry.file_name().to_str().map(|s| s.to_string()) else {
            continue;
        };
        if SKIP_DIRS.contains(&name.as_str()) {
            continue;
        }
        if file_type.is_dir() {
            collect_source_paths(&path, root, depth + 1, max_depth, max_files, out);
        } else if file_type.is_file() {
            let ext = path
                .extension()
                .and_then(|e| e.to_str())
                .map(|e| e.to_ascii_lowercase())
                .unwrap_or_default();
            if !is_source_ext(&ext) {
                continue;
            }
            let rel = path
                .strip_prefix(root)
                .unwrap_or(&path)
                .to_string_lossy()
                .replace('\\', "/");
            out.push((rel, path, ext));
        }
    }
}

fn collect_source_files(
    root: &Path,
    max_depth: usize,
    max_files: usize,
) -> Vec<(String, PathBuf, String, i64, u64)> {
    let mut paths = Vec::new();
    collect_source_paths(root, root, 0, max_depth, max_files, &mut paths);
    // Stat all discovered source files in parallel across rayon workers.
    paths
        .into_par_iter()
        .filter_map(|(rel, path, ext)| {
            let meta = fs::metadata(&path).ok()?;
            let size_bytes = meta.len();
            if size_bytes > MAX_FILE_BYTES {
                return None;
            }
            let mtime_ms = meta
                .modified()
                .ok()
                .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
                .map(|d| d.as_millis() as i64)
                .unwrap_or(0);
            Some((rel, path, ext, mtime_ms, size_bytes))
        })
        .collect()
}

fn extract_custom_notes(map_path: &Path) -> String {
    let Ok(content) = fs::read_to_string(map_path) else {
        return String::new();
    };
    if let (Some(s), Some(e)) = (content.find(NOTES_START), content.find(NOTES_END)) {
        if e > s {
            return content[s + NOTES_START.len()..e].trim().to_string();
        }
    }
    String::new()
}

fn render_markdown(records: &BTreeMap<String, IndexedFileRecord>, custom_notes: &str) -> String {
    let mut out = String::with_capacity(4096);
    let secs = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0);
    out.push_str("# Project Map (auto-maintained by Quantum IDE Roxum)\n\n");
    out.push_str(&format!(
        "Generated: `unix:{secs}` · Files indexed: **{}**\n",
        records.len()
    ));
    out.push_str(
        "> Read this file first on every new chat instead of rescanning the whole project.\n\n",
    );

    // Folders summary
    let mut folder_counts: HashMap<String, usize> = HashMap::new();
    for rel in records.keys() {
        let mut parts = rel.split('/');
        let first = parts.next().unwrap_or("");
        let top = match parts.next() {
            Some(second) => format!("{first}/{second}"),
            None => first.to_string(),
        };
        *folder_counts.entry(top).or_insert(0) += 1;
    }
    let mut top_folders: Vec<(String, usize)> = folder_counts.into_iter().collect();
    top_folders.sort_by(|a, b| b.1.cmp(&a.1).then_with(|| a.0.cmp(&b.0)));
    out.push_str("## Folders\n");
    for (folder, count) in top_folders.into_iter().take(24) {
        out.push_str(&format!("- `{folder}` ({count} files)\n"));
    }
    out.push('\n');

    // Routes
    let mut routes = Vec::new();
    for (rel, rec) in records {
        for r in &rec.routes {
            routes.push(format!("- `{r}` → `{rel}`"));
        }
    }
    if !routes.is_empty() {
        out.push_str("## Routes\n");
        for line in routes.into_iter().take(30) {
            out.push_str(&line);
            out.push('\n');
        }
        out.push('\n');
    }

    // Screens, Windows, Tabs & Buttons (BTreeMap is already sorted by key!)
    out.push_str("## Screens, Windows, Tabs & Buttons\n");
    let mut ui_count = 0;
    for (rel, rec) in records {
        if rec.screens.is_empty() && rec.ui_labels.is_empty() {
            continue;
        }
        if ui_count >= 80 {
            break;
        }
        let mut parts = Vec::with_capacity(2);
        if !rec.screens.is_empty() {
            let sc: Vec<&str> = rec.screens.iter().take(4).map(|s| s.as_str()).collect();
            parts.push(format!("UI: {}", sc.join(", ")));
        }
        if !rec.ui_labels.is_empty() {
            let lb: Vec<String> = rec
                .ui_labels
                .iter()
                .take(8)
                .map(|s| format!("\"{s}\""))
                .collect();
            parts.push(format!("Labels: {}", lb.join(", ")));
        }
        out.push_str(&format!("- `{rel}` — {}\n", parts.join(" | ")));
        ui_count += 1;
    }
    out.push('\n');

    // Core Classes & Services
    let mut key_files: Vec<(&String, &IndexedFileRecord)> = records
        .iter()
        .filter(|(_, r)| !r.symbols.is_empty())
        .collect();
    key_files.sort_by(|a, b| b.1.symbols.len().cmp(&a.1.symbols.len()).then_with(|| a.0.cmp(b.0)));
    out.push_str("## Core Classes & Services\n");
    for (rel, rec) in key_files.into_iter().take(40) {
        let syms: Vec<&str> = rec.symbols.iter().take(6).map(|s| s.as_str()).collect();
        out.push_str(&format!("- `{rel}`: {}\n", syms.join(", ")));
    }
    out.push('\n');

    out.push_str("## Custom Notes (persisted across chats)\n");
    out.push_str(NOTES_START);
    out.push('\n');
    if !custom_notes.is_empty() {
        out.push_str(custom_notes);
        out.push('\n');
    }
    out.push_str(NOTES_END);
    out.push('\n');
    out
}

const BIN_CACHE_FILE_NAME: &str = "project_graph.qbg";
const BIN_MAGIC: &[u8; 4] = b"QBG1";

fn atomic_write_bytes(target: &Path, content: &[u8]) -> std::io::Result<()> {
    if let Some(parent) = target.parent() {
        fs::create_dir_all(parent)?;
    }
    let tmp = target.with_extension(format!(
        "{}.tmp",
        target.extension().and_then(|e| e.to_str()).unwrap_or("out")
    ));
    fs::write(&tmp, content)?;
    fs::rename(&tmp, target)?;
    Ok(())
}

fn atomic_write(target: &Path, content: &str) -> std::io::Result<()> {
    atomic_write_bytes(target, content.as_bytes())
}

#[inline]
fn write_str(out: &mut Vec<u8>, s: &str) {
    let b = s.as_bytes();
    out.extend_from_slice(&(b.len() as u32).to_le_bytes());
    out.extend_from_slice(b);
}

#[inline]
fn write_str_vec(out: &mut Vec<u8>, v: &[String]) {
    out.extend_from_slice(&(v.len() as u16).to_le_bytes());
    for s in v {
        write_str(out, s);
    }
}

#[inline]
fn read_u16(data: &[u8], pos: &mut usize) -> Option<u16> {
    if *pos + 2 > data.len() {
        return None;
    }
    let v = u16::from_le_bytes([data[*pos], data[*pos + 1]]);
    *pos += 2;
    Some(v)
}

#[inline]
fn read_u32(data: &[u8], pos: &mut usize) -> Option<u32> {
    if *pos + 4 > data.len() {
        return None;
    }
    let v = u32::from_le_bytes([data[*pos], data[*pos + 1], data[*pos + 2], data[*pos + 3]]);
    *pos += 4;
    Some(v)
}

#[inline]
fn read_i64(data: &[u8], pos: &mut usize) -> Option<i64> {
    if *pos + 8 > data.len() {
        return None;
    }
    let arr: [u8; 8] = data[*pos..*pos + 8].try_into().ok()?;
    *pos += 8;
    Some(i64::from_le_bytes(arr))
}

#[inline]
fn read_u64(data: &[u8], pos: &mut usize) -> Option<u64> {
    if *pos + 8 > data.len() {
        return None;
    }
    let arr: [u8; 8] = data[*pos..*pos + 8].try_into().ok()?;
    *pos += 8;
    Some(u64::from_le_bytes(arr))
}

#[inline]
fn read_str(data: &[u8], pos: &mut usize) -> Option<String> {
    let len = read_u32(data, pos)? as usize;
    if *pos + len > data.len() {
        return None;
    }
    let s = std::str::from_utf8(&data[*pos..*pos + len]).ok()?.to_string();
    *pos += len;
    Some(s)
}

#[inline]
fn read_str_vec(data: &[u8], pos: &mut usize) -> Option<Vec<String>> {
    let count = read_u16(data, pos)? as usize;
    let mut out = Vec::with_capacity(count);
    for _ in 0..count {
        out.push(read_str(data, pos)?);
    }
    Some(out)
}

pub fn encode_binary_cache(records: &BTreeMap<String, IndexedFileRecord>) -> Vec<u8> {
    let mut out = Vec::with_capacity(records.len() * 128 + 16);
    out.extend_from_slice(BIN_MAGIC);
    out.extend_from_slice(&(records.len() as u32).to_le_bytes());
    for (rel, rec) in records {
        write_str(&mut out, rel);
        out.extend_from_slice(&rec.mtime_ms.to_le_bytes());
        out.extend_from_slice(&rec.size_bytes.to_le_bytes());
        write_str_vec(&mut out, &rec.imports);
        write_str_vec(&mut out, &rec.screens);
        write_str_vec(&mut out, &rec.ui_labels);
        write_str_vec(&mut out, &rec.symbols);
        write_str_vec(&mut out, &rec.routes);
    }
    out
}

pub fn decode_binary_cache(data: &[u8]) -> Option<BTreeMap<String, IndexedFileRecord>> {
    if data.len() < 8 || &data[0..4] != BIN_MAGIC {
        return None;
    }
    let mut pos = 4;
    let count = read_u32(data, &mut pos)? as usize;
    let mut records = BTreeMap::new();
    for _ in 0..count {
        let rel = read_str(data, &mut pos)?;
        let mtime_ms = read_i64(data, &mut pos)?;
        let size_bytes = read_u64(data, &mut pos)?;
        let imports = read_str_vec(data, &mut pos)?;
        let screens = read_str_vec(data, &mut pos)?;
        let ui_labels = read_str_vec(data, &mut pos)?;
        let symbols = read_str_vec(data, &mut pos)?;
        let routes = read_str_vec(data, &mut pos)?;
        records.insert(
            rel,
            IndexedFileRecord {
                mtime_ms,
                size_bytes,
                imports,
                screens,
                ui_labels,
                symbols,
                routes,
            },
        );
    }
    Some(records)
}

pub fn run_project_graph_refresh(req: ProjectGraphRequest) -> ProjectGraphResponse {
    let trimmed = req.workspace.trim();
    if trimmed.is_empty() {
        return ProjectGraphResponse {
            ok: false,
            error: Some("workspace path is empty".to_string()),
            files_indexed: 0,
            changed: false,
            records: None,
        };
    }
    let root = PathBuf::from(trimmed);
    if !root.is_dir() {
        return ProjectGraphResponse {
            ok: true,
            error: None,
            files_indexed: 0,
            changed: false,
            records: if req.include_records {
                Some(BTreeMap::new())
            } else {
                None
            },
        };
    }
    let canonical = fs::canonicalize(&root).unwrap_or_else(|_| root.clone());
    let meta_dir = root.join(META_DIR_NAME);
    let bin_cache_path = meta_dir.join(BIN_CACHE_FILE_NAME);
    let graph_path = meta_dir.join(GRAPH_FILE_NAME);
    let map_path = meta_dir.join(MAP_FILE_NAME);

    let mut from_mem_cache = false;
    let mut records: BTreeMap<String, IndexedFileRecord> = if req.force_clear_cache {
        if let Ok(mut guard) = graph_cache().lock() {
            guard.remove(&canonical);
        }
        BTreeMap::new()
    } else if let Ok(guard) = graph_cache().lock() {
        if let Some(existing) = guard.get(&canonical) {
            from_mem_cache = true;
            existing.clone()
        } else {
            BTreeMap::new()
        }
    } else {
        BTreeMap::new()
    };

    if records.is_empty() && !req.force_clear_cache {
        // Prefer OS-level mmap zero-copy binary cache (.qbg), fall back to legacy JSON once.
        if bin_cache_path.is_file() {
            if let Ok(mapped) = crate::mmap_cache::MmapCache::open(&bin_cache_path) {
                if let Some(decoded) = decode_binary_cache(mapped.as_bytes()) {
                    records = decoded;
                }
            }
        }
        if records.is_empty() && graph_path.is_file() {
            if let Ok(raw) = fs::read_to_string(&graph_path) {
                if let Ok(persisted) = serde_json::from_str::<PersistedGraph>(&raw) {
                    records = persisted.files;
                }
            }
        }
    }

    let discovered = collect_source_files(&root, req.max_depth, req.max_files);

    let mut seen: BTreeSet<String> = BTreeSet::new();
    let mut dirty: Vec<(String, PathBuf, String, i64, u64)> = Vec::new();

    for (rel, path, ext, mtime_ms, size_bytes) in discovered {
        seen.insert(rel.clone());
        let up_to_date = records
            .get(&rel)
            .is_some_and(|c| c.mtime_ms == mtime_ms && c.size_bytes == size_bytes);
        if !up_to_date {
            dirty.push((rel, path, ext, mtime_ms, size_bytes));
        }
    }

    let mut changed = !dirty.is_empty();

    // Parse all dirty files in parallel via rayon!
    if !dirty.is_empty() {
        let parsed: Vec<(String, IndexedFileRecord)> = dirty
            .into_par_iter()
            .filter_map(|(rel, path, ext, mtime_ms, size_bytes)| {
                let text = fs::read_to_string(&path).ok()?;
                Some((rel, analyze_file_content(&ext, mtime_ms, size_bytes, &text)))
            })
            .collect();
        for (rel, rec) in parsed {
            records.insert(rel, rec);
        }
    }

    // Prune deleted files
    let before_len = records.len();
    records.retain(|k, _| seen.contains(k));
    if records.len() != before_len {
        changed = true;
    }

    if changed || !from_mem_cache {
        if let Ok(mut guard) = graph_cache().lock() {
            guard.insert(canonical, records.clone());
        }
    }

    if req.persist && (changed || !bin_cache_path.is_file() || !map_path.is_file()) {
        let custom_notes = extract_custom_notes(&map_path);
        let bin = encode_binary_cache(&records);
        let _ = atomic_write_bytes(&bin_cache_path, &bin);
        let md = render_markdown(&records, &custom_notes);
        let _ = atomic_write(&map_path, &md);
    }

    let files_indexed = records.len();
    ProjectGraphResponse {
        ok: true,
        error: None,
        files_indexed,
        changed,
        records: if req.include_records {
            Some(records)
        } else {
            None
        },
    }
}

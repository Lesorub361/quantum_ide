use std::collections::HashMap;
use std::fs;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicU64, AtomicUsize, Ordering};
use std::sync::{Arc, Mutex, OnceLock};

use globset::{GlobBuilder, GlobMatcher};
use grep_regex::RegexMatcherBuilder;
use grep_searcher::sinks::UTF8;
use grep_searcher::{BinaryDetection, SearcherBuilder};
use ignore::WalkBuilder;
use rayon::prelude::*;
use serde::{Deserialize, Serialize};

static NEXT_TOKEN_ID: AtomicU64 = AtomicU64::new(1);

fn cancel_registry() -> &'static Mutex<HashMap<u64, Arc<AtomicBool>>> {
    static REG: OnceLock<Mutex<HashMap<u64, Arc<AtomicBool>>>> = OnceLock::new();
    REG.get_or_init(|| Mutex::new(HashMap::new()))
}

pub fn create_cancel_token() -> u64 {
    let id = NEXT_TOKEN_ID.fetch_add(1, Ordering::Relaxed);
    if let Ok(mut guard) = cancel_registry().lock() {
        guard.insert(id, Arc::new(AtomicBool::new(false)));
    }
    id
}

pub fn signal_cancel_token(id: u64) {
    if id == 0 {
        return;
    }
    if let Ok(guard) = cancel_registry().lock() {
        if let Some(flag) = guard.get(&id) {
            flag.store(true, Ordering::SeqCst);
        }
    }
}

pub fn free_cancel_token(id: u64) {
    if id == 0 {
        return;
    }
    if let Ok(mut guard) = cancel_registry().lock() {
        guard.remove(&id);
    }
}

pub fn lookup_cancel_flag(id: u64) -> Option<Arc<AtomicBool>> {
    if id == 0 {
        return None;
    }
    cancel_registry()
        .lock()
        .ok()
        .and_then(|g| g.get(&id).cloned())
}

fn is_cancelled(flag: &Option<Arc<AtomicBool>>) -> bool {
    flag.as_ref().is_some_and(|f| f.load(Ordering::Relaxed))
}

const IGNORED_DIRS: &[&str] = &[
    ".git",
    ".dart_tool",
    ".gradle",
    ".idea",
    ".quantum",
    "node_modules",
    "build",
    "dist",
    "target",
    "Pods",
    "__pycache__",
    ".venv",
    "venv",
    "ephemeral",
];

pub fn should_skip_dir_name(name: &str) -> bool {
    IGNORED_DIRS.contains(&name)
}

#[derive(Debug, Deserialize)]
pub struct GrepRequest {
    pub workspace: String,
    pub query: String,
    #[serde(default)]
    pub is_regex: bool,
    #[serde(default)]
    pub case_sensitive: bool,
    #[serde(default)]
    pub whole_word: bool,
    #[serde(default)]
    pub directory: Option<String>,
    #[serde(default)]
    pub glob: Option<String>,
    #[serde(default = "default_max_matches")]
    pub max_matches: usize,
    #[serde(default = "default_max_files")]
    pub max_files: usize,
}

fn default_max_matches() -> usize {
    5000
}
fn default_max_files() -> usize {
    500
}

#[derive(Debug, Serialize)]
pub struct GrepMatch {
    pub line: usize,
    pub start: usize,
    pub end: usize,
    pub text: String,
}

#[derive(Debug, Serialize)]
pub struct GrepFileGroup {
    pub path: String,
    pub relative_path: String,
    pub matches: Vec<GrepMatch>,
}

#[derive(Debug, Serialize)]
pub struct GrepResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    pub cancelled: bool,
    pub truncated: bool,
    pub total_matches: usize,
    pub files_scanned: usize,
    pub groups: Vec<GrepFileGroup>,
}

pub fn run_grep(req: GrepRequest, cancel_token_id: u64) -> GrepResponse {
    if req.query.is_empty() {
        return GrepResponse {
            ok: true,
            error: None,
            cancelled: false,
            truncated: false,
            total_matches: 0,
            files_scanned: 0,
            groups: Vec::new(),
        };
    }

    let workspace = PathBuf::from(&req.workspace);
    let search_root = match &req.directory {
        Some(d) if !d.trim().is_empty() => {
            let p = PathBuf::from(d);
            if p.is_absolute() { p } else { workspace.join(p) }
        }
        _ => workspace.clone(),
    };

    if !search_root.exists() {
        return GrepResponse {
            ok: false,
            error: Some(format!("Directory not found: {}", search_root.display())),
            cancelled: false,
            truncated: false,
            total_matches: 0,
            files_scanned: 0,
            groups: Vec::new(),
        };
    }

    let mut pattern = if req.is_regex {
        req.query.clone()
    } else {
        regex_escape(&req.query)
    };
    if req.whole_word {
        pattern = format!(r"\b(?:{pattern})\b");
    }

    let matcher = match RegexMatcherBuilder::new()
        .case_insensitive(!req.case_sensitive)
        .line_terminator(Some(b'\n'))
        .build(&pattern)
    {
        Ok(m) => m,
        Err(e) => {
            return GrepResponse {
                ok: false,
                error: Some(format!("Invalid regex: {e}")),
                cancelled: false,
                truncated: false,
                total_matches: 0,
                files_scanned: 0,
                groups: Vec::new(),
            };
        }
    };

    let glob_matcher: Option<GlobMatcher> = req.glob.as_deref().and_then(|g| {
        let trimmed = g.trim();
        if trimmed.is_empty() {
            return None;
        }
        GlobBuilder::new(trimmed)
            .literal_separator(false)
            .build()
            .ok()
            .map(|gl| gl.compile_matcher())
    });

    let cancel_flag = lookup_cancel_flag(cancel_token_id);
    let candidate_files = collect_walk_files(&search_root, &workspace, &glob_matcher, &cancel_flag);
    if is_cancelled(&cancel_flag) {
        return GrepResponse {
            ok: true,
            error: None,
            cancelled: true,
            truncated: false,
            total_matches: 0,
            files_scanned: 0,
            groups: Vec::new(),
        };
    }

    let files_scanned = candidate_files.len();
    let total_matches_counter = AtomicUsize::new(0);
    let max_matches = req.max_matches.max(1);
    let truncated_flag = AtomicBool::new(false);

    let mut groups: Vec<GrepFileGroup> = candidate_files
        .par_iter()
        .filter_map(|(full_path, rel_path)| {
            if is_cancelled(&cancel_flag)
                || total_matches_counter.load(Ordering::Relaxed) >= max_matches
            {
                return None;
            }
            if let Ok(meta) = fs::metadata(full_path) {
                if meta.len() > 4 * 1024 * 1024 {
                    return None;
                }
            }

            let mut searcher = SearcherBuilder::new()
                .binary_detection(BinaryDetection::quit(b'\x00'))
                .line_number(true)
                .build();

            let mut matches: Vec<GrepMatch> = Vec::new();
            let _ = searcher.search_path(
                &matcher,
                full_path,
                UTF8(|line_num, line| {
                    if is_cancelled(&cancel_flag) {
                        return Ok(false);
                    }
                    let clean_line = line.trim_end_matches(&['\r', '\n'][..]);
                    let line_bytes = clean_line.as_bytes();
                    use grep_matcher::Matcher;
                    let mut pos = 0usize;
                    while pos <= line_bytes.len() {
                        match matcher.find_at(line_bytes, pos) {
                            Ok(Some(m)) => {
                                let prev = total_matches_counter.fetch_add(1, Ordering::Relaxed);
                                if prev >= max_matches {
                                    truncated_flag.store(true, Ordering::Relaxed);
                                    return Ok(false);
                                }
                                let start_char =
                                    clean_line[..m.start().min(clean_line.len())].chars().count();
                                let end_char =
                                    clean_line[..m.end().min(clean_line.len())].chars().count();
                                let snippet = if clean_line.len() > 280 {
                                    clean_line.chars().take(280).collect::<String>()
                                } else {
                                    clean_line.to_string()
                                };
                                matches.push(GrepMatch {
                                    line: line_num as usize,
                                    start: start_char,
                                    end: end_char,
                                    text: snippet,
                                });
                                pos = if m.end() > pos { m.end() } else { pos + 1 };
                            }
                            _ => break,
                        }
                    }
                    Ok(true)
                }),
            );

            if matches.is_empty() {
                None
            } else {
                Some(GrepFileGroup {
                    path: full_path.to_string_lossy().to_string(),
                    relative_path: rel_path.clone(),
                    matches,
                })
            }
        })
        .collect();

    groups.sort_by(|a, b| a.relative_path.cmp(&b.relative_path));
    if groups.len() > req.max_files {
        groups.truncate(req.max_files);
        truncated_flag.store(true, Ordering::Relaxed);
    }
    let total_matches: usize = groups.iter().map(|g| g.matches.len()).sum();

    GrepResponse {
        ok: true,
        error: None,
        cancelled: is_cancelled(&cancel_flag),
        truncated: truncated_flag.load(Ordering::Relaxed),
        total_matches,
        files_scanned,
        groups,
    }
}

/// Zero-JSON binary packed grep response.
///
/// Layout (all integers little-endian):
///   [ok_u8, flags_u8 (bit0=cancelled, bit1=truncated),
///    files_scanned_u32, total_matches_u32, group_count_u32,
///    for each group:
///      rel_path_len_u32, rel_path_utf8, match_count_u32,
///      for each match:
///        line_u32, start_u32, end_u32, text_len_u32, text_utf8]
pub fn run_grep_packed(req: GrepRequest, cancel_token_id: u64) -> Vec<u8> {
    // Fast path: pure-Rust Trigram Inverted Index for literal workspace-wide queries!
    let resp = if cancel_token_id == 0 || !is_cancelled(&lookup_cancel_flag(cancel_token_id)) {
        if let Some((files_scanned, total_matches, truncated, groups)) =
            crate::trigram_index::search_literal(&req)
        {
            GrepResponse {
                ok: true,
                error: None,
                cancelled: false,
                truncated,
                total_matches,
                files_scanned,
                groups,
            }
        } else {
            run_grep(req, cancel_token_id)
        }
    } else {
        GrepResponse {
            ok: true,
            error: None,
            cancelled: true,
            truncated: false,
            total_matches: 0,
            files_scanned: 0,
            groups: Vec::new(),
        }
    };
    let mut out = Vec::with_capacity(14 + resp.total_matches * 48);
    out.push(u8::from(resp.ok));
    let flags = u8::from(resp.cancelled) | (u8::from(resp.truncated) << 1);
    out.push(flags);
    out.extend_from_slice(&(resp.files_scanned as u32).to_le_bytes());
    out.extend_from_slice(&(resp.total_matches as u32).to_le_bytes());
    out.extend_from_slice(&(resp.groups.len() as u32).to_le_bytes());
    for g in &resp.groups {
        let pb = g.relative_path.as_bytes();
        out.extend_from_slice(&(pb.len() as u32).to_le_bytes());
        out.extend_from_slice(pb);
        out.extend_from_slice(&(g.matches.len() as u32).to_le_bytes());
        for m in &g.matches {
            out.extend_from_slice(&(m.line as u32).to_le_bytes());
            out.extend_from_slice(&(m.start as u32).to_le_bytes());
            out.extend_from_slice(&(m.end as u32).to_le_bytes());
            let tb = m.text.as_bytes();
            out.extend_from_slice(&(tb.len() as u32).to_le_bytes());
            out.extend_from_slice(tb);
        }
    }
    out
}

fn collect_walk_files(
    search_root: &Path,
    workspace: &Path,
    glob_matcher: &Option<GlobMatcher>,
    cancel_flag: &Option<Arc<AtomicBool>>,
) -> Vec<(PathBuf, String)> {
    let mut builder = WalkBuilder::new(search_root);
    builder
        .hidden(false)
        .git_ignore(true)
        .git_global(false)
        .git_exclude(true)
        .follow_links(false)
        .filter_entry(|entry| {
            if entry.depth() == 0 {
                return true;
            }
            if entry.file_type().is_some_and(|ft| ft.is_dir()) {
                if let Some(name) = entry.file_name().to_str() {
                    if should_skip_dir_name(name) {
                        return false;
                    }
                }
            }
            true
        });

    let mut files = Vec::new();
    for entry in builder.build().flatten() {
        if is_cancelled(cancel_flag) {
            break;
        }
        if !entry.file_type().is_some_and(|ft| ft.is_file()) {
            continue;
        }
        let path = entry.into_path();
        let rel = path
            .strip_prefix(workspace)
            .unwrap_or(&path)
            .to_string_lossy()
            .replace('\\', "/");
        if let Some(gm) = glob_matcher {
            let file_name = path.file_name().and_then(|n| n.to_str()).unwrap_or("");
            if !gm.is_match(&rel) && !gm.is_match(file_name) {
                continue;
            }
        }
        files.push((path, rel));
    }
    files
}

fn regex_escape(s: &str) -> String {
    let mut out = String::with_capacity(s.len() + 8);
    for ch in s.chars() {
        if matches!(
            ch,
            '\\' | '.' | '+' | '*' | '?' | '(' | ')' | '|' | '[' | ']' | '{' | '}' | '^' | '$'
        ) {
            out.push('\\');
        }
        out.push(ch);
    }
    out
}

#[derive(Debug, Deserialize)]
pub struct GlobRequest {
    pub workspace: String,
    pub pattern: String,
    #[serde(default)]
    pub directory: Option<String>,
    #[serde(default = "default_glob_limit")]
    pub max_results: usize,
}

fn default_glob_limit() -> usize {
    1000
}

#[derive(Debug, Serialize)]
pub struct GlobResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    pub truncated: bool,
    pub paths: Vec<String>,
}

pub fn run_glob(req: GlobRequest, cancel_token_id: u64) -> GlobResponse {
    let workspace = PathBuf::from(&req.workspace);
    let search_root = match &req.directory {
        Some(d) if !d.trim().is_empty() => {
            let p = PathBuf::from(d);
            if p.is_absolute() { p } else { workspace.join(p) }
        }
        _ => workspace.clone(),
    };
    if !search_root.exists() {
        return GlobResponse {
            ok: false,
            error: Some(format!("Directory not found: {}", search_root.display())),
            truncated: false,
            paths: Vec::new(),
        };
    }

    let raw_pat = req.pattern.trim();
    let matcher = if raw_pat.is_empty() || raw_pat == "*" || raw_pat == "**/*" {
        None
    } else {
        match GlobBuilder::new(raw_pat).literal_separator(false).build() {
            Ok(g) => Some(g.compile_matcher()),
            Err(e) => {
                return GlobResponse {
                    ok: false,
                    error: Some(format!("Invalid glob pattern: {e}")),
                    truncated: false,
                    paths: Vec::new(),
                };
            }
        }
    };

    let cancel_flag = lookup_cancel_flag(cancel_token_id);
    let files = collect_walk_files(&search_root, &workspace, &matcher, &cancel_flag);
    let mut paths: Vec<String> = files.into_iter().map(|(_, rel)| rel).collect();
    paths.sort();
    let truncated = paths.len() > req.max_results;
    if truncated {
        paths.truncate(req.max_results);
    }

    GlobResponse {
        ok: true,
        error: None,
        truncated,
        paths,
    }
}

#[derive(Debug, Serialize)]
pub struct DiskFileEntry {
    pub name: String,
    pub path: String,
    pub size_bytes: u64,
}

#[derive(Debug, Serialize)]
pub struct DiskUsageResponse {
    pub ok: bool,
    pub exists: bool,
    pub total_bytes: u64,
    pub root_files_bytes: u64,
    pub folder_sizes: HashMap<String, u64>,
    pub top_files: Vec<DiskFileEntry>,
}

pub fn run_disk_usage(workspace_path: &str, top_limit: usize) -> DiskUsageResponse {
    let root = PathBuf::from(workspace_path);
    if !root.exists() {
        return DiskUsageResponse {
            ok: true,
            exists: false,
            total_bytes: 0,
            root_files_bytes: 0,
            folder_sizes: HashMap::new(),
            top_files: Vec::new(),
        };
    }

    // Walk all files without skipping .git/build so disk usage reflects real footprint.
    let entries: Vec<PathBuf> = WalkBuilder::new(&root)
        .hidden(false)
        .git_ignore(false)
        .git_global(false)
        .git_exclude(false)
        .follow_links(false)
        .build()
        .flatten()
        .filter(|e| e.file_type().is_some_and(|ft| ft.is_file()))
        .map(|e| e.into_path())
        .collect();

    let stats: Vec<(PathBuf, u64)> = entries
        .par_iter()
        .filter_map(|p| fs::metadata(p).ok().map(|m| (p.clone(), m.len())))
        .collect();

    let mut total_bytes = 0u64;
    let mut root_files_bytes = 0u64;
    let mut folder_sizes: HashMap<String, u64> = HashMap::new();
    let mut all_files: Vec<DiskFileEntry> = Vec::with_capacity(stats.len());

    for (path, size) in stats {
        total_bytes = total_bytes.saturating_add(size);
        if let Ok(rel) = path.strip_prefix(&root) {
            let mut comps = rel.components();
            if let (Some(first), Some(_)) = (comps.next(), comps.next()) {
                let top_dir = first.as_os_str().to_string_lossy().to_string();
                *folder_sizes.entry(top_dir).or_insert(0) += size;
            } else {
                root_files_bytes = root_files_bytes.saturating_add(size);
            }
        }
        let name = path
            .file_name()
            .map(|n| n.to_string_lossy().to_string())
            .unwrap_or_default();
        all_files.push(DiskFileEntry {
            name,
            path: path.to_string_lossy().to_string(),
            size_bytes: size,
        });
    }

    all_files.sort_by(|a, b| b.size_bytes.cmp(&a.size_bytes));
    all_files.truncate(top_limit.max(1));

    DiskUsageResponse {
        ok: true,
        exists: true,
        total_bytes,
        root_files_bytes,
        folder_sizes,
        top_files: all_files,
    }
}

#[derive(Debug, Serialize)]
pub struct TodoItemOut {
    pub file_path: String,
    pub absolute_path: String,
    pub line: usize,
    pub text: String,
    pub kind: String,
}

#[derive(Debug, Serialize)]
pub struct TodoScanResponse {
    pub ok: bool,
    pub items: Vec<TodoItemOut>,
}

const TODO_EXTS: &[&str] = &[
    "dart", "ts", "js", "tsx", "jsx", "py", "java", "kt", "kts", "swift", "go", "rs", "c", "cpp",
    "h", "hpp", "sh", "yaml", "yml", "html", "css",
];

pub fn run_todo_scan(workspace_path: &str) -> TodoScanResponse {
    let root = PathBuf::from(workspace_path);
    if !root.exists() {
        return TodoScanResponse {
            ok: true,
            items: Vec::new(),
        };
    }

    let files = collect_walk_files(&root, &root, &None, &None);
    let mut items: Vec<TodoItemOut> = files
        .par_iter()
        .filter_map(|(path, rel)| {
            let ext = path.extension()?.to_str()?.to_ascii_lowercase();
            if !TODO_EXTS.contains(&ext.as_str()) {
                return None;
            }
            if fs::metadata(path).ok()?.len() > 512 * 1024 {
                return None;
            }
            let content = fs::read_to_string(path).ok()?;
            let mut local = Vec::new();
            let abs = path.to_string_lossy().to_string();
            for (idx, line) in content.lines().enumerate() {
                if let Some((kind, text)) = parse_todo_comment_line(line) {
                    local.push(TodoItemOut {
                        file_path: rel.clone(),
                        absolute_path: abs.clone(),
                        line: idx + 1,
                        text,
                        kind: kind.to_string(),
                    });
                }
            }
            Some(local)
        })
        .flatten()
        .collect();

    fn kind_rank(k: &str) -> u8 {
        match k {
            "FIXME" => 0,
            "BUG" => 1,
            "TODO" => 2,
            "HACK" => 3,
            "XXX" => 4,
            _ => 5,
        }
    }

    items.sort_by(|a, b| {
        kind_rank(&a.kind)
            .cmp(&kind_rank(&b.kind))
            .then_with(|| a.file_path.cmp(&b.file_path))
            .then_with(|| a.line.cmp(&b.line))
    });

    TodoScanResponse { ok: true, items }
}

fn parse_todo_comment_line(line: &str) -> Option<(&'static str, String)> {
    // Locate a comment prefix first so identifiers like TodoItem are never matched.
    let comment_pos = ["//", "/*", "<!--", "#", "*"]
        .iter()
        .filter_map(|prefix| {
            let trimmed = line.trim_start();
            if *prefix == "*" && !trimmed.starts_with('*') {
                return None;
            }
            line.find(prefix).map(|pos| pos + prefix.len())
        })
        .min()?;

    let rest = line[comment_pos..].trim_start();
    for kind in ["FIXME", "BUG", "TODO", "HACK", "XXX"] {
        if let Some(after) = rest.strip_prefix(kind) {
            let boundary_ok = after
                .chars()
                .next()
                .is_none_or(|c| !c.is_alphanumeric() && c != '_');
            if !boundary_ok {
                continue;
            }
            let mut body = after.trim_start_matches([':', ' ', '\t', '-']);
            body = body.trim_end();
            body = body
                .strip_suffix("*/")
                .or_else(|| body.strip_suffix("-->"))
                .unwrap_or(body)
                .trim();
            let text = if body.is_empty() {
                kind.to_string()
            } else if body.chars().count() > 120 {
                format!("{}...", body.chars().take(120).collect::<String>())
            } else {
                body.to_string()
            };
            return Some((kind, text));
        }
    }
    None
}

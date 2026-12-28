use std::collections::{HashMap, HashSet};
use std::fs;
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex, OnceLock};
use std::time::{Instant, UNIX_EPOCH};

const SEMANTIC_CACHE_TTL_MS: u128 = 1500;

struct SemanticWorkspaceSnapshot {
    docs: Vec<Arc<CachedDoc>>,
    avg_dl: f64,
    last_refresh: Instant,
}

fn semantic_snapshot_cache() -> &'static Mutex<HashMap<PathBuf, SemanticWorkspaceSnapshot>> {
    static SNAP: OnceLock<Mutex<HashMap<PathBuf, SemanticWorkspaceSnapshot>>> = OnceLock::new();
    SNAP.get_or_init(|| Mutex::new(HashMap::new()))
}

use ignore::WalkBuilder;
use rayon::prelude::*;
use serde::{Deserialize, Serialize};

use crate::ast::{extract_ast_symbols, AstSymbol};
use crate::search::should_skip_dir_name;

const EMBED_DIM: usize = 384;
const MAX_INDEX_FILES: usize = 1500;
const MAX_FILE_BYTES: u64 = 256 * 1024;

struct CachedDoc {
    mtime_nanos: u128,
    byte_len: u64,
    rel_path: String,
    lines: Vec<String>,
    token_count: usize,
    tf: HashMap<String, u32>,
    path_tokens: Vec<String>,
    vec: Vec<f32>,
}

fn doc_cache() -> &'static Mutex<HashMap<String, Arc<CachedDoc>>> {
    static CACHE: OnceLock<Mutex<HashMap<String, Arc<CachedDoc>>>> = OnceLock::new();
    CACHE.get_or_init(|| Mutex::new(HashMap::new()))
}

fn is_text_source_ext(path: &Path) -> bool {
    let Some(ext) = path.extension().and_then(|s| s.to_str()) else {
        return false;
    };
    matches!(
        ext.to_ascii_lowercase().as_str(),
        "dart"
            | "kt"
            | "kts"
            | "java"
            | "js"
            | "mjs"
            | "jsx"
            | "ts"
            | "tsx"
            | "html"
            | "htm"
            | "css"
            | "scss"
            | "rs"
            | "py"
            | "go"
            | "yaml"
            | "yml"
            | "json"
            | "xml"
            | "toml"
            | "md"
            | "sql"
            | "sh"
            | "gradle"
    )
}

fn walk_source_files_with_meta(
    workspace: &str,
    max_files: usize,
) -> Vec<(PathBuf, String, u128, u64)> {
    let root = Path::new(workspace);
    if !root.is_dir() {
        return Vec::new();
    }
    let mut paths = Vec::new();
    let walker = WalkBuilder::new(root)
        .hidden(false)
        .git_ignore(true)
        .git_global(false)
        .git_exclude(true)
        .filter_entry(|e| {
            if e.depth() == 0 {
                return true;
            }
            if e.file_type().is_some_and(|ft| ft.is_dir()) {
                let name = e.file_name().to_string_lossy();
                return !should_skip_dir_name(&name) && name != ".pub-cache" && name != ".kotlin";
            }
            true
        })
        .build();

    for entry in walker.flatten() {
        if paths.len() >= max_files {
            break;
        }
        if !entry.file_type().is_some_and(|ft| ft.is_file()) {
            continue;
        }
        let path = entry.path();
        if !is_text_source_ext(path) {
            continue;
        }
        let rel = path
            .strip_prefix(root)
            .map(|p| p.to_string_lossy().replace('\\', "/"))
            .unwrap_or_else(|_| path.to_string_lossy().replace('\\', "/"));
        paths.push((path.to_path_buf(), rel));
    }

    // Stat all discovered files once in parallel via rayon.
    paths
        .into_par_iter()
        .filter_map(|(path, rel)| {
            let meta = fs::metadata(&path).ok()?;
            let len = meta.len();
            if len == 0 || len > MAX_FILE_BYTES {
                return None;
            }
            let nanos = meta
                .modified()
                .ok()
                .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
                .map(|d| d.as_nanos())
                .unwrap_or(0);
            Some((path, rel, nanos, len))
        })
        .collect()
}

fn walk_source_files(workspace: &str, max_files: usize) -> Vec<(PathBuf, String)> {
    let root = Path::new(workspace);
    if !root.is_dir() {
        return Vec::new();
    }
    let mut out = Vec::new();
    let walker = WalkBuilder::new(root)
        .hidden(false)
        .git_ignore(true)
        .git_global(false)
        .git_exclude(true)
        .filter_entry(|e| {
            if e.depth() == 0 {
                return true;
            }
            if e.file_type().is_some_and(|ft| ft.is_dir()) {
                let name = e.file_name().to_string_lossy();
                return !should_skip_dir_name(&name) && name != ".pub-cache" && name != ".kotlin";
            }
            true
        })
        .build();

    for entry in walker.flatten() {
        if out.len() >= max_files {
            break;
        }
        if !entry.file_type().is_some_and(|ft| ft.is_file()) {
            continue;
        }
        let path = entry.path();
        if !is_text_source_ext(path) {
            continue;
        }
        let Ok(meta) = entry.metadata() else {
            continue;
        };
        if meta.len() == 0 || meta.len() > MAX_FILE_BYTES {
            continue;
        }
        let rel = path
            .strip_prefix(root)
            .map(|p| p.to_string_lossy().replace('\\', "/"))
            .unwrap_or_else(|_| path.to_string_lossy().replace('\\', "/"));
        out.push((path.to_path_buf(), rel));
    }
    out
}

fn tokenize_identifier_chars(word: &str, out: &mut Vec<String>) {
    if word.is_empty() {
        return;
    }
    let chars: Vec<char> = word.chars().collect();
    let mut start = 0usize;
    for i in 1..chars.len() {
        let prev = chars[i - 1];
        let cur = chars[i];
        let next_is_lower = chars.get(i + 1).is_some_and(|n| n.is_lowercase());
        let split = (cur.is_uppercase() && (prev.is_lowercase() || prev.is_ascii_digit()))
            || (prev.is_uppercase() && cur.is_uppercase() && next_is_lower);
        if split {
            let seg: String = chars[start..i].iter().flat_map(|c| c.to_lowercase()).collect();
            if seg.chars().count() >= 2 {
                out.push(seg);
            }
            start = i;
        }
    }
    let tail: String = chars[start..].iter().flat_map(|c| c.to_lowercase()).collect();
    let whole: String = word.to_lowercase();
    if start > 0 {
        if tail.chars().count() >= 2 {
            out.push(tail);
        }
        if whole.chars().count() <= 40 {
            out.push(whole);
        }
    } else if whole.chars().count() >= 2 {
        out.push(whole);
    }
}

pub fn tokenize_code(text: &str) -> Vec<String> {
    let mut out = Vec::new();
    let mut buf = String::new();
    for c in text.chars() {
        if c.is_alphanumeric() {
            buf.push(c);
        } else if !buf.is_empty() {
            tokenize_identifier_chars(&buf, &mut out);
            buf.clear();
        }
    }
    if !buf.is_empty() {
        tokenize_identifier_chars(&buf, &mut out);
    }
    out
}

fn fnv1a_32(bytes: &[u8]) -> u32 {
    let mut h: u32 = 0x811c_9dc5;
    for &b in bytes {
        h ^= b as u32;
        h = h.wrapping_mul(0x0100_0193);
    }
    h
}

pub fn embed_text(text: &str) -> Vec<f32> {
    let tokens = tokenize_code(text);
    let mut tf: HashMap<String, u32> = HashMap::new();
    for (i, t) in tokens.iter().enumerate() {
        *tf.entry(format!("w:{t}")).or_insert(0) += 1;
        if let Some(next) = tokens.get(i + 1) {
            *tf.entry(format!("b:{t} {next}")).or_insert(0) += 1;
        }
        if t.chars().count() >= 5 {
            let padded: Vec<char> = format!("#{t}#").chars().collect();
            for win in padded.windows(3) {
                let tri: String = win.iter().collect();
                *tf.entry(format!("c:{tri}")).or_insert(0) += 1;
            }
        }
    }
    let mut v = vec![0.0f32; EMBED_DIM];
    for (feat, count) in tf {
        let h = fnv1a_32(feat.as_bytes());
        let idx = (h as usize) % EMBED_DIM;
        let sign = if ((h >> 16) & 1) == 0 { 1.0f32 } else { -1.0f32 };
        let w = if feat.starts_with("c:") {
            0.35f32
        } else if feat.starts_with("b:") {
            0.70f32
        } else {
            1.0f32
        };
        v[idx] += sign * w * (1.0f32 + (count as f32).ln());
    }
    let norm: f32 = v.iter().map(|x| x * x).sum::<f32>().sqrt();
    if norm > 0.0 {
        let inv = 1.0f32 / norm;
        for x in &mut v {
            *x *= inv;
        }
    }
    v
}

#[inline]
fn cosine(a: &[f32], b: &[f32]) -> f32 {
    // 4-way unrolled accumulator enables ARM64 NEON / x86 AVX auto-vectorization.
    let n = a.len().min(b.len());
    let chunks = n / 4;
    let mut s0 = 0.0f32;
    let mut s1 = 0.0f32;
    let mut s2 = 0.0f32;
    let mut s3 = 0.0f32;
    let mut i = 0usize;
    for _ in 0..chunks {
        s0 += a[i] * b[i];
        s1 += a[i + 1] * b[i + 1];
        s2 += a[i + 2] * b[i + 2];
        s3 += a[i + 3] * b[i + 3];
        i += 4;
    }
    let mut sum = (s0 + s1) + (s2 + s3);
    while i < n {
        sum += a[i] * b[i];
        i += 1;
    }
    sum
}

fn expand_query_terms(query: &str) -> Vec<String> {
    let base = tokenize_code(query);
    let mut expanded: HashSet<String> = base.iter().cloned().collect();
    let lower = query.to_lowercase();
    const SYNONYMS: &[(&[&str], &[&str])] = &[
        (&["авторизац", "аутентификац", "логин"], &["auth", "login", "token", "session"]),
        (&["токен"], &["token", "jwt", "refresh", "access"]),
        (&["обновлен", "рефреш"], &["refresh", "update", "renew"]),
        (&["парол"], &["password", "secret", "credential"]),
        (&["кэш"], &["cache", "cached"]),
        (&["ошибк", "сбой", "краш"], &["error", "exception", "crash", "fail"]),
        (&["сборк", "компил"], &["build", "gradle", "apk", "compile"]),
        (&["тест", "проверк"], &["test", "verify", "assert"]),
        (&["тема", "цвет", "палитр"], &["theme", "color", "palette", "dark"]),
        (&["оплат", "платеж"], &["payment", "pay", "charge", "billing"]),
        (&["баз", "бд", "таблиц"], &["db", "sqlite", "database", "drift"]),
        (&["сеть", "запрос", "хттп"], &["http", "dio", "request", "fetch"]),
        (&["файл", "папк", "директори"], &["file", "path", "dir", "explorer"]),
        (&["чаты", "чат", "сообщен", "агент"], &["chat", "message", "agent", "roxum"]),
    ];
    for (triggers, adds) in SYNONYMS {
        if triggers.iter().any(|t| lower.contains(t)) {
            for a in *adds {
                expanded.insert((*a).to_string());
            }
        }
    }
    expanded.into_iter().collect()
}

// -----------------------------------------------------------------------------
// #1 Semantic Search (BM25 + offline hashed embeddings + RRF + mtime cache)
// -----------------------------------------------------------------------------

#[derive(Debug, Deserialize)]
pub struct SemanticSearchRequest {
    pub workspace: String,
    pub query: String,
    #[serde(default = "default_sem_max")]
    pub max_results: usize,
}

fn default_sem_max() -> usize {
    10
}

#[derive(Debug, Serialize)]
pub struct SemanticHit {
    pub rel_path: String,
    pub best_line: usize,
    pub score: f64,
    pub snippet: String,
}

#[derive(Debug, Serialize)]
pub struct SemanticSearchResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    pub files_indexed: usize,
    pub cache_hits: usize,
    pub hits: Vec<SemanticHit>,
}

fn token_matches_term(tok: &str, term: &str) -> bool {
    tok == term || (term.chars().count() >= 4 && tok.starts_with(term))
}

fn is_decl_line(line: &str) -> bool {
    let t = line.trim_start();
    t.starts_with("class ")
        || t.starts_with("enum ")
        || t.starts_with("struct ")
        || t.starts_with("impl ")
        || t.starts_with("fn ")
        || t.starts_with("fun ")
        || t.starts_with("def ")
        || t.starts_with("function ")
        || t.starts_with("export ")
        || t.starts_with("Future<")
        || t.starts_with("void ")
        || t.starts_with("static ")
}

pub fn run_semantic_search(req: SemanticSearchRequest) -> SemanticSearchResponse {
    let query = req.query.trim();
    if query.is_empty() {
        return SemanticSearchResponse {
            ok: false,
            error: Some("semanticSearch requires a non-empty query".into()),
            files_indexed: 0,
            cache_hits: 0,
            hits: Vec::new(),
        };
    }
    let ws_root = Path::new(&req.workspace);
    let canonical = fs::canonicalize(ws_root).unwrap_or_else(|_| ws_root.to_path_buf());

    // Fast path: reuse in-memory workspace snapshot within TTL (drops ~230ms -> ~2-5ms!).
    let cached_snap: Option<(Vec<Arc<CachedDoc>>, f64)> = {
        let guard = semantic_snapshot_cache()
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        guard.get(&canonical).and_then(|s| {
            if s.last_refresh.elapsed().as_millis() <= SEMANTIC_CACHE_TTL_MS {
                Some((s.docs.clone(), s.avg_dl))
            } else {
                None
            }
        })
    };

    let (docs, cache_hits, avg_dl) = if let Some((snap_docs, snap_avg)) = cached_snap {
        let n = snap_docs.len();
        (snap_docs, n, snap_avg)
    } else {
        let candidates = walk_source_files_with_meta(&req.workspace, MAX_INDEX_FILES);
        if candidates.is_empty() {
            return SemanticSearchResponse {
                ok: true,
                error: None,
                files_indexed: 0,
                cache_hits: 0,
                hits: Vec::new(),
            };
        }

        let mut docs: Vec<Arc<CachedDoc>> = Vec::with_capacity(candidates.len());
        let mut misses: Vec<(PathBuf, String, u128, u64)> = Vec::new();
        let mut hits = 0usize;

        {
            let guard = doc_cache().lock().unwrap_or_else(|e| e.into_inner());
            for (path, rel, mt, sz) in candidates {
                let key = path.to_string_lossy().to_string();
                if let Some(cached) = guard.get(&key) {
                    if cached.mtime_nanos == mt && cached.byte_len == sz {
                        docs.push(Arc::clone(cached));
                        hits += 1;
                        continue;
                    }
                }
                misses.push((path, rel, mt, sz));
            }
        }

        if !misses.is_empty() {
            let built: Vec<(String, Arc<CachedDoc>)> = misses
                .par_iter()
                .filter_map(|(path, rel, mt, sz)| {
                    let text = fs::read_to_string(path).ok()?;
                    let lines: Vec<String> = text.lines().map(|l| l.to_string()).collect();
                    let mut combined =
                        String::with_capacity(rel.len() + 1 + text.len().min(12000));
                    combined.push_str(rel);
                    combined.push('\n');
                    combined.push_str(&text);
                    let tokens = tokenize_code(&combined);
                    if tokens.is_empty() {
                        return None;
                    }
                    let token_count = tokens.len();
                    let mut tf: HashMap<String, u32> = HashMap::with_capacity(token_count / 2 + 1);
                    for tok in tokens {
                        *tf.entry(tok).or_insert(0) += 1;
                    }
                    let path_tokens = tokenize_code(rel);
                    let embed_slice = if combined.len() > 12000 {
                        let mut end = 12000;
                        while !combined.is_char_boundary(end) && end > 0 {
                            end -= 1;
                        }
                        &combined[..end]
                    } else {
                        &combined
                    };
                    let vec = embed_text(embed_slice);
                    let key = path.to_string_lossy().to_string();
                    Some((
                        key,
                        Arc::new(CachedDoc {
                            mtime_nanos: *mt,
                            byte_len: *sz,
                            rel_path: rel.clone(),
                            lines,
                            token_count,
                            tf,
                            path_tokens,
                            vec,
                        }),
                    ))
                })
                .collect();

            let mut guard = doc_cache().lock().unwrap_or_else(|e| e.into_inner());
            if guard.len() > 6000 {
                guard.clear();
            }
            for (k, doc) in built {
                guard.insert(k, Arc::clone(&doc));
                docs.push(doc);
            }
        }

        let avg = (docs.iter().map(|d| d.token_count).sum::<usize>() as f64)
            / (docs.len() as f64).max(1.0);
        {
            let mut snap_guard = semantic_snapshot_cache()
                .lock()
                .unwrap_or_else(|e| e.into_inner());
            if snap_guard.len() >= 4 && !snap_guard.contains_key(&canonical) {
                snap_guard.clear();
            }
            snap_guard.insert(
                canonical,
                SemanticWorkspaceSnapshot {
                    docs: docs.clone(),
                    avg_dl: avg,
                    last_refresh: Instant::now(),
                },
            );
        }
        (docs, hits, avg)
    };

    let n_docs = docs.len();
    if n_docs == 0 {
        return SemanticSearchResponse {
            ok: true,
            error: None,
            files_indexed: 0,
            cache_hits,
            hits: Vec::new(),
        };
    }

    let terms = expand_query_terms(query);
    let mut df: Vec<(String, usize)> = Vec::new();
    for term in &terms {
        let is_prefix = term.chars().count() >= 4;
        let c = docs
            .iter()
            .filter(|d| {
                d.tf.contains_key(term)
                    || (is_prefix && d.tf.keys().any(|t| t.starts_with(term.as_str())))
            })
            .count();
        if c > 0 {
            df.push((term.clone(), c));
        }
    }

    let q_vec = embed_text(query);
    const K1: f64 = 1.2;
    const B: f64 = 0.75;

    let mut bm25_scored: Vec<(usize, f64)> = docs
        .par_iter()
        .enumerate()
        .filter_map(|(idx, doc)| {
            let mut score = 0.0f64;
            for (term, doc_freq) in &df {
                let idf = (1.0
                    + ((n_docs as f64) - (*doc_freq as f64) + 0.5) / ((*doc_freq as f64) + 0.5))
                    .ln();
                let mut tf_val = doc.tf.get(term).copied().unwrap_or(0);
                if term.chars().count() >= 4 {
                    for (k, &v) in &doc.tf {
                        if k != term && k.starts_with(term.as_str()) {
                            tf_val += v;
                        }
                    }
                }
                if tf_val == 0 {
                    continue;
                }
                let tf_f = tf_val as f64;
                let denom =
                    tf_f + K1 * (1.0 - B + B * ((doc.token_count as f64) / avg_dl.max(1.0)));
                let mut term_score = idf * ((tf_f * (K1 + 1.0)) / denom);
                if doc.path_tokens.iter().any(|pt| token_matches_term(pt, term)) {
                    term_score *= 1.8;
                }
                score += term_score;
            }
            if score <= 0.0 {
                return None;
            }
            Some((idx, score))
        })
        .collect();

    bm25_scored.sort_by(|a, b| b.1.total_cmp(&a.1));

    let mut sem_scored: Vec<(usize, f32)> = docs
        .par_iter()
        .enumerate()
        .filter_map(|(idx, doc)| {
            let c = cosine(&q_vec, &doc.vec);
            if c >= 0.18 { Some((idx, c)) } else { None }
        })
        .collect();
    sem_scored.sort_by(|a, b| b.1.total_cmp(&a.1));

    // Reciprocal Rank Fusion
    let mut rrf: HashMap<usize, f64> = HashMap::new();
    for (rank, (idx, _)) in bm25_scored.iter().take(40).enumerate() {
        *rrf.entry(*idx).or_insert(0.0) += 1.0 / (60.0 + (rank as f64) + 1.0);
    }
    for (rank, (idx, _)) in sem_scored.iter().take(40).enumerate() {
        *rrf.entry(*idx).or_insert(0.0) += 1.0 / (60.0 + (rank as f64) + 1.0);
    }

    let mut fused: Vec<(usize, f64)> = rrf.into_iter().collect();
    fused.sort_by(|a, b| {
        b.1.total_cmp(&a.1)
            .then_with(|| docs[a.0].rel_path.cmp(&docs[b.0].rel_path))
    });

    let bm25_map: HashMap<usize, f64> = bm25_scored.into_iter().collect();
    let sem_map: HashMap<usize, f32> = sem_scored.into_iter().collect();

    let limit = req.max_results.clamp(1, 20);
    let mut hits = Vec::new();
    for (idx, _) in fused.into_iter().take(limit) {
        let doc = &docs[idx];
        let (display_score, best_idx) = if let Some(&sc) = bm25_map.get(&idx) {
            // Only tokenize lines for the final top-K winning documents!
            let mut best_line_idx = 0usize;
            let mut best_line_score = -1.0f64;
            for (li, line) in doc.lines.iter().enumerate() {
                if line.len() < 2 {
                    continue;
                }
                let lt = tokenize_code(line);
                if lt.is_empty() {
                    continue;
                }
                let mut ls = df
                    .iter()
                    .filter(|(t, _)| lt.iter().any(|tok| token_matches_term(tok, t)))
                    .count() as f64;
                if ls > 0.0 && is_decl_line(line) {
                    ls += 0.6;
                }
                if ls > best_line_score {
                    best_line_score = ls;
                    best_line_idx = li;
                }
            }
            (sc, best_line_idx)
        } else {
            let mut b_idx = 0usize;
            let mut b_cos = -2.0f32;
            for (li, line) in doc.lines.iter().enumerate() {
                if line.trim().len() < 8 {
                    continue;
                }
                let c = cosine(&q_vec, &embed_text(line));
                if c > b_cos {
                    b_cos = c;
                    b_idx = li;
                }
            }
            (sem_map.get(&idx).copied().unwrap_or(0.0) as f64, b_idx)
        };
        let start = best_idx.saturating_sub(1);
        let end = (best_idx + 1).min(doc.lines.len().saturating_sub(1));
        let mut snippet_lines = Vec::new();
        for li in start..=end {
            if let Some(l) = doc.lines.get(li) {
                let trimmed = l.trim_end();
                let clipped = if trimmed.chars().count() > 140 {
                    format!("{}…", trimmed.chars().take(140).collect::<String>())
                } else {
                    trimmed.to_string()
                };
                snippet_lines.push(format!("  {}: {}", li + 1, clipped));
            }
        }
        hits.push(SemanticHit {
            rel_path: doc.rel_path.clone(),
            best_line: best_idx + 1,
            score: display_score,
            snippet: snippet_lines.join("\n"),
        });
    }

    SemanticSearchResponse {
        ok: true,
        error: None,
        files_indexed: n_docs,
        cache_hits,
        hits,
    }
}

// -----------------------------------------------------------------------------
// #2 Repo Map (AST symbols + import graph + personalised PageRank)
// -----------------------------------------------------------------------------

#[derive(Debug, Deserialize)]
pub struct RepoMapRequest {
    pub workspace: String,
    #[serde(default)]
    pub focus: String,
    #[serde(default = "default_rm_files")]
    pub max_files: usize,
    #[serde(default = "default_rm_chars")]
    pub max_chars: usize,
}

fn default_rm_files() -> usize {
    30
}
fn default_rm_chars() -> usize {
    4000
}

#[derive(Debug, Serialize)]
pub struct RepoMapNode {
    pub rel_path: String,
    pub score: f64,
    pub symbols: Vec<String>,
}

#[derive(Debug, Serialize)]
pub struct RepoMapResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    pub total_files: usize,
    pub map_text: String,
    pub nodes: Vec<RepoMapNode>,
}

fn extract_import_targets(head: &str) -> Vec<String> {
    let mut targets = Vec::new();
    for line in head.lines() {
        let t = line.trim();
        let is_import = t.starts_with("import ")
            || t.starts_with("export ")
            || t.starts_with("part ")
            || t.starts_with("from ")
            || t.starts_with("use ")
            || t.contains("require(");
        if !is_import {
            continue;
        }
        for quote in ['\'', '"'] {
            if let Some(a) = t.find(quote) {
                if let Some(b) = t[a + 1..].find(quote) {
                    let s = &t[a + 1..a + 1 + b];
                    if !s.is_empty() {
                        targets.push(s.to_string());
                    }
                    break;
                }
            }
        }
    }
    targets
}

pub fn run_repo_map(req: RepoMapRequest) -> RepoMapResponse {
    let files = walk_source_files(&req.workspace, 1200);
    let total_files = files.len();
    if files.is_empty() {
        return RepoMapResponse {
            ok: true,
            error: None,
            total_files: 0,
            map_text: String::new(),
            nodes: Vec::new(),
        };
    }

    struct FileInfo {
        rel: String,
        syms: Vec<String>,
        base_score: f64,
        imports: Vec<String>,
    }

    let infos: Vec<FileInfo> = files
        .par_iter()
        .filter_map(|(path, rel)| {
            let text = fs::read_to_string(path).ok()?;
            let (_, _, ast_syms) = extract_ast_symbols(rel, &text);
            let mut primary = Vec::new();
            let mut seen = HashSet::new();
            let mut primary_count = 0usize;
            for s in &ast_syms {
                if matches!(s.kind.as_str(), "class" | "provider" | "enum" | "mixin" | "struct" | "trait" | "interface") {
                    primary_count += 1;
                }
                if matches!(
                    s.kind.as_str(),
                    "class" | "provider" | "enum" | "mixin" | "function" | "struct" | "trait" | "interface"
                ) && seen.insert(s.name.clone())
                    && primary.len() < 6
                {
                    primary.push(s.name.clone());
                }
            }
            let lower = rel.to_lowercase();
            let mut base = 1.0f64;
            if lower == "lib/main.dart"
                || lower == "lib/app.dart"
                || lower.ends_with("/main.dart")
                || lower.contains("router")
                || lower == "src/main.ts"
                || lower == "src/index.ts"
                || lower == "main.py"
                || lower == "app.py"
                || lower == "src/lib.rs"
                || lower == "src/main.rs"
            {
                base += 18.0;
            } else if lower.starts_with("lib/core/")
                || lower.starts_with("lib/models/")
                || lower.starts_with("lib/theme/")
            {
                base += 4.0;
            } else if lower.starts_with("test/") || lower.ends_with("_test.dart") {
                base = (base - 2.0).max(0.2);
            }
            base += (primary_count.min(6)) as f64;
            let head_end = text.len().min(3000);
            let mut b = head_end;
            while !text.is_char_boundary(b) && b > 0 {
                b -= 1;
            }
            let imports = extract_import_targets(&text[..b]);
            Some(FileInfo {
                rel: rel.clone(),
                syms: primary,
                base_score: base,
                imports,
            })
        })
        .collect();

    if infos.is_empty() {
        return RepoMapResponse {
            ok: true,
            error: None,
            total_files: 0,
            map_text: String::new(),
            nodes: Vec::new(),
        };
    }

    let n = infos.len();
    let mut basename_index: HashMap<String, Vec<usize>> = HashMap::new();
    for (i, info) in infos.iter().enumerate() {
        let base = Path::new(&info.rel)
            .file_name()
            .and_then(|s| s.to_str())
            .unwrap_or(&info.rel)
            .to_string();
        basename_index.entry(base).or_default().push(i);
    }

    let mut outbound: Vec<Vec<usize>> = vec![Vec::new(); n];
    for (i, info) in infos.iter().enumerate() {
        let mut edges = HashSet::new();
        for target in &info.imports {
            let t_base = target.rsplit('/').next().unwrap_or(target.as_str());
            let Some(cands) = basename_index.get(t_base) else {
                continue;
            };
            let stripped = target
                .strip_prefix("package:")
                .and_then(|s| s.split_once('/').map(|(_, rest)| rest))
                .unwrap_or(target.as_str());
            for &cand in cands {
                if cand == i {
                    continue;
                }
                let c_rel = &infos[cand].rel;
                if c_rel.ends_with(target.as_str()) || c_rel.ends_with(stripped) || cands.len() == 1 {
                    edges.insert(cand);
                }
            }
        }
        outbound[i] = edges.into_iter().collect();
    }

    let focus_terms: Vec<String> = tokenize_code(&req.focus)
        .into_iter()
        .filter(|t| t.chars().count() >= 3)
        .collect();

    let mut weights = vec![0.0f64; n];
    for (i, info) in infos.iter().enumerate() {
        let mut w = info.base_score;
        if !focus_terms.is_empty() {
            let lrel = info.rel.to_lowercase();
            let mut boost = 0.0f64;
            for t in &focus_terms {
                if lrel.contains(t.as_str()) {
                    boost += 14.0;
                }
                for s in &info.syms {
                    if s.to_lowercase().contains(t.as_str()) {
                        boost += 5.0;
                    }
                }
            }
            w += boost.min(60.0);
        }
        weights[i] = w.max(0.2);
    }
    let total_w: f64 = weights.iter().sum::<f64>().max(1.0);
    let seed: Vec<f64> = weights.iter().map(|w| w / total_w).collect();

    const D: f64 = 0.85;
    let mut pr = seed.clone();
    for _ in 0..4 {
        let mut next: Vec<f64> = seed.iter().map(|s| (1.0 - D) * s).collect();
        let mut dangling = 0.0f64;
        for i in 0..n {
            if outbound[i].is_empty() {
                dangling += pr[i];
            } else {
                let share = D * pr[i] / (outbound[i].len() as f64);
                for &dst in &outbound[i] {
                    next[dst] += share;
                }
            }
        }
        if dangling > 0.0 {
            for j in 0..n {
                next[j] += D * dangling * seed[j];
            }
        }
        pr = next;
    }

    let mut order: Vec<usize> = (0..n).collect();
    order.sort_by(|&a, &b| {
        pr[b]
            .total_cmp(&pr[a])
            .then_with(|| infos[a].rel.cmp(&infos[b].rel))
    });

    let max_files = req.max_files.clamp(5, 120);
    let max_chars = req.max_chars.clamp(500, 16000);
    let mut buf = format!(
        "[WORKSPACE REPO MAP ({total_files} source files — top architecture nodes)]:\n"
    );
    let mut nodes = Vec::new();
    for idx in order.into_iter().take(max_files) {
        let info = &infos[idx];
        let sym_str = if info.syms.is_empty() {
            String::new()
        } else {
            format!(": {}", info.syms.join(", "))
        };
        let line = format!("- `{}`{}\n", info.rel, sym_str);
        if buf.len() + line.len() > max_chars {
            break;
        }
        buf.push_str(&line);
        nodes.push(RepoMapNode {
            rel_path: info.rel.clone(),
            score: pr[idx],
            symbols: info.syms.clone(),
        });
    }

    RepoMapResponse {
        ok: true,
        error: None,
        total_files,
        map_text: buf.trim_end().to_string(),
        nodes,
    }
}

// -----------------------------------------------------------------------------
// #7 Structural Symbol Replacement (AST edit by symbol name)
// -----------------------------------------------------------------------------

#[derive(Debug, Deserialize)]
pub struct ReplaceSymbolRequest {
    pub file_path: String,
    pub symbol_name: String,
    pub replacement: String,
    #[serde(default)]
    pub dry_run: bool,
}

#[derive(Debug, Serialize)]
pub struct ReplaceSymbolResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    pub start_line: usize,
    pub end_line: usize,
    pub old_lines: usize,
    pub new_lines: usize,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub updated_content: Option<String>,
}

fn find_matching_symbols<'a>(symbols: &'a [AstSymbol], query: &str) -> Vec<&'a AstSymbol> {
    let q = query.trim();
    if let Some((parent_q, child_q)) = q.split_once('.') {
        let exact: Vec<&AstSymbol> = symbols
            .iter()
            .filter(|s| {
                s.name == child_q
                    && s.parent.as_deref().is_some_and(|p| p == parent_q)
            })
            .collect();
        if !exact.is_empty() {
            return exact;
        }
        return symbols
            .iter()
            .filter(|s| {
                s.name.eq_ignore_ascii_case(child_q)
                    && s.parent
                        .as_deref()
                        .is_some_and(|p| p.eq_ignore_ascii_case(parent_q))
            })
            .collect();
    }
    let exact: Vec<&AstSymbol> = symbols.iter().filter(|s| s.name == q).collect();
    if !exact.is_empty() {
        return exact;
    }
    symbols
        .iter()
        .filter(|s| s.name.eq_ignore_ascii_case(q))
        .collect()
}

pub fn run_replace_symbol(req: ReplaceSymbolRequest) -> ReplaceSymbolResponse {
    let sym_q = req.symbol_name.trim();
    if sym_q.is_empty() {
        return ReplaceSymbolResponse {
            ok: false,
            error: Some("symbol_name must not be empty".into()),
            start_line: 0,
            end_line: 0,
            old_lines: 0,
            new_lines: 0,
            updated_content: None,
        };
    }
    let Ok(content) = fs::read_to_string(&req.file_path) else {
        return ReplaceSymbolResponse {
            ok: false,
            error: Some(format!("Cannot read file: {}", req.file_path)),
            start_line: 0,
            end_line: 0,
            old_lines: 0,
            new_lines: 0,
            updated_content: None,
        };
    };

    let (_, _, symbols) = extract_ast_symbols(&req.file_path, &content);
    let matches = find_matching_symbols(&symbols, sym_q);
    if matches.is_empty() {
        return ReplaceSymbolResponse {
            ok: false,
            error: Some(format!(
                "Symbol \"{sym_q}\" not found in {}",
                req.file_path
            )),
            start_line: 0,
            end_line: 0,
            old_lines: 0,
            new_lines: 0,
            updated_content: None,
        };
    }
    if matches.len() > 1 {
        let candidates: Vec<String> = matches
            .iter()
            .map(|m| match &m.parent {
                Some(p) => format!("{p}.{} (L{}-{})", m.name, m.start_line, m.end_line),
                None => format!("{} (L{}-{})", m.name, m.start_line, m.end_line),
            })
            .collect();
        return ReplaceSymbolResponse {
            ok: false,
            error: Some(format!(
                "Ambiguous symbol \"{sym_q}\" ({} matches: {}). Qualify as Class.method.",
                matches.len(),
                candidates.join(", ")
            )),
            start_line: 0,
            end_line: 0,
            old_lines: 0,
            new_lines: 0,
            updated_content: None,
        };
    }

    let m = matches[0];
    let eol = if content.contains("\r\n") { "\r\n" } else { "\n" };
    let had_trailing_nl = content.ends_with('\n');
    let mut lines: Vec<String> = content.lines().map(|l| l.to_string()).collect();
    if m.start_line == 0 || m.end_line < m.start_line || m.end_line > lines.len() {
        return ReplaceSymbolResponse {
            ok: false,
            error: Some(format!(
                "Invalid symbol range L{}-{} for {}",
                m.start_line, m.end_line, sym_q
            )),
            start_line: m.start_line,
            end_line: m.end_line,
            old_lines: 0,
            new_lines: 0,
            updated_content: None,
        };
    }
    let start_idx = m.start_line - 1;
    let end_idx = m.end_line; // exclusive
    let old_lines = end_idx - start_idx;
    let rep_trimmed = req.replacement.trim_end_matches(&['\r', '\n'][..]);
    let rep_lines: Vec<String> = if rep_trimmed.is_empty() {
        Vec::new()
    } else {
        rep_trimmed.lines().map(|l| l.to_string()).collect()
    };
    let new_lines = rep_lines.len();
    lines.splice(start_idx..end_idx, rep_lines);
    let mut updated = lines.join(eol);
    if had_trailing_nl && !updated.ends_with(eol) {
        updated.push_str(eol);
    }

    if !req.dry_run {
        if let Err(e) = fs::write(&req.file_path, &updated) {
            return ReplaceSymbolResponse {
                ok: false,
                error: Some(format!("Failed to write {}: {e}", req.file_path)),
                start_line: m.start_line,
                end_line: m.end_line,
                old_lines,
                new_lines,
                updated_content: None,
            };
        }
    }

    ReplaceSymbolResponse {
        ok: true,
        error: None,
        start_line: m.start_line,
        end_line: m.end_line,
        old_lines,
        new_lines,
        updated_content: Some(updated),
    }
}

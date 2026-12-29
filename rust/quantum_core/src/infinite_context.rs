//! Virtual 1M+ Token Infinite Context Engine for QuantumIDE.
//!
//! Unifies four existing zero-bloat Rust engines into one token-budgeted retriever:
//!   1. `redb_store`     — crash-safe persistent ACID memory (past chats, facts, edits)
//!   2. `hnsw_index`     — fast 4x-unrolled NEON-friendly ANN vector similarity search
//!   3. `trigram_index`  — 44x faster exact literal code search across the repo
//!   4. `project_graph`  — OS `mmap` zero-copy `.qbg` structure/UI/routes knowledge graph
//!
//! Instead of trying to cram 1M tokens of KV cache into phone RAM, this indexes
//! 1M+ tokens on disk/memory and packs only the highest-signal `max_tokens` (e.g.
//! 1200–2500 tokens) into each LLM turn at full decode speed.

use std::collections::{HashMap, HashSet};
use std::path::PathBuf;
use std::sync::{Mutex, OnceLock};
use std::time::{SystemTime, UNIX_EPOCH};

use serde::{Deserialize, Serialize};

use crate::hnsw_index::HnswIndex;
use crate::intel::embed_text;
use crate::project_graph::{run_project_graph_refresh, ProjectGraphRequest};
use crate::redb_store::{
    run_redb_get, run_redb_list, run_redb_put, RedbGetRequest, RedbListRequest, RedbPutRequest,
};
use crate::search::GrepRequest;
use crate::trigram_index;

const EMBED_DIM: usize = 384;
const MEM_PREFIX: &str = "ictx:";
const MAX_MEM_ITEMS: usize = 4000;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MemoryRecord {
    pub id: u32,
    pub kind: String, // "chat" | "decision" | "edit" | "note" | "file"
    pub text: String,
    pub ts_secs: u64,
    pub est_tokens: usize,
}

struct MemoryIndex {
    hnsw: HnswIndex,
    items: HashMap<u32, MemoryRecord>,
    next_id: u32,
    loaded_from_db: bool,
    total_tokens: usize,
}

impl MemoryIndex {
    fn new() -> Self {
        Self {
            hnsw: HnswIndex::with_params(EMBED_DIM, 16, 40),
            items: HashMap::new(),
            next_id: 1,
            loaded_from_db: false,
            total_tokens: 0,
        }
    }
}

fn memory_registry() -> &'static Mutex<HashMap<PathBuf, MemoryIndex>> {
    static REG: OnceLock<Mutex<HashMap<PathBuf, MemoryIndex>>> = OnceLock::new();
    REG.get_or_init(|| Mutex::new(HashMap::new()))
}

#[inline]
fn estimate_tokens(text: &str) -> usize {
    // Fast conservative heuristic: ~4 UTF-8 bytes per token (good for EN/code/RU).
    (text.len() / 4).max(1)
}

fn ensure_loaded(idx: &mut MemoryIndex, db_path: &str) {
    if idx.loaded_from_db || db_path.trim().is_empty() {
        return;
    }
    idx.loaded_from_db = true;
    let listed = run_redb_list(RedbListRequest {
        db_path: db_path.to_string(),
        prefix: MEM_PREFIX.to_string(),
        limit: MAX_MEM_ITEMS,
    });
    if !listed.ok {
        return;
    }
    for key in listed.keys {
        let got = run_redb_get(RedbGetRequest {
            db_path: db_path.to_string(),
            key,
        });
        if !got.ok || !got.found {
            continue;
        }
        let Some(raw) = got.value else {
            continue;
        };
        let Ok(rec) = serde_json::from_str::<MemoryRecord>(&raw) else {
            continue;
        };
        if rec.id >= idx.next_id {
            idx.next_id = rec.id + 1;
        }
        let vec = embed_text(&rec.text);
        idx.hnsw.insert(rec.id, vec);
        idx.total_tokens += rec.est_tokens;
        idx.items.insert(rec.id, rec);
    }
}

#[derive(Debug, Deserialize)]
pub struct RememberRequest {
    pub db_path: String,
    pub workspace: String,
    #[serde(default = "default_kind")]
    pub kind: String,
    pub text: String,
}

fn default_kind() -> String {
    "note".to_string()
}

#[derive(Debug, Serialize)]
pub struct RememberResponse {
    pub ok: bool,
    pub id: u32,
    pub total_memories: usize,
    pub total_tokens_indexed: usize,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn run_remember(req: RememberRequest) -> RememberResponse {
    let clean = req.text.trim();
    if clean.is_empty() {
        return RememberResponse {
            ok: false,
            id: 0,
            total_memories: 0,
            total_tokens_indexed: 0,
            error: Some("text is empty".to_string()),
        };
    }
    let clipped: String = if clean.len() > 2400 {
        clean.chars().take(2400).collect()
    } else {
        clean.to_string()
    };
    let db_key = PathBuf::from(req.db_path.trim());
    let ts_secs = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0);
    let est_tokens = estimate_tokens(&clipped);

    let (rec, total_memories, total_tokens) = {
        let mut guard = match memory_registry().lock() {
            Ok(g) => g,
            Err(_) => {
                return RememberResponse {
                    ok: false,
                    id: 0,
                    total_memories: 0,
                    total_tokens_indexed: 0,
                    error: Some("memory registry lock poisoned".to_string()),
                };
            }
        };
        let idx = guard.entry(db_key).or_insert_with(MemoryIndex::new);
        ensure_loaded(idx, &req.db_path);

        let id = idx.next_id;
        idx.next_id += 1;
        let rec = MemoryRecord {
            id,
            kind: req.kind,
            text: clipped,
            ts_secs,
            est_tokens,
        };
        let vec = embed_text(&rec.text);
        idx.hnsw.insert(id, vec);
        idx.total_tokens += rec.est_tokens;
        idx.items.insert(id, rec.clone());
        (rec, idx.items.len(), idx.total_tokens)
    };

    if !req.db_path.trim().is_empty() {
        if let Ok(json) = serde_json::to_string(&rec) {
            let key = format!("{MEM_PREFIX}{:08}", rec.id);
            let put = run_redb_put(RedbPutRequest {
                db_path: req.db_path,
                key,
                value: json,
            });
            if !put.ok {
                return RememberResponse {
                    ok: false,
                    id: rec.id,
                    total_memories,
                    total_tokens_indexed: total_tokens,
                    error: put.error,
                };
            }
        }
    }

    RememberResponse {
        ok: true,
        id: rec.id,
        total_memories,
        total_tokens_indexed: total_tokens,
        error: None,
    }
}

#[derive(Debug, Deserialize)]
pub struct InfiniteQueryRequest {
    #[serde(default)]
    pub db_path: String,
    pub workspace: String,
    pub query: String,
    #[serde(default = "default_max_tokens")]
    pub max_tokens: usize,
    #[serde(default = "default_max_memories")]
    pub max_memories: usize,
    #[serde(default = "default_max_code_hits")]
    pub max_code_hits: usize,
}

fn default_max_tokens() -> usize {
    1400
}
fn default_max_memories() -> usize {
    6
}
fn default_max_code_hits() -> usize {
    12
}

#[derive(Debug, Serialize)]
pub struct InfiniteQueryResponse {
    pub ok: bool,
    pub context_pack: String,
    pub used_tokens: usize,
    pub memories_matched: usize,
    pub code_hits_matched: usize,
    pub map_hits_matched: usize,
    pub total_memories_indexed: usize,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

fn extract_query_keywords(query: &str) -> Vec<String> {
    let mut out = Vec::new();
    let mut cur = String::new();
    for c in query.chars() {
        if c.is_alphanumeric() || c == '_' {
            cur.push(c);
        } else if !cur.is_empty() {
            if cur.len() >= 3 {
                out.push(std::mem::take(&mut cur));
            } else {
                cur.clear();
            }
        }
    }
    if cur.len() >= 3 {
        out.push(cur);
    }
    out.truncate(5);
    out
}

pub fn run_infinite_query(req: InfiniteQueryRequest) -> InfiniteQueryResponse {
    let query = req.query.trim();
    if query.is_empty() {
        return InfiniteQueryResponse {
            ok: false,
            context_pack: String::new(),
            used_tokens: 0,
            memories_matched: 0,
            code_hits_matched: 0,
            map_hits_matched: 0,
            total_memories_indexed: 0,
            error: Some("query is empty".to_string()),
        };
    }

    let max_chars = req.max_tokens.clamp(256, 8192) * 4;
    let mut pack = String::with_capacity(max_chars.min(8192));
    let mut memories_matched = 0usize;
    let mut code_hits_matched = 0usize;
    let mut map_hits_matched = 0usize;
    let mut total_memories_indexed = 0usize;

    // 1. Semantic recall from persistent redb + HNSW memory
    if !req.db_path.trim().is_empty() {
        let q_vec = embed_text(query);
        let db_key = PathBuf::from(req.db_path.trim());
        let found: Vec<MemoryRecord> = {
            if let Ok(mut guard) = memory_registry().lock() {
                let idx = guard.entry(db_key).or_insert_with(MemoryIndex::new);
                ensure_loaded(idx, &req.db_path);
                total_memories_indexed = idx.items.len();
                let hits = idx.hnsw.search(&q_vec, req.max_memories, 48);
                hits.into_iter()
                    .filter(|(_, sim)| *sim >= 0.12)
                    .filter_map(|(id, _)| idx.items.get(&id).cloned())
                    .collect()
            } else {
                Vec::new()
            }
        };
        if !found.is_empty() {
            pack.push_str("## Relevant Long-Term Memory\n");
            for rec in found {
                let line = format!("- [{}] {}\n", rec.kind, rec.text.replace('\n', " "));
                if pack.len() + line.len() > max_chars / 2 {
                    break;
                }
                pack.push_str(&line);
                memories_matched += 1;
            }
            pack.push('\n');
        }
    }

    let keywords = extract_query_keywords(query);

    // 2. Structural hits from mmap-cached ProjectGraph (.qbg)
    if !req.workspace.trim().is_empty() && !keywords.is_empty() && pack.len() < max_chars {
        let pg = run_project_graph_refresh(ProjectGraphRequest {
            workspace: req.workspace.clone(),
            max_files: 1200,
            max_depth: 8,
            include_records: true,
            persist: true,
            force_clear_cache: false,
        });
        if let Some(records) = pg.records {
            let lower_kws: Vec<String> = keywords.iter().map(|k| k.to_ascii_lowercase()).collect();
            let mut matched_files = Vec::new();
            for (rel, rec) in &records {
                let rel_l = rel.to_ascii_lowercase();
                let hit = lower_kws.iter().any(|kw| {
                    rel_l.contains(kw)
                        || rec.screens.iter().any(|s| s.to_ascii_lowercase().contains(kw))
                        || rec.symbols.iter().any(|s| s.to_ascii_lowercase().contains(kw))
                        || rec.ui_labels.iter().any(|s| s.to_ascii_lowercase().contains(kw))
                });
                if hit {
                    let mut bits = Vec::new();
                    if !rec.screens.is_empty() {
                        bits.push(format!("UI: {}", rec.screens.iter().take(3).cloned().collect::<Vec<_>>().join(", ")));
                    }
                    if !rec.ui_labels.is_empty() {
                        bits.push(format!("Labels: {}", rec.ui_labels.iter().take(4).cloned().collect::<Vec<_>>().join(", ")));
                    }
                    let summary = if bits.is_empty() {
                        format!("- `{rel}`\n")
                    } else {
                        format!("- `{rel}` — {}\n", bits.join(" | "))
                    };
                    matched_files.push(summary);
                    if matched_files.len() >= 10 {
                        break;
                    }
                }
            }
            if !matched_files.is_empty() {
                pack.push_str("## Matching Project Map Locations\n");
                for line in matched_files {
                    if pack.len() + line.len() > max_chars {
                        break;
                    }
                    pack.push_str(&line);
                    map_hits_matched += 1;
                }
                pack.push('\n');
            }
        }
    }

    // 3. Exact literal code snippets via 44x faster Trigram Inverted Index
    if !req.workspace.trim().is_empty() && !keywords.is_empty() && pack.len() < max_chars {
        let mut seen_sites = HashSet::new();
        let mut code_lines = Vec::new();
        for kw in keywords.iter().filter(|k| k.is_ascii() && k.len() >= 3).take(3) {
            let grep_req = GrepRequest {
                workspace: req.workspace.clone(),
                query: kw.clone(),
                is_regex: false,
                case_sensitive: false,
                whole_word: false,
                directory: None,
                glob: None,
                max_matches: req.max_code_hits,
                max_files: 8,
            };
            if let Some((_, _, _, groups)) = trigram_index::search_literal(&grep_req) {
                for g in groups {
                    for m in g.matches.into_iter().take(2) {
                        let key = (g.relative_path.clone(), m.line);
                        if !seen_sites.insert(key) {
                            continue;
                        }
                        let clipped: String = m.text.trim().chars().take(120).collect();
                        code_lines.push(format!("- `{}:{}` `{}`\n", g.relative_path, m.line, clipped));
                        if code_lines.len() >= req.max_code_hits {
                            break;
                        }
                    }
                    if code_lines.len() >= req.max_code_hits {
                        break;
                    }
                }
            }
            if code_lines.len() >= req.max_code_hits {
                break;
            }
        }
        if !code_lines.is_empty() {
            pack.push_str("## Exact Code Matches (Trigram Index)\n");
            for line in code_lines {
                if pack.len() + line.len() > max_chars {
                    break;
                }
                pack.push_str(&line);
                code_hits_matched += 1;
            }
        }
    }

    let used_tokens = estimate_tokens(&pack);
    InfiniteQueryResponse {
        ok: true,
        context_pack: pack,
        used_tokens,
        memories_matched,
        code_hits_matched,
        map_hits_matched,
        total_memories_indexed,
        error: None,
    }
}

#[derive(Debug, Deserialize)]
pub struct InfiniteStatsRequest {
    #[serde(default)]
    pub db_path: String,
    #[serde(default)]
    pub workspace: String,
}

#[derive(Debug, Serialize)]
pub struct InfiniteStatsResponse {
    pub ok: bool,
    pub total_memories: usize,
    pub total_memory_tokens: usize,
}

pub fn run_infinite_stats(req: InfiniteStatsRequest) -> InfiniteStatsResponse {
    let mut total_memories = 0usize;
    let mut total_memory_tokens = 0usize;
    if !req.db_path.trim().is_empty() {
        let db_key = PathBuf::from(req.db_path.trim());
        if let Ok(mut guard) = memory_registry().lock() {
            let idx = guard.entry(db_key).or_insert_with(MemoryIndex::new);
            ensure_loaded(idx, &req.db_path);
            total_memories = idx.items.len();
            total_memory_tokens = idx.total_tokens;
        }
    }
    InfiniteStatsResponse {
        ok: true,
        total_memories,
        total_memory_tokens,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;

    #[test]
    fn test_infinite_context_remember_persist_and_query() {
        let nanos = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_nanos();
        let dir = std::env::temp_dir().join(format!("qc_ictx_test_{nanos}"));
        fs::create_dir_all(dir.join("lib")).unwrap();
        fs::write(
            dir.join("lib/auth_service.dart"),
            "class AuthTokenManager {\n  void refreshSessionToken() {}\n}\n",
        )
        .unwrap();
        let db_path = dir.join("memory.redb").to_string_lossy().to_string();
        let ws = dir.to_string_lossy().to_string();

        let rem = run_remember(RememberRequest {
            db_path: db_path.clone(),
            workspace: ws.clone(),
            kind: "decision".to_string(),
            text: "Use Q4_0 KV cache for 32K context window on mobile phones.".to_string(),
        });
        assert!(rem.ok);
        assert_eq!(rem.total_memories, 1);

        // Simulate app restart by clearing in-memory registry -> must reload from redb!
        memory_registry()
            .lock()
            .unwrap()
            .remove(&PathBuf::from(&db_path));

        let stats = run_infinite_stats(InfiniteStatsRequest {
            db_path: db_path.clone(),
            workspace: ws.clone(),
        });
        assert!(stats.ok);
        assert_eq!(stats.total_memories, 1);

        let q = run_infinite_query(InfiniteQueryRequest {
            db_path,
            workspace: ws,
            query: "AuthTokenManager Q4_0 context window".to_string(),
            max_tokens: 1000,
            max_memories: 5,
            max_code_hits: 5,
        });
        assert!(q.ok);
        assert!(q.memories_matched >= 1);
        assert!(q.code_hits_matched >= 1);
        assert!(q.map_hits_matched >= 1);
        assert!(q.context_pack.contains("Q4_0 KV cache"));
        assert!(q.context_pack.contains("AuthTokenManager"));

        let _ = fs::remove_dir_all(&dir);
    }
}

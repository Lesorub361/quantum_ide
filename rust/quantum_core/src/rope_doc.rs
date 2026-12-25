use std::collections::HashMap;
use std::fs;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Mutex, OnceLock};

use ropey::Rope;
use serde::{Deserialize, Serialize};

static NEXT_DOC_ID: AtomicU64 = AtomicU64::new(1);

fn doc_store() -> &'static Mutex<HashMap<u64, Rope>> {
    static STORE: OnceLock<Mutex<HashMap<u64, Rope>>> = OnceLock::new();
    STORE.get_or_init(|| Mutex::new(HashMap::new()))
}

#[derive(Debug, Deserialize)]
pub struct RopeOpenRequest {
    #[serde(default)]
    pub text: Option<String>,
    #[serde(default)]
    pub file_path: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct RopeDocInfoResponse {
    pub ok: bool,
    pub doc_id: u64,
    pub line_count: usize,
    pub char_count: usize,
    pub byte_count: usize,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct RopeEditRequest {
    pub doc_id: u64,
    pub start_char: usize,
    pub end_char: usize,
    pub replacement: String,
}

#[derive(Debug, Deserialize)]
pub struct RopeSliceLinesRequest {
    pub doc_id: u64,
    pub start_line: usize,
    pub line_count: usize,
}

#[derive(Debug, Serialize)]
pub struct RopeSliceLinesResponse {
    pub ok: bool,
    pub total_lines: usize,
    pub lines: Vec<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct RopeFindRequest {
    pub doc_id: u64,
    pub query: String,
    #[serde(default)]
    pub case_sensitive: bool,
    #[serde(default = "default_max_matches")]
    pub max_matches: usize,
}

fn default_max_matches() -> usize {
    500
}

#[derive(Debug, Serialize)]
pub struct RopeFindMatch {
    pub line: usize,
    pub col: usize,
    pub start_char: usize,
    pub end_char: usize,
    pub line_text: String,
}

#[derive(Debug, Serialize)]
pub struct RopeFindResponse {
    pub ok: bool,
    pub matches: Vec<RopeFindMatch>,
    pub total_matches: usize,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn run_rope_open(req: RopeOpenRequest) -> RopeDocInfoResponse {
    let rope = if let Some(text) = req.text {
        Rope::from_str(&text)
    } else if let Some(path) = req.file_path {
        match fs::File::open(&path) {
            Ok(f) => match Rope::from_reader(std::io::BufReader::new(f)) {
                Ok(r) => r,
                Err(e) => {
                    return RopeDocInfoResponse {
                        ok: false,
                        doc_id: 0,
                        line_count: 0,
                        char_count: 0,
                        byte_count: 0,
                        error: Some(format!("rope read failed: {e}")),
                    };
                }
            },
            Err(e) => {
                return RopeDocInfoResponse {
                    ok: false,
                    doc_id: 0,
                    line_count: 0,
                    char_count: 0,
                    byte_count: 0,
                    error: Some(format!("open file failed: {e}")),
                };
            }
        }
    } else {
        Rope::new()
    };

    let line_count = rope.len_lines();
    let char_count = rope.len_chars();
    let byte_count = rope.len_bytes();
    let doc_id = NEXT_DOC_ID.fetch_add(1, Ordering::Relaxed);

    if let Ok(mut map) = doc_store().lock() {
        map.insert(doc_id, rope);
    }

    RopeDocInfoResponse {
        ok: true,
        doc_id,
        line_count,
        char_count,
        byte_count,
        error: None,
    }
}

pub fn run_rope_edit(req: RopeEditRequest) -> RopeDocInfoResponse {
    let Ok(mut map) = doc_store().lock() else {
        return RopeDocInfoResponse {
            ok: false,
            doc_id: req.doc_id,
            line_count: 0,
            char_count: 0,
            byte_count: 0,
            error: Some("rope store lock poisoned".into()),
        };
    };
    let Some(rope) = map.get_mut(&req.doc_id) else {
        return RopeDocInfoResponse {
            ok: false,
            doc_id: req.doc_id,
            line_count: 0,
            char_count: 0,
            byte_count: 0,
            error: Some(format!("unknown doc_id {}", req.doc_id)),
        };
    };

    let total = rope.len_chars();
    let start = req.start_char.min(total);
    let end = req.end_char.clamp(start, total);
    if start < end {
        rope.remove(start..end);
    }
    if !req.replacement.is_empty() {
        rope.insert(start, &req.replacement);
    }

    RopeDocInfoResponse {
        ok: true,
        doc_id: req.doc_id,
        line_count: rope.len_lines(),
        char_count: rope.len_chars(),
        byte_count: rope.len_bytes(),
        error: None,
    }
}

pub fn run_rope_slice_lines(req: RopeSliceLinesRequest) -> RopeSliceLinesResponse {
    let Ok(map) = doc_store().lock() else {
        return RopeSliceLinesResponse {
            ok: false,
            total_lines: 0,
            lines: Vec::new(),
            error: Some("rope store lock poisoned".into()),
        };
    };
    let Some(rope) = map.get(&req.doc_id) else {
        return RopeSliceLinesResponse {
            ok: false,
            total_lines: 0,
            lines: Vec::new(),
            error: Some(format!("unknown doc_id {}", req.doc_id)),
        };
    };

    let total_lines = rope.len_lines();
    let start = req.start_line.min(total_lines);
    let end = start.saturating_add(req.line_count).min(total_lines);
    let mut lines = Vec::with_capacity(end.saturating_sub(start));
    for idx in start..end {
        let mut s = rope.line(idx).to_string();
        if s.ends_with('\n') {
            s.pop();
            if s.ends_with('\r') {
                s.pop();
            }
        }
        lines.push(s);
    }

    RopeSliceLinesResponse {
        ok: true,
        total_lines,
        lines,
        error: None,
    }
}

pub fn run_rope_find(req: RopeFindRequest) -> RopeFindResponse {
    if req.query.is_empty() {
        return RopeFindResponse {
            ok: true,
            matches: Vec::new(),
            total_matches: 0,
            error: None,
        };
    }
    let Ok(map) = doc_store().lock() else {
        return RopeFindResponse {
            ok: false,
            matches: Vec::new(),
            total_matches: 0,
            error: Some("rope store lock poisoned".into()),
        };
    };
    let Some(rope) = map.get(&req.doc_id) else {
        return RopeFindResponse {
            ok: false,
            matches: Vec::new(),
            total_matches: 0,
            error: Some(format!("unknown doc_id {}", req.doc_id)),
        };
    };

    let needle = if req.case_sensitive {
        req.query.clone()
    } else {
        req.query.to_lowercase()
    };
    let needle_chars = needle.chars().count();
    let mut matches = Vec::new();
    let mut total_matches = 0usize;

    for line_idx in 0..rope.len_lines() {
        let mut raw = rope.line(line_idx).to_string();
        if raw.ends_with('\n') {
            raw.pop();
            if raw.ends_with('\r') {
                raw.pop();
            }
        }
        let hay = if req.case_sensitive {
            raw.clone()
        } else {
            raw.to_lowercase()
        };
        let line_start_char = rope.line_to_char(line_idx);
        let mut search_from = 0usize;
        while let Some(rel_byte) = hay[search_from..].find(&needle) {
            let abs_byte = search_from + rel_byte;
            let col = hay[..abs_byte].chars().count();
            total_matches += 1;
            if matches.len() < req.max_matches {
                let start_char = line_start_char + col;
                matches.push(RopeFindMatch {
                    line: line_idx + 1,
                    col,
                    start_char,
                    end_char: start_char + needle_chars,
                    line_text: raw.chars().take(200).collect(),
                });
            }
            search_from = abs_byte + needle.len().max(1);
            if search_from >= hay.len() {
                break;
            }
        }
    }

    RopeFindResponse {
        ok: true,
        matches,
        total_matches,
        error: None,
    }
}

pub fn run_rope_close(doc_id: u64) {
    if let Ok(mut map) = doc_store().lock() {
        map.remove(&doc_id);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_rope_open_edit_slice_find_close() {
        let opened = run_rope_open(RopeOpenRequest {
            text: Some("alpha\nbeta gamma\ndelta Beta\n".into()),
            file_path: None,
        });
        assert!(opened.ok);
        assert!(opened.doc_id > 0);
        assert_eq!(opened.line_count, 4);

        let found = run_rope_find(RopeFindRequest {
            doc_id: opened.doc_id,
            query: "beta".into(),
            case_sensitive: false,
            max_matches: 10,
        });
        assert!(found.ok);
        assert_eq!(found.total_matches, 2);
        assert_eq!(found.matches[0].line, 2);
        assert_eq!(found.matches[1].line, 3);

        let edited = run_rope_edit(RopeEditRequest {
            doc_id: opened.doc_id,
            start_char: 0,
            end_char: 5,
            replacement: "ALPHA".into(),
        });
        assert!(edited.ok);

        let sliced = run_rope_slice_lines(RopeSliceLinesRequest {
            doc_id: opened.doc_id,
            start_line: 0,
            line_count: 2,
        });
        assert!(sliced.ok);
        assert_eq!(sliced.lines, vec!["ALPHA", "beta gamma"]);

        run_rope_close(opened.doc_id);
        let after_close = run_rope_slice_lines(RopeSliceLinesRequest {
            doc_id: opened.doc_id,
            start_line: 0,
            line_count: 1,
        });
        assert!(!after_close.ok);
    }
}

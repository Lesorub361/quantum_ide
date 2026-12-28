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
    let needle_bytes = needle.as_bytes();
    let needle_len = needle_bytes.len().max(1);
    let needle_chars = needle.chars().count();
    let mut matches = Vec::new();
    let mut total_matches = 0usize;

    // Flatten once instead of allocating 2x String per line across 100k+ lines.
    let full = rope.to_string();
    let hay = if req.case_sensitive {
        full
    } else {
        full.to_lowercase()
    };
    let hay_bytes = hay.as_bytes();
    let mut search_from = 0usize;
    let mut current_byte = 0usize;
    let mut current_line = 0usize;
    let mut line_start_byte = 0usize;
    let is_ascii_only = hay.is_ascii() && needle.is_ascii();

    while search_from + needle_len <= hay_bytes.len() {
        let Some(rel_byte) = hay[search_from..].find(&needle) else {
            break;
        };
        let abs_byte = search_from + rel_byte;
        total_matches += 1;
        if matches.len() < req.max_matches {
            // Advance line counter incrementally (O(1) amortized instead of O(log N) per hit).
            for (offset, &b) in hay_bytes[current_byte..abs_byte].iter().enumerate() {
                if b == b'\n' {
                    current_line += 1;
                    line_start_byte = current_byte + offset + 1;
                }
            }
            current_byte = abs_byte;
            let start_char = if is_ascii_only {
                abs_byte
            } else {
                rope.byte_to_char(abs_byte.min(rope.len_bytes()))
            };
            let col = if is_ascii_only {
                abs_byte - line_start_byte
            } else {
                hay[line_start_byte..abs_byte].chars().count()
            };
            matches.push(RopeFindMatch {
                line: current_line + 1,
                col,
                start_char,
                end_char: start_char + needle_chars,
                line_text: String::new(),
            });
        }
        search_from = abs_byte + needle_len;
    }

    RopeFindResponse {
        ok: true,
        matches,
        total_matches,
        error: None,
    }
}

pub fn run_rope_find_packed(
    doc_id: u64,
    query: &str,
    case_sensitive: bool,
    max_matches: usize,
) -> Option<Vec<u32>> {
    if query.is_empty() || max_matches == 0 {
        return Some(Vec::new());
    }
    let Ok(map) = doc_store().lock() else {
        return None;
    };
    let rope = map.get(&doc_id)?;

    let needle = if case_sensitive {
        query.to_string()
    } else {
        query.to_lowercase()
    };
    let needle_bytes = needle.as_bytes();
    if needle_bytes.is_empty() {
        return Some(Vec::new());
    }
    let needle_chars = needle.chars().count();
    let finder = memchr::memmem::Finder::new(needle_bytes);

    let full = rope.to_string();
    let hay = if case_sensitive {
        full
    } else {
        full.to_lowercase()
    };
    let hay_bytes = hay.as_bytes();
    let is_ascii_only = hay.is_ascii() && needle.is_ascii();

    let mut out = Vec::<u32>::with_capacity(64.min(max_matches * 2));
    let mut last_byte = 0usize;
    let mut last_char = 0usize;
    let mut pos = 0usize;

    while pos + needle_bytes.len() <= hay_bytes.len() {
        let Some(rel) = finder.find(&hay_bytes[pos..]) else {
            break;
        };
        let abs = pos + rel;
        let start_char = if is_ascii_only {
            abs
        } else {
            last_char += hay[last_byte..abs].chars().count();
            last_byte = abs;
            last_char
        };
        let end_char = start_char + needle_chars;
        if start_char <= u32::MAX as usize && end_char <= u32::MAX as usize {
            out.push(start_char as u32);
            out.push(end_char as u32);
            if out.len() >= max_matches * 2 {
                break;
            }
        }
        pos = abs + needle_bytes.len();
    }

    Some(out)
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

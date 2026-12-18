use serde::{Deserialize, Serialize};
use similar::{ChangeTag, TextDiff};

#[derive(Debug, Deserialize)]
pub struct DiffRequest {
    pub original: String,
    pub current: String,
    #[serde(default)]
    pub include_unified: bool,
    #[serde(default = "default_context")]
    pub context_lines: usize,
}

fn default_context() -> usize {
    3
}

#[derive(Debug, Serialize)]
pub struct DiffLineMarker {
    pub line: usize,
    pub kind: &'static str, // "added" | "removed" | "modified"
}

#[derive(Debug, Serialize)]
pub struct DiffHunkOut {
    pub index: usize,
    pub kind: &'static str,
    pub text: String,
    pub start_line: usize,
    pub end_line: usize,
}

#[derive(Debug, Serialize)]
pub struct DiffResponse {
    pub ok: bool,
    pub added_lines: usize,
    pub removed_lines: usize,
    pub markers: Vec<DiffLineMarker>,
    pub hunks: Vec<DiffHunkOut>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub unified: Option<String>,
}

pub fn run_diff(req: DiffRequest) -> DiffResponse {
    if req.original == req.current {
        return DiffResponse {
            ok: true,
            added_lines: 0,
            removed_lines: 0,
            markers: Vec::new(),
            hunks: Vec::new(),
            unified: if req.include_unified {
                Some(String::new())
            } else {
                None
            },
        };
    }

    let diff = TextDiff::from_lines(&req.original, &req.current);
    let mut markers: Vec<DiffLineMarker> = Vec::new();
    let mut hunks: Vec<DiffHunkOut> = Vec::new();
    let mut added_lines = 0usize;
    let mut removed_lines = 0usize;
    let mut hunk_idx = 0usize;

    for group in diff.grouped_ops(0) {
        let mut group_adds: Vec<(usize, &str)> = Vec::new();
        let mut group_dels: Vec<(usize, &str)> = Vec::new();
        let mut current_anchor = 0usize;

        for op in &group {
            current_anchor = op.new_range().start;
            for change in diff.iter_changes(op) {
                match change.tag() {
                    ChangeTag::Insert => {
                        added_lines += 1;
                        let line = change.new_index().unwrap_or(current_anchor);
                        group_adds.push((line, change.value()));
                    }
                    ChangeTag::Delete => {
                        removed_lines += 1;
                        let line = change.new_index().unwrap_or(current_anchor);
                        group_dels.push((line, change.value()));
                    }
                    ChangeTag::Equal => {}
                }
            }
        }

        if !group_adds.is_empty() && !group_dels.is_empty() {
            let start = group_adds.first().map(|(l, _)| *l).unwrap_or(current_anchor);
            let end = group_adds.last().map(|(l, _)| *l).unwrap_or(start);
            for (l, _) in &group_adds {
                markers.push(DiffLineMarker {
                    line: *l,
                    kind: "modified",
                });
            }
            let text: String = group_adds.iter().map(|(_, s)| *s).collect();
            hunks.push(DiffHunkOut {
                index: hunk_idx,
                kind: "modified",
                text,
                start_line: start,
                end_line: end,
            });
            hunk_idx += 1;
        } else if !group_adds.is_empty() {
            let start = group_adds.first().map(|(l, _)| *l).unwrap_or(0);
            let end = group_adds.last().map(|(l, _)| *l).unwrap_or(start);
            for (l, _) in &group_adds {
                markers.push(DiffLineMarker {
                    line: *l,
                    kind: "added",
                });
            }
            let text: String = group_adds.iter().map(|(_, s)| *s).collect();
            hunks.push(DiffHunkOut {
                index: hunk_idx,
                kind: "added",
                text,
                start_line: start,
                end_line: end,
            });
            hunk_idx += 1;
        } else if !group_dels.is_empty() {
            let line = group_dels.first().map(|(l, _)| *l).unwrap_or(current_anchor);
            markers.push(DiffLineMarker {
                line,
                kind: "removed",
            });
            let text: String = group_dels.iter().map(|(_, s)| *s).collect();
            hunks.push(DiffHunkOut {
                index: hunk_idx,
                kind: "removed",
                text,
                start_line: line,
                end_line: line,
            });
            hunk_idx += 1;
        }
    }

    let unified = if req.include_unified {
        Some(
            diff.unified_diff()
                .context_radius(req.context_lines)
                .header("original", "current")
                .to_string(),
        )
    } else {
        None
    };

    DiffResponse {
        ok: true,
        added_lines,
        removed_lines,
        markers,
        hunks,
        unified,
    }
}

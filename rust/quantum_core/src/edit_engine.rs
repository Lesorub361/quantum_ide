use std::collections::HashSet;

use serde::{Deserialize, Serialize};
use similar::{ChangeTag, TextDiff};

// ─────────────────────────────────────────────────────────────────────────────
// 1. 4-Stage Smart Replacement Engine (replaces Dart editFile / multiEditFile)
// ─────────────────────────────────────────────────────────────────────────────

#[derive(Debug, Deserialize)]
pub struct SmartEditItem {
    pub old_text: String,
    pub new_text: String,
}

#[derive(Debug, Deserialize)]
pub struct SmartEditRequest {
    pub content: String,
    pub edits: Vec<SmartEditItem>,
}

#[derive(Debug, Serialize)]
pub struct SmartEditResponse {
    pub ok: bool,
    pub applied_count: usize,
    pub stages: Vec<u8>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub updated_content: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub closest_hint: Option<String>,
}

fn collapse_ws(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    let mut in_ws = false;
    for ch in s.chars() {
        if ch.is_whitespace() {
            if !in_ws && !out.is_empty() {
                out.push(' ');
                in_ws = true;
            }
        } else {
            out.push(ch);
            in_ws = false;
        }
    }
    if out.ends_with(' ') {
        out.pop();
    }
    out
}

fn closest_line_hint(content: &str, old_text: &str) -> String {
    let needle = old_text
        .lines()
        .map(|l| l.trim())
        .find(|l| l.len() >= 4)
        .unwrap_or_else(|| old_text.trim());
    if needle.is_empty() {
        return String::new();
    }
    let needle_tokens: HashSet<&str> = needle
        .split(|c: char| !c.is_alphanumeric() && c != '_')
        .filter(|t| t.len() >= 2)
        .collect();
    if needle_tokens.is_empty() {
        return String::new();
    }
    let mut best_line = 0usize;
    let mut best_score = 0usize;
    let mut best_text = "";
    for (idx, line) in content.lines().enumerate() {
        let trimmed = line.trim();
        if trimmed.is_empty() {
            continue;
        }
        let score = trimmed
            .split(|c: char| !c.is_alphanumeric() && c != '_')
            .filter(|t| needle_tokens.contains(t))
            .count();
        if score > best_score {
            best_score = score;
            best_line = idx + 1;
            best_text = trimmed;
        }
    }
    if best_score > 0 && best_line > 0 {
        let preview: String = best_text.chars().take(120).collect();
        format!(" Closest line is L{best_line}: `{preview}`")
    } else {
        String::new()
    }
}

fn apply_single_smart_edit(
    original: &str,
    old_text: &str,
    new_text: &str,
) -> Result<(String, u8), String> {
    if old_text.is_empty() {
        return Err("oldText must not be empty".into());
    }

    let use_crlf = original.contains("\r\n");
    let norm_orig = original.replace("\r\n", "\n");
    let norm_old = old_text.replace("\r\n", "\n");
    let norm_new = new_text.replace("\r\n", "\n");

    let finalize = |s: String| -> String {
        if use_crlf {
            s.replace('\n', "\r\n")
        } else {
            s
        }
    };

    // Stage 1: Exact unique substring match
    let exact_hits: Vec<(usize, &str)> = norm_orig.match_indices(&norm_old).collect();
    if exact_hits.len() == 1 {
        let pos = exact_hits[0].0;
        let mut out = String::with_capacity(norm_orig.len() + norm_new.len());
        out.push_str(&norm_orig[..pos]);
        out.push_str(&norm_new);
        out.push_str(&norm_orig[pos + norm_old.len()..]);
        return Ok((finalize(out), 1));
    }
    if exact_hits.len() > 1 {
        return Err(format!(
            "Ambiguous match: target snippet occurs {} times. Include 2-3 surrounding lines to make it unique.",
            exact_hits.len()
        ));
    }

    let orig_lines: Vec<&str> = norm_orig.split('\n').collect();
    let old_lines: Vec<&str> = norm_old.split('\n').collect();
    let new_lines: Vec<&str> = norm_new.split('\n').collect();

    // Helper to splice line slice [start..end]
    let splice_lines = |start: usize, end: usize| -> String {
        let mut result: Vec<&str> =
            Vec::with_capacity(orig_lines.len().saturating_sub(end - start) + new_lines.len());
        result.extend_from_slice(&orig_lines[..start]);
        result.extend_from_slice(&new_lines);
        result.extend_from_slice(&orig_lines[end..]);
        finalize(result.join("\n"))
    };

    // Stage 2: Line-trimmed match
    if !old_lines.is_empty() && old_lines.len() <= orig_lines.len() {
        let old_trimmed: Vec<&str> = old_lines.iter().map(|l| l.trim()).collect();
        let orig_trimmed: Vec<&str> = orig_lines.iter().map(|l| l.trim()).collect();
        let mut hits = Vec::new();
        for start in 0..=(orig_lines.len() - old_lines.len()) {
            if orig_trimmed[start..start + old_lines.len()] == old_trimmed[..] {
                hits.push(start);
            }
        }
        if hits.len() == 1 {
            return Ok((splice_lines(hits[0], hits[0] + old_lines.len()), 2));
        }
        if hits.len() > 1 {
            return Err(format!(
                "Ambiguous match (trimmed): target snippet matches {} locations. Provide more context lines.",
                hits.len()
            ));
        }
    }

    // Stage 3: Whitespace-collapsed line match
    if !old_lines.is_empty() && old_lines.len() <= orig_lines.len() {
        let old_collapsed: Vec<String> = old_lines.iter().map(|l| collapse_ws(l)).collect();
        let orig_collapsed: Vec<String> = orig_lines.iter().map(|l| collapse_ws(l)).collect();
        let mut hits = Vec::new();
        for start in 0..=(orig_lines.len() - old_lines.len()) {
            if orig_collapsed[start..start + old_lines.len()] == old_collapsed[..] {
                hits.push(start);
            }
        }
        if hits.len() == 1 {
            return Ok((splice_lines(hits[0], hits[0] + old_lines.len()), 3));
        }
        if hits.len() > 1 {
            return Err(format!(
                "Ambiguous match (whitespace-normalized): matches {} locations. Provide more context.",
                hits.len()
            ));
        }
    }

    // Stage 4: Blank-line-tolerant trimmed match (ignores stray blank lines)
    let non_blank_old: Vec<&str> = old_lines
        .iter()
        .map(|l| l.trim())
        .filter(|l| !l.is_empty())
        .collect();
    if non_blank_old.len() >= 2 {
        let orig_non_blank: Vec<(usize, &str)> = orig_lines
            .iter()
            .enumerate()
            .map(|(i, l)| (i, l.trim()))
            .filter(|(_, l)| !l.is_empty())
            .collect();
        if non_blank_old.len() <= orig_non_blank.len() {
            let mut hits: Vec<(usize, usize)> = Vec::new();
            for i in 0..=(orig_non_blank.len() - non_blank_old.len()) {
                let matched = (0..non_blank_old.len())
                    .all(|k| orig_non_blank[i + k].1 == non_blank_old[k]);
                if matched {
                    let start_line = orig_non_blank[i].0;
                    let end_line = orig_non_blank[i + non_blank_old.len() - 1].0 + 1;
                    hits.push((start_line, end_line));
                }
            }
            if hits.len() == 1 {
                return Ok((splice_lines(hits[0].0, hits[0].1), 4));
            }
            if hits.len() > 1 {
                return Err(format!(
                    "Ambiguous match (blank-line-tolerant): matches {} locations.",
                    hits.len()
                ));
            }
        }
    }

    Err("Target snippet not found".into())
}

pub fn run_smart_edit(req: SmartEditRequest) -> SmartEditResponse {
    let mut working = req.content;
    let mut stages = Vec::with_capacity(req.edits.len());
    let mut applied = 0usize;

    for (idx, item) in req.edits.iter().enumerate() {
        match apply_single_smart_edit(&working, &item.old_text, &item.new_text) {
            Ok((next, stage)) => {
                working = next;
                stages.push(stage);
                applied += 1;
            }
            Err(err) => {
                let hint = closest_line_hint(&working, &item.old_text);
                let msg = if req.edits.len() > 1 {
                    format!("Edit #{}: {err}", idx + 1)
                } else {
                    err
                };
                return SmartEditResponse {
                    ok: false,
                    applied_count: applied,
                    stages,
                    updated_content: None,
                    error: Some(msg),
                    closest_hint: if hint.is_empty() { None } else { Some(hint) },
                };
            }
        }
    }

    SmartEditResponse {
        ok: true,
        applied_count: applied,
        stages,
        updated_content: Some(working),
        error: None,
        closest_hint: None,
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. Line-by-Line Diff & Compact Preview (replaces diff_match_patch across IDE)
// ─────────────────────────────────────────────────────────────────────────────

#[derive(Debug, Deserialize)]
pub struct LineDiffRequest {
    pub original: String,
    pub current: String,
    #[serde(default)]
    pub compact: bool,
    #[serde(default = "default_max_lines")]
    pub max_lines: usize,
    #[serde(default = "default_context_lines")]
    pub context_lines: usize,
}

fn default_max_lines() -> usize {
    50000
}

fn default_context_lines() -> usize {
    2
}

#[derive(Debug, Serialize)]
pub struct LineDiffEntry {
    /// -1 = deleted, 0 = equal/context, 1 = inserted
    pub op: i8,
    pub text: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub old_line: Option<usize>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub new_line: Option<usize>,
}

#[derive(Debug, Serialize)]
pub struct LineDiffResponse {
    pub ok: bool,
    pub added_lines: usize,
    pub removed_lines: usize,
    pub lines: Vec<LineDiffEntry>,
    pub compact_lines: Vec<String>,
}

fn strip_line_ending(s: &str) -> &str {
    s.strip_suffix("\r\n")
        .or_else(|| s.strip_suffix('\n'))
        .unwrap_or(s)
}

pub fn run_line_diff(req: LineDiffRequest) -> LineDiffResponse {
    let diff = TextDiff::from_lines(&req.original, &req.current);
    let mut lines = Vec::new();
    let mut compact_lines = Vec::new();
    let mut added_lines = 0usize;
    let mut removed_lines = 0usize;

    if req.compact {
        let groups = diff.grouped_ops(req.context_lines);
        for (g_idx, group) in groups.iter().enumerate() {
            if g_idx > 0 && compact_lines.len() < req.max_lines {
                compact_lines.push(" ...".to_string());
                lines.push(LineDiffEntry {
                    op: 0,
                    text: "...".to_string(),
                    old_line: None,
                    new_line: None,
                });
            }
            for op in group {
                for change in diff.iter_changes(op) {
                    let clean = strip_line_ending(change.value());
                    let clipped: String = if clean.chars().count() > 220 {
                        let mut s: String = clean.chars().take(220).collect();
                        s.push('…');
                        s
                    } else {
                        clean.to_string()
                    };
                    let (code, prefix) = match change.tag() {
                        ChangeTag::Insert => {
                            added_lines += 1;
                            (1i8, '+')
                        }
                        ChangeTag::Delete => {
                            removed_lines += 1;
                            (-1i8, '-')
                        }
                        ChangeTag::Equal => (0i8, ' '),
                    };
                    if compact_lines.len() < req.max_lines {
                        compact_lines.push(format!("{prefix}{clipped}"));
                        lines.push(LineDiffEntry {
                            op: code,
                            text: clean.to_string(),
                            old_line: change.old_index().map(|i| i + 1),
                            new_line: change.new_index().map(|i| i + 1),
                        });
                    }
                }
            }
        }
    } else {
        for change in diff.iter_all_changes() {
            let clean = strip_line_ending(change.value());
            let code = match change.tag() {
                ChangeTag::Insert => {
                    added_lines += 1;
                    1i8
                }
                ChangeTag::Delete => {
                    removed_lines += 1;
                    -1i8
                }
                ChangeTag::Equal => 0i8,
            };
            if lines.len() < req.max_lines {
                lines.push(LineDiffEntry {
                    op: code,
                    text: clean.to_string(),
                    old_line: change.old_index().map(|i| i + 1),
                    new_line: change.new_index().map(|i| i + 1),
                });
            }
        }
    }

    LineDiffResponse {
        ok: true,
        added_lines,
        removed_lines,
        lines,
        compact_lines,
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. Hunk Accept / Reject (replaces EditorNotifier.applyHunkAction)
// ─────────────────────────────────────────────────────────────────────────────

#[derive(Debug, Deserialize)]
pub struct ApplyHunkRequest {
    pub original: String,
    pub current: String,
    pub hunk_index: usize,
    pub keep: bool,
}

#[derive(Debug, Serialize)]
pub struct ApplyHunkResponse {
    pub ok: bool,
    pub updated_original: String,
    pub updated_current: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn run_apply_hunk(req: ApplyHunkRequest) -> ApplyHunkResponse {
    if req.original == req.current {
        return ApplyHunkResponse {
            ok: true,
            updated_original: req.original,
            updated_current: req.current,
            error: None,
        };
    }

    let diff = TextDiff::from_lines(&req.original, &req.current);
    let groups = diff.grouped_ops(0);
    if req.hunk_index >= groups.len() {
        return ApplyHunkResponse {
            ok: false,
            updated_original: req.original,
            updated_current: req.current,
            error: Some(format!(
                "hunk_index {} out of range ({} hunks)",
                req.hunk_index,
                groups.len()
            )),
        };
    }

    let target_group = &groups[req.hunk_index];
    let old_start = target_group
        .first()
        .map(|op| op.old_range().start)
        .unwrap_or(0);
    let old_end = target_group
        .last()
        .map(|op| op.old_range().end)
        .unwrap_or(old_start);
    let new_start = target_group
        .first()
        .map(|op| op.new_range().start)
        .unwrap_or(0);
    let new_end = target_group
        .last()
        .map(|op| op.new_range().end)
        .unwrap_or(new_start);

    let mut old_slices: Vec<&str> = Vec::new();
    let mut new_slices: Vec<&str> = Vec::new();
    for change in diff.iter_all_changes() {
        match change.tag() {
            ChangeTag::Equal => {
                old_slices.push(change.value());
                new_slices.push(change.value());
            }
            ChangeTag::Delete => {
                old_slices.push(change.value());
            }
            ChangeTag::Insert => {
                new_slices.push(change.value());
            }
        }
    }

    let old_start = old_start.min(old_slices.len());
    let old_end = old_end.clamp(old_start, old_slices.len());
    let new_start = new_start.min(new_slices.len());
    let new_end = new_end.clamp(new_start, new_slices.len());

    if req.keep {
        // Accept change: update original to adopt new_slices[new_start..new_end]
        let mut next_orig = String::with_capacity(req.original.len() + 64);
        for s in &old_slices[..old_start] {
            next_orig.push_str(s);
        }
        for s in &new_slices[new_start..new_end] {
            next_orig.push_str(s);
        }
        for s in &old_slices[old_end..] {
            next_orig.push_str(s);
        }
        ApplyHunkResponse {
            ok: true,
            updated_original: next_orig,
            updated_current: req.current,
            error: None,
        }
    } else {
        // Reject change: revert current to restore old_slices[old_start..old_end]
        let mut next_curr = String::with_capacity(req.current.len() + 64);
        for s in &new_slices[..new_start] {
            next_curr.push_str(s);
        }
        for s in &old_slices[old_start..old_end] {
            next_curr.push_str(s);
        }
        for s in &new_slices[new_end..] {
            next_curr.push_str(s);
        }
        ApplyHunkResponse {
            ok: true,
            updated_original: req.original,
            updated_current: next_curr,
            error: None,
        }
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. Compact Text Delta Patch (replaces diff_match_patch in CollaborationService)
// ─────────────────────────────────────────────────────────────────────────────

#[derive(Debug, Deserialize)]
pub struct TextPatchMakeRequest {
    pub old_text: String,
    pub new_text: String,
}

#[derive(Debug, Serialize, Deserialize)]
struct PatchOp {
    /// 0 = keep `n` chars, 1 = insert `s`, -1 = delete `n` chars
    k: i8,
    #[serde(skip_serializing_if = "Option::is_none")]
    n: Option<usize>,
    #[serde(skip_serializing_if = "Option::is_none")]
    s: Option<String>,
}

#[derive(Debug, Serialize, Deserialize)]
struct PatchEnvelope {
    v: u8,
    ops: Vec<PatchOp>,
}

#[derive(Debug, Serialize)]
pub struct TextPatchMakeResponse {
    pub ok: bool,
    pub patch: String,
}

#[derive(Debug, Deserialize)]
pub struct TextPatchApplyRequest {
    pub base_text: String,
    pub patch: String,
}

#[derive(Debug, Serialize)]
pub struct TextPatchApplyResponse {
    pub ok: bool,
    pub text: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn run_text_patch_make(req: TextPatchMakeRequest) -> TextPatchMakeResponse {
    let mut ops: Vec<PatchOp> = Vec::new();
    // Use line-level diff for large docs (> 8 KB) and char-level for small interactive edits
    if req.old_text.len() + req.new_text.len() > 8192 {
        let diff = TextDiff::from_lines(&req.old_text, &req.new_text);
        for change in diff.iter_all_changes() {
            let chunk = change.value();
            let char_len = chunk.chars().count();
            match change.tag() {
                ChangeTag::Equal => {
                    if let Some(last) = ops.last_mut().filter(|o| o.k == 0) {
                        *last.n.get_or_insert(0) += char_len;
                    } else {
                        ops.push(PatchOp {
                            k: 0,
                            n: Some(char_len),
                            s: None,
                        });
                    }
                }
                ChangeTag::Delete => {
                    if let Some(last) = ops.last_mut().filter(|o| o.k == -1) {
                        *last.n.get_or_insert(0) += char_len;
                    } else {
                        ops.push(PatchOp {
                            k: -1,
                            n: Some(char_len),
                            s: None,
                        });
                    }
                }
                ChangeTag::Insert => {
                    if let Some(last) = ops.last_mut().filter(|o| o.k == 1) {
                        last.s.get_or_insert_with(String::new).push_str(chunk);
                    } else {
                        ops.push(PatchOp {
                            k: 1,
                            n: None,
                            s: Some(chunk.to_string()),
                        });
                    }
                }
            }
        }
    } else {
        let diff = TextDiff::from_chars(&req.old_text, &req.new_text);
        for change in diff.iter_all_changes() {
            let chunk = change.value();
            let char_len = chunk.chars().count();
            match change.tag() {
                ChangeTag::Equal => {
                    if let Some(last) = ops.last_mut().filter(|o| o.k == 0) {
                        *last.n.get_or_insert(0) += char_len;
                    } else {
                        ops.push(PatchOp {
                            k: 0,
                            n: Some(char_len),
                            s: None,
                        });
                    }
                }
                ChangeTag::Delete => {
                    if let Some(last) = ops.last_mut().filter(|o| o.k == -1) {
                        *last.n.get_or_insert(0) += char_len;
                    } else {
                        ops.push(PatchOp {
                            k: -1,
                            n: Some(char_len),
                            s: None,
                        });
                    }
                }
                ChangeTag::Insert => {
                    if let Some(last) = ops.last_mut().filter(|o| o.k == 1) {
                        last.s.get_or_insert_with(String::new).push_str(chunk);
                    } else {
                        ops.push(PatchOp {
                            k: 1,
                            n: None,
                            s: Some(chunk.to_string()),
                        });
                    }
                }
            }
        }
    }

    let env = PatchEnvelope { v: 1, ops };
    let patch = serde_json::to_string(&env).unwrap_or_default();
    TextPatchMakeResponse { ok: true, patch }
}

pub fn run_text_patch_apply(req: TextPatchApplyRequest) -> TextPatchApplyResponse {
    let env: PatchEnvelope = match serde_json::from_str(&req.patch) {
        Ok(e) => e,
        Err(e) => {
            return TextPatchApplyResponse {
                ok: false,
                text: req.base_text,
                error: Some(format!("Invalid patch JSON: {e}")),
            };
        }
    };
    let chars: Vec<char> = req.base_text.chars().collect();
    let mut cursor = 0usize;
    let mut out = String::with_capacity(req.base_text.len() + 64);

    for op in env.ops {
        match op.k {
            0 => {
                let n = op.n.unwrap_or(0);
                let end = (cursor + n).min(chars.len());
                for &c in &chars[cursor..end] {
                    out.push(c);
                }
                cursor = end;
            }
            -1 => {
                let n = op.n.unwrap_or(0);
                cursor = (cursor + n).min(chars.len());
            }
            1 => {
                if let Some(s) = op.s {
                    out.push_str(&s);
                }
            }
            _ => {}
        }
    }
    if cursor < chars.len() {
        for &c in &chars[cursor..] {
            out.push(c);
        }
    }

    TextPatchApplyResponse {
        ok: true,
        text: out,
        error: None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_smart_edit_stages_and_ambiguity() {
        let src = "fn main() {\n    let x = 1;\n\n    println!(\"{}\", x);\n}\n";
        // Stage 1 exact
        let r1 = run_smart_edit(SmartEditRequest {
            content: src.into(),
            edits: vec![SmartEditItem {
                old_text: "let x = 1;".into(),
                new_text: "let x = 42;".into(),
            }],
        });
        assert!(r1.ok && r1.stages == vec![1]);
        assert!(r1.updated_content.unwrap().contains("let x = 42;"));

        // Stage 4 blank-line-tolerant
        let r4 = run_smart_edit(SmartEditRequest {
            content: src.into(),
            edits: vec![SmartEditItem {
                old_text: "let x = 1;\nprintln!(\"{}\", x);".into(),
                new_text: "    let x = 7;\n    println!(\"{}\", x);".into(),
            }],
        });
        assert!(r4.ok && r4.stages == vec![4]);
        assert!(r4.updated_content.unwrap().contains("let x = 7;"));

        // Ambiguity guard
        let dup = "a = 1;\na = 1;\n";
        let r_amb = run_smart_edit(SmartEditRequest {
            content: dup.into(),
            edits: vec![SmartEditItem {
                old_text: "a = 1;".into(),
                new_text: "a = 2;".into(),
            }],
        });
        assert!(!r_amb.ok);
        assert!(r_amb.error.unwrap().contains("Ambiguous"));
    }

    #[test]
    fn test_line_diff_hunk_and_patch_roundtrip() {
        let orig = "line 1\nline 2\nline 3\nline 4\n";
        let curr = "line 1\nline 2 edited\nline 3\nline 5\n";

        let ld = run_line_diff(LineDiffRequest {
            original: orig.into(),
            current: curr.into(),
            compact: true,
            max_lines: 100,
            context_lines: 1,
        });
        assert!(ld.ok);
        assert_eq!(ld.added_lines, 2);
        assert_eq!(ld.removed_lines, 2);
        assert!(!ld.compact_lines.is_empty());

        // Reject hunk 0 -> restores "line 2", keeps "line 5"
        let rej = run_apply_hunk(ApplyHunkRequest {
            original: orig.into(),
            current: curr.into(),
            hunk_index: 0,
            keep: false,
        });
        assert!(rej.ok);
        assert_eq!(rej.updated_current, "line 1\nline 2\nline 3\nline 5\n");

        // Patch make + apply roundtrip (including UTF-8 Cyrillic)
        let a = "Привет мир\nвторая строка";
        let b = "Привет Rust!\nвторая строка\nтретья";
        let made = run_text_patch_make(TextPatchMakeRequest {
            old_text: a.into(),
            new_text: b.into(),
        });
        assert!(made.ok);
        let applied = run_text_patch_apply(TextPatchApplyRequest {
            base_text: a.into(),
            patch: made.patch,
        });
        assert!(applied.ok);
        assert_eq!(applied.text, b);
    }
}

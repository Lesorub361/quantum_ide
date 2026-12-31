use std::collections::HashMap;
use std::fs;
use std::path::{Path, PathBuf};
use std::sync::{Mutex, OnceLock};

use ignore::WalkBuilder;
use nucleo_matcher::pattern::{CaseMatching, Normalization, Pattern};
use nucleo_matcher::{Config, Matcher, Utf32Str};
use rayon::prelude::*;
use serde::{Deserialize, Serialize};

use crate::search::should_skip_dir_name;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
struct SourceStamp {
    size: u64,
    modified_nanos: u128,
}

#[derive(Default)]
struct IndexedSource {
    stamp: SourceStamp,
    symbols: Vec<AstSymbol>,
}

impl Default for SourceStamp {
    fn default() -> Self {
        Self {
            size: 0,
            modified_nanos: 0,
        }
    }
}

fn workspace_symbol_cache() -> &'static Mutex<HashMap<PathBuf, HashMap<String, IndexedSource>>> {
    static CACHE: OnceLock<Mutex<HashMap<PathBuf, HashMap<String, IndexedSource>>>> =
        OnceLock::new();
    CACHE.get_or_init(|| Mutex::new(HashMap::new()))
}

#[derive(Debug, Clone, Serialize)]
pub struct AstSymbol {
    pub name: String,
    pub kind: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub parent: Option<String>,
    pub relative_path: String,
    pub start_line: usize,
    pub end_line: usize,
    pub signature: String,
}

#[derive(Debug, Serialize)]
pub struct OutlineResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    pub language: String,
    pub total_lines: usize,
    pub symbols: Vec<AstSymbol>,
}

#[derive(Debug, Serialize)]
pub struct ReadSymbolResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    pub matches: Vec<SymbolBodyMatch>,
}

#[derive(Debug, Serialize)]
pub struct SymbolBodyMatch {
    pub name: String,
    pub kind: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub parent: Option<String>,
    pub start_line: usize,
    pub end_line: usize,
    pub truncated: bool,
    pub body: String,
}

#[derive(Debug, Deserialize)]
pub struct WorkspaceSymbolRequest {
    pub workspace: String,
    #[serde(default)]
    pub query: String,
    #[serde(default)]
    pub kind: Option<String>,
    #[serde(default = "default_sym_limit")]
    pub limit: usize,
}

fn default_sym_limit() -> usize {
    40
}

#[derive(Debug, Serialize)]
pub struct WorkspaceSymbolResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    pub files_indexed: usize,
    pub total_symbols: usize,
    pub symbols: Vec<AstSymbol>,
}

#[derive(Debug, Serialize)]
pub struct NativeDiagnostic {
    pub line: usize,
    pub column: usize,
    pub severity: &'static str, // "error" | "warning"
    pub message: String,
}

#[derive(Debug, Serialize)]
pub struct DiagnosticsResponse {
    pub ok: bool,
    pub diagnostics: Vec<NativeDiagnostic>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Lang {
    Dart,
    Kotlin,
    Java,
    TypeScript,
    JavaScript,
    Python,
    Rust,
    Go,
    Cpp,
    Swift,
    Json,
    Yaml,
    Unknown,
}

impl Lang {
    fn from_path(path: &str) -> Self {
        let ext = Path::new(path)
            .extension()
            .and_then(|e| e.to_str())
            .unwrap_or("")
            .to_ascii_lowercase();
        match ext.as_str() {
            "dart" => Lang::Dart,
            "kt" | "kts" => Lang::Kotlin,
            "java" => Lang::Java,
            "ts" | "tsx" | "mts" | "cts" => Lang::TypeScript,
            "js" | "jsx" | "mjs" | "cjs" => Lang::JavaScript,
            "py" | "pyw" => Lang::Python,
            "rs" => Lang::Rust,
            "go" => Lang::Go,
            "c" | "cc" | "cpp" | "cxx" | "h" | "hpp" => Lang::Cpp,
            "swift" => Lang::Swift,
            "json" | "arb" => Lang::Json,
            "yaml" | "yml" => Lang::Yaml,
            _ => Lang::Unknown,
        }
    }

    fn as_str(self) -> &'static str {
        match self {
            Lang::Dart => "dart",
            Lang::Kotlin => "kotlin",
            Lang::Java => "java",
            Lang::TypeScript => "typescript",
            Lang::JavaScript => "javascript",
            Lang::Python => "python",
            Lang::Rust => "rust",
            Lang::Go => "go",
            Lang::Cpp => "cpp",
            Lang::Swift => "swift",
            Lang::Json => "json",
            Lang::Yaml => "yaml",
            Lang::Unknown => "unknown",
        }
    }

    fn is_source_for_indexing(self) -> bool {
        !matches!(self, Lang::Json | Lang::Yaml | Lang::Unknown)
    }
}

const NON_SYMBOL_KEYWORDS: &[&str] = &[
    "if", "for", "while", "switch", "catch", "return", "new", "const", "final", "var", "else",
    "case", "throw", "yield", "await", "assert", "super", "this", "sizeof", "typeof", "match",
    "loop", "when", "try", "finally", "do", "in", "is", "as", "not", "and", "or",
];

/// Strips string literals and comments from each line while tracking multi-line
/// block comments and triple-quoted strings, returning per-line sanitized code
/// so brace counting and symbol matching never false-trigger on comments/strings.
fn strip_comments_and_strings(lines: &[&str], lang: Lang) -> Vec<String> {
    let mut out = Vec::with_capacity(lines.len());
    let mut in_block_comment = false;
    let mut in_triple_single = false;
    let mut in_triple_double = false;
    let hash_comments = matches!(lang, Lang::Python | Lang::Yaml);

    for line in lines {
        let bytes = line.as_bytes();
        let len = bytes.len();
        let mut clean = String::with_capacity(len);
        let mut i = 0usize;
        let mut in_single = false;
        let mut in_double = false;
        let mut in_backtick = false;
        let mut escaped = false;

        while i < len {
            let b = bytes[i];
            let b2 = if i + 1 < len { bytes[i + 1] } else { 0 };
            let b3 = if i + 2 < len { bytes[i + 2] } else { 0 };

            if in_block_comment {
                if b == b'*' && b2 == b'/' {
                    in_block_comment = false;
                    i += 2;
                } else {
                    i += 1;
                }
                continue;
            }
            if in_triple_single {
                if b == b'\'' && b2 == b'\'' && b3 == b'\'' {
                    in_triple_single = false;
                    i += 3;
                } else {
                    i += 1;
                }
                continue;
            }
            if in_triple_double {
                if b == b'"' && b2 == b'"' && b3 == b'"' {
                    in_triple_double = false;
                    i += 3;
                } else {
                    i += 1;
                }
                continue;
            }
            if in_single {
                if escaped {
                    escaped = false;
                } else if b == b'\\' {
                    escaped = true;
                } else if b == b'\'' {
                    in_single = false;
                }
                i += 1;
                continue;
            }
            if in_double {
                if escaped {
                    escaped = false;
                } else if b == b'\\' {
                    escaped = true;
                } else if b == b'"' {
                    in_double = false;
                }
                i += 1;
                continue;
            }
            if in_backtick {
                if escaped {
                    escaped = false;
                } else if b == b'\\' {
                    escaped = true;
                } else if b == b'`' {
                    in_backtick = false;
                }
                i += 1;
                continue;
            }

            if hash_comments && b == b'#' {
                break;
            }
            if !hash_comments && b == b'/' && b2 == b'/' {
                break;
            }
            if !hash_comments && b == b'/' && b2 == b'*' {
                in_block_comment = true;
                i += 2;
                continue;
            }
            if b == b'\'' && b2 == b'\'' && b3 == b'\'' {
                in_triple_single = true;
                clean.push(' ');
                i += 3;
                continue;
            }
            if b == b'"' && b2 == b'"' && b3 == b'"' {
                in_triple_double = true;
                clean.push(' ');
                i += 3;
                continue;
            }
            if b == b'\'' {
                // Rust lifetimes like `'a` or `'static` are not char literals if not closed soon.
                if lang == Lang::Rust {
                    let is_char_lit = (i + 2 < len && bytes[i + 2] == b'\'')
                        || (i + 3 < len && bytes[i + 1] == b'\\' && bytes[i + 3] == b'\'');
                    if !is_char_lit {
                        clean.push('\'');
                        i += 1;
                        continue;
                    }
                }
                in_single = true;
                clean.push(' ');
                i += 1;
                continue;
            }
            if b == b'"' {
                in_double = true;
                clean.push(' ');
                i += 1;
                continue;
            }
            if b == b'`' && matches!(lang, Lang::TypeScript | Lang::JavaScript | Lang::Go) {
                in_backtick = true;
                clean.push(' ');
                i += 1;
                continue;
            }

            if b.is_ascii() {
                clean.push(b as char);
                i += 1;
            } else {
                // Preserve UTF-8 scalar cleanly.
                let ch = line[i..].chars().next().unwrap_or(' ');
                clean.push(ch);
                i += ch.len_utf8();
            }
        }
        out.push(clean);
    }
    out
}

fn is_ident_char(b: u8) -> bool {
    b.is_ascii_alphanumeric() || b == b'_' || b == b'$'
}

fn extract_ident_after(s: &str, keyword: &str) -> Option<String> {
    let bytes = s.as_bytes();
    let kw_bytes = keyword.as_bytes();
    let mut start = 0usize;
    while let Some(pos) = s[start..].find(keyword) {
        let abs = start + pos;
        let left_ok = abs == 0 || !is_ident_char(bytes[abs - 1]);
        let after = abs + kw_bytes.len();
        let right_ok = after < bytes.len() && bytes[after].is_ascii_whitespace();
        if left_ok && right_ok {
            let rest = s[after..].trim_start();
            let ident: String = rest
                .chars()
                .take_while(|c| c.is_ascii_alphanumeric() || *c == '_' || *c == '$')
                .collect();
            if !ident.is_empty() && !NON_SYMBOL_KEYWORDS.contains(&ident.as_str()) {
                return Some(ident);
            }
        }
        start = abs + kw_bytes.len();
    }
    None
}

fn detect_symbol_on_line(clean: &str, raw: &str, lang: Lang, brace_depth: i32) -> Option<(String, String)> {
    let trimmed = clean.trim();
    if trimmed.is_empty()
        || trimmed.starts_with("import ")
        || trimmed.starts_with("package ")
        || trimmed.starts_with("using ")
        || trimmed.starts_with("return ")
        || trimmed.starts_with('@')
    {
        return None;
    }

    // 1. Primary type/container declarations
    if let Some(name) = extract_ident_after(trimmed, "class") {
        return Some(("class".into(), name));
    }
    if let Some(name) = extract_ident_after(trimmed, "enum") {
        return Some(("enum".into(), name));
    }
    if let Some(name) = extract_ident_after(trimmed, "mixin") {
        return Some(("mixin".into(), name));
    }
    if let Some(name) = extract_ident_after(trimmed, "extension") {
        return Some(("extension".into(), name));
    }
    if let Some(name) = extract_ident_after(trimmed, "struct") {
        return Some(("struct".into(), name));
    }
    if let Some(name) = extract_ident_after(trimmed, "interface") {
        return Some(("interface".into(), name));
    }
    if let Some(name) = extract_ident_after(trimmed, "trait") {
        return Some(("trait".into(), name));
    }
    if lang == Lang::Kotlin {
        if let Some(name) = extract_ident_after(trimmed, "object") {
            return Some(("object".into(), name));
        }
    }
    if lang == Lang::Rust {
        if trimmed.starts_with("impl ") || trimmed.starts_with("impl<") {
            let rest = trimmed.trim_start_matches("impl").trim();
            let target = rest
                .split('{')
                .next()
                .unwrap_or("")
                .trim()
                .to_string();
            if !target.is_empty() {
                return Some(("impl".into(), target));
            }
        }
    }
    if let Some(name) = extract_ident_after(trimmed, "typedef") {
        return Some(("typedef".into(), name));
    }

    // 2. Language-explicit function keywords
    match lang {
        Lang::Python => {
            if let Some(name) = extract_ident_after(trimmed, "def") {
                return Some((
                    if brace_depth > 0 { "method" } else { "function" }.into(),
                    name,
                ));
            }
            return None;
        }
        Lang::Rust => {
            if let Some(name) = extract_ident_after(trimmed, "fn") {
                return Some((
                    if brace_depth > 0 { "method" } else { "function" }.into(),
                    name,
                ));
            }
            return None;
        }
        Lang::Kotlin => {
            if let Some(name) = extract_ident_after(trimmed, "fun") {
                return Some((
                    if brace_depth > 0 { "method" } else { "function" }.into(),
                    name,
                ));
            }
            return None;
        }
        Lang::Go => {
            if trimmed.starts_with("func ") {
                let rest = trimmed.trim_start_matches("func").trim_start();
                let after_recv = if rest.starts_with('(') {
                    rest.split_once(')').map(|(_, r)| r.trim_start()).unwrap_or(rest)
                } else {
                    rest
                };
                let name: String = after_recv
                    .chars()
                    .take_while(|c| c.is_ascii_alphanumeric() || *c == '_')
                    .collect();
                if !name.is_empty() {
                    return Some((
                        if rest.starts_with('(') { "method" } else { "function" }.into(),
                        name,
                    ));
                }
            }
            return None;
        }
        Lang::Swift => {
            if let Some(name) = extract_ident_after(trimmed, "func") {
                return Some((
                    if brace_depth > 0 { "method" } else { "function" }.into(),
                    name,
                ));
            }
            return None;
        }
        Lang::TypeScript | Lang::JavaScript => {
            if let Some(name) = extract_ident_after(trimmed, "function") {
                return Some(("function".into(), name));
            }
            if let Some(name) = extract_ident_after(trimmed, "type") {
                if trimmed.contains('=') {
                    return Some(("typedef".into(), name));
                }
            }
            if (trimmed.starts_with("export const ") || trimmed.starts_with("const "))
                && trimmed.contains("=>")
            {
                if let Some(name) = extract_ident_after(trimmed, "const") {
                    return Some(("function".into(), name));
                }
            }
        }
        Lang::Dart => {
            // Riverpod providers at top-level
            if brace_depth == 0
                && (raw.contains("Provider(") || raw.contains("Provider<") || raw.contains("Provider."))
            {
                if let Some(name) = extract_ident_after(trimmed, "final") {
                    return Some(("provider".into(), name));
                }
            }
        }
        _ => {}
    }

    // 3. C-family / Dart / Java / TS method or function declaration heuristic (at depth 0 or 1)
    if brace_depth <= 1 && trimmed.contains('(') {
        // Ignore control flow, assignments, and simple call statements ending with `;`
        if trimmed.ends_with(';') && !trimmed.contains("=>") && !trimmed.starts_with("abstract ") {
            return None;
        }
        if trimmed.starts_with('.') || trimmed.contains(" = ") && !trimmed.contains("=>") {
            return None;
        }
        let before_paren = trimmed.split('(').next()?.trim_end();
        if before_paren.is_empty() {
            return None;
        }
        // Strip trailing generic type params on method name like `foo<T>` without
        // truncating generic return types like `Future<void> foo`.
        let before_generic = if before_paren.ends_with('>') {
            let mut angle_depth = 0i32;
            let mut cut = before_paren.len();
            for (idx, ch) in before_paren.char_indices().rev() {
                if ch == '>' {
                    angle_depth += 1;
                } else if ch == '<' {
                    angle_depth -= 1;
                    if angle_depth == 0 {
                        cut = idx;
                        break;
                    }
                }
            }
            before_paren[..cut].trim_end()
        } else {
            before_paren
        };
        let tokens: Vec<&str> = before_generic.split_whitespace().collect();
        if tokens.is_empty() {
            return None;
        }
        let candidate = *tokens.last()?;
        // Validate identifier
        let valid_ident = candidate
            .bytes()
            .next()
            .is_some_and(|b| b.is_ascii_alphabetic() || b == b'_')
            && candidate.bytes().all(is_ident_char);
        if !valid_ident || NON_SYMBOL_KEYWORDS.contains(&candidate) {
            return None;
        }
        // Require either a return type / modifier before the name OR a block/arrow opener
        let has_body_marker = trimmed.ends_with('{')
            || trimmed.contains(") {")
            || trimmed.contains(") async")
            || trimmed.contains(") =>")
            || trimmed.ends_with(')')
            || trimmed.ends_with(',');
        if !has_body_marker {
            return None;
        }
        if tokens.len() == 1 && brace_depth == 0 {
            return None;
        }
        let kind = if brace_depth > 0 { "method" } else { "function" };
        return Some((kind.into(), candidate.to_string()));
    }

    None
}

fn find_brace_block_end(clean_lines: &[String], start_idx: usize) -> usize {
    let mut depth = 0i32;
    let mut saw_open = false;
    for (idx, line) in clean_lines.iter().enumerate().skip(start_idx) {
        for ch in line.chars() {
            if ch == '{' {
                depth += 1;
                saw_open = true;
            } else if ch == '}' {
                depth -= 1;
                if saw_open && depth <= 0 {
                    return idx + 1; // 1-indexed
                }
            }
        }
        // Single-line arrow function or semicolon declaration without `{}`
        if !saw_open && line.trim_end().ends_with(';') {
            return idx + 1;
        }
        // Don't scan forever for an opening brace if declaration ended
        if !saw_open && idx > start_idx + 12 {
            return start_idx + 1;
        }
    }
    clean_lines.len()
}

fn find_python_block_end(lines: &[&str], start_idx: usize) -> usize {
    let base_indent = lines[start_idx]
        .chars()
        .take_while(|c| *c == ' ' || *c == '\t')
        .count();
    let mut last_non_empty = start_idx + 1;
    for (idx, line) in lines.iter().enumerate().skip(start_idx + 1) {
        let trimmed = line.trim();
        if trimmed.is_empty() || trimmed.starts_with('#') {
            continue;
        }
        let indent = line
            .chars()
            .take_while(|c| *c == ' ' || *c == '\t')
            .count();
        if indent <= base_indent {
            return last_non_empty;
        }
        last_non_empty = idx + 1;
    }
    last_non_empty
}

pub fn extract_ast_symbols(relative_path: &str, content: &str) -> (String, usize, Vec<AstSymbol>) {
    let lang = Lang::from_path(relative_path);
    let lines: Vec<&str> = content.lines().collect();
    let total_lines = lines.len();
    if total_lines == 0 {
        return (lang.as_str().to_string(), 0, Vec::new());
    }
    let clean_lines = strip_comments_and_strings(&lines, lang);
    let mut symbols: Vec<AstSymbol> = Vec::new();

    // Stack of active container scopes: (name, end_line_1indexed)
    let mut scope_stack: Vec<(String, usize)> = Vec::new();
    let mut brace_depth = 0i32;

    for i in 0..total_lines {
        let line_no = i + 1;
        while scope_stack.last().is_some_and(|(_, end)| line_no > *end) {
            scope_stack.pop();
        }

        let effective_depth = if lang == Lang::Python {
            if lines[i].starts_with(' ') || lines[i].starts_with('\t') {
                1
            } else {
                0
            }
        } else {
            brace_depth
        };

        if let Some((kind, name)) = detect_symbol_on_line(&clean_lines[i], lines[i], lang, effective_depth) {
            let end_line = if lang == Lang::Python {
                find_python_block_end(&lines, i)
            } else {
                find_brace_block_end(&clean_lines, i)
            };
            let parent = scope_stack.last().map(|(p, _)| p.clone());
            let raw_trim = lines[i].trim();
            let signature = if raw_trim.chars().count() > 120 {
                format!("{}…", raw_trim.chars().take(120).collect::<String>())
            } else {
                raw_trim.to_string()
            };
            let is_container = matches!(
                kind.as_str(),
                "class" | "enum" | "mixin" | "extension" | "struct" | "interface" | "trait" | "object" | "impl"
            );
            symbols.push(AstSymbol {
                name: name.clone(),
                kind,
                parent,
                relative_path: relative_path.to_string(),
                start_line: line_no,
                end_line,
                signature,
            });
            if is_container && end_line > line_no {
                scope_stack.push((name, end_line));
            }
        }

        if lang != Lang::Python {
            for ch in clean_lines[i].chars() {
                if ch == '{' {
                    brace_depth += 1;
                } else if ch == '}' {
                    brace_depth = (brace_depth - 1).max(0);
                }
            }
        }
    }

    (lang.as_str().to_string(), total_lines, symbols)
}

pub fn run_outline(file_path: &str, content_opt: Option<&str>) -> OutlineResponse {
    let owned_content;
    let content = match content_opt {
        Some(c) => c,
        None => match fs::read_to_string(file_path) {
            Ok(c) => {
                owned_content = c;
                &owned_content
            }
            Err(e) => {
                return OutlineResponse {
                    ok: false,
                    error: Some(format!("Failed to read {file_path}: {e}")),
                    language: "unknown".into(),
                    total_lines: 0,
                    symbols: Vec::new(),
                };
            }
        },
    };
    let (language, total_lines, symbols) = extract_ast_symbols(file_path, content);
    OutlineResponse {
        ok: true,
        error: None,
        language,
        total_lines,
        symbols,
    }
}

pub fn run_read_symbol(file_path: &str, symbol_name: &str, max_lines: usize) -> ReadSymbolResponse {
    let target = symbol_name.trim();
    if target.is_empty() {
        return ReadSymbolResponse {
            ok: false,
            error: Some("symbol_name must not be empty".into()),
            matches: Vec::new(),
        };
    }
    let content = match fs::read_to_string(file_path) {
        Ok(c) => c,
        Err(e) => {
            return ReadSymbolResponse {
                ok: false,
                error: Some(format!("Failed to read {file_path}: {e}")),
                matches: Vec::new(),
            };
        }
    };
    let lines: Vec<&str> = content.lines().collect();
    let (_, _, symbols) = extract_ast_symbols(file_path, &content);

    // Support `ClassName.methodName` or bare `symbolName`.
    let (want_parent, want_name) = match target.split_once('.') {
        Some((p, m)) => (Some(p.to_ascii_lowercase()), m.to_ascii_lowercase()),
        None => (None, target.to_ascii_lowercase()),
    };

    let cap = max_lines.max(10);
    let mut matches = Vec::new();
    for sym in symbols {
        let name_eq = sym.name.to_ascii_lowercase() == want_name;
        let parent_ok = match &want_parent {
            Some(wp) => sym
                .parent
                .as_ref()
                .is_some_and(|p| p.to_ascii_lowercase() == *wp),
            None => true,
        };
        if !(name_eq && parent_ok) {
            continue;
        }
        let s_idx = sym.start_line.saturating_sub(1).min(lines.len());
        let e_idx = sym.end_line.min(lines.len());
        let slice = &lines[s_idx..e_idx];
        let truncated = slice.len() > cap;
        let mut body = String::new();
        for (offset, line) in slice.iter().take(cap).enumerate() {
            body.push_str(&format!("{:5}: {}\n", sym.start_line + offset, line));
        }
        matches.push(SymbolBodyMatch {
            name: sym.name,
            kind: sym.kind,
            parent: sym.parent,
            start_line: sym.start_line,
            end_line: sym.end_line,
            truncated,
            body,
        });
        if matches.len() >= 5 {
            break;
        }
    }

    ReadSymbolResponse {
        ok: true,
        error: None,
        matches,
    }
}

pub fn run_index_workspace_symbols(req: WorkspaceSymbolRequest) -> WorkspaceSymbolResponse {
    let root = PathBuf::from(&req.workspace);
    if !root.exists() {
        return WorkspaceSymbolResponse {
            ok: false,
            error: Some(format!("Workspace not found: {}", root.display())),
            files_indexed: 0,
            total_symbols: 0,
            symbols: Vec::new(),
        };
    }

    let root = fs::canonicalize(&root).unwrap_or(root);
    let files: Vec<(PathBuf, String, SourceStamp)> = WalkBuilder::new(&root)
        .hidden(false)
        .git_ignore(true)
        .git_global(false)
        .git_exclude(true)
        .follow_links(false)
        .filter_entry(|e| {
            if e.depth() == 0 {
                return true;
            }
            if e.file_type().is_some_and(|ft| ft.is_dir()) {
                if let Some(name) = e.file_name().to_str() {
                    if should_skip_dir_name(name) {
                        return false;
                    }
                }
            }
            true
        })
        .build()
        .flatten()
        .filter(|e| e.file_type().is_some_and(|ft| ft.is_file()))
        .filter_map(|e| {
            let p = e.into_path();
            let rel = p
                .strip_prefix(&root)
                .unwrap_or(&p)
                .to_string_lossy()
                .replace('\\', "/");
            if Lang::from_path(&rel).is_source_for_indexing() {
                let metadata = fs::metadata(&p).ok()?;
                let modified_nanos = metadata
                    .modified()
                    .ok()?
                    .duration_since(std::time::UNIX_EPOCH)
                    .ok()?
                    .as_nanos();
                Some((
                    p,
                    rel,
                    SourceStamp {
                        size: metadata.len(),
                        modified_nanos,
                    },
                ))
            } else {
                None
            }
        })
        .collect();

    let files_indexed = files.len();
    let Ok(mut cache) = workspace_symbol_cache().lock() else {
        return WorkspaceSymbolResponse {
            ok: false,
            error: Some("workspace symbol cache lock poisoned".into()),
            files_indexed,
            total_symbols: 0,
            symbols: Vec::new(),
        };
    };
    if !cache.contains_key(&root) && cache.len() >= 4 {
        cache.clear();
    }
    let indexed = cache.entry(root.clone()).or_default();
    let refresh: Vec<_> = files
        .iter()
        .filter(|(_, rel, stamp)| {
            indexed
                .get(rel)
                .map_or(true, |cached| cached.stamp != *stamp)
        })
        .cloned()
        .collect();
    let refreshed: Vec<(String, IndexedSource)> = refresh
        .par_iter()
        .map(|(path, rel, stamp)| {
            let symbols = if stamp.size <= 512 * 1024 {
                fs::read_to_string(path)
                    .map(|content| extract_ast_symbols(rel, &content).2)
                    .unwrap_or_default()
            } else {
                Vec::new()
            };
            (
                rel.clone(),
                IndexedSource {
                    stamp: *stamp,
                    symbols,
                },
            )
        })
        .collect();
    for (rel, source) in refreshed {
        indexed.insert(rel, source);
    }

    let current_files: std::collections::HashSet<&str> =
        files.iter().map(|(_, rel, _)| rel.as_str()).collect();
    indexed.retain(|rel, _| current_files.contains(rel.as_str()));
    let mut all_symbols: Vec<AstSymbol> = Vec::new();
    for (_, rel, _) in &files {
        if let Some(source) = indexed.get(rel) {
            all_symbols.extend(source.symbols.iter().cloned());
        }
    }

    let total_symbols = all_symbols.len();
    let kind_filter = req.kind.as_deref().map(|k| k.trim().to_ascii_lowercase());
    let query = req.query.trim();

    let filtered: Vec<AstSymbol> = all_symbols
        .into_iter()
        .filter(|s| match &kind_filter {
            Some(kf) if !kf.is_empty() => s.kind.to_ascii_lowercase() == *kf,
            _ => true,
        })
        .collect();

    let limit = req.limit.max(1);
    if query.is_empty() {
        let mut syms = filtered;
        syms.truncate(limit);
        return WorkspaceSymbolResponse {
            ok: true,
            error: None,
            files_indexed,
            total_symbols,
            symbols: syms,
        };
    }

    let mut matcher = Matcher::new(Config::DEFAULT);
    let pattern = Pattern::parse(query, CaseMatching::Smart, Normalization::Smart);
    let mut buf = Vec::new();

    let mut scored: Vec<(u32, AstSymbol)> = filtered
        .into_iter()
        .filter_map(|sym| {
            buf.clear();
            let hay = Utf32Str::new(&sym.name, &mut buf);
            let mut score = pattern.score(hay, &mut matcher)?;
            if matches!(
                sym.kind.as_str(),
                "class" | "enum" | "mixin" | "provider" | "struct" | "interface" | "trait"
            ) {
                score = score.saturating_add(16);
            }
            if sym.name.eq_ignore_ascii_case(query) {
                score = score.saturating_add(256);
            }
            Some((score, sym))
        })
        .collect();

    scored.sort_by(|a, b| {
        b.0.cmp(&a.0)
            .then_with(|| a.1.name.len().cmp(&b.1.name.len()))
            .then_with(|| a.1.relative_path.cmp(&b.1.relative_path))
    });

    let symbols: Vec<AstSymbol> = scored.into_iter().take(limit).map(|(_, s)| s).collect();
    WorkspaceSymbolResponse {
        ok: true,
        error: None,
        files_indexed,
        total_symbols,
        symbols,
    }
}

/// Converts a UTF-8 byte offset inside `line` into a 1-based UTF-16 code unit column
/// (matching LSP and Flutter/Dart editor column coordinates for Cyrillic/emoji text).
fn utf16_col(line: &str, byte_idx: usize) -> usize {
    let mut safe = byte_idx.min(line.len());
    while safe > 0 && !line.is_char_boundary(safe) {
        safe -= 1;
    }
    line[..safe].encode_utf16().count() + 1
}

/// Returns true when a `/` at `pos` in JS/TS is likely starting a regex literal
/// rather than a division operator.
fn looks_like_js_regex_start(bytes: &[u8], pos: usize) -> bool {
    if pos + 1 >= bytes.len() {
        return false;
    }
    let next = bytes[pos + 1];
    if next == b'/' || next == b'*' {
        return false;
    }
    let mut j = pos;
    while j > 0 {
        j -= 1;
        let ch = bytes[j];
        if ch.is_ascii_whitespace() {
            continue;
        }
        return matches!(
            ch,
            b'=' | b'(' | b'[' | b',' | b':' | b'!' | b'&' | b'|' | b'?' | b';' | b'{' | b'~'
                | b'^'
        ) || (ch == b'n' && j >= 5 && &bytes[j - 5..=j] == b"return")
            || (ch == b'e' && j >= 3 && &bytes[j - 3..=j] == b"case");
    }
    true
}

/// Fast native lexical & structural diagnostics (balanced brackets, unclosed
/// strings/block comments, raw strings, JS/TS template & regex literals,
/// Python, YAML indentation, and JSON parse verification).
pub fn run_diagnostics(file_path: &str, content: &str) -> DiagnosticsResponse {
    const MAX_DIAGNOSTICS: usize = 200;
    const MAX_UNCLOSED: usize = 50;

    if content.is_empty() {
        return DiagnosticsResponse {
            ok: true,
            diagnostics: Vec::new(),
        };
    }
    let lang = Lang::from_path(file_path);
    let mut diagnostics = Vec::new();

    if lang == Lang::Json {
        if let Err(e) = serde_json::from_str::<serde_json::Value>(content) {
            diagnostics.push(NativeDiagnostic {
                line: e.line(),
                column: e.column(),
                severity: "error",
                message: format!("Invalid JSON: {e}"),
            });
        }
        return DiagnosticsResponse {
            ok: true,
            diagnostics,
        };
    }

    if lang == Lang::Yaml {
        for (line_idx, line) in content.lines().enumerate() {
            let trimmed = line.trim_start_matches(' ');
            if trimmed.is_empty() || trimmed.starts_with('#') {
                continue;
            }
            if let Some(tab_pos) = line.bytes().take_while(|b| *b == b' ' || *b == b'\t').position(|b| b == b'\t') {
                diagnostics.push(NativeDiagnostic {
                    line: line_idx + 1,
                    column: utf16_col(line, tab_pos),
                    severity: "error",
                    message: "YAML indentation error: tabs are forbidden, use spaces".into(),
                });
                if diagnostics.len() >= MAX_DIAGNOSTICS {
                    break;
                }
            }
        }
        return DiagnosticsResponse {
            ok: true,
            diagnostics,
        };
    }

    if !matches!(
        lang,
        Lang::Dart
            | Lang::Kotlin
            | Lang::Java
            | Lang::TypeScript
            | Lang::JavaScript
            | Lang::Python
            | Lang::Rust
            | Lang::Go
            | Lang::Cpp
            | Lang::Swift
    ) {
        return DiagnosticsResponse {
            ok: true,
            diagnostics,
        };
    }

    let is_python = lang == Lang::Python;
    let supports_triple_single = matches!(lang, Lang::Dart | Lang::Python);
    let supports_triple_double = matches!(lang, Lang::Dart | Lang::Python | Lang::Kotlin | Lang::Java | Lang::Swift);
    let supports_backtick = matches!(lang, Lang::TypeScript | Lang::JavaScript | Lang::Go);
    let backtick_escapes = matches!(lang, Lang::TypeScript | Lang::JavaScript);
    let supports_js_regex = matches!(lang, Lang::TypeScript | Lang::JavaScript);
    let supports_raw_r_prefix = matches!(lang, Lang::Dart | Lang::Python);

    let lines: Vec<&str> = content.lines().collect();
    let mut stack: Vec<(char, usize, usize)> = Vec::new();
    let mut in_block_comment = false;
    let mut block_comment_start = (1usize, 1usize);
    let mut in_triple_single = false;
    let mut in_triple_double = false;
    let mut triple_raw = false;
    let mut triple_start = (1usize, 1usize);
    let mut in_backtick = false;
    let mut backtick_start = (1usize, 1usize);
    let mut in_rust_raw: Option<usize> = None; // Some(hash_count)
    let mut rust_raw_start = (1usize, 1usize);

    for (line_idx, line) in lines.iter().enumerate() {
        let line_no = line_idx + 1;
        let bytes = line.as_bytes();
        let len = bytes.len();
        let mut i = 0usize;
        let mut in_single = false;
        let mut in_double = false;
        let mut single_line_raw = false;
        let mut escaped = false;
        let mut string_start_col = 1usize;

        while i < len {
            let b = bytes[i];
            let b2 = if i + 1 < len { bytes[i + 1] } else { 0 };
            let b3 = if i + 2 < len { bytes[i + 2] } else { 0 };

            if in_block_comment {
                if b == b'*' && b2 == b'/' {
                    in_block_comment = false;
                    i += 2;
                } else {
                    i += 1;
                }
                continue;
            }
            if let Some(hashes) = in_rust_raw {
                if b == b'"' {
                    let mut h = 0usize;
                    while h < hashes && i + 1 + h < len && bytes[i + 1 + h] == b'#' {
                        h += 1;
                    }
                    if h == hashes {
                        in_rust_raw = None;
                        i += 1 + hashes;
                        continue;
                    }
                }
                i += 1;
                continue;
            }
            if in_triple_single {
                if !triple_raw && b == b'\\' {
                    i += 2;
                    continue;
                }
                if b == b'\'' && b2 == b'\'' && b3 == b'\'' {
                    in_triple_single = false;
                    triple_raw = false;
                    i += 3;
                } else {
                    i += 1;
                }
                continue;
            }
            if in_triple_double {
                if !triple_raw && b == b'\\' {
                    i += 2;
                    continue;
                }
                if b == b'"' && b2 == b'"' && b3 == b'"' {
                    in_triple_double = false;
                    triple_raw = false;
                    i += 3;
                } else {
                    i += 1;
                }
                continue;
            }
            if in_backtick {
                if backtick_escapes && escaped {
                    escaped = false;
                    i += 1;
                    continue;
                }
                if backtick_escapes && b == b'\\' {
                    escaped = true;
                    i += 1;
                    continue;
                }
                if b == b'`' {
                    in_backtick = false;
                }
                i += 1;
                continue;
            }
            if in_single {
                if !single_line_raw && escaped {
                    escaped = false;
                } else if !single_line_raw && b == b'\\' {
                    escaped = true;
                } else if b == b'\'' {
                    in_single = false;
                    single_line_raw = false;
                }
                i += 1;
                continue;
            }
            if in_double {
                if !single_line_raw && escaped {
                    escaped = false;
                } else if !single_line_raw && b == b'\\' {
                    escaped = true;
                } else if b == b'"' {
                    in_double = false;
                    single_line_raw = false;
                }
                i += 1;
                continue;
            }

            // Comments
            if is_python && b == b'#' {
                break;
            }
            if !is_python && b == b'/' && b2 == b'/' {
                break;
            }
            if !is_python && b == b'/' && b2 == b'*' {
                in_block_comment = true;
                block_comment_start = (line_no, utf16_col(line, i));
                i += 2;
                continue;
            }

            // Rust raw strings: r"...", r#"..."#, br#"..."#
            if lang == Lang::Rust {
                let prev_is_ident = i > 0 && (bytes[i - 1].is_ascii_alphanumeric() || bytes[i - 1] == b'_');
                let raw_start = if !prev_is_ident && b == b'r' {
                    Some(i + 1)
                } else if !prev_is_ident && b == b'b' && b2 == b'r' {
                    Some(i + 2)
                } else {
                    None
                };
                if let Some(mut j) = raw_start {
                    let mut hashes = 0usize;
                    while j < len && bytes[j] == b'#' {
                        hashes += 1;
                        j += 1;
                    }
                    if j < len && bytes[j] == b'"' {
                        in_rust_raw = Some(hashes);
                        rust_raw_start = (line_no, utf16_col(line, i));
                        i = j + 1;
                        continue;
                    }
                }
            }

            // Dart / Python raw string prefix: r'...', r"...", r'''...''', r"""..."""
            if supports_raw_r_prefix && (b == b'r' || b == b'R') {
                let prev_is_ident = i > 0 && (bytes[i - 1].is_ascii_alphanumeric() || bytes[i - 1] == b'_');
                if !prev_is_ident || (is_python && i > 0 && matches!(bytes[i - 1], b'f' | b'F' | b'b' | b'B')) {
                    if b2 == b'\'' || b2 == b'"' {
                        let q = b2;
                        let is_triple = i + 3 < len && bytes[i + 2] == q && bytes[i + 3] == q;
                        if is_triple && ((q == b'\'' && supports_triple_single) || (q == b'"' && supports_triple_double)) {
                            if q == b'\'' {
                                in_triple_single = true;
                            } else {
                                in_triple_double = true;
                            }
                            triple_raw = true;
                            triple_start = (line_no, utf16_col(line, i));
                            i += 4;
                            continue;
                        }
                        if q == b'\'' {
                            in_single = true;
                        } else {
                            in_double = true;
                        }
                        single_line_raw = true;
                        string_start_col = utf16_col(line, i + 1);
                        i += 2;
                        continue;
                    }
                }
            }

            // JS/TS regex literal (e.g. /['"}]/g)
            if supports_js_regex && b == b'/' && looks_like_js_regex_start(bytes, i) {
                let mut j = i + 1;
                let mut in_char_class = false;
                let mut found_end = false;
                while j < len {
                    let rc = bytes[j];
                    if rc == b'\\' {
                        j += 2;
                        continue;
                    }
                    if rc == b'[' {
                        in_char_class = true;
                    } else if rc == b']' {
                        in_char_class = false;
                    } else if rc == b'/' && !in_char_class {
                        found_end = true;
                        j += 1;
                        while j < len && bytes[j].is_ascii_alphabetic() {
                            j += 1;
                        }
                        break;
                    }
                    j += 1;
                }
                if found_end {
                    i = j;
                    continue;
                }
            }

            // Triple-quoted strings
            if supports_triple_single && b == b'\'' && b2 == b'\'' && b3 == b'\'' {
                in_triple_single = true;
                triple_raw = false;
                triple_start = (line_no, utf16_col(line, i));
                i += 3;
                continue;
            }
            if supports_triple_double && b == b'"' && b2 == b'"' && b3 == b'"' {
                in_triple_double = true;
                triple_raw = false;
                triple_start = (line_no, utf16_col(line, i));
                i += 3;
                continue;
            }

            // JS/TS template literals & Go raw strings
            if supports_backtick && b == b'`' {
                in_backtick = true;
                backtick_start = (line_no, utf16_col(line, i));
                i += 1;
                continue;
            }

            // Single-quoted strings / char literals
            if b == b'\'' {
                if lang == Lang::Rust {
                    let is_char_lit = (i + 2 < len && bytes[i + 2] == b'\'')
                        || (i + 3 < len && bytes[i + 1] == b'\\' && bytes[i + 3] == b'\'')
                        || (i + 5 < len && bytes[i + 1] == b'\\' && bytes[i + 2] == b'x' && bytes[i + 5] == b'\'');
                    if !is_char_lit {
                        // Lifetime annotation like `'a` or `'static`
                        i += 1;
                        continue;
                    }
                } else if lang == Lang::Cpp {
                    // C++14 digit separator like `1'000'000`
                    if i > 0 && bytes[i - 1].is_ascii_hexdigit() && b2.is_ascii_hexdigit() {
                        i += 1;
                        continue;
                    }
                }
                in_single = true;
                single_line_raw = false;
                string_start_col = utf16_col(line, i);
                i += 1;
                continue;
            }

            if b == b'"' {
                in_double = true;
                single_line_raw = false;
                string_start_col = utf16_col(line, i);
                i += 1;
                continue;
            }

            match b as char {
                '(' | '{' | '[' => stack.push((b as char, line_no, utf16_col(line, i))),
                ')' | '}' | ']' => {
                    let expected = match b as char {
                        ')' => '(',
                        '}' => '{',
                        ']' => '[',
                        _ => unreachable!(),
                    };
                    match stack.last() {
                        Some(&(open, _, _)) if open == expected => {
                            stack.pop();
                        }
                        Some(&(open, open_line, _)) => {
                            diagnostics.push(NativeDiagnostic {
                                line: line_no,
                                column: utf16_col(line, i),
                                severity: "error",
                                message: format!(
                                    "Mismatched closing '{}': expected match for '{}' opened at line {}",
                                    b as char, open, open_line
                                ),
                            });
                            if diagnostics.len() >= MAX_DIAGNOSTICS {
                                break;
                            }
                        }
                        None => {
                            diagnostics.push(NativeDiagnostic {
                                line: line_no,
                                column: utf16_col(line, i),
                                severity: "error",
                                message: format!("Unmatched closing '{}'", b as char),
                            });
                            if diagnostics.len() >= MAX_DIAGNOSTICS {
                                break;
                            }
                        }
                    }
                }
                _ => {}
            }
            i += 1;
        }

        if in_single || in_double {
            diagnostics.push(NativeDiagnostic {
                line: line_no,
                column: string_start_col,
                severity: "error",
                message: "Unterminated string literal".into(),
            });
        }
        if diagnostics.len() >= MAX_DIAGNOSTICS {
            break;
        }
    }

    if in_block_comment {
        diagnostics.push(NativeDiagnostic {
            line: block_comment_start.0,
            column: block_comment_start.1,
            severity: "error",
            message: "Unterminated multi-line block comment (/* ...)".into(),
        });
    }
    if in_rust_raw.is_some() {
        diagnostics.push(NativeDiagnostic {
            line: rust_raw_start.0,
            column: rust_raw_start.1,
            severity: "error",
            message: "Unterminated Rust raw string literal".into(),
        });
    }
    if in_triple_single || in_triple_double {
        diagnostics.push(NativeDiagnostic {
            line: triple_start.0,
            column: triple_start.1,
            severity: "error",
            message: "Unterminated multi-line triple-quoted string".into(),
        });
    }
    if in_backtick {
        diagnostics.push(NativeDiagnostic {
            line: backtick_start.0,
            column: backtick_start.1,
            severity: "error",
            message: "Unterminated template/raw string literal (`...`)".into(),
        });
    }
    for (open, ln, col) in stack.into_iter().take(MAX_UNCLOSED) {
        diagnostics.push(NativeDiagnostic {
            line: ln,
            column: col,
            severity: "error",
            message: format!("Unclosed '{open}'"),
        });
    }

    if diagnostics.len() < MAX_DIAGNOSTICS {
        run_fast_structural_checks(file_path, &lines, lang, &mut diagnostics, MAX_DIAGNOSTICS);
    }

    DiagnosticsResponse {
        ok: true,
        diagnostics,
    }
}

/// Fast (<1 ms) extra checks that do not require spawning a full compiler/LSP:
/// - Missing relative `import`/`export`/`part` files on disk (Dart)
/// - Duplicate exact import lines (Dart, JS/TS, Python)
/// - Empty control conditions `if ()`, `while ()`, `switch ()`
/// - Dangling member access `foo.` at end of line (Dart/JS/TS/Kotlin/Java)
fn run_fast_structural_checks(
    file_path: &str,
    lines: &[&str],
    lang: Lang,
    diagnostics: &mut Vec<NativeDiagnostic>,
    max_diagnostics: usize,
) {
    let cleaned = strip_comments_and_strings(lines, lang);
    let check_c_conds = matches!(
        lang,
        Lang::Dart | Lang::Kotlin | Lang::Java | Lang::TypeScript | Lang::JavaScript | Lang::Cpp | Lang::Swift
    );
    let check_dangling_dot = matches!(
        lang,
        Lang::Dart | Lang::Kotlin | Lang::Java | Lang::TypeScript | Lang::JavaScript
    );
    let file_parent = {
        let p = Path::new(file_path);
        if p.is_file() {
            p.parent().map(|d| d.to_path_buf())
        } else {
            None
        }
    };
    let mut seen_imports: std::collections::HashSet<String> = std::collections::HashSet::new();

    for (idx, line) in lines.iter().enumerate() {
        if diagnostics.len() >= max_diagnostics {
            break;
        }
        let line_no = idx + 1;
        let raw_trimmed = line.trim();
        let clean_trimmed = cleaned[idx].trim();

        // 1. Duplicate exact imports (Dart, TS/JS, Python)
        if matches!(lang, Lang::Dart | Lang::TypeScript | Lang::JavaScript | Lang::Python) {
            let is_import_line = match lang {
                Lang::Dart => raw_trimmed.starts_with("import ") && raw_trimmed.ends_with(';'),
                Lang::TypeScript | Lang::JavaScript => {
                    raw_trimmed.starts_with("import ") && raw_trimmed.contains(" from ")
                }
                Lang::Python => {
                    raw_trimmed.starts_with("import ") || raw_trimmed.starts_with("from ")
                }
                _ => false,
            };
            if is_import_line {
                let normalized = raw_trimmed.split_whitespace().collect::<Vec<_>>().join(" ");
                if !seen_imports.insert(normalized.clone()) {
                    diagnostics.push(NativeDiagnostic {
                        line: line_no,
                        column: 1,
                        severity: "warning",
                        message: format!("Duplicate import: {normalized}"),
                    });
                    if diagnostics.len() >= max_diagnostics {
                        break;
                    }
                }
            }
        }

        // 2. Missing relative Dart import/export/part target on disk
        if lang == Lang::Dart {
            if let Some(parent) = &file_parent {
                for kw in ["import ", "export ", "part "] {
                    if let Some(rest) = raw_trimmed.strip_prefix(kw) {
                        let rest = rest.trim_start();
                        let quote = rest.as_bytes().first().copied();
                        if matches!(quote, Some(b'\'' | b'"')) {
                            let q = quote.unwrap() as char;
                            if let Some(end_q) = rest[1..].find(q) {
                                let uri = &rest[1..1 + end_q];
                                if !uri.is_empty()
                                    && !uri.starts_with("dart:")
                                    && !uri.starts_with("package:")
                                    && !uri.starts_with("http://")
                                    && !uri.starts_with("https://")
                                    && !uri.contains('$')
                                {
                                    let target = parent.join(uri);
                                    if !target.exists() {
                                        let col = line.find(uri).map(|b| utf16_col(line, b)).unwrap_or(1);
                                        diagnostics.push(NativeDiagnostic {
                                            line: line_no,
                                            column: col,
                                            severity: "error",
                                            message: format!("Missing file in {kw}directive: '{uri}'"),
                                        });
                                    }
                                }
                            }
                        }
                        break;
                    }
                }
            }
        }

        // 3. Empty control conditions: if () / while () / switch ()
        if check_c_conds && !clean_trimmed.is_empty() {
            for kw in ["if", "while", "switch"] {
                if let Some(after) = clean_trimmed.strip_prefix(kw) {
                    let after_ws = after.trim_start();
                    if let Some(inner) = after_ws.strip_prefix('(') {
                        if inner.trim_start().starts_with(')') {
                            let col = line.find(kw).map(|b| utf16_col(line, b)).unwrap_or(1);
                            diagnostics.push(NativeDiagnostic {
                                line: line_no,
                                column: col,
                                severity: "error",
                                message: format!("Empty condition in '{kw} ()'"),
                            });
                            break;
                        }
                    }
                }
            }
        }

        // 4. Obvious dangling member access line: `foo.` (excluding `..` cascade and `...` spread)
        if check_dangling_dot
            && clean_trimmed.ends_with('.')
            && !clean_trimmed.ends_with("..")
            && clean_trimmed.len() >= 2
        {
            let stem = &clean_trimmed[..clean_trimmed.len() - 1];
            if stem.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_') {
                let col = line.find(clean_trimmed).map(|b| utf16_col(line, b)).unwrap_or(1);
                diagnostics.push(NativeDiagnostic {
                    line: line_no,
                    column: col,
                    severity: "error",
                    message: "Expected identifier after '.'".into(),
                });
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::run_diagnostics;

    #[test]
    fn python_checks_brackets_comments_and_strings() {
        let ok_code = "# comment with ( [ {\ndef f(x):\n    s = r'path\\'\n    t = \"\"\"\n    unbalanced ( here\n    \"\"\"\n    return [x]\n";
        assert!(run_diagnostics("app.py", ok_code).diagnostics.is_empty());

        let bad_code = "def f(x):\n    return (x]\n";
        let res = run_diagnostics("app.py", bad_code);
        assert!(!res.diagnostics.is_empty());
        assert_eq!(res.diagnostics[0].line, 2);
        assert!(res.diagnostics[0].message.contains("Mismatched closing ']'"));
    }

    #[test]
    fn yaml_flags_tab_indentation() {
        let bad_yaml = "name: test\n\tversion: 1\n";
        let res = run_diagnostics("pubspec.yaml", bad_yaml);
        assert_eq!(res.diagnostics.len(), 1);
        assert_eq!(res.diagnostics[0].line, 2);
        assert_eq!(res.diagnostics[0].column, 1);

        let good_yaml = "name: test\n  # \tcomment\n  version: 1\n";
        assert!(run_diagnostics("pubspec.yaml", good_yaml).diagnostics.is_empty());
    }

    #[test]
    fn js_template_and_regex_literals_do_not_false_trigger() {
        let code = "const re = /['\"}]/g;\nconst msg = `\nhello { world\n`;\n";
        assert!(run_diagnostics("app.ts", code).diagnostics.is_empty());

        let unclosed = "const s = \"hello;\n";
        let res = run_diagnostics("app.ts", unclosed);
        assert_eq!(res.diagnostics.len(), 1);
        assert_eq!(res.diagnostics[0].message, "Unterminated string literal");
    }

    #[test]
    fn rust_raw_strings_and_lifetimes_work() {
        let code = "fn foo<'a>(s: &'a str) -> &'a str {\n    let raw = r#\"no \"escape\" { [ here\"#;\n    let _ = raw;\n    s\n}\n";
        assert!(run_diagnostics("lib.rs", code).diagnostics.is_empty());

        let bad = "let raw = r#\"unclosed\";\n";
        let res = run_diagnostics("lib.rs", bad);
        assert_eq!(res.diagnostics.len(), 1);
    }

    #[test]
    fn dart_raw_string_and_utf16_column() {
        let ok = "final s = r'C:\\path\\to\\file';\n";
        assert!(run_diagnostics("main.dart", ok).diagnostics.is_empty());

        let cyrillic = "final привет = (\n";
        let res = run_diagnostics("main.dart", cyrillic);
        assert_eq!(res.diagnostics.len(), 1);
        assert_eq!(res.diagnostics[0].column, 16);
    }

    #[test]
    fn extra_fast_checks_catch_duplicates_empty_cond_and_dangling_dot() {
        let code = "import 'dart:io';\nimport 'dart:io';\nvoid f() {\n  if () {}\n  foo.\n  bar..\n}\n";
        let res = run_diagnostics("test.dart", code);
        assert_eq!(res.diagnostics.len(), 3);
        assert_eq!(res.diagnostics[0].severity, "warning");
        assert!(res.diagnostics[0].message.contains("Duplicate import"));
        assert!(res.diagnostics[1].message.contains("Empty condition"));
        assert!(res.diagnostics[2].message.contains("Expected identifier"));
    }

    #[test]
    fn dart_missing_relative_import_detected_on_disk() {
        let dir = std::env::temp_dir().join("qc_diag_import_test");
        let _ = std::fs::create_dir_all(&dir);
        let file = dir.join("main.dart");
        let src = "import 'does_not_exist.dart';\n";
        std::fs::write(&file, src).unwrap();
        let res = run_diagnostics(file.to_str().unwrap(), src);
        let _ = std::fs::remove_dir_all(&dir);
        assert_eq!(res.diagnostics.len(), 1);
        assert!(res.diagnostics[0].message.contains("does_not_exist.dart"));
    }

    #[test]
    fn find_unreachable_dart_files_respects_imports_and_finds_dead() {
        let dir = std::env::temp_dir().join("qc_reachability_test");
        let _ = std::fs::remove_dir_all(&dir);
        let lib = dir.join("lib");
        std::fs::create_dir_all(&lib).unwrap();
        std::fs::write(dir.join("pubspec.yaml"), "name: demo_pkg\n").unwrap();
        std::fs::write(lib.join("main.dart"), "import 'package:demo_pkg/live.dart';\n").unwrap();
        std::fs::write(lib.join("live.dart"), "void live() {}\n").unwrap();
        std::fs::write(lib.join("dead.dart"), "void dead() {}\n").unwrap();
        let dead = super::find_unreachable_dart_files(dir.to_str().unwrap());
        let _ = std::fs::remove_dir_all(&dir);
        assert_eq!(dead, vec!["lib/dead.dart".to_string()]);
    }

    #[test]
    fn summarize_flutter_analyze_groups_errors_and_detects_riverpod_mismatch() {
        let raw = "\
  error • Undefined name 'state'. • lib/a.dart:10:5 • undefined_identifier\n\
  error • The function 'StateNotifierProvider' isn't defined. • lib/a.dart:20:5 • undefined_function\n\
  warning • Unused import. • lib/b.dart:1:8 • unused_import\n\
   info • Prefer const. • lib/c.dart:5:5 • prefer_const_constructors\n";
        let summary = super::summarize_flutter_analyze(raw);
        assert!(summary.contains("errors: 2"));
        assert!(summary.contains("warnings: 1"));
        assert!(summary.contains("infos: 1"));
        assert!(summary.contains("Riverpod 2/3 mismatch"));
        assert!(summary.contains("lib/a.dart"));
    }
}

/// Computes Dart files under `<workspace>/lib` that are unreachable from `lib/main.dart`,
/// following relative imports, `package:<pkg_name>/` imports, `export`, and `part` directives.
pub fn find_unreachable_dart_files(workspace: &str) -> Vec<String> {
    use std::collections::{HashMap, HashSet, VecDeque};

    let root = Path::new(workspace);
    let lib_dir = root.join("lib");
    let main_file = lib_dir.join("main.dart");
    if !lib_dir.is_dir() || !main_file.is_file() {
        return Vec::new();
    }

    // Read package name from pubspec.yaml if present.
    let pkg_name = fs::read_to_string(root.join("pubspec.yaml"))
        .ok()
        .and_then(|txt| {
            txt.lines().find_map(|line| {
                line.strip_prefix("name:")
                    .map(|v| v.trim().trim_matches('"').trim_matches('\'').to_string())
            })
        });
    let pkg_prefix = pkg_name.map(|n| format!("package:{n}/"));

    let mut files: HashMap<String, String> = HashMap::new();
    for entry in WalkBuilder::new(&lib_dir).hidden(false).build().flatten() {
        let p = entry.path();
        if p.is_file() && p.extension().and_then(|e| e.to_str()) == Some("dart") {
            if let Ok(rel) = p.strip_prefix(root) {
                let rel_str = rel.to_string_lossy().replace('\\', "/");
                if let Ok(src) = fs::read_to_string(p) {
                    files.insert(rel_str, src);
                }
            }
        }
    }

    let resolve_uri = |src_rel: &str, uri: &str| -> Option<String> {
        if let Some(prefix) = &pkg_prefix {
            if let Some(rest) = uri.strip_prefix(prefix.as_str()) {
                let cand = format!("lib/{rest}");
                return files.contains_key(&cand).then_some(cand);
            }
        }
        if uri.starts_with("dart:") || uri.starts_with("package:") {
            return None;
        }
        let src_dir = Path::new(src_rel).parent()?;
        let mut parts: Vec<&str> = Vec::new();
        let joined = src_dir.join(uri);
        for comp in joined.components() {
            match comp {
                std::path::Component::CurDir => {}
                std::path::Component::ParentDir => {
                    parts.pop();
                }
                std::path::Component::Normal(s) => {
                    if let Some(st) = s.to_str() {
                        parts.push(st);
                    }
                }
                _ => {}
            }
        }
        let cand = parts.join("/");
        files.contains_key(&cand).then_some(cand)
    };

    let mut visited: HashSet<String> = HashSet::new();
    let mut queue: VecDeque<String> = VecDeque::new();
    visited.insert("lib/main.dart".to_string());
    queue.push_back("lib/main.dart".to_string());

    while let Some(cur) = queue.pop_front() {
        let Some(src) = files.get(&cur) else {
            continue;
        };
        for line in src.lines() {
            let trimmed = line.trim();
            if !(trimmed.starts_with("import ")
                || trimmed.starts_with("export ")
                || trimmed.starts_with("part ")
                || trimmed.contains("dart.library."))
            {
                continue;
            }
            let bytes = trimmed.as_bytes();
            let mut i = 0usize;
            while i < bytes.len() {
                if matches!(bytes[i], b'\'' | b'"') {
                    let q = bytes[i];
                    if let Some(end_off) = bytes[i + 1..].iter().position(|b| *b == q) {
                        let uri = &trimmed[i + 1..i + 1 + end_off];
                        if uri.ends_with(".dart") {
                            if let Some(target) = resolve_uri(&cur, uri) {
                                if visited.insert(target.clone()) {
                                    queue.push_back(target);
                                }
                            }
                        }
                        i += 1 + end_off + 1;
                        continue;
                    }
                }
                i += 1;
            }
        }
    }

    let mut dead: Vec<String> = files
        .into_keys()
        .filter(|k| !visited.contains(k))
        .collect();
    dead.sort();
    dead
}

/// Condenses raw `flutter analyze` / `dart analyze` output into a compact,
/// agent-friendly summary grouped by error code and file (saving context tokens).
pub fn summarize_flutter_analyze(raw_output: &str) -> String {
    let mut errors = 0usize;
    let mut warnings = 0usize;
    let mut infos = 0usize;
    let mut by_code: HashMap<String, usize> = HashMap::new();
    let mut by_file: HashMap<String, usize> = HashMap::new();
    let mut riverpod_hint = false;

    for line in raw_output.lines() {
        let trimmed = line.trim_start();
        let is_err = trimmed.starts_with("error •");
        let is_warn = trimmed.starts_with("warning •");
        let is_info = trimmed.starts_with("info •");
        if !(is_err || is_warn || is_info) {
            continue;
        }
        if is_err {
            errors += 1;
            if trimmed.contains("StateNotifierProvider")
                || trimmed.contains("ChangeNotifierProvider")
                || trimmed.contains("flutter_riverpod/legacy.dart")
            {
                riverpod_hint = true;
            }
        } else if is_warn {
            warnings += 1;
        } else {
            infos += 1;
        }
        let parts: Vec<&str> = trimmed.split(" • ").collect();
        if is_err && parts.len() >= 4 {
            let loc = parts[2].split(':').next().unwrap_or(parts[2]).to_string();
            let code = parts[3].trim().to_string();
            *by_file.entry(loc).or_insert(0) += 1;
            *by_code.entry(code).or_insert(0) += 1;
        }
    }

    let mut out = format!("Analyze summary: errors: {errors}, warnings: {warnings}, infos: {infos}\n");
    if riverpod_hint {
        out.push_str(
            "Hint: Riverpod 2/3 mismatch detected (keep flutter_riverpod: ^2.6.1 or migrate deliberately).\n",
        );
    }
    if !by_code.is_empty() {
        let mut codes: Vec<(String, usize)> = by_code.into_iter().collect();
        codes.sort_by(|a, b| b.1.cmp(&a.1));
        out.push_str("Top error codes:\n");
        for (code, cnt) in codes.into_iter().take(8) {
            out.push_str(&format!("  {cnt}x {code}\n"));
        }
    }
    if !by_file.is_empty() {
        let mut files: Vec<(String, usize)> = by_file.into_iter().collect();
        files.sort_by(|a, b| b.1.cmp(&a.1));
        out.push_str("Top files:\n");
        for (f, cnt) in files.into_iter().take(8) {
            out.push_str(&format!("  {cnt}x {f}\n"));
        }
    }
    out
}

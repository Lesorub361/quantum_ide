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

/// Fast native lexical & structural diagnostics (balanced brackets, unclosed
/// strings/block comments, JSON parse verification).
pub fn run_diagnostics(file_path: &str, content: &str) -> DiagnosticsResponse {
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

    if !matches!(
        lang,
        Lang::Dart
            | Lang::Kotlin
            | Lang::Java
            | Lang::TypeScript
            | Lang::JavaScript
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

    let lines: Vec<&str> = content.lines().collect();
    let mut stack: Vec<(char, usize, usize)> = Vec::new();
    let mut in_block_comment = false;
    let mut block_comment_start = (1usize, 1usize);
    let mut in_triple_single = false;
    let mut in_triple_double = false;
    let mut triple_start = (1usize, 1usize);

    for (line_idx, line) in lines.iter().enumerate() {
        let line_no = line_idx + 1;
        let bytes = line.as_bytes();
        let len = bytes.len();
        let mut i = 0usize;
        let mut in_single = false;
        let mut in_double = false;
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

            if b == b'/' && b2 == b'/' {
                break;
            }
            if b == b'/' && b2 == b'*' {
                in_block_comment = true;
                block_comment_start = (line_no, i + 1);
                i += 2;
                continue;
            }
            if b == b'\'' && b2 == b'\'' && b3 == b'\'' {
                in_triple_single = true;
                triple_start = (line_no, i + 1);
                i += 3;
                continue;
            }
            if b == b'"' && b2 == b'"' && b3 == b'"' {
                in_triple_double = true;
                triple_start = (line_no, i + 1);
                i += 3;
                continue;
            }
            if b == b'\'' && lang != Lang::Rust {
                in_single = true;
                string_start_col = i + 1;
                i += 1;
                continue;
            }
            if b == b'"' {
                in_double = true;
                string_start_col = i + 1;
                i += 1;
                continue;
            }

            match b as char {
                '(' | '{' | '[' => stack.push((b as char, line_no, i + 1)),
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
                                column: i + 1,
                                severity: "error",
                                message: format!(
                                    "Mismatched closing '{}': expected match for '{}' opened at line {}",
                                    b as char, open, open_line
                                ),
                            });
                            if diagnostics.len() >= 50 {
                                break;
                            }
                        }
                        None => {
                            diagnostics.push(NativeDiagnostic {
                                line: line_no,
                                column: i + 1,
                                severity: "error",
                                message: format!("Unmatched closing '{}'", b as char),
                            });
                            if diagnostics.len() >= 50 {
                                break;
                            }
                        }
                    }
                }
                _ => {}
            }
            i += 1;
        }

        if (in_single || in_double) && !matches!(lang, Lang::Rust | Lang::Go | Lang::TypeScript | Lang::JavaScript) {
            diagnostics.push(NativeDiagnostic {
                line: line_no,
                column: string_start_col,
                severity: "error",
                message: "Unterminated string literal".into(),
            });
        }
        if diagnostics.len() >= 50 {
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
    if in_triple_single || in_triple_double {
        diagnostics.push(NativeDiagnostic {
            line: triple_start.0,
            column: triple_start.1,
            severity: "error",
            message: "Unterminated multi-line triple-quoted string".into(),
        });
    }
    for (open, ln, col) in stack.into_iter().take(10) {
        diagnostics.push(NativeDiagnostic {
            line: ln,
            column: col,
            severity: "error",
            message: format!("Unclosed '{open}'"),
        });
    }

    DiagnosticsResponse {
        ok: true,
        diagnostics,
    }
}

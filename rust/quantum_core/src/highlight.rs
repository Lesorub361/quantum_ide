//! Ultra-fast single-pass zero-regex syntax tokenizer for QuantumIDE's code editor.
//!
//! Produces packed `u32` triplets `[utf16_start, utf16_end, token_kind]` with exact
//! UTF-16 code-unit offsets so Dart `String.substring(start, end)` works directly on
//! Cyrillic, emoji, and multibyte Unicode without JSON serialization overhead.

pub const TOK_COMMENT: u32 = 1;
pub const TOK_STRING: u32 = 2;
pub const TOK_NUMBER: u32 = 3;
pub const TOK_KEYWORD: u32 = 4;
pub const TOK_TYPE: u32 = 5;
pub const TOK_FUNCTION: u32 = 6;
pub const TOK_META: u32 = 7;
pub const TOK_LITERAL: u32 = 8;
pub const TOK_BUILTIN: u32 = 9;
pub const TOK_ATTR: u32 = 10;

#[derive(Clone, Copy, PartialEq, Eq)]
enum Lang {
    Dart,
    Rust,
    Kotlin,
    Java,
    JsTs,
    Python,
    CCpp,
    Go,
    Json,
    Yaml,
    Shell,
    Sql,
    Css,
    HtmlXml,
    Markdown,
    Php,
    Ruby,
    Swift,
    CSharp,
    Toml,
    Dockerfile,
    Ini,
    Groovy,
    GraphQl,
}

fn parse_lang(raw: &str) -> Option<Lang> {
    match raw.trim().to_ascii_lowercase().as_str() {
        "dart" => Some(Lang::Dart),
        "rust" | "rs" => Some(Lang::Rust),
        "kotlin" | "kt" | "kts" => Some(Lang::Kotlin),
        "java" => Some(Lang::Java),
        "javascript" | "js" | "jsx" | "typescript" | "ts" | "tsx" | "mjs" | "cjs" => {
            Some(Lang::JsTs)
        }
        "python" | "py" | "pyw" => Some(Lang::Python),
        "c" | "cpp" | "c++" | "cc" | "cxx" | "h" | "hpp" | "hh" => Some(Lang::CCpp),
        "go" | "golang" => Some(Lang::Go),
        "json" | "jsonc" | "arb" => Some(Lang::Json),
        "yaml" | "yml" => Some(Lang::Yaml),
        "sh" | "bash" | "zsh" | "shell" | "fish" => Some(Lang::Shell),
        "sql" | "sqlite" | "pgsql" => Some(Lang::Sql),
        "css" | "scss" | "sass" | "less" => Some(Lang::Css),
        "html" | "htm" | "xml" | "svg" | "xhtml" | "plist" | "xaml" | "vue" | "svelte" => {
            Some(Lang::HtmlXml)
        }
        "md" | "markdown" | "mdx" => Some(Lang::Markdown),
        "php" => Some(Lang::Php),
        "ruby" | "rb" => Some(Lang::Ruby),
        "swift" => Some(Lang::Swift),
        "cs" | "csharp" | "c#" => Some(Lang::CSharp),
        "toml" => Some(Lang::Toml),
        "dockerfile" | "docker" => Some(Lang::Dockerfile),
        "ini" | "env" | "properties" | "cfg" | "conf" | "dotenv" => Some(Lang::Ini),
        "groovy" | "gradle" => Some(Lang::Groovy),
        "graphql" | "gql" => Some(Lang::GraphQl),
        _ => None,
    }
}

fn is_ident_start(c: char) -> bool {
    c.is_ascii_alphabetic() || c == '_' || c == '$'
}

fn is_ident_cont(c: char) -> bool {
    c.is_ascii_alphanumeric() || c == '_' || c == '$'
}

fn is_keyword(lang: Lang, w: &str) -> bool {
    match lang {
        Lang::Dart => matches!(
            w,
            "abstract" | "as" | "assert" | "async" | "await" | "base" | "break" | "case"
                | "catch" | "class" | "const" | "continue" | "covariant" | "default"
                | "deferred" | "do" | "dynamic" | "else" | "enum" | "export" | "extends"
                | "extension" | "external" | "factory" | "final" | "finally" | "for"
                | "Function" | "get" | "hide" | "if" | "implements" | "import" | "in"
                | "interface" | "is" | "late" | "library" | "mixin" | "new" | "on"
                | "operator" | "part" | "required" | "rethrow" | "return" | "sealed"
                | "set" | "show" | "static" | "super" | "switch" | "sync" | "this"
                | "throw" | "try" | "typedef" | "var" | "void" | "when" | "while"
                | "with" | "yield"
        ),
        Lang::Rust => matches!(
            w,
            "as" | "async" | "await" | "break" | "const" | "continue" | "crate" | "dyn"
                | "else" | "enum" | "extern" | "fn" | "for" | "if" | "impl" | "in"
                | "let" | "loop" | "match" | "mod" | "move" | "mut" | "pub" | "ref"
                | "return" | "self" | "Self" | "static" | "struct" | "super" | "trait"
                | "type" | "unsafe" | "use" | "where" | "while" | "macro_rules"
        ),
        Lang::Kotlin => matches!(
            w,
            "abstract" | "actual" | "annotation" | "as" | "break" | "by" | "catch" | "class"
                | "companion" | "const" | "constructor" | "continue" | "crossinline" | "data"
                | "do" | "else" | "enum" | "expect" | "external" | "final" | "finally" | "for"
                | "fun" | "get" | "if" | "import" | "in" | "infix" | "init" | "inline"
                | "inner" | "interface" | "internal" | "is" | "lateinit" | "noinline"
                | "object" | "open" | "operator" | "out" | "override" | "package" | "private"
                | "protected" | "public" | "reified" | "return" | "sealed" | "set" | "super"
                | "suspend" | "tailrec" | "this" | "throw" | "try" | "typealias" | "val"
                | "var" | "vararg" | "when" | "where" | "while"
        ),
        Lang::Java => matches!(
            w,
            "abstract" | "assert" | "boolean" | "break" | "byte" | "case" | "catch" | "char"
                | "class" | "const" | "continue" | "default" | "do" | "double" | "else"
                | "enum" | "extends" | "final" | "finally" | "float" | "for" | "if"
                | "implements" | "import" | "instanceof" | "int" | "interface" | "long"
                | "native" | "new" | "package" | "private" | "protected" | "public" | "record"
                | "return" | "sealed" | "short" | "static" | "strictfp" | "super" | "switch"
                | "synchronized" | "this" | "throw" | "throws" | "transient" | "try" | "var"
                | "void" | "volatile" | "while"
        ),
        Lang::JsTs => matches!(
            w,
            "as" | "async" | "await" | "break" | "case" | "catch" | "class" | "const"
                | "continue" | "debugger" | "declare" | "default" | "delete" | "do" | "else"
                | "enum" | "export" | "extends" | "finally" | "for" | "from" | "function"
                | "get" | "if" | "implements" | "import" | "in" | "instanceof" | "interface"
                | "keyof" | "let" | "module" | "namespace" | "new" | "of" | "override"
                | "private" | "protected" | "public" | "readonly" | "return" | "satisfies"
                | "set" | "static" | "super" | "switch" | "this" | "throw" | "try" | "type"
                | "typeof" | "var" | "void" | "while" | "with" | "yield"
        ),
        Lang::Python => matches!(
            w,
            "and" | "as" | "assert" | "async" | "await" | "break" | "case" | "class"
                | "continue" | "def" | "del" | "elif" | "else" | "except" | "finally" | "for"
                | "from" | "global" | "if" | "import" | "in" | "is" | "lambda" | "match"
                | "nonlocal" | "not" | "or" | "pass" | "raise" | "return" | "try" | "while"
                | "with" | "yield"
        ),
        Lang::CCpp => matches!(
            w,
            "alignas" | "alignof" | "auto" | "bool" | "break" | "case" | "catch" | "char"
                | "class" | "const" | "constexpr" | "const_cast" | "continue" | "default"
                | "delete" | "do" | "double" | "dynamic_cast" | "else" | "enum" | "explicit"
                | "extern" | "float" | "for" | "friend" | "goto" | "if" | "inline" | "int"
                | "long" | "mutable" | "namespace" | "new" | "noexcept" | "operator"
                | "override" | "private" | "protected" | "public" | "register"
                | "reinterpret_cast" | "return" | "short" | "signed" | "sizeof" | "static"
                | "static_cast" | "struct" | "switch" | "template" | "this" | "throw" | "try"
                | "typedef" | "typename" | "union" | "unsigned" | "using" | "virtual" | "void"
                | "volatile" | "while"
        ),
        Lang::Go => matches!(
            w,
            "break" | "case" | "chan" | "const" | "continue" | "default" | "defer" | "else"
                | "fallthrough" | "for" | "func" | "go" | "goto" | "if" | "import"
                | "interface" | "map" | "package" | "range" | "return" | "select" | "struct"
                | "switch" | "type" | "var"
        ),
        Lang::Shell => matches!(
            w,
            "if" | "then" | "else" | "elif" | "fi" | "for" | "in" | "do" | "done" | "while"
                | "until" | "case" | "esac" | "function" | "return" | "local" | "export"
                | "readonly" | "unset" | "shift" | "break" | "continue" | "exit" | "set"
        ),
        Lang::Sql => {
            let up = w.to_ascii_uppercase();
            matches!(
                up.as_str(),
                "SELECT" | "FROM" | "WHERE" | "INSERT" | "INTO" | "VALUES" | "UPDATE" | "SET"
                    | "DELETE" | "CREATE" | "TABLE" | "ALTER" | "DROP" | "INDEX" | "JOIN"
                    | "LEFT" | "RIGHT" | "INNER" | "OUTER" | "ON" | "AS" | "AND" | "OR" | "NOT"
                    | "IN" | "IS" | "ORDER" | "BY" | "GROUP" | "HAVING" | "LIMIT" | "OFFSET"
                    | "DISTINCT" | "UNION" | "PRIMARY" | "KEY" | "FOREIGN" | "REFERENCES"
                    | "DEFAULT" | "BEGIN" | "COMMIT" | "ROLLBACK" | "CASE" | "WHEN" | "THEN"
                    | "ELSE" | "END"
            )
        }
        Lang::Css => matches!(
            w,
            "important" | "from" | "to" | "and" | "not" | "only" | "screen" | "print"
        ),
        Lang::Php => matches!(
            w,
            "abstract" | "and" | "array" | "as" | "break" | "callable" | "case" | "catch"
                | "class" | "clone" | "const" | "continue" | "declare" | "default" | "do"
                | "echo" | "else" | "elseif" | "empty" | "enddeclare" | "endfor" | "endforeach"
                | "endif" | "endswitch" | "endwhile" | "enum" | "extends" | "final" | "finally"
                | "fn" | "for" | "foreach" | "function" | "global" | "goto" | "if"
                | "implements" | "include" | "include_once" | "instanceof" | "interface"
                | "isset" | "list" | "match" | "namespace" | "new" | "or" | "print" | "private"
                | "protected" | "public" | "readonly" | "require" | "require_once" | "return"
                | "static" | "switch" | "throw" | "trait" | "try" | "unset" | "use" | "var"
                | "while" | "xor" | "yield"
        ),
        Lang::Ruby => matches!(
            w,
            "alias" | "and" | "begin" | "break" | "case" | "class" | "def" | "defined?"
                | "do" | "else" | "elsif" | "end" | "ensure" | "for" | "if" | "in" | "module"
                | "next" | "not" | "or" | "redo" | "rescue" | "retry" | "return" | "self"
                | "super" | "then" | "undef" | "unless" | "until" | "when" | "while" | "yield"
                | "require" | "require_relative" | "include" | "extend" | "attr_reader"
                | "attr_writer" | "attr_accessor"
        ),
        Lang::Swift => matches!(
            w,
            "actor" | "any" | "as" | "associatedtype" | "async" | "await" | "break" | "case"
                | "catch" | "class" | "continue" | "default" | "defer" | "deinit" | "do"
                | "else" | "enum" | "extension" | "fallthrough" | "fileprivate" | "for"
                | "func" | "guard" | "if" | "import" | "in" | "indirect" | "infix" | "init"
                | "inout" | "internal" | "is" | "let" | "mutating" | "nonmutating" | "open"
                | "operator" | "override" | "private" | "protocol" | "public" | "repeat"
                | "required" | "rethrows" | "return" | "self" | "Self" | "some" | "static"
                | "struct" | "subscript" | "super" | "switch" | "throw" | "throws" | "try"
                | "typealias" | "var" | "weak" | "where" | "while"
        ),
        Lang::CSharp => matches!(
            w,
            "abstract" | "as" | "async" | "await" | "base" | "bool" | "break" | "byte" | "case"
                | "catch" | "char" | "checked" | "class" | "const" | "continue" | "decimal"
                | "default" | "delegate" | "do" | "double" | "else" | "enum" | "event"
                | "explicit" | "extern" | "finally" | "fixed" | "float" | "for" | "foreach"
                | "get" | "goto" | "if" | "implicit" | "in" | "init" | "int" | "interface"
                | "internal" | "is" | "lock" | "long" | "namespace" | "new" | "object"
                | "operator" | "out" | "override" | "params" | "partial" | "private"
                | "protected" | "public" | "readonly" | "record" | "ref" | "required"
                | "return" | "sbyte" | "sealed" | "set" | "short" | "sizeof" | "stackalloc"
                | "static" | "string" | "struct" | "switch" | "this" | "throw" | "try"
                | "typeof" | "uint" | "ulong" | "unchecked" | "unsafe" | "ushort" | "using"
                | "var" | "virtual" | "void" | "volatile" | "when" | "where" | "while" | "yield"
        ),
        Lang::Dockerfile => matches!(
            w.to_ascii_uppercase().as_str(),
            "FROM" | "RUN" | "CMD" | "LABEL" | "MAINTAINER" | "EXPOSE" | "ENV" | "ADD" | "COPY"
                | "ENTRYPOINT" | "VOLUME" | "USER" | "WORKDIR" | "ARG" | "ONBUILD"
                | "STOPSIGNAL" | "HEALTHCHECK" | "SHELL" | "AS"
        ),
        Lang::Groovy => matches!(
            w,
            "abstract" | "as" | "assert" | "boolean" | "break" | "byte" | "case" | "catch"
                | "char" | "class" | "const" | "continue" | "def" | "default" | "do" | "double"
                | "else" | "enum" | "extends" | "final" | "finally" | "float" | "for" | "if"
                | "implements" | "import" | "in" | "instanceof" | "int" | "interface" | "long"
                | "new" | "package" | "private" | "protected" | "public" | "return" | "short"
                | "static" | "super" | "switch" | "this" | "throw" | "throws" | "trait" | "try"
                | "var" | "void" | "while" | "plugins" | "dependencies" | "android"
                | "repositories" | "implementation" | "api" | "testImplementation"
        ),
        Lang::GraphQl => matches!(
            w,
            "query" | "mutation" | "subscription" | "fragment" | "on" | "type" | "interface"
                | "union" | "enum" | "input" | "extend" | "scalar" | "schema" | "directive"
                | "implements" | "repeatable"
        ),
        Lang::Json | Lang::Yaml | Lang::HtmlXml | Lang::Markdown | Lang::Toml | Lang::Ini => false,
    }
}

fn is_literal(lang: Lang, w: &str) -> bool {
    match lang {
        Lang::Python => matches!(w, "True" | "False" | "None"),
        Lang::Sql => matches!(w.to_ascii_uppercase().as_str(), "NULL" | "TRUE" | "FALSE"),
        _ => matches!(w, "true" | "false" | "null" | "nil" | "undefined" | "nullptr" | "NaN"),
    }
}

fn is_builtin_or_type(lang: Lang, w: &str) -> Option<u32> {
    match lang {
        Lang::Dart => match w {
            "int" | "double" | "num" | "bool" | "String" | "Object" | "Never" | "Future"
            | "Stream" | "List" | "Map" | "Set" | "Iterable" | "Widget" | "BuildContext"
            | "State" | "StatelessWidget" | "StatefulWidget" | "Duration" | "DateTime" => {
                Some(TOK_TYPE)
            }
            "print" | "debugPrint" => Some(TOK_BUILTIN),
            _ => None,
        },
        Lang::Rust => match w {
            "bool" | "char" | "str" | "u8" | "u16" | "u32" | "u64" | "u128" | "usize" | "i8"
            | "i16" | "i32" | "i64" | "i128" | "isize" | "f32" | "f64" | "String" | "Vec"
            | "Option" | "Result" | "Box" | "Arc" | "Rc" | "Mutex" | "HashMap" | "HashSet" => {
                Some(TOK_TYPE)
            }
            "Some" | "None" | "Ok" | "Err" | "println" | "eprintln" | "format" | "vec"
            | "panic" | "assert" | "assert_eq" => Some(TOK_BUILTIN),
            _ => None,
        },
        Lang::Kotlin => match w {
            "Int" | "Long" | "Short" | "Byte" | "Float" | "Double" | "Boolean" | "Char"
            | "String" | "Unit" | "Any" | "Nothing" | "List" | "MutableList" | "Map" | "Set" => {
                Some(TOK_TYPE)
            }
            "println" | "print" | "listOf" | "mapOf" | "setOf" | "arrayOf" => Some(TOK_BUILTIN),
            _ => None,
        },
        Lang::JsTs => match w {
            "number" | "string" | "boolean" | "any" | "unknown" | "never" | "object" | "symbol"
            | "bigint" | "Promise" | "Array" | "Record" | "Map" | "Set" => Some(TOK_TYPE),
            "console" | "window" | "document" | "Math" | "JSON" | "Object" | "Date"
            | "setTimeout" | "fetch" | "require" => Some(TOK_BUILTIN),
            _ => None,
        },
        Lang::Python => match w {
            "int" | "float" | "str" | "bool" | "list" | "dict" | "set" | "tuple" | "bytes"
            | "object" => Some(TOK_TYPE),
            "print" | "len" | "range" | "enumerate" | "zip" | "map" | "filter" | "open"
            | "isinstance" | "type" | "super" | "self" | "cls" => Some(TOK_BUILTIN),
            _ => None,
        },
        Lang::Go => match w {
            "bool" | "byte" | "complex64" | "complex128" | "error" | "float32" | "float64"
            | "int" | "int8" | "int16" | "int32" | "int64" | "rune" | "string" | "uint"
            | "uint8" | "uint16" | "uint32" | "uint64" | "uintptr" | "any" => Some(TOK_TYPE),
            "append" | "cap" | "close" | "copy" | "delete" | "len" | "make" | "new" | "panic"
            | "recover" => Some(TOK_BUILTIN),
            _ => None,
        },
        Lang::Shell => match w {
            "echo" | "printf" | "cd" | "pwd" | "ls" | "cp" | "mv" | "rm" | "mkdir" | "cat"
            | "grep" | "sed" | "awk" | "find" | "curl" | "git" | "chmod" | "chown" | "sudo" => {
                Some(TOK_BUILTIN)
            }
            _ => None,
        },
        _ => None,
    }
}

/// Tokenizes a single source line into packed `[utf16_start, utf16_end, kind]` triplets.
/// Returns `None` if the language is unsupported so the caller falls back cleanly.
pub fn highlight_line_packed(lang_id: &str, line: &str) -> Option<Vec<u32>> {
    let lang = parse_lang(lang_id)?;
    let mut out = Vec::with_capacity(48);
    if line.is_empty() {
        return Some(out);
    }

    // Build small indexed table of (byte_idx, utf16_idx, char) for single-pass O(N) scan.
    let chars: Vec<(usize, u32, char)> = {
        let mut v = Vec::with_capacity(line.len().min(512));
        let mut u16_pos: u32 = 0;
        for (bi, ch) in line.char_indices() {
            v.push((bi, u16_pos, ch));
            u16_pos += ch.len_utf16() as u32;
        }
        v
    };
    let n = chars.len();
    let total_u16 = chars
        .last()
        .map(|(_, u, c)| u + c.len_utf16() as u32)
        .unwrap_or(0);

    let push_tok = |out: &mut Vec<u32>, start_u16: u32, end_u16: u32, kind: u32| {
        if end_u16 > start_u16 {
            out.push(start_u16);
            out.push(end_u16);
            out.push(kind);
        }
    };

    let mut i = 0usize;

    // Fast specialized pass for Markdown lines
    if lang == Lang::Markdown {
        let trimmed_start = chars.iter().position(|(_, _, c)| !c.is_whitespace()).unwrap_or(n);
        if trimmed_start < n {
            let first = chars[trimmed_start].2;
            // Headings (# ...)
            if first == '#' {
                push_tok(&mut out, chars[trimmed_start].1, total_u16, TOK_KEYWORD);
                return Some(out);
            }
            // Code fence (```...)
            if first == '`'
                && trimmed_start + 2 < n
                && chars[trimmed_start + 1].2 == '`'
                && chars[trimmed_start + 2].2 == '`'
            {
                push_tok(&mut out, chars[trimmed_start].1, total_u16, TOK_META);
                return Some(out);
            }
            // Blockquote (> ...)
            if first == '>' {
                push_tok(&mut out, chars[trimmed_start].1, total_u16, TOK_COMMENT);
                return Some(out);
            }
        }
        // Inline backticks, bold **...**, links [...]
        while i < n {
            let (_, u16_s, ch) = chars[i];
            if ch == '`' {
                let mut j = i + 1;
                while j < n && chars[j].2 != '`' {
                    j += 1;
                }
                if j < n {
                    j += 1;
                }
                let end_u16 = if j < n { chars[j].1 } else { total_u16 };
                push_tok(&mut out, u16_s, end_u16, TOK_STRING);
                i = j;
                continue;
            }
            if ch == '*' && i + 1 < n && chars[i + 1].2 == '*' {
                let mut j = i + 2;
                while j + 1 < n && !(chars[j].2 == '*' && chars[j + 1].2 == '*') {
                    j += 1;
                }
                if j + 1 < n {
                    j += 2;
                    let end_u16 = if j < n { chars[j].1 } else { total_u16 };
                    push_tok(&mut out, u16_s, end_u16, TOK_KEYWORD);
                    i = j;
                    continue;
                }
            }
            if ch == '[' {
                let mut j = i + 1;
                while j < n && chars[j].2 != ']' {
                    j += 1;
                }
                if j < n {
                    j += 1;
                    let end_u16 = if j < n { chars[j].1 } else { total_u16 };
                    push_tok(&mut out, u16_s, end_u16, TOK_FUNCTION);
                    i = j;
                    continue;
                }
            }
            i += 1;
        }
        return Some(out);
    }

    // Fast specialized pass for HTML / XML / SVG / Vue / Svelte lines
    if lang == Lang::HtmlXml {
        while i < n {
            let (_, u16_s, ch) = chars[i];
            if ch == '<' {
                // HTML comment <!-- ... -->
                if i + 3 < n && chars[i + 1].2 == '!' && chars[i + 2].2 == '-' && chars[i + 3].2 == '-' {
                    let mut j = i + 4;
                    while j + 2 < n && !(chars[j].2 == '-' && chars[j + 1].2 == '-' && chars[j + 2].2 == '>') {
                        j += 1;
                    }
                    let end_i = if j + 2 < n { j + 3 } else { n };
                    let end_u16 = if end_i < n { chars[end_i].1 } else { total_u16 };
                    push_tok(&mut out, u16_s, end_u16, TOK_COMMENT);
                    i = end_i;
                    continue;
                }
                // Opening/closing tag name: <div, </div, <!DOCTYPE, <?xml
                let mut j = i + 1;
                if j < n && matches!(chars[j].2, '/' | '!' | '?') {
                    j += 1;
                }
                let tag_start_i = j;
                while j < n && (chars[j].2.is_ascii_alphanumeric() || matches!(chars[j].2, '-' | '_' | ':')) {
                    j += 1;
                }
                if j > tag_start_i {
                    let end_u16 = if j < n { chars[j].1 } else { total_u16 };
                    push_tok(&mut out, chars[tag_start_i].1, end_u16, TOK_KEYWORD);
                }
                // Scan attributes inside tag until '>'
                while j < n && chars[j].2 != '>' {
                    let (_, au, ac) = chars[j];
                    if ac == '"' || ac == '\'' {
                        let q = ac;
                        let mut k = j + 1;
                        while k < n && chars[k].2 != q {
                            k += 1;
                        }
                        if k < n {
                            k += 1;
                        }
                        let end_u16 = if k < n { chars[k].1 } else { total_u16 };
                        push_tok(&mut out, au, end_u16, TOK_STRING);
                        j = k;
                        continue;
                    }
                    if ac.is_ascii_alphabetic() || ac == '_' || ac == ':' || ac == '@' {
                        let mut k = j + 1;
                        while k < n && (chars[k].2.is_ascii_alphanumeric() || matches!(chars[k].2, '-' | '_' | ':' | '.')) {
                            k += 1;
                        }
                        let end_u16 = if k < n { chars[k].1 } else { total_u16 };
                        push_tok(&mut out, au, end_u16, TOK_ATTR);
                        j = k;
                        continue;
                    }
                    j += 1;
                }
                i = if j < n { j + 1 } else { n };
                continue;
            }
            i += 1;
        }
        return Some(out);
    }

    let hash_comment = matches!(
        lang,
        Lang::Python
            | Lang::Yaml
            | Lang::Shell
            | Lang::Ruby
            | Lang::Toml
            | Lang::Dockerfile
            | Lang::Ini
            | Lang::GraphQl
            | Lang::Php
    );
    let dash_comment = lang == Lang::Sql;
    let semi_comment = lang == Lang::Ini;
    let slash_comment = !matches!(
        lang,
        Lang::Python
            | Lang::Yaml
            | Lang::Shell
            | Lang::Sql
            | Lang::Ruby
            | Lang::Toml
            | Lang::Dockerfile
            | Lang::Ini
            | Lang::GraphQl
    );

    while i < n {
        let (bi, u16_start, ch) = chars[i];

        // Skip whitespace
        if ch.is_whitespace() {
            i += 1;
            continue;
        }

        // TOML / INI [section] header
        if matches!(lang, Lang::Toml | Lang::Ini) && ch == '[' {
            let mut j = i + 1;
            while j < n && chars[j].2 != ']' {
                j += 1;
            }
            if j < n {
                j += 1;
                if j < n && chars[j].2 == ']' {
                    j += 1;
                }
            }
            let end_u16 = if j < n { chars[j].1 } else { total_u16 };
            push_tok(&mut out, u16_start, end_u16, TOK_META);
            i = j;
            continue;
        }

        // INI ; comment
        if semi_comment && ch == ';' {
            push_tok(&mut out, u16_start, total_u16, TOK_COMMENT);
            break;
        }

        // Line comments: //
        if slash_comment && ch == '/' && i + 1 < n && chars[i + 1].2 == '/' {
            push_tok(&mut out, u16_start, total_u16, TOK_COMMENT);
            break;
        }

        // Block comments on same line: /* ... */
        if slash_comment && ch == '/' && i + 1 < n && chars[i + 1].2 == '*' {
            let mut j = i + 2;
            while j + 1 < n && !(chars[j].2 == '*' && chars[j + 1].2 == '/') {
                j += 1;
            }
            let end_u16 = if j + 1 < n {
                let end_i = j + 2;
                i = end_i;
                if end_i < n { chars[end_i].1 } else { total_u16 }
            } else {
                i = n;
                total_u16
            };
            push_tok(&mut out, u16_start, end_u16, TOK_COMMENT);
            continue;
        }

        // Hash comments (# ...) for Python/YAML/Shell
        if hash_comment && ch == '#' {
            push_tok(&mut out, u16_start, total_u16, TOK_COMMENT);
            break;
        }

        // SQL -- comment
        if dash_comment && ch == '-' && i + 1 < n && chars[i + 1].2 == '-' {
            push_tok(&mut out, u16_start, total_u16, TOK_COMMENT);
            break;
        }

        // Preprocessor / Rust attributes (#include, #[...])
        if (lang == Lang::CCpp || lang == Lang::Rust) && ch == '#' {
            if lang == Lang::CCpp {
                let mut j = i + 1;
                while j < n && is_ident_cont(chars[j].2) {
                    j += 1;
                }
                let end_u16 = if j < n { chars[j].1 } else { total_u16 };
                push_tok(&mut out, u16_start, end_u16, TOK_META);
                i = j;
                continue;
            } else if i + 1 < n && (chars[i + 1].2 == '[' || (chars[i + 1].2 == '!' && i + 2 < n && chars[i + 2].2 == '[')) {
                let mut j = i + 1;
                while j < n && chars[j].2 != ']' {
                    j += 1;
                }
                if j < n {
                    j += 1;
                }
                let end_u16 = if j < n { chars[j].1 } else { total_u16 };
                push_tok(&mut out, u16_start, end_u16, TOK_META);
                i = j;
                continue;
            }
        }

        // Annotations / decorators (@override, @dataclass, @media)
        if ch == '@'
            && matches!(
                lang,
                Lang::Dart | Lang::Kotlin | Lang::Java | Lang::Python | Lang::JsTs | Lang::Css
            )
            && i + 1 < n
            && is_ident_start(chars[i + 1].2)
        {
            let mut j = i + 2;
            while j < n && (is_ident_cont(chars[j].2) || chars[j].2 == '.') {
                j += 1;
            }
            let end_u16 = if j < n { chars[j].1 } else { total_u16 };
            push_tok(&mut out, u16_start, end_u16, TOK_META);
            i = j;
            continue;
        }

        // Strings: "...", '...', `...`
        let is_quote = ch == '"'
            || (ch == '\'' && lang != Lang::Rust)
            || (ch == '`' && matches!(lang, Lang::JsTs | Lang::Go | Lang::Shell));
        if is_quote {
            let quote = ch;
            let mut j = i + 1;
            while j < n {
                let c = chars[j].2;
                if c == '\\' && j + 1 < n {
                    j += 2;
                    continue;
                }
                if c == quote {
                    j += 1;
                    break;
                }
                j += 1;
            }
            let end_u16 = if j < n { chars[j].1 } else { total_u16 };

            // In JSON, a quoted string followed by ':' is an object key (TOK_ATTR)
            let mut tok_kind = TOK_STRING;
            if lang == Lang::Json {
                let mut k = j;
                while k < n && chars[k].2.is_whitespace() {
                    k += 1;
                }
                if k < n && chars[k].2 == ':' {
                    tok_kind = TOK_ATTR;
                }
            }
            push_tok(&mut out, u16_start, end_u16, tok_kind);
            i = j;
            continue;
        }

        // Rust char literal or lifetime ('a, '\n', 'x')
        if lang == Lang::Rust && ch == '\'' {
            if i + 2 < n && chars[i + 1].2 == '\\' {
                let mut j = i + 2;
                while j < n && chars[j].2 != '\'' {
                    j += 1;
                }
                if j < n {
                    j += 1;
                }
                let end_u16 = if j < n { chars[j].1 } else { total_u16 };
                push_tok(&mut out, u16_start, end_u16, TOK_STRING);
                i = j;
                continue;
            } else if i + 2 < n && chars[i + 2].2 == '\'' {
                let end_u16 = if i + 3 < n { chars[i + 3].1 } else { total_u16 };
                push_tok(&mut out, u16_start, end_u16, TOK_STRING);
                i += 3;
                continue;
            } else if i + 1 < n && is_ident_start(chars[i + 1].2) {
                let mut j = i + 2;
                while j < n && is_ident_cont(chars[j].2) {
                    j += 1;
                }
                let end_u16 = if j < n { chars[j].1 } else { total_u16 };
                push_tok(&mut out, u16_start, end_u16, TOK_META);
                i = j;
                continue;
            }
        }

        // Numbers (decimal, hex 0x..., binary 0b..., float)
        if ch.is_ascii_digit() {
            let mut j = i + 1;
            while j < n {
                let c = chars[j].2;
                if c.is_ascii_alphanumeric() || c == '_' || c == '.' {
                    j += 1;
                } else {
                    break;
                }
            }
            let end_u16 = if j < n { chars[j].1 } else { total_u16 };
            push_tok(&mut out, u16_start, end_u16, TOK_NUMBER);
            i = j;
            continue;
        }

        // Identifiers / Keywords / Types / Functions / YAML keys
        if is_ident_start(ch) {
            let mut j = i + 1;
            while j < n && (is_ident_cont(chars[j].2) || (lang == Lang::Yaml && chars[j].2 == '-'))
            {
                j += 1;
            }
            let byte_end = if j < n { chars[j].0 } else { line.len() };
            let end_u16 = if j < n { chars[j].1 } else { total_u16 };
            let word = &line[bi..byte_end];

            // YAML / TOML / INI key: identifier followed by ':' or '='
            if (lang == Lang::Yaml && j < n && chars[j].2 == ':')
                || (matches!(lang, Lang::Toml | Lang::Ini) && {
                    let mut k = j;
                    while k < n && chars[k].2 == ' ' {
                        k += 1;
                    }
                    k < n && chars[k].2 == '='
                })
            {
                push_tok(&mut out, u16_start, end_u16, TOK_ATTR);
                i = j;
                continue;
            }

            if is_keyword(lang, word) {
                push_tok(&mut out, u16_start, end_u16, TOK_KEYWORD);
            } else if is_literal(lang, word) {
                push_tok(&mut out, u16_start, end_u16, TOK_LITERAL);
            } else if let Some(bt) = is_builtin_or_type(lang, word) {
                push_tok(&mut out, u16_start, end_u16, bt);
            } else {
                // Check if followed by '(' (or '!' for Rust macro) -> function call/def
                let mut k = j;
                while k < n && chars[k].2 == ' ' {
                    k += 1;
                }
                if k < n && (chars[k].2 == '(' || (lang == Lang::Rust && chars[k].2 == '!')) {
                    push_tok(&mut out, u16_start, end_u16, TOK_FUNCTION);
                } else if word.len() >= 2
                    && ch.is_ascii_uppercase()
                    && word.chars().any(|c| c.is_ascii_lowercase())
                {
                    // PascalCase identifier -> Type / Class name
                    push_tok(&mut out, u16_start, end_u16, TOK_TYPE);
                }
            }
            i = j;
            continue;
        }

        i += 1;
    }

    Some(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn highlights_dart_with_cyrillic_utf16_offsets() {
        let line = r#"final msg = "Привет"; // тест 42"#;
        let toks = highlight_line_packed("dart", line).expect("dart supported");
        assert_eq!(toks.len() % 3, 0);
        // Should contain keyword 'final', string '"Привет"', comment '// тест 42'
        let kinds: Vec<u32> = toks.chunks_exact(3).map(|c| c[2]).collect();
        assert!(kinds.contains(&TOK_KEYWORD));
        assert!(kinds.contains(&TOK_STRING));
        assert!(kinds.contains(&TOK_COMMENT));

        // Verify all UTF-16 offsets stay within line's UTF-16 length
        let u16_len = line.encode_utf16().count() as u32;
        for c in toks.chunks_exact(3) {
            assert!(c[0] < c[1] && c[1] <= u16_len);
        }
    }

    #[test]
    fn highlights_json_keys_and_values() {
        let line = r#"  "version": "2.3.0", "ok": true, "count": 99"#;
        let toks = highlight_line_packed("json", line).expect("json supported");
        let kinds: Vec<u32> = toks.chunks_exact(3).map(|c| c[2]).collect();
        assert!(kinds.contains(&TOK_ATTR));
        assert!(kinds.contains(&TOK_STRING));
        assert!(kinds.contains(&TOK_LITERAL));
        assert!(kinds.contains(&TOK_NUMBER));
    }

    #[test]
    fn highlights_rust_attr_fn_type() {
        let line = r#"#[no_mangle] pub fn run(x: Vec<u32>) -> Result<i32, String>"#;
        let toks = highlight_line_packed("rust", line).expect("rust supported");
        let kinds: Vec<u32> = toks.chunks_exact(3).map(|c| c[2]).collect();
        assert!(kinds.contains(&TOK_META));
        assert!(kinds.contains(&TOK_KEYWORD));
        assert!(kinds.contains(&TOK_FUNCTION));
        assert!(kinds.contains(&TOK_TYPE));
    }

    #[test]
    fn highlights_html_markdown_toml_and_swift() {
        let html = highlight_line_packed("html", r#"<div class="card"><!-- hi --></div>"#).unwrap();
        let hk: Vec<u32> = html.chunks_exact(3).map(|c| c[2]).collect();
        assert!(hk.contains(&TOK_KEYWORD));
        assert!(hk.contains(&TOK_ATTR));
        assert!(hk.contains(&TOK_STRING));
        assert!(hk.contains(&TOK_COMMENT));

        let md = highlight_line_packed("markdown", "## Hello **world** `code`").unwrap();
        assert!(!md.is_empty());

        let toml = highlight_line_packed("toml", r#"version = "0.3.0" # comment"#).unwrap();
        let tk: Vec<u32> = toml.chunks_exact(3).map(|c| c[2]).collect();
        assert!(tk.contains(&TOK_ATTR));
        assert!(tk.contains(&TOK_STRING));
        assert!(tk.contains(&TOK_COMMENT));

        let swift = highlight_line_packed("swift", "public struct App: View {}").unwrap();
        let sk: Vec<u32> = swift.chunks_exact(3).map(|c| c[2]).collect();
        assert!(sk.contains(&TOK_KEYWORD));
        assert!(sk.contains(&TOK_TYPE));
    }

    #[test]
    fn returns_none_for_unsupported_lang() {
        assert!(highlight_line_packed("brainfuck", "+++").is_none());
    }
}

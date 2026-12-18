use std::collections::{HashMap, HashSet};
use std::fs;
use std::path::{Path, PathBuf};

use ignore::WalkBuilder;
use rayon::prelude::*;
use serde::{Deserialize, Serialize};

use crate::search::should_skip_dir_name;

// -----------------------------------------------------------------------------
// #3 DevSecOps Security Audit + Shannon Entropy Secret Scanner
// -----------------------------------------------------------------------------

#[derive(Debug, Serialize)]
pub struct SecurityFinding {
    pub severity: &'static str, // "CRITICAL" | "HIGH" | "MEDIUM"
    pub rel_path: String,
    pub line: usize,
    pub rule: String,
    pub detail: String,
}

#[derive(Debug, Serialize)]
pub struct SecurityAuditResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    pub scanned_files: usize,
    pub critical: usize,
    pub high: usize,
    pub medium: usize,
    pub findings: Vec<SecurityFinding>,
}

fn mask_secret(raw: &str) -> String {
    let clean = raw.trim();
    let chars: Vec<char> = clean.chars().collect();
    if chars.len() <= 8 {
        return "****".to_string();
    }
    let head: String = chars[..4].iter().collect();
    let tail: String = chars[chars.len() - 3..].iter().collect();
    format!("{head}****{tail}")
}

fn shannon_entropy(s: &str) -> f64 {
    if s.is_empty() {
        return 0.0;
    }
    let mut counts = [0u32; 256];
    let bytes = s.as_bytes();
    for &b in bytes {
        counts[b as usize] += 1;
    }
    let len = bytes.len() as f64;
    let mut ent = 0.0f64;
    for &c in &counts {
        if c > 0 {
            let p = (c as f64) / len;
            ent -= p * p.log2();
        }
    }
    ent
}

fn is_audit_file(path: &Path) -> bool {
    let name = path.file_name().and_then(|s| s.to_str()).unwrap_or("");
    if name == ".env" || name.starts_with(".env.") {
        return true;
    }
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
            | "xml"
            | "gradle"
            | "json"
            | "yaml"
            | "yml"
            | "py"
            | "rs"
            | "sh"
    )
}

fn scan_known_secret_prefixes(line: &str) -> Option<(&'static str, String)> {
    const RULES: &[(&str, &str, usize)] = &[
        ("GitHub PAT", "ghp_", 24),
        ("GitHub fine-grained PAT", "github_pat_", 31),
        ("Google API Key", "AIza", 34),
        ("AWS Access Key", "AKIA", 20),
        ("API Secret Key (sk-*)", "sk-proj-", 28),
        ("API Secret Key (sk-*)", "sk-or-v1-", 29),
        ("API Secret Key (sk-*)", "sk-", 23),
    ];
    for &(label, prefix, min_len) in RULES {
        if let Some(pos) = line.find(prefix) {
            if pos > 0 {
                let prev = line[..pos].chars().next_back().unwrap_or(' ');
                if prev.is_alphanumeric() || prev == '_' {
                    continue;
                }
            }
            let slice = &line[pos..];
            let token: String = slice
                .chars()
                .take_while(|c| c.is_ascii_alphanumeric() || *c == '_' || *c == '-')
                .collect();
            if token.len() >= min_len {
                return Some((label, token));
            }
        }
    }
    if line.contains("-----BEGIN ") && line.contains("PRIVATE KEY-----") {
        return Some(("Private Key Block", "-----BEGIN PRIVATE KEY-----".into()));
    }
    None
}

fn extract_high_entropy_secret(line: &str) -> Option<String> {
    let lower = line.to_lowercase();
    let has_kw = [
        "secret",
        "token",
        "api_key",
        "apikey",
        "password",
        "passwd",
        "private_key",
        "auth_key",
    ]
    .iter()
    .any(|k| lower.contains(k));
    if !has_kw {
        return None;
    }
    if lower.contains("placeholder")
        || lower.contains("example")
        || lower.contains("dummy")
        || lower.contains("your_")
        || lower.contains("changeme")
    {
        return None;
    }
    let bytes = line.as_bytes();
    let mut i = 0usize;
    while i < bytes.len() {
        let q = bytes[i];
        if q == b'"' || q == b'\'' {
            if let Some(rel_end) = line[i + 1..].find(q as char) {
                let cand = &line[i + 1..i + 1 + rel_end];
                if (20..=120).contains(&cand.len())
                    && !cand.contains(' ')
                    && !cand.contains("://")
                    && !cand.contains('/')
                    && !cand.contains('$')
                    && !cand.contains('{')
                    && !cand.chars().all(|c| c == '*')
                    && shannon_entropy(cand) >= 4.3
                {
                    return Some(cand.to_string());
                }
                i += rel_end + 2;
                continue;
            }
        }
        i += 1;
    }
    None
}

pub fn run_security_audit(workspace: &str) -> SecurityAuditResponse {
    let root = Path::new(workspace);
    if !root.is_dir() {
        return SecurityAuditResponse {
            ok: false,
            error: Some(format!("Workspace directory not found: {workspace}")),
            scanned_files: 0,
            critical: 0,
            high: 0,
            medium: 0,
            findings: Vec::new(),
        };
    }

    let mut files: Vec<(PathBuf, String)> = Vec::new();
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
        if files.len() >= 1000 {
            break;
        }
        if !entry.file_type().is_some_and(|ft| ft.is_file()) {
            continue;
        }
        let path = entry.path();
        if !is_audit_file(path) {
            continue;
        }
        let Ok(meta) = entry.metadata() else {
            continue;
        };
        if meta.len() == 0 || meta.len() > 256 * 1024 {
            continue;
        }
        let rel = path
            .strip_prefix(root)
            .map(|p| p.to_string_lossy().replace('\\', "/"))
            .unwrap_or_else(|_| path.to_string_lossy().replace('\\', "/"));
        files.push((path.to_path_buf(), rel));
    }

    let scanned_files = files.len();
    let per_file: Vec<Vec<SecurityFinding>> = files
        .par_iter()
        .map(|(path, rel)| {
            let mut out = Vec::new();
            let Ok(text) = fs::read_to_string(path) else {
                return out;
            };
            let is_test = rel.starts_with("test/") || rel.contains("/test/");
            let is_manifest = rel.ends_with("AndroidManifest.xml");
            let is_gradle = rel.ends_with(".gradle") || rel.ends_with(".gradle.kts");
            let lower_rel = rel.to_lowercase();
            let is_web_or_mobile = lower_rel.ends_with(".html")
                || lower_rel.ends_with(".js")
                || lower_rel.ends_with(".ts")
                || lower_rel.ends_with(".kt")
                || lower_rel.ends_with(".java");

            let lines: Vec<&str> = text.lines().collect();
            for (idx, &line) in lines.iter().enumerate() {
                let ln = idx + 1;
                if !is_test {
                    if let Some((rule, secret)) = scan_known_secret_prefixes(line) {
                        out.push(SecurityFinding {
                            severity: "CRITICAL",
                            rel_path: rel.clone(),
                            line: ln,
                            rule: rule.to_string(),
                            detail: format!("{rel}:{ln}: Hardcoded {rule} ({})", mask_secret(&secret)),
                        });
                    } else if let Some(ent_secret) = extract_high_entropy_secret(line) {
                        out.push(SecurityFinding {
                            severity: "HIGH",
                            rel_path: rel.clone(),
                            line: ln,
                            rule: "High-entropy secret literal".to_string(),
                            detail: format!(
                                "{rel}:{ln}: Suspicious high-entropy secret literal ({})",
                                mask_secret(&ent_secret)
                            ),
                        });
                    }
                }
                if is_manifest {
                    if line.contains("usesCleartextTraffic=\"true\"") {
                        out.push(SecurityFinding {
                            severity: "HIGH",
                            rel_path: rel.clone(),
                            line: ln,
                            rule: "usesCleartextTraffic".into(),
                            detail: format!(
                                "{rel}:{ln}: android:usesCleartextTraffic=\"true\" permits unencrypted HTTP traffic"
                            ),
                        });
                    }
                    if line.contains("debuggable=\"true\"") {
                        out.push(SecurityFinding {
                            severity: "HIGH",
                            rel_path: rel.clone(),
                            line: ln,
                            rule: "debuggable".into(),
                            detail: format!("{rel}:{ln}: android:debuggable=\"true\" in manifest"),
                        });
                    }
                    if line.contains("allowBackup=\"true\"") {
                        out.push(SecurityFinding {
                            severity: "MEDIUM",
                            rel_path: rel.clone(),
                            line: ln,
                            rule: "allowBackup".into(),
                            detail: format!(
                                "{rel}:{ln}: android:allowBackup=\"true\" exposes app data via ADB backup"
                            ),
                        });
                    }
                }
                if is_gradle && line.contains("signingConfigs.getByName(\"debug\")") {
                    let from = idx.saturating_sub(6);
                    let ctx = lines[from..=idx].join(" ");
                    if ctx.contains("release") {
                        out.push(SecurityFinding {
                            severity: "HIGH",
                            rel_path: rel.clone(),
                            line: ln,
                            rule: "debug-signing-in-release".into(),
                            detail: format!(
                                "{rel}:{ln}: release buildType uses debug signingConfig (rejected by stores)"
                            ),
                        });
                    }
                }
                if is_web_or_mobile && !is_test {
                    if line.contains("setAllowUniversalAccessFromFileURLs(true)") {
                        out.push(SecurityFinding {
                            severity: "HIGH",
                            rel_path: rel.clone(),
                            line: ln,
                            rule: "webview-universal-file-access".into(),
                            detail: format!(
                                "{rel}:{ln}: WebView allows universal access from file:// URLs"
                            ),
                        });
                    }
                    if line.contains(".innerHTML =") || line.contains("innerHTML=") {
                        out.push(SecurityFinding {
                            severity: "MEDIUM",
                            rel_path: rel.clone(),
                            line: ln,
                            rule: "innerHTML-sink".into(),
                            detail: format!(
                                "{rel}:{ln}: Direct innerHTML assignment (verify input sanitization)"
                            ),
                        });
                    }
                }
            }
            out
        })
        .collect();

    let mut findings: Vec<SecurityFinding> = per_file.into_iter().flatten().collect();
    findings.sort_by(|a, b| {
        a.rel_path
            .cmp(&b.rel_path)
            .then_with(|| a.line.cmp(&b.line))
    });

    let mut critical = 0usize;
    let mut high = 0usize;
    let mut medium = 0usize;
    for f in &findings {
        match f.severity {
            "CRITICAL" => critical += 1,
            "HIGH" => high += 1,
            _ => medium += 1,
        }
    }

    SecurityAuditResponse {
        ok: true,
        error: None,
        scanned_files,
        critical,
        high,
        medium,
        findings,
    }
}

// -----------------------------------------------------------------------------
// #4 Crash & Logcat Analyzer
// -----------------------------------------------------------------------------

#[derive(Debug, Deserialize)]
pub struct CrashAnalyzeRequest {
    pub log_text: String,
    #[serde(default)]
    pub package_name: Option<String>,
    #[serde(default = "default_crash_max")]
    pub max_findings: usize,
}

fn default_crash_max() -> usize {
    6
}

#[derive(Debug, Serialize)]
pub struct CrashFinding {
    pub kind: &'static str,
    pub title: String,
    pub message: String,
    pub frames: Vec<String>,
    pub hints: Vec<String>,
}

#[derive(Debug, Serialize)]
pub struct CrashAnalyzeResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    pub total_lines: usize,
    pub error_lines: usize,
    pub findings: Vec<CrashFinding>,
}

fn strip_logcat_prefix(line: &str) -> &str {
    // Handles both `12-18 10:00:00.100  1234  1234 E Tag: msg` and `E/Tag(123): msg`
    let trimmed = line.trim_end();
    if let Some(colon) = trimmed.find(": ") {
        let head = &trimmed[..colon];
        if head.len() <= 72
            && (head.contains(" E ")
                || head.contains(" F ")
                || head.contains(" W ")
                || head.contains(" I ")
                || head.contains(" D ")
                || head.starts_with("E/")
                || head.starts_with("E ")
                || head.starts_with("F ")
                || head.starts_with("I "))
        {
            return trimmed[colon + 2..].trim_end();
        }
    }
    trimmed
}

fn is_framework_frame(frame: &str) -> bool {
    const PREFIXES: &[&str] = &[
        "android.",
        "androidx.",
        "java.",
        "javax.",
        "kotlin.",
        "kotlinx.",
        "dalvik.",
        "com.android.internal.",
        "libcore.",
        "org.chromium.",
        "sun.",
    ];
    PREFIXES.iter().any(|p| frame.starts_with(p))
}

fn hints_for_crash(text: &str) -> Vec<String> {
    let lower = text.to_lowercase();
    let mut h = Vec::new();
    let checks: &[(&[&str], &str)] = &[
        (
            &["classnotfoundexception", "noclassdeffounderror"],
            "Class missing at runtime: check R8/ProGuard -keep rules or missing Gradle dependency.",
        ),
        (
            &["nosuchmethoderror", "abstractmethoderror"],
            "Binary mismatch between dependency versions: run dependencyAudit and align AGP/Kotlin/AndroidX.",
        ),
        (
            &["securityexception", "permission denial"],
            "Missing permission: declare in AndroidManifest.xml and request runtime permission on API 23+.",
        ),
        (
            &["nullpointerexception", "null check operator"],
            "Null dereference: inspect the first app-owned frame below for an uninitialized field or `!` cast.",
        ),
        (
            &["outofmemoryerror"],
            "OutOfMemoryError: downscale bitmaps and avoid loading huge assets at once.",
        ),
        (
            &["cleartext communication", "err_cleartext_not_permitted"],
            "Plain HTTP blocked: switch to https:// or configure network_security_config.",
        ),
        (
            &["err_file_not_found"],
            "WebView asset missing: run syncWebToAndroid and verify the path under assets/www.",
        ),
        (
            &["unsatisfiedlinkerror"],
            "Native .so missing: verify ABI filters (arm64-v8a) and jniLibs packaging.",
        ),
        (
            &["install_failed"],
            "APK install failed: run apkInspect to verify minSdk, signing and ABI compatibility.",
        ),
    ];
    for (needles, hint) in checks {
        if needles.iter().any(|n| lower.contains(n)) {
            h.push((*hint).to_string());
        }
    }
    h
}

pub fn run_crash_analyze(req: CrashAnalyzeRequest) -> CrashAnalyzeResponse {
    let raw_lines: Vec<&str> = req.log_text.lines().collect();
    let total_lines = raw_lines.len();
    let mut error_lines = 0usize;
    let mut findings: Vec<CrashFinding> = Vec::new();
    let mut seen: HashSet<String> = HashSet::new();
    let pkg = req.package_name.as_deref().unwrap_or("").trim();

    let is_app_frame = |frame: &str| -> bool {
        if !pkg.is_empty() && frame.starts_with(pkg) {
            return true;
        }
        !is_framework_frame(frame)
    };

    for i in 0..raw_lines.len() {
        let raw = raw_lines[i];
        if raw.contains(" E ") || raw.starts_with("E/") || raw.starts_with("E ") || raw.starts_with("F ") {
            error_lines += 1;
        }
        let line = strip_logcat_prefix(raw);

        if line.contains("FATAL EXCEPTION") {
            let mut block = Vec::new();
            for j in (i + 1)..raw_lines.len() {
                if block.len() >= 80 {
                    break;
                }
                let l = strip_logcat_prefix(raw_lines[j]);
                if l.contains("FATAL EXCEPTION") || (l.trim().is_empty() && block.len() > 3) {
                    break;
                }
                block.push(l);
            }
            let exc = block
                .iter()
                .copied()
                .find(|l| l.contains("Exception") || l.contains("Error"))
                .or_else(|| block.first().copied())
                .unwrap_or("Unknown fatal exception");
            let root = block
                .iter()
                .rev()
                .copied()
                .find(|l| l.starts_with("Caused by:"))
                .unwrap_or(exc);
            let mut frames = Vec::new();
            for l in &block {
                let t = l.trim_start();
                if let Some(rest) = t.strip_prefix("at ") {
                    if is_app_frame(rest) && frames.len() < 8 {
                        frames.push(rest.to_string());
                    }
                }
            }
            let cleaned = root.strip_prefix("Caused by: ").unwrap_or(root);
            let (title, msg) = match cleaned.split_once(": ") {
                Some((t, m)) => (t.to_string(), m.to_string()),
                None => (cleaned.to_string(), String::new()),
            };
            let key = format!("java|{title}|{msg}");
            if seen.insert(key) {
                findings.push(CrashFinding {
                    kind: "java",
                    title,
                    message: msg,
                    frames,
                    hints: hints_for_crash(&block.join("\n")),
                });
            }
            continue;
        }

        if let Some(pos) = line.find("ANR in ") {
            let reason = raw_lines
                .get(i + 1)
                .map(|l| strip_logcat_prefix(l).to_string())
                .unwrap_or_default();
            let title = line[pos..].to_string();
            if seen.insert(format!("anr|{title}|{reason}")) {
                findings.push(CrashFinding {
                    kind: "anr",
                    title,
                    message: reason,
                    frames: Vec::new(),
                    hints: vec![
                        "Main thread blocked >5s: move disk/network/CPU work off the UI thread."
                            .into(),
                    ],
                });
            }
            continue;
        }

        if line.contains("Fatal signal") || (line.contains("signal ") && line.contains("(SIG")) {
            let mut frames = Vec::new();
            for j in (i + 1)..raw_lines.len().min(i + 50) {
                let l = strip_logcat_prefix(raw_lines[j]).trim();
                if l.starts_with('#') && l.contains(" pc ") && frames.len() < 8 {
                    frames.push(l.to_string());
                }
            }
            let title = line.to_string();
            if seen.insert(format!("native|{title}")) {
                findings.push(CrashFinding {
                    kind: "native",
                    title,
                    message: String::new(),
                    frames,
                    hints: vec![
                        "Native crash (JNI/WebView/Skia): inspect ABI compatibility and recent native lib upgrades.".into(),
                    ],
                });
            }
            continue;
        }

        if line.contains("EXCEPTION CAUGHT BY") || line.contains("Unhandled Exception:") {
            let end = raw_lines.len().min(i + 35);
            let mut block = Vec::new();
            for &rl in &raw_lines[i..end] {
                block.push(strip_logcat_prefix(rl));
            }
            let msg = block
                .iter()
                .skip(1)
                .find(|l| !l.trim().is_empty() && !l.starts_with('═'))
                .map(|l| (*l).to_string())
                .unwrap_or_default();
            let frames: Vec<String> = block
                .iter()
                .filter(|l| {
                    l.trim_start().starts_with('#')
                        && !l.contains("dart:")
                        && !l.contains("package:flutter/")
                })
                .take(8)
                .map(|l| (*l).trim().to_string())
                .collect();
            let title = line.replace('═', "").trim().to_string();
            if seen.insert(format!("flutter|{title}|{msg}")) {
                findings.push(CrashFinding {
                    kind: "flutter",
                    title,
                    message: msg,
                    frames,
                    hints: hints_for_crash(&block.join("\n")),
                });
            }
            continue;
        }

        if (line.contains("CONSOLE")
            && (line.contains("ERROR")
                || line.contains("Uncaught")
                || line.contains("TypeError")
                || line.contains("ReferenceError")))
            || line.contains("ERR_FILE_NOT_FOUND")
            || line.contains("ERR_CLEARTEXT_NOT_PERMITTED")
        {
            let title = if line.contains("CONSOLE") {
                "JavaScript error in WebView"
            } else {
                "WebView load error"
            };
            let msg = line.to_string();
            if seen.insert(format!("webview|{title}|{msg}")) {
                findings.push(CrashFinding {
                    kind: "webview",
                    title: title.to_string(),
                    message: msg.clone(),
                    frames: Vec::new(),
                    hints: hints_for_crash(&msg),
                });
            }
        }
    }

    findings.truncate(req.max_findings.clamp(1, 20));
    CrashAnalyzeResponse {
        ok: true,
        error: None,
        total_lines,
        error_lines,
        findings,
    }
}

// -----------------------------------------------------------------------------
// #8 Fast Native `.git` Metadata Reader (zero proot / zero subprocess)
// -----------------------------------------------------------------------------

#[derive(Debug, Serialize)]
pub struct GitFastInfoResponse {
    pub ok: bool,
    pub is_repo: bool,
    pub branch: String,
    pub head_sha: String,
    pub short_sha: String,
    pub detached: bool,
    pub merging: bool,
    pub rebasing: bool,
    pub branches: Vec<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub remote_url: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub user_name: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub user_email: Option<String>,
    pub tracked_count: u32,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

fn resolve_git_dir(workspace: &Path) -> Option<PathBuf> {
    let dot_git = workspace.join(".git");
    if dot_git.is_dir() {
        return Some(dot_git);
    }
    if dot_git.is_file() {
        let content = fs::read_to_string(&dot_git).ok()?;
        let line = content.trim();
        let target = line.strip_prefix("gitdir:")?.trim();
        let p = Path::new(target);
        if p.is_absolute() {
            return Some(p.to_path_buf());
        }
        return Some(workspace.join(p));
    }
    None
}

fn collect_refs_in_dir(base: &Path, dir: &Path, out: &mut HashSet<String>) {
    let Ok(entries) = fs::read_dir(dir) else {
        return;
    };
    for entry in entries.flatten() {
        let path = entry.path();
        if path.is_dir() {
            collect_refs_in_dir(base, &path, out);
        } else if path.is_file() {
            if let Ok(rel) = path.strip_prefix(base) {
                let s = rel.to_string_lossy().replace('\\', "/");
                if !s.is_empty() {
                    out.insert(s);
                }
            }
        }
    }
}

fn parse_packed_refs(git_dir: &Path) -> HashMap<String, String> {
    let mut map = HashMap::new();
    let Ok(content) = fs::read_to_string(git_dir.join("packed-refs")) else {
        return map;
    };
    for line in content.lines() {
        let t = line.trim();
        if t.is_empty() || t.starts_with('#') || t.starts_with('^') {
            continue;
        }
        if let Some((sha, refname)) = t.split_once(' ') {
            map.insert(refname.trim().to_string(), sha.trim().to_string());
        }
    }
    map
}

pub fn run_git_fast_info(workspace: &str) -> GitFastInfoResponse {
    let ws = Path::new(workspace);
    let Some(git_dir) = resolve_git_dir(ws) else {
        return GitFastInfoResponse {
            ok: true,
            is_repo: false,
            branch: String::new(),
            head_sha: String::new(),
            short_sha: String::new(),
            detached: false,
            merging: false,
            rebasing: false,
            branches: Vec::new(),
            remote_url: None,
            user_name: None,
            user_email: None,
            tracked_count: 0,
            error: None,
        };
    };

    let packed = parse_packed_refs(&git_dir);
    let head_raw = fs::read_to_string(git_dir.join("HEAD")).unwrap_or_default();
    let head_trim = head_raw.trim();

    let (branch, head_sha, detached) = if let Some(ref_path) = head_trim.strip_prefix("ref: ") {
        let r = ref_path.trim();
        let branch_name = r.strip_prefix("refs/heads/").unwrap_or(r).to_string();
        let sha = fs::read_to_string(git_dir.join(r))
            .ok()
            .map(|s| s.trim().to_string())
            .or_else(|| packed.get(r).cloned())
            .unwrap_or_default();
        (branch_name, sha, false)
    } else if head_trim.len() >= 7 {
        let short = &head_trim[..head_trim.len().min(7)];
        (short.to_string(), head_trim.to_string(), true)
    } else {
        ("HEAD".to_string(), String::new(), false)
    };

    let short_sha = if head_sha.len() >= 7 {
        head_sha[..7].to_string()
    } else {
        head_sha.clone()
    };

    let mut branch_set = HashSet::new();
    let heads_dir = git_dir.join("refs").join("heads");
    collect_refs_in_dir(&heads_dir, &heads_dir, &mut branch_set);
    for r in packed.keys() {
        if let Some(b) = r.strip_prefix("refs/heads/") {
            branch_set.insert(b.to_string());
        }
    }
    let mut branches: Vec<String> = branch_set.into_iter().collect();
    branches.sort();

    // Parse .git/config for origin url + user.name / user.email
    let mut remote_url = None;
    let mut user_name = None;
    let mut user_email = None;
    if let Ok(cfg) = fs::read_to_string(git_dir.join("config")) {
        let mut section = String::new();
        for line in cfg.lines() {
            let t = line.trim();
            if t.starts_with('[') && t.ends_with(']') {
                section = t[1..t.len() - 1].to_ascii_lowercase();
                continue;
            }
            if let Some((k, v)) = t.split_once('=') {
                let key = k.trim().to_ascii_lowercase();
                let val = v.trim().to_string();
                if section.contains("remote \"origin\"") && key == "url" {
                    remote_url = Some(val);
                } else if section == "user" && key == "name" {
                    user_name = Some(val);
                } else if section == "user" && key == "email" {
                    user_email = Some(val);
                }
            }
        }
    }

    let merging = git_dir.join("MERGE_HEAD").exists();
    let rebasing = git_dir.join("rebase-merge").exists() || git_dir.join("rebase-apply").exists();

    let mut tracked_count = 0u32;
    if let Ok(bytes) = fs::read(git_dir.join("index")) {
        if bytes.len() >= 12 && &bytes[0..4] == b"DIRC" {
            tracked_count = u32::from_be_bytes([bytes[8], bytes[9], bytes[10], bytes[11]]);
        }
    }

    GitFastInfoResponse {
        ok: true,
        is_repo: true,
        branch,
        head_sha,
        short_sha,
        detached,
        merging,
        rebasing,
        branches,
        remote_url,
        user_name,
        user_email,
        tracked_count,
        error: None,
    }
}

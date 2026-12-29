use std::collections::{HashMap, HashSet};
use std::fs;
use std::io::Read;
use std::path::{Path, PathBuf};
use std::time::UNIX_EPOCH;

use flate2::read::ZlibDecoder;
use ignore::WalkBuilder;
use rayon::prelude::*;
use serde::{Deserialize, Serialize};
use sha1::{Digest, Sha1};

#[derive(Debug, Serialize)]
pub struct GitCommitOut {
    pub hash: String,
    pub short_hash: String,
    pub message: String,
    pub author: String,
    pub timestamp_secs: i64,
}

#[derive(Debug, Serialize)]
pub struct GitTagOut {
    pub name: String,
    pub short_hash: String,
}

#[derive(Debug, Serialize)]
pub struct GitStatusFullResponse {
    pub ok: bool,
    pub is_repo: bool,
    pub branch: String,
    pub head_sha: String,
    pub short_sha: String,
    pub detached: bool,
    pub merging: bool,
    pub rebasing: bool,
    pub branches: Vec<String>,
    pub remote_branches: Vec<String>,
    pub tags: Vec<GitTagOut>,
    pub modified: Vec<String>,
    pub staged: Vec<String>,
    pub untracked: Vec<String>,
    pub conflicted: Vec<String>,
    pub file_status_codes: HashMap<String, String>,
    pub tracked_count: usize,
    pub index_parsed: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub remote_url: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub user_name: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub user_email: Option<String>,
    pub recent_commits: Vec<GitCommitOut>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct GitHeadBlobRequest {
    pub workspace: String,
    pub rel_path: String,
}

#[derive(Debug, Serialize)]
pub struct GitHeadBlobResponse {
    pub ok: bool,
    pub found: bool,
    pub is_binary: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub content: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

fn resolve_git_dir(workspace: &Path) -> Option<PathBuf> {
    let dot_git = workspace.join(".git");
    if dot_git.is_dir() {
        return Some(dot_git);
    }
    if dot_git.is_file() {
        let raw = fs::read_to_string(&dot_git).ok()?;
        let line = raw.lines().next()?.trim();
        let target = line.strip_prefix("gitdir:")?.trim();
        let p = PathBuf::from(target);
        if p.is_absolute() {
            return Some(p);
        }
        return Some(workspace.join(p));
    }
    None
}

fn read_packed_refs(git_dir: &Path) -> HashMap<String, String> {
    let mut map = HashMap::new();
    let Ok(raw) = fs::read_to_string(git_dir.join("packed-refs")) else {
        return map;
    };
    for line in raw.lines() {
        let t = line.trim();
        if t.is_empty() || t.starts_with('#') || t.starts_with('^') {
            continue;
        }
        let mut parts = t.split_whitespace();
        if let (Some(sha), Some(refname)) = (parts.next(), parts.next()) {
            if sha.len() == 40 {
                map.insert(refname.to_string(), sha.to_string());
            }
        }
    }
    map
}

fn collect_refs_in_dir(base: &Path, prefix: &str, out: &mut HashMap<String, String>) {
    let Ok(rd) = fs::read_dir(base) else { return };
    for entry in rd.flatten() {
        let p = entry.path();
        let name = entry.file_name().to_string_lossy().to_string();
        let full = if prefix.is_empty() {
            name
        } else {
            format!("{prefix}/{name}")
        };
        if p.is_dir() {
            collect_refs_in_dir(&p, &full, out);
        } else if p.is_file() {
            if let Ok(raw) = fs::read_to_string(&p) {
                let sha = raw.trim().to_string();
                if sha.len() == 40 {
                    out.insert(full, sha);
                }
            }
        }
    }
}

fn parse_git_config(git_dir: &Path) -> (Option<String>, Option<String>, Option<String>) {
    let mut remote_url = None;
    let mut user_name = None;
    let mut user_email = None;
    let Ok(raw) = fs::read_to_string(git_dir.join("config")) else {
        return (None, None, None);
    };
    let mut section = String::new();
    for line in raw.lines() {
        let t = line.trim();
        if t.is_empty() || t.starts_with('#') || t.starts_with(';') {
            continue;
        }
        if t.starts_with('[') && t.ends_with(']') {
            section = t[1..t.len() - 1].trim().to_string();
            continue;
        }
        if let Some((k, v)) = t.split_once('=') {
            let key = k.trim().to_ascii_lowercase();
            let val = v.trim().trim_matches('"').to_string();
            if val.is_empty() {
                continue;
            }
            if section == "remote \"origin\"" && key == "url" {
                remote_url = Some(val);
            } else if section == "user" && key == "name" {
                user_name = Some(val);
            } else if section == "user" && key == "email" {
                user_email = Some(val);
            }
        }
    }
    (remote_url, user_name, user_email)
}

#[derive(Debug, Clone)]
struct IndexEntry {
    path: String,
    mtime_sec: u32,
    file_size: u32,
    sha1: [u8; 20],
    stage: u8,
}

fn read_u32_be(data: &[u8], off: usize) -> Option<u32> {
    let b: [u8; 4] = data.get(off..off + 4)?.try_into().ok()?;
    Some(u32::from_be_bytes(b))
}

fn read_u16_be(data: &[u8], off: usize) -> Option<u16> {
    let b: [u8; 2] = data.get(off..off + 2)?.try_into().ok()?;
    Some(u16::from_be_bytes(b))
}

/// Parses Git binary index format v2 and v3 (`DIRC`).
fn parse_git_index(git_dir: &Path) -> Option<Vec<IndexEntry>> {
    let data = fs::read(git_dir.join("index")).ok()?;
    if data.len() < 12 || &data[0..4] != b"DIRC" {
        return None;
    }
    let version = read_u32_be(&data, 4)?;
    if version != 2 && version != 3 {
        return None;
    }
    let count = read_u32_be(&data, 8)? as usize;
    let mut entries = Vec::with_capacity(count.min(200_000));
    let mut pos = 12usize;

    for _ in 0..count {
        let entry_start = pos;
        if pos + 62 > data.len() {
            break;
        }
        // ctime_sec(4), ctime_nsec(4), mtime_sec(4), mtime_nsec(4), dev(4), ino(4), mode(4), uid(4), gid(4), file_size(4)
        let mtime_sec = read_u32_be(&data, pos + 8)?;
        let file_size = read_u32_be(&data, pos + 36)?;
        let mut sha1 = [0u8; 20];
        sha1.copy_from_slice(&data[pos + 40..pos + 60]);
        let flags = read_u16_be(&data, pos + 60)?;
        let stage = ((flags >> 12) & 0x3) as u8;
        let extended = version >= 3 && (flags & 0x4000) != 0;
        pos += 62;
        if extended {
            if pos + 2 > data.len() {
                break;
            }
            pos += 2;
        }
        // Path is NUL-terminated
        let nul_rel = data[pos..].iter().position(|&b| b == 0)?;
        let path_bytes = &data[pos..pos + nul_rel];
        let path = String::from_utf8_lossy(path_bytes).to_string();
        pos += nul_rel + 1;
        // Pad to 8-byte boundary from entry_start
        let entry_len = pos - entry_start;
        let rem = entry_len % 8;
        if rem != 0 {
            pos += 8 - rem;
        }
        entries.push(IndexEntry {
            path,
            mtime_sec,
            file_size,
            sha1,
            stage,
        });
    }
    Some(entries)
}

fn hash_git_blob(bytes: &[u8]) -> [u8; 20] {
    let mut hasher = Sha1::new();
    let header = format!("blob {}\0", bytes.len());
    hasher.update(header.as_bytes());
    hasher.update(bytes);
    let res = hasher.finalize();
    let mut out = [0u8; 20];
    out.copy_from_slice(&res);
    out
}

fn read_loose_object(git_dir: &Path, hex_sha: &str) -> Option<(String, Vec<u8>)> {
    if hex_sha.len() != 40 {
        return None;
    }
    let obj_path = git_dir.join("objects").join(&hex_sha[..2]).join(&hex_sha[2..]);
    let compressed = fs::read(obj_path).ok()?;
    let mut decoder = ZlibDecoder::new(&compressed[..]);
    let mut raw = Vec::new();
    decoder.read_to_end(&mut raw).ok()?;
    let nul = raw.iter().position(|&b| b == 0)?;
    let header = std::str::from_utf8(&raw[..nul]).ok()?;
    let kind = header.split_whitespace().next()?.to_string();
    Some((kind, raw[nul + 1..].to_vec()))
}

fn sha_bytes_to_hex(sha: &[u8; 20]) -> String {
    let mut hex = String::with_capacity(40);
    for b in sha {
        use std::fmt::Write as _;
        let _ = write!(&mut hex, "{b:02x}");
    }
    hex
}

fn parse_tree_entries(data: &[u8]) -> Vec<(String, String, [u8; 20])> {
    let mut out = Vec::new();
    let mut pos = 0usize;
    while pos < data.len() {
        let Some(sp) = data[pos..].iter().position(|&b| b == b' ') else {
            break;
        };
        let mode = String::from_utf8_lossy(&data[pos..pos + sp]).to_string();
        pos += sp + 1;
        let Some(nul) = data[pos..].iter().position(|&b| b == 0) else {
            break;
        };
        let name = String::from_utf8_lossy(&data[pos..pos + nul]).to_string();
        pos += nul + 1;
        if pos + 20 > data.len() {
            break;
        }
        let mut sha = [0u8; 20];
        sha.copy_from_slice(&data[pos..pos + 20]);
        pos += 20;
        out.push((mode, name, sha));
    }
    out
}

fn walk_loose_tree(
    git_dir: &Path,
    tree_sha: &str,
    prefix: &str,
    out: &mut HashMap<String, [u8; 20]>,
    depth: usize,
) -> bool {
    if depth > 24 {
        return false;
    }
    let Some((kind, body)) = read_loose_object(git_dir, tree_sha) else {
        return false;
    };
    if kind != "tree" {
        return false;
    }
    for (mode, name, sha) in parse_tree_entries(&body) {
        let rel = if prefix.is_empty() {
            name
        } else {
            format!("{prefix}/{name}")
        };
        if mode == "40000" || mode == "040000" {
            let sub_hex = sha_bytes_to_hex(&sha);
            if !walk_loose_tree(git_dir, &sub_hex, &rel, out, depth + 1) {
                return false;
            }
        } else {
            out.insert(rel, sha);
        }
    }
    true
}

fn parse_commit_body(body: &[u8]) -> (Option<String>, Option<String>, String, String, i64) {
    let text = String::from_utf8_lossy(body);
    let mut tree_sha = None;
    let mut parent_sha = None;
    let mut author = String::new();
    let mut ts = 0i64;

    let (headers, msg_part) = match text.split_once("\n\n") {
        Some((h, m)) => (h, m),
        None => (text.as_ref(), ""),
    };
    for line in headers.lines() {
        if let Some(rest) = line.strip_prefix("tree ") {
            tree_sha = Some(rest.trim().to_string());
        } else if let Some(rest) = line.strip_prefix("parent ") {
            if parent_sha.is_none() {
                parent_sha = Some(rest.trim().to_string());
            }
        } else if let Some(rest) = line.strip_prefix("author ") {
            // Format: Name <email> 1712345678 +0300
            if let Some((name_part, after_lt)) = rest.split_once('<') {
                author = name_part.trim().to_string();
                if let Some((_, after_gt)) = after_lt.split_once('>') {
                    if let Some(ts_str) = after_gt.split_whitespace().next() {
                        ts = ts_str.parse::<i64>().unwrap_or(0);
                    }
                }
            } else {
                author = rest.trim().to_string();
            }
        }
    }
    let message = msg_part.lines().next().unwrap_or("").trim().to_string();
    (tree_sha, parent_sha, author, message, ts)
}

fn read_recent_commits(git_dir: &Path, head_sha: &str, max_commits: usize) -> Vec<GitCommitOut> {
    let mut commits = Vec::new();
    let mut cur = head_sha.to_string();
    let mut seen = HashSet::new();

    while commits.len() < max_commits && cur.len() == 40 && seen.insert(cur.clone()) {
        let Some((kind, body)) = read_loose_object(git_dir, &cur) else {
            break;
        };
        if kind != "commit" {
            break;
        }
        let (_tree, parent, author, message, ts) = parse_commit_body(&body);
        commits.push(GitCommitOut {
            short_hash: cur[..7].to_string(),
            hash: cur.clone(),
            message,
            author,
            timestamp_secs: ts,
        });
        match parent {
            Some(p) => cur = p,
            None => break,
        }
    }

    // Fallback: parse .git/logs/HEAD reflog if commits are inside packfiles
    if commits.is_empty() {
        if let Ok(raw) = fs::read_to_string(git_dir.join("logs/HEAD")) {
            let mut seen_hashes = HashSet::new();
            for line in raw.lines().rev() {
                if commits.len() >= max_commits {
                    break;
                }
                let Some((meta, msg)) = line.split_once('\t') else {
                    continue;
                };
                let parts: Vec<&str> = meta.split_whitespace().collect();
                if parts.len() < 4 {
                    continue;
                }
                let new_sha = parts[1];
                if new_sha.len() != 40 || !seen_hashes.insert(new_sha.to_string()) {
                    continue;
                }
                // Find timestamp right before timezone (+0300)
                let ts = parts
                    .get(parts.len().saturating_sub(2))
                    .and_then(|s| s.parse::<i64>().ok())
                    .unwrap_or(0);
                let author = if parts.len() >= 5 {
                    parts[2..parts.len() - 3]
                        .join(" ")
                        .trim_matches(|c| c == '<' || c == '>')
                        .to_string()
                } else {
                    String::new()
                };
                let clean_msg = msg
                    .strip_prefix("commit: ")
                    .or_else(|| msg.strip_prefix("commit (initial): "))
                    .unwrap_or(msg)
                    .trim()
                    .to_string();
                commits.push(GitCommitOut {
                    short_hash: new_sha[..7].to_string(),
                    hash: new_sha.to_string(),
                    message: clean_msg,
                    author,
                    timestamp_secs: ts,
                });
            }
        }
    }

    commits
}

pub fn run_git_status_full(workspace_path: &str) -> GitStatusFullResponse {
    let ws = Path::new(workspace_path);
    let Some(git_dir) = resolve_git_dir(ws) else {
        return GitStatusFullResponse {
            ok: true,
            is_repo: false,
            branch: String::new(),
            head_sha: String::new(),
            short_sha: String::new(),
            detached: false,
            merging: false,
            rebasing: false,
            branches: Vec::new(),
            remote_branches: Vec::new(),
            tags: Vec::new(),
            modified: Vec::new(),
            staged: Vec::new(),
            untracked: Vec::new(),
            conflicted: Vec::new(),
            file_status_codes: HashMap::new(),
            tracked_count: 0,
            index_parsed: false,
            remote_url: None,
            user_name: None,
            user_email: None,
            recent_commits: Vec::new(),
            error: None,
        };
    };

    let packed = read_packed_refs(&git_dir);
    let mut head_refs = HashMap::new();
    collect_refs_in_dir(&git_dir.join("refs/heads"), "", &mut head_refs);
    for (k, v) in &packed {
        if let Some(b) = k.strip_prefix("refs/heads/") {
            head_refs.entry(b.to_string()).or_insert_with(|| v.clone());
        }
    }

    let mut remote_refs = HashMap::new();
    collect_refs_in_dir(&git_dir.join("refs/remotes/origin"), "", &mut remote_refs);
    for (k, v) in &packed {
        if let Some(b) = k.strip_prefix("refs/remotes/origin/") {
            remote_refs
                .entry(b.to_string())
                .or_insert_with(|| v.clone());
        }
    }

    let mut tag_refs = HashMap::new();
    collect_refs_in_dir(&git_dir.join("refs/tags"), "", &mut tag_refs);
    for (k, v) in &packed {
        if let Some(t) = k.strip_prefix("refs/tags/") {
            tag_refs.entry(t.to_string()).or_insert_with(|| v.clone());
        }
    }

    // Parse HEAD
    let head_raw = fs::read_to_string(git_dir.join("HEAD")).unwrap_or_default();
    let head_line = head_raw.trim();
    let (branch, head_sha, detached) = if let Some(ref_path) = head_line.strip_prefix("ref:") {
        let ref_path = ref_path.trim();
        let bname = ref_path
            .strip_prefix("refs/heads/")
            .unwrap_or(ref_path)
            .to_string();
        let sha = head_refs
            .get(&bname)
            .cloned()
            .or_else(|| packed.get(ref_path).cloned())
            .unwrap_or_default();
        (bname, sha, false)
    } else if head_line.len() >= 7 {
        let short = head_line[..7.min(head_line.len())].to_string();
        (short, head_line.to_string(), true)
    } else {
        ("main".to_string(), String::new(), false)
    };
    let short_sha = if head_sha.len() >= 7 {
        head_sha[..7].to_string()
    } else {
        head_sha.clone()
    };

    let merging = git_dir.join("MERGE_HEAD").exists();
    let rebasing = git_dir.join("rebase-merge").exists() || git_dir.join("rebase-apply").exists();
    let (remote_url, user_name, user_email) = parse_git_config(&git_dir);

    let mut branches: Vec<String> = head_refs.keys().cloned().collect();
    branches.sort();
    if !branch.is_empty() && !detached && !branches.contains(&branch) {
        branches.insert(0, branch.clone());
    }

    let mut remote_branches: Vec<String> = remote_refs
        .keys()
        .filter(|b| b.as_str() != "HEAD")
        .map(|b| format!("origin/{b}"))
        .collect();
    remote_branches.sort();

    let mut tags: Vec<GitTagOut> = tag_refs
        .into_iter()
        .map(|(name, sha)| GitTagOut {
            name,
            short_hash: sha[..7.min(sha.len())].to_string(),
        })
        .collect();
    tags.sort_by(|a, b| b.name.cmp(&a.name));
    tags.truncate(30);

    let mut modified = Vec::new();
    let mut staged = Vec::new();
    let mut untracked = Vec::new();
    let mut conflicted = Vec::new();
    let mut file_status_codes: HashMap<String, String> = HashMap::new();
    let mut tracked_paths: HashSet<String> = HashSet::new();
    let mut tracked_count = 0usize;
    let mut index_parsed = false;

    if let Some(entries) = parse_git_index(&git_dir) {
        index_parsed = true;
        let mut conflicted_set = HashSet::new();
        let mut index_map: HashMap<String, [u8; 20]> = HashMap::with_capacity(entries.len());
        let mut regular_entries = Vec::with_capacity(entries.len());

        for entry in &entries {
            tracked_paths.insert(entry.path.clone());
            if entry.stage != 0 {
                if conflicted_set.insert(entry.path.clone()) {
                    conflicted.push(entry.path.clone());
                    file_status_codes.insert(entry.path.clone(), "U".into());
                }
                continue;
            }
            index_map.insert(entry.path.clone(), entry.sha1);
            regular_entries.push(entry);
        }

        // Parallel metadata/hash check across all tracked files (massive speedup on mobile flash).
        let dirty_results: Vec<(String, &'static str)> = regular_entries
            .par_iter()
            .filter_map(|entry| {
                let full = ws.join(&entry.path);
                match fs::metadata(&full) {
                    Err(_) => Some((entry.path.clone(), "D")),
                    Ok(meta) => {
                        if !meta.is_file() {
                            return None;
                        }
                        let cur_size = meta.len() as u32;
                        let cur_mtime = meta
                            .modified()
                            .ok()
                            .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
                            .map(|d| d.as_secs() as u32)
                            .unwrap_or(0);
                        let dirty = if cur_size != entry.file_size {
                            true
                        } else if cur_mtime != entry.mtime_sec {
                            // Verify content hash only when mtime changed (same as real git!)
                            match fs::read(&full) {
                                Ok(bytes) => hash_git_blob(&bytes) != entry.sha1,
                                Err(_) => false,
                            }
                        } else {
                            false
                        };
                        if dirty {
                            Some((entry.path.clone(), "M"))
                        } else {
                            None
                        }
                    }
                }
            })
            .collect();

        for (path, code) in dirty_results {
            modified.push(path.clone());
            file_status_codes.insert(path, code.into());
        }
        tracked_count = tracked_paths.len();

        // Compare HEAD tree (if loose) against index to compute staged files
        if head_sha.len() == 40 {
            if let Some((kind, commit_body)) = read_loose_object(&git_dir, &head_sha) {
                if kind == "commit" {
                    let (tree_sha_opt, _, _, _, _) = parse_commit_body(&commit_body);
                    if let Some(tree_sha) = tree_sha_opt {
                        let mut head_tree = HashMap::new();
                        if walk_loose_tree(&git_dir, &tree_sha, "", &mut head_tree, 0) {
                            for (path, idx_sha) in &index_map {
                                if conflicted_set.contains(path) {
                                    continue;
                                }
                                match head_tree.get(path) {
                                    None => {
                                        staged.push(path.clone());
                                        file_status_codes
                                            .entry(path.clone())
                                            .or_insert_with(|| "A".into());
                                    }
                                    Some(h_sha) if h_sha != idx_sha => {
                                        staged.push(path.clone());
                                        file_status_codes
                                            .entry(path.clone())
                                            .or_insert_with(|| "M".into());
                                    }
                                    _ => {}
                                }
                            }
                            for head_path in head_tree.keys() {
                                if !index_map.contains_key(head_path)
                                    && !conflicted_set.contains(head_path)
                                {
                                    staged.push(head_path.clone());
                                    file_status_codes
                                        .entry(head_path.clone())
                                        .or_insert_with(|| "D".into());
                                }
                            }
                        }
                    }
                }
            }
        }

        // Find untracked files respecting .gitignore via parallel `ignore::WalkBuilder`
        let untracked_shared = std::sync::Mutex::new(Vec::<String>::new());
        WalkBuilder::new(ws)
            .hidden(false)
            .git_ignore(true)
            .git_exclude(true)
            .git_global(false)
            .ignore(false)
            .parents(false)
            .threads(4)
            .filter_entry(|e| e.file_name() != std::ffi::OsStr::new(".git"))
            .build_parallel()
            .run(|| {
                let ws_ref = ws;
                let tracked_ref = &tracked_paths;
                let out_ref = &untracked_shared;
                Box::new(move |entry| {
                    let Ok(dent) = entry else {
                        return ignore::WalkState::Continue;
                    };
                    if !dent.file_type().map(|t| t.is_file()).unwrap_or(false) {
                        return ignore::WalkState::Continue;
                    }
                    let Ok(rel) = dent.path().strip_prefix(ws_ref) else {
                        return ignore::WalkState::Continue;
                    };
                    let rel_s = rel.to_string_lossy().replace('\\', "/");
                    if !tracked_ref.contains(&rel_s) {
                        let mut guard = out_ref.lock().unwrap();
                        if guard.len() >= 1000 {
                            return ignore::WalkState::Quit;
                        }
                        guard.push(rel_s);
                    }
                    ignore::WalkState::Continue
                })
            });
        for rel_s in untracked_shared.into_inner().unwrap_or_default() {
            untracked.push(rel_s.clone());
            file_status_codes.insert(rel_s, "?".into());
        }
    }

    modified.sort();
    staged.sort();
    untracked.sort();
    conflicted.sort();

    let recent_commits = read_recent_commits(&git_dir, &head_sha, 30);

    GitStatusFullResponse {
        ok: true,
        is_repo: true,
        branch,
        head_sha,
        short_sha,
        detached,
        merging,
        rebasing,
        branches,
        remote_branches,
        tags,
        modified,
        staged,
        untracked,
        conflicted,
        file_status_codes,
        tracked_count,
        index_parsed,
        remote_url,
        user_name,
        user_email,
        recent_commits,
        error: None,
    }
}

pub fn run_git_head_blob(req: GitHeadBlobRequest) -> GitHeadBlobResponse {
    let ws = Path::new(&req.workspace);
    let Some(git_dir) = resolve_git_dir(ws) else {
        return GitHeadBlobResponse {
            ok: true,
            found: false,
            is_binary: false,
            content: None,
            error: None,
        };
    };
    let clean_rel = req.rel_path.replace('\\', "/");
    let clean_rel = clean_rel.trim_start_matches("./").trim_start_matches('/');

    // Try HEAD loose tree first, then fall back to index SHA-1
    let mut target_sha: Option<String> = None;

    let packed = read_packed_refs(&git_dir);
    let head_raw = fs::read_to_string(git_dir.join("HEAD")).unwrap_or_default();
    let head_line = head_raw.trim();
    let head_sha = if let Some(ref_path) = head_line.strip_prefix("ref:") {
        let ref_path = ref_path.trim();
        fs::read_to_string(git_dir.join(ref_path))
            .ok()
            .map(|s| s.trim().to_string())
            .or_else(|| packed.get(ref_path).cloned())
            .unwrap_or_default()
    } else {
        head_line.to_string()
    };

    if head_sha.len() == 40 {
        if let Some((kind, commit_body)) = read_loose_object(&git_dir, &head_sha) {
            if kind == "commit" {
                let (tree_sha_opt, _, _, _, _) = parse_commit_body(&commit_body);
                if let Some(mut cur_tree) = tree_sha_opt {
                    let parts: Vec<&str> = clean_rel.split('/').collect();
                    for (idx, part) in parts.iter().enumerate() {
                        let Some((tk, tbody)) = read_loose_object(&git_dir, &cur_tree) else {
                            break;
                        };
                        if tk != "tree" {
                            break;
                        }
                        let found_entry = parse_tree_entries(&tbody)
                            .into_iter()
                            .find(|(_, name, _)| name.as_str() == *part);
                        match found_entry {
                            Some((_, _, sha)) => {
                                let hex = sha_bytes_to_hex(&sha);
                                if idx + 1 == parts.len() {
                                    target_sha = Some(hex);
                                } else {
                                    cur_tree = hex;
                                }
                            }
                            None => break,
                        }
                    }
                }
            }
        }
    }

    if target_sha.is_none() {
        if let Some(entries) = parse_git_index(&git_dir) {
            if let Some(e) = entries.into_iter().find(|e| e.path == clean_rel && e.stage == 0) {
                target_sha = Some(sha_bytes_to_hex(&e.sha1));
            }
        }
    }

    if let Some(blob_sha) = target_sha {
        if let Some((kind, body)) = read_loose_object(&git_dir, &blob_sha) {
            if kind == "blob" {
                let is_bin = body.iter().take(8000).any(|&b| b == 0);
                if is_bin {
                    return GitHeadBlobResponse {
                        ok: true,
                        found: true,
                        is_binary: true,
                        content: None,
                        error: None,
                    };
                }
                return GitHeadBlobResponse {
                    ok: true,
                    found: true,
                    is_binary: false,
                    content: Some(String::from_utf8_lossy(&body).to_string()),
                    error: None,
                };
            }
        }
    }

    GitHeadBlobResponse {
        ok: true,
        found: false,
        is_binary: false,
        content: None,
        error: None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use flate2::write::ZlibEncoder;
    use flate2::Compression;
    use std::io::Write;
    use std::time::SystemTime;

    fn write_loose_obj(git_dir: &Path, kind: &str, body: &[u8]) -> [u8; 20] {
        let mut raw = format!("{kind} {}\0", body.len()).into_bytes();
        raw.extend_from_slice(body);
        let mut hasher = Sha1::new();
        hasher.update(&raw);
        let digest = hasher.finalize();
        let mut sha = [0u8; 20];
        sha.copy_from_slice(&digest);
        let hex = sha_bytes_to_hex(&sha);
        let obj_dir = git_dir.join("objects").join(&hex[..2]);
        fs::create_dir_all(&obj_dir).unwrap();
        let mut enc = ZlibEncoder::new(Vec::new(), Compression::fast());
        enc.write_all(&raw).unwrap();
        let compressed = enc.finish().unwrap();
        fs::write(obj_dir.join(&hex[2..]), compressed).unwrap();
        sha
    }

    #[test]
    fn test_git_engine_index_and_loose_blob() {
        let nanos = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_nanos();
        let ws = std::env::temp_dir().join(format!("qc_git_test_{nanos}"));
        let git_dir = ws.join(".git");
        fs::create_dir_all(git_dir.join("refs/heads")).unwrap();
        fs::write(git_dir.join("HEAD"), "ref: refs/heads/main\n").unwrap();
        fs::write(
            git_dir.join("config"),
            "[user]\n\tname = Tester\n\temail = test@example.com\n[remote \"origin\"]\n\turl = https://github.com/a/b.git\n",
        )
        .unwrap();

        let blob_bytes = b"hello rust git\n";
        let blob_sha = write_loose_obj(&git_dir, "blob", blob_bytes);
        let mut tree_body = Vec::new();
        tree_body.extend_from_slice(b"100644 hello.txt\0");
        tree_body.extend_from_slice(&blob_sha);
        let tree_sha = write_loose_obj(&git_dir, "tree", &tree_body);
        let commit_body = format!(
            "tree {}\nauthor Tester <test@example.com> 1700000000 +0000\ncommitter Tester <test@example.com> 1700000000 +0000\n\nInitial commit\n",
            sha_bytes_to_hex(&tree_sha)
        );
        let commit_sha = write_loose_obj(&git_dir, "commit", commit_body.as_bytes());
        fs::write(
            git_dir.join("refs/heads/main"),
            format!("{}\n", sha_bytes_to_hex(&commit_sha)),
        )
        .unwrap();

        // Write a modified file + an untracked file
        fs::write(ws.join("hello.txt"), "hello modified\n").unwrap();
        fs::write(ws.join("new_file.txt"), "untracked\n").unwrap();

        // Build minimal v2 DIRC index with 1 entry for hello.txt pointing to original blob_sha
        let mut idx = Vec::new();
        idx.extend_from_slice(b"DIRC");
        idx.extend_from_slice(&2u32.to_be_bytes());
        idx.extend_from_slice(&1u32.to_be_bytes());
        let entry_start = idx.len();
        idx.extend_from_slice(&[0u8; 36]);
        idx.extend_from_slice(&(blob_bytes.len() as u32).to_be_bytes());
        idx.extend_from_slice(&blob_sha);
        idx.extend_from_slice(&(9u16).to_be_bytes()); // len("hello.txt") = 9
        idx.extend_from_slice(b"hello.txt\0");
        while (idx.len() - entry_start) % 8 != 0 {
            idx.push(0);
        }
        fs::write(git_dir.join("index"), idx).unwrap();

        let st = run_git_status_full(&ws.to_string_lossy());
        assert!(st.ok && st.is_repo && st.index_parsed);
        assert_eq!(st.branch, "main");
        assert_eq!(st.modified, vec!["hello.txt"]);
        assert_eq!(st.untracked, vec!["new_file.txt"]);
        assert_eq!(st.recent_commits.len(), 1);
        assert_eq!(st.recent_commits[0].message, "Initial commit");

        let blob = run_git_head_blob(GitHeadBlobRequest {
            workspace: ws.to_string_lossy().to_string(),
            rel_path: "hello.txt".into(),
        });
        assert!(blob.ok && blob.found && !blob.is_binary);
        assert_eq!(blob.content.as_deref(), Some("hello rust git\n"));

        let _ = fs::remove_dir_all(&ws);
    }
}

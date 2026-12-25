use std::collections::HashSet;
use std::fs::{self, File};
use std::io::{self, BufReader, Cursor, Read};
use std::path::{Component, Path, PathBuf};
use std::time::UNIX_EPOCH;

use flate2::read::GzDecoder;
use serde::{Deserialize, Serialize};
use sha1::Sha1;
use sha2::{Digest, Sha256};
use tar::Archive as TarArchive;
use zip::write::SimpleFileOptions;
use zip::{CompressionMethod, ZipArchive, ZipWriter};

#[derive(Debug, Deserialize)]
pub struct ListDirRequest {
    pub path: String,
    #[serde(default = "default_sort_by")]
    pub sort_by: String, // "name" | "size" | "date"
    #[serde(default = "default_true")]
    pub include_hidden: bool,
}

fn default_sort_by() -> String {
    "name".to_string()
}

fn default_true() -> bool {
    true
}

#[derive(Debug, Serialize)]
pub struct DirEntryOut {
    pub name: String,
    pub path: String,
    pub is_dir: bool,
    pub size: u64,
    pub modified_ms: u64,
}

#[derive(Debug, Serialize)]
pub struct ListDirResponse {
    pub ok: bool,
    pub entries: Vec<DirEntryOut>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn run_list_dir(req: ListDirRequest) -> ListDirResponse {
    let dir = Path::new(&req.path);
    if !dir.exists() || !dir.is_dir() {
        return ListDirResponse {
            ok: false,
            entries: Vec::new(),
            error: Some(format!("Directory does not exist: {}", req.path)),
        };
    }

    let rd = match fs::read_dir(dir) {
        Ok(r) => r,
        Err(e) => {
            return ListDirResponse {
                ok: false,
                entries: Vec::new(),
                error: Some(format!("Failed to list directory: {e}")),
            };
        }
    };

    let mut entries = Vec::new();
    for item in rd.flatten() {
        let path = item.path();
        let name = item.file_name().to_string_lossy().to_string();
        if !req.include_hidden && name.starts_with('.') {
            continue;
        }
        let meta = item.metadata().ok();
        let is_dir = meta.as_ref().map(|m| m.is_dir()).unwrap_or(false);
        let size = if is_dir {
            0
        } else {
            meta.as_ref().map(|m| m.len()).unwrap_or(0)
        };
        let modified_ms = meta
            .as_ref()
            .and_then(|m| m.modified().ok())
            .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
            .map(|d| d.as_millis() as u64)
            .unwrap_or(0);

        entries.push(DirEntryOut {
            name,
            path: path.to_string_lossy().to_string(),
            is_dir,
            size,
            modified_ms,
        });
    }

    let sort_mode = req.sort_by.as_str();
    entries.sort_by(|a, b| {
        if a.is_dir != b.is_dir {
            return if a.is_dir {
                std::cmp::Ordering::Less
            } else {
                std::cmp::Ordering::Greater
            };
        }
        match sort_mode {
            "size" => b.size.cmp(&a.size),
            "date" => b.modified_ms.cmp(&a.modified_ms),
            _ => a.name.to_lowercase().cmp(&b.name.to_lowercase()),
        }
    });

    ListDirResponse {
        ok: true,
        entries,
        error: None,
    }
}

#[derive(Debug, Deserialize)]
pub struct ZipCreateRequest {
    pub sources: Vec<String>,
    pub output_zip: String,
    #[serde(default)]
    pub base_dir: Option<String>,
    #[serde(default)]
    pub exclude_dirs: Vec<String>,
    #[serde(default)]
    pub exclude_rel_paths: Vec<String>,
    #[serde(default)]
    pub max_single_file_bytes: Option<u64>,
    #[serde(default)]
    pub compression_level: Option<i64>,
}

#[derive(Debug, Serialize)]
pub struct ZipCreateResponse {
    pub ok: bool,
    pub zip_path: String,
    pub file_count: usize,
    pub source_bytes: u64,
    pub zip_bytes: u64,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

fn rel_unix_path(path: &Path, base: &Path) -> Option<String> {
    let rel = path.strip_prefix(base).ok()?;
    let mut parts = Vec::new();
    for comp in rel.components() {
        if let Component::Normal(os) = comp {
            parts.push(os.to_string_lossy().to_string());
        }
    }
    if parts.is_empty() {
        None
    } else {
        Some(parts.join("/"))
    }
}

fn add_dir_to_zip(
    zip: &mut ZipWriter<File>,
    dir: &Path,
    base: &Path,
    options: SimpleFileOptions,
    exclude_dirs: &HashSet<String>,
    exclude_rel_paths: &HashSet<String>,
    max_file_bytes: u64,
    out_zip_canon: Option<&Path>,
    file_count: &mut usize,
    source_bytes: &mut u64,
) -> Result<(), String> {
    let rd = match fs::read_dir(dir) {
        Ok(r) => r,
        Err(_) => return Ok(()),
    };
    for entry in rd.flatten() {
        let path = entry.path();
        if let Some(canon_out) = out_zip_canon {
            if let Ok(canon_cur) = fs::canonicalize(&path) {
                if canon_cur == canon_out {
                    continue;
                }
            }
        }
        let Ok(ft) = entry.file_type() else { continue };
        if ft.is_symlink() {
            continue;
        }
        let name = entry.file_name().to_string_lossy().to_string();
        let rel = match rel_unix_path(&path, base) {
            Some(r) => r,
            None => continue,
        };
        if ft.is_dir() {
            if exclude_dirs.contains(&name) || exclude_rel_paths.contains(&rel) {
                continue;
            }
            add_dir_to_zip(
                zip,
                &path,
                base,
                options,
                exclude_dirs,
                exclude_rel_paths,
                max_file_bytes,
                out_zip_canon,
                file_count,
                source_bytes,
            )?;
        } else if ft.is_file() {
            if exclude_rel_paths.contains(&rel) {
                continue;
            }
            let Ok(meta) = entry.metadata() else { continue };
            let sz = meta.len();
            if max_file_bytes > 0 && sz > max_file_bytes {
                continue;
            }
            let Ok(mut f) = File::open(&path) else { continue };
            zip.start_file(rel.as_str(), options)
                .map_err(|e| format!("zip start_file {rel}: {e}"))?;
            let copied = io::copy(&mut f, zip).map_err(|e| format!("zip copy {rel}: {e}"))?;
            *file_count += 1;
            *source_bytes = source_bytes.saturating_add(copied);
        }
    }
    Ok(())
}

pub fn run_zip_create(req: ZipCreateRequest) -> ZipCreateResponse {
    let out_path = PathBuf::from(&req.output_zip);
    if let Some(parent) = out_path.parent() {
        if let Err(e) = fs::create_dir_all(parent) {
            return ZipCreateResponse {
                ok: false,
                zip_path: req.output_zip,
                file_count: 0,
                source_bytes: 0,
                zip_bytes: 0,
                error: Some(format!("create parent dir failed: {e}")),
            };
        }
    }

    let out_file = match File::create(&out_path) {
        Ok(f) => f,
        Err(e) => {
            return ZipCreateResponse {
                ok: false,
                zip_path: req.output_zip,
                file_count: 0,
                source_bytes: 0,
                zip_bytes: 0,
                error: Some(format!("create zip file failed: {e}")),
            };
        }
    };
    let out_canon = fs::canonicalize(&out_path).ok();

    let level = req.compression_level.unwrap_or(5).clamp(1, 9);
    let options = SimpleFileOptions::default()
        .compression_method(CompressionMethod::Deflated)
        .compression_level(Some(level));

    let exclude_dirs: HashSet<String> = req.exclude_dirs.into_iter().collect();
    let exclude_rel: HashSet<String> = req
        .exclude_rel_paths
        .into_iter()
        .map(|s| s.replace('\\', "/").trim_matches('/').to_string())
        .collect();
    let max_bytes = req.max_single_file_bytes.unwrap_or(0);

    let mut zip = ZipWriter::new(out_file);
    let mut file_count = 0usize;
    let mut source_bytes = 0u64;

    for src in &req.sources {
        let src_path = Path::new(src);
        if !src_path.exists() {
            continue;
        }
        let base: PathBuf = if let Some(ref b) = req.base_dir {
            PathBuf::from(b)
        } else if src_path.is_dir() {
            src_path
                .parent()
                .map(|p| p.to_path_buf())
                .unwrap_or_else(|| src_path.to_path_buf())
        } else {
            src_path
                .parent()
                .map(|p| p.to_path_buf())
                .unwrap_or_else(|| PathBuf::from("."))
        };

        if src_path.is_dir() {
            if let Err(e) = add_dir_to_zip(
                &mut zip,
                src_path,
                &base,
                options,
                &exclude_dirs,
                &exclude_rel,
                max_bytes,
                out_canon.as_deref(),
                &mut file_count,
                &mut source_bytes,
            ) {
                return ZipCreateResponse {
                    ok: false,
                    zip_path: req.output_zip,
                    file_count,
                    source_bytes,
                    zip_bytes: 0,
                    error: Some(e),
                };
            }
        } else if src_path.is_file() {
            let rel = rel_unix_path(src_path, &base).unwrap_or_else(|| {
                src_path
                    .file_name()
                    .map(|n| n.to_string_lossy().to_string())
                    .unwrap_or_else(|| "file".to_string())
            });
            let Ok(meta) = fs::metadata(src_path) else {
                continue;
            };
            if max_bytes > 0 && meta.len() > max_bytes {
                continue;
            }
            let Ok(mut f) = File::open(src_path) else {
                continue;
            };
            if let Err(e) = zip.start_file(rel.as_str(), options) {
                return ZipCreateResponse {
                    ok: false,
                    zip_path: req.output_zip,
                    file_count,
                    source_bytes,
                    zip_bytes: 0,
                    error: Some(format!("zip start_file {rel}: {e}")),
                };
            }
            match io::copy(&mut f, &mut zip) {
                Ok(copied) => {
                    file_count += 1;
                    source_bytes = source_bytes.saturating_add(copied);
                }
                Err(e) => {
                    return ZipCreateResponse {
                        ok: false,
                        zip_path: req.output_zip,
                        file_count,
                        source_bytes,
                        zip_bytes: 0,
                        error: Some(format!("zip copy {rel}: {e}")),
                    };
                }
            }
        }
    }

    if let Err(e) = zip.finish() {
        return ZipCreateResponse {
            ok: false,
            zip_path: req.output_zip,
            file_count,
            source_bytes,
            zip_bytes: 0,
            error: Some(format!("zip finish failed: {e}")),
        };
    }

    let zip_bytes = fs::metadata(&out_path).map(|m| m.len()).unwrap_or(0);
    ZipCreateResponse {
        ok: true,
        zip_path: req.output_zip,
        file_count,
        source_bytes,
        zip_bytes,
        error: None,
    }
}

#[derive(Debug, Deserialize)]
pub struct ZipExtractRequest {
    pub zip_path: String,
    pub target_dir: String,
    #[serde(default)]
    pub strip_single_root_if_matches: Vec<String>,
}

#[derive(Debug, Serialize)]
pub struct ZipExtractResponse {
    pub ok: bool,
    pub extracted_files: usize,
    pub extracted_bytes: u64,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub stripped_root: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

fn safe_rel_path(raw: &str) -> Option<PathBuf> {
    let cleaned = raw.replace('\\', "/");
    let mut out = PathBuf::new();
    for seg in cleaned.split('/') {
        if seg.is_empty() || seg == "." {
            continue;
        }
        if seg == ".." || seg.contains(':') {
            return None;
        }
        out.push(seg);
    }
    if out.as_os_str().is_empty() {
        None
    } else {
        Some(out)
    }
}

pub fn run_zip_extract(req: ZipExtractRequest) -> ZipExtractResponse {
    let file = match File::open(&req.zip_path) {
        Ok(f) => f,
        Err(e) => {
            return ZipExtractResponse {
                ok: false,
                extracted_files: 0,
                extracted_bytes: 0,
                stripped_root: None,
                error: Some(format!("open zip failed: {e}")),
            };
        }
    };
    let mut archive = match ZipArchive::new(file) {
        Ok(a) => a,
        Err(e) => {
            return ZipExtractResponse {
                ok: false,
                extracted_files: 0,
                extracted_bytes: 0,
                stripped_root: None,
                error: Some(format!("invalid zip archive: {e}")),
            };
        }
    };

    let target_root = PathBuf::from(&req.target_dir);
    if let Err(e) = fs::create_dir_all(&target_root) {
        return ZipExtractResponse {
            ok: false,
            extracted_files: 0,
            extracted_bytes: 0,
            stripped_root: None,
            error: Some(format!("create target_dir failed: {e}")),
        };
    }

    // Optional single-root strip detection (for seamless explorer extraction)
    let mut stripped_root: Option<String> = None;
    if !req.strip_single_root_if_matches.is_empty() {
        let mut common_root: Option<String> = None;
        let mut uniform = true;
        for i in 0..archive.len() {
            let Ok(entry) = archive.by_index(i) else {
                continue;
            };
            let cleaned = entry.name().replace('\\', "/");
            let first = cleaned
                .split('/')
                .find(|s| !s.is_empty() && *s != ".");
            let Some(root) = first else { continue };
            match &common_root {
                None => common_root = Some(root.to_string()),
                Some(prev) if prev != root => {
                    uniform = false;
                    break;
                }
                _ => {}
            }
        }
        if uniform {
            if let Some(root) = common_root {
                if req.strip_single_root_if_matches.iter().any(|m| m == &root) {
                    stripped_root = Some(root);
                }
            }
        }
    }

    let mut extracted_files = 0usize;
    let mut extracted_bytes = 0u64;

    for i in 0..archive.len() {
        let mut entry = match archive.by_index(i) {
            Ok(e) => e,
            Err(_) => continue,
        };
        let mut rel_str = entry.name().replace('\\', "/");
        if let Some(ref root) = stripped_root {
            let prefix = format!("{root}/");
            if let Some(rest) = rel_str.strip_prefix(&prefix) {
                rel_str = rest.to_string();
            } else if rel_str == *root {
                continue;
            }
        }
        let Some(rel_path) = safe_rel_path(&rel_str) else {
            continue;
        };
        let dest = target_root.join(&rel_path);
        if entry.is_dir() || rel_str.ends_with('/') {
            let _ = fs::create_dir_all(&dest);
        } else {
            if let Some(parent) = dest.parent() {
                if let Err(e) = fs::create_dir_all(parent) {
                    return ZipExtractResponse {
                        ok: false,
                        extracted_files,
                        extracted_bytes,
                        stripped_root,
                        error: Some(format!("mkdir failed: {e}")),
                    };
                }
            }
            let mut out = match File::create(&dest) {
                Ok(f) => f,
                Err(e) => {
                    return ZipExtractResponse {
                        ok: false,
                        extracted_files,
                        extracted_bytes,
                        stripped_root,
                        error: Some(format!("create file failed: {e}")),
                    };
                }
            };
            match io::copy(&mut entry, &mut out) {
                Ok(n) => {
                    extracted_files += 1;
                    extracted_bytes = extracted_bytes.saturating_add(n);
                }
                Err(e) => {
                    return ZipExtractResponse {
                        ok: false,
                        extracted_files,
                        extracted_bytes,
                        stripped_root,
                        error: Some(format!("extract copy failed: {e}")),
                    };
                }
            }
        }
    }

    ZipExtractResponse {
        ok: true,
        extracted_files,
        extracted_bytes,
        stripped_root,
        error: None,
    }
}

#[derive(Debug, Deserialize)]
pub struct TarExtractRequest {
    pub archive_path: String,
    pub target_dir: String,
    #[serde(default)]
    pub gzip: Option<bool>,
}

#[derive(Debug, Serialize)]
pub struct TarExtractResponse {
    pub ok: bool,
    pub extracted_files: usize,
    pub extracted_bytes: u64,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

fn unpack_tar_reader<R: Read>(reader: R, target_root: &Path) -> Result<(usize, u64), String> {
    let mut tar = TarArchive::new(reader);
    let entries = tar.entries().map_err(|e| format!("tar entries failed: {e}"))?;
    let mut files = 0usize;
    let mut bytes = 0u64;
    for entry_res in entries {
        let mut entry = entry_res.map_err(|e| format!("tar entry failed: {e}"))?;
        let raw_path = entry
            .path()
            .map_err(|e| format!("tar path failed: {e}"))?
            .to_string_lossy()
            .to_string();
        let Some(rel) = safe_rel_path(&raw_path) else {
            continue;
        };
        let dest = target_root.join(&rel);
        let etype = entry.header().entry_type();
        if etype.is_dir() {
            fs::create_dir_all(&dest).map_err(|e| format!("mkdir failed: {e}"))?;
        } else if etype.is_file() {
            if let Some(parent) = dest.parent() {
                fs::create_dir_all(parent).map_err(|e| format!("mkdir failed: {e}"))?;
            }
            let mut out = File::create(&dest).map_err(|e| format!("create failed: {e}"))?;
            let n = io::copy(&mut entry, &mut out).map_err(|e| format!("copy failed: {e}"))?;
            files += 1;
            bytes = bytes.saturating_add(n);
        }
    }
    Ok((files, bytes))
}

pub fn run_tar_extract(req: TarExtractRequest) -> TarExtractResponse {
    let target_root = PathBuf::from(&req.target_dir);
    if let Err(e) = fs::create_dir_all(&target_root) {
        return TarExtractResponse {
            ok: false,
            extracted_files: 0,
            extracted_bytes: 0,
            error: Some(format!("create target_dir failed: {e}")),
        };
    }
    let f = match File::open(&req.archive_path) {
        Ok(f) => f,
        Err(e) => {
            return TarExtractResponse {
                ok: false,
                extracted_files: 0,
                extracted_bytes: 0,
                error: Some(format!("open tar failed: {e}")),
            };
        }
    };
    let lower = req.archive_path.to_lowercase();
    let is_gz = req
        .gzip
        .unwrap_or_else(|| lower.ends_with(".gz") || lower.ends_with(".tgz"));
    let res = if is_gz {
        unpack_tar_reader(GzDecoder::new(f), &target_root)
    } else {
        unpack_tar_reader(f, &target_root)
    };
    match res {
        Ok((extracted_files, extracted_bytes)) => TarExtractResponse {
            ok: true,
            extracted_files,
            extracted_bytes,
            error: None,
        },
        Err(e) => TarExtractResponse {
            ok: false,
            extracted_files: 0,
            extracted_bytes: 0,
            error: Some(e),
        },
    }
}

#[derive(Debug, Serialize)]
pub struct Sha256FileResponse {
    pub ok: bool,
    pub sha256: String,
    pub bytes: u64,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn run_sha256_file(file_path: &str) -> Sha256FileResponse {
    let mut f = match File::open(file_path) {
        Ok(f) => f,
        Err(e) => {
            return Sha256FileResponse {
                ok: false,
                sha256: String::new(),
                bytes: 0,
                error: Some(format!("open failed: {e}")),
            };
        }
    };
    let mut hasher = Sha256::new();
    let mut buf = [0u8; 65536];
    let mut total = 0u64;
    loop {
        match f.read(&mut buf) {
            Ok(0) => break,
            Ok(n) => {
                hasher.update(&buf[..n]);
                total = total.saturating_add(n as u64);
            }
            Err(e) => {
                return Sha256FileResponse {
                    ok: false,
                    sha256: String::new(),
                    bytes: total,
                    error: Some(format!("read failed: {e}")),
                };
            }
        }
    }
    let digest = hasher.finalize();
    let mut hex = String::with_capacity(64);
    for b in digest {
        use std::fmt::Write as _;
        let _ = write!(&mut hex, "{b:02x}");
    }
    Sha256FileResponse {
        ok: true,
        sha256: hex,
        bytes: total,
        error: None,
    }
}

// ── Stage 2 Additions: ZIP List/Entry Read, Pure-Rust XZ/DEB, Text Hashes ──

const B64_TABLE: &[u8; 64] =
    b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

fn encode_base64(input: &[u8]) -> String {
    let mut out = String::with_capacity(((input.len() + 2) / 3) * 4);
    let mut i = 0;
    while i < input.len() {
        let b0 = input[i] as u32;
        let b1 = if i + 1 < input.len() { input[i + 1] as u32 } else { 0 };
        let b2 = if i + 2 < input.len() { input[i + 2] as u32 } else { 0 };
        let triple = (b0 << 16) | (b1 << 8) | b2;
        out.push(B64_TABLE[((triple >> 18) & 0x3F) as usize] as char);
        out.push(B64_TABLE[((triple >> 12) & 0x3F) as usize] as char);
        if i + 1 < input.len() {
            out.push(B64_TABLE[((triple >> 6) & 0x3F) as usize] as char);
        } else {
            out.push('=');
        }
        if i + 2 < input.len() {
            out.push(B64_TABLE[(triple & 0x3F) as usize] as char);
        } else {
            out.push('=');
        }
        i += 3;
    }
    out
}

#[derive(Debug, Serialize)]
pub struct ZipEntryInfo {
    pub name: String,
    pub size: u64,
    pub compressed_size: u64,
    pub is_dir: bool,
}

#[derive(Debug, Serialize)]
pub struct ZipListResponse {
    pub ok: bool,
    pub entries: Vec<ZipEntryInfo>,
    pub total_uncompressed: u64,
    pub archive_bytes: u64,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn run_zip_list(zip_path: &str) -> ZipListResponse {
    let archive_bytes = fs::metadata(zip_path).map(|m| m.len()).unwrap_or(0);
    let file = match File::open(zip_path) {
        Ok(f) => f,
        Err(e) => {
            return ZipListResponse {
                ok: false,
                entries: Vec::new(),
                total_uncompressed: 0,
                archive_bytes,
                error: Some(format!("open zip failed: {e}")),
            };
        }
    };
    let mut archive = match ZipArchive::new(file) {
        Ok(a) => a,
        Err(e) => {
            return ZipListResponse {
                ok: false,
                entries: Vec::new(),
                total_uncompressed: 0,
                archive_bytes,
                error: Some(format!("invalid zip archive: {e}")),
            };
        }
    };

    let mut entries = Vec::with_capacity(archive.len());
    let mut total_uncompressed = 0u64;
    for i in 0..archive.len() {
        let Ok(e) = archive.by_index(i) else { continue };
        let is_dir = e.is_dir() || e.name().ends_with('/');
        let sz = e.size();
        if !is_dir {
            total_uncompressed = total_uncompressed.saturating_add(sz);
        }
        entries.push(ZipEntryInfo {
            name: e.name().to_string(),
            size: sz,
            compressed_size: e.compressed_size(),
            is_dir,
        });
    }

    ZipListResponse {
        ok: true,
        entries,
        total_uncompressed,
        archive_bytes,
        error: None,
    }
}

#[derive(Debug, Deserialize)]
pub struct ZipReadEntryRequest {
    pub zip_path: String,
    pub entry_name: String,
    #[serde(default = "default_max_entry_bytes")]
    pub max_bytes: usize,
}

fn default_max_entry_bytes() -> usize {
    8 * 1024 * 1024
}

#[derive(Debug, Serialize)]
pub struct ZipReadEntryResponse {
    pub ok: bool,
    pub base64: String,
    pub bytes: usize,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn run_zip_read_entry(req: ZipReadEntryRequest) -> ZipReadEntryResponse {
    let file = match File::open(&req.zip_path) {
        Ok(f) => f,
        Err(e) => {
            return ZipReadEntryResponse {
                ok: false,
                base64: String::new(),
                bytes: 0,
                error: Some(format!("open zip failed: {e}")),
            };
        }
    };
    let mut archive = match ZipArchive::new(file) {
        Ok(a) => a,
        Err(e) => {
            return ZipReadEntryResponse {
                ok: false,
                base64: String::new(),
                bytes: 0,
                error: Some(format!("invalid zip: {e}")),
            };
        }
    };
    let mut entry = match archive.by_name(&req.entry_name) {
        Ok(e) => e,
        Err(e) => {
            return ZipReadEntryResponse {
                ok: false,
                base64: String::new(),
                bytes: 0,
                error: Some(format!("entry not found: {e}")),
            };
        }
    };

    let limit = req.max_bytes.clamp(1024, 32 * 1024 * 1024);
    let mut buf = Vec::new();
    let mut limited = entry.by_ref().take(limit as u64);
    if let Err(e) = limited.read_to_end(&mut buf) {
        return ZipReadEntryResponse {
            ok: false,
            base64: String::new(),
            bytes: 0,
            error: Some(format!("read entry failed: {e}")),
        };
    }

    let len = buf.len();
    ZipReadEntryResponse {
        ok: true,
        base64: encode_base64(&buf),
        bytes: len,
        error: None,
    }
}

#[derive(Debug, Deserialize)]
pub struct TarXzExtractRequest {
    pub archive_path: String,
    pub target_dir: String,
    /// Optional prefix filter (e.g. `"lib/"`); entries outside are skipped.
    #[serde(default)]
    pub prefix_filter: Option<String>,
    /// Optional prefix prepended to each matching path (e.g. `"usr/"` for usrmerge rootfs).
    #[serde(default)]
    pub prepend_prefix: Option<String>,
    /// If true, parses Debian `.deb` `ar` container to locate `data.tar.xz` / `data.tar.gz`.
    #[serde(default)]
    pub is_deb: bool,
}

#[derive(Debug, Serialize)]
pub struct TarXzExtractResponse {
    pub ok: bool,
    pub extracted_entries: usize,
    pub extracted_bytes: u64,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

fn extract_deb_data_member(deb: &[u8]) -> Result<(&[u8], bool), String> {
    if deb.len() < 8 || &deb[..8] != b"!<arch>\n" {
        return Err("Not a valid Debian ar archive".into());
    }
    let mut pos = 8usize;
    while pos + 60 <= deb.len() {
        let name = String::from_utf8_lossy(&deb[pos..pos + 16]).trim().to_string();
        let size_str = String::from_utf8_lossy(&deb[pos + 48..pos + 58]).trim().to_string();
        let size: usize = size_str
            .parse()
            .map_err(|_| format!("Invalid ar member size: {size_str}"))?;
        pos += 60;
        if pos + size > deb.len() {
            return Err("Truncated ar member".into());
        }
        if name.starts_with("data.tar.xz") {
            return Ok((&deb[pos..pos + size], true));
        }
        if name.starts_with("data.tar.gz") {
            return Ok((&deb[pos..pos + size], false));
        }
        pos += size + (size & 1);
    }
    Err("data.tar.xz/gz not found in .deb archive".into())
}

pub fn run_tar_xz_extract(req: TarXzExtractRequest) -> TarXzExtractResponse {
    let err = |msg: String| TarXzExtractResponse {
        ok: false,
        extracted_entries: 0,
        extracted_bytes: 0,
        error: Some(msg),
    };

    let raw = match fs::read(&req.archive_path) {
        Ok(b) => b,
        Err(e) => return err(format!("read archive failed: {e}")),
    };

    let tar_bytes: Vec<u8> = if req.is_deb {
        let (member, is_xz) = match extract_deb_data_member(&raw) {
            Ok(m) => m,
            Err(e) => return err(e),
        };
        if is_xz {
            let mut out = Vec::new();
            let mut reader = BufReader::new(Cursor::new(member));
            if let Err(e) = lzma_rs::xz_decompress(&mut reader, &mut out) {
                return err(format!("xz decompress failed: {e}"));
            }
            out
        } else {
            let mut out = Vec::new();
            let mut gz = GzDecoder::new(Cursor::new(member));
            if let Err(e) = gz.read_to_end(&mut out) {
                return err(format!("gz decompress failed: {e}"));
            }
            out
        }
    } else {
        let mut out = Vec::new();
        let mut reader = BufReader::new(Cursor::new(raw.as_slice()));
        if let Err(e) = lzma_rs::xz_decompress(&mut reader, &mut out) {
            return err(format!("xz decompress failed: {e}"));
        }
        out
    };

    let target_root = PathBuf::from(&req.target_dir);
    if let Err(e) = fs::create_dir_all(&target_root) {
        return err(format!("create target_dir failed: {e}"));
    }

    let mut tar = TarArchive::new(Cursor::new(tar_bytes));
    let entries = match tar.entries() {
        Ok(e) => e,
        Err(e) => return err(format!("tar entries failed: {e}")),
    };

    let mut count = 0usize;
    let mut total_bytes = 0u64;

    for entry_res in entries {
        let mut entry = match entry_res {
            Ok(e) => e,
            Err(e) => return err(format!("tar entry failed: {e}")),
        };
        let raw_path = match entry.path() {
            Ok(p) => p.to_string_lossy().replace('\\', "/"),
            Err(_) => continue,
        };
        let mut rel = raw_path.trim_start_matches("./").to_string();
        if rel.is_empty() || rel.contains("..") {
            continue;
        }
        if let Some(ref filter) = req.prefix_filter {
            if !rel.starts_with(filter.as_str()) {
                continue;
            }
        }
        if let Some(ref pre) = req.prepend_prefix {
            rel = format!("{pre}{rel}");
        }
        let Some(safe_rel) = safe_rel_path(&rel) else {
            continue;
        };
        let dest = target_root.join(&safe_rel);
        let etype = entry.header().entry_type();

        if etype.is_dir() {
            let _ = fs::create_dir_all(&dest);
        } else if etype.is_symlink() {
            if let Some(parent) = dest.parent() {
                let _ = fs::create_dir_all(parent);
            }
            if let Ok(Some(link_target)) = entry.link_name() {
                let _ = fs::remove_file(&dest);
                #[cfg(unix)]
                {
                    let _ = std::os::unix::fs::symlink(link_target.as_ref(), &dest);
                }
                count += 1;
            }
        } else if etype.is_file() {
            if let Some(parent) = dest.parent() {
                if let Err(e) = fs::create_dir_all(parent) {
                    return err(format!("mkdir failed: {e}"));
                }
            }
            if dest.symlink_metadata().map(|m| m.file_type().is_symlink()).unwrap_or(false) {
                let _ = fs::remove_file(&dest);
            }
            let mode = entry.header().mode().unwrap_or(0o644);
            let mut out = match File::create(&dest) {
                Ok(f) => f,
                Err(e) => return err(format!("create failed: {e}")),
            };
            match io::copy(&mut entry, &mut out) {
                Ok(n) => {
                    total_bytes = total_bytes.saturating_add(n);
                    count += 1;
                }
                Err(e) => return err(format!("copy failed: {e}")),
            }
            #[cfg(unix)]
            {
                use std::os::unix::fs::PermissionsExt;
                let perm = if (mode & 0o100) != 0 { 0o755 } else { 0o644 };
                let _ = fs::set_permissions(&dest, fs::Permissions::from_mode(perm));
            }
            #[cfg(not(unix))]
            let _ = mode;
        }
    }

    TarXzExtractResponse {
        ok: true,
        extracted_entries: count,
        extracted_bytes: total_bytes,
        error: None,
    }
}

/// Pure-Rust zero-dependency RFC 1321 MD5 implementation (avoids extra crate weight).
fn md5_hex(data: &[u8]) -> String {
    const S: [u32; 64] = [
        7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22,
        5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20,
        4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23,
        6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21,
    ];
    const K: [u32; 64] = [
        0xd76aa478, 0xe8c7b756, 0x242070db, 0xc1bdceee, 0xf57c0faf, 0x4787c62a, 0xa8304613, 0xfd469501,
        0x698098d8, 0x8b44f7af, 0xffff5bb1, 0x895cd7be, 0x6b901122, 0xfd987193, 0xa679438e, 0x49b40821,
        0xf61e2562, 0xc040b340, 0x265e5a51, 0xe9b6c7aa, 0xd62f105d, 0x02441453, 0xd8a1e681, 0xe7d3fbc8,
        0x21e1cde6, 0xc33707d6, 0xf4d50d87, 0x455a14ed, 0xa9e3e905, 0xfcefa3f8, 0x676f02d9, 0x8d2a4c8a,
        0xfffa3942, 0x8771f681, 0x6d9d6122, 0xfde5380c, 0xa4beea44, 0x4bdecfa9, 0xf6bb4b60, 0xbebfbc70,
        0x289b7ec6, 0xeaa127fa, 0xd4ef3085, 0x04881d05, 0xd9d4d039, 0xe6db99e5, 0x1fa27cf8, 0xc4ac5665,
        0xf4292244, 0x432aff97, 0xab9423a7, 0xfc93a039, 0x655b59c3, 0x8f0ccc92, 0xffeff47d, 0x85845dd1,
        0x6fa87e4f, 0xfe2ce6e0, 0xa3014314, 0x4e0811a1, 0xf7537e82, 0xbd3af235, 0x2ad7d2bb, 0xeb86d391,
    ];

    let bit_len = (data.len() as u64).wrapping_mul(8);
    let mut msg = data.to_vec();
    msg.push(0x80);
    while (msg.len() % 64) != 56 {
        msg.push(0);
    }
    msg.extend_from_slice(&bit_len.to_le_bytes());

    let mut a0: u32 = 0x67452301;
    let mut b0: u32 = 0xefcdab89;
    let mut c0: u32 = 0x98badcfe;
    let mut d0: u32 = 0x10325476;

    for chunk in msg.chunks_exact(64) {
        let mut m = [0u32; 16];
        for (i, w) in m.iter_mut().enumerate() {
            *w = u32::from_le_bytes([
                chunk[i * 4],
                chunk[i * 4 + 1],
                chunk[i * 4 + 2],
                chunk[i * 4 + 3],
            ]);
        }
        let (mut a, mut b, mut c, mut d) = (a0, b0, c0, d0);
        for i in 0..64 {
            let (f, g) = match i {
                0..=15 => ((b & c) | ((!b) & d), i),
                16..=31 => ((d & b) | ((!d) & c), (5 * i + 1) % 16),
                32..=47 => (b ^ c ^ d, (3 * i + 5) % 16),
                _ => (c ^ (b | (!d)), (7 * i) % 16),
            };
            let f = f.wrapping_add(a).wrapping_add(K[i]).wrapping_add(m[g]);
            a = d;
            d = c;
            c = b;
            b = b.wrapping_add(f.rotate_left(S[i]));
        }
        a0 = a0.wrapping_add(a);
        b0 = b0.wrapping_add(b);
        c0 = c0.wrapping_add(c);
        d0 = d0.wrapping_add(d);
    }

    let mut out = String::with_capacity(32);
    for w in [a0, b0, c0, d0] {
        for b in w.to_le_bytes() {
            use std::fmt::Write as _;
            let _ = write!(&mut out, "{b:02x}");
        }
    }
    out
}

#[derive(Debug, Serialize)]
pub struct HashTextResponse {
    pub ok: bool,
    pub md5: String,
    pub sha1: String,
    pub sha256: String,
}

pub fn run_hash_text(text: &str) -> HashTextResponse {
    let bytes = text.as_bytes();
    let md5 = md5_hex(bytes);

    let mut s1 = Sha1::new();
    s1.update(bytes);
    let mut sha1_hex = String::with_capacity(40);
    for b in s1.finalize() {
        use std::fmt::Write as _;
        let _ = write!(&mut sha1_hex, "{b:02x}");
    }

    let mut s256 = Sha256::new();
    s256.update(bytes);
    let mut sha256_hex = String::with_capacity(64);
    for b in s256.finalize() {
        use std::fmt::Write as _;
        let _ = write!(&mut sha256_hex, "{b:02x}");
    }

    HashTextResponse {
        ok: true,
        md5,
        sha1: sha1_hex,
        sha256: sha256_hex,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::time::SystemTime;

    #[test]
    fn test_hash_text_rfc_vectors() {
        let r = run_hash_text("abc");
        assert!(r.ok);
        assert_eq!(r.md5, "900150983cd24fb0d6963f7d28e17f72");
        assert_eq!(r.sha1, "a9993e364706816aba3e25717850c26c9cd0d89d");
        assert_eq!(
            r.sha256,
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        );
    }

    #[test]
    fn test_list_dir_zip_roundtrip_and_sha256() {
        let nanos = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_nanos();
        let root = std::env::temp_dir().join(format!("qc_arch_test_{nanos}"));
        let src = root.join("src_proj");
        let sub = src.join("lib");
        let ignored = src.join("build");
        fs::create_dir_all(&sub).unwrap();
        fs::create_dir_all(&ignored).unwrap();
        fs::write(sub.join("main.dart"), "void main() {}\n").unwrap();
        fs::write(ignored.join("junk.bin"), "ignored").unwrap();

        let listed = run_list_dir(ListDirRequest {
            path: src.to_string_lossy().to_string(),
            sort_by: "name".into(),
            include_hidden: true,
        });
        assert!(listed.ok);
        assert_eq!(listed.entries.len(), 2);
        assert!(listed.entries[0].is_dir);

        let zip_path = root.join("backup.zip");
        let created = run_zip_create(ZipCreateRequest {
            sources: vec![src.to_string_lossy().to_string()],
            output_zip: zip_path.to_string_lossy().to_string(),
            base_dir: Some(src.to_string_lossy().to_string()),
            exclude_dirs: vec!["build".into()],
            exclude_rel_paths: vec![],
            max_single_file_bytes: Some(1024 * 1024),
            compression_level: Some(6),
        });
        assert!(created.ok, "{:?}", created.error);
        assert_eq!(created.file_count, 1);
        assert!(created.zip_bytes > 0);

        let out_dir = root.join("restored");
        let ext = run_zip_extract(ZipExtractRequest {
            zip_path: zip_path.to_string_lossy().to_string(),
            target_dir: out_dir.to_string_lossy().to_string(),
            strip_single_root_if_matches: vec![],
        });
        assert!(ext.ok, "{:?}", ext.error);
        assert_eq!(ext.extracted_files, 1);
        assert_eq!(
            fs::read_to_string(out_dir.join("lib/main.dart")).unwrap(),
            "void main() {}\n"
        );

        let hash = run_sha256_file(&out_dir.join("lib/main.dart").to_string_lossy());
        assert!(hash.ok);
        assert_eq!(hash.sha256.len(), 64);

        let _ = fs::remove_dir_all(&root);
    }
}

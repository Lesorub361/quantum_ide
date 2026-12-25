use std::fs;
use std::io::{Read, Write};
use std::path::{Path, PathBuf};
use std::time::{SystemTime, UNIX_EPOCH};

use flate2::read::ZlibDecoder;
use flate2::write::ZlibEncoder;
use flate2::Compression;
use serde::{Deserialize, Serialize};

const MAGIC: &[u8; 4] = b"QDB1";

#[derive(Debug, Deserialize)]
pub struct KvPutRequest {
    pub dir: String,
    pub key: String,
    pub value: String,
}

#[derive(Debug, Serialize)]
pub struct KvPutResponse {
    pub ok: bool,
    pub raw_bytes: usize,
    pub compressed_bytes: usize,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct KvGetRequest {
    pub dir: String,
    pub key: String,
}

#[derive(Debug, Serialize)]
pub struct KvGetResponse {
    pub ok: bool,
    pub found: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub value: Option<String>,
    pub compressed_bytes: usize,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct KvDeleteRequest {
    pub dir: String,
    pub key: String,
}

#[derive(Debug, Serialize)]
pub struct KvDeleteResponse {
    pub ok: bool,
    pub deleted: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct KvKeyEntry {
    pub key: String,
    pub bytes: u64,
    pub modified_ms: u64,
}

#[derive(Debug, Serialize)]
pub struct KvListResponse {
    pub ok: bool,
    pub keys: Vec<KvKeyEntry>,
    pub total_bytes: u64,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

fn sanitize_key(key: &str) -> String {
    let mut out = String::with_capacity(key.len().min(180));
    for ch in key.chars() {
        if ch.is_ascii_alphanumeric() || ch == '_' || ch == '-' || ch == '.' {
            out.push(ch);
        } else {
            out.push('_');
        }
        if out.len() >= 180 {
            break;
        }
    }
    let trimmed = out.trim_matches('.');
    if trimmed.is_empty() {
        "default".to_string()
    } else {
        trimmed.to_string()
    }
}

fn key_paths(dir: &str, key: &str) -> (PathBuf, PathBuf) {
    let safe = sanitize_key(key);
    let root = PathBuf::from(dir);
    let main_path = root.join(format!("{safe}.qdb"));
    let bak_path = root.join(format!("{safe}.qdb.bak"));
    (main_path, bak_path)
}

fn encode_payload(value: &str) -> Result<Vec<u8>, String> {
    let mut out = Vec::with_capacity((value.len() / 4).max(64));
    out.extend_from_slice(MAGIC);
    let mut encoder = ZlibEncoder::new(out, Compression::fast());
    encoder
        .write_all(value.as_bytes())
        .map_err(|e| format!("zlib write failed: {e}"))?;
    encoder
        .finish()
        .map_err(|e| format!("zlib finish failed: {e}"))
}

fn decode_file(path: &Path) -> Result<(String, usize), String> {
    let raw = fs::read(path).map_err(|e| format!("read failed: {e}"))?;
    let comp_len = raw.len();
    if raw.len() >= 4 && &raw[..4] == MAGIC {
        let mut decoder = ZlibDecoder::new(&raw[4..]);
        let mut s = String::new();
        decoder
            .read_to_string(&mut s)
            .map_err(|e| format!("zlib decode failed: {e}"))?;
        Ok((s, comp_len))
    } else {
        // Fallback: allow reading legacy plain UTF-8 files if present
        let s = String::from_utf8(raw).map_err(|e| format!("utf8 decode failed: {e}"))?;
        Ok((s, comp_len))
    }
}

pub fn run_kv_put(req: KvPutRequest) -> KvPutResponse {
    if req.dir.trim().is_empty() || req.key.trim().is_empty() {
        return KvPutResponse {
            ok: false,
            raw_bytes: 0,
            compressed_bytes: 0,
            error: Some("dir and key must be non-empty".into()),
        };
    }
    if let Err(e) = fs::create_dir_all(&req.dir) {
        return KvPutResponse {
            ok: false,
            raw_bytes: 0,
            compressed_bytes: 0,
            error: Some(format!("create_dir_all failed: {e}")),
        };
    }

    let raw_bytes = req.value.len();
    let encoded = match encode_payload(&req.value) {
        Ok(b) => b,
        Err(e) => {
            return KvPutResponse {
                ok: false,
                raw_bytes,
                compressed_bytes: 0,
                error: Some(e),
            };
        }
    };
    let compressed_bytes = encoded.len();

    let (main_path, bak_path) = key_paths(&req.dir, &req.key);
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_nanos())
        .unwrap_or(0);
    let tmp_path = main_path.with_extension(format!("qdb.tmp.{nanos}"));

    let write_res = (|| -> std::io::Result<()> {
        let mut f = fs::File::create(&tmp_path)?;
        f.write_all(&encoded)?;
        f.flush()?;
        let _ = f.sync_data();
        Ok(())
    })();

    if let Err(e) = write_res {
        let _ = fs::remove_file(&tmp_path);
        return KvPutResponse {
            ok: false,
            raw_bytes,
            compressed_bytes,
            error: Some(format!("temp write failed: {e}")),
        };
    }

    // Rotate previous good copy to .bak (best effort)
    if main_path.exists() {
        let _ = fs::copy(&main_path, &bak_path);
    }

    if let Err(e) = fs::rename(&tmp_path, &main_path) {
        // Windows rename-over-existing fallback
        let _ = fs::remove_file(&main_path);
        if let Err(e2) = fs::rename(&tmp_path, &main_path) {
            let _ = fs::remove_file(&tmp_path);
            return KvPutResponse {
                ok: false,
                raw_bytes,
                compressed_bytes,
                error: Some(format!("atomic rename failed: {e} / {e2}")),
            };
        }
    }

    KvPutResponse {
        ok: true,
        raw_bytes,
        compressed_bytes,
        error: None,
    }
}

pub fn run_kv_get(req: KvGetRequest) -> KvGetResponse {
    if req.dir.trim().is_empty() || req.key.trim().is_empty() {
        return KvGetResponse {
            ok: false,
            found: false,
            value: None,
            compressed_bytes: 0,
            error: Some("dir and key must be non-empty".into()),
        };
    }

    let (main_path, bak_path) = key_paths(&req.dir, &req.key);
    if main_path.exists() {
        match decode_file(&main_path) {
            Ok((val, comp)) => {
                return KvGetResponse {
                    ok: true,
                    found: true,
                    value: Some(val),
                    compressed_bytes: comp,
                    error: None,
                };
            }
            Err(_) => {
                // Fall through to backup recovery
            }
        }
    }

    if bak_path.exists() {
        if let Ok((val, comp)) = decode_file(&bak_path) {
            return KvGetResponse {
                ok: true,
                found: true,
                value: Some(val),
                compressed_bytes: comp,
                error: None,
            };
        }
    }

    KvGetResponse {
        ok: true,
        found: false,
        value: None,
        compressed_bytes: 0,
        error: None,
    }
}

pub fn run_kv_delete(req: KvDeleteRequest) -> KvDeleteResponse {
    if req.dir.trim().is_empty() || req.key.trim().is_empty() {
        return KvDeleteResponse {
            ok: false,
            deleted: false,
            error: Some("dir and key must be non-empty".into()),
        };
    }
    let (main_path, bak_path) = key_paths(&req.dir, &req.key);
    let mut deleted = false;
    if main_path.exists() && fs::remove_file(&main_path).is_ok() {
        deleted = true;
    }
    if bak_path.exists() && fs::remove_file(&bak_path).is_ok() {
        deleted = true;
    }
    KvDeleteResponse {
        ok: true,
        deleted,
        error: None,
    }
}

pub fn run_kv_list(dir: &str) -> KvListResponse {
    let root = Path::new(dir);
    if !root.exists() {
        return KvListResponse {
            ok: true,
            keys: Vec::new(),
            total_bytes: 0,
            error: None,
        };
    }
    let entries = match fs::read_dir(root) {
        Ok(rd) => rd,
        Err(e) => {
            return KvListResponse {
                ok: false,
                keys: Vec::new(),
                total_bytes: 0,
                error: Some(format!("read_dir failed: {e}")),
            };
        }
    };
    let mut keys = Vec::new();
    let mut total_bytes = 0u64;
    for entry in entries.flatten() {
        let path = entry.path();
        let Some(name) = path.file_name().and_then(|n| n.to_str()) else {
            continue;
        };
        let Some(key_s) = name.strip_suffix(".qdb") else {
            continue;
        };
        let key = key_s.to_string();
        let meta = match entry.metadata() {
            Ok(m) => m,
            Err(_) => continue,
        };
        let bytes = meta.len();
        total_bytes = total_bytes.saturating_add(bytes);
        let modified_ms = meta
            .modified()
            .ok()
            .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
            .map(|d| d.as_millis() as u64)
            .unwrap_or(0);
        keys.push(KvKeyEntry {
            key,
            bytes,
            modified_ms,
        });
    }
    keys.sort_by(|a, b| b.modified_ms.cmp(&a.modified_ms));
    KvListResponse {
        ok: true,
        keys,
        total_bytes,
        error: None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_kv_put_get_backup_recovery_and_delete() {
        let nanos = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_nanos();
        let dir = std::env::temp_dir().join(format!("qc_kv_test_{nanos}"));
        let dir_s = dir.to_string_lossy().to_string();

        let big_json = "{\"sessions\":[{\"id\":\"s1\",\"text\":\"".to_string()
            + &"hello world ".repeat(500)
            + "\"}]}";
        let put1 = run_kv_put(KvPutRequest {
            dir: dir_s.clone(),
            key: "roxum_chat_v2_demo".into(),
            value: big_json.clone(),
        });
        assert!(put1.ok);
        assert!(put1.compressed_bytes < put1.raw_bytes / 5);

        let get1 = run_kv_get(KvGetRequest {
            dir: dir_s.clone(),
            key: "roxum_chat_v2_demo".into(),
        });
        assert!(get1.ok && get1.found);
        assert_eq!(get1.value.as_deref(), Some(big_json.as_str()));

        // Write v2 so .bak holds v1, then corrupt main file to verify backup fallback
        let put2 = run_kv_put(KvPutRequest {
            dir: dir_s.clone(),
            key: "roxum_chat_v2_demo".into(),
            value: "{\"v\":2}".into(),
        });
        assert!(put2.ok);
        let (main_path, _) = key_paths(&dir_s, "roxum_chat_v2_demo");
        fs::write(&main_path, b"QDB1corrupted_zlib_payload").unwrap();
        let recovered = run_kv_get(KvGetRequest {
            dir: dir_s.clone(),
            key: "roxum_chat_v2_demo".into(),
        });
        assert!(recovered.ok && recovered.found);
        assert_eq!(recovered.value.as_deref(), Some(big_json.as_str()));

        let listed = run_kv_list(&dir_s);
        assert!(listed.ok);
        assert_eq!(listed.keys.len(), 1);

        let del = run_kv_delete(KvDeleteRequest {
            dir: dir_s.clone(),
            key: "roxum_chat_v2_demo".into(),
        });
        assert!(del.ok && del.deleted);

        let _ = fs::remove_dir_all(&dir);
    }
}

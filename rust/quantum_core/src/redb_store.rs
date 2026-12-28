//! Embedded pure-Rust ACID B-tree key-value database powered by `redb`.
//!
//! Replaces large `SharedPreferences` XML blobs and repeated JSON rewrites for
//! agent memory, conversation metadata, and IDE caches with crash-safe ACID
//! transactions and fast B-tree lookups across Android, iOS, and Desktop.

use std::collections::HashMap;
use std::fs;
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex, OnceLock};

use redb::{Database, ReadableTable, TableDefinition};
use serde::{Deserialize, Serialize};

const KV_TABLE: TableDefinition<&str, &[u8]> = TableDefinition::new("quantum_kv");

fn db_registry() -> &'static Mutex<HashMap<PathBuf, Arc<Database>>> {
    static REG: OnceLock<Mutex<HashMap<PathBuf, Arc<Database>>>> = OnceLock::new();
    REG.get_or_init(|| Mutex::new(HashMap::new()))
}

fn open_db(db_path: &str) -> Result<Arc<Database>, String> {
    let p = Path::new(db_path);
    if let Some(parent) = p.parent() {
        fs::create_dir_all(parent).map_err(|e| format!("create_dir_all failed: {e}"))?;
    }
    let key = p.to_path_buf();
    let mut guard = db_registry()
        .lock()
        .map_err(|_| "redb registry lock poisoned".to_string())?;
    if let Some(existing) = guard.get(&key) {
        return Ok(Arc::clone(existing));
    }
    let db = Arc::new(Database::create(p).map_err(|e| format!("redb open failed: {e}"))?);
    // Ensure table exists on initial creation.
    let wt = db.begin_write().map_err(|e| format!("redb begin_write: {e}"))?;
    {
        let _ = wt.open_table(KV_TABLE).map_err(|e| format!("redb open_table: {e}"))?;
    }
    wt.commit().map_err(|e| format!("redb commit: {e}"))?;
    guard.insert(key, Arc::clone(&db));
    Ok(db)
}

#[derive(Debug, Deserialize)]
pub struct RedbPutRequest {
    pub db_path: String,
    pub key: String,
    pub value: String,
}

#[derive(Debug, Deserialize)]
pub struct RedbGetRequest {
    pub db_path: String,
    pub key: String,
}

#[derive(Debug, Deserialize)]
pub struct RedbListRequest {
    pub db_path: String,
    #[serde(default)]
    pub prefix: String,
    #[serde(default = "default_limit")]
    pub limit: usize,
}

fn default_limit() -> usize {
    200
}

#[derive(Debug, Serialize)]
pub struct RedbBasicResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct RedbGetResponse {
    pub ok: bool,
    pub found: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub value: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct RedbListResponse {
    pub ok: bool,
    pub keys: Vec<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn run_redb_put(req: RedbPutRequest) -> RedbBasicResponse {
    let db = match open_db(&req.db_path) {
        Ok(d) => d,
        Err(e) => return RedbBasicResponse { ok: false, error: Some(e) },
    };
    let wt = match db.begin_write() {
        Ok(w) => w,
        Err(e) => return RedbBasicResponse { ok: false, error: Some(e.to_string()) },
    };
    let res = (|| {
        let mut table = wt.open_table(KV_TABLE)?;
        table.insert(req.key.as_str(), req.value.as_bytes())?;
        Ok::<(), redb::Error>(())
    })();
    if let Err(e) = res {
        return RedbBasicResponse { ok: false, error: Some(e.to_string()) };
    }
    match wt.commit() {
        Ok(()) => RedbBasicResponse { ok: true, error: None },
        Err(e) => RedbBasicResponse { ok: false, error: Some(e.to_string()) },
    }
}

pub fn run_redb_get(req: RedbGetRequest) -> RedbGetResponse {
    let db = match open_db(&req.db_path) {
        Ok(d) => d,
        Err(e) => {
            return RedbGetResponse {
                ok: false,
                found: false,
                value: None,
                error: Some(e),
            };
        }
    };
    let rt = match db.begin_read() {
        Ok(r) => r,
        Err(e) => {
            return RedbGetResponse {
                ok: false,
                found: false,
                value: None,
                error: Some(e.to_string()),
            };
        }
    };
    let table = match rt.open_table(KV_TABLE) {
        Ok(t) => t,
        Err(e) => {
            return RedbGetResponse {
                ok: false,
                found: false,
                value: None,
                error: Some(e.to_string()),
            };
        }
    };
    match table.get(req.key.as_str()) {
        Ok(Some(v)) => RedbGetResponse {
            ok: true,
            found: true,
            value: Some(String::from_utf8_lossy(v.value()).to_string()),
            error: None,
        },
        Ok(None) => RedbGetResponse {
            ok: true,
            found: false,
            value: None,
            error: None,
        },
        Err(e) => RedbGetResponse {
            ok: false,
            found: false,
            value: None,
            error: Some(e.to_string()),
        },
    }
}

pub fn run_redb_delete(req: RedbGetRequest) -> RedbBasicResponse {
    let db = match open_db(&req.db_path) {
        Ok(d) => d,
        Err(e) => return RedbBasicResponse { ok: false, error: Some(e) },
    };
    let wt = match db.begin_write() {
        Ok(w) => w,
        Err(e) => return RedbBasicResponse { ok: false, error: Some(e.to_string()) },
    };
    let res = (|| {
        let mut table = wt.open_table(KV_TABLE)?;
        let _ = table.remove(req.key.as_str())?;
        Ok::<(), redb::Error>(())
    })();
    if let Err(e) = res {
        return RedbBasicResponse { ok: false, error: Some(e.to_string()) };
    }
    match wt.commit() {
        Ok(()) => RedbBasicResponse { ok: true, error: None },
        Err(e) => RedbBasicResponse { ok: false, error: Some(e.to_string()) },
    }
}

pub fn run_redb_list(req: RedbListRequest) -> RedbListResponse {
    let db = match open_db(&req.db_path) {
        Ok(d) => d,
        Err(e) => {
            return RedbListResponse {
                ok: false,
                keys: Vec::new(),
                error: Some(e),
            };
        }
    };
    let rt = match db.begin_read() {
        Ok(r) => r,
        Err(e) => {
            return RedbListResponse {
                ok: false,
                keys: Vec::new(),
                error: Some(e.to_string()),
            };
        }
    };
    let table = match rt.open_table(KV_TABLE) {
        Ok(t) => t,
        Err(e) => {
            return RedbListResponse {
                ok: false,
                keys: Vec::new(),
                error: Some(e.to_string()),
            };
        }
    };
    let mut keys = Vec::new();
    if let Ok(iter) = table.iter() {
        for item in iter.flatten() {
            let k = item.0.value();
            if req.prefix.is_empty() || k.starts_with(&req.prefix) {
                keys.push(k.to_string());
                if keys.len() >= req.limit {
                    break;
                }
            }
        }
    }
    RedbListResponse {
        ok: true,
        keys,
        error: None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::time::{SystemTime, UNIX_EPOCH};

    #[test]
    fn test_redb_crud_roundtrip() {
        let nanos = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_nanos();
        let dir = std::env::temp_dir().join(format!("qc_redb_test_{nanos}"));
        let db_path = dir.join("state.redb").to_string_lossy().to_string();

        assert!(run_redb_put(RedbPutRequest {
            db_path: db_path.clone(),
            key: "chat:1".into(),
            value: "Привет Rust ACID!".into(),
        })
        .ok);

        let g = run_redb_get(RedbGetRequest {
            db_path: db_path.clone(),
            key: "chat:1".into(),
        });
        assert!(g.ok && g.found);
        assert_eq!(g.value.as_deref(), Some("Привет Rust ACID!"));

        let list = run_redb_list(RedbListRequest {
            db_path: db_path.clone(),
            prefix: "chat:".into(),
            limit: 10,
        });
        assert!(list.ok);
        assert_eq!(list.keys, vec!["chat:1".to_string()]);

        assert!(run_redb_delete(RedbGetRequest {
            db_path: db_path.clone(),
            key: "chat:1".into(),
        })
        .ok);
        let g2 = run_redb_get(RedbGetRequest {
            db_path: db_path.clone(),
            key: "chat:1".into(),
        });
        assert!(g2.ok && !g2.found);

        let _ = fs::remove_dir_all(&dir);
    }
}

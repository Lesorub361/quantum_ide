//! True OS-level `mmap` zero-copy cache backed by `memmap2` (already in Cargo.lock).
//!
//! Maps binary cache files (such as `.quantum_ide/project_graph.qbg` or symbol
//! indices) straight into the process address space with zero `read()` buffer
//! copies and zero JSON parsing overhead.

use std::fs::File;
use std::path::Path;

use memmap2::Mmap;

pub struct MmapCache {
    mmap: Mmap,
}

impl MmapCache {
    /// Opens an existing cache file read-only via `mmap`.
    ///
    /// # Safety note
    /// Callers must ensure the file is replaced atomically (`write tmp -> rename`),
    /// never truncated/mutated in place while mapped — which `project_graph.rs` guarantees.
    pub fn open(path: &Path) -> std::io::Result<Self> {
        let file = File::open(path)?;
        let mmap = unsafe { Mmap::map(&file)? };
        Ok(Self { mmap })
    }

    #[inline]
    pub fn as_bytes(&self) -> &[u8] {
        &self.mmap
    }

    #[inline]
    pub fn len(&self) -> usize {
        self.mmap.len()
    }

    #[inline]
    pub fn is_empty(&self) -> bool {
        self.mmap.is_empty()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;
    use std::time::{SystemTime, UNIX_EPOCH};

    #[test]
    fn test_mmap_cache_zero_copy_read() {
        let nanos = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_nanos();
        let path = std::env::temp_dir().join(format!("qc_mmap_test_{nanos}.qbg"));
        let payload = b"QBG1\x00\x00\x00\x00hello mmap zero-copy";
        fs::write(&path, payload).unwrap();

        let mapped = MmapCache::open(&path).unwrap();
        assert_eq!(mapped.as_bytes(), payload);
        drop(mapped);
        let _ = fs::remove_file(&path);
    }
}

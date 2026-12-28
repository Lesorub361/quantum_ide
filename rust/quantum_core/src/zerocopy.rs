//! True Zero-Copy FFI buffers compatible with Dart `Pointer.asTypedList(..., finalizer:)`.
//!
//! Stores a 16-byte aligned header `(byte_len, byte_cap)` immediately before the
//! returned data pointer so a single-argument C callback `qc_zc_free(void* data_ptr)`
//! can reclaim the exact Rust `Vec<u8>` allocation with zero leaks and zero UB.

use std::ffi::c_void;
use std::panic::{catch_unwind, AssertUnwindSafe};

const HDR_BYTES: usize = 16;

#[repr(C, align(16))]
struct ZcHeader {
    len: usize,
    cap: usize,
}

/// Transfers ownership of `data` into a 16-byte-aligned heap block whose payload
/// pointer can be passed directly to Dart `asTypedList(len, finalizer: qc_zc_free)`.
pub fn into_zc_ptr(data: Vec<u8>) -> (*mut u8, usize) {
    let data_len = data.len();
    if data_len == 0 {
        return (std::ptr::null_mut(), 0);
    }
    let total = HDR_BYTES.checked_add(data_len).expect("zc buffer overflow");
    let mut buf = Vec::<u8>::with_capacity(total);
    let hdr = ZcHeader {
        len: total,
        cap: buf.capacity(),
    };
    unsafe {
        let base = buf.as_mut_ptr();
        std::ptr::write(base as *mut ZcHeader, hdr);
        std::ptr::copy_nonoverlapping(data.as_ptr(), base.add(HDR_BYTES), data_len);
        buf.set_len(total);
        std::mem::forget(buf);
        (base.add(HDR_BYTES), data_len)
    }
}

/// Transfers ownership of a `Vec<u32>` into a 16-byte-aligned zero-copy buffer.
pub fn into_zc_u32_ptr(data: Vec<u32>) -> (*mut u32, usize) {
    let count = data.len();
    if count == 0 {
        return (std::ptr::null_mut(), 0);
    }
    let byte_len = count.checked_mul(4).expect("zc u32 overflow");
    let total = HDR_BYTES.checked_add(byte_len).expect("zc u32 header overflow");
    let mut buf = Vec::<u8>::with_capacity(total);
    let hdr = ZcHeader {
        len: total,
        cap: buf.capacity(),
    };
    unsafe {
        let base = buf.as_mut_ptr();
        std::ptr::write(base as *mut ZcHeader, hdr);
        std::ptr::copy_nonoverlapping(data.as_ptr() as *const u8, base.add(HDR_BYTES), byte_len);
        buf.set_len(total);
        std::mem::forget(buf);
        (base.add(HDR_BYTES) as *mut u32, count)
    }
}

/// Single-argument destructor for Dart `ffi.NativeFinalizer`.
/// Safe to pass `NULL`.
#[no_mangle]
pub unsafe extern "C" fn qc_zc_free(data_ptr: *mut c_void) {
    if data_ptr.is_null() {
        return;
    }
    let _ = catch_unwind(AssertUnwindSafe(|| {
        let base = (data_ptr as *mut u8).sub(HDR_BYTES);
        let hdr = std::ptr::read(base as *const ZcHeader);
        drop(Vec::from_raw_parts(base, hdr.len, hdr.cap));
    }));
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_zc_bytes_and_u32_roundtrip() {
        let (p, n) = into_zc_ptr(vec![10, 20, 30, 40, 50]);
        assert!(!p.is_null());
        assert_eq!(n, 5);
        unsafe {
            assert_eq!(std::slice::from_raw_parts(p, n), &[10, 20, 30, 40, 50]);
            qc_zc_free(p as *mut c_void);
        }

        let (p32, n32) = into_zc_u32_ptr(vec![100, 200, 300]);
        assert!(!p32.is_null());
        assert_eq!(n32, 3);
        assert_eq!((p32 as usize) % 4, 0);
        unsafe {
            assert_eq!(std::slice::from_raw_parts(p32, n32), &[100, 200, 300]);
            qc_zc_free(p32 as *mut c_void);
        }
    }
}

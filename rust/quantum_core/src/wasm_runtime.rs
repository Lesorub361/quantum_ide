//! Sandboxed pure-Rust WebAssembly (WASM) plugin runtime powered by `wasmi`.
//!
//! Enforces strict fuel metering so untrusted user plugins can never freeze
//! the IDE with infinite loops or runaway memory allocations.

use std::fs;
use std::time::Instant;

use serde::{Deserialize, Serialize};
use wasmi::{Config, Engine, Extern, ExternType, Linker, Module, Store};

fn extern_type_kind(ty: &ExternType) -> &'static str {
    match ty {
        ExternType::Func(_) => "func",
        ExternType::Memory(_) => "memory",
        ExternType::Table(_) => "table",
        ExternType::Global(_) => "global",
    }
}

#[derive(Debug, Serialize)]
pub struct WasmExportInfo {
    pub name: String,
    pub kind: String,
}

#[derive(Debug, Serialize)]
pub struct WasmImportInfo {
    pub module: String,
    pub name: String,
    pub kind: String,
}

#[derive(Debug, Serialize)]
pub struct WasmInspectResponse {
    pub ok: bool,
    pub file_bytes: usize,
    pub exports: Vec<WasmExportInfo>,
    pub imports: Vec<WasmImportInfo>,
    pub has_quantum_abi: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn run_wasm_inspect(wasm_path: &str) -> WasmInspectResponse {
    let bytes = match fs::read(wasm_path) {
        Ok(b) => b,
        Err(e) => {
            return WasmInspectResponse {
                ok: false,
                file_bytes: 0,
                exports: Vec::new(),
                imports: Vec::new(),
                has_quantum_abi: false,
                error: Some(format!("Failed to read WASM file: {e}")),
            };
        }
    };
    inspect_wasm_bytes(&bytes)
}

pub fn inspect_wasm_bytes(bytes: &[u8]) -> WasmInspectResponse {
    let engine = Engine::default();
    let module = match Module::new(&engine, bytes) {
        Ok(m) => m,
        Err(e) => {
            return WasmInspectResponse {
                ok: false,
                file_bytes: bytes.len(),
                exports: Vec::new(),
                imports: Vec::new(),
                has_quantum_abi: false,
                error: Some(format!("Invalid WASM module: {e}")),
            };
        }
    };

    let mut exports = Vec::new();
    let mut has_memory = false;
    let mut has_alloc = false;
    for exp in module.exports() {
        let name = exp.name().to_string();
        let kind = extern_type_kind(exp.ty()).to_string();
        if name == "memory" && kind == "memory" {
            has_memory = true;
        }
        if name == "qc_alloc" && kind == "func" {
            has_alloc = true;
        }
        exports.push(WasmExportInfo { name, kind });
    }

    let mut imports = Vec::new();
    for imp in module.imports() {
        imports.push(WasmImportInfo {
            module: imp.module().to_string(),
            name: imp.name().to_string(),
            kind: extern_type_kind(imp.ty()).to_string(),
        });
    }

    WasmInspectResponse {
        ok: true,
        file_bytes: bytes.len(),
        exports,
        imports,
        has_quantum_abi: has_memory && has_alloc,
        error: None,
    }
}

#[derive(Debug, Deserialize)]
pub struct WasmExecRequest {
    pub wasm_path: String,
    pub function: String,
    #[serde(default)]
    pub input_json: String,
    #[serde(default)]
    pub args_i32: Vec<i32>,
    #[serde(default = "default_fuel")]
    pub max_fuel: u64,
}

fn default_fuel() -> u64 {
    10_000_000
}

#[derive(Debug, Serialize)]
pub struct WasmExecResponse {
    pub ok: bool,
    pub output: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub return_i64: Option<i64>,
    pub fuel_consumed: u64,
    pub elapsed_ms: u64,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn run_wasm_exec(req: WasmExecRequest) -> WasmExecResponse {
    let bytes = match fs::read(&req.wasm_path) {
        Ok(b) => b,
        Err(e) => {
            return WasmExecResponse {
                ok: false,
                output: String::new(),
                return_i64: None,
                fuel_consumed: 0,
                elapsed_ms: 0,
                error: Some(format!("Failed to read WASM file: {e}")),
            };
        }
    };
    exec_wasm_bytes(&bytes, &req.function, &req.input_json, &req.args_i32, req.max_fuel)
}

pub fn exec_wasm_bytes(
    bytes: &[u8],
    function: &str,
    input_json: &str,
    args_i32: &[i32],
    max_fuel: u64,
) -> WasmExecResponse {
    let started = Instant::now();
    let budget = max_fuel.clamp(1_000, 500_000_000);

    let err = |msg: String, fuel: u64| WasmExecResponse {
        ok: false,
        output: String::new(),
        return_i64: None,
        fuel_consumed: fuel,
        elapsed_ms: started.elapsed().as_millis() as u64,
        error: Some(msg),
    };

    let mut cfg = Config::default();
    cfg.consume_fuel(true);
    let engine = Engine::new(&cfg);

    let module = match Module::new(&engine, bytes) {
        Ok(m) => m,
        Err(e) => return err(format!("WASM compile error: {e}"), 0),
    };

    let mut store = Store::new(&engine, ());
    if let Err(e) = store.set_fuel(budget) {
        return err(format!("Fuel init error: {e}"), 0);
    }

    let linker = Linker::<()>::new(&engine);
    let pre = match linker.instantiate(&mut store, &module) {
        Ok(p) => p,
        Err(e) => {
            let used = budget.saturating_sub(store.get_fuel().unwrap_or(0));
            return err(format!("WASM instantiate error: {e}"), used);
        }
    };
    let instance = match pre.start(&mut store) {
        Ok(inst) => inst,
        Err(e) => {
            let used = budget.saturating_sub(store.get_fuel().unwrap_or(0));
            return err(format!("WASM start error: {e}"), used);
        }
    };

    // 1. Try Quantum Plugin JSON ABI: memory + qc_alloc(i32)->i32 + func(i32, i32)->i64
    if !input_json.is_empty() || args_i32.is_empty() {
        let mem_opt = instance.get_export(&store, "memory").and_then(|e| match e {
            Extern::Memory(m) => Some(m),
            _ => None,
        });
        let alloc_opt = instance.get_typed_func::<i32, i32>(&store, "qc_alloc").ok();
        let entry_opt = instance.get_typed_func::<(i32, i32), i64>(&store, function).ok();

        if let (Some(mem), Some(alloc_fn), Some(entry_fn)) = (mem_opt, alloc_opt, entry_opt) {
            let payload = input_json.as_bytes();
            let ptr = match alloc_fn.call(&mut store, payload.len() as i32) {
                Ok(p) => p,
                Err(e) => {
                    let used = budget.saturating_sub(store.get_fuel().unwrap_or(0));
                    return err(format!("qc_alloc trap: {e}"), used);
                }
            };
            if ptr < 0 {
                let used = budget.saturating_sub(store.get_fuel().unwrap_or(0));
                return err("qc_alloc returned negative pointer".into(), used);
            }
            if !payload.is_empty() {
                if let Err(e) = mem.write(&mut store, ptr as usize, payload) {
                    let used = budget.saturating_sub(store.get_fuel().unwrap_or(0));
                    return err(format!("WASM memory write failed: {e}"), used);
                }
            }
            let packed = match entry_fn.call(&mut store, (ptr, payload.len() as i32)) {
                Ok(v) => v as u64,
                Err(e) => {
                    let used = budget.saturating_sub(store.get_fuel().unwrap_or(0));
                    return err(format!("WASM call '{function}' trap: {e}"), used);
                }
            };
            let out_ptr = (packed >> 32) as usize;
            let out_len = (packed & 0xFFFF_FFFF) as usize;
            if out_len > 16 * 1024 * 1024 {
                let used = budget.saturating_sub(store.get_fuel().unwrap_or(0));
                return err(format!("WASM output exceeds 16MB safety cap ({out_len} bytes)"), used);
            }
            let mut out_buf = vec![0u8; out_len];
            if out_len > 0 {
                if let Err(e) = mem.read(&store, out_ptr, &mut out_buf) {
                    let used = budget.saturating_sub(store.get_fuel().unwrap_or(0));
                    return err(format!("WASM memory read failed: {e}"), used);
                }
            }
            let used = budget.saturating_sub(store.get_fuel().unwrap_or(0));
            return WasmExecResponse {
                ok: true,
                output: String::from_utf8_lossy(&out_buf).to_string(),
                return_i64: Some(packed as i64),
                fuel_consumed: used,
                elapsed_ms: started.elapsed().as_millis() as u64,
                error: None,
            };
        }
    }

    // 2. Fallback: direct numeric exports (0, 1, or 2 i32 args -> i32 or i64)
    let result: Result<i64, String> = match args_i32.len() {
        0 => {
            if let Ok(f) = instance.get_typed_func::<(), i32>(&store, function) {
                f.call(&mut store, ()).map(|v| v as i64).map_err(|e| e.to_string())
            } else if let Ok(f) = instance.get_typed_func::<(), i64>(&store, function) {
                f.call(&mut store, ()).map_err(|e| e.to_string())
            } else if let Ok(f) = instance.get_typed_func::<(), ()>(&store, function) {
                f.call(&mut store, ()).map(|_| 0).map_err(|e| e.to_string())
            } else {
                Err(format!("Exported function '{function}' not found or incompatible signature"))
            }
        }
        1 => {
            if let Ok(f) = instance.get_typed_func::<i32, i32>(&store, function) {
                f.call(&mut store, args_i32[0]).map(|v| v as i64).map_err(|e| e.to_string())
            } else if let Ok(f) = instance.get_typed_func::<i32, i64>(&store, function) {
                f.call(&mut store, args_i32[0]).map_err(|e| e.to_string())
            } else {
                Err(format!("Exported function '{function}(i32)' not found"))
            }
        }
        2 => {
            if let Ok(f) = instance.get_typed_func::<(i32, i32), i32>(&store, function) {
                f.call(&mut store, (args_i32[0], args_i32[1]))
                    .map(|v| v as i64)
                    .map_err(|e| e.to_string())
            } else if let Ok(f) = instance.get_typed_func::<(i32, i32), i64>(&store, function) {
                f.call(&mut store, (args_i32[0], args_i32[1])).map_err(|e| e.to_string())
            } else {
                Err(format!("Exported function '{function}(i32, i32)' not found"))
            }
        }
        _ => Err("Direct numeric invocation supports up to 2 i32 arguments (use input_json with Quantum ABI for complex payloads)".into()),
    };

    let used = budget.saturating_sub(store.get_fuel().unwrap_or(0));
    match result {
        Ok(val) => WasmExecResponse {
            ok: true,
            output: val.to_string(),
            return_i64: Some(val),
            fuel_consumed: used,
            elapsed_ms: started.elapsed().as_millis() as u64,
            error: None,
        },
        Err(e) => err(e, used),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Valid 41-byte WebAssembly 1.0 module exporting `(func (export "add") (param i32 i32) (result i32) local.get 0 local.get 1 i32.add)`
    const ADD_WASM: &[u8] = &[
        0x00, 0x61, 0x73, 0x6d, 0x01, 0x00, 0x00, 0x00, // magic + version
        0x01, 0x07, 0x01, 0x60, 0x02, 0x7f, 0x7f, 0x01, 0x7f, // type section
        0x03, 0x02, 0x01, 0x00, // func section
        0x07, 0x07, 0x01, 0x03, b'a', b'd', b'd', 0x00, 0x00, // export "add"
        0x0a, 0x09, 0x01, 0x07, 0x00, 0x20, 0x00, 0x20, 0x01, 0x6a, 0x0b, // code
    ];

    #[test]
    fn test_wasm_inspect_and_exec_add() {
        let info = inspect_wasm_bytes(ADD_WASM);
        assert!(info.ok, "{:?}", info.error);
        assert_eq!(info.exports.len(), 1);
        assert_eq!(info.exports[0].name, "add");
        assert_eq!(info.exports[0].kind, "func");

        let res = exec_wasm_bytes(ADD_WASM, "add", "", &[19, 23], 100_000);
        assert!(res.ok, "{:?}", res.error);
        assert_eq!(res.return_i64, Some(42));
        assert_eq!(res.output, "42");
        assert!(res.fuel_consumed > 0);
    }
}

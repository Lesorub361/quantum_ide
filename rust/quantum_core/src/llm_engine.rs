//! Native Embedded Rust LLM Inference Engine (`quantum_llm`) for QuantumIDE.
//!
//! Powered directly by `llama-cpp-2` (GGML C++/ARM64 NEON/Apple Metal) inside
//! `libquantum_core` — eliminates Ollama, PRoot compilation, and `llama_flutter_android`.
//!
//! Key capabilities:
//! - Long context windows up to **32,768+ tokens** with quantized KV cache (`Q8_0`, `Q4_0`, `F16`)
//! - FlashAttention (`LLAMA_FLASH_ATTN_TYPE_ENABLED`) for low-RAM long-context prefill/decode
//! - Hybrid memory tiering: `use_mmap = true`, `use_mlock = false` (OS streams cold weights from SSD/UFS flash)
//! - Optional MoE expert CPU offloading (`add_cpu_moe_override`) and GPU layer offloading
//! - Embedded GGUF chat template formatting with automatic ChatML fallback
//! - Condvar-backed zero-busy-wait streaming session with exact multibyte UTF-8 accumulation
//! - Built-in pure-Rust OpenAI-compatible HTTP server (`/v1/chat/completions`, `/v1/models`, `/health`)

use std::collections::HashMap;
use std::fs;
use std::io::{BufRead, BufReader, Read, Write};
use std::net::{TcpListener, TcpStream};
use std::num::NonZeroU32;
use std::path::Path;
use std::pin::pin;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::mpsc::{self, Receiver, Sender};
use std::sync::{Arc, Condvar, Mutex, OnceLock};
use std::thread;
use std::time::{Duration, Instant};

use llama_cpp_2::context::params::{KvCacheType, LlamaContextParams};
use llama_cpp_2::context::LlamaContext;
use llama_cpp_2::llama_backend::LlamaBackend;
use llama_cpp_2::llama_batch::LlamaBatch;
use llama_cpp_2::model::params::LlamaModelParams;
use llama_cpp_2::model::{LlamaChatMessage, LlamaModel};
use llama_cpp_2::sampling::LlamaSampler;
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};

// ── Public Request / Response DTOs ──────────────────────────────────────────

#[derive(Debug, Clone, Deserialize)]
pub struct LlmLoadRequest {
    pub model_path: String,
    #[serde(default = "default_n_ctx")]
    pub n_ctx: u32,
    #[serde(default = "default_n_batch")]
    pub n_batch: u32,
    #[serde(default = "default_threads")]
    pub threads: i32,
    #[serde(default)]
    pub gpu_layers: u32,
    #[serde(default = "default_true")]
    pub use_mmap: bool,
    #[serde(default)]
    pub use_mlock: bool,
    /// `"q8_0"` (default, 2x smaller KV), `"q4_0"` (4x smaller KV for 16K-32K ctx), or `"f16"`
    #[serde(default = "default_kv_type")]
    pub kv_cache_type: String,
    #[serde(default = "default_true")]
    pub flash_attention: bool,
    #[serde(default)]
    pub cpu_moe: bool,
}

fn default_n_ctx() -> u32 {
    4096
}
fn default_n_batch() -> u32 {
    512
}
fn default_threads() -> i32 {
    4
}
fn default_true() -> bool {
    true
}
fn default_kv_type() -> String {
    "q8_0".to_string()
}

#[derive(Debug, Clone, Serialize)]
pub struct LlmStatusResponse {
    pub ok: bool,
    pub loaded: bool,
    pub model_path: String,
    pub model_name: String,
    pub size_bytes: u64,
    pub n_params: u64,
    pub n_layers: u32,
    pub n_ctx: u32,
    pub n_ctx_train: u32,
    pub threads: i32,
    pub gpu_layers: u32,
    pub use_mmap: bool,
    pub flash_attention: bool,
    pub kv_cache_type: String,
    pub cpu_moe: bool,
    pub generating: bool,
    pub tokens_generated: u64,
    pub prompt_tokens: u64,
    pub tokens_per_sec: f64,
    pub server_running: bool,
    pub server_port: u16,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

impl Default for LlmStatusResponse {
    fn default() -> Self {
        Self {
            ok: true,
            loaded: false,
            model_path: String::new(),
            model_name: String::new(),
            size_bytes: 0,
            n_params: 0,
            n_layers: 0,
            n_ctx: 0,
            n_ctx_train: 0,
            threads: 0,
            gpu_layers: 0,
            use_mmap: true,
            flash_attention: true,
            kv_cache_type: "q8_0".to_string(),
            cpu_moe: false,
            generating: false,
            tokens_generated: 0,
            prompt_tokens: 0,
            tokens_per_sec: 0.0,
            server_running: false,
            server_port: 0,
            error: None,
        }
    }
}

#[derive(Debug, Clone, Deserialize)]
pub struct LlmChatMsgInput {
    pub role: String,
    pub content: String,
}

#[derive(Debug, Clone, Deserialize)]
pub struct LlmStartGenRequest {
    #[serde(default)]
    pub messages: Vec<LlmChatMsgInput>,
    #[serde(default)]
    pub prompt_override: Option<String>,
    #[serde(default = "default_max_tokens")]
    pub max_tokens: u32,
    #[serde(default = "default_temperature")]
    pub temperature: f32,
    #[serde(default = "default_top_p")]
    pub top_p: f32,
    #[serde(default = "default_top_k")]
    pub top_k: i32,
    #[serde(default = "default_repeat_penalty")]
    pub repeat_penalty: f32,
    #[serde(default)]
    pub seed: Option<u32>,
    #[serde(default)]
    pub stop_sequences: Vec<String>,
}

fn default_max_tokens() -> u32 {
    2048
}
fn default_temperature() -> f32 {
    0.7
}
fn default_top_p() -> f32 {
    0.9
}
fn default_top_k() -> i32 {
    40
}
fn default_repeat_penalty() -> f32 {
    1.12
}

#[derive(Debug, Serialize)]
pub struct LlmStartGenResponse {
    pub ok: bool,
    pub session_id: u64,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct LlmPollGenResponse {
    pub ok: bool,
    pub session_id: u64,
    pub delta: String,
    pub done: bool,
    pub tokens_generated: u64,
    pub prompt_tokens: u64,
    pub tokens_per_sec: f64,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub finish_reason: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct LlmServerControlRequest {
    pub action: String, // "start" | "stop" | "status"
    #[serde(default = "default_server_port")]
    pub port: u16,
    #[serde(default)]
    pub bind_all: bool,
}

fn default_server_port() -> u16 {
    8089
}

#[derive(Debug, Serialize)]
pub struct LlmServerControlResponse {
    pub ok: bool,
    pub running: bool,
    pub port: u16,
    pub base_url: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

// ── Streaming Session State (Condvar-backed, zero busy-wait) ────────────────

struct GenSessionInner {
    buffer: String,
    done: bool,
    error: Option<String>,
    finish_reason: Option<String>,
    tokens_generated: u64,
    prompt_tokens: u64,
    tokens_per_sec: f64,
}

struct GenSession {
    inner: Mutex<GenSessionInner>,
    notify: Condvar,
    cancel: Arc<AtomicBool>,
}

impl GenSession {
    fn new(cancel: Arc<AtomicBool>) -> Self {
        Self {
            inner: Mutex::new(GenSessionInner {
                buffer: String::new(),
                done: false,
                error: None,
                finish_reason: None,
                tokens_generated: 0,
                prompt_tokens: 0,
                tokens_per_sec: 0.0,
            }),
            notify: Condvar::new(),
            cancel,
        }
    }

    fn push_delta(&self, text: &str, tokens: u64, prompt_tokens: u64, tps: f64) {
        let mut g = self.inner.lock().unwrap();
        g.buffer.push_str(text);
        g.tokens_generated = tokens;
        g.prompt_tokens = prompt_tokens;
        g.tokens_per_sec = tps;
        self.notify.notify_all();
    }

    fn finish(
        &self,
        reason: &str,
        tokens: u64,
        prompt_tokens: u64,
        tps: f64,
        err: Option<String>,
    ) {
        let mut g = self.inner.lock().unwrap();
        g.done = true;
        g.finish_reason = Some(reason.to_string());
        g.tokens_generated = tokens;
        g.prompt_tokens = prompt_tokens;
        g.tokens_per_sec = tps;
        g.error = err;
        self.notify.notify_all();
    }

    fn poll(&self, session_id: u64, wait_ms: u64) -> LlmPollGenResponse {
        let mut g = self.inner.lock().unwrap();
        if g.buffer.is_empty() && !g.done && wait_ms > 0 {
            let timeout = Duration::from_millis(wait_ms.min(500));
            let res = self.notify.wait_timeout(g, timeout).unwrap();
            g = res.0;
        }
        let delta = std::mem::take(&mut g.buffer);
        LlmPollGenResponse {
            ok: g.error.is_none(),
            session_id,
            delta,
            done: g.done,
            tokens_generated: g.tokens_generated,
            prompt_tokens: g.prompt_tokens,
            tokens_per_sec: g.tokens_per_sec,
            finish_reason: g.finish_reason.clone(),
            error: g.error.clone(),
        }
    }
}

// ── Actor Commands & Global Engine Registry ─────────────────────────────────

enum ActorCmd {
    Load {
        req: LlmLoadRequest,
        reply: Sender<LlmStatusResponse>,
    },
    Unload {
        reply: Sender<LlmStatusResponse>,
    },
    ClearContext {
        reply: Sender<bool>,
    },
    Generate {
        req: LlmStartGenRequest,
        session: Arc<GenSession>,
    },
}

struct GlobalEngine {
    tx: Mutex<Sender<ActorCmd>>,
    status: Mutex<LlmStatusResponse>,
    active_cancel: Mutex<Option<Arc<AtomicBool>>>,
    sessions: Mutex<HashMap<u64, Arc<GenSession>>>,
    next_session_id: AtomicU64,
    server_running: Arc<AtomicBool>,
    server_port: Mutex<u16>,
}

static ENGINE: OnceLock<GlobalEngine> = OnceLock::new();
static BACKEND: OnceLock<Result<LlamaBackend, String>> = OnceLock::new();

fn get_backend() -> Result<&'static LlamaBackend, String> {
    let res = BACKEND.get_or_init(|| {
        LlamaBackend::init()
            .map(|mut b| {
                b.void_logs();
                b
            })
            .map_err(|e| format!("LlamaBackend::init failed: {e}"))
    });
    match res {
        Ok(b) => Ok(b),
        Err(e) => Err(e.clone()),
    }
}

fn global_engine() -> &'static GlobalEngine {
    ENGINE.get_or_init(|| {
        let (tx, rx) = mpsc::channel::<ActorCmd>();
        thread::Builder::new()
            .name("quantum-llm-actor".into())
            .stack_size(8 * 1024 * 1024)
            .spawn(move || actor_main(rx))
            .expect("failed to spawn quantum-llm-actor thread");
        GlobalEngine {
            tx: Mutex::new(tx),
            status: Mutex::new(LlmStatusResponse::default()),
            active_cancel: Mutex::new(None),
            sessions: Mutex::new(HashMap::new()),
            next_session_id: AtomicU64::new(1),
            server_running: Arc::new(AtomicBool::new(false)),
            server_port: Mutex::new(0),
        }
    })
}

fn update_status<F: FnOnce(&mut LlmStatusResponse)>(f: F) {
    let eng = global_engine();
    if let Ok(mut st) = eng.status.lock() {
        f(&mut st);
        st.server_running = eng.server_running.load(Ordering::Relaxed);
        st.server_port = *eng.server_port.lock().unwrap();
    }
}

// ── Actor Thread (Zero self-referential lifetimes!) ─────────────────────────

fn parse_kv_type(raw: &str) -> (KvCacheType, &'static str) {
    match raw.trim().to_ascii_lowercase().as_str() {
        "q4_0" | "q4" => (KvCacheType::Q4_0, "q4_0"),
        "f16" | "fp16" => (KvCacheType::F16, "f16"),
        _ => (KvCacheType::Q8_0, "q8_0"),
    }
}

fn actor_main(rx: Receiver<ActorCmd>) {
    let mut pending_cmd: Option<ActorCmd> = None;
    loop {
        let cmd = match pending_cmd.take() {
            Some(c) => c,
            None => match rx.recv() {
                Ok(c) => c,
                Err(_) => break,
            },
        };
        match cmd {
            ActorCmd::Load { req, reply } => {
                pending_cmd = handle_load_and_run(req, reply, &rx);
            }
            ActorCmd::Unload { reply } => {
                let mut st = LlmStatusResponse::default();
                update_status(|s| *s = st.clone());
                st = current_status();
                let _ = reply.send(st);
            }
            ActorCmd::ClearContext { reply } => {
                let _ = reply.send(true);
            }
            ActorCmd::Generate { session, .. } => {
                session.finish(
                    "error",
                    0,
                    0,
                    0.0,
                    Some("No GGUF model is loaded in Rust LLM engine".into()),
                );
            }
        }
    }
}

fn handle_load_and_run(
    req: LlmLoadRequest,
    reply: Sender<LlmStatusResponse>,
    rx: &Receiver<ActorCmd>,
) -> Option<ActorCmd> {
    let path = Path::new(&req.model_path);
    if !path.exists() {
        let mut resp = LlmStatusResponse::default();
        resp.ok = false;
        resp.error = Some(format!("GGUF model file not found: {}", req.model_path));
        let _ = reply.send(resp);
        return None;
    }

    let backend = match get_backend() {
        Ok(b) => b,
        Err(e) => {
            let mut resp = LlmStatusResponse::default();
            resp.ok = false;
            resp.error = Some(e);
            let _ = reply.send(resp);
            return None;
        }
    };

    let safe_ctx = req.n_ctx.clamp(512, 32768);
    let safe_batch = req.n_batch.clamp(64, 2048).min(safe_ctx);
    let safe_threads = req.threads.clamp(1, 16);
    let (kv_type, kv_name) = parse_kv_type(&req.kv_cache_type);
    // llama.cpp requires FlashAttention enabled whenever V-cache is quantized (q8_0/q4_0).
    let effective_flash = req.flash_attention || kv_name != "f16";

    let raw_model_params = LlamaModelParams::default()
        .with_n_gpu_layers(req.gpu_layers)
        .with_use_mmap(req.use_mmap)
        .with_use_mlock(req.use_mlock);
    let mut pinned_model_params = pin!(raw_model_params);
    if req.cpu_moe {
        pinned_model_params.as_mut().add_cpu_moe_override();
    }

    let model = match LlamaModel::load_from_file(backend, path, &*pinned_model_params) {
        Ok(m) => m,
        Err(e) => {
            let mut resp = LlmStatusResponse::default();
            resp.ok = false;
            resp.error = Some(format!("Failed to load GGUF model: {e}"));
            let _ = reply.send(resp);
            return None;
        }
    };

    let build_ctx = |ctx_size: u32, kv: KvCacheType, fa: bool| {
        let fa_policy = if fa {
            llama_cpp_sys_2::LLAMA_FLASH_ATTN_TYPE_ENABLED
        } else {
            llama_cpp_sys_2::LLAMA_FLASH_ATTN_TYPE_AUTO
        };
        let params = LlamaContextParams::default()
            .with_n_ctx(NonZeroU32::new(ctx_size))
            .with_n_batch(safe_batch.min(ctx_size))
            .with_n_ubatch(safe_batch.min(512).min(ctx_size))
            .with_n_threads(safe_threads)
            .with_n_threads_batch(safe_threads)
            .with_type_k(kv)
            .with_type_v(kv)
            .with_flash_attention_policy(fa_policy);
        model.new_context(backend, params)
    };

    // Attempt requested context + quantized KV; fallback gracefully if device RAM is tight.
    let (mut ctx, actual_ctx, actual_kv_name, actual_fa) =
        match build_ctx(safe_ctx, kv_type, effective_flash) {
            Ok(c) => (c, safe_ctx, kv_name, effective_flash),
            Err(_) => {
                // Retry with Q4_0 KV cache + FlashAttention (half the KV RAM!)
                let fallback_ctx = safe_ctx.min(4096);
                match build_ctx(fallback_ctx, KvCacheType::Q4_0, true) {
                    Ok(c) => (c, fallback_ctx, "q4_0", true),
                    Err(e2) => {
                        // Last resort: F16 + 1024 ctx without FlashAttention
                        match build_ctx(1024, KvCacheType::F16, false) {
                            Ok(c) => (c, 1024, "f16", false),
                            Err(e3) => {
                                let mut resp = LlmStatusResponse::default();
                                resp.ok = false;
                                resp.error = Some(format!(
                                    "Failed to create LLM context (n_ctx={safe_ctx}): {e2} / {e3}"
                                ));
                                let _ = reply.send(resp);
                                return None;
                            }
                        }
                    }
                }
            }
        };

    let model_name = path
        .file_name()
        .map(|s| s.to_string_lossy().to_string())
        .unwrap_or_else(|| "local.gguf".to_string());
    let file_bytes = fs::metadata(path).map(|m| m.len()).unwrap_or(0);
    let model_size = model.size().max(file_bytes);

    let loaded_status = LlmStatusResponse {
        ok: true,
        loaded: true,
        model_path: req.model_path.clone(),
        model_name,
        size_bytes: model_size,
        n_params: model.n_params(),
        n_layers: model.n_layer(),
        n_ctx: actual_ctx,
        n_ctx_train: model.n_ctx_train(),
        threads: safe_threads,
        gpu_layers: req.gpu_layers,
        use_mmap: req.use_mmap,
        flash_attention: actual_fa,
        kv_cache_type: actual_kv_name.to_string(),
        cpu_moe: req.cpu_moe,
        generating: false,
        tokens_generated: 0,
        prompt_tokens: 0,
        tokens_per_sec: 0.0,
        server_running: global_engine().server_running.load(Ordering::Relaxed),
        server_port: *global_engine().server_port.lock().unwrap(),
        error: None,
    };

    update_status(|s| *s = loaded_status.clone());
    let _ = reply.send(loaded_status);

    // Loaded message loop — holds `ctx` and `model` cleanly on stack!
    while let Ok(cmd) = rx.recv() {
        match cmd {
            ActorCmd::Load { req: next_req, reply: next_reply } => {
                // Drop current ctx & model before loading the new model to avoid 2x RAM spike!
                drop(ctx);
                drop(model);
                update_status(|s| *s = LlmStatusResponse::default());
                return Some(ActorCmd::Load {
                    req: next_req,
                    reply: next_reply,
                });
            }
            ActorCmd::Unload { reply: unload_reply } => {
                drop(ctx);
                drop(model);
                update_status(|s| *s = LlmStatusResponse::default());
                let _ = unload_reply.send(current_status());
                return None;
            }
            ActorCmd::ClearContext { reply: clr_reply } => {
                ctx.clear_kv_cache();
                let _ = clr_reply.send(true);
            }
            ActorCmd::Generate { req: gen_req, session } => {
                run_generation(&model, &mut ctx, actual_ctx, safe_batch, gen_req, &session);
            }
        }
    }

    None
}

// ── Chat Template Formatting & Token Streaming ──────────────────────────────

fn format_prompt(model: &LlamaModel, req: &LlmStartGenRequest) -> String {
    if let Some(ref raw) = req.prompt_override {
        if !raw.is_empty() {
            return raw.clone();
        }
    }

    // 1. Prefer the GGUF model's own embedded Jinja/Chat template
    if let Ok(tmpl) = model.chat_template(None) {
        let mut chat_msgs = Vec::with_capacity(req.messages.len());
        let mut valid = true;
        for m in &req.messages {
            let role = match m.role.as_str() {
                "system" | "user" | "assistant" => m.role.clone(),
                _ => "user".to_string(),
            };
            match LlamaChatMessage::new(role, m.content.clone()) {
                Ok(cm) => chat_msgs.push(cm),
                Err(_) => {
                    valid = false;
                    break;
                }
            }
        }
        if valid && !chat_msgs.is_empty() {
            if let Ok(formatted) = model.apply_chat_template(&tmpl, &chat_msgs, true) {
                if !formatted.trim().is_empty() {
                    return formatted;
                }
            }
        }
    }

    // 2. Clean ChatML fallback (Qwen, SmolLM2, DeepSeek, Mistral-instruct, Hermes)
    let mut out = String::new();
    for m in &req.messages {
        let role = match m.role.as_str() {
            "system" | "user" | "assistant" => m.role.as_str(),
            _ => "user",
        };
        out.push_str("<|im_start|>");
        out.push_str(role);
        out.push('\n');
        out.push_str(m.content.trim());
        out.push_str("<|im_end|>\n");
    }
    out.push_str("<|im_start|>assistant\n");
    out
}

fn drain_valid_utf8(pending: &mut Vec<u8>) -> String {
    let mut out = String::new();
    loop {
        match std::str::from_utf8(pending) {
            Ok(valid) => {
                out.push_str(valid);
                pending.clear();
                break;
            }
            Err(e) => {
                let valid_len = e.valid_up_to();
                if valid_len > 0 {
                    if let Ok(prefix) = std::str::from_utf8(&pending[..valid_len]) {
                        out.push_str(prefix);
                    }
                    pending.drain(..valid_len);
                }
                if let Some(invalid_len) = e.error_len() {
                    // Truly invalid UTF-8 byte sequence: skip it
                    pending.drain(..invalid_len);
                } else {
                    // Incomplete trailing multibyte UTF-8 char (e.g. Cyrillic / Emoji): wait for next token
                    break;
                }
            }
        }
    }
    out
}

fn run_generation(
    model: &LlamaModel,
    ctx: &mut LlamaContext<'_>,
    n_ctx: u32,
    n_batch: u32,
    req: LlmStartGenRequest,
    session: &Arc<GenSession>,
) {
    update_status(|s| {
        s.generating = true;
        s.tokens_generated = 0;
        s.tokens_per_sec = 0.0;
    });

    ctx.clear_kv_cache();

    let prompt = format_prompt(model, &req);
    let vocab = model.vocab();
    let has_template_bos = prompt.starts_with("<|im_start|>")
        || prompt.starts_with("<|begin_of_text|>")
        || prompt.starts_with("<bos>")
        || prompt.starts_with("<|start_of_turn|>");
    let mut tokens = vocab.tokenize(prompt.as_bytes(), !has_template_bos, true);
    if tokens.is_empty() {
        update_status(|s| s.generating = false);
        session.finish("error", 0, 0, 0.0, Some("Prompt tokenized to 0 tokens".into()));
        return;
    }

    // Reserve headroom inside n_ctx so prompt never overflows KV cache
    let max_prompt = (n_ctx as usize).saturating_sub(64).max(128);
    if tokens.len() > max_prompt {
        let keep_head = 128.min(max_prompt / 4);
        let keep_tail = max_prompt.saturating_sub(keep_head);
        let tail_start = tokens.len().saturating_sub(keep_tail);
        let mut trimmed = Vec::with_capacity(max_prompt);
        trimmed.extend_from_slice(&tokens[..keep_head]);
        trimmed.extend_from_slice(&tokens[tail_start..]);
        tokens = trimmed;
    }

    let prompt_tokens = tokens.len() as u64;
    let chunk_size = (n_batch as usize).clamp(64, 2048);
    let mut batch = LlamaBatch::new(chunk_size, 1);

    // 1. Chunked prompt prefill (with instant cancel checks between batches)
    let mut pos: i32 = 0;
    let total_prompt = tokens.len();
    for chunk_start in (0..total_prompt).step_by(chunk_size) {
        if session.cancel.load(Ordering::Relaxed) {
            update_status(|s| s.generating = false);
            session.finish("cancelled", 0, prompt_tokens, 0.0, None);
            return;
        }
        let chunk_end = (chunk_start + chunk_size).min(total_prompt);
        batch.clear();
        for (offset, &tok) in tokens[chunk_start..chunk_end].iter().enumerate() {
            let is_last = chunk_start + offset + 1 == total_prompt;
            if let Err(e) = batch.add(tok, pos, &[0], is_last) {
                update_status(|s| s.generating = false);
                session.finish(
                    "error",
                    0,
                    prompt_tokens,
                    0.0,
                    Some(format!("Batch add failed during prefill: {e}")),
                );
                return;
            }
            pos += 1;
        }
        if let Err(e) = ctx.decode(&mut batch) {
            update_status(|s| s.generating = false);
            session.finish(
                "error",
                0,
                prompt_tokens,
                0.0,
                Some(format!("Prefill decode failed: {e}")),
            );
            return;
        }
    }

    // 2. Build sampler chain
    let seed = req.seed.unwrap_or(1337);
    let temp = req.temperature.clamp(0.0, 2.0);
    let top_p = req.top_p.clamp(0.05, 1.0);
    let top_k = req.top_k.clamp(1, 200);
    let repeat_pen = req.repeat_penalty.clamp(1.0, 1.5);

    let mut sampler = if temp <= 0.01 {
        LlamaSampler::chain_simple([
            LlamaSampler::penalties(model.n_vocab(), 64, repeat_pen, 0.0, 0.0),
            LlamaSampler::greedy(),
        ])
    } else {
        LlamaSampler::chain_simple([
            LlamaSampler::penalties(model.n_vocab(), 64, repeat_pen, 0.0, 0.0),
            LlamaSampler::top_k(top_k),
            LlamaSampler::top_p(top_p, 1),
            LlamaSampler::temp(temp),
            LlamaSampler::dist(seed),
        ])
    };

    // 3. Stop sequences (default special markers + caller stops)
    let mut stops: Vec<String> = vec![
        "<|im_end|>".into(),
        "<|eot_id|>".into(),
        "<|endoftext|>".into(),
        "<end_of_turn>".into(),
        "</s>".into(),
    ];
    for s in req.stop_sequences {
        if !s.is_empty() && !stops.contains(&s) {
            stops.push(s);
        }
    }
    let max_stop_len = stops.iter().map(|s| s.len()).max().unwrap_or(0);

    // 4. Autoregressive token decode loop
    let remaining_ctx = (n_ctx as usize).saturating_sub(pos as usize).saturating_sub(2);
    let max_gen = (req.max_tokens as usize).min(remaining_ctx).min(16384);
    let started = Instant::now();
    let mut generated: u64 = 0;
    let mut emitted_any_text = false;
    let mut first_tokens_diag: Vec<String> = Vec::with_capacity(3);
    let mut pending_utf8: Vec<u8> = Vec::with_capacity(16);
    let mut tail_window = String::new();
    let mut finish_reason = "stop";

    for step in 0..max_gen {
        if session.cancel.load(Ordering::Relaxed) {
            finish_reason = "cancelled";
            break;
        }

        let last_idx = batch.n_tokens() - 1;
        let token = sampler.sample(ctx, last_idx);
        sampler.accept(token);

        if step < 3 && !emitted_any_text {
            let dbg_piece = String::from_utf8_lossy(&vocab.token_to_piece(token, true, None))
                .replace('\n', "\\n");
            first_tokens_diag.push(format!(
                "{token:?}(eog={},\"{}\")",
                vocab.is_eog(token),
                dbg_piece
            ));
        }

        if vocab.is_eog(token) {
            finish_reason = "stop";
            break;
        }

        let piece = vocab.token_to_piece(token, false, None);
        pending_utf8.extend_from_slice(&piece);
        let text = drain_valid_utf8(&mut pending_utf8);

        generated += 1;
        let elapsed_secs = started.elapsed().as_secs_f64().max(0.001);
        let tps = generated as f64 / elapsed_secs;

        if !text.is_empty() {
            tail_window.push_str(&text);
            let mut hit_stop = false;
            for st in &stops {
                if tail_window.contains(st.as_str()) {
                    hit_stop = true;
                    break;
                }
            }
            if hit_stop {
                finish_reason = "stop";
                break;
            }
            // Keep tail_window bounded
            if tail_window.len() > max_stop_len + 64 {
                let mut cut = tail_window.len() - (max_stop_len + 32);
                while cut < tail_window.len() && !tail_window.is_char_boundary(cut) {
                    cut += 1;
                }
                tail_window.drain(..cut);
            }
            if !text.trim().is_empty() {
                emitted_any_text = true;
            }
            session.push_delta(&text, generated, prompt_tokens, tps);
        }

        if step % 4 == 0 {
            update_status(|s| {
                s.tokens_generated = generated;
                s.prompt_tokens = prompt_tokens;
                s.tokens_per_sec = tps;
            });
        }

        if step + 1 >= max_gen {
            finish_reason = "length";
            break;
        }

        batch.clear();
        if let Err(e) = batch.add(token, pos, &[0], true) {
            update_status(|s| s.generating = false);
            session.finish(
                "error",
                generated,
                prompt_tokens,
                tps,
                Some(format!("Batch add failed: {e}")),
            );
            return;
        }
        pos += 1;

        if let Err(e) = ctx.decode(&mut batch) {
            update_status(|s| s.generating = false);
            session.finish(
                "error",
                generated,
                prompt_tokens,
                tps,
                Some(format!("Decode failed at token {generated}: {e}")),
            );
            return;
        }
    }

    let elapsed_secs = started.elapsed().as_secs_f64().max(0.001);
    let final_tps = generated as f64 / elapsed_secs;
    if !emitted_any_text && finish_reason == "stop" {
        let diag = if first_tokens_diag.is_empty() {
            "no tokens sampled".to_string()
        } else {
            first_tokens_diag.join(", ")
        };
        let msg = format!(
            "⚠️ Модель завершила ответ без текста [{diag}]. Если это Vision-модель (Qwen2.5-VL), для офлайн-кодинга на телефоне лучше скачать **qwen2.5-coder-1.5b** (1.04 ГБ)."
        );
        session.push_delta(&msg, generated, prompt_tokens, final_tps);
    }
    update_status(|s| {
        s.generating = false;
        s.tokens_generated = generated;
        s.prompt_tokens = prompt_tokens;
        s.tokens_per_sec = final_tps;
    });
    session.finish(finish_reason, generated, prompt_tokens, final_tps, None);
}

// ── Public Rust Entrypoints Called from C-ABI ───────────────────────────────

pub fn current_status() -> LlmStatusResponse {
    let eng = global_engine();
    let mut st = eng.status.lock().unwrap().clone();
    st.server_running = eng.server_running.load(Ordering::Relaxed);
    st.server_port = *eng.server_port.lock().unwrap();
    st
}

pub fn run_llm_load(req: LlmLoadRequest) -> LlmStatusResponse {
    // Cancel any active generation before switching models
    run_llm_stop_gen();
    let eng = global_engine();
    let (reply_tx, reply_rx) = mpsc::channel();
    if let Err(e) = eng
        .tx
        .lock()
        .unwrap()
        .send(ActorCmd::Load { req, reply: reply_tx })
    {
        let mut resp = LlmStatusResponse::default();
        resp.ok = false;
        resp.error = Some(format!("LLM actor channel closed: {e}"));
        return resp;
    }
    reply_rx.recv().unwrap_or_else(|_| {
        let mut resp = LlmStatusResponse::default();
        resp.ok = false;
        resp.error = Some("LLM actor terminated while loading model".into());
        resp
    })
}

pub fn run_llm_unload() -> LlmStatusResponse {
    run_llm_stop_gen();
    let eng = global_engine();
    let (reply_tx, reply_rx) = mpsc::channel();
    let _ = eng
        .tx
        .lock()
        .unwrap()
        .send(ActorCmd::Unload { reply: reply_tx });
    reply_rx.recv().unwrap_or_else(|_| current_status())
}

pub fn run_llm_clear_context() -> bool {
    let eng = global_engine();
    let (reply_tx, reply_rx) = mpsc::channel();
    let _ = eng
        .tx
        .lock()
        .unwrap()
        .send(ActorCmd::ClearContext { reply: reply_tx });
    reply_rx.recv().unwrap_or(false)
}

pub fn run_llm_stop_gen() -> bool {
    let eng = global_engine();
    if let Ok(guard) = eng.active_cancel.lock() {
        if let Some(ref flag) = *guard {
            flag.store(true, Ordering::Relaxed);
            return true;
        }
    }
    false
}

pub fn run_llm_start_gen(req: LlmStartGenRequest) -> LlmStartGenResponse {
    if !current_status().loaded {
        return LlmStartGenResponse {
            ok: false,
            session_id: 0,
            error: Some("No GGUF model is loaded in Rust LLM engine".into()),
        };
    }

    // Stop any previous generation cleanly
    run_llm_stop_gen();

    let eng = global_engine();
    let cancel = Arc::new(AtomicBool::new(false));
    *eng.active_cancel.lock().unwrap() = Some(cancel.clone());

    let session_id = eng.next_session_id.fetch_add(1, Ordering::Relaxed);
    let session = Arc::new(GenSession::new(cancel));
    {
        let mut map = eng.sessions.lock().unwrap();
        // Prune old finished sessions to bound memory
        if map.len() > 16 {
            map.retain(|_, s| !s.inner.lock().unwrap().done);
        }
        map.insert(session_id, session.clone());
    }

    if let Err(e) = eng
        .tx
        .lock()
        .unwrap()
        .send(ActorCmd::Generate { req, session })
    {
        return LlmStartGenResponse {
            ok: false,
            session_id: 0,
            error: Some(format!("LLM actor unavailable: {e}")),
        };
    }

    LlmStartGenResponse {
        ok: true,
        session_id,
        error: None,
    }
}

pub fn run_llm_poll_gen(session_id: u64, wait_ms: u64) -> LlmPollGenResponse {
    let eng = global_engine();
    let session_opt = eng.sessions.lock().unwrap().get(&session_id).cloned();
    let Some(session) = session_opt else {
        return LlmPollGenResponse {
            ok: false,
            session_id,
            delta: String::new(),
            done: true,
            tokens_generated: 0,
            prompt_tokens: 0,
            tokens_per_sec: 0.0,
            finish_reason: Some("error".into()),
            error: Some(format!("Unknown generation session {session_id}")),
        };
    };

    let resp = session.poll(session_id, wait_ms);
    if resp.done {
        eng.sessions.lock().unwrap().remove(&session_id);
    }
    resp
}

// ── Built-in Pure-Rust OpenAI-Compatible Local HTTP Server ──────────────────

fn write_http_json(stream: &mut TcpStream, status: &str, body: &str) {
    let hdr = format!(
        "HTTP/1.1 {status}\r\nContent-Type: application/json; charset=utf-8\r\nAccess-Control-Allow-Origin: *\r\nContent-Length: {}\r\nConnection: close\r\n\r\n",
        body.len()
    );
    let _ = stream.write_all(hdr.as_bytes());
    let _ = stream.write_all(body.as_bytes());
    let _ = stream.flush();
}

fn handle_http_client(mut stream: TcpStream) {
    let _ = stream.set_read_timeout(Some(Duration::from_secs(15)));
    let mut reader = BufReader::new(match stream.try_clone() {
        Ok(s) => s,
        Err(_) => return,
    });

    let mut request_line = String::new();
    if reader.read_line(&mut request_line).unwrap_or(0) == 0 {
        return;
    }
    let parts: Vec<&str> = request_line.split_whitespace().collect();
    if parts.len() < 2 {
        return;
    }
    let method = parts[0];
    let path = parts[1];

    let mut content_length: usize = 0;
    loop {
        let mut line = String::new();
        match reader.read_line(&mut line) {
            Ok(0) | Err(_) => break,
            Ok(_) => {
                let trimmed = line.trim();
                if trimmed.is_empty() {
                    break;
                }
                if let Some((k, v)) = trimmed.split_once(':') {
                    if k.trim().eq_ignore_ascii_case("content-length") {
                        content_length = v.trim().parse().unwrap_or(0);
                    }
                }
            }
        }
    }

    if method == "OPTIONS" {
        let _ = stream.write_all(
            b"HTTP/1.1 204 No Content\r\nAccess-Control-Allow-Origin: *\r\nAccess-Control-Allow-Headers: *\r\nAccess-Control-Allow-Methods: GET, POST, OPTIONS\r\nConnection: close\r\n\r\n",
        );
        return;
    }

    if path == "/health" {
        let st = current_status();
        let body = json!({
            "status": if st.loaded { "ok" } else { "no_model_loaded" },
            "engine": "quantum_core_rust",
            "model": st.model_name,
            "n_ctx": st.n_ctx,
            "kv_cache": st.kv_cache_type,
        })
        .to_string();
        write_http_json(&mut stream, "200 OK", &body);
        return;
    }

    if path == "/v1/models" || path == "/models" {
        let st = current_status();
        let data = if st.loaded {
            vec![json!({
                "id": st.model_name,
                "object": "model",
                "owned_by": "quantum_core_rust"
            })]
        } else {
            vec![]
        };
        let body = json!({ "object": "list", "data": data }).to_string();
        write_http_json(&mut stream, "200 OK", &body);
        return;
    }

    if method == "POST" && (path == "/v1/chat/completions" || path == "/chat/completions") {
        let cap = content_length.min(4 * 1024 * 1024);
        let mut body_bytes = vec![0u8; cap];
        if cap > 0 && reader.read_exact(&mut body_bytes).is_err() {
            write_http_json(&mut stream, "400 Bad Request", r#"{"error":"truncated body"}"#);
            return;
        }
        let parsed: Value = match serde_json::from_slice(&body_bytes) {
            Ok(v) => v,
            Err(e) => {
                write_http_json(
                    &mut stream,
                    "400 Bad Request",
                    &json!({"error": format!("invalid json: {e}")}).to_string(),
                );
                return;
            }
        };

        let mut messages = Vec::new();
        if let Some(arr) = parsed.get("messages").and_then(|v| v.as_array()) {
            for item in arr {
                let role = item
                    .get("role")
                    .and_then(|v| v.as_str())
                    .unwrap_or("user")
                    .to_string();
                let content = item
                    .get("content")
                    .and_then(|v| v.as_str())
                    .unwrap_or("")
                    .to_string();
                messages.push(LlmChatMsgInput { role, content });
            }
        }
        let stream_sse = parsed
            .get("stream")
            .and_then(|v| v.as_bool())
            .unwrap_or(false);
        let max_tokens = parsed
            .get("max_tokens")
            .and_then(|v| v.as_u64())
            .unwrap_or(2048) as u32;
        let temperature = parsed
            .get("temperature")
            .and_then(|v| v.as_f64())
            .unwrap_or(0.7) as f32;
        let top_p = parsed
            .get("top_p")
            .and_then(|v| v.as_f64())
            .unwrap_or(0.9) as f32;

        let started = run_llm_start_gen(LlmStartGenRequest {
            messages,
            prompt_override: None,
            max_tokens,
            temperature,
            top_p,
            top_k: 40,
            repeat_penalty: 1.12,
            seed: None,
            stop_sequences: vec![],
        });

        if !started.ok {
            write_http_json(
                &mut stream,
                "503 Service Unavailable",
                &json!({"error": started.error.unwrap_or_else(|| "engine busy".into())}).to_string(),
            );
            return;
        }

        let model_name = current_status().model_name;
        if stream_sse {
            let hdr = "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nCache-Control: no-cache\r\nAccess-Control-Allow-Origin: *\r\nConnection: close\r\n\r\n";
            if stream.write_all(hdr.as_bytes()).is_err() {
                run_llm_stop_gen();
                return;
            }
            loop {
                let poll = run_llm_poll_gen(started.session_id, 60);
                if !poll.delta.is_empty() {
                    let chunk = json!({
                        "id": format!("chatcmpl-qc-{}", started.session_id),
                        "object": "chat.completion.chunk",
                        "model": model_name,
                        "choices": [{
                            "index": 0,
                            "delta": {"content": poll.delta},
                            "finish_reason": null
                        }]
                    });
                    let line = format!("data: {chunk}\n\n");
                    if stream.write_all(line.as_bytes()).is_err() || stream.flush().is_err() {
                        run_llm_stop_gen();
                        return;
                    }
                }
                if poll.done {
                    let end_chunk = json!({
                        "id": format!("chatcmpl-qc-{}", started.session_id),
                        "object": "chat.completion.chunk",
                        "model": model_name,
                        "choices": [{
                            "index": 0,
                            "delta": {},
                            "finish_reason": poll.finish_reason.unwrap_or_else(|| "stop".into())
                        }],
                        "usage": {
                            "prompt_tokens": poll.prompt_tokens,
                            "completion_tokens": poll.tokens_generated,
                            "total_tokens": poll.prompt_tokens + poll.tokens_generated
                        }
                    });
                    let _ = stream.write_all(format!("data: {end_chunk}\n\ndata: [DONE]\n\n").as_bytes());
                    let _ = stream.flush();
                    break;
                }
            }
        } else {
            let mut full = String::new();
            let mut prompt_toks = 0u64;
            let mut comp_toks = 0u64;
            let mut finish = "stop".to_string();
            loop {
                let poll = run_llm_poll_gen(started.session_id, 60);
                full.push_str(&poll.delta);
                prompt_toks = poll.prompt_tokens;
                comp_toks = poll.tokens_generated;
                if poll.done {
                    if let Some(r) = poll.finish_reason {
                        finish = r;
                    }
                    break;
                }
            }
            let body = json!({
                "id": format!("chatcmpl-qc-{}", started.session_id),
                "object": "chat.completion",
                "model": model_name,
                "choices": [{
                    "index": 0,
                    "message": {"role": "assistant", "content": full},
                    "finish_reason": finish
                }],
                "usage": {
                    "prompt_tokens": prompt_toks,
                    "completion_tokens": comp_toks,
                    "total_tokens": prompt_toks + comp_toks
                }
            })
            .to_string();
            write_http_json(&mut stream, "200 OK", &body);
        }
        return;
    }

    write_http_json(&mut stream, "404 Not Found", r#"{"error":"not found"}"#);
}

pub fn run_llm_server_control(req: LlmServerControlRequest) -> LlmServerControlResponse {
    let eng = global_engine();
    match req.action.as_str() {
        "stop" => {
            eng.server_running.store(false, Ordering::SeqCst);
            *eng.server_port.lock().unwrap() = 0;
            update_status(|_| {});
            LlmServerControlResponse {
                ok: true,
                running: false,
                port: 0,
                base_url: String::new(),
                error: None,
            }
        }
        "status" => {
            let running = eng.server_running.load(Ordering::Relaxed);
            let port = *eng.server_port.lock().unwrap();
            LlmServerControlResponse {
                ok: true,
                running,
                port,
                base_url: if running && port > 0 {
                    format!("http://127.0.0.1:{port}/v1")
                } else {
                    String::new()
                },
                error: None,
            }
        }
        "start" => {
            if eng.server_running.load(Ordering::Relaxed) {
                let port = *eng.server_port.lock().unwrap();
                return LlmServerControlResponse {
                    ok: true,
                    running: true,
                    port,
                    base_url: format!("http://127.0.0.1:{port}/v1"),
                    error: None,
                };
            }
            let host = if req.bind_all { "0.0.0.0" } else { "127.0.0.1" };
            let port = if req.port == 0 { 8089 } else { req.port };
            let listener = match TcpListener::bind((host, port)) {
                Ok(l) => l,
                Err(e) => {
                    return LlmServerControlResponse {
                        ok: false,
                        running: false,
                        port: 0,
                        base_url: String::new(),
                        error: Some(format!("Failed to bind {host}:{port}: {e}")),
                    };
                }
            };
            let _ = listener.set_nonblocking(true);
            eng.server_running.store(true, Ordering::SeqCst);
            *eng.server_port.lock().unwrap() = port;
            update_status(|_| {});

            let running_flag = eng.server_running.clone();
            let _ = thread::Builder::new()
                .name("quantum-llm-http".into())
                .spawn(move || {
                    while running_flag.load(Ordering::Relaxed) {
                        match listener.accept() {
                            Ok((stream, _)) => {
                                let _ = stream.set_nonblocking(false);
                                thread::spawn(move || handle_http_client(stream));
                            }
                            Err(ref e) if e.kind() == std::io::ErrorKind::WouldBlock => {
                                thread::sleep(Duration::from_millis(50));
                            }
                            Err(_) => break,
                        }
                    }
                });

            LlmServerControlResponse {
                ok: true,
                running: true,
                port,
                base_url: format!("http://127.0.0.1:{port}/v1"),
                error: None,
            }
        }
        other => LlmServerControlResponse {
            ok: false,
            running: eng.server_running.load(Ordering::Relaxed),
            port: *eng.server_port.lock().unwrap(),
            base_url: String::new(),
            error: Some(format!("Unknown server action: {other}")),
        },
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_utf8_stream_accumulator_handles_split_cyrillic_and_emoji() {
        let mut pending = Vec::new();
        let src = "Привет 🚀 код!".as_bytes();
        let mut reconstructed = String::new();
        for &b in src {
            pending.push(b);
            reconstructed.push_str(&drain_valid_utf8(&mut pending));
        }
        assert!(pending.is_empty());
        assert_eq!(reconstructed, "Привет 🚀 код!");
    }

    #[test]
    fn test_llm_status_and_missing_file_error() {
        let st = current_status();
        assert!(st.ok);
        let missing = run_llm_load(LlmLoadRequest {
            model_path: "/nonexistent/does_not_exist_12345.gguf".into(),
            n_ctx: 4096,
            n_batch: 512,
            threads: 4,
            gpu_layers: 0,
            use_mmap: true,
            use_mlock: false,
            kv_cache_type: "q8_0".into(),
            flash_attention: true,
            cpu_moe: false,
        });
        assert!(!missing.ok);
        assert!(missing.error.is_some());
    }
}

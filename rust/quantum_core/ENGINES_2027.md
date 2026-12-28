# QuantumIDE Native Rust Engines — Status & Optional Feature Matrix (2027)

## Active by Default (0 C-toolchain deps, Android `cargo-ndk` safe)

| Engine | Module | Purpose |
|---|---|---|
| **Trigram Inverted Index** | `src/trigram_index.rs` | Literal workspace search (`29×–44×` faster than disk grep) |
| **SIMD Rope Find (Zero-Copy)** | `src/rope_doc.rs` + `src/zerocopy.rs` | `memchr::memmem` + `NativeFinalizer` (`6×–11×` vs Dart, `39×–79×` vs JSON) |
| **VT100 Binary Batch + Screen Grid** | `src/vt_batch.rs` + `src/vt_grid.rs` | Zero-JSON packed ops (`2×–16×` vs Dart), scrollback + alt-screen (`CSI ?1049h/l`) |
| **Project Graph + Binary Cache** | `src/project_graph.rs` + `src/mmap_cache.rs` | Parallel `rayon` graph + `.qbg` binary cache + `memmap2` zero-copy read |
| **Pure-Rust ACID DB (`redb`)** | `src/redb_store.rs` | Crash-safe B-tree KV database (`redb v2.6.4`, zero C deps) |
| **Pure-Rust HNSW Vector Index** | `src/hnsw_index.rs` | Multi-layer ANN graph with 4× unrolled NEON-friendly cosine |
| **Semantic Search TTL + `Arc` Cache** | `src/intel.rs` | `Arc<CachedDoc>`, 1 parallel `rayon` stat, 1500ms TTL snapshot |
| **Pure-Rust Git Engine** | `src/git_engine.rs` | Zero-PRoot git status, diff, commits, HEAD blobs |
| **Zero-Regex Syntax Highlighter** | `src/highlight.rs` | Packed `u32` triplets (`5.9 µs/line`) |

## Heavy Optional Engines (enable deliberately per target ABI)

These engines carry significant binary size or C cross-compilation cost and are NOT
enabled in the default 3-ABI Android APK build:

1. **`tree-sitter`** (+150–400 KB/language, C grammars via `cargo-ndk`): incremental AST replacing regex highlighting/folding.
2. **`oxc`** (heavy Rust JS/TS parser/linter): 50×–100× faster than ESLint/TSServer inside PRoot.
3. **`gix` (`gitoxide`)** (+1–3 MB/ABI): full pure-Rust git operations (blame, merge, packfiles).
4. **`tantivy`** (+4–8 MB/ABI): Lucene-class BM25 disk index for 10,000–100,000+ file repos.
5. **`rkyv`** (zero-copy serde alternative): optional drop-in serializer over `mmap_cache.rs`.

## Local AI Hardware Acceleration (Already Integrated)

- **`llama_flutter_android`**: Vulkan GPU probing (`vulkanSupported`, `recommendedGpuLayers`, `gpuLayers`).
- **`flutter_edge_ai` / `litertlm_dart`**: On-device LiteRT-LM / Gemini Nano backend.

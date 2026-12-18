# Quantum IDE - Project Architecture & Agent Instructions

This document defines the core architecture, conventions, and engineering rules for **QuantumIDE**. All code modifications must strictly adhere to these guidelines.

---

## 1. Project Overview & Tech Stack

QuantumIDE is an AI-powered mobile and desktop IDE built with Flutter and a native Rust performance engine.

- **SDK**: Flutter 3.50+ / Dart 3.11+ (`sdk: ^3.11.0` in `pubspec.yaml`)
- **State Management**: [Riverpod 3](https://pub.dev/packages/flutter_riverpod) (`flutter_riverpod: ^3.5.0`)
- **Routing**: [GoRouter](https://pub.dev/packages/go_router) (`go_router: ^18.2.1`)
- **Code Editor**: Local `packages/code_forge` + unified `re_highlight` syntax engine
- **Terminal & Shell**: Local `packages/conduit_vt` + `flutter_pty` + Ubuntu 24.04 PRoot sandbox (or native Root mode)
- **Native Rust Core**: `rust/quantum_core` (`ignore`, `grep-searcher`, `nucleo-matcher`, `similar`, `vte`, polyglot AST/diagnostics) bridged via `packages/quantum_core_ffi` (`dart:ffi` + `ffigen` + Web stub fallback)
- **Autonomous AI Agent (Roxum)**: Local `packages/quantum_agent` loop + `lib/features/ai_assistant/roxum/` (LSP/AST/Git/Test/SQLite/GenUI/askUser tools, deferred tool schemas, MCP client with Dart & Flutter official MCP preset, Hermes memory, worktree subagents)
- **Markdown & Rendering**: Unified `gpt_markdown` + `ReHighlightCodeView` (`lib/shared/widgets/code_block.dart`)
- **Android Native Bridge**: `MainActivity.kt` (bounded `ExecutorService`), `GalleryBridge.kt` (`MediaStore`/`FileProvider`), `NativeCoreBridge.kt` + `jnigen.yaml` + `lib/core/services/native_bridge.dart`, R8 shrinking (`isMinifyEnabled = true`, `isShrinkResources = true`) & per-ABI split APKs
- **Design System**: Material 3, `flex_color_scheme`, Lucide icons (`flutter_lucide`), Outfit & JetBrains Mono fonts
- **Logging**: [Talker](https://pub.dev/packages/talker_flutter) (`TalkerService`)
- **Localization**: Flutter l10n with ARB files (`lib/l10n/`)

---

## 2. Directory Layout & Modular Structure

```text
rust/
└── quantum_core/                  # Native Rust cdylib (grep, glob, nucleo fuzzy, AST, diff, vte)
packages/
├── code_forge/                    # Custom high-performance Flutter code editor + LSP UI
├── conduit_vt/                    # Custom VT100/ANSI terminal emulator + ZMODEM
├── quantum_agent/                 # Pure-Dart provider-agnostic autonomous agent loop
└── quantum_core_ffi/              # FFIgen Dart bindings + Isolate.run wrapper + Web stub
lib/
├── main.dart                      # App entry point
├── app.dart                       # MaterialApp, theme configuration, router attachment
├── core/
│   ├── models/                    # Global core data models (diagnostics, chat/tool models)
│   ├── providers/                 # Top-level providers (locale, theme)
│   ├── router/                    # GoRouter configuration (app_router.dart)
│   ├── services/                  # Runtime, LSP, Git, Diff, TODO, Symbol Index, NativeBridge, Updater
│   ├── theme/                     # Glassmorphic theming & QuantumContextX extensions
│   └── utils/                     # Path converters (host <-> PRoot sandbox), workspace walker
├── features/
│   ├── agent/                     # Agent engine, storage tools, hooks, memory
│   ├── ai_assistant/roxum/        # Roxum chat UI, tool catalog, GenUI surfaces, subagents
│   ├── editor/                    # Code editor tabs, diagnostics, accessory bar
│   ├── file_explorer/             # Project tree, bookmarks, Rust-accelerated search & disk analyzer
│   ├── gallery/                   # AI-generated image gallery + Android MediaStore bridge
│   ├── git/                       # Git status, commits, visual diffs
│   ├── home/                      # Project dashboard, settings, local servers
│   ├── mcp/                       # MCP Center & Marketplace (incl. Dart/Flutter MCP)
│   ├── preview/                   # In-app WebView preview & console
│   ├── providers/                 # OpenAI, Anthropic, Gemini, Local GGUF providers
│   └── terminal/                  # PTY terminal tabs, virtual keyboard
├── models/                        # Cross-feature data models
└── shared/                        # Reusable UI widgets (CodeBlock, IdeDialog, IdePanelHeader)
```

---

## 3. Strict Coding Conventions & Performance Rules

All code must comply with `analysis_options.yaml`:

1. **Zero Memory Leaks (Enforced via `leak_tracker_flutter_testing`)**:
   - NEVER instantiate `ScrollController()`, `TextEditingController()`, `FocusNode()`, `Timer`, or `StreamSubscription` inside `build()` or dialog builders without a `StatefulWidget` or `.whenComplete(ctrl.dispose)`.
   - Every controller, focus node, timer, and stream subscription MUST be disposed/cancelled in `dispose()`.
   - In Riverpod 3 `ConsumerStatefulWidget`, save notifier references in `initState` if cleanup is needed in `dispose()` (never call `ref.read` inside `dispose()`).

2. **UI Anti-Jank & Off-Thread Execution**:
   - **Never call `MediaQuery.of(context)`** — always use scoped selectors (`MediaQuery.sizeOf(context)`, `MediaQuery.viewInsetsOf(context)`, `MediaQuery.paddingOf(context)`, or `context.screenSize` from `context_extensions.dart`).
   - Offload heavy I/O, regex search, diffing, AST indexing, and disk scanning to **Rust (`QuantumCoreBridge.instance`)** or `Isolate.run(...)` with generation/cancellation checks.
   - Never perform synchronous `SharedPreferences` serialization on high-frequency streaming ticks (debounce ≥ 1s and flush on completion/`ref.onDispose`).

3. **Modern Flutter & Dart 3.11+ Idioms**:
   - Use `Row(spacing: ...)` and `Column(spacing: ...)` instead of boilerplate `SizedBox(height/width: ...)` spacers.
   - Use Dart 3.10+ dot shorthands (`.start`, `.center`, `.all(12)`, `.circular(14)`) in new UI code where the target type is unambiguous.
   - Use `const SizedBox.shrink()` instead of empty `Container()`.
   - Prefer `const` constructors, `final` locals, and single quotes.
   - Always check `if (!mounted) return;` / `if (!context.mounted) return;` across `await` boundaries.

4. **Logging & Diagnostics**:
   - **Never use `print()`**. Route errors and telemetry to `TalkerService`.

5. **Single-Engine Discipline**:
   - Markdown rendering: **`gpt_markdown` only** (do NOT re-add `flutter_markdown` or `flutter_markdown_plus`).
   - Syntax highlighting: **`re_highlight` / `ReHighlightCodeView` only** (do NOT re-add `flutter_highlight`).

6. **Sandbox, Symlink Safety & Cross-OS Paths**:
   - All agent file operations MUST go through `WorkspacePathResolver` (which enforces workspace containment including symlink target resolution) or fail-closed `StorageTools` (`allowedRoots.isNotEmpty`).
   - Never interpolate untrusted file paths/refs into shell strings without single-quote escaping.

---

## 4. Verification Workflow

Before completing any change:
1. Run `cargo test --release` in `rust/quantum_core` if touching Rust code.
2. Run `dart analyze` and `dart test` in `packages/quantum_core_ffi` and `packages/quantum_agent` when touching those packages.
3. Run `flutter analyze` and `flutter test` (including `test/memory_leak_regression_test.dart` and `test/agent_v2_upgrades_test.dart`).
4. Keep git working trees free of `rust/*/target/` and temporary build artifacts.

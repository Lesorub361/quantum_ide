---
name: flutter-development
description: >-
  Use this skill when developing, refactoring, analyzing, or fixing Flutter, Dart, and Rust FFI code in QuantumIDE.
---

# Flutter, Dart & Rust FFI Quality Guide for QuantumIDE

## 1. Code Analysis & Testing

```bash
# Rust core tests & release library
cd rust/quantum_core && cargo test --release

# Pure-Dart local packages
cd packages/quantum_core_ffi && dart analyze && dart test
cd packages/quantum_agent && dart analyze && dart test

# Full Flutter app
flutter analyze
flutter test
```

## 2. Mandatory Performance & Leak Guardrails

- **No `MediaQuery.of(context)`**: Use `MediaQuery.sizeOf(context)`, `MediaQuery.viewInsetsOf(context)`, `MediaQuery.paddingOf(context)`, or `context.screenSize` (`lib/core/theme/context_extensions.dart`).
- **No leaked controllers/timers**: Every `ScrollController`, `TextEditingController`, `FocusNode`, `Timer`, and `StreamSubscription` must be owned by a `State` (or disposed in `.whenComplete(...)` for dialogs) and cleaned up in `dispose()`.
- **No heavy work on the UI isolate**: Prefer `QuantumCoreBridge.instance` (Rust FFI) with an `Isolate.run(...)` Dart fallback for file walking, grep, fuzzy search, diffing, and symbol indexing.
- **No duplicate packages**: Use `gpt_markdown` for Markdown and `re_highlight` (`ReHighlightCodeView`) for syntax highlighting.

## 3. Modern Flutter / Dart 3.11+ Style

- Prefer `Row(spacing: 8, children: [...])` / `Column(spacing: 12, children: [...])` over `SizedBox` spacers.
- Prefer Dart dot shorthands (`.start`, `.center`, `.all(12)`, `.circular(12)`) in new widgets.
- Use `const SizedBox.shrink()` instead of empty `Container()`.
- Check `if (!mounted) return;` / `if (!context.mounted) return;` after every `await`.
- Never call `ref.read(...)` inside `dispose()` under Riverpod 3 — cache notifier references in `initState`.
- Never use `print()` — log via `TalkerService`.

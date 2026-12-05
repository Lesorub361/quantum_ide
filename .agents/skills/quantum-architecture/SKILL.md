---
name: quantum-architecture
description: >-
  Use this skill when reading, navigating, adding, or modifying services, features, or architectural components in QuantumIDE.
---

# QuantumIDE Architecture Guide

This skill guides the agent in understanding and extending the architecture of the QuantumIDE application.

## 1. Architecture Tiers

### A. Core Platform & Runtime Layer (`lib/core/services/`)
- `runtime_service.dart`: Manages the PRoot Ubuntu sandbox on Android/Linux. Handles mounting internal storage, managing environment variables, starting the rootfs, and running shell commands (`runCommand`, `runCommandDetailed`, `runCommandStream`).
- `pty/`: Conditional PTY bridge (`pty_facade.dart` → `pty_native.dart` / `pty_stub.dart`) feeding the Conduit terminal (`features/terminal/conduit/`).
- `lsp_service.dart` + `lsp/`: JSON-RPC language servers (TypeScript, HTML, CSS, Dart) inside the PRoot sandbox.
- `settings_services` (`settings_service.dart`): persisted app/user preferences.
- Service providers are declared next to their services (e.g. `runtimeServiceProvider` at the bottom of `runtime_service.dart`). There is no global `service_providers.dart`.

### B. AI stack (`lib/features/`)
There are two separate agents. Do not add another one.
- `features/ai_assistant/roxum/`: the IDE chat/agent panel (`RoxumChatPanel`, `RoxumChatNotifier`), agentic tools (`roxum_agentic_tools.dart`), tool catalog and toggles (`roxum_tool_catalog.dart`), provider factory and skill loader.
- `features/agent/`: reusable ReAct loop (`data/agent_engine.dart`), tool/event models, MCP-independent built-in tools.
- `features/providers/`: AI provider abstraction (`data/openai_compatible_provider.dart`, `data/openai_streaming.dart`) used by both agents.
- `features/mcp/`: Model Context Protocol client and management UI.
- PocketStrike (`features/pocketstrike/`, `features/chat/`) is the embedded local-model workstation; it does not use the workspace tools.

### C. Feature Modules (`lib/features/`)
Each feature module contains:
- `data/` or `services/`: Feature-specific data sources and business logic.
- `presentation/`: UI screens (`pages/`) and reusable modular widgets (`widgets/`).
- `providers/`: Riverpod providers managing UI state for the feature.

Key features:
- `features/editor/`: `code_forge` editor, tabs bar, diff gutters, `KeyboardAccessoryBar`, `FileDrawer` activity bar.
- `features/terminal/`: Terminal tabs, virtual keys, session manager, run/build panels (`run_build_panels.dart`).
- `features/file_explorer/`: File tree, bookmarks, search, disk analyzer.
- `features/git/`: Visual staging, commits, branches, conflict resolver.

## 2. Standard Service Pattern

When implementing or modifying a service in `lib/core/services/`:
1. Implement a class extending `ChangeNotifier` (or a plain class with `dispose()` method).
2. Clean up streams, processes, and timers in `dispose()`.
3. Expose the service via a provider in the same file (or the closest `*_providers.dart`):
```dart
final myServiceProvider = Provider<MyService>((ref) {
  final service = MyService();
  ref.onDispose(() => service.dispose());
  return service;
});
```

## 3. Localization

User-visible strings come from `AppLocalizations.of(context)!.key` (ARB files in `lib/l10n/`). Never put a getter name into a string literal — `'AppLocalizations.of(context)!.foo'` renders as raw text. If the lookup has to live inside a `const` widget, drop the `const`.

## 4. Asynchronous Operations & UI Safety
- Never call `setState` or access `context` after an `await` without verifying `mounted`:
```dart
if (!context.mounted) return;
```
- Route exceptions to `talker`:
```dart
ref.read(talkerServiceProvider).error('Failed to start runtime', error, stackTrace);
```

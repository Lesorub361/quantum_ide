# quantum_agent

Pure-Dart agent core for QuantumIDE: provider-agnostic and UI-agnostic. It has no Flutter dependency, so it can be tested directly with `dart`.

## Layout

| File | Purpose |
|---|---|
| `src/agent_loop.dart` | `AgentLoop`: think → act → observe, budgets (optional unlimited `maxSteps: null`, tokens/time), retries, parallel read-only tools, `deferredTools` on-demand schema activation, `followUpMessages` multimodal injection, `beforeFinish` Zero-Error Loop gate, hooks, forced summary on budget exhaustion or stall |
| `src/guardrails.dart` | `Guardrails`: exact-repeat, **stagnation** (varied empty searches including shell `grep`/`find`), and no-progress detectors; nudge → block → escalate |
| `src/context_manager.dart` | `ContextManager`: cache-preserving prefix stability (`preserveCacheUntilBudget`), shrinking old tool results, dropping middle turns without orphaning tool results, emergency compaction levels |
| `src/permissions.dart` | `PermissionPolicy`: `ask` / `autoEdit` / `autonomous`, `alwaysConfirm`, and `tool(glob)` allow/deny patterns |
| `src/hooks.dart` | `AgentHooks` & `CompositeHooks`: `beforeTool` (proceed/modify/block), `afterTool`, and `onStop` lifecycle hooks |
| `src/skills.dart` | `SkillRegistry` & `UseSkillTool`: multi-root `SKILL.md` discovery (workspace overrides global), progressive-disclosure catalog, on-demand loading |
| `src/prompt_builder.dart` | `PromptBuilder` & `EnvironmentSnapshot`: hierarchical `AGENTS.md` / `.quantumrules` loading, host/ARM64 runtime context, build diagnostic protocol |
| `src/tool.dart`, `src/output_store.dart` | `Tool` contract, `ToolOutcome` (with hints & empty-result detection), `InMemoryOutputStore` + head/tail truncation (`2000` head + `6000` tail) |
| `src/provider.dart`, `src/events.dart`, `src/messages.dart` | `LlmProvider` interface, stream events (`TextReplace`, `ReasoningDelta`, `Usage` with `reasoningTokens`/`cachedTokens`/`costUsd`), loop events (`AgentFinished.messages` transcript snapshot), message types |
| `src/tools/*` | Built-in tools: `readFile`, `writeFile`, `editFile`, `listDir`, `glob`, `grep`, `readOutput`, `shell`, `updatePlan`, `delegateSubagent`, `searchTools`; `Workspace` sandbox with rollback |
| `src/next/*` | 2027 suite: `fallback_provider` + `error_classifier`, `injection_guard`, `step_checkpoints`, `docs_lookup`, `hashed_embedder` (offline sub-word embeddings + RRF), `pixel_diff`, `crash_analyzer`, `local_mcp_server`, `agent_eval` |
| `lib/testing/fake_provider.dart` | Scripted `FakeProvider` for deterministic tests |

## App Integration

`lib/features/agent/data/agent_engine.dart` bridges `quantum_agent` into the Flutter app (`RoxumChatNotifier` and PocketStrike `ChatController`) with the unified `AgentEngine` API while adding:
- Unlimited step execution (`maxSteps: null`) protected by stagnation-aware loop guards (catching varied empty `runCommand` `grep`/`find` calls even behind `cd ... &&`)
- Full output storage + `readOutput` paging for large build logs
- Cross-turn wire transcript continuity (`AgentFinished.messages`) with immutable `messages[0]` for warm KV prompt caching
- Multimodal visual UI self-check (`captureUiPreview` → `followUpMessages` PNG injection for vision models)
- Progressive skills (`useSkill`), live collapsible checklist & Architect/Plan mode (`updatePlan`), offline symbol index (`findSymbol`/`findReferences`), Smart Model Routing for parallel read-only subagents, deferred MCP tool schema loading + on-demand activation (`searchTools` → `activateDeferredTools`), persistent disk turn checkpoints, and lifecycle hooks (`AgentHooks`)

## Tests

`dart test` fails on this Android Dart build (missing platform dill), so run each suite directly:

```bash
dart analyze
dart run test/agent_loop_test.dart
dart run test/core_test.dart
dart run test/extensions_test.dart
```

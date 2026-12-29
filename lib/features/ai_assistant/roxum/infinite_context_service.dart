import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quantum_core_ffi/quantum_core_ffi.dart';

/// Thin Dart facade over the native Rust Virtual 1M+ Token Infinite Context
/// Engine (`redb` + `HNSW` + `Trigram` + `mmap` `.qbg` ProjectGraph).
///
/// Stores persistent memories per workspace inside
/// `<workspace>/.quantum_ide/infinite_context.redb` and packs only the most
/// relevant `maxTokens` into each turn so local 4K–8K models stay fast while
/// seeing the whole project and past decisions.
class InfiniteContextService {
  InfiniteContextService._();
  static final InfiniteContextService instance = InfiniteContextService._();

  String _dbPathFor(String workspace) =>
      p.join(workspace.trim(), '.quantum_ide', 'infinite_context.redb');

  /// Persists a concise memory item (`edit`, `decision`, `chat`, `note`) into
  /// the workspace's ACID `redb` database + in-memory HNSW vector index.
  Future<void> remember({
    required String workspace,
    required String text,
    String kind = 'note',
  }) async {
    final ws = workspace.trim();
    final clean = text.trim();
    if (ws.isEmpty || clean.isEmpty || !QuantumCoreBridge.instance.isAvailable) {
      return;
    }
    if (!Directory(ws).existsSync()) return;
    await QuantumCoreBridge.instance.infiniteCtxRemember(
      dbPath: _dbPathFor(ws),
      workspace: ws,
      kind: kind,
      text: clean,
    );
  }

  /// Queries long-term memory + ProjectGraph + Trigram index under a strict
  /// token budget and returns a ready-to-inject Markdown context pack.
  Future<String> buildContextPack({
    required String workspace,
    required String query,
    int maxTokens = 900,
  }) async {
    final ws = workspace.trim();
    final q = query.trim();
    if (ws.isEmpty || q.isEmpty || !QuantumCoreBridge.instance.isAvailable) {
      return '';
    }
    if (!Directory(ws).existsSync()) return '';
    final res = await QuantumCoreBridge.instance.infiniteCtxQuery(
      dbPath: _dbPathFor(ws),
      workspace: ws,
      query: q,
      maxTokens: maxTokens,
    );
    if (res == null || res['ok'] != true) return '';
    return (res['context_pack'] as String? ?? '').trim();
  }
}

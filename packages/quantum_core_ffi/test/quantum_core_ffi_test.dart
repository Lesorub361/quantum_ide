import 'dart:io';
import 'dart:typed_data';

import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:test/test.dart';

void main() {
  final soPath =
      '${Directory.current.path}/../../rust/quantum_core/target/release/libquantum_core.so';
  final hasNative = File(soPath).existsSync();

  setUpAll(() {
    if (hasNative) {
      QuantumCoreBridge.instance.configureLibraryPath(soPath);
    }
  });

  test('loads native Rust library and reports version', () {
    if (!hasNative) return;
    expect(QuantumCoreBridge.instance.isAvailable, isTrue);
    expect(QuantumCoreBridge.instance.version, startsWith('quantum_core/'));
  });

  test('grep, fuzzy, outline, readSymbol, diff, diagnostics, vtBatch over FFI', () async {
    if (!hasNative) return;
    final bridge = QuantumCoreBridge.instance;

    // 1. Fuzzy match (nucleo)
    final hits = await bridge.fuzzyMatch(
      query: 'rcn',
      items: const [
        'lib/main.dart',
        'lib/features/ai_assistant/roxum/roxum_chat_notifier.dart',
        'lib/core/services/runtime_service.dart',
      ],
    );
    expect(hits, isNotNull);
    expect(hits!.first.index, 1);

    // 2. Diff (similar)
    final diff = await bridge.diff(
      original: 'a\nb\nc\n',
      current: 'a\nb_mod\nc\nd\n',
      includeUnified: true,
    );
    expect(diff, isNotNull);
    expect(diff!.ok, isTrue);
    expect(diff.addedLines, 2);
    expect(diff.removedLines, 1);
    expect(diff.unified, contains('+d'));

    // 3. Diagnostics
    final diags = bridge.diagnosticsSync('test.dart', 'void main() { if (true) { }\n');
    expect(diags, isNotNull);
    expect(diags, isNotEmpty);

    // 4. VT batch parser
    final ops = bridge.parseVtBatchSync(
      Uint8List.fromList('\x1b[32mOK\x1b[0m\r\n'.codeUnits),
    );
    expect(ops, isNotNull);
    expect(ops!.length, greaterThanOrEqualTo(4));

    // 5. Real workspace grep & AST index on QuantumIDE
    final ws = Directory('${Directory.current.path}/../..').resolveSymbolicLinksSync();
    final tok = bridge.createCancelToken();
    final swGrep = Stopwatch()..start();
    final grepRes = await bridge.grep(
      workspace: ws,
      query: 'ScrollController',
      caseSensitive: true,
      wholeWord: true,
      glob: '*.dart',
      cancelTokenId: tok,
    );
    swGrep.stop();
    bridge.freeCancelToken(tok);
    expect(grepRes, isNotNull);
    expect(grepRes!.ok, isTrue);
    expect(grepRes.totalMatches, greaterThan(10));

    final swSym = Stopwatch()..start();
    final syms = await bridge.indexWorkspaceSymbols(
      workspace: ws,
      query: 'RoxumChatNotifier',
      limit: 10,
    );
    swSym.stop();
    expect(syms, isNotNull);
    expect(syms, isNotEmpty);

    // 6. readSymbol on a real file
    final body = await bridge.readSymbol(
      '$ws/lib/core/services/diff_service.dart',
      'DiffService',
      maxLines: 80,
    );
    expect(body, isNotNull);
    expect(body, isNotEmpty);
    expect(body!.first.body, contains('calculateDiff'));

    stdout.writeln(
      '[Dart->Rust FFI BENCH] grep (${grepRes.filesScanned} files, ${grepRes.totalMatches} hits): '
      '${swGrep.elapsedMilliseconds}ms | AST index: ${swSym.elapsedMilliseconds}ms',
    );
  });
}

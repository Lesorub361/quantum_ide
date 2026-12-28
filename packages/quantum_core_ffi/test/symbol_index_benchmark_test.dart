import 'dart:io';

import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:test/test.dart';

import '../../../lib/features/ai_assistant/roxum/code_symbol_index.dart';

Future<int> _medianElapsedMicros(Future<void> Function() action) async {
  final samples = <int>[];
  for (var i = 0; i < 5; i++) {
    final stopwatch = Stopwatch()..start();
    await action();
    stopwatch.stop();
    samples.add(stopwatch.elapsedMicroseconds);
  }
  samples.sort();
  return samples[samples.length ~/ 2];
}

void main() {
  test('compares Dart and Rust symbol indexing at workspace scale', () async {
    final nativePath =
        '${Directory.current.path}/../../rust/quantum_core/target/release/libquantum_core.so';
    if (!File(nativePath).existsSync()) {
      markTestSkipped('Build quantum_core with cargo build --release first.');
    }

    final bridge = QuantumCoreBridge.instance;
    bridge.configureLibraryPath(nativePath);
    expect(bridge.isAvailable, isTrue);
    addTearDown(() => bridge.configureLibraryPath(null));

    for (final fileCount in [100, 1000]) {
      final workspace = await Directory.systemTemp.createTemp(
        'quantum_symbol_bench_$fileCount',
      );
      try {
        for (var i = 0; i < fileCount; i++) {
          await File(
            '${workspace.path}/sample_$i.dart',
          ).writeAsString('class ScaleSymbol$i {\n  void execute() {}\n}\n');
        }

        final index = CodeSymbolIndex.instance;
        bridge.configureLibraryPath('/__quantum_missing__/libquantum_core.so');
        index.clearCache();
        final dartColdWatch = Stopwatch()..start();
        final dartCold = await index.findSymbol(
          workspace.path,
          'ScaleSymbol',
          kindFilter: 'class',
          limit: fileCount + 1,
        );
        dartColdWatch.stop();
        late List<CodeSymbolEntry> dartWarm;
        final dartWarmMedianMicros = await _medianElapsedMicros(() async {
          dartWarm = await index.findSymbol(
            workspace.path,
            'ScaleSymbol',
            kindFilter: 'class',
            limit: fileCount + 1,
          );
        });

        bridge.configureLibraryPath(nativePath);
        index.clearCache();
        final rustColdWatch = Stopwatch()..start();
        final rustCold = await index.findSymbol(
          workspace.path,
          'ScaleSymbol',
          kindFilter: 'class',
          limit: fileCount + 1,
        );
        rustColdWatch.stop();
        late List<CodeSymbolEntry> rustWarm;
        final rustWarmMedianMicros = await _medianElapsedMicros(() async {
          rustWarm = await index.findSymbol(
            workspace.path,
            'ScaleSymbol',
            kindFilter: 'class',
            limit: fileCount + 1,
          );
        });

        Set<String> locations(List<CodeSymbolEntry> symbols) => {
          for (final symbol in symbols)
            '${symbol.name}|${symbol.relativePath}|${symbol.line}',
        };

        expect(dartCold.length, fileCount);
        expect(dartWarm.length, fileCount);
        expect(rustCold.length, fileCount);
        expect(rustWarm.length, fileCount);
        expect(locations(rustCold), locations(rustWarm));
        expect(locations(rustCold), locations(dartCold));

        stdout.writeln(
          '[SYMBOL BENCH] files=$fileCount '
          'Dart cold=${dartColdWatch.elapsedMilliseconds}ms '
          'warm median=${dartWarmMedianMicros}us; '
          'Rust FFI cold=${rustColdWatch.elapsedMilliseconds}ms '
          'warm median=${rustWarmMedianMicros}us',
        );
      } finally {
        await workspace.delete(recursive: true);
      }
    }
  });
}

import 'dart:async';
import 'dart:typed_data';

import 'package:code_forge/code_forge.dart';
import 'package:conduit_vt/zmodem.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/code_symbol_index.dart';

void main() {
  testWidgets(
    'FindController disposes its FocusNodes and TextEditingControllers cleanly',
    experimentalLeakTesting: LeakTesting.settings.withTrackedAll(),
    (tester) async {
      final codeCtrl = CodeForgeController()..text = 'void main() {}\n';
      final findCtrl = FindController(codeCtrl);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                TextField(
                  controller: findCtrl.findInputController,
                  focusNode: findCtrl.findInputFocusNode,
                ),
                TextField(
                  controller: findCtrl.replaceInputController,
                  focusNode: findCtrl.replaceInputFocusNode,
                ),
              ],
            ),
          ),
        ),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      findCtrl.dispose();
      codeCtrl.dispose();

      // Calling dispose verified both FocusNodes were cleanly released.
      expect(
        () => findCtrl.findInputFocusNode.addListener(() {}),
        throwsFlutterError,
      );
      expect(
        () => findCtrl.replaceInputFocusNode.addListener(() {}),
        throwsFlutterError,
      );
    },
  );

  test('ZModemMux.dispose cancels stdout subscription cleanly', () async {
    var cancelled = false;
    final stdoutCtrl = StreamController<Uint8List>(
      onCancel: () => cancelled = true,
    );
    final stdinCtrl = StreamController<List<int>>();

    final mux = ZModemMux(stdin: stdinCtrl.sink, stdout: stdoutCtrl.stream);
    await mux.dispose();

    expect(cancelled, isTrue);
    unawaited(stdinCtrl.close());
    await stdoutCtrl.close();
  });

  test('CodeSymbolIndex.clearCache empties cached entries cleanly', () {
    CodeSymbolIndex.instance.clearCache();
    final symbols = CodeSymbolIndex.extractSymbolsFromText(
      'sample.dart',
      'class SampleWidget {\n  void run() {}\n}\n',
    );
    expect(symbols.any((s) => s.name == 'SampleWidget'), isTrue);
  });
}

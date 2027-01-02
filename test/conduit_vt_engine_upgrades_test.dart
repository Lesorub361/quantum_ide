import 'dart:convert';

import 'package:conduit_vt/conduit_vt.dart';
import 'package:conduit_vt/src/ui/custom_text_edit.dart';
import 'package:conduit_vt/src/ui/painter.dart';
import 'package:conduit_vt/src/utils/unicode_v11.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_ide/features/terminal/conduit/conduit_keyboard_controller.dart';
import 'package:quantum_ide/features/terminal/engine/quantum_link_detector.dart';
import 'package:quantum_ide/features/terminal/engine/terminal_output_pipe.dart';

void main() {
  group('Android IME diffing (CustomTextEditState.computeImeTextDiff)', () {
    test('handles Cyrillic insertion, multi-backspace, boundary replace, and stale echo', () {
      // Normal Cyrillic insertion
      final ins = CustomTextEditState.computeImeTextDiff('  ', '  привет');
      expect(ins.backspaces, 0);
      expect(ins.insert, 'привет');

      // Fast double-backspace
      final del2 = CustomTextEditState.computeImeTextDiff('  ', '');
      expect(del2.backspaces, 2);
      expect(del2.insert, '');

      // Boundary replace ('  ' -> ' а'): previously dropped 'а' completely!
      final rep = CustomTextEditState.computeImeTextDiff('  ', ' а');
      expect(rep.backspaces, 1);
      expect(rep.insert, 'а');

      // Stale in-flight Android IME echo ('  п' -> '  пр'): emits only 'р'!
      final echo = CustomTextEditState.computeImeTextDiff('  п', '  пр');
      expect(echo.backspaces, 0);
      expect(echo.insert, 'р');

      // Surrogate pair emoji safety
      final emoji = CustomTextEditState.computeImeTextDiff('  🔥', '  🔥⚡');
      expect(emoji.backspaces, 0);
      expect(emoji.insert, '⚡');
    });
  });

  group('Terminal resize order, DEC 2026 sync, OSC 52 & OSC 133', () {
    test('updates viewWidth/viewHeight BEFORE firing onResize (SIGWINCH)', () {
      int? widthSeenInCallback;
      int? heightSeenInCallback;
      late final Terminal term;
      term = Terminal(
        onResize: (w, h, pw, ph) {
          widthSeenInCallback = term.viewWidth;
          heightSeenInCallback = term.viewHeight;
        },
      );

      term.resize(52, 28);
      expect(widthSeenInCallback, 52);
      expect(heightSeenInCallback, 28);
    });

    test('DEC 2026 freezes notifyListeners until ?2026l finishes the frame', () {
      final term = Terminal();
      var notifications = 0;
      term.addListener(() => notifications++);

      term.write('\x1b[?2026h');
      expect(term.synchronizedOutputMode, isTrue);
      term.write('Line 1\r\n');
      term.write('Line 2\r\n');
      expect(notifications, 0);

      term.write('\x1b[?2026l');
      expect(term.synchronizedOutputMode, isFalse);
      expect(notifications, 1);
    });

    test('OSC 52 decodes UTF-8 clipboard writes and ignores queries', () {
      final copied = <String>[];
      final term = Terminal(onClipboardWrite: copied.add);

      final b64 = base64Encode(utf8.encode('Привет, терминал!'));
      term.write('\x1b]52;c;$b64\x07');
      term.write('\x1b]52;c;?\x07');

      expect(copied, ['Привет, терминал!']);
    });

    test('OSC 133;A records shell prompt markers', () {
      final term = Terminal();
      term.write('\x1b]133;A\x07\$ echo hi\r\nhi\r\n\x1b]133;A\x07\$ ');
      expect(term.commandMarkerLines.length, 2);
      expect(term.commandMarkerLines[1], greaterThan(term.commandMarkerLines[0]));
    });
  });

  group('Unicode 16 wcwidth, VS16 emoji promotion & right-margin backspace', () {
    test('modern Unicode 15/16 emoji are width 2 and modifiers are width 0', () {
      expect(unicodeV11.wcwidth(0x1FAA8), 2); // 🪨
      expect(unicodeV11.wcwidth(0x1F6DC), 2); // 🛜
      expect(unicodeV11.wcwidth(0x2705), 2); // ✅
      expect(unicodeV11.wcwidth(0x26A1), 2); // ⚡
      expect(unicodeV11.wcwidth(0xFE0F), 0); // VS16
      expect(unicodeV11.wcwidth(0x200D), 0); // ZWJ
      expect(unicodeV11.wcwidth(0x1F3FD), 0); // skin tone modifier
    });

    test('VS16 promotes ⚠️ (U+26A0 + U+FE0F) to width 2', () {
      final term = Terminal();
      term.resize(40, 10);
      term.write('\u26A0\uFE0Fok');
      expect(term.buffer.currentLine.getWidth(0), 2);
      expect(term.buffer.cursorX, 4); // 2 cells for ⚠️ + 2 cells for "ok"
    });

    test('backspace at right margin overwrites the last column instead of jumping 2 left', () {
      final term = Terminal();
      term.resize(5, 4);
      term.write('abcde');
      term.buffer.backspace();
      expect(term.buffer.cursorX, 4);
      term.write('X');
      expect(term.buffer.currentLine.getText(0, 5), 'abcdX');
    });
  });

  group('Vector box-drawing, Shift+Enter & TerminalOutputPipe', () {
    test('isVectorBoxOrBlockChar matches box-drawing and block chars only', () {
      expect(TerminalPainter.isVectorBoxOrBlockChar(0x2500), isTrue); // ─
      expect(TerminalPainter.isVectorBoxOrBlockChar(0x256D), isTrue); // ╭
      expect(TerminalPainter.isVectorBoxOrBlockChar(0x2588), isTrue); // █
      expect(TerminalPainter.isVectorBoxOrBlockChar(0x0410), isFalse); // А
      expect(TerminalPainter.isVectorBoxOrBlockChar(0x0041), isFalse); // A
    });

    test('ConduitKeyboardController emits CSI-u sequence for Shift+Enter', () {
      final ctrl = ConduitKeyboardController(defaultInputHandler);
      final term = Terminal();
      final out = ctrl(
        TerminalKeyboardEvent(
          key: TerminalKey.enter,
          shift: true,
          ctrl: false,
          alt: false,
          state: term,
          altBuffer: false,
          platform: TerminalTargetPlatform.android,
        ),
      );
      expect(out, '\x1b[13;2u');
    });

    test('TerminalOutputPipe preserves DEC 2026 markers and split UTF-8 Cyrillic', () async {
      final chunks = <String>[];
      final pipe = TerminalOutputPipe(
        onText: chunks.add,
        flushInterval: const Duration(milliseconds: 5),
      );
      final bytes = utf8.encode('\x1b[?2026hПривет\x1b[?2026l');
      // Split right in the middle of a 2-byte UTF-8 Cyrillic character!
      pipe.add(bytes.sublist(0, 9));
      pipe.add(bytes.sublist(9));
      await pipe.close();
      final joined = chunks.join();
      expect(joined, contains('\x1b[?2026h'));
      expect(joined, contains('Привет'));
      expect(joined, contains('\x1b[?2026l'));
    });

    test('QuantumLinkDetector detects root file:line, dotfile paths, Python tracebacks, and URLs', () {
      final links = QuantumLinkDetector.detectAll(
        'error in main.dart:42:10 and .github/workflows/build.yml:8 see https://blood-lang.org/',
      );
      expect(
        links.any((l) => l.type == QuantumLinkType.filePath && l.target == 'main.dart' && l.line == 42 && l.column == 10),
        isTrue,
      );
      expect(
        links.any((l) => l.type == QuantumLinkType.filePath && l.target == '.github/workflows/build.yml' && l.line == 8),
        isTrue,
      );
      expect(
        links.any((l) => l.type == QuantumLinkType.webUrl && l.target == 'https://blood-lang.org/'),
        isTrue,
      );

      final pyLinks = QuantumLinkDetector.detectAll('  File "src/server.py", line 99, in run');
      expect(
        pyLinks.any((l) => l.type == QuantumLinkType.filePath && l.target == 'src/server.py' && l.line == 99),
        isTrue,
      );
    });
  });
}

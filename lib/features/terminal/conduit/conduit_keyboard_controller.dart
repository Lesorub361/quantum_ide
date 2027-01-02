import 'package:conduit_vt/conduit_vt.dart';
import 'package:flutter/foundation.dart';

/// Sticky modifier controller (Ctrl / Alt) adapted from Conduit.
class ConduitKeyboardController extends TerminalInputHandler
    with ChangeNotifier {
  ConduitKeyboardController(this._delegate);

  final TerminalInputHandler _delegate;

  bool _ctrl = false;
  bool _alt = false;

  bool get ctrl => _ctrl;
  bool get alt => _alt;

  set ctrl(bool value) {
    if (_ctrl == value) return;
    _ctrl = value;
    notifyListeners();
  }

  set alt(bool value) {
    if (_alt == value) return;
    _alt = value;
    notifyListeners();
  }

  void clearModifiers() {
    if (!_ctrl && !_alt) return;
    _ctrl = false;
    _alt = false;
    notifyListeners();
  }

  @override
  String? call(TerminalKeyboardEvent event) {
    final usesToggledModifier = _ctrl || _alt;
    final effectiveCtrl = event.ctrl || _ctrl;
    final effectiveAlt = event.alt || _alt;

    // Kitty / CSI-u Shift+Enter (`\x1b[13;2u`) lets modern AI CLIs (Antigravity,
    // Claude Code, Codex, OpenCode, Neovim) insert a newline without submitting.
    if (event.key == TerminalKey.enter &&
        event.shift &&
        !effectiveCtrl &&
        !effectiveAlt) {
      return '\x1b[13;2u';
    }
    if (event.key == TerminalKey.tab &&
        event.shift &&
        !effectiveCtrl &&
        !effectiveAlt) {
      return '\x1b[Z';
    }

    final result = _delegate.call(
      event.copyWith(ctrl: effectiveCtrl, alt: effectiveAlt),
    );
    if (usesToggledModifier) {
      clearModifiers();
    }
    return result;
  }
}

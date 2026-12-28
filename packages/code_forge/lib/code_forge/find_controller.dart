import 'package:material_ui/material_ui.dart';
import 'package:quantum_core_ffi/quantum_core_ffi.dart';

import 'controller.dart';
import 'styling.dart';

class _RustRopeMatch implements Match {
  _RustRopeMatch(this.input, this.pattern, this.start, this.end);

  @override
  final String input;
  @override
  final Pattern pattern;
  @override
  final int start;
  @override
  final int end;

  @override
  int get groupCount => 0;

  @override
  String? group(int group) => group == 0 ? input.substring(start, end) : null;

  @override
  String? operator [](int group) => this.group(group);

  @override
  List<String?> groups(List<int> groupIndices) =>
      [for (final i in groupIndices) group(i)];
}

/// Controller for managing text search functionality in [CodeForge].
///
/// This controller handles searching for text, navigating through matches,
/// and highlighting results in the editor.
class FindController extends ChangeNotifier {
  final CodeForgeController _codeController;

  List<Match> _matches = [];
  int _currentMatchIndex = -1;
  bool _isRegex = false;
  bool _caseSensitive = false;
  bool _matchWholeWord = false;
  String _lastQuery = '';
  bool _isActive = false;
  bool _isReplaceMode = false;

  String _lastText = '';
  int? _rustRopeDocId;
  String? _rustRopeTextSnapshot;
  VoidCallback? _controllerListener;

  final TextEditingController findInputController = TextEditingController();
  final TextEditingController replaceInputController = TextEditingController();
  final FocusNode findInputFocusNode = FocusNode();
  final FocusNode replaceInputFocusNode = FocusNode();

  /// Creates a [FindController] associated with the given [CodeForgeController].
  FindController(this._codeController) {
    _lastText = _codeController.text;
    _controllerListener = _onCodeControllerChanged;
    _codeController.addListener(_controllerListener!);
    findInputController.addListener(_onFindInputChanged);
  }

  void _onFindInputChanged() {
    find(findInputController.text);
  }

  void _closeRustRope() {
    final id = _rustRopeDocId;
    if (id != null && id > 0) {
      QuantumCoreBridge.instance.ropeClose(id);
    }
    _rustRopeDocId = null;
    _rustRopeTextSnapshot = null;
  }

  @override
  void dispose() {
    _closeRustRope();
    if (_controllerListener != null) {
      _codeController.removeListener(_controllerListener!);
    }
    findInputController.removeListener(_onFindInputChanged);
    findInputController.dispose();
    replaceInputController.dispose();
    findInputFocusNode.dispose();
    replaceInputFocusNode.dispose();
    super.dispose();
  }

  void _onCodeControllerChanged() {
    if (!_isActive && _lastQuery.isEmpty) return;
    final currentText = _codeController.text;
    if (currentText != _lastText) {
      _lastText = currentText;
      _reperformSearch();
    }
  }

  /// The number of matches found for the current query.
  int get matchCount => _matches.length;

  /// The current match index (0-based) or -1 if no match is selected.
  int get currentMatchIndex => _currentMatchIndex;

  /// The case sensitivity of the search.
  bool get caseSensitive => _caseSensitive;

  /// Whether the search uses regular expressions.
  bool get isRegex => _isRegex;

  /// Whether the search matches whole words only.
  bool get matchWholeWord => _matchWholeWord;

  /// Whether the finder is currently active/visible.
  bool get isActive => _isActive;

  /// Whether the replace mode is active.
  bool get isReplaceMode => _isReplaceMode;

  /// Sets the case sensitivity of the search.
  set caseSensitive(bool value) {
    if (_caseSensitive == value) return;
    _caseSensitive = value;
    _reperformSearch();
    notifyListeners();
  }

  /// Sets whether the search uses regular expressions.
  set isRegex(bool value) {
    if (_isRegex == value) return;
    _isRegex = value;
    _reperformSearch();
    notifyListeners();
  }

  /// Sets whether the search matches whole words only.
  set matchWholeWord(bool value) {
    if (_matchWholeWord == value) return;
    _matchWholeWord = value;
    _reperformSearch();
    notifyListeners();
  }

  /// Sets whether the finder is currently active/visible.
  set isActive(bool value) {
    if (_isActive == value) return;
    _isActive = value;
    if (_isActive) {
      Future.microtask(() => findInputFocusNode.requestFocus());
      if (_lastQuery.isNotEmpty) {
        _reperformSearch();
      }
    } else {
      _clearMatches();
    }
    notifyListeners();
  }

  /// Sets whether the replace mode is active.
  set isReplaceMode(bool value) {
    if (_isReplaceMode == value) return;
    _isReplaceMode = value;
    notifyListeners();
  }

  void toggleReplaceMode() {
    isReplaceMode = !isReplaceMode;
  }

  void toggleActive() {
    isActive = !isActive;
  }

  void toggleCaseSensitive() {
    caseSensitive = !caseSensitive;
  }

  void toggleRegex() {
    isRegex = !isRegex;
  }

  void toggleMatchWholeWord() {
    matchWholeWord = !matchWholeWord;
  }

  void _reperformSearch() {
    if (_lastQuery.isNotEmpty) {
      find(_lastQuery, scrollToMatch: false);
    }
  }

  /// Performs a text search.
  ///
  /// [query] is the text to search for.
  /// [scrollToMatch] determines if the editor should scroll to the selected match.
  void find(String query, {bool scrollToMatch = true}) {
    _lastQuery = query;

    if (query.isEmpty) {
      _clearMatches();
      return;
    }

    final text = _codeController.text;

    // Fast native Rust `ropey` substring search for large BMP documents (>= 32 KB).
    if (!_isRegex &&
        !_matchWholeWord &&
        text.length >= 32768 &&
        QuantumCoreBridge.instance.isAvailable &&
        !text.codeUnits.any((c) => c >= 0xD800 && c <= 0xDFFF)) {
      if (_rustRopeDocId == null || _rustRopeTextSnapshot != text) {
        _closeRustRope();
        final opened = QuantumCoreBridge.instance.ropeOpenSync(text: text);
        if (opened != null && opened.ok && opened.docId > 0) {
          _rustRopeDocId = opened.docId;
          _rustRopeTextSnapshot = text;
        }
      }
      final docId = _rustRopeDocId;
      if (docId != null) {
        // Fast true zero-copy SIMD (`memchr::memmem`) packed [startChar, endChar] pairs.
        final packed =
            QuantumCoreBridge.instance.ropeFindPackedZcSync(
              docId: docId,
              query: query,
              caseSensitive: _caseSensitive,
              maxMatches: 5000,
            ) ??
            QuantumCoreBridge.instance.ropeFindPackedSync(
              docId: docId,
              query: query,
              caseSensitive: _caseSensitive,
              maxMatches: 5000,
            );
        List<Match>? nextMatches;
        if (packed != null) {
          final pairCount = packed.length & ~1;
          nextMatches = [
            for (var i = 0; i < pairCount; i += 2)
              if (packed[i] <= text.length && packed[i + 1] <= text.length)
                _RustRopeMatch(text, query, packed[i], packed[i + 1]),
          ];
        } else {
          final rust = QuantumCoreBridge.instance.ropeFindSync(
            docId: docId,
            query: query,
            caseSensitive: _caseSensitive,
            maxMatches: 5000,
          );
          if (rust != null && rust.ok) {
            nextMatches = [
              for (final m in rust.matches)
                if (m.startChar >= 0 && m.endChar <= text.length)
                  _RustRopeMatch(text, query, m.startChar, m.endChar),
            ];
          }
        }
        if (nextMatches != null) {
          _matches = nextMatches;
          if (_matches.isEmpty) {
            _currentMatchIndex = -1;
            _updateHighlights();
            notifyListeners();
            return;
          }
          final cursor = _codeController.selection.start;
          int index = 0;
          bool found = false;
          for (int i = 0; i < _matches.length; i++) {
            if (_matches[i].start >= cursor) {
              index = i;
              found = true;
              break;
            }
          }
          _currentMatchIndex = found ? index : 0;
          _updateHighlights();
          if (scrollToMatch) {
            _scrollToCurrentMatch();
          }
          notifyListeners();
          return;
        }
      }
    }

    String pattern = query;

    if (!_isRegex) {
      pattern = RegExp.escape(pattern);
    }

    if (_matchWholeWord) {
      pattern = r'\b' + pattern + r'\b';
    }

    try {
      final regExp = RegExp(
        pattern,
        caseSensitive: _caseSensitive,
        multiLine: true,
      );

      _matches = regExp.allMatches(text).toList();
    } catch (e) {
      _matches = [];
      _currentMatchIndex = -1;
      _updateHighlights();
      notifyListeners();
      return;
    }
    if (_matches.isEmpty) {
      _currentMatchIndex = -1;
      _updateHighlights();
      notifyListeners();
      return;
    }

    final cursor = _codeController.selection.start;
    int index = 0;
    bool found = false;

    for (int i = 0; i < _matches.length; i++) {
      if (_matches[i].start >= cursor) {
        index = i;
        found = true;
        break;
      }
    }

    _currentMatchIndex = found ? index : 0;

    _updateHighlights();

    if (scrollToMatch) {
      _scrollToCurrentMatch();
    }
    notifyListeners();
  }

  /// Moves to the next match.
  void next() {
    if (_matches.isEmpty) return;
    _currentMatchIndex = (_currentMatchIndex + 1) % _matches.length;
    _scrollToCurrentMatch();
    _updateHighlights();
  }

  /// Moves to the previous match.
  void previous() {
    if (_matches.isEmpty) return;
    _currentMatchIndex =
        (_currentMatchIndex - 1 + _matches.length) % _matches.length;
    _scrollToCurrentMatch();
    _updateHighlights();
  }

  /// Clears search results and highlights.
  void clear() {
    _lastQuery = '';
    _clearMatches();
  }

  /// Replaces the currently selected match with the text in [replaceInputController].
  void replace() {
    if (_currentMatchIndex < 0 || _currentMatchIndex >= _matches.length) return;

    final match = _matches[_currentMatchIndex];
    _codeController.replaceRange(
      match.start,
      match.end,
      replaceInputController.text,
    );
  }

  /// Replaces all matches with the text in [replaceInputController].
  void replaceAll() {
    if (_matches.isEmpty) return;

    final text = _codeController.text;
    String pattern = _lastQuery;

    if (!_isRegex) {
      pattern = RegExp.escape(_lastQuery);
    }

    if (_matchWholeWord) {
      pattern = '\\b$pattern\\b';
    }

    try {
      final regExp = RegExp(pattern, caseSensitive: _caseSensitive);
      final newText = text.replaceAll(regExp, replaceInputController.text);

      _codeController.replaceRange(0, text.length, newText);
    } catch (e) {
      debugPrint('FindController: Replace All failed. Error: $e');
    }
  }

  void _clearMatches() {
    _matches = [];
    _currentMatchIndex = -1;
    _codeController.searchHighlights = [];
    _codeController.searchHighlightsChanged = true;
    _codeController.notifyListeners();
    notifyListeners();
  }

  void _scrollToCurrentMatch() {
    if (_currentMatchIndex >= 0 && _currentMatchIndex < _matches.length) {
      final match = _matches[_currentMatchIndex];
      final matchLine = _codeController.getLineAtOffset(match.start);
      _codeController.setSelectionSilently(
        TextSelection.collapsed(offset: match.start),
      );

      try {
        _codeController.scrollToLine(matchLine);
      } on StateError {
        //
      }
    }
  }

  void _updateHighlights() {
    final highlights = <SearchHighlight>[];

    for (int i = 0; i < _matches.length; i++) {
      final match = _matches[i];
      final isCurrent = i == _currentMatchIndex;

      highlights.add(
        SearchHighlight(
          start: match.start,
          end: match.end,
          isCurrentMatch: isCurrent,
        ),
      );
    }

    _codeController.searchHighlights = highlights;
    _codeController.searchHighlightsChanged = true;
    _codeController.notifyListeners();
    notifyListeners();
  }
}

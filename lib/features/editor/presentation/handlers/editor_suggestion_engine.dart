import 'dart:async';

import 'package:code_forge/code_forge.dart';
import 'package:quantum_ide/core/services/emmet_service.dart';
import 'package:quantum_ide/core/services/language_service.dart';
import 'package:quantum_ide/core/services/lsp_service.dart';
import 'package:quantum_ide/features/editor/utils/forge_controller_ext.dart';

/// Собирает подсказки автодополнения (LSP + ключевые слова + слова из файла)
/// и кладёт их в `suggestionsNotifier` редактора code_forge.
class EditorSuggestionEngine {
  EditorSuggestionEngine({
    required this.controller,
    required this.filePath,
    required this.lsp,
  });

  final CodeForgeController controller;
  final String filePath;
  final LspService lsp;

  Timer? _debounce;
  int _requestId = 0;
  int _wordsVersion = -1;
  Set<String> _words = const {};

  static final RegExp _wordChar = RegExp(r'[A-Za-z0-9_$]');
  static const _triggerChars = {'.', ':', '<', '@', '/', '(', '"', "'"};
  static final RegExp _snippetPlaceholder = RegExp(r'\$\{\d+(?::[^}]*)?\}|\$\d+');

  void dispose() {
    _debounce?.cancel();
    _requestId++;
  }

  void dismiss() {
    _debounce?.cancel();
    _requestId++;
    if (controller.suggestionsNotifier.value != null) {
      controller.suggestionsNotifier.value = null;
    }
  }

  /// Вызывается после каждой правки текста.
  void onTextChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 65), _refresh);
  }

  static const _dartTrueKeywords = {
    'abstract', 'as', 'assert', 'async', 'await', 'base', 'break', 'case',
    'catch', 'class', 'const', 'continue', 'covariant', 'default', 'deferred',
    'do', 'dynamic', 'else', 'enum', 'export', 'extends', 'extension',
    'external', 'factory', 'false', 'final', 'finally', 'for', 'Function',
    'get', 'hide', 'if', 'implements', 'import', 'in', 'interface', 'is',
    'late', 'library', 'mixin', 'new', 'null', 'of', 'on', 'operator', 'part',
    'required', 'rethrow', 'return', 'sealed', 'set', 'show', 'static', 'super',
    'switch', 'sync', 'this', 'throw', 'true', 'try', 'typedef', 'var', 'void',
    'when', 'while', 'with', 'yield',
  };

  static const _commonMethods = {
    'build', 'initState', 'dispose', 'didUpdateWidget', 'didChangeDependencies',
    'setState', 'createState', 'main', 'toString', 'copyWith', 'toJson',
    'fromJson', 'listen', 'read', 'watch', 'select', 'print', 'debugPrint',
  };

  CompletionItemType _classifyIdentifier(String name, {required bool fromConfig}) {
    if (name.isEmpty) return CompletionItemType.text;
    if (_dartTrueKeywords.contains(name)) return CompletionItemType.keyword;
    if (_commonMethods.contains(name)) return CompletionItemType.method;
    final first = name.codeUnitAt(0);
    if (first >= 65 && first <= 90) {
      return CompletionItemType.class_;
    }
    if (fromConfig) {
      if (name == 'int' ||
          name == 'double' ||
          name == 'num' ||
          name == 'bool' ||
          name == 'string' ||
          name == 'number' ||
          name == 'boolean') {
        return CompletionItemType.typeParameter;
      }
      return CompletionItemType.keyword;
    }
    return CompletionItemType.variable;
  }

  Future<void> _refresh() async {
    if (controller.length == 0 && !controller.isComposingActive) {
      return dismiss();
    }
    if (!controller.selection.isCollapsed) {
      return dismiss();
    }
    final pos = controller.cursorPosition;
    final lineText = controller.getLineText(pos.line);
    final column = pos.column.clamp(0, lineText.length);
    final composingText = controller.imeComposition?.displayText ?? '';
    final rawWord = _wordBefore(lineText, column);
    final word = composingText.isNotEmpty && _wordChar.hasMatch(composingText)
        ? '$rawWord$composingText'
        : rawWord;
    final charBefore = column > 0 ? lineText[column - 1] : '';
    final isTrigger = _triggerChars.contains(charBefore);
    final insideTagAfterSpace =
        (charBefore == ' ' || charBefore == '\t') &&
        _insideTag(lineText, column);

    if (word.isEmpty && !isTrigger && !insideTagAfterSpace) return dismiss();

    final id = ++_requestId;
    final config = LanguageService.getConfigForFile(filePath);
    final local = <_Item>[];
    final lowerWord = word.toLowerCase();

    if (word.isNotEmpty && config != null) {
      for (final k in config.keywords) {
        if (k != word && k.toLowerCase().startsWith(lowerWord)) {
          local.add(_Item(k, _classifyIdentifier(k, fromConfig: true)));
        }
      }
      if (_isMarkup(config.name)) {
        final emmet = EmmetService();
        if (emmet.isEmmetAbbreviation(word)) {
          final expanded = emmet.expandAbbreviation(word, config.name.toLowerCase());
          if (expanded != word) {
            local.add(_Item(expanded, CompletionItemType.snippet, detail: 'Emmet'));
          }
        }
      }
    }
    if (charBefore == '.') {
      final expr = _expressionBefore(lineText, column - 1);
      final lowerPath = filePath.toLowerCase();
      final kotlinLike =
          lowerPath.endsWith('.kt') ||
          lowerPath.endsWith('.kts') ||
          lowerPath.endsWith('.java');
      for (final m in _dotMembers(expr, kotlinLike: kotlinLike)) {
        local.add(_Item(m, CompletionItemType.property, detail: expr));
      }
    }
    // Inside an XML/HTML tag after a space the user is typing an attribute
    // name: suggest attributes (config keywords carry both tags and attrs;
    // prefix filtering by the current word keeps it relevant).
    if ((charBefore == ' ' || charBefore == '\t') &&
        config != null &&
        _isMarkup(config.name) &&
        _insideTag(lineText, column)) {
      for (final k in config.keywords) {
        if (k.contains(':') ||
            k.contains('_') ||
            (word.isNotEmpty && k.toLowerCase().startsWith(lowerWord))) {
          local.add(_Item(k, CompletionItemType.property));
        }
      }
    }
    if (word.isNotEmpty) {
      for (final w in _fileWords()) {
        if (w != word && w.toLowerCase().startsWith(lowerWord)) {
          local.add(_Item(w, _classifyIdentifier(w, fromConfig: false)));
        }
      }
    }

    if (word.isNotEmpty) {
      local.sort((a, b) {
        final aExactCase = a.text.startsWith(word) ? 0 : 1;
        final bExactCase = b.text.startsWith(word) ? 0 : 1;
        if (aExactCase != bExactCase) return aExactCase.compareTo(bExactCase);
        final aLen = a.text.length.compareTo(b.text.length);
        if (aLen != 0) return aLen;
        return a.text.compareTo(b.text);
      });
    }

    _publish(local, word);

    try {
      final items = await lsp.getCompletions(filePath, pos.line, column);
      if (id != _requestId) return;
      final merged = <_Item>[
        for (final it in items)
          if (word.isEmpty || it.label.toLowerCase().contains(lowerWord))
            _Item(
              _plain(it.insertText ?? it.label),
              _typeFromKind(it.kind),
              detail: it.detail,
            ),
        ...local,
      ];
      _publish(merged, word);
    } catch (_) {
      // LSP может быть не готов — остаются локальные подсказки.
    }
  }

  void _publish(List<_Item> items, String word) {
    final seen = <String>{};
    final unique = <_Item>[];
    for (final it in items) {
      if (it.text.isEmpty) continue;
      if (seen.add(it.text)) unique.add(it);
      if (unique.length >= 40) break;
    }
    controller.suggestionsNotifier.value = unique.isEmpty
        ? null
        : [
            for (final it in unique)
              LspCompletion(
                label: it.text,
                itemType: it.type,
                completionItem: {
                  'id': it.text,
                  'source': 'quantum',
                  if (it.detail != null) 'detail': it.detail,
                },
              ),
          ];
  }

  String _plain(String text) =>
      text.replaceAll(_snippetPlaceholder, '').replaceAll(RegExp(r'\s+$'), '');

  Set<String> _fileWords() {
    final version = controller.contentVersion;
    if (version != _wordsVersion) {
      _wordsVersion = version;
      _words = RegExp(r'[A-Za-z_][A-Za-z0-9_]{2,}')
          .allMatches(controller.text)
          .map((m) => m.group(0)!)
          .toSet();
    }
    return _words;
  }

  String _wordBefore(String line, int column) {
    var start = column;
    while (start > 0 && _wordChar.hasMatch(line[start - 1])) {
      start--;
    }
    return line.substring(start, column);
  }

  String _expressionBefore(String line, int dotIndex) {
    if (dotIndex <= 0 || dotIndex > line.length) return '';
    var start = dotIndex;
    while (start > 0 && _wordChar.hasMatch(line[start - 1])) {
      start--;
    }
    return line.substring(start, dotIndex);
  }

  bool _isMarkup(String name) {
    final n = name.toLowerCase();
    return n == 'html' || n == 'css' || n == 'xml';
  }

  /// True when the cursor sits inside a `<...` tag (no closing `>` yet).
  bool _insideTag(String lineText, int column) {
    final before = lineText.substring(0, column.clamp(0, lineText.length));
    final lastOpen = before.lastIndexOf('<');
    if (lastOpen < 0) return false;
    final lastClose = before.lastIndexOf('>');
    return lastOpen > lastClose;
  }

  CompletionItemType _typeFromKind(int? kind) {
    for (final t in CompletionItemType.values) {
      if (t.value == kind) return t;
    }
    return CompletionItemType.text;
  }

  List<String> _dotMembers(String expr, {bool kotlinLike = false}) {
    switch (expr) {
      case 'Colors':
        return ['blue', 'cyan', 'green', 'amber', 'red', 'purple', 'white', 'black', 'transparent', 'grey', 'indigo', 'teal', 'orange'];
      case 'EdgeInsets':
        return ['all', 'symmetric', 'only', 'zero'];
      case 'BorderRadius':
        return ['circular', 'all', 'only', 'zero'];
      case 'MainAxisAlignment':
      case 'CrossAxisAlignment':
        return ['start', 'center', 'end', 'spaceBetween', 'spaceAround', 'spaceEvenly', 'stretch'];
      case 'FontWeight':
        return ['bold', 'normal', 'w300', 'w400', 'w500', 'w600', 'w700', 'w800', 'w900'];
      case 'console':
        return ['log', 'warn', 'error', 'table', 'info', 'clear'];
      case 'document':
        return ['querySelector', 'querySelectorAll', 'getElementById', 'createElement', 'addEventListener'];
      case 'JSON':
        return ['stringify', 'parse'];
      case 'Math':
      case 'math':
        return ['max', 'min', 'round', 'floor', 'ceil', 'random', 'sqrt', 'abs'];
      case 'String':
      case 'string':
        return ['length', 'isEmpty', 'isNotEmpty', 'toString', 'contains', 'startsWith', 'endsWith', 'substring', 'trim', 'lowercase', 'uppercase', 'replace', 'split', 'join'];
      case 'List':
      case 'list':
        return ['size', 'length', 'isEmpty', 'isNotEmpty', 'add', 'remove', 'clear', 'contains', 'indexOf', 'first', 'last', 'forEach', 'map', 'filter', 'toList', 'join'];
      case 'Map':
      case 'map':
        return ['size', 'isEmpty', 'isNotEmpty', 'containsKey', 'containsValue', 'put', 'remove', 'clear', 'keys', 'values', 'entries', 'getOrDefault'];
      case 'println':
      case 'print':
        return const [];
      default:
        if (!kotlinLike) return const [];
        // Kotlin/Java-flavoured generic members: better than an empty
        // popup while the real LSP server is still indexing.
        return const [
          'toString', 'also', 'apply', 'let', 'run', 'with', 'copy',
          'length', 'size', 'isEmpty', 'isNotEmpty', 'contains',
          'first', 'last', 'forEach', 'map', 'filter', 'join',
          'println', 'print', 'require', 'check', 'error',
        ];
    }
  }
}

class _Item {
  const _Item(this.text, this.type, {this.detail});
  final String text;
  final CompletionItemType type;
  final String? detail;
}

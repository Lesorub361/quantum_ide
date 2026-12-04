import 'dart:math' as math;

import 'package:code_forge/code_forge.dart';
import 'package:flutter/widgets.dart';

/// Позиция курсора: строка и столбец (нумерация с нуля).
class CursorPosition {
  const CursorPosition(this.line, this.column);

  final int line;
  final int column;

  @override
  bool operator ==(Object other) =>
      other is CursorPosition && other.line == line && other.column == column;

  @override
  int get hashCode => Object.hash(line, column);
}

/// Удобные операции над [CodeForgeController], которые нужны остальному IDE.
extension ForgeControllerX on CodeForgeController {
  int get cursorOffset => selection.extentOffset.clamp(0, length);

  CursorPosition get cursorPosition {
    if (length == 0) return const CursorPosition(0, 0);
    final offset = cursorOffset;
    final line = getLineAtOffset(offset);
    return CursorPosition(line, offset - getLineStartOffset(line));
  }

  int get cursorLine => cursorPosition.line;

  String get selectedText {
    final s = selection;
    if (s.isCollapsed) return '';
    final start = math.min(s.baseOffset, s.extentOffset).clamp(0, length);
    final end = math.max(s.baseOffset, s.extentOffset).clamp(0, length);
    return text.substring(start, end);
  }

  /// Заменяет выделение (или вставляет в позицию курсора) [value].
  void replaceSelection(String value) {
    final s = selection;
    final start = math.min(s.baseOffset, s.extentOffset).clamp(0, length);
    final end = math.max(s.baseOffset, s.extentOffset).clamp(0, length);
    replaceRange(start, end, value);
  }

  /// Ставит курсор в (line, column), ограничивая значения размерами документа.
  void moveCursorTo(int line, int column) {
    if (lineCount == 0) return;
    final safeLine = line.clamp(0, lineCount - 1);
    final safeColumn = column.clamp(0, getLineText(safeLine).length);
    selection = TextSelection.collapsed(
      offset: getLineStartOffset(safeLine) + safeColumn,
    );
  }

  /// Сдвигает курсор на [delta] символов в пределах документа.
  void moveCursorBy(int delta) {
    selection = TextSelection.collapsed(
      offset: (cursorOffset + delta).clamp(0, length),
    );
  }

  /// Заменяет весь текст, сохраняя (по возможности) позицию курсора.
  /// В отличие от `text =` не уводит курсор в конец документа.
  void replaceAllText(String newText) {
    if (newText == text) return;
    final oldBase = selection.baseOffset;
    final oldExtent = selection.extentOffset;
    text = newText;
    final max = newText.length;
    selection = TextSelection(
      baseOffset: oldBase.clamp(0, max),
      extentOffset: oldExtent.clamp(0, max),
    );
  }

  /// Удаляет строку с курсором (вместе с переводом строки).
  void deleteLine() {
    if (length == 0) return;
    final line = cursorLine;
    final start = getLineStartOffset(line);
    var end = start + getLineText(line).length;
    if (end < length) end++; // перевод строки
    replaceRange(start, end, '');
  }

  String lineTextAt(int line) =>
      (line < 0 || line >= lineCount) ? '' : getLineText(line);
}

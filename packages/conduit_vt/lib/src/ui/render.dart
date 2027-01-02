import 'dart:async' show Timer;
import 'dart:math' show max, min;
import 'dart:ui';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:flutter/widgets.dart';
import 'package:conduit_vt/src/core/buffer/cell_offset.dart';
import 'package:conduit_vt/src/core/buffer/range.dart';
import 'package:conduit_vt/src/core/buffer/segment.dart';
import 'package:conduit_vt/src/core/mouse/button.dart';
import 'package:conduit_vt/src/core/mouse/button_state.dart';
import 'package:conduit_vt/src/terminal.dart';
import 'package:conduit_vt/src/ui/cell_overlay.dart';
import 'package:conduit_vt/src/ui/controller.dart';
import 'package:conduit_vt/src/ui/cursor_type.dart';
import 'package:conduit_vt/src/ui/painter.dart';
import 'package:conduit_vt/src/ui/selection_mode.dart';
import 'package:conduit_vt/src/ui/terminal_size.dart';
import 'package:conduit_vt/src/ui/terminal_text_style.dart';
import 'package:conduit_vt/src/ui/terminal_theme.dart';

typedef EditableRectCallback = void Function(Rect rect, Rect caretRect);

class RenderTerminal extends RenderBox with RelayoutWhenSystemFontsChangeMixin {
  RenderTerminal({
    required Terminal terminal,
    required TerminalController controller,
    required ViewportOffset offset,
    required EdgeInsets padding,
    required bool autoResize,
    required TerminalStyle textStyle,
    required TextScaler textScaler,
    required TerminalTheme theme,
    required List<TerminalCellOverlay> overlays,
    required FocusNode focusNode,
    required TerminalCursorType cursorType,
    required bool alwaysShowCursor,
    EditableRectCallback? onEditableRect,
    String? composingText,
  })  : _terminal = terminal,
        _controller = controller,
        _offset = offset,
        _padding = padding,
        _autoResize = autoResize,
        _overlays = overlays,
        _focusNode = focusNode,
        _cursorType = cursorType,
        _alwaysShowCursor = alwaysShowCursor,
        _onEditableRect = onEditableRect,
        _composingText = composingText,
        _painter = TerminalPainter(
          theme: theme,
          textStyle: textStyle,
          textScaler: textScaler,
        );

  Terminal _terminal;
  set terminal(Terminal terminal) {
    if (_terminal == terminal) return;
    if (attached) _terminal.removeListener(_onTerminalChange);
    _terminal = terminal;
    if (attached) _terminal.addListener(_onTerminalChange);
    _hasPerformedInitialResize = false;
    _lastLineCount = 0;
    _lastCursorX = -1;
    _lastCursorY = -1;
    _resizeDebounceTimer?.cancel();
    _resizeDebounceTimer = null;
    _resizeTerminalIfNeeded(immediate: true);
    markNeedsLayout();
  }

  TerminalController _controller;
  set controller(TerminalController controller) {
    if (_controller == controller) return;
    if (attached) _controller.removeListener(_onControllerUpdate);
    _controller = controller;
    if (attached) _controller.addListener(_onControllerUpdate);
    markNeedsLayout();
  }

  ViewportOffset _offset;
  set offset(ViewportOffset value) {
    if (value == _offset) return;
    if (attached) _offset.removeListener(_onScroll);
    _offset = value;
    if (attached) _offset.addListener(_onScroll);
    markNeedsLayout();
  }

  EdgeInsets _padding;
  set padding(EdgeInsets value) {
    if (value == _padding) return;
    _padding = value;
    markNeedsLayout();
    markNeedsPaint();
  }

  bool _autoResize;
  set autoResize(bool value) {
    if (value == _autoResize) return;
    _autoResize = value;
    if (!value) {
      _resizeDebounceTimer?.cancel();
      _resizeDebounceTimer = null;
    } else {
      markNeedsLayout();
    }
  }

  set textStyle(TerminalStyle value) {
    if (value == _painter.textStyle) return;
    _painter.textStyle = value;
    markNeedsLayout();
    markNeedsPaint();
  }

  set textScaler(TextScaler value) {
    if (value == _painter.textScaler) return;
    _painter.textScaler = value;
    markNeedsLayout();
    markNeedsPaint();
  }

  set theme(TerminalTheme value) {
    if (value == _painter.theme) return;
    _painter.theme = value;
    markNeedsPaint();
  }

  List<TerminalCellOverlay> _overlays;
  set overlays(List<TerminalCellOverlay> value) {
    if (identical(value, _overlays)) return;
    _overlays = value;
    markNeedsPaint();
  }

  FocusNode _focusNode;
  set focusNode(FocusNode value) {
    if (value == _focusNode) return;
    if (attached) _focusNode.removeListener(_onFocusChange);
    _focusNode = value;
    if (attached) _focusNode.addListener(_onFocusChange);
    markNeedsPaint();
  }

  TerminalCursorType _cursorType;
  set cursorType(TerminalCursorType value) {
    if (value == _cursorType) return;
    _cursorType = value;
    markNeedsPaint();
  }

  bool _alwaysShowCursor;
  set alwaysShowCursor(bool value) {
    if (value == _alwaysShowCursor) return;
    _alwaysShowCursor = value;
    markNeedsPaint();
  }

  EditableRectCallback? _onEditableRect;
  set onEditableRect(EditableRectCallback? value) {
    if (value == _onEditableRect) return;
    _onEditableRect = value;
    markNeedsLayout();
  }

  String? _composingText;
  set composingText(String? value) {
    if (value == _composingText) return;
    _composingText = value;
    markNeedsPaint();
  }

  TerminalSize? _viewportSize;

  final TerminalPainter _painter;

  var _stickToBottom = true;
  var _isUpdatingLayout = false;
  var _editableRectScheduled = false;
  int _lastLineCount = 0;
  int _lastCursorX = -1;
  int _lastCursorY = -1;
  bool _hasPerformedInitialResize = false;
  Timer? _resizeDebounceTimer;
  static const Duration _resizeDebounceDuration = Duration(milliseconds: 60);

  void _onScroll() {
    if (_isUpdatingLayout) return;
    _stickToBottom = _scrollOffset >= _maxScrollExtent - 1.0;
    markNeedsLayout();
    markNeedsPaint();
    _notifyEditableRect();
  }

  void _onFocusChange() {
    markNeedsPaint();
    if (_focusNode.hasFocus) {
      _scheduleNotifyEditableRect();
    }
  }

  void _onTerminalChange() {
    final lineCount = _terminal.buffer.lines.length;
    final cursorX = _terminal.buffer.cursorX;
    final cursorY = _terminal.buffer.absoluteCursorY;

    if (!_isUpdatingLayout) {
      if (lineCount != _lastLineCount || _viewportSize == null) {
        markNeedsLayout();
      }
      // This render object is a repaint boundary, so a layout that resolves to
      // the same size (e.g. switching between two same-size alt-screen buffers)
      // would otherwise reuse the cached layer and never repaint. The visible
      // cell contents changed, so always repaint.
      markNeedsPaint();
    }

    if (cursorX != _lastCursorX ||
        cursorY != _lastCursorY ||
        lineCount != _lastLineCount) {
      _lastCursorX = cursorX;
      _lastCursorY = cursorY;
      _scheduleNotifyEditableRect();
    }
  }

  void _onControllerUpdate() {
    // Selection highlight is a visual change; repaint without triggering layout
    // so active selections never snap the viewport back to bottom.
    markNeedsPaint();
  }

  @override
  final isRepaintBoundary = true;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _offset.addListener(_onScroll);
    _terminal.addListener(_onTerminalChange);
    _controller.addListener(_onControllerUpdate);
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void detach() {
    _resizeDebounceTimer?.cancel();
    _resizeDebounceTimer = null;
    super.detach();
    _offset.removeListener(_onScroll);
    _terminal.removeListener(_onTerminalChange);
    _controller.removeListener(_onControllerUpdate);
    _focusNode.removeListener(_onFocusChange);
  }

  @override
  bool hitTestSelf(Offset position) {
    return true;
  }

  @override
  void systemFontsDidChange() {
    _painter.clearFontCache();
    super.systemFontsDidChange();
  }

  @override
  void performLayout() {
    final wasStuckToBottom = _stickToBottom;
    _isUpdatingLayout = true;
    try {
      size = constraints.biggest;

      _updateViewportSize();

      _updateScrollOffset();

      if (wasStuckToBottom && _controller.selection == null) {
        _offset.correctBy(_maxScrollExtent - _scrollOffset);
        _stickToBottom = true;
      }
      _lastLineCount = _terminal.buffer.lines.length;
    } finally {
      _isUpdatingLayout = false;
    }
  }

  /// Total height of the terminal in pixels. Includes scrollback buffer.
  double get _terminalHeight =>
      _terminal.buffer.lines.length * _painter.cellSize.height;

  /// The distance from the top of the terminal to the top of the viewport.
  // double get _scrollOffset => _offset.pixels;
  double get _scrollOffset {
    // return _offset.pixels ~/ _painter.cellSize.height * _painter.cellSize.height;
    return _offset.pixels;
  }

  /// The height of a terminal line in pixels. This includes the line spacing.
  /// Height of the entire terminal is expected to be a multiple of this value.
  double get lineHeight => _painter.cellSize.height;

  /// Get the top-left corner of the cell at [cellOffset] in pixels.
  Offset getOffset(CellOffset cellOffset) {
    final row = cellOffset.y;
    final col = cellOffset.x;
    final x = col * _painter.cellSize.width;
    final y = row * _painter.cellSize.height;
    return Offset(x + _padding.left, y + _padding.top - _scrollOffset);
  }

  /// Get the [CellOffset] of the cell that [offset] is in.
  CellOffset getCellOffset(Offset offset) {
    final x = offset.dx - _padding.left;
    final y = offset.dy - _padding.top + _scrollOffset;
    final row = y ~/ _painter.cellSize.height;
    final col = x ~/ _painter.cellSize.width;
    return CellOffset(
      col.clamp(0, _terminal.viewWidth - 1),
      row.clamp(0, _terminal.buffer.lines.length - 1),
    );
  }

  /// Selects entire words in the terminal that contains [from] and [to].
  void selectWord(Offset from, [Offset? to]) {
    final fromOffset = getCellOffset(from);
    final fromBoundary = _terminal.buffer.getWordBoundary(fromOffset);
    if (fromBoundary == null) return;
    if (to == null) {
      _controller.setSelection(
        _terminal.buffer.createAnchorFromOffset(fromBoundary.begin),
        _terminal.buffer.createAnchorFromOffset(fromBoundary.end),
        mode: SelectionMode.line,
      );
    } else {
      final toOffset = getCellOffset(to);
      final toBoundary = _terminal.buffer.getWordBoundary(toOffset);
      if (toBoundary == null) return;
      final range = fromBoundary.merge(toBoundary);
      _controller.setSelection(
        _terminal.buffer.createAnchorFromOffset(range.begin),
        _terminal.buffer.createAnchorFromOffset(range.end),
        mode: SelectionMode.line,
      );
    }
  }

  /// Selects characters in the terminal that starts from [from] to [to]. At
  /// least one cell is selected even if [from] and [to] are same.
  void selectCharacters(Offset from, [Offset? to]) {
    final fromPosition = getCellOffset(from);
    if (to == null) {
      _controller.setSelection(
        _terminal.buffer.createAnchorFromOffset(fromPosition),
        _terminal.buffer.createAnchorFromOffset(fromPosition),
      );
    } else {
      var toPosition = getCellOffset(to);
      if (toPosition.x >= fromPosition.x) {
        toPosition = CellOffset(toPosition.x + 1, toPosition.y);
      }
      _controller.setSelection(
        _terminal.buffer.createAnchorFromOffset(fromPosition),
        _terminal.buffer.createAnchorFromOffset(toPosition),
      );
    }
  }

  /// Send a mouse event at [offset] with [button] being currently in [buttonState].
  bool mouseEvent(
    TerminalMouseButton button,
    TerminalMouseButtonState buttonState,
    Offset offset,
  ) {
    final position = getCellOffset(offset);
    return _terminal.mouseInput(button, buttonState, position);
  }

  void _scheduleNotifyEditableRect() {
    if (_editableRectScheduled || _onEditableRect == null) return;
    _editableRectScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _editableRectScheduled = false;
      if (!attached || !hasSize || _isUpdatingLayout) return;
      _notifyEditableRect();
    });
  }

  void _notifyEditableRect() {
    if (_onEditableRect == null) return;
    if (!attached || !hasSize || _isUpdatingLayout) {
      _scheduleNotifyEditableRect();
      return;
    }

    final Offset cursor;
    try {
      cursor = localToGlobal(cursorOffset);
    } on StateError {
      _scheduleNotifyEditableRect();
      return;
    }

    final rect = Rect.fromLTRB(
      cursor.dx,
      cursor.dy,
      size.width,
      cursor.dy + _painter.cellSize.height,
    );

    final caretRect = cursor & _painter.cellSize;

    _onEditableRect?.call(rect, caretRect);
  }

  /// Update the viewport size in cells based on the current widget size in
  /// pixels.
  void _updateViewportSize() {
    if (!_autoResize || size <= _painter.cellSize) {
      return;
    }

    final availWidth = max(0.0, size.width - _padding.horizontal);
    final viewportSize = TerminalSize(
      max(1, availWidth ~/ _painter.cellSize.width),
      max(1, _viewportHeight ~/ _painter.cellSize.height),
    );

    if (_viewportSize != viewportSize) {
      _viewportSize = viewportSize;
      _resizeTerminalIfNeeded();
    }
  }

  /// Notify the underlying terminal that the viewport size has changed.
  void _resizeTerminalIfNeeded({bool immediate = false}) {
    if (!_autoResize || _viewportSize == null) {
      return;
    }
    if (immediate || !_hasPerformedInitialResize) {
      _resizeDebounceTimer?.cancel();
      _resizeDebounceTimer = null;
      _hasPerformedInitialResize = true;
      _applyTerminalResize();
      return;
    }
    _resizeDebounceTimer?.cancel();
    _resizeDebounceTimer = Timer(_resizeDebounceDuration, () {
      _resizeDebounceTimer = null;
      if (!attached || !_autoResize || _viewportSize == null) {
        return;
      }
      _applyTerminalResize();
    });
  }

  void _applyTerminalResize() {
    final viewportSize = _viewportSize;
    if (viewportSize == null) return;
    _terminal.resize(
      viewportSize.width,
      viewportSize.height,
      size.width.round(),
      size.height.round(),
    );
    if (attached) {
      markNeedsPaint();
      // `_applyTerminalResize` is also reached from `performLayout`; calling
      // `markNeedsLayout` there re-dirties the render object mid-layout and
      // triggers "mutated in its own performLayout". Only request a layout when
      // we are outside the layout/paint phase, otherwise paint is enough.
      final phase = SchedulerBinding.instance.schedulerPhase;
      if (phase == SchedulerPhase.persistentCallbacks) {
        markNeedsPaint();
      } else {
        markNeedsLayout();
      }
    }
  }

  /// Update the scroll offset based on the current terminal state. This should
  /// be called in [performLayout] after the viewport size has been updated.
  void _updateScrollOffset() {
    _offset.applyViewportDimension(_viewportHeight);
    _offset.applyContentDimensions(0, _maxScrollExtent);
  }

  bool get _isComposingText {
    return _composingText != null && _composingText!.isNotEmpty;
  }

  bool get _shouldShowCursor {
    return _terminal.cursorVisibleMode || _alwaysShowCursor || _isComposingText;
  }

  double get _viewportHeight {
    return size.height - _padding.vertical;
  }

  double get _maxScrollExtent {
    return max(_terminalHeight - _viewportHeight, 0.0);
  }

  double get _lineOffset {
    return -_scrollOffset + _padding.top;
  }

  /// The offset of the cursor from the top left corner of this render object.
  Offset get cursorOffset {
    final maxCol = _terminal.viewWidth > 0 ? _terminal.viewWidth - 1 : 0;
    final safeCol = _terminal.buffer.cursorX.clamp(0, maxCol);
    return getOffset(
      CellOffset(safeCol, _terminal.buffer.absoluteCursorY),
    );
  }

  Size get cellSize {
    return _painter.cellSize;
  }

  Rect? get globalSelectionRect {
    final selection = _controller.selection;
    if (selection == null) {
      return null;
    }

    final cellSize = _painter.cellSize;
    final lineCount = _terminal.buffer.lines.length;

    double? left, top, right, bottom;
    for (final segment in selection.toSegments()) {
      if (segment.line >= lineCount) {
        break;
      }

      final start = segment.start ?? 0;
      final end = segment.end ?? _terminal.viewWidth;
      final segmentLeft = start * cellSize.width;
      final segmentRight = end * cellSize.width;
      final segmentTop = segment.line * cellSize.height + _lineOffset;
      final segmentBottom = segmentTop + cellSize.height;

      left = left == null ? segmentLeft : min(left, segmentLeft);
      right = right == null ? segmentRight : max(right, segmentRight);
      top = top == null ? segmentTop : min(top, segmentTop);
      bottom = bottom == null ? segmentBottom : max(bottom, segmentBottom);
    }

    if (left == null) {
      return null;
    }

    final topLeft = localToGlobal(Offset(left, top!));
    final bottomRight = localToGlobal(Offset(right!, bottom!));
    return Rect.fromPoints(topLeft, bottomRight);
  }

  List<BufferSegment>? _selectionSegments() {
    final selection = _controller.selection;
    if (selection == null) {
      return null;
    }
    final lineCount = _terminal.buffer.lines.length;
    final segments = selection.normalized
        .toSegments()
        .where((segment) => segment.line < lineCount)
        .toList();
    return segments.isEmpty ? null : segments;
  }

  Offset? get selectionStartHandleOffset {
    final segments = _selectionSegments();
    if (segments == null) {
      return null;
    }
    final segment = segments.first;
    final local = getOffset(CellOffset(segment.start ?? 0, segment.line));
    return localToGlobal(local.translate(0, _painter.cellSize.height));
  }

  Offset? get selectionEndHandleOffset {
    final segments = _selectionSegments();
    if (segments == null) {
      return null;
    }
    final segment = segments.last;
    final local = getOffset(
      CellOffset(segment.end ?? _terminal.viewWidth, segment.line),
    );
    return localToGlobal(local.translate(0, _painter.cellSize.height));
  }

  void updateSelectionStart(Offset globalPosition) {
    final selection = _controller.selection?.normalized;
    if (selection == null) {
      return;
    }
    var cell = getCellOffset(globalToLocal(globalPosition));
    if (cell.isAfterOrSame(selection.end)) {
      final maxX = (selection.end.x - 1).clamp(0, _terminal.viewWidth - 1);
      cell = CellOffset(maxX, selection.end.y);
    }
    _controller.setSelection(
      _terminal.buffer.createAnchorFromOffset(cell),
      _terminal.buffer.createAnchorFromOffset(selection.end),
    );
  }

  void updateSelectionEnd(Offset globalPosition) {
    final selection = _controller.selection?.normalized;
    if (selection == null) {
      return;
    }
    final raw = getCellOffset(globalToLocal(globalPosition));
    var cell = CellOffset(
      (raw.x + 1).clamp(1, _terminal.viewWidth),
      raw.y,
    );
    if (cell.isBeforeOrSame(selection.begin)) {
      final minX = (selection.begin.x + 1).clamp(1, _terminal.viewWidth);
      cell = CellOffset(minX, selection.begin.y);
    }
    _controller.setSelection(
      _terminal.buffer.createAnchorFromOffset(selection.begin),
      _terminal.buffer.createAnchorFromOffset(cell),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _paint(context, offset);
    context.setWillChangeHint();
  }

  void _paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;

    final maxScroll = _maxScrollExtent;
    if ((_scrollOffset > maxScroll) ||
        (_stickToBottom &&
            _controller.selection == null &&
            (maxScroll - _scrollOffset).abs() > 0.5)) {
      _isUpdatingLayout = true;
      try {
        _offset.correctBy((maxScroll - _scrollOffset).clamp(-_scrollOffset, double.infinity));
        _updateScrollOffset();
      } finally {
        _isUpdatingLayout = false;
      }
    }

    final lines = _terminal.buffer.lines;
    final charHeight = _painter.cellSize.height;

    final firstLineOffset = _scrollOffset - _padding.top;
    final lastLineOffset = _scrollOffset + size.height + _padding.bottom;

    final firstLine = firstLineOffset ~/ charHeight;
    final lastLine = lastLineOffset ~/ charHeight;

    final effectFirstLine = firstLine.clamp(0, lines.length - 1);
    final effectLastLine = lastLine.clamp(0, lines.length - 1);

    for (var i = effectFirstLine; i <= effectLastLine; i++) {
      _painter.paintLine(
        canvas,
        offset.translate(0, (i * charHeight + _lineOffset).truncateToDouble()),
        lines[i],
      );
    }

    _paintOverlays(canvas, offset, effectFirstLine, effectLastLine);

    if (_terminal.buffer.absoluteCursorY >= effectFirstLine &&
        _terminal.buffer.absoluteCursorY <= effectLastLine) {
      if (_isComposingText) {
        _paintComposingText(canvas, offset + cursorOffset);
      }

      if (_shouldShowCursor) {
        _painter.paintCursor(
          canvas,
          offset + cursorOffset,
          cursorType: _cursorType,
          hasFocus: _focusNode.hasFocus,
        );
      }
    }

    _paintHighlights(
      canvas,
      _controller.highlights,
      effectFirstLine,
      effectLastLine,
    );

    if (_controller.selection != null) {
      _paintSelection(
        canvas,
        _controller.selection!,
        effectFirstLine,
        effectLastLine,
      );
    }
  }

  void _paintOverlays(
    Canvas canvas,
    Offset paintOffset,
    int firstLine,
    int lastLine,
  ) {
    if (_overlays.isEmpty) return;

    for (final overlay in _overlays) {
      if (overlay.row < firstLine || overlay.row > lastLine) continue;
      if (overlay.column < 0 || overlay.column >= _terminal.viewWidth) {
        continue;
      }

      final offset = paintOffset.translate(
        overlay.column * _painter.cellSize.width,
        overlay.row * _painter.cellSize.height + _lineOffset,
      );
      _painter.paintOverlayText(
        canvas,
        offset,
        text: overlay.text,
        foreground: overlay.foreground,
        background: overlay.background,
        opacity: overlay.opacity,
        erase: overlay.erase,
      );
    }
  }

  /// Paints the text that is currently being composed in IME to [canvas] at
  /// [offset]. Kept strictly on a single line clipped to the viewport width so
  /// IME composition never wraps down over unrelated terminal output lines.
  void _paintComposingText(Canvas canvas, Offset offset) {
    final composingText = _composingText;
    if (composingText == null || composingText.isEmpty) {
      return;
    }

    final availWidth = max(_painter.cellSize.width, size.width - offset.dx);
    final style = _painter.textStyle.toTextStyle(
      color: _painter.resolveForegroundColor(_terminal.cursor.foreground),
      backgroundColor: _painter.theme.background,
      underline: true,
    );

    final builder = ParagraphBuilder(
      style.getParagraphStyle(maxLines: 1, ellipsis: '…'),
    );
    builder.pushStyle(style.getTextStyle(textScaler: _painter.textScaler));
    builder.addText(composingText);

    final paragraph = builder.build();
    paragraph.layout(ParagraphConstraints(width: availWidth));

    // Paint clean opaque backdrop under the single-line composing pill so
    // underlying glyphs do not bleed through.
    final bgRect = Rect.fromLTWH(
      offset.dx,
      offset.dy,
      min(paragraph.maxIntrinsicWidth + 2, availWidth),
      _painter.cellSize.height,
    );
    canvas.drawRect(bgRect, Paint()..color = _painter.theme.background);
    canvas.drawParagraph(paragraph, offset);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          paragraph.dispose();
        } catch (_) {}
      });
    });
  }

  void _paintSelection(
    Canvas canvas,
    BufferRange selection,
    int firstLine,
    int lastLine,
  ) {
    for (final segment in selection.toSegments()) {
      if (segment.line >= _terminal.buffer.lines.length) {
        break;
      }

      if (segment.line < firstLine) {
        continue;
      }

      if (segment.line > lastLine) {
        break;
      }

      _paintSegment(canvas, segment, _painter.theme.selection);
    }
  }

  void _paintHighlights(
    Canvas canvas,
    List<TerminalHighlight> highlights,
    int firstLine,
    int lastLine,
  ) {
    for (var highlight in _controller.highlights) {
      final range = highlight.range?.normalized;

      if (range == null ||
          range.begin.y > lastLine ||
          range.end.y < firstLine) {
        continue;
      }

      for (var segment in range.toSegments()) {
        if (segment.line < firstLine) {
          continue;
        }

        if (segment.line > lastLine) {
          break;
        }

        _paintSegment(canvas, segment, highlight.color);
      }
    }
  }

  @pragma('vm:prefer-inline')
  void _paintSegment(Canvas canvas, BufferSegment segment, Color color) {
    final start = segment.start ?? 0;
    final end = segment.end ?? _terminal.viewWidth;

    final startOffset = Offset(
      start * _painter.cellSize.width,
      segment.line * _painter.cellSize.height + _lineOffset,
    );

    _painter.paintHighlight(canvas, startOffset, end - start, color);
  }
}

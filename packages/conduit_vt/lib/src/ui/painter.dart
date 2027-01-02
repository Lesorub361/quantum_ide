import 'dart:ui';
import 'package:flutter/painting.dart';

import 'package:conduit_vt/src/ui/palette_builder.dart';
import 'package:conduit_vt/src/ui/paragraph_cache.dart';
import 'package:conduit_vt/xterm.dart';

/// Encapsulates the logic for painting various terminal elements.
class TerminalPainter {
  TerminalPainter({
    required TerminalTheme theme,
    required TerminalStyle textStyle,
    required TextScaler textScaler,
  })  : _textStyle = textStyle,
        _theme = theme,
        _textScaler = textScaler;

  /// A lookup table from terminal colors to Flutter colors.
  late var _colorPalette = PaletteBuilder(_theme).build();

  /// Size of each character in the terminal.
  late var _cellSize = _measureCharSize();

  /// The cached for cells in the terminal. Should be cleared when the same
  /// cell no longer produces the same visual output. For example, when
  /// [_textStyle] is changed, or when the system font changes.
  final _paragraphCache = ParagraphCache(8192);

  TerminalStyle get textStyle => _textStyle;
  TerminalStyle _textStyle;
  set textStyle(TerminalStyle value) {
    if (value == _textStyle) return;
    _textStyle = value;
    _cellSize = _measureCharSize();
    _paragraphCache.clear();
  }

  TextScaler get textScaler => _textScaler;
  TextScaler _textScaler = TextScaler.linear(1.0);
  set textScaler(TextScaler value) {
    if (value == _textScaler) return;
    _textScaler = value;
    _cellSize = _measureCharSize();
    _paragraphCache.clear();
  }

  TerminalTheme get theme => _theme;
  TerminalTheme _theme;
  set theme(TerminalTheme value) {
    if (value == _theme) return;
    _theme = value;
    _colorPalette = PaletteBuilder(value).build();
    _paragraphCache.clear();
  }

  Size _measureCharSize() {
    const test = 'mmmmmmmmmm';

    final textStyle = _textStyle.toTextStyle();
    final builder = ParagraphBuilder(textStyle.getParagraphStyle());
    builder.pushStyle(textStyle.getTextStyle(textScaler: _textScaler));
    builder.addText(test);

    final paragraph = builder.build();
    paragraph.layout(ParagraphConstraints(width: double.infinity));

    final result = Size(
      paragraph.maxIntrinsicWidth / test.length,
      paragraph.height,
    );

    paragraph.dispose();
    return result;
  }

  /// The size of each character in the terminal.
  Size get cellSize => _cellSize;

  /// When the set of font available to the system changes, call this method to
  /// clear cached state related to font rendering.
  void clearFontCache() {
    _cellSize = _measureCharSize();
    _paragraphCache.clear();
  }

  /// Paints the cursor based on the current cursor type.
  void paintCursor(
    Canvas canvas,
    Offset offset, {
    required TerminalCursorType cursorType,
    bool hasFocus = true,
  }) {
    final paint = Paint()
      ..color = _theme.cursor
      ..strokeWidth = 1;

    if (!hasFocus) {
      paint.style = PaintingStyle.stroke;
      canvas.drawRect(offset & _cellSize, paint);
      return;
    }

    switch (cursorType) {
      case TerminalCursorType.block:
        paint.style = PaintingStyle.fill;
        canvas.drawRect(offset & _cellSize, paint);
        return;
      case TerminalCursorType.underline:
        return canvas.drawLine(
          Offset(offset.dx, offset.dy + _cellSize.height - 1),
          Offset(
            offset.dx + _cellSize.width,
            offset.dy + _cellSize.height - 1,
          ),
          paint,
        );
      case TerminalCursorType.verticalBar:
        return canvas.drawLine(
          offset,
          Offset(offset.dx, offset.dy + _cellSize.height),
          paint,
        );
    }
  }

  @pragma('vm:prefer-inline')
  void paintHighlight(Canvas canvas, Offset offset, int length, Color color) {
    final endOffset = offset.translate(
      length * _cellSize.width,
      _cellSize.height,
    );

    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;

    canvas.drawRect(Rect.fromPoints(offset, endOffset), paint);
  }

  /// Paints [line] to [canvas] at [offset]. The x offset of [offset] is usually
  /// 0, and the y offset is the top of the line.
  ///
  /// Uses background run-coalescing, crisp vector box-drawing / block-element
  /// rendering, and grid-safe ASCII/Cyrillic foreground run-batching to slash
  /// `Paragraph` draw calls while keeping every column strictly aligned.
  void paintLine(Canvas canvas, Offset offset, BufferLine line) {
    final len = line.length;
    if (len == 0) return;

    final cellData = CellData.empty();
    final cellW = _cellSize.width;
    final cellH = _cellSize.height;

    // Pass 1: Coalesced background spans (reduces drawRect calls dramatically).
    Color? runBg;
    var runStart = 0;
    void flushBg(int endCol) {
      if (runBg == null || endCol <= runStart) return;
      canvas.drawRect(
        Rect.fromLTWH(
          offset.dx + runStart * cellW,
          offset.dy,
          (endCol - runStart) * cellW + 0.5,
          cellH + 0.5,
        ),
        Paint()..color = runBg!,
      );
      runBg = null;
    }

    for (var i = 0; i < len; i++) {
      line.getCellData(i, cellData);
      final bg = _effectiveCellBackground(cellData);
      final charWidth = cellData.content >> CellContent.widthShift;
      final step = charWidth == 2 ? 2 : 1;
      if (bg != runBg) {
        flushBg(i);
        runBg = bg;
        runStart = i;
      }
      if (step == 2) i++;
    }
    flushBg(len);

    // Pass 2: Foreground glyphs (vector box-drawing + batched monospace runs).
    final runBuf = StringBuffer();
    var fgRunStart = -1;
    var fgRunFg = 0;
    var fgRunBg = 0;
    var fgRunFlags = 0;

    void flushFgRun() {
      if (fgRunStart < 0 || runBuf.isEmpty) {
        runBuf.clear();
        fgRunStart = -1;
        return;
      }
      final text = runBuf.toString();
      final startCol = fgRunStart;
      runBuf.clear();
      fgRunStart = -1;
      _paintTextRun(
        canvas,
        offset.translate(startCol * cellW, 0),
        text,
        fgRunFg,
        fgRunBg,
        fgRunFlags,
        startCol,
        line,
      );
    }

    for (var i = 0; i < len; i++) {
      line.getCellData(i, cellData);
      final charCode = cellData.content & CellContent.codepointMask;
      final charWidth = cellData.content >> CellContent.widthShift;

      if (charCode == 0 ||
          (charCode == 0x20 && (cellData.flags & CellFlags.underline == 0))) {
        flushFgRun();
        if (charWidth == 2) i++;
        continue;
      }

      if (isVectorBoxOrBlockChar(charCode)) {
        flushFgRun();
        final fgColor = _effectiveCellForeground(cellData);
        _paintVectorBoxOrBlock(
          canvas,
          offset.translate(i * cellW, 0),
          charCode,
          fgColor,
        );
        if (charWidth == 2) i++;
        continue;
      }

      final canBatch =
          charWidth == 1 &&
          (cellData.flags & CellFlags.underline == 0) &&
          ((charCode >= 0x21 && charCode <= 0x7E) ||
              (charCode >= 0x0410 && charCode <= 0x044F) ||
              charCode == 0x0401 ||
              charCode == 0x0451);

      if (canBatch) {
        if (fgRunStart >= 0 &&
            (cellData.foreground != fgRunFg ||
                cellData.background != fgRunBg ||
                cellData.flags != fgRunFlags ||
                runBuf.length >= 64)) {
          flushFgRun();
        }
        if (fgRunStart < 0) {
          fgRunStart = i;
          fgRunFg = cellData.foreground;
          fgRunBg = cellData.background;
          fgRunFlags = cellData.flags;
        }
        runBuf.writeCharCode(charCode);
      } else {
        flushFgRun();
        paintCellForeground(
          canvas,
          offset.translate(i * cellW, 0),
          cellData,
        );
      }

      if (charWidth == 2) {
        i++;
      }
    }
    flushFgRun();
  }

  /// True for box-drawing lines/corners and block shading characters rendered
  /// crisply via native canvas geometry (zero font-metric gaps or misalignment).
  static bool isVectorBoxOrBlockChar(int cp) =>
      (cp >= 0x2500 && cp <= 0x257F) || (cp >= 0x2580 && cp <= 0x259F);

  void _paintTextRun(
    Canvas canvas,
    Offset offset,
    String text,
    int fgRaw,
    int bgRaw,
    int flags,
    int startCol,
    BufferLine line,
  ) {
    final cacheKey = Object.hash(
      text,
      fgRaw,
      bgRaw,
      flags,
      _textScaler,
      _textStyle,
    );
    var paragraph = _paragraphCache.getLayoutFromCache(cacheKey);
    if (paragraph == null) {
      final style = _resolveTextStyle(fgRaw, bgRaw, flags);
      paragraph = _paragraphCache.performAndCacheLayout(
        text,
        style,
        _textScaler,
        cacheKey,
      );
    }
    final expectedW = text.length * _cellSize.width;
    final actualW = paragraph.maxIntrinsicWidth;
    // Grid-lock guard: if the font's run width matches the terminal grid
    // closely (standard for monospace fonts), paint the entire run in 1 call;
    // otherwise fall back to cell-by-cell alignment so columns never drift.
    if ((actualW - expectedW).abs() <= 1.5) {
      canvas.drawParagraph(paragraph, offset);
      return;
    }
    final cellData = CellData.empty();
    for (var j = 0; j < text.length; j++) {
      line.getCellData(startCol + j, cellData);
      paintCellForeground(
        canvas,
        offset.translate(j * _cellSize.width, 0),
        cellData,
      );
    }
  }

  TextStyle _resolveTextStyle(int fgRaw, int bgRaw, int cellFlags) {
    var color = cellFlags & CellFlags.inverse == 0
        ? resolveForegroundColor(fgRaw)
        : resolveBackgroundColor(bgRaw);
    if (cellFlags & CellFlags.faint != 0) {
      color = color.withValues(alpha: color.a * 0.5);
    }
    return _textStyle.toTextStyle(
      color: color,
      bold: cellFlags & CellFlags.bold != 0,
      italic: cellFlags & CellFlags.italic != 0,
      underline: cellFlags & CellFlags.underline != 0,
    );
  }

  Color _effectiveCellForeground(CellData cellData) {
    final flags = cellData.flags;
    var color = flags & CellFlags.inverse == 0
        ? resolveForegroundColor(cellData.foreground)
        : resolveBackgroundColor(cellData.background);
    if (flags & CellFlags.faint != 0) {
      color = color.withValues(alpha: color.a * 0.5);
    }
    return color;
  }

  Color? _effectiveCellBackground(CellData cellData) {
    final colorType = cellData.background & CellColor.typeMask;
    if (cellData.flags & CellFlags.inverse != 0) {
      return resolveForegroundColor(cellData.foreground);
    }
    if (colorType == CellColor.normal) return null;
    return resolveBackgroundColor(cellData.background);
  }

  void _paintVectorBoxOrBlock(
    Canvas canvas,
    Offset offset,
    int cp,
    Color color,
  ) {
    final w = _cellSize.width;
    final h = _cellSize.height;
    final x = offset.dx;
    final y = offset.dy;
    final cx = x + w * 0.5;
    final cy = y + h * 0.5;
    final thin = (w * 0.12).clamp(1.0, 2.0);
    final thick = (thin * 1.85).clamp(1.8, 3.2);

    // Block elements (0x2580..0x259F)
    if (cp >= 0x2580 && cp <= 0x259F) {
      final fill = Paint()..color = color;
      switch (cp) {
        case 0x2580: // ▀ upper half
          canvas.drawRect(Rect.fromLTWH(x, y, w + 0.5, h * 0.5 + 0.5), fill);
          return;
        case 0x2584: // ▄ lower half
          canvas.drawRect(
            Rect.fromLTWH(x, cy, w + 0.5, h * 0.5 + 0.5),
            fill,
          );
          return;
        case 0x2588: // █ full block
          canvas.drawRect(Rect.fromLTWH(x, y, w + 0.5, h + 0.5), fill);
          return;
        case 0x258C: // ▌ left half
          canvas.drawRect(Rect.fromLTWH(x, y, w * 0.5 + 0.5, h + 0.5), fill);
          return;
        case 0x2590: // ▐ right half
          canvas.drawRect(Rect.fromLTWH(cx, y, w * 0.5 + 0.5, h + 0.5), fill);
          return;
        case 0x2591: // ░ light shade
          canvas.drawRect(
            Rect.fromLTWH(x, y, w + 0.5, h + 0.5),
            Paint()..color = color.withValues(alpha: color.a * 0.25),
          );
          return;
        case 0x2592: // ▒ medium shade
          canvas.drawRect(
            Rect.fromLTWH(x, y, w + 0.5, h + 0.5),
            Paint()..color = color.withValues(alpha: color.a * 0.5),
          );
          return;
        case 0x2593: // ▓ dark shade
          canvas.drawRect(
            Rect.fromLTWH(x, y, w + 0.5, h + 0.5),
            Paint()..color = color.withValues(alpha: color.a * 0.75),
          );
          return;
        default:
          if (cp >= 0x2581 && cp <= 0x2587) {
            final frac = (cp - 0x2580) / 8.0;
            canvas.drawRect(
              Rect.fromLTWH(x, y + h * (1 - frac), w + 0.5, h * frac + 0.5),
              fill,
            );
            return;
          }
          if (cp >= 0x2589 && cp <= 0x258F) {
            final frac = (0x2590 - cp) / 8.0;
            canvas.drawRect(
              Rect.fromLTWH(x, y, w * frac + 0.5, h + 0.5),
              fill,
            );
            return;
          }
      }
    }

    // Box drawing lines & corners (0x2500..0x257F)
    final pThin = Paint()
      ..color = color
      ..strokeWidth = thin
      ..strokeCap = StrokeCap.square
      ..style = PaintingStyle.stroke;
    final pThick = Paint()
      ..color = color
      ..strokeWidth = thick
      ..strokeCap = StrokeCap.square
      ..style = PaintingStyle.stroke;

    void seg({
      bool left = false,
      bool right = false,
      bool up = false,
      bool down = false,
      bool heavy = false,
    }) {
      final p = heavy ? pThick : pThin;
      if (left) canvas.drawLine(Offset(x, cy), Offset(cx, cy), p);
      if (right) canvas.drawLine(Offset(cx, cy), Offset(x + w, cy), p);
      if (up) canvas.drawLine(Offset(cx, y), Offset(cx, cy), p);
      if (down) canvas.drawLine(Offset(cx, cy), Offset(cx, y + h), p);
    }

    final dOff = (thin * 1.35).clamp(1.3, 2.4);
    void dbl({
      bool left = false,
      bool right = false,
      bool up = false,
      bool down = false,
    }) {
      if (left && right && !up && !down) {
        canvas.drawLine(Offset(x, cy - dOff), Offset(x + w, cy - dOff), pThin);
        canvas.drawLine(Offset(x, cy + dOff), Offset(x + w, cy + dOff), pThin);
        return;
      }
      if (up && down && !left && !right) {
        canvas.drawLine(Offset(cx - dOff, y), Offset(cx - dOff, y + h), pThin);
        canvas.drawLine(Offset(cx + dOff, y), Offset(cx + dOff, y + h), pThin);
        return;
      }
      if (left) {
        canvas.drawLine(Offset(x, cy - dOff), Offset(cx, cy - dOff), pThin);
        canvas.drawLine(Offset(x, cy + dOff), Offset(cx, cy + dOff), pThin);
      }
      if (right) {
        canvas.drawLine(Offset(cx, cy - dOff), Offset(x + w, cy - dOff), pThin);
        canvas.drawLine(Offset(cx, cy + dOff), Offset(x + w, cy + dOff), pThin);
      }
      if (up) {
        canvas.drawLine(Offset(cx - dOff, y), Offset(cx - dOff, cy), pThin);
        canvas.drawLine(Offset(cx + dOff, y), Offset(cx + dOff, cy), pThin);
      }
      if (down) {
        canvas.drawLine(Offset(cx - dOff, cy), Offset(cx - dOff, y + h), pThin);
        canvas.drawLine(Offset(cx + dOff, cy), Offset(cx + dOff, y + h), pThin);
      }
    }

    switch (cp) {
      case 0x2500: // ─
        seg(left: true, right: true);
        return;
      case 0x2501: // ━
        seg(left: true, right: true, heavy: true);
        return;
      case 0x2502: // │
        seg(up: true, down: true);
        return;
      case 0x2503: // ┃
        seg(up: true, down: true, heavy: true);
        return;
      case 0x250C: // ┌
        seg(right: true, down: true);
        return;
      case 0x250F: // ┏
        seg(right: true, down: true, heavy: true);
        return;
      case 0x2510: // ┐
        seg(left: true, down: true);
        return;
      case 0x2513: // ┓
        seg(left: true, down: true, heavy: true);
        return;
      case 0x2514: // └
        seg(right: true, up: true);
        return;
      case 0x2517: // ┗
        seg(right: true, up: true, heavy: true);
        return;
      case 0x2518: // ┘
        seg(left: true, up: true);
        return;
      case 0x251B: // ┛
        seg(left: true, up: true, heavy: true);
        return;
      case 0x251C: // ├
        seg(up: true, down: true, right: true);
        return;
      case 0x2523: // ┣
        seg(up: true, down: true, right: true, heavy: true);
        return;
      case 0x2524: // ┤
        seg(up: true, down: true, left: true);
        return;
      case 0x252B: // ┫
        seg(up: true, down: true, left: true, heavy: true);
        return;
      case 0x252C: // ┬
        seg(left: true, right: true, down: true);
        return;
      case 0x2533: // ┳
        seg(left: true, right: true, down: true, heavy: true);
        return;
      case 0x2534: // ┴
        seg(left: true, right: true, up: true);
        return;
      case 0x253B: // ┻
        seg(left: true, right: true, up: true, heavy: true);
        return;
      case 0x253C: // ┼
        seg(left: true, right: true, up: true, down: true);
        return;
      case 0x254B: // ╋
        seg(left: true, right: true, up: true, down: true, heavy: true);
        return;
      case 0x2550: // ═
        dbl(left: true, right: true);
        return;
      case 0x2551: // ║
        dbl(up: true, down: true);
        return;
      case 0x2554: // ╔
        dbl(right: true, down: true);
        return;
      case 0x2557: // ╗
        dbl(left: true, down: true);
        return;
      case 0x255A: // ╚
        dbl(right: true, up: true);
        return;
      case 0x255D: // ╝
        dbl(left: true, up: true);
        return;
      case 0x2560: // ╠
        dbl(up: true, down: true, right: true);
        return;
      case 0x2563: // ╣
        dbl(up: true, down: true, left: true);
        return;
      case 0x2566: // ╦
        dbl(left: true, right: true, down: true);
        return;
      case 0x2569: // ╩
        dbl(left: true, right: true, up: true);
        return;
      case 0x256C: // ╬
        dbl(left: true, right: true, up: true, down: true);
        return;
      case 0x256D: // ╭ rounded top-left
        final r = w * 0.5;
        canvas.drawPath(
          Path()
            ..moveTo(cx, y + h)
            ..lineTo(cx, cy + r * 0.4)
            ..quadraticBezierTo(cx, cy, cx + r, cy),
          pThin,
        );
        return;
      case 0x256E: // ╮ rounded top-right
        final r = w * 0.5;
        canvas.drawPath(
          Path()
            ..moveTo(x, cy)
            ..quadraticBezierTo(cx, cy, cx, cy + r * 0.4)
            ..lineTo(cx, y + h),
          pThin,
        );
        return;
      case 0x256F: // ╯ rounded bottom-right
        final r = w * 0.5;
        canvas.drawPath(
          Path()
            ..moveTo(cx, y)
            ..lineTo(cx, cy - r * 0.4)
            ..quadraticBezierTo(cx, cy, x, cy),
          pThin,
        );
        return;
      case 0x2570: // ╰ rounded bottom-left
        final r = w * 0.5;
        canvas.drawPath(
          Path()
            ..moveTo(cx, y)
            ..lineTo(cx, cy - r * 0.4)
            ..quadraticBezierTo(cx, cy, x + w, cy),
          pThin,
        );
        return;
      case 0x2574: // ╴
        seg(left: true);
        return;
      case 0x2575: // ╵
        seg(up: true);
        return;
      case 0x2576: // ╶
        seg(right: true);
        return;
      case 0x2577: // ╷
        seg(down: true);
        return;
      default:
        // Fallback: render rare box-drawing variants via font glyph.
        final style = _textStyle.toTextStyle(color: color);
        final builder = ParagraphBuilder(style.getParagraphStyle())
          ..pushStyle(style.getTextStyle(textScaler: _textScaler))
          ..addText(String.fromCharCode(cp));
        final p = builder.build()..layout(ParagraphConstraints(width: w));
        canvas.drawParagraph(p, offset);
        p.dispose();
    }
  }

  void paintOverlayText(
    Canvas canvas,
    Offset offset, {
    required String text,
    Color? foreground,
    Color? background,
    double opacity = 1,
    bool erase = false,
  }) {
    if (text.isEmpty && !erase) return;

    final effectiveOpacity = opacity.clamp(0.0, 1.0);
    final backgroundColor = background ?? (erase ? _theme.background : null);
    if (backgroundColor != null) {
      final paint = Paint()
        ..color = backgroundColor.withValues(
          alpha: backgroundColor.a * effectiveOpacity,
        );
      canvas.drawRect(offset & _cellSize, paint);
    }

    if (text.isEmpty) return;

    final style = _textStyle.toTextStyle(
      color: (foreground ?? _theme.foreground).withValues(
        alpha: effectiveOpacity,
      ),
    );
    final builder = ParagraphBuilder(style.getParagraphStyle())
      ..pushStyle(style.getTextStyle(textScaler: _textScaler))
      ..addText(text);
    final paragraph = builder.build()
      ..layout(ParagraphConstraints(width: _cellSize.width));

    canvas.drawParagraph(paragraph, offset);
    paragraph.dispose();
  }

  @pragma('vm:prefer-inline')
  void paintCell(Canvas canvas, Offset offset, CellData cellData) {
    paintCellBackground(canvas, offset, cellData);
    paintCellForeground(canvas, offset, cellData);
  }

  /// Paints the character in the cell represented by [cellData] to [canvas] at
  /// [offset].
  @pragma('vm:prefer-inline')
  void paintCellForeground(Canvas canvas, Offset offset, CellData cellData) {
    final charCode = cellData.content & CellContent.codepointMask;
    if (charCode == 0) return;
    if (charCode == 0x20 && (cellData.flags & CellFlags.underline == 0)) return;

    final cacheKey =
        cellData.getHash() ^ _textScaler.hashCode ^ _textStyle.hashCode;
    var paragraph = _paragraphCache.getLayoutFromCache(cacheKey);

    if (paragraph == null) {
      final cellFlags = cellData.flags;

      var color = cellFlags & CellFlags.inverse == 0
          ? resolveForegroundColor(cellData.foreground)
          : resolveBackgroundColor(cellData.background);

      if (cellData.flags & CellFlags.faint != 0) {
        color = color.withValues(alpha: color.a * 0.5);
      }

      final style = _textStyle.toTextStyle(
        color: color,
        bold: cellFlags & CellFlags.bold != 0,
        italic: cellFlags & CellFlags.italic != 0,
        underline: cellFlags & CellFlags.underline != 0,
      );

      // Flutter does not draw an underline below a space which is not between
      // other regular characters. As only single characters are drawn, this
      // will never produce an underline below a space in the terminal. As a
      // workaround the regular space CodePoint 0x20 is replaced with
      // the CodePoint 0xA0. This is a non breaking space and a underline can be
      // drawn below it.
      var char = String.fromCharCode(charCode);
      if (cellFlags & CellFlags.underline != 0 && charCode == 0x20) {
        char = String.fromCharCode(0xA0);
      }

      paragraph = _paragraphCache.performAndCacheLayout(
        char,
        style,
        _textScaler,
        cacheKey,
      );
    }

    // Fit oversized fallback/emoji glyphs horizontally inside their allocated
    // cell span so no character ever bleeds onto adjacent columns.
    final charWidth = cellData.content >> CellContent.widthShift;
    final allocatedW = _cellSize.width * (charWidth == 2 ? 2 : 1);
    final actualW = paragraph.maxIntrinsicWidth;
    if (actualW > allocatedW * 1.06 && allocatedW > 0) {
      final scaleX = allocatedW / actualW;
      canvas.save();
      canvas.translate(offset.dx, offset.dy);
      canvas.scale(scaleX, 1.0);
      canvas.drawParagraph(paragraph, Offset.zero);
      canvas.restore();
    } else {
      canvas.drawParagraph(paragraph, offset);
    }
  }

  /// Paints the background of a cell represented by [cellData] to [canvas] at
  /// [offset].
  @pragma('vm:prefer-inline')
  void paintCellBackground(Canvas canvas, Offset offset, CellData cellData) {
    late Color color;
    final colorType = cellData.background & CellColor.typeMask;

    if (cellData.flags & CellFlags.inverse != 0) {
      color = resolveForegroundColor(cellData.foreground);
    } else if (colorType == CellColor.normal) {
      return;
    } else {
      color = resolveBackgroundColor(cellData.background);
    }

    final paint = Paint()..color = color;
    final doubleWidth = cellData.content >> CellContent.widthShift == 2;
    final widthScale = doubleWidth ? 2 : 1;
    final size = Size(_cellSize.width * widthScale + 1, _cellSize.height);
    canvas.drawRect(offset & size, paint);
  }

  /// Get the effective foreground color for a cell from information encoded in
  /// [cellColor].
  @pragma('vm:prefer-inline')
  Color resolveForegroundColor(int cellColor) {
    final colorType = cellColor & CellColor.typeMask;
    final colorValue = cellColor & CellColor.valueMask;

    switch (colorType) {
      case CellColor.normal:
        return _theme.foreground;
      case CellColor.named:
      case CellColor.palette:
        return _colorPalette[colorValue];
      case CellColor.rgb:
      default:
        return Color(colorValue | 0xFF000000);
    }
  }

  /// Get the effective background color for a cell from information encoded in
  /// [cellColor].
  @pragma('vm:prefer-inline')
  Color resolveBackgroundColor(int cellColor) {
    final colorType = cellColor & CellColor.typeMask;
    final colorValue = cellColor & CellColor.valueMask;

    switch (colorType) {
      case CellColor.normal:
        return _theme.background;
      case CellColor.named:
      case CellColor.palette:
        return _colorPalette[colorValue];
      case CellColor.rgb:
      default:
        return Color(colorValue | 0xFF000000);
    }
  }
}

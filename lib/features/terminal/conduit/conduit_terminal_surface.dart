import 'package:conduit_vt/conduit_vt.dart';
import 'package:flutter/material.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/core/theme/bundled_fonts.dart';
import 'package:quantum_ide/core/theme/conduit_palette.dart';

/// Maps a persisted cursor-style preference (`'block' | 'bar' | 'underline'`)
/// to `conduit_vt`'s [TerminalCursorType].
TerminalCursorType resolveTerminalCursorType(String style) {
  return switch (style) {
    'bar' => TerminalCursorType.verticalBar,
    'underline' => TerminalCursorType.underline,
    _ => TerminalCursorType.block,
  };
}

/// Terminal rendering surface powered by `conduit_vt` (`TerminalView`)
/// with built-in selection loupe, pinch-to-zoom, cursor style, opacity,
/// offline bundled fonts, and Conduit color palettes.
class ConduitTerminalSurface extends StatefulWidget {
  const ConduitTerminalSurface({
    required this.terminal,
    required this.controller,
    required this.palette,
    required this.brightness,
    required this.fontFamily,
    required this.fontSize,
    required this.onFontSizeChanged,
    this.focusNode,
    this.autofocus = false,
    this.terminalMouseInput = false,
    this.onTapUp,
    this.onSecondaryTapDown,
    this.customTheme,
    this.cursorType = TerminalCursorType.block,
    this.backgroundOpacity = 1.0,
    this.hardwareKeyboardOnly = false,
    this.autoResize = true,
    super.key,
  });

  final Terminal terminal;
  final TerminalController controller;
  final AppPalette palette;
  final Brightness brightness;
  final String fontFamily;
  final double fontSize;
  final ValueChanged<double> onFontSizeChanged;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool terminalMouseInput;
  final void Function(TapUpDetails, CellOffset)? onTapUp;
  final void Function(TapDownDetails, CellOffset)? onSecondaryTapDown;
  final TerminalTheme? customTheme;
  final TerminalCursorType cursorType;
  final double backgroundOpacity;
  final bool hardwareKeyboardOnly;
  final bool autoResize;

  @override
  State<ConduitTerminalSurface> createState() => _ConduitTerminalSurfaceState();
}

class _ConduitTerminalSurfaceState extends State<ConduitTerminalSurface> {
  final _pinchPointers = <int, Offset>{};
  double? _pinchStartDistance;
  double? _pinchStartFontSize;

  static PointerInputs _pointerInputsFor(bool terminalMouseInput) {
    return terminalMouseInput
        ? const PointerInputs({PointerInput.tap})
        : const PointerInputs.none();
  }

  @override
  void initState() {
    super.initState();
    widget.controller.setPointerInputs(
      _pointerInputsFor(widget.terminalMouseInput),
    );
  }

  @override
  void didUpdateWidget(covariant ConduitTerminalSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.terminalMouseInput != widget.terminalMouseInput ||
        oldWidget.controller != widget.controller) {
      widget.controller.setPointerInputs(
        _pointerInputsFor(widget.terminalMouseInput),
      );
    }
  }

  void _handlePointerDown(PointerDownEvent event) {
    _pinchPointers[event.pointer] = event.localPosition;
    if (_pinchPointers.length == 2) {
      _pinchStartDistance = _pinchDistance;
      _pinchStartFontSize = widget.fontSize;
    }
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (!_pinchPointers.containsKey(event.pointer)) return;
    _pinchPointers[event.pointer] = event.localPosition;
    final startDistance = _pinchStartDistance;
    final startFontSize = _pinchStartFontSize;
    if (_pinchPointers.length != 2 ||
        startDistance == null ||
        startDistance == 0 ||
        startFontSize == null) {
      return;
    }
    final rawSize = (startFontSize * (_pinchDistance / startDistance)).clamp(
      kTerminalFontSizeMin,
      kTerminalFontSizeMax,
    );
    final quantized = (rawSize * 2.0).round() / 2.0;
    if ((quantized - widget.fontSize).abs() >= 0.45) {
      widget.onFontSizeChanged(quantized);
    }
  }

  void _handlePointerEnd(PointerEvent event) {
    _pinchPointers.remove(event.pointer);
    if (_pinchPointers.length < 2) {
      _pinchStartDistance = null;
      _pinchStartFontSize = null;
    }
  }

  double get _pinchDistance {
    final points = _pinchPointers.values.take(2).toList();
    if (points.length < 2) return 0;
    return (points[0] - points[1]).distance;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveTheme =
        widget.customTheme ?? widget.palette.terminalThemeFor(widget.brightness);
    final resolvedFamily = resolveBundledMonoFont(widget.fontFamily);
    final opacity = widget.backgroundOpacity.clamp(0.65, 1.0);
    final safeSize = widget.fontSize.clamp(
      kTerminalFontSizeMin,
      kTerminalFontSizeMax,
    );

    return RepaintBoundary(
      child: ClipRect(
        child: ColoredBox(
          color: effectiveTheme.background.withValues(alpha: opacity),
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: _handlePointerDown,
            onPointerMove: _handlePointerMove,
            onPointerUp: _handlePointerEnd,
            onPointerCancel: _handlePointerEnd,
            child: TerminalView(
              widget.terminal,
              controller: widget.controller,
              focusNode: widget.focusNode,
              autofocus: widget.autofocus,
              autoResize: widget.autoResize,
              deleteDetection: true,
              hardwareKeyboardOnly: widget.hardwareKeyboardOnly,
              keyboardType: widget.hardwareKeyboardOnly
                  ? TextInputType.none
                  : TextInputType.visiblePassword,
              theme: effectiveTheme,
              backgroundOpacity: opacity,
              textStyle: TerminalStyle(
                fontFamily: resolvedFamily,
                fontSize: safeSize,
                fontFamilyFallback: kBundledMonoFallbacks,
              ),
              padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
              cursorType: widget.cursorType,
              alwaysShowCursor: true,
              simulateScroll: true,
              onTapUp: widget.onTapUp,
              onSecondaryTapDown: widget.onSecondaryTapDown,
            ),
          ),
        ),
      ),
    );
  }
}

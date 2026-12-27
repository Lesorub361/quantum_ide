import 'dart:async';

import 'package:conduit_vt/conduit_vt.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:quantum_ide/core/theme/conduit_palette.dart';
import 'package:quantum_ide/core/theme/conduit_terminal_appearance.dart';
import 'package:quantum_ide/core/theme/system_navigation_insets.dart';
import 'package:quantum_ide/features/terminal/conduit/conduit_keyboard_controller.dart';
import 'package:quantum_ide/shared/widgets/keyboard_visibility_builder.dart';

enum _KeyTone { neutral, modifier, control, danger, symbol }

/// Modern 2-mode virtual keyboard bar for `conduit_vt` terminals.
///
/// Features:
/// - Visual hierarchy between modifiers, control keys, arrow cluster, danger `^C`, and symbols
/// - Smooth horizontal edge fade (`ShaderMask`) so keys never look sliced in half
/// - Expandable 2nd row with full programming/shell symbols & shortcuts (`^D`, `^Z`, `^L`, etc.)
/// - Comfortable touch targets (`40px` primary row, `36px` symbol row)
class ConduitKeyboardBar extends StatefulWidget {
  const ConduitKeyboardBar({
    required this.terminal,
    required this.keyboardController,
    required this.focusNode,
    required this.palette,
    required this.brightness,
    this.fullscreen = false,
    this.hapticFeedback = true,
    this.keyFontSize = 12.0,
    this.onToggleFullscreen,
    this.onToggleKeyboard,
    this.onPaste,
    this.rows,
    super.key,
  });

  final Terminal terminal;
  final ConduitKeyboardController keyboardController;
  final FocusNode focusNode;
  final AppPalette palette;
  final Brightness brightness;
  final bool fullscreen;
  final bool hapticFeedback;
  final double keyFontSize;
  final VoidCallback? onToggleFullscreen;
  final VoidCallback? onToggleKeyboard;
  final VoidCallback? onPaste;
  final List<TerminalKeyboardRow>? rows;

  @override
  State<ConduitKeyboardBar> createState() => _ConduitKeyboardBarState();
}

class _ConduitKeyboardBarState extends State<ConduitKeyboardBar> {
  static const double _primaryRowHeight = 42;
  static const double _secondaryRowHeight = 36;

  bool _expanded = false;

  static const List<({String label, String text})> _symbolQuickKeys = [
    (label: '/', text: '/'),
    (label: '\\', text: '\\'),
    (label: '-', text: '-'),
    (label: '_', text: '_'),
    (label: '|', text: '|'),
    (label: '~', text: '~'),
    (label: ':', text: ':'),
    (label: ';', text: ';'),
    (label: '"', text: '"'),
    (label: "'", text: "'"),
    (label: '=', text: '='),
    (label: '+', text: '+'),
    (label: '{', text: '{'),
    (label: '}', text: '}'),
    (label: '[', text: '['),
    (label: ']', text: ']'),
    (label: '(', text: '('),
    (label: ')', text: ')'),
    (label: '<', text: '<'),
    (label: '>', text: '>'),
    (label: '&', text: '&'),
    (label: r'$', text: r'$'),
    (label: '*', text: '*'),
    (label: '?', text: '?'),
  ];

  static final List<TerminalKeyboardItem> _centerScrollItems = [
    const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.controlC),
    const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.paste),
    const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.slash),
    const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.dash),
    const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.pipe),
    const TerminalKeyboardItem(
      id: 'tilde',
      kind: TerminalKeyboardItemKind.customText,
      label: '~',
      text: '~',
    ),
    const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.colon),
    const TerminalKeyboardItem(
      id: 'underscore',
      kind: TerminalKeyboardItemKind.customText,
      label: '_',
      text: '_',
    ),
    const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.home),
    const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.end),
    const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.pageUp),
    const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.pageDown),
    const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.functionKeys),
  ];

  Widget _fadeEdges(Widget child) {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.transparent,
          Colors.black,
          Colors.black,
          Colors.transparent,
        ],
        stops: [0.0, 0.025, 0.94, 1.0],
      ).createShader(bounds),
      blendMode: BlendMode.dstIn,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final safePadding = MediaQuery.paddingOf(context);
    final customRows = widget.rows;
    final palette = widget.palette;
    final brightness = widget.brightness;
    final dividerColor = palette.hairlineFor(brightness);
    final barBg = palette.panelFor(brightness);

    return KeyboardVisibilityBuilder(
      threshold: 20.0,
      builder: (context, isKeyboardOpen) {
        return ListenableBuilder(
          listenable: widget.keyboardController,
          builder: (context, _) {
            return DecoratedBox(
              decoration: BoxDecoration(
                color: barBg,
                border: Border(
                  top: BorderSide(color: dividerColor),
                ),
              ),
              child: SafeArea(
                top: false,
                bottom: !isKeyboardOpen && shouldApplyBottomSafeArea(context),
                left: false,
                right: false,
                child: customRows != null && customRows.isNotEmpty
                    ? _buildCustomRows(
                        context,
                        customRows,
                        safePadding,
                        dividerColor,
                        isKeyboardOpen,
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_expanded) _buildExpandedRow(context, safePadding, dividerColor),
                          _buildPrimaryRow(
                            context,
                            safePadding,
                            dividerColor,
                            isKeyboardOpen,
                          ),
                        ],
                      ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCustomRows(
    BuildContext context,
    List<TerminalKeyboardRow> customRows,
    EdgeInsets safePadding,
    Color dividerColor,
    bool isKeyboardOpen,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, row) in customRows.indexed)
          SizedBox(
            height: row.height.clamp(34.0, 52.0),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                safePadding.left + 6,
                index == 0 ? 5 : 2,
                safePadding.right + 6,
                index == customRows.length - 1 ? 5 : 2,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _fadeEdges(
                      ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        children: [
                          for (final item in row.items) _buildItem(context, item),
                        ],
                      ),
                    ),
                  ),
                  if (index == 0 && widget.onToggleKeyboard != null) ...[
                    _divider(dividerColor),
                    _Key(
                      icon: isKeyboardOpen
                          ? LucideIcons.keyboard_off
                          : LucideIcons.keyboard,
                      palette: widget.palette,
                      brightness: widget.brightness,
                      hapticFeedback: widget.hapticFeedback,
                      fontSize: widget.keyFontSize,
                      tone: _KeyTone.control,
                      onPressed: widget.onToggleKeyboard!,
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPrimaryRow(
    BuildContext context,
    EdgeInsets safePadding,
    Color dividerColor,
    bool isKeyboardOpen,
  ) {
    return SizedBox(
      height: _primaryRowHeight,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          safePadding.left + 5,
          5,
          safePadding.right + 5,
          5,
        ),
        child: Row(
          children: [
            // Pinned core controls
            _buildAction(context, TerminalKeyboardAction.escape),
            _buildAction(context, TerminalKeyboardAction.control),
            _buildAction(context, TerminalKeyboardAction.alt),
            _buildAction(context, TerminalKeyboardAction.tab),
            _divider(dividerColor),
            // Scrollable arrows + key actions with soft edge fade
            Expanded(
              child: _fadeEdges(
                ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(left: 2, right: 10),
                  children: [
                    _buildArrowCluster(),
                    const SizedBox(width: 4),
                    for (final item in _centerScrollItems) _buildItem(context, item),
                    if (widget.onToggleFullscreen != null)
                      _buildAction(
                        context,
                        TerminalKeyboardAction.fullscreen,
                      ),
                  ],
                ),
              ),
            ),
            // Pinned right actions: expand symbols row + soft keyboard toggle
            _divider(dividerColor),
            _Key(
              icon: _expanded
                  ? LucideIcons.chevron_down
                  : LucideIcons.chevron_up,
              palette: widget.palette,
              brightness: widget.brightness,
              hapticFeedback: widget.hapticFeedback,
              fontSize: widget.keyFontSize,
              tone: _expanded ? _KeyTone.modifier : _KeyTone.control,
              selected: _expanded,
              compact: true,
              tooltip: _expanded ? 'Скрыть символы' : 'Больше клавиш',
              onPressed: () {
                setState(() => _expanded = !_expanded);
                _focusTerminal();
              },
            ),
            if (widget.onToggleKeyboard != null)
              _Key(
                icon: isKeyboardOpen
                    ? LucideIcons.keyboard_off
                    : LucideIcons.keyboard,
                palette: widget.palette,
                brightness: widget.brightness,
                hapticFeedback: widget.hapticFeedback,
                fontSize: widget.keyFontSize,
                tone: isKeyboardOpen ? _KeyTone.modifier : _KeyTone.control,
                selected: isKeyboardOpen,
                compact: true,
                tooltip: isKeyboardOpen
                    ? 'Скрыть клавиатуру'
                    : 'Показать клавиатуру',
                onPressed: widget.onToggleKeyboard!,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpandedRow(
    BuildContext context,
    EdgeInsets safePadding,
    Color dividerColor,
  ) {
    return Container(
      height: _secondaryRowHeight,
      decoration: BoxDecoration(
        color: widget.palette.canvasFor(widget.brightness).withValues(alpha: 0.65),
        border: Border(
          bottom: BorderSide(color: dividerColor.withValues(alpha: 0.65)),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        safePadding.left + 5,
        4,
        safePadding.right + 5,
        4,
      ),
      child: _fadeEdges(
        ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(left: 2, right: 10),
          children: [
            _buildAction(context, TerminalKeyboardAction.controlD),
            _buildAction(context, TerminalKeyboardAction.controlZ),
            _buildAction(context, TerminalKeyboardAction.controlL),
            _divider(dividerColor),
            for (final sym in _symbolQuickKeys)
              _Key(
                label: sym.label,
                palette: widget.palette,
                brightness: widget.brightness,
                hapticFeedback: widget.hapticFeedback,
                fontSize: widget.keyFontSize + 0.5,
                tone: _KeyTone.symbol,
                compact: true,
                onPressed: () => _sendText(sym.text),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildArrowCluster() {
    final p = widget.palette;
    final b = widget.brightness;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: p.canvasFor(b),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.hairlineFor(b)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ClusterArrowKey(
            icon: LucideIcons.chevron_left,
            palette: p,
            brightness: b,
            hapticFeedback: widget.hapticFeedback,
            onPressed: () => _sendKey(TerminalKey.arrowLeft),
          ),
          _ClusterArrowKey(
            icon: LucideIcons.chevron_down,
            palette: p,
            brightness: b,
            hapticFeedback: widget.hapticFeedback,
            onPressed: () => _sendKey(TerminalKey.arrowDown),
          ),
          _ClusterArrowKey(
            icon: LucideIcons.chevron_up,
            palette: p,
            brightness: b,
            hapticFeedback: widget.hapticFeedback,
            onPressed: () => _sendKey(TerminalKey.arrowUp),
          ),
          _ClusterArrowKey(
            icon: LucideIcons.chevron_right,
            palette: p,
            brightness: b,
            hapticFeedback: widget.hapticFeedback,
            onPressed: () => _sendKey(TerminalKey.arrowRight),
          ),
        ],
      ),
    );
  }

  Widget _divider(Color color) {
    return Container(
      width: 1,
      height: 18,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: color,
    );
  }

  Widget _buildItem(BuildContext context, TerminalKeyboardItem item) {
    final action = item.action;
    if (item.kind == TerminalKeyboardItemKind.builtIn && action != null) {
      return _buildAction(context, action);
    }
    return _Key(
      label: item.displayLabel,
      palette: widget.palette,
      brightness: widget.brightness,
      hapticFeedback: widget.hapticFeedback,
      fontSize: widget.keyFontSize,
      tone: _KeyTone.symbol,
      compact: item.displayLabel.length <= 2,
      onPressed: () {
        final text = item.text;
        if (text != null && text.isNotEmpty) {
          widget.terminal.textInput(item.submit ? '$text\r' : text);
        }
        _focusTerminal();
      },
    );
  }

  Widget _buildAction(BuildContext context, TerminalKeyboardAction action) {
    final p = widget.palette;
    final b = widget.brightness;
    final haptic = widget.hapticFeedback;
    final fs = widget.keyFontSize;

    return switch (action) {
      TerminalKeyboardAction.control => _ToggleKey(
        label: 'CTRL',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: (fs - 1.0).clamp(9.5, 13.0),
        selected: widget.keyboardController.ctrl,
        onPressed: () {
          widget.keyboardController.ctrl = !widget.keyboardController.ctrl;
          _focusTerminal();
        },
      ),
      TerminalKeyboardAction.alt => _ToggleKey(
        label: 'ALT',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: (fs - 1.0).clamp(9.5, 13.0),
        selected: widget.keyboardController.alt,
        onPressed: () {
          widget.keyboardController.alt = !widget.keyboardController.alt;
          _focusTerminal();
        },
      ),
      TerminalKeyboardAction.fullscreen =>
        widget.onToggleFullscreen == null
            ? const SizedBox.shrink()
            : _Key(
                icon: widget.fullscreen
                    ? LucideIcons.minimize_2
                    : LucideIcons.maximize_2,
                palette: p,
                brightness: b,
                hapticFeedback: haptic,
                fontSize: fs,
                tone: _KeyTone.control,
                compact: true,
                onPressed: () {
                  widget.onToggleFullscreen?.call();
                  _focusTerminal();
                },
              ),
      TerminalKeyboardAction.arrowUp => _Key(
        icon: LucideIcons.chevron_up,
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: fs,
        repeat: true,
        compact: true,
        onPressed: () => _sendKey(TerminalKey.arrowUp),
      ),
      TerminalKeyboardAction.arrowDown => _Key(
        icon: LucideIcons.chevron_down,
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: fs,
        repeat: true,
        compact: true,
        onPressed: () => _sendKey(TerminalKey.arrowDown),
      ),
      TerminalKeyboardAction.arrowLeft => _Key(
        icon: LucideIcons.chevron_left,
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: fs,
        repeat: true,
        compact: true,
        onPressed: () => _sendKey(TerminalKey.arrowLeft),
      ),
      TerminalKeyboardAction.arrowRight => _Key(
        icon: LucideIcons.chevron_right,
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: fs,
        repeat: true,
        compact: true,
        onPressed: () => _sendKey(TerminalKey.arrowRight),
      ),
      TerminalKeyboardAction.escape => _Key(
        label: 'Esc',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: (fs - 0.5).clamp(10.0, 14.0),
        tone: _KeyTone.control,
        compact: true,
        onPressed: () => _sendKey(TerminalKey.escape),
      ),
      TerminalKeyboardAction.tab => _Key(
        label: 'Tab',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: (fs - 0.5).clamp(10.0, 14.0),
        tone: _KeyTone.control,
        compact: true,
        onPressed: () => _sendKey(TerminalKey.tab),
      ),
      TerminalKeyboardAction.home => _Key(
        label: 'Home',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: (fs - 1.0).clamp(9.5, 13.0),
        tone: _KeyTone.control,
        onPressed: () => _sendKey(TerminalKey.home),
      ),
      TerminalKeyboardAction.end => _Key(
        label: 'End',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: (fs - 1.0).clamp(9.5, 13.0),
        tone: _KeyTone.control,
        onPressed: () => _sendKey(TerminalKey.end),
      ),
      TerminalKeyboardAction.pageUp => _Key(
        label: 'PgUp',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: (fs - 1.0).clamp(9.5, 13.0),
        tone: _KeyTone.control,
        onPressed: () => _sendKey(TerminalKey.pageUp),
      ),
      TerminalKeyboardAction.pageDown => _Key(
        label: 'PgDn',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: (fs - 1.0).clamp(9.5, 13.0),
        tone: _KeyTone.control,
        onPressed: () => _sendKey(TerminalKey.pageDown),
      ),
      TerminalKeyboardAction.controlC => _Key(
        label: '^C',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: fs,
        tone: _KeyTone.danger,
        compact: true,
        tooltip: 'Прервать процесс (Ctrl+C)',
        onPressed: () => _sendCtrlChar(TerminalKey.keyC, '\x03'),
      ),
      TerminalKeyboardAction.controlD => _Key(
        label: '^D',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: fs,
        tone: _KeyTone.control,
        compact: true,
        tooltip: 'EOF / выход (Ctrl+D)',
        onPressed: () => _sendCtrlChar(TerminalKey.keyD, '\x04'),
      ),
      TerminalKeyboardAction.controlZ => _Key(
        label: '^Z',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: fs,
        tone: _KeyTone.control,
        compact: true,
        tooltip: 'Приостановить (Ctrl+Z)',
        onPressed: () => _sendCtrlChar(TerminalKey.keyZ, '\x1a'),
      ),
      TerminalKeyboardAction.controlL => _Key(
        label: '^L',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: fs,
        tone: _KeyTone.control,
        compact: true,
        tooltip: 'Очистить экран (Ctrl+L)',
        onPressed: () => _sendCtrlChar(TerminalKey.keyL, '\x0c'),
      ),
      TerminalKeyboardAction.colon => _Key(
        label: ':',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: fs + 0.5,
        tone: _KeyTone.symbol,
        compact: true,
        onPressed: () => _sendText(':'),
      ),
      TerminalKeyboardAction.slash => _Key(
        label: '/',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: fs + 0.5,
        tone: _KeyTone.symbol,
        compact: true,
        onPressed: () => _sendText('/'),
      ),
      TerminalKeyboardAction.pipe => _Key(
        label: '|',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: fs + 0.5,
        tone: _KeyTone.symbol,
        compact: true,
        onPressed: () => _sendText('|'),
      ),
      TerminalKeyboardAction.dash => _Key(
        label: '-',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: fs + 0.5,
        tone: _KeyTone.symbol,
        compact: true,
        onPressed: () => _sendText('-'),
      ),
      TerminalKeyboardAction.paste => _Key(
        icon: LucideIcons.clipboard_paste,
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: fs,
        tone: _KeyTone.control,
        compact: true,
        tooltip: 'Вставить из буфера',
        onPressed: () async {
          if (widget.onPaste != null) {
            widget.onPaste!();
          } else {
            final data = await Clipboard.getData(Clipboard.kTextPlain);
            final text = data?.text;
            if (text != null && text.isNotEmpty) {
              widget.terminal.paste(text);
            }
          }
          _focusTerminal();
        },
      ),
      TerminalKeyboardAction.functionKeys => _Key(
        label: 'Fn',
        palette: p,
        brightness: b,
        hapticFeedback: haptic,
        fontSize: fs,
        tone: _KeyTone.control,
        compact: true,
        onPressed: () => _showFunctionKeysSheet(context),
      ),
      _ => const SizedBox.shrink(),
    };
  }

  void _sendKey(TerminalKey key, {bool ctrl = false, bool alt = false}) {
    widget.terminal.keyInput(
      key,
      ctrl: ctrl || widget.keyboardController.ctrl,
      alt: alt || widget.keyboardController.alt,
    );
    widget.keyboardController.clearModifiers();
    _focusTerminal();
  }

  void _sendCtrlChar(TerminalKey key, String fallback) {
    final handled = widget.terminal.keyInput(key, ctrl: true);
    if (!handled) {
      widget.terminal.textInput(fallback);
    }
    widget.keyboardController.clearModifiers();
    _focusTerminal();
  }

  void _sendText(String text) {
    widget.terminal.textInput(text);
    _focusTerminal();
  }

  void _focusTerminal() {
    widget.focusNode.requestFocus();
  }

  void _showFunctionKeysSheet(BuildContext context) {
    const fKeys = <({String label, TerminalKey key})>[
      (label: 'F1', key: TerminalKey.f1),
      (label: 'F2', key: TerminalKey.f2),
      (label: 'F3', key: TerminalKey.f3),
      (label: 'F4', key: TerminalKey.f4),
      (label: 'F5', key: TerminalKey.f5),
      (label: 'F6', key: TerminalKey.f6),
      (label: 'F7', key: TerminalKey.f7),
      (label: 'F8', key: TerminalKey.f8),
      (label: 'F9', key: TerminalKey.f9),
      (label: 'F10', key: TerminalKey.f10),
      (label: 'F11', key: TerminalKey.f11),
      (label: 'F12', key: TerminalKey.f12),
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: widget.palette.panelFor(widget.brightness),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final fk in fKeys)
                ActionChip(
                  label: Text(
                    fk.label,
                    style: TextStyle(
                      color: widget.palette.foregroundFor(widget.brightness),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  backgroundColor: widget.palette.panelElevatedFor(
                    widget.brightness,
                  ),
                  side: BorderSide(
                    color: widget.palette.borderFor(widget.brightness),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _sendKey(fk.key);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClusterArrowKey extends StatefulWidget {
  const _ClusterArrowKey({
    required this.icon,
    required this.palette,
    required this.brightness,
    required this.onPressed,
    this.hapticFeedback = true,
  });

  final IconData icon;
  final AppPalette palette;
  final Brightness brightness;
  final VoidCallback onPressed;
  final bool hapticFeedback;

  @override
  State<_ClusterArrowKey> createState() => _ClusterArrowKeyState();
}

class _ClusterArrowKeyState extends State<_ClusterArrowKey> {
  Timer? _repeatDelay;
  Timer? _repeatTick;

  void _startRepeat() {
    _stopRepeat();
    _repeatDelay = Timer(const Duration(milliseconds: 300), () {
      _repeatTick = Timer.periodic(const Duration(milliseconds: 60), (_) {
        widget.onPressed();
      });
    });
  }

  void _stopRepeat() {
    _repeatDelay?.cancel();
    _repeatDelay = null;
    _repeatTick?.cancel();
    _repeatTick = null;
  }

  @override
  void dispose() {
    _stopRepeat();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.palette.foregroundFor(widget.brightness);
    return GestureDetector(
      onLongPressStart: (_) => _startRepeat(),
      onLongPressEnd: (_) => _stopRepeat(),
      onLongPressCancel: _stopRepeat,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () {
          if (widget.hapticFeedback) HapticFeedback.selectionClick();
          widget.onPressed();
        },
        child: SizedBox(
          width: 30,
          height: 30,
          child: Center(child: Icon(widget.icon, size: 16, color: fg)),
        ),
      ),
    );
  }
}

class _Key extends StatefulWidget {
  const _Key({
    this.label,
    this.icon,
    required this.palette,
    required this.brightness,
    required this.onPressed,
    this.repeat = false,
    this.hapticFeedback = true,
    this.fontSize = 12.0,
    this.tone = _KeyTone.neutral,
    this.selected = false,
    this.compact = false,
    this.tooltip,
  });

  final String? label;
  final IconData? icon;
  final AppPalette palette;
  final Brightness brightness;
  final VoidCallback onPressed;
  final bool repeat;
  final bool hapticFeedback;
  final double fontSize;
  final _KeyTone tone;
  final bool selected;
  final bool compact;
  final String? tooltip;

  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> {
  Timer? _repeatDelay;
  Timer? _repeatTick;

  void _startRepeat() {
    if (!widget.repeat) return;
    _stopRepeat();
    _repeatDelay = Timer(const Duration(milliseconds: 320), () {
      _repeatTick = Timer.periodic(const Duration(milliseconds: 60), (_) {
        widget.onPressed();
      });
    });
  }

  void _stopRepeat() {
    _repeatDelay?.cancel();
    _repeatDelay = null;
    _repeatTick?.cancel();
    _repeatTick = null;
  }

  @override
  void dispose() {
    _stopRepeat();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final b = widget.brightness;
    final (Color bg, Color fg, Color border) = switch (widget.tone) {
      _KeyTone.danger => (
        p.danger.withValues(alpha: 0.14),
        p.danger,
        p.danger.withValues(alpha: 0.38),
      ),
      _KeyTone.modifier when widget.selected => (
        p.accent.withValues(alpha: 0.22),
        p.accent,
        p.accent.withValues(alpha: 0.7),
      ),
      _KeyTone.symbol => (
        p.panelElevatedFor(b).withValues(alpha: 0.85),
        p.foregroundFor(b),
        p.borderFor(b).withValues(alpha: 0.65),
      ),
      _KeyTone.control => (
        p.canvasFor(b),
        p.mutedForegroundFor(b),
        p.borderFor(b).withValues(alpha: 0.85),
      ),
      _ => (
        p.panelElevatedFor(b),
        p.foregroundFor(b),
        p.borderFor(b),
      ),
    };

    final button = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: GestureDetector(
        onLongPressStart: widget.repeat ? (_) => _startRepeat() : null,
        onLongPressEnd: widget.repeat ? (_) => _stopRepeat() : null,
        onLongPressCancel: widget.repeat ? _stopRepeat : null,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: border, width: 0.85),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              if (widget.hapticFeedback) {
                HapticFeedback.selectionClick();
              }
              widget.onPressed();
            },
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: widget.compact ? 32 : 40,
                minHeight: 28,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.compact ? 7 : 10,
                ),
                child: Center(
                  child: widget.icon != null
                      ? Icon(widget.icon, size: 16, color: fg)
                      : Text(
                          widget.label ?? '',
                          style: TextStyle(
                            color: fg,
                            fontSize: widget.fontSize,
                            fontFamily: widget.tone == _KeyTone.symbol
                                ? 'monospace'
                                : null,
                            fontWeight: widget.tone == _KeyTone.danger
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip == null || widget.tooltip!.isEmpty) return button;
    return Tooltip(message: widget.tooltip!, child: button);
  }
}

class _ToggleKey extends StatelessWidget {
  const _ToggleKey({
    required this.label,
    required this.palette,
    required this.brightness,
    required this.selected,
    required this.onPressed,
    this.hapticFeedback = true,
    this.fontSize = 11.0,
  });

  final String label;
  final AppPalette palette;
  final Brightness brightness;
  final bool selected;
  final VoidCallback onPressed;
  final bool hapticFeedback;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? palette.accent.withValues(alpha: 0.24)
        : palette.canvasFor(brightness);
    final fg = selected
        ? palette.accent
        : palette.foregroundFor(brightness);
    final border = selected
        ? palette.accent
        : palette.borderFor(brightness);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: border, width: selected ? 1.2 : 0.85),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () {
            if (hapticFeedback) {
              HapticFeedback.selectionClick();
            }
            onPressed();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 38, minHeight: 28),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) ...[
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: palette.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      color: fg,
                      fontSize: fontSize,
                      letterSpacing: 0.3,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

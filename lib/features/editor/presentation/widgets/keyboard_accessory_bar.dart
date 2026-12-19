import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:code_forge/code_forge.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/cursor_position_builder.dart';
import 'package:quantum_ide/features/editor/utils/forge_controller_ext.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

import 'package:quantum_ide/features/editor/presentation/widgets/color_picker_dialog.dart';
import 'package:quantum_ide/core/services/keyboard_sound_service.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/code_find_panel.dart';
import 'package:quantum_ide/core/theme/conduit_palette.dart';
import 'package:quantum_ide/features/terminal/conduit/conduit_appearance_sheet.dart';
import 'package:quantum_ide/shared/widgets/keyboard_visibility_builder.dart';

class KeyboardAccessoryBar extends ConsumerWidget {
  final CodeForgeController controller;
  final UndoRedoController? undoController;

  const KeyboardAccessoryBar({
    super.key,
    required this.controller,
    this.undoController,
  });

  void _copy(WidgetRef ref) async {
    _triggerHaptic(ref);
    final selected = controller.selectedText;
    final text = selected.isNotEmpty
        ? selected
        : controller.lineTextAt(controller.cursorLine);
    if (text.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: text));
    }
  }

  void _paste(WidgetRef ref) async {
    _triggerHaptic(ref);
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.isNotEmpty) {
      controller.replaceSelection(data.text!);
    }
  }

  void _moveCursor(int delta, WidgetRef ref) {
    _triggerHaptic(ref);
    controller.moveCursorBy(delta);
  }

  void _insertText(String text, WidgetRef ref) {
    if (text == 'TAB') {
      final suggestions = controller.suggestionsNotifier.value;
      if (suggestions != null && suggestions.isNotEmpty) {
        controller.acceptSuggestion(
          selectedIndex: controller.currentlySelectedSuggestion ?? 0,
        );
        return;
      }
      final ghost = controller.ghostText;
      if (ghost != null) {
        controller.insertText(ghost.text, ghost.line, ghost.column);
        controller.clearGhostText();
      } else {
        controller.replaceSelection('  ');
      }
    } else {
      controller.replaceSelection(text);
    }
  }

  void _triggerHaptic(WidgetRef ref) {
    KeyboardSoundService.playClick();
  }

  void _showSnippetPicker(BuildContext context, AppPalette? palette) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final brightness = theme.brightness;
    final sheetBg = palette?.panelFor(brightness) ?? colorScheme.surfaceContainer;
    final accent = palette?.accent ?? colorScheme.primary;
    final fg = palette?.foregroundFor(brightness) ?? colorScheme.onSurface;
    final mutedFg =
        palette?.mutedForegroundFor(brightness) ?? colorScheme.onSurfaceVariant;
    final dividerColor =
        palette?.hairlineFor(brightness) ?? theme.dividerColor.withValues(alpha: 0.2);

    final snippets = [
      (
        title: 'HTML5 Boilerplate',
        desc: 'Базовая разметка HTML5 страницы',
        code:
            '<!DOCTYPE html>\n<html lang="en">\n<head>\n  <meta charset="UTF-8">\n  <meta name="viewport" content="width=device-width, initial-scale=1.0">\n  <title>Document</title>\n</head>\n<body>\n  <h1>Hello Quantum</h1>\n</body>\n</html>',
      ),
      (
        title: 'React Component',
        desc: 'Функциональный компонент React',
        code:
            'import React from "react";\n\nexport const Component = () => {\n  return (\n    <div>\n      <h1>Hello World</h1>\n    </div>\n  );\n};',
      ),
      (
        title: 'Flutter StatelessWidget',
        desc: 'Виджет без состояния',
        code:
            'import "package:flutter/material.dart";\n\nclass CustomWidget extends StatelessWidget {\n  const CustomWidget({super.key});\n\n  @override\n  Widget build(BuildContext context) {\n    return const SizedBox.shrink();\n  }\n}',
      ),
      (
        title: 'Python Main Script',
        desc: 'Точка входа Python скрипта',
        code:
            'def main():\n    print("Hello from QuantumIDE")\n\nif __name__ == "__main__":\n    main()',
      ),
      (
        title: 'Async Fetch JSON',
        desc: 'Запрос данных по REST API',
        code:
            'async function fetchData(url) {\n  const response = await fetch(url);\n  const data = await response.json();\n  return data;\n}',
      ),
      (
        title: 'CSS Flex Center',
        desc: 'Выравнивание по центру',
        code: 'display: flex;\njustify-content: center;\nalign-items: center;',
      ),
      (
        title: 'SQL Create Table',
        desc: 'Создание таблицы пользователей',
        code:
            'CREATE TABLE IF NOT EXISTS users (\n  id INTEGER PRIMARY KEY AUTOINCREMENT,\n  name TEXT NOT NULL,\n  email TEXT UNIQUE\n);',
      ),
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  LucideIcons.code_xml,
                  color: accent,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  AppLocalizations.of(context)!.quickSnippets,
                  style: TextStyle(
                    color: fg,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(
                    LucideIcons.x,
                    size: 16,
                    color: mutedFg,
                  ),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: snippets.length,
                separatorBuilder: (_, _) =>
                    Divider(color: dividerColor, height: 1),
                itemBuilder: (context, index) {
                  final s = snippets[index];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    title: Text(
                      s.title,
                      style: TextStyle(
                        color: fg,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      s.desc,
                      style: TextStyle(
                        color: mutedFg,
                        fontSize: 11,
                      ),
                    ),
                    trailing: Icon(
                      LucideIcons.corner_down_left,
                      color: accent,
                      size: 16,
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      controller.replaceSelection(s.code);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showGoToLineDialog(BuildContext context, AppPalette? palette) async {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final brightness = theme.brightness;
    final dialogBg =
        palette?.panelElevatedFor(brightness) ?? colorScheme.surfaceContainerHigh;
    final inputBg = palette?.canvasFor(brightness) ?? colorScheme.surface;
    final accent = palette?.accent ?? colorScheme.primary;
    final fg = palette?.foregroundFor(brightness) ?? colorScheme.onSurface;
    final mutedFg =
        palette?.mutedForegroundFor(brightness) ?? colorScheme.onSurfaceVariant;
    final accentText =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
            ? Colors.white
            : Colors.black;

    final textCtrl = TextEditingController();
    final totalLines = controller.lineCount;
    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: dialogBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Row(
            children: [
              Icon(LucideIcons.navigation, color: accent, size: 16),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context)!.goToLineRange(totalLines),
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: fg,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: TextField(
            controller: textCtrl,
            keyboardType: TextInputType.number,
            autofocus: true,
            style: GoogleFonts.jetBrainsMono(color: fg, fontSize: 14),
            decoration: InputDecoration(
              hintText: AppLocalizations.of(context)!.lineNumberHint,
              hintStyle: TextStyle(color: mutedFg),
              filled: true,
              fillColor: inputBg,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onSubmitted: (val) {
              final target = int.tryParse(val.trim());
              if (target != null && target >= 1 && target <= totalLines) {
                controller.moveCursorTo(target - 1, 0);
                controller.scrollToLine(target - 1);
                Navigator.pop(ctx);
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppLocalizations.of(context)!.cancel, style: TextStyle(color: mutedFg)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: accentText,
              ),
              onPressed: () {
                final target = int.tryParse(textCtrl.text.trim());
                if (target != null && target >= 1 && target <= totalLines) {
                  controller.moveCursorTo(target - 1, 0);
                  controller.scrollToLine(target - 1);
                  Navigator.pop(ctx);
                }
              },
              child: Text(
                AppLocalizations.of(context)!.goToAction,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
    } finally {
      textCtrl.dispose();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final brightness = theme.brightness;
    final palette = settings.syncAppWithTerminalPalette
        ? resolveConduitPalette(settings.terminalTheme)
        : null;

    final barBg = palette?.panelFor(brightness) ??
        (brightness == Brightness.dark
            ? colorScheme.surfaceContainerLow
            : colorScheme.surfaceContainer);
    final elevatedBg =
        palette?.panelElevatedFor(brightness) ?? colorScheme.surfaceContainerHigh;
    final topBorderColor =
        palette?.borderFor(brightness) ?? theme.dividerColor.withValues(alpha: 0.25);
    final hairlineColor =
        palette?.hairlineFor(brightness) ?? theme.dividerColor.withValues(alpha: 0.2);
    final accentColor = palette?.accent ?? colorScheme.primary;
    final tabColor = palette?.accentSecondary ?? palette?.accent ?? colorScheme.secondary;
    final fgColor = palette?.foregroundFor(brightness) ?? colorScheme.onSurface;
    final iconColor =
        palette?.mutedForegroundFor(brightness) ?? colorScheme.onSurfaceVariant;

    final screenWidth = MediaQuery.sizeOf(context).width;

    return KeyboardVisibilityBuilder(
      threshold: 0,
      builder: (context, isKeyboardOpen) {
        // Скрываем только на десктопных ПК (Windows/Linux/macOS) при очень широких экранах мониторов (>= 1200px).
        // На мобильных устройствах (Android/iOS планшеты и смартфоны) панель с Undo/Redo, стрелками навигации
        // и символами всегда доступна.
        if (!isKeyboardOpen && !Platform.isAndroid && !Platform.isIOS && screenWidth >= 1200) {
          return const SizedBox.shrink();
        }

        final symbols = <String>[
          'TAB',
          '{',
          '}',
          '(',
          ')',
          '[',
          ']',
          ';',
          ':',
          '"',
          "'",
          '`',
          '=',
          '<',
          '>',
          '+',
          '-',
          '*',
          '/',
          '\\',
          '=>',
          '!=',
          '==',
          '&&',
          '||',
          '_',
          '\$',
          '?',
          '!',
          '@',
          '#',
          '%',
          '^',
          '&',
          '|',
          '~',
          '.',
        ];

        // На узких экранах фиксированные кнопки слева иначе съедают почти
        // всю ширину, и ленте символов остаётся ~1 кнопка у правого края.
        final btnSize = screenWidth < 430 ? 24.0 : 28.0;

        Widget buildBtn({
          required IconData icon,
          required VoidCallback onPressed,
          required String tooltip,
          Color? color,
        }) {
          return Tooltip(
            message: tooltip,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onPressed,
                borderRadius: BorderRadius.circular(5),
                child: Container(
                  width: btnSize,
                  height: btnSize,
                  alignment: Alignment.center,
                  child: Icon(
                    icon,
                    size: 14,
                    color: color ?? iconColor,
                  ),
                ),
              ),
            ),
          );
        }

        Color getSymbolColor(String sym) {
          if (sym == 'TAB') return tabColor;
          return fgColor;
        }

        final commonButtons = <Widget>[
          buildBtn(
            icon: LucideIcons.undo_2,
            tooltip: l10n.undo,
            onPressed: () {
              _triggerHaptic(ref);
              try {
                undoController?.undo();
              } catch (_) {}
            },
          ),
          buildBtn(
            icon: LucideIcons.redo_2,
            tooltip: l10n.redo,
            onPressed: () {
              _triggerHaptic(ref);
              try {
                undoController?.redo();
              } catch (_) {}
            },
          ),
          buildBtn(
            icon: LucideIcons.chevron_left,
            tooltip: l10n.cursorLeft,
            onPressed: () => _moveCursor(-1, ref),
          ),
          buildBtn(
            icon: LucideIcons.chevron_right,
            tooltip: l10n.cursorRight,
            onPressed: () => _moveCursor(1, ref),
          ),
          buildBtn(
            icon: LucideIcons.copy,
            tooltip: l10n.copy,
            onPressed: () => _copy(ref),
          ),
          buildBtn(
            icon: LucideIcons.clipboard,
            tooltip: l10n.paste,
            onPressed: () => _paste(ref),
          ),
          buildBtn(
            icon: LucideIcons.search,
            tooltip: l10n.findInFileShortcut,
            onPressed: () {
              _triggerHaptic(ref);
              final finder = ref.read(activeFindControllerProvider);
              if (finder != null) {
                finder.isReplaceMode = false;
                finder.isActive = true;
              }
            },
          ),
        ];

        if (!isKeyboardOpen) {
          // On a tablet the status bar already shows the cursor. A second
          // row of undo/copy/arrows just clutters the editor.
          if (MediaQuery.sizeOf(context).width >= 700) {
            return const SizedBox.shrink();
          }
          return Container(
            height: 32,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: barBg,
              border: Border(
                top: BorderSide(
                  color: topBorderColor,
                  width: 0.7,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ...commonButtons,
                    const SizedBox(width: 3),
                    _CursorTrackpadPill(
                      controller: controller,
                      accentColor: accentColor,
                      bgColor: elevatedBg,
                      borderColor: hairlineColor,
                      onTick: () => _triggerHaptic(ref),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CursorPositionBuilder(
                      controller: controller,
                      builder: (context, position) {
                        final line = position.line + 1;
                        final col = position.column + 1;
                        return Tooltip(
                          message: 'Перейти к строке ($line:$col)',
                          child: InkWell(
                            onTap: () => _showGoToLineDialog(context, palette),
                            borderRadius: BorderRadius.circular(7),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: accentColor.withValues(alpha: 0.24),
                                  width: 0.7,
                                ),
                              ),
                              child: Text(
                                screenWidth < 430
                                    ? 'L$line:$col'
                                    : 'L$line:$col · ${settings.fontSize.toInt()}px',
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 10,
                                  color: accentColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 6),
                    buildBtn(
                      icon: LucideIcons.keyboard,
                      tooltip: l10n.edit,
                      onPressed: () {
                        _triggerHaptic(ref);
                        FocusManager.instance.primaryFocus?.requestFocus();
                      },
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        return Container(
          height: 32,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: barBg,
            border: Border(
              top: BorderSide(
                color: topBorderColor,
                width: 0.6,
              ),
            ),
          ),
          child: Row(
            children: [
              ...commonButtons,
              _CursorTrackpadPill(
                controller: controller,
                accentColor: accentColor,
                bgColor: elevatedBg,
                borderColor: hairlineColor,
                onTick: () => _triggerHaptic(ref),
              ),
              buildBtn(
                icon: LucideIcons.palette,
                tooltip: l10n.colorPickerTooltip,
                onPressed: () {
                  _triggerHaptic(ref);
                  ColorPickerDialog.show(
                    context,
                    onColorSelected: (hexCode, flutterCode) {
                      controller.replaceSelection(hexCode);
                    },
                  );
                },
              ),
              buildBtn(
                icon: LucideIcons.code_xml,
                tooltip: l10n.quickSnippets,
                onPressed: () {
                  _triggerHaptic(ref);
                  _showSnippetPicker(context, palette);
                },
              ),
              if (screenWidth >= 430)
                buildBtn(
                  icon: LucideIcons.volume_2,
                  tooltip: l10n.keyboardSoundTooltip,
                  onPressed: () {
                    KeyboardSoundService.showSwitchSelectorDialog(context);
                  },
                ),
              // На узких экранах чип позиции дублирует статус-бар снизу и
              // съедает почти всю ширину ленты символов (виден 1 символ).
              if (screenWidth >= 430)
                CursorPositionBuilder(
                  controller: controller,
                  builder: (context, position) {
                    final line = position.line + 1;
                    final col = position.column + 1;
                    return InkWell(
                      onTap: () => _showGoToLineDialog(context, palette),
                      borderRadius: BorderRadius.circular(4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: elevatedBg,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: accentColor.withValues(alpha: 0.35)),
                        ),
                        child: Text(
                          '$line:$col',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 10,
                            color: accentColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              Container(
                width: 1,
                height: 14,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                color: hairlineColor,
              ),
              Expanded(
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: symbols.length,
                  itemBuilder: (context, index) {
                    final symbol = symbols[index];
                    final isTab = symbol == 'TAB';
                    final symColor = getSymbolColor(symbol);
                    Widget buildKeyButton({required bool highlightTab}) {
                      final activeTabBg = accentColor.withValues(alpha: 0.22);
                      final activeTabFg = accentColor;
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 1,
                          vertical: 2,
                        ),
                        child: TextButton(
                          onPressed: () {
                            _triggerHaptic(ref);
                            _insertText(symbol, ref);
                          },
                          style: TextButton.styleFrom(
                            minimumSize: Size(isTab ? 34 : 24, 26),
                            padding: EdgeInsets.zero,
                            backgroundColor: highlightTab ? activeTabBg : elevatedBg,
                            foregroundColor: highlightTab ? activeTabFg : symColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                              side: BorderSide(
                                color: highlightTab
                                    ? accentColor.withValues(alpha: 0.75)
                                    : (isTab
                                          ? tabColor.withValues(alpha: 0.4)
                                          : hairlineColor),
                                width: highlightTab ? 1.0 : 0.6,
                              ),
                            ),
                          ),
                          child: Text(
                            symbol,
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: isTab ? 9.5 : 12.0,
                              fontWeight: FontWeight.w600,
                              color: highlightTab ? activeTabFg : symColor,
                            ),
                          ),
                        ),
                      );
                    }

                    if (isTab) {
                      return ValueListenableBuilder<List<dynamic>?>(
                        valueListenable: controller.suggestionsNotifier,
                        builder: (context, sugg, _) => buildKeyButton(
                          highlightTab: sugg != null && sugg.isNotEmpty,
                        ),
                      );
                    }
                    return buildKeyButton(highlightTab: false);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CursorTrackpadPill extends StatefulWidget {
  const _CursorTrackpadPill({
    required this.controller,
    required this.accentColor,
    required this.bgColor,
    required this.borderColor,
    required this.onTick,
  });

  final CodeForgeController controller;
  final Color accentColor;
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onTick;

  @override
  State<_CursorTrackpadPill> createState() => _CursorTrackpadPillState();
}

class _CursorTrackpadPillState extends State<_CursorTrackpadPill> {
  double _dx = 0;
  double _dy = 0;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Трекпад курсора — потяните влево/вправо/вверх/вниз',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) {
          setState(() => _dragging = true);
          _dx = 0;
          _dy = 0;
        },
        onPanUpdate: (details) {
          _dx += details.delta.dx;
          _dy += details.delta.dy;
          const stepX = 10.0;
          const stepY = 18.0;
          if (_dx.abs() >= stepX) {
            final steps = (_dx / stepX).truncate();
            _dx -= steps * stepX;
            widget.controller.moveCursorBy(steps);
            widget.onTick();
          }
          if (_dy.abs() >= stepY) {
            final lineSteps = (_dy / stepY).truncate();
            _dy -= lineSteps * stepY;
            final pos = widget.controller.cursorPosition;
            widget.controller.moveCursorTo(pos.line + lineSteps, pos.column);
            widget.onTick();
          }
        },
        onPanEnd: (_) => setState(() => _dragging = false),
        onPanCancel: () => setState(() => _dragging = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 44,
          height: 24,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _dragging
                ? widget.accentColor.withValues(alpha: 0.22)
                : widget.bgColor,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: _dragging ? widget.accentColor : widget.borderColor,
              width: _dragging ? 1.1 : 0.7,
            ),
          ),
          child: Text(
            '←•→',
            style: GoogleFonts.jetBrainsMono(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: _dragging
                  ? widget.accentColor
                  : widget.accentColor.withValues(alpha: 0.75),
            ),
          ),
        ),
      ),
    );
  }
}

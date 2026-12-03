import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:quantum_ide/core/services/quantum_plugin_service.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/ui_customizer_modal.dart';
import 'package:quantum_ide/features/terminal/engine/quantum_terminal_action_bar.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

class VirtualKey {
  final String label;
  final String? value;
  final IconData? icon;
  final bool isToggle;
  final bool isCommand;
  final String? tooltip;

  const VirtualKey({
    required this.label,
    this.value,
    this.icon,
    this.isToggle = false,
    this.isCommand = false,
    this.tooltip,
  });
}

class VirtualKeysView extends ConsumerStatefulWidget {
  final Function(String) onKeyTap;
  final Set<String> activeKeys;
  final bool isCompact;

  const VirtualKeysView({
    super.key,
    required this.onKeyTap,
    this.activeKeys = const {},
    this.isCompact = false,
  });

  @override
  ConsumerState<VirtualKeysView> createState() => _VirtualKeysViewState();
}

class _VirtualKeysViewState extends ConsumerState<VirtualKeysView> {
  List<VirtualKey> _getCompactKeys(bool isRu) => [
    const VirtualKey(label: 'ESC', value: '\x1b', tooltip: 'Escape'),
    VirtualKey(label: 'TAB', value: '\t', tooltip: AppLocalizations.of(context)!.uiTabAutocomplete12f43),
    VirtualKey(label: 'CTRL', value: 'ctrl', isToggle: true, tooltip: AppLocalizations.of(context)!.uiToggleCtrl33dbb),
    VirtualKey(label: 'ALT', value: 'ALT', isToggle: true, tooltip: AppLocalizations.of(context)!.uiToggleAltc76a1),
    VirtualKey(label: 'ENTER', value: '\r', icon: LucideIcons.corner_down_left, tooltip: AppLocalizations.of(context)!.uiEnterConfirm5ac42),
    VirtualKey(label: 'C-C', value: 'ctrl+c', tooltip: AppLocalizations.of(context)!.uiInterruptProcessCtrlC56fb7),
    VirtualKey(label: 'HUB', value: 'terminal_hub', icon: LucideIcons.sparkles, tooltip: AppLocalizations.of(context)!.uiToolsAiHubb6905),
    VirtualKey(label: 'PATH', value: 'insert_path', icon: LucideIcons.folder, tooltip: AppLocalizations.of(context)!.uiInsertFilePathf0308),
    VirtualKey(label: 'PASTE', value: 'paste', icon: LucideIcons.clipboard_paste, tooltip: AppLocalizations.of(context)!.uiPasteFromClipboard2b29e),
    VirtualKey(label: '←', value: '\x1b[D', icon: LucideIcons.arrow_left, tooltip: AppLocalizations.of(context)!.uiLeft89404),
    VirtualKey(label: '↑', value: '\x1b[A', icon: LucideIcons.arrow_up, tooltip: AppLocalizations.of(context)!.uiUpa7dd0),
    VirtualKey(label: '↓', value: '\x1b[B', icon: LucideIcons.arrow_down, tooltip: AppLocalizations.of(context)!.uiDowna7bb5),
    VirtualKey(label: '→', value: '\x1b[C', icon: LucideIcons.arrow_right, tooltip: AppLocalizations.of(context)!.uiRightb91a5),
  ];

  List<VirtualKey> _getRow1Keys(bool isRu) => [
    const VirtualKey(label: 'ESC', value: '\x1b', tooltip: 'Escape'),
    VirtualKey(label: 'TAB', value: '\t', tooltip: AppLocalizations.of(context)!.uiTabAutocomplete12f43),
    VirtualKey(label: 'CTRL', value: 'ctrl', isToggle: true, tooltip: AppLocalizations.of(context)!.uiToggleCtrl33dbb),
    VirtualKey(label: 'ALT', value: 'ALT', isToggle: true, tooltip: AppLocalizations.of(context)!.uiToggleAltc76a1),
    VirtualKey(label: 'SHIFT', value: 'SHIFT', isToggle: true, tooltip: AppLocalizations.of(context)!.uiToggleShift32db6),
    VirtualKey(label: 'ENTER', value: '\r', icon: LucideIcons.corner_down_left, tooltip: AppLocalizations.of(context)!.uiEnterConfirm5ac42),
    VirtualKey(label: 'HUB', value: 'terminal_hub', icon: LucideIcons.sparkles, tooltip: AppLocalizations.of(context)!.uiToolsAiHubb6905),
    VirtualKey(label: 'PATH', value: 'insert_path', icon: LucideIcons.folder, tooltip: AppLocalizations.of(context)!.uiInsertFilePathf0308),
    VirtualKey(label: 'PASTE', value: 'paste', icon: LucideIcons.clipboard_paste, tooltip: AppLocalizations.of(context)!.uiPasteFromClipboard2b29e),
    VirtualKey(label: 'C-C', value: 'ctrl+c', tooltip: AppLocalizations.of(context)!.uiInterruptProcessCtrlC56fb7),
  ];

  static const List<VirtualKey> _row2Keys = [
    VirtualKey(label: '~', value: '~'),
    VirtualKey(label: '/', value: '/'),
    VirtualKey(label: '-', value: '-'),
    VirtualKey(label: '_', value: '_'),
    VirtualKey(label: '|', value: '|'),
    VirtualKey(label: '\\', value: '\\'),
    VirtualKey(label: '"', value: '"'),
    VirtualKey(label: '\'', value: '\''),
    VirtualKey(label: ':', value: ':'),
    VirtualKey(label: ';', value: ';'),
    VirtualKey(label: '=', value: '='),
    VirtualKey(label: '.', value: '.'),
  ];

  static String _keyToId(String label) {
    switch (label) {
      case 'ESC': return 'esc';
      case 'TAB': return 'tab';
      case 'CTRL': return 'ctrl';
      case 'ALT': return 'alt';
      case 'SHIFT': return 'shift';
      case 'ENTER': return 'enter';
      case 'PASTE': return 'paste';
      case 'C-C': return 'cc';
      case 'DEL': return 'del';
      case 'END': return 'end';
      case '↑': return 'arr_u';
      case '↓': return 'arr_d';
      case '←': return 'arr_l';
      case '→': return 'arr_r';
      case '~': return 'sym_tilde';
      case '/': return 'sym_slash';
      case '-': return 'sym_dash';
      case '_': return 'sym_underscore';
      case '|': return 'sym_pipe';
      case '\\': return 'sym_backslash';
      case '"': return 'sym_quote';
      case '\'': return 'sym_singlequote';
      case ':': return 'sym_colon';
      case ';': return 'sym_semicolon';
      case '=': return 'sym_equal';
      case '.': return 'sym_dot';
      default: return label;
    }
  }

  void _showMoreCommandsSheet(BuildContext context, bool isRu) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF11131A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.58,
          minChildSize: 0.35,
          maxChildSize: 0.88,
          expand: false,
          builder: (_, scrollController) {
            return _MoreTerminalCommandsSheet(
              isRu: isRu,
              scrollController: scrollController,
              onKeyTap: (val) {
                Navigator.of(ctx).pop();
                widget.onKeyTap(val);
              },
            );
          },
        );
      },
    );
  }

  Widget _buildKeyRow(
    List<VirtualKey> rowKeys, {
    Widget? trailingFixed,
    double height = 29,
    double fontSize = 10.5,
  }) {
    return SizedBox(
      height: height,
      child: Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final minTotalWidth = rowKeys.length * 52.0;
                final shouldExpandEvenly =
                    constraints.maxWidth >= minTotalWidth && rowKeys.length <= 6;

                if (shouldExpandEvenly) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        for (int i = 0; i < rowKeys.length; i++) ...[
                          if (i > 0) const SizedBox(width: 4),
                          Expanded(
                            child: _VirtualKeyButton(
                              keyData: rowKeys[i],
                              height: (height - 5).clamp(20.0, 42.0),
                              fontSize: fontSize,
                              isActive: widget.activeKeys.contains(rowKeys[i].label) ||
                                  (rowKeys[i].value != null && widget.activeKeys.contains(rowKeys[i].value)),
                              onTap: () => widget.onKeyTap(rowKeys[i].value ?? rowKeys[i].label),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  physics: const BouncingScrollPhysics(),
                  itemCount: rowKeys.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 4),
                  itemBuilder: (context, index) {
                    final key = rowKeys[index];
                    final isActive = widget.activeKeys.contains(key.label) ||
                        (key.value != null && widget.activeKeys.contains(key.value));
                    return _VirtualKeyButton(
                      keyData: key,
                      height: (height - 5).clamp(20.0, 42.0),
                      fontSize: fontSize,
                      isActive: isActive,
                      onTap: () => widget.onKeyTap(key.value ?? key.label),
                    );
                  },
                );
              },
            ),
          ),
          if (trailingFixed != null) ...[
            Container(
              width: 1,
              height: 20,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              color: Colors.white.withValues(alpha: 0.1),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 5, left: 2),
              child: trailingFixed,
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRu = Localizations.localeOf(context).languageCode == 'ru';
    final l10n = AppLocalizations.of(context);
    final kbLabel = l10n?.keypadKb ?? 'KB';
    final isKeybActive = widget.activeKeys.contains('KEYB') ||
        widget.activeKeys.contains('toggle_keyboard') ||
        widget.activeKeys.contains('Клава') ||
        widget.activeKeys.contains('KB') ||
        widget.activeKeys.contains(kbLabel);

    final pluginState = ref.watch(quantumPluginServiceProvider);
    final termLayout = pluginState.terminalLayout;
    if (termLayout != null && !termLayout.showVirtualKeys) {
      return const SizedBox.shrink();
    }

    final double effectiveHeight = termLayout?.keyHeight ?? 29.0;
    final double effectiveFontSize = termLayout?.keyFontSize ?? 10.5;
    final barConfig = ref.watch(quantumTerminalBarProvider);
    final isCompactMode = widget.isCompact || barConfig.isCompact || (termLayout?.isCompact ?? false);
    final showMore = (termLayout?.showActionBar ?? true) && barConfig.showMoreButton;

    final keybButton = _VirtualKeyButton(
      fixedWidth: 50,
      height: (effectiveHeight - 5).clamp(20.0, 42.0),
      fontSize: effectiveFontSize,
      keyData: VirtualKey(
        label: kbLabel,
        value: 'toggle_keyboard',
        icon: LucideIcons.keyboard,
        tooltip: AppLocalizations.of(context)!.uiKeyboardHoldToConfigureButtons8f18c,
      ),
      isActive: isKeybActive,
      isHighlightedAction: true,
      onTap: () => widget.onKeyTap('toggle_keyboard'),
      onLongPress: () => UiCustomizerModal.show(context, isRu: isRu),
    );

    bool isKeyEnabled(String id) {
      if (termLayout != null && termLayout.keys.isNotEmpty) {
        final match = termLayout.keys.where((k) => k.id == id);
        if (match.isNotEmpty) return match.first.isEnabled;
      }
      final match = barConfig.keys.where((k) => k.id == id);
      if (match.isEmpty) return true;
      return match.first.isEnabled;
    }

    final customKeys = <VirtualKey>[];
    if (termLayout != null && termLayout.keys.isNotEmpty) {
      for (final k in termLayout.keys.where((k) => k.isEnabled && k.id.startsWith('custom_'))) {
        customKeys.add(VirtualKey(
          label: k.label,
          value: k.value,
          icon: k.icon,
          isCommand: true,
          tooltip: k.tooltip,
        ));
      }
    } else {
      for (final k in barConfig.keys.where((k) => k.isEnabled && (k.isCommand || k.isPlugin || k.id.startsWith('custom_')))) {
        customKeys.add(VirtualKey(
          label: k.label,
          value: k.value,
          icon: k.icon,
          isCommand: k.isCommand,
          tooltip: k.tooltip,
        ));
      }
    }

    final moreButton = _VirtualKeyButton(
      fixedWidth: 50,
      height: (effectiveHeight - 5).clamp(20.0, 42.0),
      fontSize: effectiveFontSize,
      keyData: VirtualKey(
        label: l10n?.keypadMore ?? 'More',
        value: 'more_commands',
        icon: LucideIcons.layout_grid,
        tooltip: AppLocalizations.of(context)!.uiAllCommandsShortcutsSymbolsb9ee8,
      ),
      isActive: false,
      isHighlightedAction: false,
      onTap: () => _showMoreCommandsSheet(context, isRu),
    );

    if (isCompactMode) {
      final compactKeys = _getCompactKeys(isRu).where((k) {
        final id = _keyToId(k.label);
        return isKeyEnabled(id);
      }).toList();

      final trailingCompact = <Widget>[
        keybButton,
        if (showMore) ...[
          const SizedBox(width: 3),
          moreButton,
        ],
      ];

      return SafeArea(
        top: false,
        bottom: false,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFF0D0F14).withValues(alpha: 0.98),
            border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 0.6)),
          ),
          child: _buildKeyRow(
            [...compactKeys, ...customKeys],
            height: effectiveHeight,
            fontSize: effectiveFontSize,
            trailingFixed: Row(
              mainAxisSize: MainAxisSize.min,
              children: trailingCompact,
            ),
          ),
        ),
      );
    }

    // Trailing Row 1 (DEL, ↑, END, Keyboard)
    final trailingRow1List = <Widget>[];
    if (isKeyEnabled('del')) {
      trailingRow1List.add(_VirtualKeyButton(
        fixedWidth: 34,
        height: (effectiveHeight - 5).clamp(20.0, 42.0),
        fontSize: effectiveFontSize,
        keyData: VirtualKey(
          label: 'DEL',
          value: '\x7f',
          icon: LucideIcons.delete,
          tooltip: AppLocalizations.of(context)!.uiDeleteCharacterBackspaceDelete705cc,
        ),
        isActive: false,
        onTap: () => widget.onKeyTap('\x7f'),
      ));
    }
    if (isKeyEnabled('arr_u')) {
      if (trailingRow1List.isNotEmpty) trailingRow1List.add(const SizedBox(width: 3));
      trailingRow1List.add(_VirtualKeyButton(
        fixedWidth: 34,
        height: (effectiveHeight - 5).clamp(20.0, 42.0),
        fontSize: effectiveFontSize,
        keyData: VirtualKey(
          label: '↑',
          value: '\x1b[A',
          icon: LucideIcons.arrow_up,
          tooltip: AppLocalizations.of(context)!.uiUpCommandHistoryeb8c9,
        ),
        isActive: false,
        onTap: () => widget.onKeyTap('\x1b[A'),
      ));
    }
    if (isKeyEnabled('end')) {
      if (trailingRow1List.isNotEmpty) trailingRow1List.add(const SizedBox(width: 3));
      trailingRow1List.add(_VirtualKeyButton(
        fixedWidth: 34,
        height: (effectiveHeight - 5).clamp(20.0, 42.0),
        fontSize: effectiveFontSize,
        keyData: VirtualKey(
          label: 'END',
          value: '\x1b[F',
          tooltip: AppLocalizations.of(context)!.uiEndOfLineEnd71bb5,
        ),
        isActive: false,
        onTap: () => widget.onKeyTap('\x1b[F'),
      ));
    }
    if (trailingRow1List.isNotEmpty) trailingRow1List.add(const SizedBox(width: 4));
    trailingRow1List.add(keybButton);

    final trailingRow1 = Row(
      mainAxisSize: MainAxisSize.min,
      children: trailingRow1List,
    );

    // Trailing Row 2 (←, ↓, →, More)
    final trailingRow2List = <Widget>[];
    if (isKeyEnabled('arr_l')) {
      trailingRow2List.add(_VirtualKeyButton(
        fixedWidth: 34,
        height: (effectiveHeight - 5).clamp(20.0, 42.0),
        fontSize: effectiveFontSize,
        keyData: VirtualKey(
          label: '←',
          value: '\x1b[D',
          icon: LucideIcons.arrow_left,
          tooltip: AppLocalizations.of(context)!.uiLeft89404,
        ),
        isActive: false,
        onTap: () => widget.onKeyTap('\x1b[D'),
      ));
    }
    if (isKeyEnabled('arr_d')) {
      if (trailingRow2List.isNotEmpty) trailingRow2List.add(const SizedBox(width: 3));
      trailingRow2List.add(_VirtualKeyButton(
        fixedWidth: 34,
        height: (effectiveHeight - 5).clamp(20.0, 42.0),
        fontSize: effectiveFontSize,
        keyData: VirtualKey(
          label: '↓',
          value: '\x1b[B',
          icon: LucideIcons.arrow_down,
          tooltip: AppLocalizations.of(context)!.uiDowna7bb5,
        ),
        isActive: false,
        onTap: () => widget.onKeyTap('\x1b[B'),
      ));
    }
    if (isKeyEnabled('arr_r')) {
      if (trailingRow2List.isNotEmpty) trailingRow2List.add(const SizedBox(width: 3));
      trailingRow2List.add(_VirtualKeyButton(
        fixedWidth: 34,
        height: (effectiveHeight - 5).clamp(20.0, 42.0),
        fontSize: effectiveFontSize,
        keyData: VirtualKey(
          label: '→',
          value: '\x1b[C',
          icon: LucideIcons.arrow_right,
          tooltip: AppLocalizations.of(context)!.uiRightb91a5,
        ),
        isActive: false,
        onTap: () => widget.onKeyTap('\x1b[C'),
      ));
    }
    if (showMore) {
      if (trailingRow2List.isNotEmpty) trailingRow2List.add(const SizedBox(width: 4));
      trailingRow2List.add(moreButton);
    }

    final Widget? trailingRow2 = trailingRow2List.isEmpty
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: trailingRow2List,
          );

    final filteredRow1 = _getRow1Keys(isRu).where((k) => isKeyEnabled(_keyToId(k.label))).toList();
    final filteredRow2 = _row2Keys.where((k) => isKeyEnabled(_keyToId(k.label))).toList();

    return SafeArea(
      top: false,
      bottom: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFF0D0F14).withValues(alpha: 0.98),
          border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 0.6)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildKeyRow(
              [...filteredRow1, ...customKeys],
              height: effectiveHeight,
              fontSize: effectiveFontSize,
              trailingFixed: trailingRow1,
            ),
            const SizedBox(height: 3),
            _buildKeyRow(
              filteredRow2,
              height: effectiveHeight,
              fontSize: effectiveFontSize,
              trailingFixed: trailingRow2,
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreTerminalCommandsSheet extends StatelessWidget {
  final bool isRu;
  final ScrollController scrollController;
  final Function(String) onKeyTap;

  const _MoreTerminalCommandsSheet({
    required this.isRu,
    required this.scrollController,
    required this.onKeyTap,
  });

  List<VirtualKey> _getControlKeys(BuildContext context) => [
    VirtualKey(label: AppLocalizations.of(context)!.uiKeyboard62384, value: 'toggle_keyboard', icon: LucideIcons.keyboard, tooltip: AppLocalizations.of(context)!.uiToggleKeyboard18f57),
    VirtualKey(label: AppLocalizations.of(context)!.uiSelectAll10b05, value: 'select_all', icon: LucideIcons.check_check),
    VirtualKey(label: AppLocalizations.of(context)!.uiCopyAll506de, value: 'copy_all_output', icon: LucideIcons.clipboard_copy),
    VirtualKey(label: AppLocalizations.of(context)!.uiTextSelectione6353, value: 'selection_mode', icon: LucideIcons.file_text),
    VirtualKey(label: AppLocalizations.of(context)!.uiClearCL03c75, value: 'ctrl+l', icon: LucideIcons.eraser),
    const VirtualKey(label: 'C-D (EOF)', value: 'ctrl+d'),
    VirtualKey(label: AppLocalizations.of(context)!.uiCZSuspendd0ad6, value: 'ctrl+z'),
    const VirtualKey(label: 'HOME', value: '\x1b[H'),
    const VirtualKey(label: 'END', value: '\x1b[F'),
    const VirtualKey(label: 'PGUP', value: '\x1b[5~'),
    const VirtualKey(label: 'PGDN', value: '\x1b[6~'),
    VirtualKey(label: AppLocalizations.of(context)!.uiCALineStartc4d32, value: '\x01'),
    VirtualKey(label: AppLocalizations.of(context)!.uiCELineEnd324f3, value: '\x05'),
    VirtualKey(label: AppLocalizations.of(context)!.uiCUEraseLine3c811, value: '\x15'),
    VirtualKey(label: AppLocalizations.of(context)!.uiCWEraseWord685aa, value: '\x17'),
  ];

  List<Map<String, String>> _getQuickSnippets(BuildContext context) => [
    {'label': 'flutter pub get', 'cmd': 'flutter pub get\n', 'badge': 'Flutter'},
    {'label': 'flutter run', 'cmd': 'flutter run\n', 'badge': 'Flutter'},
    {'label': 'flutter build apk', 'cmd': 'flutter build apk --release --target-platform android-arm64 --android-skip-build-dependency-validation\n', 'badge': 'Build'},
    {'label': 'flutter build apk (split)', 'cmd': 'flutter build apk --release --split-per-abi\n', 'badge': 'Build'},
    {'label': 'flutter build appbundle', 'cmd': 'flutter build appbundle --release --android-skip-build-dependency-validation\n', 'badge': 'Build'},
    {'label': 'flutter analyze', 'cmd': 'flutter analyze\n', 'badge': 'Check'},
    {'label': 'flutter clean', 'cmd': 'flutter clean\n', 'badge': 'Clean'},
    {'label': 'git status', 'cmd': 'git status\n', 'badge': 'Git'},
    {'label': AppLocalizations.of(context)!.uiGitLogGraph84767, 'cmd': 'git log --oneline --graph --decorate -n 20\n', 'badge': 'Git'},
    {'label': 'git pull', 'cmd': 'git pull\n', 'badge': 'Git'},
    {'label': 'git push', 'cmd': 'git push\n', 'badge': 'Git'},
    {'label': 'ls -la', 'cmd': 'ls -la\n', 'badge': 'Shell'},
    {'label': 'lazygit', 'cmd': 'lazygit\n', 'badge': 'Git TUI'},
    {'label': 'micro', 'cmd': 'micro\n', 'badge': 'Touch Edit'},
    {'label': 'htop', 'cmd': 'htop\n', 'badge': 'Monitor'},
    {'label': 'df -h & free -m', 'cmd': 'df -h && free -m\n', 'badge': 'Sys'},
    {'label': './gradlew assembleDebug', 'cmd': 'bash ./gradlew assembleDebug\n', 'badge': 'Gradle'},
  ];

  static const List<String> _extraSymbols = [
    '~', '\$', '&', '*', ';', ':', '"', "'", '`',
    '(', ')', '{', '}', '[', ']', '<', '>', '\\',
    '=', '+', '?', '!', '@', '#', '%', '^', ',',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF11131A),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
            child: Row(
              children: [
                const Icon(LucideIcons.terminal, size: 16, color: Colors.cyanAccent),
                const SizedBox(width: 8),
                Text(
                  AppLocalizations.of(context)!.uiAdditionalKeysCommands1a7e8,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(LucideIcons.x, size: 16, color: Colors.white54),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white10),
          Expanded(
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.all(14),
              children: [
                // Настройка кнопок и плагинов
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Material(
                    color: Colors.cyanAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        Navigator.of(context).pop();
                        TerminalBarCustomizerSheet.show(context, isRu: isRu);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            const Icon(LucideIcons.sliders_horizontal, size: 16, color: Colors.cyanAccent),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppLocalizations.of(context)!.uiConfigureTerminalKeysPluginsd5e7d,
                                    style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.bold, color: Colors.cyanAccent),
                                  ),
                                  Text(
                                    AppLocalizations.of(context)!.uiToggleMoreButtonAddCustomCommandsd8427,
                                    style: GoogleFonts.inter(fontSize: 10.5, color: Colors.white60),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(LucideIcons.chevron_right, size: 16, color: Colors.cyanAccent),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                _buildSectionHeader(AppLocalizations.of(context)!.uiNavigationSelectioned302, LucideIcons.sliders_horizontal),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _getControlKeys(context).map((k) {
                    return _VirtualKeyButton(
                      keyData: k,
                      isActive: false,
                      onTap: () => onKeyTap(k.value ?? k.label),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                _buildSectionHeader(AppLocalizations.of(context)!.uiQuickCommandsf08e6, LucideIcons.zap),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _getQuickSnippets(context).map((item) {
                    return InkWell(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        onKeyTap('cmd:${item['cmd']!}');
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1E29),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.22)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: Colors.cyanAccent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                item['badge']!,
                                style: GoogleFonts.inter(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.cyanAccent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              item['label']!,
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.9),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                _buildSectionHeader(AppLocalizations.of(context)!.uiSpecialSymbolsff833, LucideIcons.code),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _extraSymbols.map((sym) {
                    return _VirtualKeyButton(
                      keyData: VirtualKey(label: sym, value: sym),
                      isActive: false,
                      onTap: () => onKeyTap(sym),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 12, color: Colors.white54),
        const SizedBox(width: 6),
        Text(
          title,
          style: GoogleFonts.inter(
            color: Colors.white54,
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

class _VirtualKeyButton extends StatelessWidget {
  final VirtualKey keyData;
  final bool isActive;
  final bool isHighlightedAction;
  final double? fixedWidth;
  final double height;
  final double fontSize;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _VirtualKeyButton({
    required this.keyData,
    required this.isActive,
    this.isHighlightedAction = false,
    this.fixedWidth,
    this.height = 24,
    this.fontSize = 10,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    Color buttonColor = const Color(0xFF141720);
    Color borderColor = Colors.white.withValues(alpha: 0.08);
    Color themeColor = const Color(0xFFCBD5E1);

    if (isActive) {
      buttonColor = const Color(0xFF8B5CF6).withValues(alpha: 0.22);
      borderColor = const Color(0xFF8B5CF6).withValues(alpha: 0.55);
      themeColor = const Color(0xFFA78BFA);
    } else if (isHighlightedAction) {
      buttonColor = const Color(0xFF1E2433);
      borderColor = Colors.white.withValues(alpha: 0.14);
      themeColor = Colors.white;
    }

    final isArrow = keyData.label == '↑' ||
        keyData.label == '↓' ||
        keyData.label == '←' ||
        keyData.label == '→';

    final Widget btn = Material(
      color: buttonColor,
      borderRadius: BorderRadius.circular(5),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        onLongPress: onLongPress != null
            ? () {
                HapticFeedback.mediumImpact();
                onLongPress!();
              }
            : null,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          height: height,
          width: fixedWidth,
          constraints: fixedWidth == null
              ? const BoxConstraints(minWidth: 38)
              : null,
          padding: EdgeInsets.symmetric(
            horizontal: fixedWidth != null ? 2 : 7,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: borderColor, width: 0.6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (keyData.icon != null) ...[
                Icon(
                  keyData.icon,
                  size: (fontSize + 2.5).clamp(12.0, 18.0),
                  color: themeColor,
                ),
                if (keyData.label.isNotEmpty &&
                    !isArrow &&
                    (fixedWidth == null || fixedWidth! >= 46))
                  const SizedBox(width: 3.5),
              ],
              if (keyData.icon == null ||
                  (keyData.label.isNotEmpty &&
                      !isArrow &&
                      (fixedWidth == null || fixedWidth! >= 46)))
                Flexible(
                  child: Text(
                    keyData.label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: GoogleFonts.jetBrainsMono(
                      color: themeColor,
                      fontSize: isArrow ? (fontSize + 1.5) : fontSize,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (keyData.tooltip != null && keyData.tooltip!.isNotEmpty) {
      return Tooltip(
        message: keyData.tooltip!,
        waitDuration: const Duration(milliseconds: 400),
        child: btn,
      );
    }
    return btn;
  }
}

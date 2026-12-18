import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/core/services/quantum_plugin_service.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/core/theme/bundled_fonts.dart';
import 'package:quantum_ide/core/theme/conduit_palette.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/features/terminal/conduit/conduit_appearance_sheet.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';

/// Modal bottom sheet for live visual customization of QuantumIDE:
/// Conduit terminal virtual keys, bottom panel tabs, Activity Bar sidebar,
/// and direct Roxum AI layout editing.
class UiCustomizerModal extends ConsumerStatefulWidget {
  final bool isRu;
  const UiCustomizerModal({super.key, required this.isRu});

  static Future<void> show(BuildContext context, {required bool isRu}) {
    HapticFeedback.lightImpact();
    return showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => UiCustomizerModal(isRu: isRu),
    );
  }

  @override
  ConsumerState<UiCustomizerModal> createState() => _UiCustomizerModalState();
}

class _UiCustomizerModalState extends ConsumerState<UiCustomizerModal>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  Brightness get _brightness => Theme.of(context).brightness;

  AppPalette? get _activePalette {
    final s = ref.read(settingsProvider);
    return s.syncAppWithTerminalPalette
        ? resolveConduitPalette(s.terminalTheme)
        : null;
  }

  Color get _accent =>
      _activePalette?.accent ?? Theme.of(context).colorScheme.primary;
  Color get _onAccent =>
      _accent.computeLuminance() > 0.5 ? Colors.black : Colors.white;
  Color get _secondaryAccent => Theme.of(context).colorScheme.secondary;
  Color get _panelBg =>
      _activePalette?.panelFor(_brightness) ??
      Theme.of(context).colorScheme.surface;
  Color get _canvasBg =>
      _activePalette?.canvasFor(_brightness) ??
      Theme.of(context).colorScheme.surfaceContainerLowest;
  Color get _cardBg =>
      _activePalette?.panelElevatedFor(_brightness) ??
      Theme.of(context).colorScheme.surfaceContainerHigh;
  Color get _border =>
      _activePalette?.borderFor(_brightness) ??
      Theme.of(context).colorScheme.outlineVariant;
  Color get _fg =>
      _activePalette?.foregroundFor(_brightness) ??
      Theme.of(context).colorScheme.onSurface;
  Color get _muted =>
      _activePalette?.mutedForegroundFor(_brightness) ??
      Theme.of(context).colorScheme.onSurfaceVariant;

  // Editable terminal virtual keyboard state
  late double _keyHeight;
  late double _keyFontSize;
  late bool _isCompact;
  late bool _showVirtualKeys;
  late bool _showActionBar;
  late List<CustomVirtualKey> _keys;

  // Bottom panel tabs order & disabled
  late List<String> _panelTabsOrder;
  late Set<String> _disabledPanelTabs;

  // Sidebar order & disabled
  late List<String> _sidebarOrder;
  late Set<String> _disabledSidebarSections;

  bool _isDirty = false;

  static const List<String> _defaultPanelTabs = [
    'terminal',
    'run',
    'buildLogs',
    'appLogs',
    'problems',
    'git',
    'debug',
    'deviceMirror',
  ];

  static const List<String> _defaultSidebarSections = [
    'explorer',
    'search',
    'structure',
    'disk',
    'problems',
    'git',
    'preview',
    'packages',
    'liveShare',
    'plugins',
    'appLogs',
  ];

  static const List<CustomVirtualKey> _defaultVirtualKeys = [
    // Row 1: Control keys & navigation
    CustomVirtualKey(
      id: 'esc',
      label: 'ESC',
      value: '\x1b',
      row: 1,
      tooltip: 'Escape',
    ),
    CustomVirtualKey(
      id: 'tab',
      label: 'TAB',
      value: '\t',
      row: 1,
      tooltip: 'Tab / Autocomplete',
    ),
    CustomVirtualKey(
      id: 'ctrl',
      label: 'CTRL',
      value: 'ctrl',
      isToggle: true,
      row: 1,
      tooltip: 'Ctrl modifier',
    ),
    CustomVirtualKey(
      id: 'alt',
      label: 'ALT',
      value: 'alt',
      isToggle: true,
      row: 1,
      tooltip: 'Alt modifier',
    ),
    CustomVirtualKey(
      id: 'cc',
      label: '^C',
      value: 'ctrl+c',
      row: 1,
      tooltip: 'Interrupt process (Ctrl+C)',
    ),
    CustomVirtualKey(
      id: 'paste',
      label: 'PASTE',
      value: 'paste',
      iconName: 'clipboard_paste',
      row: 1,
      tooltip: 'Paste from clipboard',
    ),
    CustomVirtualKey(
      id: 'enter',
      label: 'ENTER',
      value: '\r',
      iconName: 'corner_down_left',
      row: 1,
      tooltip: 'Enter',
    ),
    CustomVirtualKey(
      id: 'arr_u',
      label: '↑',
      value: '\x1b[A',
      iconName: 'arrow_up',
      row: 1,
      tooltip: 'Up (History)',
    ),
    CustomVirtualKey(
      id: 'home',
      label: 'HOME',
      value: '\x1b[H',
      row: 1,
      tooltip: 'Home',
    ),
    CustomVirtualKey(
      id: 'end',
      label: 'END',
      value: '\x1b[F',
      row: 1,
      tooltip: 'End',
    ),
    // Row 2: Symbols & horizontal/down arrows
    CustomVirtualKey(id: 'sym_tilde', label: '~', value: '~', row: 2),
    CustomVirtualKey(id: 'sym_slash', label: '/', value: '/', row: 2),
    CustomVirtualKey(id: 'sym_dash', label: '-', value: '-', row: 2),
    CustomVirtualKey(id: 'sym_underscore', label: '_', value: '_', row: 2),
    CustomVirtualKey(id: 'sym_pipe', label: '|', value: '|', row: 2),
    CustomVirtualKey(id: 'sym_backslash', label: '\\', value: '\\', row: 2),
    CustomVirtualKey(id: 'sym_quote', label: '"', value: '"', row: 2),
    CustomVirtualKey(id: 'sym_singlequote', label: '\'', value: '\'', row: 2),
    CustomVirtualKey(id: 'sym_colon', label: ':', value: ':', row: 2),
    CustomVirtualKey(id: 'sym_equal', label: '=', value: '=', row: 2),
    CustomVirtualKey(
      id: 'arr_l',
      label: '←',
      value: '\x1b[D',
      iconName: 'arrow_left',
      row: 2,
      tooltip: 'Left',
    ),
    CustomVirtualKey(
      id: 'arr_d',
      label: '↓',
      value: '\x1b[B',
      iconName: 'arrow_down',
      row: 2,
      tooltip: 'Down',
    ),
    CustomVirtualKey(
      id: 'arr_r',
      label: '→',
      value: '\x1b[C',
      iconName: 'arrow_right',
      row: 2,
      tooltip: 'Right',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _initValues();
  }

  void _initValues() {
    final pluginState = ref.read(quantumPluginServiceProvider);
    final termLayout = pluginState.terminalLayout;
    final sideLayout = pluginState.sidebarLayout;

    _keyHeight = (termLayout?.keyHeight ?? 29.0).clamp(22.0, 46.0);
    _keyFontSize = (termLayout?.keyFontSize ?? 12.0).clamp(9.0, 16.0);
    _isCompact = termLayout?.isCompact ?? false;
    _showVirtualKeys = termLayout?.showVirtualKeys ?? true;
    _showActionBar = termLayout?.showActionBar ?? true;

    if (termLayout != null && termLayout.keys.isNotEmpty) {
      // Drop legacy SHIFT toggle that is unsupported by ConduitKeyboardController.
      _keys = termLayout.keys
          .where(
            (k) =>
                !(k.id.toLowerCase() == 'shift' &&
                    k.value.toLowerCase() == 'shift'),
          )
          .toList();
    } else {
      _keys = List<CustomVirtualKey>.from(_defaultVirtualKeys);
    }

    // Filter out removed legacy 'aiAgent' bottom tab.
    _panelTabsOrder =
        termLayout != null && termLayout.panelTabsOrder.isNotEmpty
        ? termLayout.panelTabsOrder
              .where((t) => _defaultPanelTabs.contains(t))
              .toList()
        : List<String>.from(_defaultPanelTabs);
    for (final t in _defaultPanelTabs) {
      if (!_panelTabsOrder.contains(t)) _panelTabsOrder.add(t);
    }

    _disabledPanelTabs = termLayout != null
        ? termLayout.disabledPanelTabs
              .where((t) => _defaultPanelTabs.contains(t))
              .toSet()
        : <String>{};

    // Normalize legacy 'live_share' -> 'liveShare' and strip removed 'run'/'build'.
    String normalizeSection(String s) => s == 'live_share' ? 'liveShare' : s;
    _sidebarOrder = sideLayout != null && sideLayout.sectionOrder.isNotEmpty
        ? sideLayout.sectionOrder
              .map(normalizeSection)
              .where((s) => _defaultSidebarSections.contains(s))
              .toSet()
              .toList()
        : List<String>.from(_defaultSidebarSections);
    for (final s in _defaultSidebarSections) {
      if (!_sidebarOrder.contains(s)) _sidebarOrder.add(s);
    }

    final rawDisabled = sideLayout != null
        ? sideLayout.disabledSections
        : pluginState.disabledTabIds;
    _disabledSidebarSections = rawDisabled
        .map(normalizeSection)
        .where((s) => _defaultSidebarSections.contains(s))
        .toSet();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    HapticFeedback.mediumImpact();
    final terminalLayout = TerminalUiLayoutConfig(
      showVirtualKeys: _showVirtualKeys,
      showActionBar: _showActionBar,
      isCompact: _isCompact,
      keyHeight: _keyHeight,
      keyFontSize: _keyFontSize,
      keys: _keys,
      panelTabsOrder: _panelTabsOrder,
      disabledPanelTabs: _disabledPanelTabs.toList(),
    );

    final sidebarLayout = SidebarUiLayoutConfig(
      sectionOrder: _sidebarOrder,
      disabledSections: _disabledSidebarSections.toList(),
    );

    await ref
        .read(quantumPluginServiceProvider.notifier)
        .saveUiLayoutPlugin(
          terminalLayout: terminalLayout,
          sidebarLayout: sidebarLayout,
        );

    if (!mounted) return;
    setState(() => _isDirty = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        content: Row(
          children: [
            const Icon(LucideIcons.circle_check, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.isRu
                    ? 'Раскладка сохранена в .quantum/plugins/ui_layout_custom.json'
                    : 'UI layout saved to .quantum/plugins/ui_layout_custom.json',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _buildLayoutJson() {
    final payload = {
      'id': 'ui_layout_custom',
      'name': widget.isRu
          ? 'Пользовательская раскладка QuantumIDE'
          : 'Custom QuantumIDE UI Layout',
      'version': '1.0.0',
      'description': widget.isRu
          ? 'Конфигурация клавиш Conduit-терминала, нижней панели и бокового меню'
          : 'Conduit terminal keypad, bottom panel, and Activity Bar configuration',
      'author': 'User & Roxum AI',
      'isEnabled': true,
      'terminalLayout': {
        'showVirtualKeys': _showVirtualKeys,
        'showActionBar': _showActionBar,
        'isCompact': _isCompact,
        'keyHeight': _keyHeight,
        'keyFontSize': _keyFontSize,
        'panelTabsOrder': _panelTabsOrder,
        'disabledPanelTabs': _disabledPanelTabs.toList(),
        'keys': _keys.map((k) => k.toJson()).toList(),
      },
      'sidebarLayout': {
        'sectionOrder': _sidebarOrder,
        'disabledSections': _disabledSidebarSections.toList(),
      },
    };

    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(payload);
  }

  String _buildAiPromptJson() {
    final jsonStr = _buildLayoutJson();
    return AppLocalizations.of(context)!.uiAgentLayoutPrompt(jsonStr);
  }

  void _copyPromptForAgent() {
    HapticFeedback.lightImpact();
    Clipboard.setData(ClipboardData(text: _buildAiPromptJson()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: _accent,
        behavior: SnackBarBehavior.floating,
        content: Row(
          children: [
            Icon(LucideIcons.clipboard_check, color: _onAccent, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                AppLocalizations.of(
                  context,
                )!.uiPromptAndJsonCopiedPasteIntoInf87e6,
                style: TextStyle(color: _onAccent, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openInRoxumAi() {
    HapticFeedback.mediumImpact();
    final jsonStr = _buildLayoutJson();
    final prompt = widget.isRu
        ? 'Помоги настроить интерфейс QuantumIDE (плагин `ui_layout_custom`). '
              'Вот текущая конфигурация раскладки:\n\n```json\n$jsonStr\n```\n\n'
              'Спроси меня, что именно улучшить (клавиши Conduit-терминала, быстрые кнопки, '
              'вкладки панели или боковую панель), а затем обнови плагин через `upsertPlugin`.'
        : 'Help me customize the QuantumIDE interface (`ui_layout_custom` plugin). '
              'Here is my current layout config:\n\n```json\n$jsonStr\n```\n\n'
              'Ask me what I want to adjust (Conduit terminal keys, toolbar buttons, '
              'panel tabs, or Activity Bar), then apply it with `upsertPlugin`.';
    Navigator.of(context).pop();
    ref.read(rightAiPanelOpenProvider.notifier).state = true;
    ref.read(roxumChatProvider.notifier).sendPrompt(prompt);
  }

  void _resetToDefaults() {
    setState(() {
      _keyHeight = 29.0;
      _keyFontSize = 12.0;
      _isCompact = false;
      _showVirtualKeys = true;
      _showActionBar = true;
      _keys = List<CustomVirtualKey>.from(_defaultVirtualKeys);
      _panelTabsOrder = List<String>.from(_defaultPanelTabs);
      _disabledPanelTabs = <String>{};
      _sidebarOrder = List<String>.from(_defaultSidebarSections);
      _disabledSidebarSections = <String>{};
      _isDirty = true;
    });
  }

  void _showAddCustomKeyDialog() {
    final labelCtrl = TextEditingController();
    final cmdCtrl = TextEditingController();
    int targetRow = 1;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          backgroundColor: _cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            AppLocalizations.of(context)!.uiAddTerminalKey0d160,
            style: GoogleFonts.inter(
              color: _fg,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelCtrl,
                style: TextStyle(color: _fg),
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(
                    context,
                  )!.uiKeyLabelEGGitRun9cda2,
                  labelStyle: TextStyle(color: _muted),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: cmdCtrl,
                style: TextStyle(
                  fontFamily: resolveBundledMonoFont('JetBrains Mono'),
                  color: _accent,
                ),
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(
                    context,
                  )!.uiCommandOrSymbolc316d,
                  labelStyle: TextStyle(color: _muted),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    AppLocalizations.of(context)!.uiRow9f8a4,
                    style: TextStyle(color: _muted, fontSize: 13),
                  ),
                  const SizedBox(width: 12),
                  ChoiceChip(
                    label: Text(AppLocalizations.of(context)!.uiRow105c7e),
                    selected: targetRow == 1,
                    onSelected: (_) => setDlgState(() => targetRow = 1),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(AppLocalizations.of(context)!.uiRow27982b),
                    selected: targetRow == 2,
                    onSelected: (_) => setDlgState(() => targetRow = 2),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppLocalizations.of(context)!.uiCanceldc4f0),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: _onAccent,
              ),
              onPressed: () {
                final label = labelCtrl.text.trim();
                final cmd = cmdCtrl.text.trim();
                if (label.isNotEmpty && cmd.isNotEmpty) {
                  setState(() {
                    _keys.add(
                      CustomVirtualKey(
                        id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                        label: label,
                        value: cmd.length == 1
                            ? cmd
                            : (cmd.endsWith('\r') || cmd.endsWith('\n')
                                  ? cmd
                                  : '$cmd\r'),
                        row: targetRow,
                        iconName: 'terminal',
                        isEnabled: true,
                        tooltip: cmd,
                      ),
                    );
                    _isDirty = true;
                  });
                  Navigator.pop(ctx);
                }
              },
              child: Text(
                AppLocalizations.of(context)!.uiAdd9f176,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      labelCtrl.dispose();
      cmdCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(settingsProvider);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.92,
      padding: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: _panelBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: _border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(LucideIcons.palette, size: 18, color: _accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.uiUiKeypadCustomizer6655b,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _fg,
                        ),
                      ),
                      Text(
                        widget.isRu
                            ? 'Живая настройка Conduit-терминала, панелей и ИИ'
                            : 'Live customization for Conduit terminal, panels & AI',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(fontSize: 11, color: _muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(LucideIcons.rotate_ccw, size: 18, color: _muted),
                  tooltip: l10n.uiResetDefaults384cd,
                  onPressed: _resetToDefaults,
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _isDirty
                        ? _accent
                        : _accent.withValues(alpha: 0.85),
                    foregroundColor: _onAccent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(LucideIcons.save, size: 15),
                  label: Text(
                    l10n.uiSave0d1a0,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  onPressed: _saveChanges,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border.withValues(alpha: 0.6)),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: _accent,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: _accent,
              unselectedLabelColor: _muted,
              labelStyle: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
              tabs: [
                Tab(
                  icon: const Icon(LucideIcons.keyboard, size: 14),
                  text: l10n.uiVirtualKeysc3b8c,
                ),
                Tab(
                  icon: const Icon(LucideIcons.layout_grid, size: 14),
                  text: l10n.uiTerminalTabsef0e0,
                ),
                Tab(
                  icon: const Icon(LucideIcons.panel_left, size: 14),
                  text: l10n.uiSidebar055e3,
                ),
                Tab(
                  icon: const Icon(LucideIcons.sparkles, size: 14),
                  text: widget.isRu ? 'Roxum ИИ / JSON' : 'Roxum AI / JSON',
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildVirtualKeysTab(),
                _buildTerminalTabsTab(),
                _buildSidebarTab(),
                _buildAiJsonTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= TAB 1: CONDUIT VIRTUAL KEYS =================
  Widget _buildVirtualKeysTab() {
    final l10n = AppLocalizations.of(context)!;
    final enabledKeys = _keys.where((k) => k.isEnabled).toList();
    final row1 = enabledKeys.where((k) => k.row != 2).toList();
    final row2 = enabledKeys.where((k) => k.row == 2).toList();

    Widget buildPreviewRow(List<CustomVirtualKey> keys) {
      if (keys.isEmpty) return const SizedBox.shrink();
      return SizedBox(
        height: _keyHeight,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: keys.length,
          separatorBuilder: (_, __) => const SizedBox(width: 4),
          itemBuilder: (context, idx) {
            final k = keys[idx];
            return Container(
              height: (_keyHeight - 4).clamp(18.0, 44.0),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _cardBg,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: _border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (k.icon != null) ...[
                    Icon(k.icon, size: _keyFontSize + 1, color: _accent),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    k.label,
                    style: TextStyle(
                      fontFamily: resolveBundledMonoFont('JetBrains Mono'),
                      fontSize: _keyFontSize,
                      fontWeight: FontWeight.w600,
                      color: _fg,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        Text(
          l10n.uiLiveKeypadPreviewf1975,
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: _accent,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _canvasBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _accent.withValues(alpha: 0.35)),
          ),
          child: _showVirtualKeys
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    buildPreviewRow(row1),
                    if (row1.isNotEmpty && row2.isNotEmpty)
                      const SizedBox(height: 4),
                    buildPreviewRow(row2),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.uiLayoutKeyHeightFont(
                            '${_keyHeight.round()}',
                            _keyFontSize.toStringAsFixed(1),
                          ),
                          style: GoogleFonts.inter(fontSize: 10, color: _muted),
                        ),
                        Text(
                          l10n.uiActiveKeysCount(enabledKeys.length),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: _accent,
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Center(
                    child: Text(
                      widget.isRu
                          ? 'Панель виртуальных клавиш скрыта'
                          : 'Virtual keyboard bar is hidden',
                      style: GoogleFonts.inter(fontSize: 11, color: _muted),
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _border.withValues(alpha: 0.6)),
          ),
          child: Column(
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  widget.isRu
                      ? 'Показывать виртуальные клавиши'
                      : 'Show virtual keypad bar',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: _fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  widget.isRu
                      ? 'Влияет на панель клавиш в Conduit-терминале'
                      : 'Applies directly to the Conduit terminal bar',
                  style: GoogleFonts.inter(fontSize: 11, color: _muted),
                ),
                value: _showVirtualKeys,
                activeThumbColor: Colors.white,
                activeTrackColor: _accent,
                onChanged: (val) => setState(() {
                  _showVirtualKeys = val;
                  _isDirty = true;
                }),
              ),
              Divider(color: _border.withValues(alpha: 0.5), height: 14),
              Row(
                children: [
                  Icon(LucideIcons.move_vertical, size: 16, color: _accent),
                  const SizedBox(width: 8),
                  Text(
                    l10n.uiButtonHeight2342f,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _fg,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_keyHeight.round()} px',
                    style: TextStyle(
                      fontFamily: resolveBundledMonoFont('JetBrains Mono'),
                      fontSize: 12,
                      color: _accent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Slider(
                value: _keyHeight,
                min: 22.0,
                max: 46.0,
                divisions: 24,
                activeColor: _accent,
                onChanged: (val) => setState(() {
                  _keyHeight = val;
                  _isDirty = true;
                }),
              ),
              Row(
                children: [
                  Icon(LucideIcons.type, size: 16, color: _secondaryAccent),
                  const SizedBox(width: 8),
                  Text(
                    l10n.uiFontSize8ed0a,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _fg,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_keyFontSize.toStringAsFixed(1)} pt',
                    style: TextStyle(
                      fontFamily: resolveBundledMonoFont('JetBrains Mono'),
                      fontSize: 12,
                      color: _secondaryAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Slider(
                value: _keyFontSize,
                min: 9.0,
                max: 16.0,
                divisions: 14,
                activeColor: _secondaryAccent,
                onChanged: (val) => setState(() {
                  _keyFontSize = val;
                  _isDirty = true;
                }),
              ),
              Divider(color: _border.withValues(alpha: 0.5), height: 14),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  widget.isRu
                      ? 'Компактная высота рядов'
                      : 'Compact row density',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: _fg,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                value: _isCompact,
                activeThumbColor: Colors.white,
                activeTrackColor: _accent,
                onChanged: (val) => setState(() {
                  _isCompact = val;
                  _isDirty = true;
                }),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  widget.isRu
                      ? 'Панель быстрых команд плагинов'
                      : 'Show plugin quick-commands strip',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: _fg,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                value: _showActionBar,
                activeThumbColor: Colors.white,
                activeTrackColor: _accent,
                onChanged: (val) => setState(() {
                  _showActionBar = val;
                  _isDirty = true;
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: _accent,
            side: BorderSide(color: _accent, width: 0.9),
            padding: const EdgeInsets.symmetric(vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          icon: const Icon(LucideIcons.plus, size: 16),
          label: Text(
            l10n.uiAddCustomKeyCommandb7ac6,
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          onPressed: _showAddCustomKeyDialog,
        ),
        const SizedBox(height: 12),
        Text(
          l10n.uiReorderToggleKeysDragHandleToReorderc1c30,
          style: GoogleFonts.inter(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: _muted,
          ),
        ),
        const SizedBox(height: 6),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _keys.length,
          onReorder: (oldIndex, newIndex) {
            setState(() {
              if (newIndex > oldIndex) newIndex -= 1;
              final item = _keys.removeAt(oldIndex);
              _keys.insert(newIndex, item);
              _isDirty = true;
            });
          },
          itemBuilder: (context, index) {
            final key = _keys[index];
            final isCustom = key.id.startsWith('custom_');

            return Container(
              key: ValueKey(key.id),
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: key.isEnabled ? _cardBg : _panelBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: key.isEnabled
                      ? _border
                      : _border.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    key.icon ??
                        (key.isToggle
                            ? LucideIcons.toggle_left
                            : LucideIcons.command),
                    size: 15,
                    color: key.isEnabled
                        ? _accent
                        : _muted.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              key.label,
                              style: TextStyle(
                                fontFamily: resolveBundledMonoFont(
                                  'JetBrains Mono',
                                ),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: key.isEnabled ? _fg : _muted,
                              ),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              onTap: () => setState(() {
                                _keys[index] = key.copyWith(
                                  row: key.row == 1 ? 2 : 1,
                                );
                                _isDirty = true;
                              }),
                              borderRadius: BorderRadius.circular(4),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: _accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  widget.isRu
                                      ? 'Ряд ${key.row}'
                                      : 'Row ${key.row}',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    color: _accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (key.tooltip != null)
                          Text(
                            key.tooltip!,
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              color: _muted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: key.isEnabled,
                    activeThumbColor: Colors.white,
                    activeTrackColor: _accent,
                    onChanged: (val) => setState(() {
                      _keys[index] = key.copyWith(isEnabled: val);
                      _isDirty = true;
                    }),
                  ),
                  if (isCustom)
                    IconButton(
                      icon: Icon(
                        LucideIcons.trash_2,
                        size: 15,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      onPressed: () => setState(() {
                        _keys.removeAt(index);
                        _isDirty = true;
                      }),
                    ),
                  ReorderableDragStartListener(
                    index: index,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        LucideIcons.grip_vertical,
                        size: 16,
                        color: _muted,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // ================= TAB 2: BOTTOM PANEL TABS =================
  Widget _buildTerminalTabsTab() {
    final l10n = AppLocalizations.of(context)!;

    String getTabName(String id) {
      return switch (id) {
        'terminal' => l10n.uiTerminal04873,
        'run' => l10n.uiRun495ff,
        'buildLogs' => l10n.uiBuildLogs62f5a,
        'appLogs' => l10n.uiAppLogsAdb6bf9c,
        'problems' => l10n.uiProblemsa6e96,
        'git' => 'Git',
        'debug' => l10n.uiDebugger320c7,
        'deviceMirror' => l10n.uiScreenUsbeb3a8,
        _ => id,
      };
    }

    IconData getTabIcon(String id) {
      return switch (id) {
        'terminal' => LucideIcons.terminal,
        'run' => LucideIcons.play,
        'buildLogs' => LucideIcons.hammer,
        'appLogs' => LucideIcons.list,
        'problems' => LucideIcons.circle_alert,
        'git' => LucideIcons.git_branch,
        'debug' => LucideIcons.bug,
        'deviceMirror' => LucideIcons.smartphone,
        _ => LucideIcons.folder,
      };
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        Text(
          l10n.uiTerminalPanelTabsToggleVisibilityDragTo20305,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: _accent,
          ),
        ),
        const SizedBox(height: 8),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _panelTabsOrder.length,
          onReorder: (oldIndex, newIndex) {
            setState(() {
              if (newIndex > oldIndex) newIndex -= 1;
              final item = _panelTabsOrder.removeAt(oldIndex);
              _panelTabsOrder.insert(newIndex, item);
              _isDirty = true;
            });
          },
          itemBuilder: (context, index) {
            final tabId = _panelTabsOrder[index];
            final isEnabled = !_disabledPanelTabs.contains(tabId);

            return Container(
              key: ValueKey(tabId),
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isEnabled ? _cardBg : _panelBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isEnabled ? _border : _border.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    getTabIcon(tabId),
                    size: 16,
                    color: isEnabled ? _accent : _muted.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      getTabName(tabId),
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isEnabled ? _fg : _muted,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    value: isEnabled,
                    activeThumbColor: Colors.white,
                    activeTrackColor: _accent,
                    onChanged: (val) => setState(() {
                      if (val) {
                        _disabledPanelTabs.remove(tabId);
                      } else {
                        _disabledPanelTabs.add(tabId);
                      }
                      _isDirty = true;
                    }),
                  ),
                  ReorderableDragStartListener(
                    index: index,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        LucideIcons.grip_vertical,
                        size: 16,
                        color: _muted,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // ================= TAB 3: SIDEBAR =================
  Widget _buildSidebarTab() {
    final l10n = AppLocalizations.of(context)!;

    String getSectionName(String id) {
      return switch (id) {
        'explorer' => l10n.uiExplorer13140,
        'search' => l10n.uiSearchc3592,
        'structure' => l10n.uiStructure3acc1,
        'disk' => l10n.uiDiskAnalyzere7b49,
        'problems' => l10n.uiProblems475df,
        'git' => 'Git',
        'preview' => l10n.uiPreview2379f,
        'packages' => l10n.uiPackages44da3,
        'liveShare' => l10n.uiLiveShare69662,
        'plugins' => l10n.uiPlugins14dda,
        'appLogs' => l10n.uiIdeLogsa8477,
        _ => id,
      };
    }

    IconData getSectionIcon(String id) {
      return switch (id) {
        'explorer' => LucideIcons.files,
        'search' => LucideIcons.search,
        'structure' => LucideIcons.list,
        'disk' => LucideIcons.chart_pie,
        'problems' => LucideIcons.circle_alert,
        'git' => LucideIcons.git_branch,
        'preview' => LucideIcons.server,
        'packages' => LucideIcons.toy_brick,
        'liveShare' => LucideIcons.users,
        'plugins' => LucideIcons.puzzle,
        'appLogs' => LucideIcons.terminal,
        _ => LucideIcons.box,
      };
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        Text(
          l10n.uiSidebarActivityBarToggleVisibilityDragToa0a51,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: _secondaryAccent,
          ),
        ),
        const SizedBox(height: 8),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _sidebarOrder.length,
          onReorder: (oldIndex, newIndex) {
            setState(() {
              if (newIndex > oldIndex) newIndex -= 1;
              final item = _sidebarOrder.removeAt(oldIndex);
              _sidebarOrder.insert(newIndex, item);
              _isDirty = true;
            });
          },
          itemBuilder: (context, index) {
            final secId = _sidebarOrder[index];
            final isEnabled = !_disabledSidebarSections.contains(secId);

            return Container(
              key: ValueKey(secId),
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isEnabled ? _cardBg : _panelBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isEnabled ? _border : _border.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    getSectionIcon(secId),
                    size: 16,
                    color: isEnabled
                        ? _secondaryAccent
                        : _muted.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      getSectionName(secId),
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isEnabled ? _fg : _muted,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    value: isEnabled,
                    activeThumbColor: Colors.white,
                    activeTrackColor: _secondaryAccent,
                    onChanged: (val) => setState(() {
                      if (val) {
                        _disabledSidebarSections.remove(secId);
                      } else {
                        _disabledSidebarSections.add(secId);
                      }
                      _isDirty = true;
                    }),
                  ),
                  ReorderableDragStartListener(
                    index: index,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        LucideIcons.grip_vertical,
                        size: 16,
                        color: _muted,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // ================= TAB 4: ROXUM AI & JSON =================
  Widget _buildAiJsonTab() {
    final jsonPreview = _buildLayoutJson();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: _onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(LucideIcons.sparkles, size: 16),
                  label: Text(
                    widget.isRu
                        ? 'Настроить через Roxum ИИ'
                        : 'Customize with Roxum AI',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                  onPressed: _openInRoxumAi,
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: _fg,
                  side: BorderSide(color: _border),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(LucideIcons.copy, size: 15),
                label: Text(
                  widget.isRu ? 'JSON' : 'Copy',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                onPressed: _copyPromptForAgent,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            widget.isRu
                ? 'Roxum ИИ может сам пересобрать клавиши Conduit-терминала, добавить кнопки и обновить плагин напрямую.'
                : 'Roxum AI can directly reorganize Conduit terminal keys, add toolbar buttons, and update this plugin live.',
            style: GoogleFonts.inter(fontSize: 11, color: _muted),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _canvasBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _border),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  jsonPreview,
                  style: TextStyle(
                    fontFamily: resolveBundledMonoFont('JetBrains Mono'),
                    fontSize: 11,
                    color: _accent,
                    height: 1.45,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

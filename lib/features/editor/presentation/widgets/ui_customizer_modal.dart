import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/core/services/quantum_plugin_service.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/core/theme/conduit_palette.dart';
import 'package:quantum_ide/features/terminal/conduit/conduit_appearance_sheet.dart';
import 'package:quantum_ide/features/terminal/engine/quantum_terminal_action_bar.dart';

/// Modal dialog / bottom sheet for comprehensive, live visual customization
/// of QuantumIDE UI, Virtual Keys, Terminal Tabs, Sidebar, and Mobile Navigation.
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
      shape: RoundedRectangleBorder(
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

  AppPalette? get _activePalette {
    final s = ref.read(settingsProvider);
    return s.syncAppWithTerminalPalette
        ? resolveConduitPalette(s.terminalTheme)
        : null;
  }

  Color get _accent =>
      _activePalette?.accent ?? Theme.of(context).colorScheme.primary;
  Color get _secondaryAccent => Theme.of(context).colorScheme.secondary;
  Color get _panelBg =>
      _activePalette?.panel ?? Theme.of(context).colorScheme.surface;
  Color get _canvasBg =>
      _activePalette?.canvas ?? Theme.of(context).scaffoldBackgroundColor;
  Color get _cardBg =>
      _activePalette?.panelElevated ??
      Theme.of(context).colorScheme.surfaceContainerHigh;
  Color get _border =>
      _activePalette?.border ?? Theme.of(context).colorScheme.outlineVariant;
  Color get _fg =>
      _activePalette?.foreground ?? Theme.of(context).colorScheme.onSurface;
  Color get _muted =>
      _activePalette?.mutedForeground ??
      Theme.of(context).colorScheme.onSurfaceVariant;

  // Local editable state for real-time live preview
  late double _keyHeight;
  late double _keyFontSize;
  late bool _isCompact;
  late bool _showVirtualKeys;
  late bool _showMoreButton;
  late List<CustomVirtualKey> _keys;

  // Terminal tabs order & disabled
  late List<String> _panelTabsOrder;
  late Set<String> _disabledPanelTabs;

  // Sidebar order & disabled
  late List<String> _sidebarOrder;
  late Set<String> _disabledSidebarSections;

  // Bottom nav
  late bool _showBottomNav;
  late Set<String> _disabledBottomNavButtons;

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
    'aiAgent',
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
    'run',
    'build',
    'liveShare',
    'plugins',
    'appLogs',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _initValues();
  }

  void _initValues() {
    final pluginState = ref.read(quantumPluginServiceProvider);
    final termLayout = pluginState.terminalLayout;
    final sideLayout = pluginState.sidebarLayout;
    final navLayout = pluginState.bottomNavLayout;

    _keyHeight = termLayout?.keyHeight ?? 29.0;
    _keyFontSize = termLayout?.keyFontSize ?? 11.0;
    _isCompact = termLayout?.isCompact ?? false;
    _showVirtualKeys = termLayout?.showVirtualKeys ?? true;
    _showMoreButton = termLayout?.showActionBar ?? true;

    if (termLayout != null && termLayout.keys.isNotEmpty) {
      _keys = List.from(termLayout.keys);
    } else {
      // Default keys baseline
      _keys = _getDefaultCustomVirtualKeys();
    }

    _panelTabsOrder = termLayout != null && termLayout.panelTabsOrder.isNotEmpty
        ? List.from(termLayout.panelTabsOrder)
        : List.from(_defaultPanelTabs);
    // Ensure all default tabs are present
    for (final t in _defaultPanelTabs) {
      if (!_panelTabsOrder.contains(t)) _panelTabsOrder.add(t);
    }

    _disabledPanelTabs = termLayout != null
        ? Set.from(termLayout.disabledPanelTabs)
        : <String>{};

    _sidebarOrder = sideLayout != null && sideLayout.sectionOrder.isNotEmpty
        ? List.from(sideLayout.sectionOrder)
        : List.from(_defaultSidebarSections);
    for (final s in _defaultSidebarSections) {
      if (!_sidebarOrder.contains(s)) _sidebarOrder.add(s);
    }

    _disabledSidebarSections = sideLayout != null
        ? Set.from(sideLayout.disabledSections)
        : Set.from(pluginState.disabledTabIds);

    _showBottomNav = navLayout?.showBottomNav ?? true;
    _disabledBottomNavButtons = navLayout != null
        ? Set.from(navLayout.disabledButtons)
        : <String>{};
  }

  List<CustomVirtualKey> _getDefaultCustomVirtualKeys() {
    final barKeys = QuantumTerminalBarNotifier.getDefaultKeys();
    return barKeys.map((k) {
      return CustomVirtualKey(
        id: k.id,
        label: k.label,
        value: k.value,
        iconName: k.iconName,
        isToggle: k.isToggle,
        isEnabled: k.isEnabled,
        row: k.id.startsWith('sym_') || k.id == 'arr_l' || k.id == 'arr_d' || k.id == 'arr_r' ? 2 : 1,
        tooltip: k.tooltip,
      );
    }).toList();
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
      showActionBar: _showMoreButton,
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

    final bottomNavLayout = BottomNavUiLayoutConfig(
      showBottomNav: _showBottomNav,
      disabledButtons: _disabledBottomNavButtons.toList(),
    );

    await ref.read(quantumPluginServiceProvider.notifier).saveUiLayoutPlugin(
          terminalLayout: terminalLayout,
          sidebarLayout: sidebarLayout,
          bottomNavLayout: bottomNavLayout,
        );

    setState(() => _isDirty = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
          content: Row(
            children: [
              Icon(LucideIcons.circle_check, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context)!.uiUiLayoutSavedToQuantumPluginsUic1bc3,
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      );
    }
  }

  String _buildAiPromptJson() {
    final payload = {
      "id": "ui_layout_custom",
      "name": "Пользовательская раскладка QuantumIDE",
      "version": "1.0.0",
      "description": "Конфигурация UI кнопок и панелей",
      "author": "User & AI Agent",
      "isEnabled": true,
      "terminalLayout": {
        "showVirtualKeys": _showVirtualKeys,
        "showActionBar": _showMoreButton,
        "isCompact": _isCompact,
        "keyHeight": _keyHeight,
        "keyFontSize": _keyFontSize,
        "panelTabsOrder": _panelTabsOrder,
        "disabledPanelTabs": _disabledPanelTabs.toList(),
        "keys": _keys.map((k) => k.toJson()).toList(),
      },
      "sidebarLayout": {
        "sectionOrder": _sidebarOrder,
        "disabledSections": _disabledSidebarSections.toList(),
      },
      "bottomNavLayout": {
        "showBottomNav": _showBottomNav,
        "disabledButtons": _disabledBottomNavButtons.toList(),
      }
    };

    const encoder = JsonEncoder.withIndent('  ');
    final jsonStr = encoder.convert(payload);

    return AppLocalizations.of(context)!.uiAgentLayoutPrompt(jsonStr);
  }

  void _copyPromptForAgent() {
    HapticFeedback.lightImpact();
    final text = _buildAiPromptJson();
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: _accent,
        behavior: SnackBarBehavior.floating,
        content: Row(
          children: [
            Icon(LucideIcons.clipboard_check, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              AppLocalizations.of(context)!.uiPromptAndJsonCopiedPasteIntoInf87e6,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  void _resetToDefaults() {
    setState(() {
      _keyHeight = 29.0;
      _keyFontSize = 11.0;
      _isCompact = false;
      _showVirtualKeys = true;
      _showMoreButton = true;
      _keys = _getDefaultCustomVirtualKeys();
      _panelTabsOrder = List.from(_defaultPanelTabs);
      _disabledPanelTabs = <String>{};
      _sidebarOrder = List.from(_defaultSidebarSections);
      _disabledSidebarSections = <String>{};
      _showBottomNav = true;
      _disabledBottomNavButtons = <String>{};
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            AppLocalizations.of(context)!.uiAddTerminalKey0d160,
            style: GoogleFonts.inter(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelCtrl,
                style: TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)!.uiKeyLabelEGGitRun9cda2,
                  labelStyle: TextStyle(color: Colors.white60),
                  enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: cmdCtrl,
                style: GoogleFonts.jetBrainsMono(color: _accent),
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)!.uiCommandOrSymbolc316d,
                  labelStyle: TextStyle(color: Colors.white60),
                  enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    AppLocalizations.of(context)!.uiRow9f8a4,
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(width: 12),
                  ChoiceChip(
                    label: Text(AppLocalizations.of(context)!.uiRow105c7e),
                    selected: targetRow == 1,
                    onSelected: (val) => setDlgState(() => targetRow = 1),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(AppLocalizations.of(context)!.uiRow27982b),
                    selected: targetRow == 2,
                    onSelected: (val) => setDlgState(() => targetRow = 2),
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
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _accent),
              onPressed: () {
                final label = labelCtrl.text.trim();
                final cmd = cmdCtrl.text.trim();
                if (label.isNotEmpty && cmd.isNotEmpty) {
                  setState(() {
                    _keys.add(CustomVirtualKey(
                      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                      label: label,
                      value: cmd.endsWith('\n') ? cmd : '$cmd\n',
                      row: targetRow,
                      iconName: 'terminal',
                      isEnabled: true,
                      tooltip: cmd,
                    ));
                    _isDirty = true;
                  });
                  Navigator.pop(ctx);
                }
              },
              child: Text(
                AppLocalizations.of(context)!.uiAdd9f176,
                style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(settingsProvider);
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
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Header Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.15),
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
                        AppLocalizations.of(context)!.uiUiKeypadCustomizer6655b,
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        AppLocalizations.of(context)!.uiLiveTweakUiExportLayoutForAi9b7b3,
                        style: GoogleFonts.inter(fontSize: 11, color: Colors.white54),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(LucideIcons.rotate_ccw, size: 18, color: _muted),
                  tooltip: AppLocalizations.of(context)!.uiResetDefaults384cd,
                  onPressed: _resetToDefaults,
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isDirty ? _accent : _accent.withValues(alpha: 0.8),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: Icon(LucideIcons.save, size: 15),
                  label: Text(
                    AppLocalizations.of(context)!.uiSave0d1a0,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  onPressed: _saveChanges,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Tabs
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: _accent,
              indicatorSize: TabBarIndicatorSize.tab,
              labelColor: _accent,
              unselectedLabelColor: Colors.white60,
              labelStyle: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.bold),
              tabs: [
                Tab(
                  icon: Icon(LucideIcons.keyboard, size: 14),
                  text: AppLocalizations.of(context)!.uiVirtualKeysc3b8c,
                ),
                Tab(
                  icon: Icon(LucideIcons.layout_grid, size: 14),
                  text: AppLocalizations.of(context)!.uiTerminalTabsef0e0,
                ),
                Tab(
                  icon: Icon(LucideIcons.panel_left, size: 14),
                  text: AppLocalizations.of(context)!.uiSidebar055e3,
                ),
                Tab(
                  icon: Icon(LucideIcons.navigation, size: 14),
                  text: AppLocalizations.of(context)!.uiBottomNav94f09,
                ),
                Tab(
                  icon: Icon(LucideIcons.bot, size: 14),
                  text: AppLocalizations.of(context)!.uiAiPromptJson4f27f,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Tab content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildVirtualKeysTab(),
                _buildTerminalTabsTab(),
                _buildSidebarTab(),
                _buildBottomNavTab(),
                _buildAiJsonTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= TAB 1: VIRTUAL KEYS =================
  Widget _buildVirtualKeysTab() {
    final enabledKeys = _keys.where((k) => k.isEnabled).toList();

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        // Live Preview Box
        Text(
          AppLocalizations.of(context)!.uiLiveKeypadPreviewf1975,
          style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: _accent, letterSpacing: 1),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _canvasBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _accent.withValues(alpha: 0.3), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: _keyHeight,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: enabledKeys.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 4),
                  itemBuilder: (context, idx) {
                    final k = enabledKeys[idx];
                    return Container(
                      height: _keyHeight - 5,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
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
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: _keyFontSize,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppLocalizations.of(context)!.uiLayoutKeyHeightFont(
                      '${_keyHeight.round()}',
                      _keyFontSize.toStringAsFixed(1),
                    ),
                    style: GoogleFonts.inter(fontSize: 10, color: Colors.white38),
                  ),
                  Text(
                    AppLocalizations.of(context)!.uiActiveKeysCount(
                      enabledKeys.length,
                    ),
                    style: GoogleFonts.inter(fontSize: 10, color: _accent),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Sliders & Toggles Card
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: Column(
            children: [
              // Height Slider
              Row(
                children: [
                  Icon(LucideIcons.move_vertical, size: 16, color: _accent),
                  const SizedBox(width: 8),
                  Text(
                    AppLocalizations.of(context)!.uiButtonHeight2342f,
                    style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const Spacer(),
                  Text(
                    '${_keyHeight.round()} px',
                    style: GoogleFonts.jetBrainsMono(fontSize: 12, color: _accent, fontWeight: FontWeight.bold),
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

              // Font Size Slider
              Row(
                children: [
                  Icon(LucideIcons.type, size: 16, color: _secondaryAccent),
                  const SizedBox(width: 8),
                  Text(
                    AppLocalizations.of(context)!.uiFontSize8ed0a,
                    style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const Spacer(),
                  Text(
                    '${_keyFontSize.toStringAsFixed(1)} pt',
                    style: GoogleFonts.jetBrainsMono(fontSize: 12, color: _secondaryAccent, fontWeight: FontWeight.bold),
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

              const Divider(color: Colors.white12, height: 16),

              // Compact switch
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  AppLocalizations.of(context)!.uiCompact1RowModebef73,
                  style: GoogleFonts.inter(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w500),
                ),
                value: _isCompact,
                activeColor: _accent,
                onChanged: (val) => setState(() {
                  _isCompact = val;
                  _isDirty = true;
                }),
              ),

              // Show more button switch
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  AppLocalizations.of(context)!.uiShowMoreGridButton281ad,
                  style: GoogleFonts.inter(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w500),
                ),
                value: _showMoreButton,
                activeColor: _accent,
                onChanged: (val) => setState(() {
                  _showMoreButton = val;
                  _isDirty = true;
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Action Buttons: Add Custom Key
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: _accent,
            side: BorderSide(color: _accent, width: 0.8),
            padding: const EdgeInsets.symmetric(vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: Icon(LucideIcons.plus, size: 16),
          label: Text(
            AppLocalizations.of(context)!.uiAddCustomKeyCommandb7ac6,
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          onPressed: _showAddCustomKeyDialog,
        ),
        const SizedBox(height: 12),

        Text(
          AppLocalizations.of(context)!.uiReorderToggleKeysDragHandleToReorderc1c30,
          style: GoogleFonts.inter(fontSize: 10.5, fontWeight: FontWeight.bold, color: Colors.white60),
        ),
        const SizedBox(height: 6),

        // Reorderable list of keys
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: key.isEnabled ? _cardBg : Colors.white.withValues(alpha: 0.02),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: key.isEnabled ? _border : Colors.white.withValues(alpha: 0.05),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    key.icon ?? (key.isToggle ? LucideIcons.toggle_left : LucideIcons.command),
                    size: 15,
                    color: key.isEnabled ? _accent : Colors.white24,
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
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: key.isEnabled ? Colors.white : Colors.white38,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'Ряд ${key.row}',
                                style: TextStyle(fontSize: 9, color: Colors.white54),
                              ),
                            ),
                          ],
                        ),
                        if (key.tooltip != null)
                          Text(
                            key.tooltip!,
                            style: GoogleFonts.inter(fontSize: 10, color: Colors.white38),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: key.isEnabled,
                    activeColor: _accent,
                    onChanged: (val) => setState(() {
                      _keys[index] = key.copyWith(isEnabled: val);
                      _isDirty = true;
                    }),
                  ),
                  if (isCustom)
                    IconButton(
                      icon: Icon(LucideIcons.trash_2, size: 15, color: Colors.redAccent),
                      onPressed: () => setState(() {
                        _keys.removeAt(index);
                        _isDirty = true;
                      }),
                    ),
                  ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(LucideIcons.grip_vertical, size: 16, color: Colors.white38),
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

  // ================= TAB 2: TERMINAL TABS =================
  Widget _buildTerminalTabsTab() {
    String getTabName(String id) {
      switch (id) {
        case 'terminal': return AppLocalizations.of(context)!.uiTerminal04873;
        case 'run': return AppLocalizations.of(context)!.uiRun495ff;
        case 'buildLogs': return AppLocalizations.of(context)!.uiBuildLogs62f5a;
        case 'appLogs': return AppLocalizations.of(context)!.uiAppLogsAdb6bf9c;
        case 'problems': return AppLocalizations.of(context)!.uiProblemsa6e96;
        case 'git': return 'Git';
        case 'debug': return AppLocalizations.of(context)!.uiDebugger320c7;
        case 'deviceMirror': return AppLocalizations.of(context)!.uiScreenUsbeb3a8;
        case 'aiAgent': return 'Quantum AI Агент';
        default: return id;
      }
    }

    IconData getTabIcon(String id) {
      switch (id) {
        case 'terminal': return LucideIcons.terminal;
        case 'run': return LucideIcons.play;
        case 'buildLogs': return LucideIcons.hammer;
        case 'appLogs': return LucideIcons.list;
        case 'problems': return LucideIcons.circle_alert;
        case 'git': return LucideIcons.git_branch;
        case 'debug': return LucideIcons.bug;
        case 'deviceMirror': return LucideIcons.smartphone;
        case 'aiAgent': return LucideIcons.bot;
        default: return LucideIcons.folder;
      }
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        Text(
          AppLocalizations.of(context)!.uiTerminalPanelTabsToggleVisibilityDragTo20305,
          style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: _accent),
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
                color: isEnabled ? _cardBg : Colors.white.withValues(alpha: 0.02),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isEnabled ? _border : Colors.white.withValues(alpha: 0.05),
                ),
              ),
              child: Row(
                children: [
                  Icon(getTabIcon(tabId), size: 16, color: isEnabled ? _accent : Colors.white24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      getTabName(tabId),
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isEnabled ? Colors.white : Colors.white38,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    value: isEnabled,
                    activeColor: _accent,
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
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(LucideIcons.grip_vertical, size: 16, color: Colors.white38),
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
    String getSectionName(String id) {
      switch (id) {
        case 'explorer': return AppLocalizations.of(context)!.uiExplorer13140;
        case 'search': return AppLocalizations.of(context)!.uiSearchc3592;
        case 'structure': return AppLocalizations.of(context)!.uiStructure3acc1;
        case 'disk': return AppLocalizations.of(context)!.uiDiskAnalyzere7b49;
        case 'problems': return AppLocalizations.of(context)!.uiProblems475df;
        case 'git': return 'Git';
        case 'preview': return AppLocalizations.of(context)!.uiPreview2379f;
        case 'packages': return AppLocalizations.of(context)!.uiPackages44da3;
        case 'run': return AppLocalizations.of(context)!.uiRun77b4f;
        case 'build': return AppLocalizations.of(context)!.uiBuildApk81122;
        case 'liveShare': return AppLocalizations.of(context)!.uiLiveShare69662;
        case 'plugins': return AppLocalizations.of(context)!.uiPlugins14dda;
        case 'appLogs': return AppLocalizations.of(context)!.uiIdeLogsa8477;
        default: return id;
      }
    }

    IconData getSectionIcon(String id) {
      switch (id) {
        case 'explorer': return LucideIcons.files;
        case 'search': return LucideIcons.search;
        case 'structure': return LucideIcons.list;
        case 'disk': return LucideIcons.chart_pie;
        case 'problems': return LucideIcons.circle_alert;
        case 'git': return LucideIcons.git_branch;
        case 'preview': return LucideIcons.server;
        case 'packages': return LucideIcons.toy_brick;
        case 'run': return LucideIcons.play;
        case 'build': return LucideIcons.hammer;
        case 'liveShare': return LucideIcons.users;
        case 'plugins': return LucideIcons.puzzle;
        case 'appLogs': return LucideIcons.terminal;
        default: return LucideIcons.box;
      }
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        Text(
          AppLocalizations.of(context)!.uiSidebarActivityBarToggleVisibilityDragToa0a51,
          style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: _secondaryAccent),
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
                color: isEnabled ? _cardBg : Colors.white.withValues(alpha: 0.02),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isEnabled ? _border : Colors.white.withValues(alpha: 0.05),
                ),
              ),
              child: Row(
                children: [
                  Icon(getSectionIcon(secId), size: 16, color: isEnabled ? const Color(0xFFC084FC) : Colors.white24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      getSectionName(secId),
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isEnabled ? Colors.white : Colors.white38,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    value: isEnabled,
                    activeColor: _secondaryAccent,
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
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(LucideIcons.grip_vertical, size: 16, color: Colors.white38),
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

  // ================= TAB 4: BOTTOM NAV =================
  Widget _buildBottomNavTab() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  AppLocalizations.of(context)!.uiShowMobileBottomNavigationd7bd8,
                  style: GoogleFonts.inter(fontSize: 13, color: Colors.white, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  AppLocalizations.of(context)!.uiQuickSwitcherBarAtTheBottomOf700dd,
                  style: GoogleFonts.inter(fontSize: 11, color: Colors.white54),
                ),
                value: _showBottomNav,
                activeColor: _accent,
                onChanged: (val) => setState(() {
                  _showBottomNav = val;
                  _isDirty = true;
                }),
              ),
              const Divider(color: Colors.white12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  AppLocalizations.of(context)!.uiButtonFilesdabbe,
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
                value: !_disabledBottomNavButtons.contains('files'),
                activeColor: _accent,
                onChanged: (val) => setState(() {
                  if (val) {
                    _disabledBottomNavButtons.remove('files');
                  } else {
                    _disabledBottomNavButtons.add('files');
                  }
                  _isDirty = true;
                }),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  AppLocalizations.of(context)!.uiButtonEditora3327,
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
                value: !_disabledBottomNavButtons.contains('editor'),
                activeColor: _accent,
                onChanged: (val) => setState(() {
                  if (val) {
                    _disabledBottomNavButtons.remove('editor');
                  } else {
                    _disabledBottomNavButtons.add('editor');
                  }
                  _isDirty = true;
                }),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  AppLocalizations.of(context)!.uiButtonTerminale0a43,
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
                value: !_disabledBottomNavButtons.contains('terminal'),
                activeColor: _accent,
                onChanged: (val) => setState(() {
                  if (val) {
                    _disabledBottomNavButtons.remove('terminal');
                  } else {
                    _disabledBottomNavButtons.add('terminal');
                  }
                  _isDirty = true;
                }),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ================= TAB 5: AI PROMPT & JSON =================
  Widget _buildAiJsonTab() {
    final promptText = _buildAiPromptJson();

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
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: Icon(LucideIcons.clipboard_copy, size: 16),
                  label: Text(
                    AppLocalizations.of(context)!.uiCopyPromptForAiAgentdc01b,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                  ),
                  onPressed: _copyPromptForAgent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.of(context)!.uiRunAnAgentAgyClaudeInThe65167,
            style: GoogleFonts.inter(fontSize: 11, color: Colors.white60),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF07090D),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  promptText,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 11,
                    color: const Color(0xFF80CBC4),
                    height: 1.4,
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

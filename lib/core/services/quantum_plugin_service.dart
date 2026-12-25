import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/utils/file_icon_helper.dart';

/// Icon & color configuration for custom file/folder rules.
class CustomIconDef {
  final String iconName;
  final String colorHex;

  const CustomIconDef({
    required this.iconName,
    required this.colorHex,
  });

  Map<String, dynamic> toJson() => {
        'icon': iconName,
        'color': colorHex,
      };

  factory CustomIconDef.fromJson(Map<String, dynamic> json) {
    return CustomIconDef(
      iconName: json['icon'] as String? ?? 'folder',
      colorHex: json['color'] as String? ?? '#4CAF50',
    );
  }

  Color get color {
    try {
      final hex = colorHex.replaceAll('#', '');
      if (hex.length == 6) {
        return Color(int.parse('FF$hex', radix: 16));
      } else if (hex.length == 8) {
        return Color(int.parse(hex, radix: 16));
      }
    } catch (_) {}
    return Colors.cyanAccent;
  }

  IconData get icon => PluginIconRegistry.getIconByName(iconName);
}

/// Custom command defined in a plugin for quick terminal execution.
class CustomTerminalCommand {
  final String name;
  final String command;
  final String iconName;
  final String description;

  const CustomTerminalCommand({
    required this.name,
    required this.command,
    this.iconName = 'terminal',
    this.description = '',
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'command': command,
        'icon': iconName,
        'description': description,
      };

  factory CustomTerminalCommand.fromJson(Map<String, dynamic> json) {
    return CustomTerminalCommand(
      name: json['name'] as String? ?? 'Command',
      command: json['command'] as String? ?? '',
      iconName: json['icon'] as String? ?? 'terminal',
      description: json['description'] as String? ?? '',
    );
  }

  String get label => name;
  IconData get icon => PluginIconRegistry.getIconByName(iconName);
}

/// Custom top-bar / Command Palette action button defined by a user plugin.
class CustomUiButton {
  final String id;
  final String label;
  final String iconName;
  final String action; // 'command', 'ai_prompt', 'open_tab', 'snippet'
  final String payload;
  final String tooltip;

  const CustomUiButton({
    required this.id,
    required this.label,
    this.iconName = 'sparkles',
    this.action = 'command',
    this.payload = '',
    this.tooltip = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'icon': iconName,
        'action': action,
        'payload': payload,
        'tooltip': tooltip,
      };

  factory CustomUiButton.fromJson(Map<String, dynamic> json) {
    return CustomUiButton(
      id: json['id'] as String? ?? '',
      label: json['label'] as String? ?? 'Button',
      iconName: json['icon'] as String? ?? 'sparkles',
      action: json['action'] as String? ?? 'command',
      payload: json['payload'] as String? ?? '',
      tooltip: json['tooltip'] as String? ?? '',
    );
  }

  IconData get icon => PluginIconRegistry.getIconByName(iconName);
}

/// Custom AI assistant persona defined by a plugin (selectable in Roxum chat).
class CustomAiBotPersona {
  final String id;
  final String name;
  final String avatarIcon;
  final String role;
  final String description;
  final String systemPrompt;
  final String initialGreeting;

  const CustomAiBotPersona({
    required this.id,
    required this.name,
    this.avatarIcon = 'bot',
    this.role = 'Assistant',
    this.description = '',
    required this.systemPrompt,
    this.initialGreeting = 'Привет! Чем я могу помочь вам сегодня?',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'avatarIcon': avatarIcon,
        'role': role,
        'description': description,
        'systemPrompt': systemPrompt,
        'initialGreeting': initialGreeting,
      };

  factory CustomAiBotPersona.fromJson(Map<String, dynamic> json) {
    return CustomAiBotPersona(
      id: json['id'] as String? ?? 'bot',
      name: json['name'] as String? ?? 'AI Bot',
      avatarIcon: json['avatarIcon'] as String? ?? 'bot',
      role: json['role'] as String? ?? 'Assistant',
      description: json['description'] as String? ?? '',
      systemPrompt: json['systemPrompt'] as String? ?? '',
      initialGreeting: json['initialGreeting'] as String? ?? 'Привет!',
    );
  }

  IconData get icon => PluginIconRegistry.getIconByName(avatarIcon);
}

/// Custom code snippet defined by a plugin (available in Editor & Snippets panel).
class CustomPluginSnippet {
  final String prefix;
  final String label;
  final String body;
  final String description;
  final List<String> languages; // e.g. ['dart', 'ts', '*']

  const CustomPluginSnippet({
    required this.prefix,
    required this.label,
    required this.body,
    this.description = '',
    this.languages = const ['*'],
  });

  Map<String, dynamic> toJson() => {
        'prefix': prefix,
        'label': label,
        'body': body,
        if (description.isNotEmpty) 'description': description,
        'languages': languages,
      };

  factory CustomPluginSnippet.fromJson(Map<String, dynamic> json) {
    final rawLangs = (json['languages'] as List?)
            ?.map((e) => e.toString().toLowerCase().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const ['*'];
    return CustomPluginSnippet(
      prefix: (json['prefix'] as String? ?? '').trim(),
      label: (json['label'] as String? ?? json['prefix'] as String? ?? 'Snippet')
          .trim(),
      body: json['body'] as String? ?? '',
      description: json['description'] as String? ?? '',
      languages: rawLangs.isEmpty ? const ['*'] : rawLangs,
    );
  }

  bool matchesFile(String filePath) {
    if (languages.isEmpty || languages.contains('*')) return true;
    final ext = p.extension(filePath).toLowerCase().replaceFirst('.', '');
    return languages.any((l) => l == ext || l == '.$ext');
  }
}

/// Custom tab in ActivityBar or Panel defined by a plugin.
class CustomIdeTab {
  final String id;
  final String title;
  final String iconName;
  final String markdownContent;

  const CustomIdeTab({
    required this.id,
    required this.title,
    this.iconName = 'file_text',
    this.markdownContent = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'icon': iconName,
        'markdownContent': markdownContent,
      };

  factory CustomIdeTab.fromJson(Map<String, dynamic> json) {
    return CustomIdeTab(
      id: json['id'] as String? ?? 'custom_tab',
      title: json['title'] as String? ?? 'Custom Tab',
      iconName: json['icon'] as String? ?? 'file_text',
      markdownContent: json['markdownContent'] as String? ?? '',
    );
  }

  IconData get icon => PluginIconRegistry.getIconByName(iconName);
}

/// Custom Virtual Key definition for Conduit terminal keyboard bar.
class CustomVirtualKey {
  final String id;
  final String label;
  final String value;
  final String iconName;
  final bool isToggle;
  final bool isEnabled;
  final int row; // 1 or 2
  final String? tooltip;

  const CustomVirtualKey({
    required this.id,
    required this.label,
    required this.value,
    this.iconName = '',
    this.isToggle = false,
    this.isEnabled = true,
    this.row = 1,
    this.tooltip,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'value': value,
        'iconName': iconName,
        'isToggle': isToggle,
        'isEnabled': isEnabled,
        'row': row,
        if (tooltip != null) 'tooltip': tooltip,
      };

  factory CustomVirtualKey.fromJson(Map<String, dynamic> json) =>
      CustomVirtualKey(
        id: json['id'] as String? ?? '',
        label: json['label'] as String? ?? '',
        value: json['value'] as String? ?? '',
        iconName: json['iconName'] as String? ?? '',
        isToggle: json['isToggle'] as bool? ?? false,
        isEnabled: json['isEnabled'] as bool? ?? true,
        row: json['row'] as int? ?? 1,
        tooltip: json['tooltip'] as String?,
      );

  CustomVirtualKey copyWith({
    String? id,
    String? label,
    String? value,
    String? iconName,
    bool? isToggle,
    bool? isEnabled,
    int? row,
    String? tooltip,
  }) {
    return CustomVirtualKey(
      id: id ?? this.id,
      label: label ?? this.label,
      value: value ?? this.value,
      iconName: iconName ?? this.iconName,
      isToggle: isToggle ?? this.isToggle,
      isEnabled: isEnabled ?? this.isEnabled,
      row: row ?? this.row,
      tooltip: tooltip ?? this.tooltip,
    );
  }

  IconData? get icon {
    if (iconName.isEmpty) return null;
    return PluginIconRegistry.getIconByName(iconName);
  }
}

/// Terminal UI layout and virtual keys configuration.
class TerminalUiLayoutConfig {
  final bool showVirtualKeys;
  final bool showActionBar;
  final bool isCompact;
  final double keyHeight;
  final double keyFontSize;
  final List<CustomVirtualKey> keys;
  final List<String> panelTabsOrder;
  final List<String> disabledPanelTabs;

  const TerminalUiLayoutConfig({
    this.showVirtualKeys = true,
    this.showActionBar = true,
    this.isCompact = false,
    this.keyHeight = 29.0,
    this.keyFontSize = 12.0,
    this.keys = const [],
    this.panelTabsOrder = const [],
    this.disabledPanelTabs = const [],
  });

  Map<String, dynamic> toJson() => {
        'showVirtualKeys': showVirtualKeys,
        'showActionBar': showActionBar,
        'isCompact': isCompact,
        'keyHeight': keyHeight,
        'keyFontSize': keyFontSize,
        'keys': keys.map((k) => k.toJson()).toList(),
        'panelTabsOrder': panelTabsOrder,
        'disabledPanelTabs': disabledPanelTabs,
      };

  factory TerminalUiLayoutConfig.fromJson(Map<String, dynamic> json) =>
      TerminalUiLayoutConfig(
        showVirtualKeys: json['showVirtualKeys'] as bool? ?? true,
        showActionBar: json['showActionBar'] as bool? ?? true,
        isCompact: json['isCompact'] as bool? ?? false,
        keyHeight: (json['keyHeight'] as num?)?.toDouble() ?? 29.0,
        keyFontSize: (json['keyFontSize'] as num?)?.toDouble() ?? 12.0,
        keys: (json['keys'] as List?)
                ?.whereType<Map>()
                .map(
                  (k) => CustomVirtualKey.fromJson(
                    Map<String, dynamic>.from(k),
                  ),
                )
                .toList() ??
            const [],
        panelTabsOrder: (json['panelTabsOrder'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        disabledPanelTabs: (json['disabledPanelTabs'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );

  TerminalUiLayoutConfig copyWith({
    bool? showVirtualKeys,
    bool? showActionBar,
    bool? isCompact,
    double? keyHeight,
    double? keyFontSize,
    List<CustomVirtualKey>? keys,
    List<String>? panelTabsOrder,
    List<String>? disabledPanelTabs,
  }) {
    return TerminalUiLayoutConfig(
      showVirtualKeys: showVirtualKeys ?? this.showVirtualKeys,
      showActionBar: showActionBar ?? this.showActionBar,
      isCompact: isCompact ?? this.isCompact,
      keyHeight: keyHeight ?? this.keyHeight,
      keyFontSize: keyFontSize ?? this.keyFontSize,
      keys: keys ?? this.keys,
      panelTabsOrder: panelTabsOrder ?? this.panelTabsOrder,
      disabledPanelTabs: disabledPanelTabs ?? this.disabledPanelTabs,
    );
  }
}

/// Sidebar tabs and sections layout configuration.
class SidebarUiLayoutConfig {
  final List<String> sectionOrder;
  final List<String> disabledSections;

  const SidebarUiLayoutConfig({
    this.sectionOrder = const [],
    this.disabledSections = const [],
  });

  Map<String, dynamic> toJson() => {
        'sectionOrder': sectionOrder,
        'disabledSections': disabledSections,
      };

  factory SidebarUiLayoutConfig.fromJson(Map<String, dynamic> json) =>
      SidebarUiLayoutConfig(
        sectionOrder: (json['sectionOrder'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        disabledSections: (json['disabledSections'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );

  SidebarUiLayoutConfig copyWith({
    List<String>? sectionOrder,
    List<String>? disabledSections,
  }) {
    return SidebarUiLayoutConfig(
      sectionOrder: sectionOrder ?? this.sectionOrder,
      disabledSections: disabledSections ?? this.disabledSections,
    );
  }
}

/// Retained for backwards-compatibility with existing plugin JSON files.
class BottomNavUiLayoutConfig {
  final bool showBottomNav;
  final List<String> disabledButtons;

  const BottomNavUiLayoutConfig({
    this.showBottomNav = true,
    this.disabledButtons = const [],
  });

  Map<String, dynamic> toJson() => {
        'showBottomNav': showBottomNav,
        'disabledButtons': disabledButtons,
      };

  factory BottomNavUiLayoutConfig.fromJson(Map<String, dynamic> json) =>
      BottomNavUiLayoutConfig(
        showBottomNav: json['showBottomNav'] as bool? ?? true,
        disabledButtons: (json['disabledButtons'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );

  BottomNavUiLayoutConfig copyWith({
    bool? showBottomNav,
    List<String>? disabledButtons,
  }) {
    return BottomNavUiLayoutConfig(
      showBottomNav: showBottomNav ?? this.showBottomNav,
      disabledButtons: disabledButtons ?? this.disabledButtons,
    );
  }
}

/// Complete Quantum IDE Plugin representation.
class QuantumPlugin {
  final String id;
  final String name;
  final String version;
  final String description;
  final String author;
  final bool isEnabled;
  final String filePath;
  final Map<String, CustomIconDef> folderIcons;
  final Map<String, CustomIconDef> fileIcons;
  final List<CustomTerminalCommand> terminalCommands;
  final List<CustomUiButton> customButtons;
  final List<CustomAiBotPersona> customBots;
  final List<CustomPluginSnippet> snippets;
  final List<String> disabledTabs;
  final List<CustomIdeTab> customTabs;
  final TerminalUiLayoutConfig? terminalLayout;
  final SidebarUiLayoutConfig? sidebarLayout;
  final BottomNavUiLayoutConfig? bottomNavLayout;

  const QuantumPlugin({
    required this.id,
    required this.name,
    this.version = '1.0.0',
    this.description = '',
    this.author = 'User',
    this.isEnabled = true,
    this.filePath = '',
    this.folderIcons = const {},
    this.fileIcons = const {},
    this.terminalCommands = const [],
    this.customButtons = const [],
    this.customBots = const [],
    this.snippets = const [],
    this.disabledTabs = const [],
    this.customTabs = const [],
    this.terminalLayout,
    this.sidebarLayout,
    this.bottomNavLayout,
  });

  QuantumPlugin copyWith({
    String? name,
    String? version,
    String? description,
    String? author,
    bool? isEnabled,
    String? filePath,
    Map<String, CustomIconDef>? folderIcons,
    Map<String, CustomIconDef>? fileIcons,
    List<CustomTerminalCommand>? terminalCommands,
    List<CustomUiButton>? customButtons,
    List<CustomAiBotPersona>? customBots,
    List<CustomPluginSnippet>? snippets,
    List<String>? disabledTabs,
    List<CustomIdeTab>? customTabs,
    TerminalUiLayoutConfig? terminalLayout,
    SidebarUiLayoutConfig? sidebarLayout,
    BottomNavUiLayoutConfig? bottomNavLayout,
  }) {
    return QuantumPlugin(
      id: id,
      name: name ?? this.name,
      version: version ?? this.version,
      description: description ?? this.description,
      author: author ?? this.author,
      isEnabled: isEnabled ?? this.isEnabled,
      filePath: filePath ?? this.filePath,
      folderIcons: folderIcons ?? this.folderIcons,
      fileIcons: fileIcons ?? this.fileIcons,
      terminalCommands: terminalCommands ?? this.terminalCommands,
      customButtons: customButtons ?? this.customButtons,
      customBots: customBots ?? this.customBots,
      snippets: snippets ?? this.snippets,
      disabledTabs: disabledTabs ?? this.disabledTabs,
      customTabs: customTabs ?? this.customTabs,
      terminalLayout: terminalLayout ?? this.terminalLayout,
      sidebarLayout: sidebarLayout ?? this.sidebarLayout,
      bottomNavLayout: bottomNavLayout ?? this.bottomNavLayout,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'version': version,
        'description': description,
        'author': author,
        'isEnabled': isEnabled,
        if (folderIcons.isNotEmpty)
          'folderIcons': folderIcons.map((k, v) => MapEntry(k, v.toJson())),
        if (fileIcons.isNotEmpty)
          'fileIcons': fileIcons.map((k, v) => MapEntry(k, v.toJson())),
        if (terminalCommands.isNotEmpty)
          'terminalCommands': terminalCommands.map((c) => c.toJson()).toList(),
        if (customButtons.isNotEmpty)
          'customButtons': customButtons.map((b) => b.toJson()).toList(),
        if (customBots.isNotEmpty)
          'customBots': customBots.map((b) => b.toJson()).toList(),
        if (snippets.isNotEmpty)
          'snippets': snippets.map((s) => s.toJson()).toList(),
        if (disabledTabs.isNotEmpty) 'disabledTabs': disabledTabs,
        if (customTabs.isNotEmpty)
          'customTabs': customTabs.map((t) => t.toJson()).toList(),
        if (terminalLayout != null) 'terminalLayout': terminalLayout!.toJson(),
        if (sidebarLayout != null) 'sidebarLayout': sidebarLayout!.toJson(),
        if (bottomNavLayout != null)
          'bottomNavLayout': bottomNavLayout!.toJson(),
      };

  factory QuantumPlugin.fromJson(
    Map<String, dynamic> json, {
    String filePath = '',
  }) {
    final folderIcons = <String, CustomIconDef>{};
    if (json['folderIcons'] is Map) {
      (json['folderIcons'] as Map).forEach((k, v) {
        if (v is Map) {
          folderIcons[k.toString()] = CustomIconDef.fromJson(
            Map<String, dynamic>.from(v),
          );
        }
      });
    }

    final fileIcons = <String, CustomIconDef>{};
    if (json['fileIcons'] is Map) {
      (json['fileIcons'] as Map).forEach((k, v) {
        if (v is Map) {
          fileIcons[k.toString()] = CustomIconDef.fromJson(
            Map<String, dynamic>.from(v),
          );
        }
      });
    }

    return QuantumPlugin(
      id: (json['id'] as String?)?.trim().isNotEmpty == true
          ? (json['id'] as String).trim()
          : 'plugin_${DateTime.now().millisecondsSinceEpoch}',
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? (json['name'] as String).trim()
          : 'Unnamed Plugin',
      version: json['version'] as String? ?? '1.0.0',
      description: json['description'] as String? ?? '',
      author: json['author'] as String? ?? 'User',
      isEnabled: json['isEnabled'] as bool? ?? true,
      filePath: filePath,
      folderIcons: folderIcons,
      fileIcons: fileIcons,
      terminalCommands: (json['terminalCommands'] as List?)
              ?.whereType<Map>()
              .map(
                (c) => CustomTerminalCommand.fromJson(
                  Map<String, dynamic>.from(c),
                ),
              )
              .toList() ??
          const [],
      customButtons: (json['customButtons'] as List?)
              ?.whereType<Map>()
              .map(
                (b) => CustomUiButton.fromJson(Map<String, dynamic>.from(b)),
              )
              .toList() ??
          const [],
      customBots: (json['customBots'] as List?)
              ?.whereType<Map>()
              .map(
                (b) =>
                    CustomAiBotPersona.fromJson(Map<String, dynamic>.from(b)),
              )
              .toList() ??
          const [],
      snippets: (json['snippets'] as List?)
              ?.whereType<Map>()
              .map(
                (s) =>
                    CustomPluginSnippet.fromJson(Map<String, dynamic>.from(s)),
              )
              .where((s) => s.prefix.isNotEmpty && s.body.isNotEmpty)
              .toList() ??
          const [],
      disabledTabs: (json['disabledTabs'] as List?)
              ?.map((t) => t.toString())
              .toList() ??
          const [],
      customTabs: (json['customTabs'] as List?)
              ?.whereType<Map>()
              .map((t) => CustomIdeTab.fromJson(Map<String, dynamic>.from(t)))
              .toList() ??
          const [],
      terminalLayout: json['terminalLayout'] is Map
          ? TerminalUiLayoutConfig.fromJson(
              Map<String, dynamic>.from(json['terminalLayout'] as Map),
            )
          : null,
      sidebarLayout: json['sidebarLayout'] is Map
          ? SidebarUiLayoutConfig.fromJson(
              Map<String, dynamic>.from(json['sidebarLayout'] as Map),
            )
          : null,
      bottomNavLayout: json['bottomNavLayout'] is Map
          ? BottomNavUiLayoutConfig.fromJson(
              Map<String, dynamic>.from(json['bottomNavLayout'] as Map),
            )
          : null,
    );
  }
}

/// Global helper for mapping Lucide Icon string names.
class PluginIconRegistry {
  static const _icons = <String, IconData>{
    'terminal': LucideIcons.terminal,
    'sparkles': LucideIcons.sparkles,
    'bot': LucideIcons.bot,
    'brain': LucideIcons.bot,
    'wand': LucideIcons.wand_sparkles,
    'folder': LucideIcons.folder,
    'folder_open': LucideIcons.folder_open,
    'folder_code': LucideIcons.folder_code,
    'folder_git': LucideIcons.folder_git_2,
    'folder_git_2': LucideIcons.folder_git_2,
    'folder_cog': LucideIcons.folder_cog,
    'settings': LucideIcons.settings,
    'file': LucideIcons.file,
    'file_code': LucideIcons.file_code,
    'file_text': LucideIcons.file_text,
    'flame': LucideIcons.flame,
    'fire': LucideIcons.flame,
    'zap': LucideIcons.zap,
    'lightning': LucideIcons.zap,
    'package': LucideIcons.package,
    'rocket': LucideIcons.rocket,
    'heart': LucideIcons.heart,
    'star': LucideIcons.star,
    'globe': LucideIcons.globe,
    'cpu': LucideIcons.cpu,
    'play': LucideIcons.play,
    'check': LucideIcons.check,
    'bug': LucideIcons.bug,
    'hammer': LucideIcons.hammer,
    'wrench': LucideIcons.wrench,
    'palette': LucideIcons.palette,
    'shield': LucideIcons.shield,
    'puzzle': LucideIcons.puzzle,
    'code': LucideIcons.code,
    'braces': LucideIcons.braces,
    'layers': LucideIcons.layers,
    'scissors': LucideIcons.scissors,
    'git_branch': LucideIcons.git_branch,
    'search': LucideIcons.search,
    'database': LucideIcons.database,
    'cloud': LucideIcons.cloud,
    'lock': LucideIcons.lock,
    'key': LucideIcons.key,
    'eye': LucideIcons.eye,
    'bell': LucideIcons.bell,
    'list_todo': LucideIcons.list_todo,
    'corner_down_left': LucideIcons.corner_down_left,
    'clipboard_paste': LucideIcons.clipboard_paste,
    'delete': LucideIcons.delete,
    'arrow_up': LucideIcons.arrow_up,
    'arrow_down': LucideIcons.arrow_down,
    'arrow_left': LucideIcons.arrow_left,
    'arrow_right': LucideIcons.arrow_right,
  };

  static List<String> get availableNames => _icons.keys.toList(growable: false);

  static IconData getIconByName(String name) =>
      _icons[name.toLowerCase().trim()] ?? LucideIcons.puzzle;
}

/// State of installed and active Quantum plugins.
class QuantumPluginState {
  final List<QuantumPlugin> plugins;
  final bool isLoading;
  final String? error;
  final Map<String, String> pluginErrors;
  final int iconVersion;

  const QuantumPluginState({
    this.plugins = const [],
    this.isLoading = false,
    this.error,
    this.pluginErrors = const {},
    this.iconVersion = 0,
  });

  Iterable<QuantumPlugin> get _enabled => plugins.where((p) => p.isEnabled);

  List<CustomTerminalCommand> get activeTerminalCommands =>
      _enabled.expand((p) => p.terminalCommands).toList();

  List<CustomUiButton> get activeCustomButtons =>
      _enabled.expand((p) => p.customButtons).toList();

  List<CustomAiBotPersona> get activeCustomBots =>
      _enabled.expand((p) => p.customBots).toList();

  List<CustomPluginSnippet> get activeSnippets =>
      _enabled.expand((p) => p.snippets).toList();

  List<CustomIdeTab> get activeCustomTabs =>
      _enabled.expand((p) => p.customTabs).toList();

  Set<String> get disabledTabIds {
    final set = <String>{};
    for (final p in _enabled) {
      for (final tab in p.disabledTabs) {
        set.add(tab == 'live_share' ? 'liveShare' : tab);
      }
      if (p.sidebarLayout != null) {
        for (final tab in p.sidebarLayout!.disabledSections) {
          set.add(tab == 'live_share' ? 'liveShare' : tab);
        }
      }
    }
    return set;
  }

  /// Deterministic merge of enabled Terminal UI layout configs.
  /// `ui_layout_custom` always takes final precedence over other plugins.
  TerminalUiLayoutConfig? get terminalLayout {
    final active = _enabled.where((p) => p.terminalLayout != null).toList();
    if (active.isEmpty) return null;

    active.sort((a, b) {
      if (a.id == 'ui_layout_custom') return 1;
      if (b.id == 'ui_layout_custom') return -1;
      return a.id.compareTo(b.id);
    });

    var merged = active.first.terminalLayout!;
    final allDisabled = <String>{...merged.disabledPanelTabs};

    for (final plugin in active.skip(1)) {
      final next = plugin.terminalLayout!;
      allDisabled.addAll(next.disabledPanelTabs);
      merged = TerminalUiLayoutConfig(
        showVirtualKeys: next.showVirtualKeys,
        showActionBar: next.showActionBar,
        isCompact: next.isCompact,
        keyHeight: next.keyHeight,
        keyFontSize: next.keyFontSize,
        keys: next.keys.isNotEmpty ? next.keys : merged.keys,
        panelTabsOrder: next.panelTabsOrder.isNotEmpty
            ? next.panelTabsOrder
            : merged.panelTabsOrder,
        disabledPanelTabs: allDisabled.toList(),
      );
    }
    return merged.copyWith(disabledPanelTabs: allDisabled.toList());
  }

  /// Deterministic merge of enabled Sidebar UI layout configs.
  SidebarUiLayoutConfig? get sidebarLayout {
    final active = _enabled.where((p) => p.sidebarLayout != null).toList();
    if (active.isEmpty) return null;

    active.sort((a, b) {
      if (a.id == 'ui_layout_custom') return 1;
      if (b.id == 'ui_layout_custom') return -1;
      return a.id.compareTo(b.id);
    });

    List<String> order = const [];
    final allDisabled = <String>{};
    for (final plugin in active) {
      final cfg = plugin.sidebarLayout!;
      if (cfg.sectionOrder.isNotEmpty) {
        order = cfg.sectionOrder
            .map((s) => s == 'live_share' ? 'liveShare' : s)
            .toList();
      }
      for (final d in cfg.disabledSections) {
        allDisabled.add(d == 'live_share' ? 'liveShare' : d);
      }
    }
    return SidebarUiLayoutConfig(
      sectionOrder: order,
      disabledSections: allDisabled.toList(),
    );
  }

  BottomNavUiLayoutConfig? get bottomNavLayout {
    final active = _enabled.where((p) => p.bottomNavLayout != null).toList();
    if (active.isEmpty) return null;
    final allDisabled = active
        .expand((p) => p.bottomNavLayout!.disabledButtons)
        .toSet()
        .toList();
    final show = active.every((p) => p.bottomNavLayout!.showBottomNav);
    return active.last.bottomNavLayout!.copyWith(
      showBottomNav: show,
      disabledButtons: allDisabled,
    );
  }

  QuantumPluginState copyWith({
    List<QuantumPlugin>? plugins,
    bool? isLoading,
    String? error,
    Map<String, String>? pluginErrors,
    int? iconVersion,
  }) {
    return QuantumPluginState(
      plugins: plugins ?? this.plugins,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      pluginErrors: pluginErrors ?? this.pluginErrors,
      iconVersion: iconVersion ?? this.iconVersion,
    );
  }
}

/// Service managing discovering, loading, validating, and hot-reloading plugins.
class QuantumPluginService extends StateNotifier<QuantumPluginState> {
  final Ref _ref;
  StreamSubscription<FileSystemEvent>? _wsWatcherSub;
  StreamSubscription<FileSystemEvent>? _globalWatcherSub;
  Timer? _debounceTimer;

  QuantumPluginService(this._ref) : super(const QuantumPluginState()) {
    loadPlugins();
  }

  /// Canonical plugin JSON schema reference used by Roxum AI and docs UI.
  static Map<String, dynamic> get schemaDoc => {
        'storagePath': '<workspace>/.quantum/plugins/<id>.json',
        'globalStoragePath': '~/.quantum/plugins/<id>.json',
        'requiredFields': ['id', 'name'],
        'optionalFields': {
          'version': 'Semver string, e.g. "1.0.0"',
          'description': 'Short human-readable description',
          'author': 'Author name',
          'isEnabled': 'bool (default true)',
          'folderIcons': 'Map<folderName, {icon, color}> (e.g. {"widgets": {"icon": "palette", "color": "#E91E63"}})',
          'fileIcons': 'Map<fileNameOrExt, {icon, color}> (e.g. {".env": {"icon": "shield", "color": "#FFC107"}})',
          'terminalCommands': 'List<{name, command, icon, description}> — chips in Conduit terminal bar',
          'customButtons': 'List<{id, label, icon, action, payload, tooltip}> — Editor top bar & Command Palette. action: "command" | "ai_prompt" | "open_tab" | "snippet"',
          'customBots': 'List<{id, name, avatarIcon, role, description, systemPrompt, initialGreeting}> — selectable Roxum AI personas',
          'snippets': 'List<{prefix, label, body, description, languages}> — Editor autocomplete & Snippets panel',
          'disabledTabs': 'List<sidebarSectionId> — hide sections in Activity Bar',
          'terminalLayout': '{showVirtualKeys, showActionBar, isCompact, keyHeight, keyFontSize, keys: [{id, label, value, row, isEnabled, iconName, tooltip}], panelTabsOrder, disabledPanelTabs}',
          'sidebarLayout': '{sectionOrder, disabledSections}',
        },
        'validPanelTabs': [
          'terminal',
          'run',
          'buildLogs',
          'appLogs',
          'problems',
          'git',
          'debug',
          'deviceMirror',
        ],
        'validSidebarSections': [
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
        ],
        'validIcons': PluginIconRegistry.availableNames,
      };

  @override
  void dispose() {
    _wsWatcherSub?.cancel();
    _globalWatcherSub?.cancel();
    _debounceTimer?.cancel();
    super.dispose();
  }

  String? get _workspacePath => _ref.read(workspaceProvider).currentPath;

  Directory? get _pluginsDirectory {
    final ws = _workspacePath;
    if (ws == null || ws.isEmpty) return null;
    return Directory(p.join(ws, '.quantum', 'plugins'));
  }

  Directory get _globalPluginsDirectory {
    final home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      return Directory(p.join(home, '.quantum', 'plugins'));
    }
    return Directory('/root/.quantum/plugins');
  }

  Directory get _sdcardPluginsDirectory =>
      Directory('/sdcard/QuantumIDE/.quantum/plugins');

  void _setupWatchers(Directory? wsDir) {
    _wsWatcherSub?.cancel();
    _globalWatcherSub?.cancel();

    if (wsDir != null && wsDir.existsSync()) {
      try {
        _wsWatcherSub = wsDir.watch().listen(
          (_) => _onFsEvent(),
          onError: (_) {},
        );
      } catch (_) {}
    }

    try {
      if (_globalPluginsDirectory.existsSync()) {
        _globalWatcherSub = _globalPluginsDirectory.watch().listen(
          (_) => _onFsEvent(),
          onError: (_) {},
        );
      }
    } catch (_) {}
  }

  void _onFsEvent() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      loadPlugins();
    });
  }

  Future<void> _loadPluginsFromDir(
    Directory dir,
    List<QuantumPlugin> loaded,
    Set<String> loadedIds,
    Map<String, String> parseErrors,
  ) async {
    try {
      if (!await dir.exists()) return;
      final files = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      for (final file in files) {
        try {
          final decoded = jsonDecode(await file.readAsString());
          if (decoded is! Map) {
            parseErrors[p.basename(file.path)] =
                'Root JSON value must be an object';
            continue;
          }
          final plugin = QuantumPlugin.fromJson(
            Map<String, dynamic>.from(decoded),
            filePath: file.path,
          );
          if (loadedIds.add(plugin.id)) loaded.add(plugin);
        } catch (e) {
          parseErrors[p.basename(file.path)] = e.toString();
          debugPrint('QuantumPluginService: error parsing ${file.path}: $e');
        }
      }
    } catch (e) {
      debugPrint('QuantumPluginService dir error (${dir.path}): $e');
    }
  }

  /// Reload all plugins from `<workspace>/.quantum/plugins/*.json` and global configs.
  Future<void> loadPlugins() async {
    state = state.copyWith(isLoading: true);
    final pluginsDir = _pluginsDirectory;
    final loaded = <QuantumPlugin>[];
    final loadedIds = <String>{};
    final parseErrors = <String, String>{};

    if (pluginsDir != null) {
      try {
        if (!await pluginsDir.exists()) {
          await pluginsDir.create(recursive: true);
          await _createDefaultStarterPlugin(pluginsDir.path);
        }
      } catch (e) {
        debugPrint('QuantumPluginService workspace error: $e');
      }
      await _loadPluginsFromDir(pluginsDir, loaded, loadedIds, parseErrors);
    }

    await _loadPluginsFromDir(
      _globalPluginsDirectory,
      loaded,
      loadedIds,
      parseErrors,
    );
    await _loadPluginsFromDir(
      _sdcardPluginsDirectory,
      loaded,
      loadedIds,
      parseErrors,
    );

    _updateCustomIconRegistry(loaded);
    state = state.copyWith(
      plugins: loaded,
      isLoading: false,
      pluginErrors: parseErrors,
      iconVersion: state.iconVersion + 1,
    );
    _setupWatchers(pluginsDir);
  }

  /// Toggle plugin enabled status.
  Future<void> togglePlugin(String pluginId, bool enabled) async {
    final idx = state.plugins.indexWhere((p) => p.id == pluginId);
    if (idx == -1) return;

    final updated = state.plugins[idx].copyWith(isEnabled: enabled);
    await savePlugin(updated);
  }

  /// Validate and create or update a plugin from raw JSON (used by Roxum AI tools).
  Future<QuantumPlugin> upsertPluginFromJson(
    Map<String, dynamic> jsonMap, {
    bool global = false,
  }) async {
    final rawId = (jsonMap['id'] as String? ?? '').trim();
    final safeId = rawId
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    if (safeId.isEmpty) {
      throw const FormatException('Plugin "id" is required (e.g. "my_plugin").');
    }
    final name = (jsonMap['name'] as String? ?? '').trim();
    if (name.isEmpty) {
      throw const FormatException('Plugin "name" is required.');
    }

    final normalized = Map<String, dynamic>.from(jsonMap)
      ..['id'] = safeId
      ..['name'] = name;

    final existingIdx = state.plugins.indexWhere((p) => p.id == safeId);
    final existingPath = existingIdx != -1 ? state.plugins[existingIdx].filePath : '';

    final targetDir = global
        ? _globalPluginsDirectory
        : (_pluginsDirectory ?? _globalPluginsDirectory);
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final targetPath = existingPath.isNotEmpty
        ? existingPath
        : p.join(targetDir.path, '$safeId.json');

    final parsed = QuantumPlugin.fromJson(normalized, filePath: targetPath);
    await savePlugin(parsed);
    return parsed;
  }

  /// Save or update a plugin on disk.
  Future<void> savePlugin(QuantumPlugin plugin) async {
    Directory targetDir = _pluginsDirectory ?? _globalPluginsDirectory;

    if (!await targetDir.exists()) {
      try {
        await targetDir.create(recursive: true);
      } catch (_) {
        targetDir = _globalPluginsDirectory;
        if (!await targetDir.exists()) {
          await targetDir.create(recursive: true);
        }
      }
    }

    final targetPath = plugin.filePath.isNotEmpty
        ? plugin.filePath
        : p.join(targetDir.path, '${plugin.id}.json');

    final jsonStr = const JsonEncoder.withIndent('  ').convert(plugin.toJson());
    await File(targetPath).writeAsString(jsonStr);

    final updatedList = List<QuantumPlugin>.from(state.plugins);
    final idx = updatedList.indexWhere((p) => p.id == plugin.id);
    if (idx != -1) {
      updatedList[idx] = plugin.copyWith(filePath: targetPath);
    } else {
      updatedList.add(plugin.copyWith(filePath: targetPath));
    }

    _updateCustomIconRegistry(updatedList);
    state = state.copyWith(
      plugins: updatedList,
      iconVersion: state.iconVersion + 1,
    );
  }

  /// Save unified UI layout configuration plugin (used by visual customizer or Roxum AI).
  Future<void> saveUiLayoutPlugin({
    TerminalUiLayoutConfig? terminalLayout,
    SidebarUiLayoutConfig? sidebarLayout,
    BottomNavUiLayoutConfig? bottomNavLayout,
    String? pluginName,
  }) async {
    const layoutPluginId = 'ui_layout_custom';
    final existingIdx = state.plugins.indexWhere((p) => p.id == layoutPluginId);
    QuantumPlugin targetPlugin;

    if (existingIdx != -1) {
      final existing = state.plugins[existingIdx];
      targetPlugin = existing.copyWith(
        terminalLayout: terminalLayout ?? existing.terminalLayout,
        sidebarLayout: sidebarLayout ?? existing.sidebarLayout,
        bottomNavLayout: bottomNavLayout ?? existing.bottomNavLayout,
      );
    } else {
      targetPlugin = QuantumPlugin(
        id: layoutPluginId,
        name: pluginName ?? 'Кастомная раскладка UI & Кнопки',
        description:
            'Пользовательская конфигурация клавиш Conduit-терминала, вкладок и боковой панели',
        author: 'User & Roxum AI',
        isEnabled: true,
        terminalLayout: terminalLayout,
        sidebarLayout: sidebarLayout,
        bottomNavLayout: bottomNavLayout,
      );
    }

    await savePlugin(targetPlugin);
  }

  /// Delete a plugin file.
  Future<void> deletePlugin(String pluginId) async {
    final idx = state.plugins.indexWhere((p) => p.id == pluginId);
    if (idx == -1) return;

    final plugin = state.plugins[idx];
    if (plugin.filePath.isNotEmpty) {
      final f = File(plugin.filePath);
      if (await f.exists()) {
        await f.delete();
      }
    }

    final updated = List<QuantumPlugin>.from(state.plugins)..removeAt(idx);
    _updateCustomIconRegistry(updated);
    state = state.copyWith(
      plugins: updated,
      iconVersion: state.iconVersion + 1,
    );
  }

  /// Create a sample plugin by template type:
  /// 'icons', 'chatbot', 'terminal', 'tabs', 'buttons', 'snippets', 'ui_layout'.
  Future<QuantumPlugin> createPluginFromTemplate(
    String templateType, {
    String? customName,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    QuantumPlugin newPlugin;

    switch (templateType) {
      case 'ui_layout':
        newPlugin = QuantumPlugin(
          id: 'custom_layout_$timestamp',
          name: customName ?? 'Настраиваемый интерфейс и клавиши',
          description:
              'Пользовательская конфигурация кнопок Conduit-терминала и боковой панели',
          author: 'Разработчик',
          isEnabled: true,
          terminalLayout: const TerminalUiLayoutConfig(
            showVirtualKeys: true,
            showActionBar: true,
            isCompact: false,
            keyHeight: 30.0,
            keyFontSize: 12.0,
          ),
          sidebarLayout: const SidebarUiLayoutConfig(disabledSections: []),
        );
        break;

      case 'icons':
        newPlugin = QuantumPlugin(
          id: 'custom_icons_$timestamp',
          name: customName ?? 'Моя тема иконок папок и файлов',
          description:
              'Кастомные иконки для папок controllers, models, widgets, services и файлов .env/.config',
          author: 'Разработчик',
          isEnabled: true,
          folderIcons: const {
            'controllers': CustomIconDef(iconName: 'zap', colorHex: '#FF9800'),
            'models': CustomIconDef(iconName: 'package', colorHex: '#00BCD4'),
            'widgets': CustomIconDef(iconName: 'palette', colorHex: '#E91E63'),
            'services': CustomIconDef(iconName: 'cpu', colorHex: '#4CAF50'),
            'bloc': CustomIconDef(iconName: 'flame', colorHex: '#9C27B0'),
          },
          fileIcons: const {
            '.config': CustomIconDef(iconName: 'settings', colorHex: '#607D8B'),
            '.env': CustomIconDef(iconName: 'shield', colorHex: '#FFC107'),
          },
        );
        break;

      case 'chatbot':
        newPlugin = QuantumPlugin(
          id: 'flutter_mentor_$timestamp',
          name: customName ?? 'Flutter Senior Ментор',
          description:
              'Персональный ИИ-ментор по Flutter, Riverpod и Clean Architecture в чате Roxum',
          author: 'Разработчик',
          isEnabled: true,
          customBots: const [
            CustomAiBotPersona(
              id: 'flutter_mentor',
              name: 'Flutter Senior Ментор',
              avatarIcon: 'brain',
              role: 'Senior Flutter Architect',
              description:
                  'Консультирует по виджетам, Riverpod, архитектуре и оптимизации FPS',
              systemPrompt:
                  'Ты — Senior Flutter инженер с 8 годами опыта. Всегда объясняй архитектуру лаконично, предлагай лучшие практики Riverpod, const конструкторы, минимизацию rebuild и чистый код на русском языке.',
              initialGreeting:
                  'Привет! Я твой персональный Flutter Ментор. Задай вопрос по коду или архитектуре!',
            ),
          ],
        );
        break;

      case 'terminal':
        newPlugin = QuantumPlugin(
          id: 'dev_shortcuts_$timestamp',
          name: customName ?? 'Быстрые команды Flutter & Git',
          description:
              'Кнопки быстрого запуска в Conduit-терминале: pub get, build runner, format, clean',
          author: 'Разработчик',
          isEnabled: true,
          terminalCommands: const [
            CustomTerminalCommand(
              name: 'Pub Get',
              command: 'flutter pub get',
              iconName: 'package',
              description: 'Обновить зависимости проекта',
            ),
            CustomTerminalCommand(
              name: 'Build Runner',
              command:
                  'dart run build_runner build --delete-conflicting-outputs',
              iconName: 'hammer',
              description: 'Кодогенерация Freezed / JsonSerializable',
            ),
            CustomTerminalCommand(
              name: 'Dart Format',
              command: 'dart format lib/',
              iconName: 'sparkles',
              description: 'Автоформатирование всех файлов в lib/',
            ),
            CustomTerminalCommand(
              name: 'Flutter Clean',
              command: 'flutter clean && flutter pub get',
              iconName: 'flame',
              description: 'Очистить кэш сборки',
            ),
          ],
        );
        break;

      case 'snippets':
        newPlugin = QuantumPlugin(
          id: 'custom_snippets_$timestamp',
          name: customName ?? 'Свои сниппеты кода',
          description:
              'Пользовательские шаблоны кода для автодополнения и панели Snippets',
          author: 'Разработчик',
          isEnabled: true,
          snippets: const [
            CustomPluginSnippet(
              prefix: 'qcard',
              label: 'Quantum M3 Card',
              description: 'Стилизованная Material 3 карточка',
              languages: ['dart'],
              body:
                  'Container(\n'
                  '  padding: const EdgeInsets.all(16),\n'
                  '  decoration: BoxDecoration(\n'
                  '    color: Theme.of(context).colorScheme.surfaceContainerLow,\n'
                  '    borderRadius: BorderRadius.circular(16),\n'
                  '    border: Border.all(\n'
                  '      color: Theme.of(context).colorScheme.outlineVariant,\n'
                  '    ),\n'
                  '  ),\n'
                  '  child: const SizedBox(),\n'
                  ')',
            ),
            CustomPluginSnippet(
              prefix: 'qprov',
              label: 'Riverpod StateProvider',
              description: 'Быстрый StateProvider',
              languages: ['dart'],
              body:
                  'final myValueProvider = StateProvider<String>((ref) => \'\');',
            ),
          ],
        );
        break;

      case 'tabs':
        newPlugin = QuantumPlugin(
          id: 'minimal_ui_$timestamp',
          name: customName ?? 'Минималистичный интерфейс',
          description:
              'Скрывает редко используемые разделы боковой панели для чистого фокуса',
          author: 'Разработчик',
          isEnabled: true,
          disabledTabs: const ['disk', 'liveShare'],
        );
        break;

      case 'buttons':
      default:
        newPlugin = QuantumPlugin(
          id: 'custom_actions_$timestamp',
          name: customName ?? 'Кнопки быстрых действий',
          description:
              'Добавляет кнопки быстрых действий в верхнюю панель редактора и Command Palette',
          author: 'Разработчик',
          isEnabled: true,
          customButtons: const [
            CustomUiButton(
              id: 'btn_format',
              label: 'Форматировать',
              iconName: 'sparkles',
              action: 'command',
              payload: 'dart format lib/',
              tooltip: 'Форматировать весь код (dart format)',
            ),
            CustomUiButton(
              id: 'btn_ai_review',
              label: 'AI Ревью',
              iconName: 'bot',
              action: 'ai_prompt',
              payload:
                  'Сделай краткое код-ревью открытого файла: найди баги, утечки памяти и предложи улучшения.',
              tooltip: 'Провести быстрый аудит открытого файла в Roxum',
            ),
          ],
        );
        break;
    }

    await savePlugin(newPlugin);
    return newPlugin;
  }

  Future<void> _createDefaultStarterPlugin(String pluginsDirPath) async {
    final samplePath = p.join(pluginsDirPath, 'starter_plugin.json');
    if (await File(samplePath).exists()) return;

    const starter = QuantumPlugin(
      id: 'quantum_starter_plugin',
      name: 'Quantum Starter Plugin',
      version: '1.1.0',
      description:
          'Стартовый плагин: кастомные иконки папок, быстрые команды терминала, AI-персона и кнопка форматирования',
      author: 'QuantumIDE Team',
      isEnabled: true,
      folderIcons: {
        'controllers': CustomIconDef(iconName: 'zap', colorHex: '#FF9800'),
        'models': CustomIconDef(iconName: 'package', colorHex: '#00BCD4'),
        'widgets': CustomIconDef(iconName: 'palette', colorHex: '#E91E63'),
      },
      terminalCommands: [
        CustomTerminalCommand(
          name: 'Pub Get',
          command: 'flutter pub get',
          iconName: 'package',
          description: 'Загрузить зависимости',
        ),
        CustomTerminalCommand(
          name: 'Format Code',
          command: 'dart format lib/',
          iconName: 'sparkles',
          description: 'Форматировать код',
        ),
      ],
      customBots: [
        CustomAiBotPersona(
          id: 'flutter_assistant',
          name: 'Flutter Эксперт',
          avatarIcon: 'brain',
          role: 'Flutter Expert',
          description: 'Помогает писать чистый и производительный Flutter-код',
          systemPrompt:
              'Ты — профессиональный Flutter инженер. Пиши лаконичный, оптимизированный код с const конструкторами и Material 3 токенами.',
        ),
      ],
      customButtons: [
        CustomUiButton(
          id: 'btn_quick_format',
          label: 'Format',
          iconName: 'sparkles',
          action: 'command',
          payload: 'dart format lib/',
          tooltip: 'Автоформатирование кода (dart format lib/)',
        ),
      ],
    );

    final jsonStr = const JsonEncoder.withIndent('  ').convert(starter.toJson());
    await File(samplePath).writeAsString(jsonStr);
  }

  void _updateCustomIconRegistry([List<QuantumPlugin>? pluginsList]) {
    final source = pluginsList ?? state.plugins;
    final activeFolders = <String, CustomIconDef>{};
    final activeFiles = <String, CustomIconDef>{};

    for (final plugin in source.where((p) => p.isEnabled)) {
      plugin.folderIcons.forEach((k, v) {
        activeFolders[k.toLowerCase()] = v;
      });
      plugin.fileIcons.forEach((k, v) {
        activeFiles[k.toLowerCase()] = v;
      });
    }

    CustomIconResolver.registeredFolderIcons = activeFolders;
    CustomIconResolver.registeredFileIcons = activeFiles;
  }

  List<CustomTerminalCommand> get activeTerminalCommands =>
      state.activeTerminalCommands;

  List<CustomUiButton> get activeCustomButtons => state.activeCustomButtons;

  List<CustomAiBotPersona> get activeCustomBots => state.activeCustomBots;

  List<CustomPluginSnippet> get activeSnippets => state.activeSnippets;

  Set<String> get disabledTabIds => state.disabledTabIds;

  // ── Sandboxed WASM Plugin Runtime (Rust `wasmi`) ──────────────────────────

  /// Lists `.wasm` native plugin binaries inside `<workspace>/.quantum/plugins/`.
  Future<List<String>> listWasmPlugins() async {
    final ws = _ref.read(workspaceProvider).currentPath;
    if (ws == null || ws.isEmpty) return const [];
    final dir = Directory(p.join(ws, '.quantum', 'plugins'));
    if (!await dir.exists()) return const [];
    final found = <String>[];
    await for (final ent in dir.list(followLinks: false)) {
      if (ent is File && ent.path.toLowerCase().endsWith('.wasm')) {
        found.add(ent.path);
      }
    }
    found.sort();
    return found;
  }

  /// Validates and inspects exports/imports of a `.wasm` plugin module in Rust.
  Future<QcWasmInspectResult?> inspectWasmPlugin(String wasmPath) {
    return QuantumCoreBridge.instance.wasmInspect(wasmPath);
  }

  /// Executes an exported function in a sandboxed `.wasm` plugin with strict
  /// instruction fuel metering via Rust `wasmi`.
  Future<QcWasmExecResult?> executeWasmPlugin({
    required String wasmPath,
    required String function,
    String inputJson = '',
    List<int> argsI32 = const [],
    int maxFuel = 10000000,
  }) {
    return QuantumCoreBridge.instance.wasmExec(
      wasmPath: wasmPath,
      function: function,
      inputJson: inputJson,
      argsI32: argsI32,
      maxFuel: maxFuel,
    );
  }
}

/// Static resolver used by FileIconHelper to query user custom icons.
class CustomIconResolver {
  static Map<String, CustomIconDef> registeredFolderIcons = {};
  static Map<String, CustomIconDef> registeredFileIcons = {};

  static FileIconInfo? resolveFolderIcon(String name, bool isExpanded) {
    if (registeredFolderIcons.isEmpty) return null;
    final lower = name.toLowerCase();
    final segment = lower.contains('/') ? lower.split('/').last : lower;

    final def = registeredFolderIcons[lower] ?? registeredFolderIcons[segment];
    if (def != null) {
      // Preserve custom icon glyph even when expanded (only use folder_open if icon is 'folder')
      final icon = isExpanded && def.iconName.toLowerCase() == 'folder'
          ? LucideIcons.folder_open
          : def.icon;
      return FileIconInfo(icon, def.color);
    }
    return null;
  }

  static FileIconInfo? resolveFileIcon(String name) {
    if (registeredFileIcons.isEmpty) return null;
    final lower = name.toLowerCase();

    final exact = registeredFileIcons[lower];
    if (exact != null) {
      return FileIconInfo(exact.icon, exact.color);
    }
    for (final entry in registeredFileIcons.entries) {
      final key = entry.key.toLowerCase();
      if (key.startsWith('.') && lower.endsWith(key)) {
        return FileIconInfo(entry.value.icon, entry.value.color);
      }
    }
    return null;
  }
}

final quantumPluginServiceProvider =
    StateNotifierProvider<QuantumPluginService, QuantumPluginState>((ref) {
  final service = QuantumPluginService(ref);
  ref.listen<WorkspaceState>(workspaceProvider, (prev, next) {
    if (prev?.currentPath != next.currentPath) {
      service.loadPlugins();
    }
  });
  return service;
});

import 'package:quantum_ide/features/editor/utils/forge_controller_ext.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/core/services/symbol_indexer_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/core/utils/file_icon_helper.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';
import 'package:quantum_ide/core/services/project_service.dart';
import 'package:go_router/go_router.dart';
import 'package:quantum_ide/core/services/quantum_plugin_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/features/local_models/ui/ai_cluster_screen.dart';
import 'package:quantum_ide/features/settings/ui/local_models_screen.dart';
import 'package:quantum_ide/features/terminal/presentation/notifiers/terminal_tabs_notifier.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/code_find_panel.dart';

enum SwitcherMode { files, symbols, commands }

class IDECommand {
  final String title;
  final String description;
  final IconData icon;
  final Color iconColor;
  final VoidCallback action;

  const IDECommand({
    required this.title,
    required this.description,
    required this.icon,
    required this.iconColor,
    required this.action,
  });
}

class QuickSwitcherDialog extends ConsumerStatefulWidget {
  final SwitcherMode initialMode;
  const QuickSwitcherDialog({
    super.key,
    this.initialMode = SwitcherMode.files,
  });

  static void show(BuildContext context, {SwitcherMode initialMode = SwitcherMode.files}) {
    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => QuickSwitcherDialog(initialMode: initialMode),
    );
  }

  @override
  ConsumerState<QuickSwitcherDialog> createState() => _QuickSwitcherDialogState();
}

class _QuickSwitcherDialogState extends ConsumerState<QuickSwitcherDialog> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _inputFocus = FocusNode();
  final FocusNode _keyboardFocus = FocusNode();
  
  SwitcherMode _mode = SwitcherMode.files;
  List<dynamic> _results = [];
  int _selectedIndex = 0;
  int _searchGeneration = 0;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    if (_mode == SwitcherMode.commands) {
      _controller.text = '>';
    }
    _controller.addListener(_onSearchChanged);
    _inputFocus.requestFocus();
    
    // Initial results loading
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateResults();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _inputFocus.dispose();
    _keyboardFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final text = _controller.text;
    SwitcherMode newMode = _mode;
    
    if (text.startsWith('>')) {
      newMode = SwitcherMode.commands;
    } else if (text.startsWith('#')) {
      newMode = SwitcherMode.symbols;
    } else {
      newMode = SwitcherMode.files;
    }

    if (newMode != _mode) {
      setState(() {
        _mode = newMode;
        _selectedIndex = 0;
      });
    }

    _updateResults();
  }

  List<IDECommand> _getCommandsList(BuildContext context) {
    final settings = ref.read(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final editorState = ref.read(editorProvider);
    final editorNotifier = ref.read(editorProvider.notifier);
    final allProjects = ref.read(projectServiceProvider);
    final workspacePath = ref.read(workspaceProvider).currentPath;
    
    final currentProjectIndex = allProjects.indexWhere((p) => p.path == workspacePath);
    final currentProject = currentProjectIndex != -1 ? allProjects[currentProjectIndex] : null;
    
    final panelNotifier = ref.read(panelProvider.notifier);
    final hasActiveFile = editorState.openFiles.isNotEmpty &&
        editorState.activeTabIndex >= 0 &&
        editorState.activeTabIndex < editorState.openFiles.length;


    return [
      IDECommand(
        title: AppLocalizations.of(context)!.uiSaveFiledbfef,
        description: AppLocalizations.of(context)!.uiSaveCurrentActiveFileChangesTod8990,
        icon: LucideIcons.save,
        iconColor: Colors.blueAccent,
        action: () {
          if (hasActiveFile) {
            editorNotifier.saveFile(editorState.activeTabIndex);
          }
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiFormatDocument1a258,
        description: AppLocalizations.of(context)!.uiFormatCodeInTheCurrentActiveb5bb7,
        icon: LucideIcons.file_code,
        iconColor: Colors.cyanAccent,
        action: () {
          if (hasActiveFile) {
            editorNotifier.formatActiveFile();
          }
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiToggleWordWrap7d3fb,
        description: AppLocalizations.of(context)!.uiToggleLineWrappingInTheEditor56e99,
        icon: LucideIcons.code,
        iconColor: Colors.tealAccent,
        action: () {
          settingsNotifier.setWordWrap(!settings.wordWrap);
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiToggleLineNumbers5e54e,
        description: AppLocalizations.of(context)!.uiShowOrHideEditorLineNumbers4cb24,
        icon: LucideIcons.list_ordered,
        iconColor: Colors.amberAccent,
        action: () {
          settingsNotifier.setLineNumbers(!settings.lineNumbers);
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiToggleMinimap38a12,
        description: AppLocalizations.of(context)!.uiShowOrHideTheVisualEditor8467e,
        icon: LucideIcons.map,
        iconColor: Colors.purpleAccent,
        action: () {
          settingsNotifier.setMinimap(!settings.minimap);
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiToggleFormatOnSave7f677,
        description: AppLocalizations.of(context)!.uiAutomaticallyFormatFilesWheneverTheyAre74794,
        icon: LucideIcons.circle_check_big,
        iconColor: Colors.greenAccent,
        action: () {
          settingsNotifier.setFormatOnSave(!settings.formatOnSave);
        },
      ),
      if (currentProject != null) ...[
        IDECommand(
          title: AppLocalizations.of(context)!.uiRunProject29d45,
          description: AppLocalizations.of(context)!.uiBuildAndRunTheCurrentFlutter2f5f7,
          icon: LucideIcons.play,
          iconColor: Colors.lightGreenAccent,
          action: () {
            ref.read(projectServiceProvider.notifier).runProject(currentProject);
            panelNotifier.selectTab(PanelTab.terminal);
            panelNotifier.openPanel();
          },
        ),
      ],
      IDECommand(
        title: AppLocalizations.of(context)!.uiStopRunningProjecta1132,
        description: AppLocalizations.of(context)!.uiStopTheCurrentlyRunningProjectProcess066a2,
        icon: LucideIcons.square,
        iconColor: Colors.redAccent,
        action: () {
          ref.read(terminalTabsProvider.notifier).sendCommand('', interrupt: true);
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiOpenSettingsb138c,
        description: AppLocalizations.of(context)!.uiGoToTheGlobalApplicationSettingsd5510,
        icon: LucideIcons.settings,
        iconColor: Colors.grey,
        action: () {
          context.push('/settings');
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiShowTerminalPanel131cb,
        description: AppLocalizations.of(context)!.uiOpenTheBottomPanelWithThe2724a,
        icon: LucideIcons.terminal,
        iconColor: Colors.blue,
        action: () {
          panelNotifier.selectTab(PanelTab.terminal);
          panelNotifier.openPanel();
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiCloseCurrentEditorTab12f57,
        description: AppLocalizations.of(context)!.uiCloseTheActiveFileAndTab26f3a,
        icon: LucideIcons.x,
        iconColor: Colors.orangeAccent,
        action: () {
          if (hasActiveFile) {
            editorNotifier.closeTab(editorState.activeTabIndex);
          }
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiToggleThemeMode537f5,
        description: AppLocalizations.of(context)!.uiSwitchBetweenLightAndDarkVisual03aec,
        icon: LucideIcons.sun,
        iconColor: Colors.yellowAccent,
        action: () {
          settingsNotifier.setThemeMode(settings.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiFindAndReplace06715,
        description: AppLocalizations.of(context)!.uiOpenFindAndReplacePanelCtrl64b41,
        icon: LucideIcons.replace,
        iconColor: Colors.cyanAccent,
        action: () {
          final finder = ref.read(activeFindControllerProvider);
          finder?.isReplaceMode = true;
          finder?.isActive = true;
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiFindInFile1eeed,
        description: AppLocalizations.of(context)!.uiOpenFindPanelCtrlF7e5fe,
        icon: LucideIcons.search,
        iconColor: Colors.cyanAccent,
        action: () {
          final finder = ref.read(activeFindControllerProvider);
          finder?.isReplaceMode = false;
          finder?.isActive = true;
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiCutLine15cab,
        description: AppLocalizations.of(context)!.uiCutTheCurrentLine334fa,
        icon: LucideIcons.scissors,
        iconColor: Colors.redAccent,
        action: () {
          if (hasActiveFile) {
            editorState.openFiles[editorState.activeTabIndex].controller.cut();
          }
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiDuplicateLineaa8ff,
        description: AppLocalizations.of(context)!.uiDuplicateTheCurrentLineBelowd1f09,
        icon: LucideIcons.copy,
        iconColor: Colors.blueAccent,
        action: () {
          if (hasActiveFile) {
            editorState.openFiles[editorState.activeTabIndex].controller.duplicateLine();
          }
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiDeleteLine7f02d,
        description: AppLocalizations.of(context)!.uiDeleteTheCurrentLinef4b3a,
        icon: LucideIcons.trash_2,
        iconColor: Colors.redAccent,
        action: () {
          if (hasActiveFile) {
            editorState.openFiles[editorState.activeTabIndex].controller.deleteLine();
          }
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiMoveLineUpc6ad9,
        description: AppLocalizations.of(context)!.uiMoveTheCurrentLineUpceaab,
        icon: LucideIcons.arrow_up,
        iconColor: Colors.greenAccent,
        action: () {
          if (hasActiveFile) {
            editorState.openFiles[editorState.activeTabIndex].controller.moveLineUp();
          }
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiMoveLineDown01fee,
        description: AppLocalizations.of(context)!.uiMoveTheCurrentLineDownd3235,
        icon: LucideIcons.arrow_down,
        iconColor: Colors.greenAccent,
        action: () {
          if (hasActiveFile) {
            editorState.openFiles[editorState.activeTabIndex].controller.moveLineDown();
          }
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiSelectAll4a529,
        description: AppLocalizations.of(context)!.uiSelectAllTextInFileaa7c5,
        icon: LucideIcons.lasso_select,
        iconColor: Colors.purpleAccent,
        action: () {
          if (hasActiveFile) {
            editorState.openFiles[editorState.activeTabIndex].controller.selectAll();
          }
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiMultiCursorAllOccurrences883f5,
        description: AppLocalizations.of(context)!.uiAddCursorToAllOccurrencesOf9f787,
        icon: LucideIcons.mouse_pointer_click,
        iconColor: Colors.cyanAccent,
        action: () {
          if (hasActiveFile) {
            final ctrl = editorState.openFiles[editorState.activeTabIndex].controller;
            ctrl.selectAll();
          }
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiFoldAll650bc,
        description: AppLocalizations.of(context)!.uiFoldAllCodeBlocksInFile82e26,
        icon: LucideIcons.minimize_2,
        iconColor: Colors.tealAccent,
        action: () {
          if (hasActiveFile) {
            editorState.openFiles[editorState.activeTabIndex].controller.foldAll();
          }
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiUnfoldAllfc26c,
        description: AppLocalizations.of(context)!.uiUnfoldAllFoldedCodeBlocks6a4c5,
        icon: LucideIcons.maximize_2,
        iconColor: Colors.tealAccent,
        action: () {
          if (hasActiveFile) {
            editorState.openFiles[editorState.activeTabIndex].controller.unfoldAll();
          }
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiRunTests052c8,
        description: AppLocalizations.of(context)!.uiRunTestsForTheCurrentProjectefe70,
        icon: LucideIcons.flask_conical,
        iconColor: Colors.greenAccent,
        action: () {
          if (currentProject != null) {
            ref.read(projectServiceProvider.notifier).runProject(currentProject);
            panelNotifier.selectTab(PanelTab.terminal);
          }
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiClearTerminal9f2c2,
        description: AppLocalizations.of(context)!.uiClearTerminalOutput33d3e,
        icon: LucideIcons.eraser,
        iconColor: Colors.grey,
        action: () {
          ref.read(terminalTabsProvider.notifier).sendCommand('clear');
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiTogglePanele75e6,
        description: AppLocalizations.of(context)!.uiHideShowBottomPanel99368,
        icon: LucideIcons.maximize,
        iconColor: Colors.purpleAccent,
        action: () {
          panelNotifier.toggle();
        },
      ),
      IDECommand(
        title: AppLocalizations.of(context)!.uiShowProblems5f204,
        description: AppLocalizations.of(context)!.uiOpenProblemsPanelErrorsAndWarningse89fc,
        icon: LucideIcons.circle_alert,
        iconColor: Colors.redAccent,
        action: () {
          panelNotifier.selectTab(PanelTab.problems);
        },
      ),
      IDECommand(
        title: 'AI-Кластер (мульти-телефон RPC / Linux сервер)',
        description: 'Объединить CPU/GPU/RAM нескольких телефонов для 14B–32B и Vision ИИ',
        icon: LucideIcons.network,
        iconColor: const Color(0xFF8B5CF6),
        action: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const AiClusterScreen()),
          );
        },
      ),
      IDECommand(
        title: 'Локальные GGUF / Vision модели (Offline AI)',
        description: 'Скачать Qwen2.5-Coder (0.5B–32B), DeepSeek-R1, Qwen2.5-VL',
        icon: LucideIcons.cpu,
        iconColor: Colors.cyanAccent,
        action: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const LocalModelsScreen()),
          );
        },
      ),
      IDECommand(
        title: 'REST API Client',
        description: 'Тестирование HTTP / REST / GraphQL запросов прямо в IDE',
        icon: LucideIcons.send,
        iconColor: Colors.orangeAccent,
        action: () => context.push('/rest-client'),
      ),
      IDECommand(
        title: 'SQLite Database Viewer',
        description: 'Просмотр и SQL-запросы к локальным базам данных проекта',
        icon: LucideIcons.database,
        iconColor: const Color(0xFF10B981),
        action: () => context.push('/database-viewer'),
      ),
      IDECommand(
        title: 'SFTP / SSH Explorer',
        description: 'Удалённые серверы и файловый менеджер SFTP',
        icon: LucideIcons.globe,
        iconColor: Colors.amberAccent,
        action: () => context.push('/sftp-explorer'),
      ),
      IDECommand(
        title: 'Servers & Local Services',
        description: 'Управление локальными веб-серверами и туннелями',
        icon: LucideIcons.server,
        iconColor: Colors.redAccent,
        action: () => context.push('/servers'),
      ),
      IDECommand(
        title: 'DevTools & Utilities',
        description: 'Инструменты разработчика: JSON, Base64, Regex, JWT, Цвета',
        icon: LucideIcons.wrench,
        iconColor: Colors.cyanAccent,
        action: () => context.push('/devtools'),
      ),
      IDECommand(
        title: 'Network Inspector',
        description: 'Перехват и просмотр сетевых HTTP-запросов',
        icon: LucideIcons.activity,
        iconColor: Colors.lightBlueAccent,
        action: () => context.push('/network-inspector'),
      ),
      IDECommand(
        title: 'Release Studio',
        description: 'Подпись APK/AAB, keystore, чеклист и выпуск релизов',
        icon: LucideIcons.rocket,
        iconColor: Colors.pinkAccent,
        action: () => context.push('/release-studio'),
      ),
      IDECommand(
        title: 'Asset Studio',
        description: 'Генерация иконок приложения и ассетов проекта',
        icon: LucideIcons.palette,
        iconColor: Colors.tealAccent,
        action: () => context.push('/asset-studio'),
      ),
      IDECommand(
        title: 'Services & Env Hub',
        description: 'Управление переменными окружения (.env) и сервисами',
        icon: LucideIcons.layers,
        iconColor: Colors.indigoAccent,
        action: () => context.push('/services-hub'),
      ),
      IDECommand(
        title: 'PocketStrike AI Workstation',
        description: 'Автономный чат, галерея, память Hermes, Telegram-ретранслятор и cron',
        icon: LucideIcons.sparkles,
        iconColor: const Color(0xFFA78BFA),
        action: () => context.push('/pocketstrike'),
      ),
      for (final btn in ref.read(quantumPluginServiceProvider).activeCustomButtons)
        IDECommand(
          title: 'Plugin: ${btn.label}',
          description: btn.tooltip.isNotEmpty ? btn.tooltip : btn.payload,
          icon: btn.icon,
          iconColor: Theme.of(context).colorScheme.primary,
          action: () {
            if (btn.action == 'ai_prompt' && btn.payload.isNotEmpty) {
              ref.read(rightAiPanelOpenProvider.notifier).state = true;
              ref.read(roxumChatProvider.notifier).sendPrompt(btn.payload);
            } else if (btn.action == 'command' && btn.payload.isNotEmpty) {
              ref.read(terminalTabsProvider.notifier).sendCommand(btn.payload);
              panelNotifier.selectTab(PanelTab.terminal);
              panelNotifier.openPanel();
            } else if (btn.action == 'snippet' && btn.payload.isNotEmpty && hasActiveFile) {
              editorState.openFiles[editorState.activeTabIndex].controller
                  .replaceSelection(btn.payload);
            }
          },
        ),
      for (final cmd in ref.read(quantumPluginServiceProvider).activeTerminalCommands)
        IDECommand(
          title: 'Terminal: ${cmd.name}',
          description: cmd.description.isNotEmpty ? cmd.description : cmd.command,
          icon: cmd.icon,
          iconColor: const Color(0xFF10B981),
          action: () {
            if (cmd.command.isNotEmpty) {
              ref.read(terminalTabsProvider.notifier).sendCommand(cmd.command);
              panelNotifier.selectTab(PanelTab.terminal);
              panelNotifier.openPanel();
            }
          },
        ),
    ];
  }

  Future<void> _updateResults() async {
    final text = _controller.text;
    final gen = ++_searchGeneration;

    List<dynamic> nextResults = const [];
    if (_mode == SwitcherMode.files) {
      final indexer = ref.read(symbolIndexerProvider.notifier);
      nextResults = await indexer.searchFilesFuzzy(text);
    } else if (_mode == SwitcherMode.symbols) {
      final query = text.startsWith('#') ? text.substring(1) : text;
      final indexer = ref.read(symbolIndexerProvider.notifier);
      nextResults = await indexer.searchSymbolsFuzzy(query);
    } else if (_mode == SwitcherMode.commands) {
      final query = text.startsWith('>') ? text.substring(1).trim() : text.trim();
      final allCommands = _getCommandsList(context);
      if (query.isEmpty) {
        nextResults = allCommands;
      } else {
        final q = query.toLowerCase();
        nextResults = allCommands.where((cmd) {
          return cmd.title.toLowerCase().contains(q) ||
              cmd.description.toLowerCase().contains(q);
        }).toList();
      }
    }

    if (!mounted || gen != _searchGeneration) return;
    setState(() {
      _results = nextResults;
      if (_selectedIndex >= _results.length) {
        _selectedIndex = 0;
      }
    });
  }

  void _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent) return;

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      if (_results.isNotEmpty) {
        setState(() {
          _selectedIndex = (_selectedIndex + 1) % _results.length;
        });
        _scrollToSelected();
      }
    } else if (key == LogicalKeyboardKey.arrowUp) {
      if (_results.isNotEmpty) {
        setState(() {
          _selectedIndex = (_selectedIndex - 1 + _results.length) % _results.length;
        });
        _scrollToSelected();
      }
    } else if (key == LogicalKeyboardKey.enter) {
      _openSelected();
    } else if (key == LogicalKeyboardKey.escape) {
      Navigator.pop(context);
    }
  }

  void _scrollToSelected() {
    if (!_scrollController.hasClients) return;
    const itemHeight = 44.0;
    final viewHeight = _scrollController.position.viewportDimension;
    final targetOffset = _selectedIndex * itemHeight;

    if (targetOffset < _scrollController.offset) {
      _scrollController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
      );
    } else if (targetOffset + itemHeight > _scrollController.offset + viewHeight) {
      _scrollController.animateTo(
        targetOffset + itemHeight - viewHeight,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
      );
    }
  }

  void _openSelected() {
    if (_results.isEmpty || _selectedIndex >= _results.length) return;
    final item = _results[_selectedIndex];
    
    Navigator.pop(context);
    
    if (_mode == SwitcherMode.files) {
      final String path = item as String;
      ref.read(editorProvider.notifier).openFile(path);
    } else if (_mode == SwitcherMode.symbols) {
      final IndexSymbol symbol = item as IndexSymbol;
      ref.read(editorProvider.notifier).openFile(
        symbol.filePath,
        line: symbol.lineNumber - 1,
        column: 0,
      );
    } else if (_mode == SwitcherMode.commands) {
      final IDECommand cmd = item as IDECommand;
      cmd.action();
    }
  }

  @override
  Widget build(BuildContext context) {
    final workspaceRoot = ref.watch(workspaceProvider).currentPath ?? '';
    final l10n = AppLocalizations.of(context)!;

    return KeyboardListener(
      focusNode: _keyboardFocus,
      onKeyEvent: _handleKey,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 48),
        child: Container(
          width: MediaQuery.sizeOf(context).width * 0.9,
          constraints: BoxConstraints(
            maxWidth: 500,
            maxHeight: MediaQuery.sizeOf(context).height * 0.6,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF1E2230).withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 0.8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 16,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Search Input Section
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: TextField(
                  controller: _controller,
                  focusNode: _inputFocus,
                  style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    prefixIcon: ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [Colors.purpleAccent, Colors.cyanAccent],
                      ).createShader(bounds),
                      child: Icon(
                        _mode == SwitcherMode.files 
                            ? LucideIcons.search 
                            : (_mode == SwitcherMode.symbols ? LucideIcons.list : LucideIcons.terminal),
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    suffixIcon: _controller.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(LucideIcons.x, size: 14, color: Colors.white30),
                            onPressed: () => _controller.clear(),
                          )
                        : null,
                    hintText: _mode == SwitcherMode.files
                        ? l10n.searchFilesHint
                        : (_mode == SwitcherMode.symbols 
                            ? l10n.searchSymbolsHint 
                            : (AppLocalizations.of(context)!.uiTypeACommandc4b0f)),
                    hintStyle: GoogleFonts.inter(color: Colors.white24, fontSize: 12),
                    filled: true,
                    fillColor: Colors.black26,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFFF3C3C), width: 1),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
                    ),
                  ),
                ),
              ),
              const Divider(color: Colors.white10, height: 1),
              
              // Mode Indicator & Stats
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(
                  children: [
                    Text(
                      _mode == SwitcherMode.files
                          ? l10n.modeFiles
                          : (_mode == SwitcherMode.symbols 
                              ? l10n.modeSymbols 
                              : (AppLocalizations.of(context)!.uiCommandsafff5)),
                      style: GoogleFonts.inter(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: _mode == SwitcherMode.files 
                            ? Colors.cyanAccent 
                            : (_mode == SwitcherMode.symbols ? Colors.purpleAccent : Colors.greenAccent),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      l10n.resultsCount(_results.length),
                      style: GoogleFonts.inter(fontSize: 8.5, color: Colors.white30),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white10, height: 1),

              // Search Results List
              Expanded(
                child: _results.isEmpty
                    ? Center(
                        child: Text(
                          l10n.noResults,
                          style: GoogleFonts.inter(color: Colors.white24, fontSize: 12),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        itemCount: _results.length,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemBuilder: (context, index) {
                          final isSelected = index == _selectedIndex;
                          final item = _results[index];
                          
                          Widget icon;
                          String title;
                          String subtitle;

                          if (_mode == SwitcherMode.files) {
                            final filePath = item as String;
                            final fileName = p.basename(filePath);
                            final iconInfo = FileIconHelper.getIconInfo(fileName, false);
                            
                            icon = Icon(iconInfo.icon, size: 14, color: iconInfo.color);
                            title = fileName;
                            subtitle = workspaceRoot.isNotEmpty && filePath.startsWith(workspaceRoot)
                                ? p.relative(filePath, from: workspaceRoot)
                                : filePath;
                          } else if (_mode == SwitcherMode.symbols) {
                            final symbol = item as IndexSymbol;
                            
                            IconData symIcon;
                            Color symColor;
                            switch (symbol.type) {
                              case 'class':
                                symIcon = LucideIcons.box;
                                symColor = Colors.blueAccent;
                                break;
                              case 'method':
                                symIcon = LucideIcons.braces;
                                symColor = Colors.purpleAccent;
                                break;
                              default:
                                symIcon = LucideIcons.key;
                                symColor = Colors.amberAccent;
                            }
                            
                            icon = Icon(symIcon, size: 14, color: symColor);
                            title = symbol.name;
                            
                            final relPath = workspaceRoot.isNotEmpty && symbol.filePath.startsWith(workspaceRoot)
                                ? p.relative(symbol.filePath, from: workspaceRoot)
                                : symbol.filePath;
                            subtitle = '$relPath : L${symbol.lineNumber}';
                          } else {
                            final cmd = item as IDECommand;
                            icon = Icon(cmd.icon, size: 14, color: cmd.iconColor);
                            title = cmd.title;
                            subtitle = cmd.description;
                          }

                          return InkWell(
                            onTap: () {
                              setState(() {
                                _selectedIndex = index;
                              });
                              _openSelected();
                            },
                            child: Container(
                              height: 44,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                              decoration: BoxDecoration(
                                color: isSelected 
                                    ? const Color(0xFFFF3C3C).withValues(alpha: 0.12)
                                    : Colors.transparent,
                                border: Border(
                                  left: BorderSide(
                                    color: isSelected ? const Color(0xFFFF3C3C) : Colors.transparent,
                                    width: 3.5,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  icon,
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          title,
                                          style: GoogleFonts.inter(
                                            color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.87),
                                            fontSize: 12.5,
                                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          subtitle,
                                          style: GoogleFonts.inter(
                                            color: isSelected ? Colors.white60 : Colors.white30,
                                            fontSize: 9.5,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(
                                      LucideIcons.corner_down_left,
                                      size: 12,
                                      color: Color(0xFFFF3C3C),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

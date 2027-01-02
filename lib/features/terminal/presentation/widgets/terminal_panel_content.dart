import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:quantum_ide/core/models/code_diagnostic.dart';
import 'package:google_fonts/google_fonts.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/utils/path_mapper.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/services/project_sync_service.dart';
import 'package:quantum_ide/models/optional_package.dart';

import 'package:conduit_vt/conduit_vt.dart' as xt;
import 'package:quantum_ide/core/theme/conduit_palette.dart';
import 'package:quantum_ide/features/terminal/conduit/conduit_appearance_sheet.dart';
import 'package:quantum_ide/features/terminal/conduit/conduit_keyboard_bar.dart';
import 'package:quantum_ide/features/terminal/conduit/conduit_terminal_surface.dart';
import 'package:quantum_ide/core/theme/bundled_fonts.dart';
import 'package:quantum_ide/core/theme/conduit_terminal_appearance.dart';
import 'package:quantum_ide/features/terminal/presentation/notifiers/terminal_tabs_notifier.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';

import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/services/quantum_plugin_service.dart';

import 'package:quantum_ide/features/terminal/presentation/notifiers/dedicated_terminal_notifier.dart';

import 'package:quantum_ide/l10n/app_localizations.dart';

import 'package:quantum_ide/features/git/presentation/notifiers/git_notifier.dart';
import 'package:quantum_ide/features/git/presentation/widgets/git_panel.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/features/terminal/presentation/widgets/quantum_terminal_tools_modal.dart';
import 'package:quantum_ide/features/terminal/engine/quantum_link_detector.dart';

import 'package:quantum_ide/features/editor/presentation/widgets/debugger_panel.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/device_mirror_panel.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/quantum_ai_agent_panel.dart';
import 'package:quantum_ide/features/terminal/presentation/widgets/run_build_panels.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class CopyTextIntent extends Intent {
  const CopyTextIntent();
}

class PasteTextIntent extends Intent {
  const PasteTextIntent();
}

class SelectAllTextIntent extends Intent {
  const SelectAllTextIntent();
}

class FindInTerminalIntent extends Intent {
  const FindInTerminalIntent();
}

class TerminalFocusNode extends FocusNode {
  bool allowAutoKeyboard;

  TerminalFocusNode({this.allowAutoKeyboard = true});

  @override
  bool consumeKeyboardToken() {
    if (!allowAutoKeyboard) {
      super.consumeKeyboardToken();
      return false;
    }
    return super.consumeKeyboardToken();
  }
}

class TerminalPanelContent extends ConsumerStatefulWidget {
  final bool onlyTerminal;
  final VoidCallback? onBack;
  const TerminalPanelContent({
    super.key,
    this.onlyTerminal = false,
    this.onBack,
  });

  @override
  ConsumerState<TerminalPanelContent> createState() =>
      _TerminalPanelContentState();
}

class _TerminalPanelContentState extends ConsumerState<TerminalPanelContent>
    with WidgetsBindingObserver {
  final Set<String> _activeModifiers = {};
  bool _isSidebarOpen = false;
  bool _isTerminalSplit = false;
  bool _isMobileKeyboardActive = false;
  bool _keyboardWasVisibleOnScreen = false;
  bool _isKeyboardVisible = false;
  bool _inlineSelectionMode = false;
  String _inlineSelectedText = '';
  int _problemsSeverityFilter =
      0; // 0: Все, 1: Ошибки, 2: Предупреждения, 3: Инфо
  bool _isWakelockEnabled = false;
  bool _isSearchOpen = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _activeSearchMatchIdx = 0;
  final List<xt.TerminalHighlight> _searchHighlights = [];
  bool _isComposeBarOpen = false;
  final TextEditingController _composeController = TextEditingController();
  final FocusNode _composeFocusNode = FocusNode();
  final Map<String, GlobalKey> _terminalKeys = {};
  final Map<String, TerminalFocusNode> _terminalFocusNodes = {};

  GlobalKey _getTerminalKey(String id) {
    return _terminalKeys.putIfAbsent(id, () => GlobalKey());
  }

  TerminalFocusNode _getFocusNode(String id) {
    final isMobile =
        Platform.isAndroid ||
        Platform.isIOS ||
        (mounted && MediaQuery.sizeOf(context).width < 650);
    return _terminalFocusNodes.putIfAbsent(
      id,
      () => TerminalFocusNode(allowAutoKeyboard: !isMobile),
    );
  }

  void _openTerminalKeyboard(
    TerminalSession session, {
    bool isSecondary = false,
    bool clearSelection = false,
  }) {
    if (_inlineSelectionMode) return;
    if (session.xtermViewController.selection != null) {
      if (clearSelection) {
        session.xtermViewController.clearSelection();
      } else {
        return;
      }
    }

    // Clear focus from background editor/inputs so keystrokes route directly to terminal
    FocusManager.instance.primaryFocus?.unfocus();

    _keyboardWasVisibleOnScreen = false;
    _isMobileKeyboardActive = true;
    final keyId = isSecondary ? '${session.id}_sec' : session.id;
    final focusNode = _getFocusNode(keyId);
    focusNode.allowAutoKeyboard = true;

    void requestInput() {
      if (!focusNode.hasFocus) {
        focusNode.requestFocus();
      }
      SystemChannels.textInput.invokeMethod('TextInput.show');
    }

    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        requestInput();
      }
    });
  }

  void _closeTerminalKeyboard(
    TerminalSession session, {
    bool isSecondary = false,
  }) {
    _keyboardWasVisibleOnScreen = false;
    _isMobileKeyboardActive = false;
    final keyId = isSecondary ? '${session.id}_sec' : session.id;
    final focusNode = _getFocusNode(keyId);
    focusNode.allowAutoKeyboard = !(Platform.isAndroid || Platform.isIOS);
    focusNode.unfocus();
    SystemChannels.textInput.invokeMethod('TextInput.hide');
    if (mounted) setState(() {});
  }

  String _currentInput = '';
  final ValueNotifier<List<String>?> _suggestionsNotifier = ValueNotifier(null);
  int _selectedSuggestionIndex = 0;
  List<String> _pathBinaries = [];
  Timer? _suggestionsDebounceTimer;

  TerminalSession? _lastAttachedSession;
  final Set<TerminalSession> _initializedSessions =
      {}; // Для контроля слушателей выделения

  bool _readKeyboardOpenFromView() {
    final view = View.maybeOf(context);
    if (view == null || view.devicePixelRatio <= 0) return false;
    return (view.viewInsets.bottom / view.devicePixelRatio) > 20;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadPathBinaries();
    WakelockPlus.enabled
        .then((val) {
          if (mounted) setState(() => _isWakelockEnabled = val);
        })
        .catchError((_) {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isKeyboardVisible = _readKeyboardOpenFromView();
  }

  @override
  void didChangeMetrics() {
    final nextOpen = _readKeyboardOpenFromView();
    if (nextOpen) {
      _keyboardWasVisibleOnScreen = true;
    } else if (_keyboardWasVisibleOnScreen) {
      _keyboardWasVisibleOnScreen = false;
      _isMobileKeyboardActive = false;
      for (final fn in _terminalFocusNodes.values) {
        fn.allowAutoKeyboard = false;
      }
    }
    if (nextOpen != _isKeyboardVisible && mounted) {
      setState(() => _isKeyboardVisible = nextOpen);
    }
  }

  Future<void> _toggleWakelock() async {
    try {
      final nextState = !_isWakelockEnabled;
      await WakelockPlus.toggle(enable: nextState);
      if (mounted) {
        setState(() => _isWakelockEnabled = nextState);
        HapticFeedback.lightImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  LucideIcons.coffee,
                  size: 16,
                  color: nextState ? Colors.orangeAccent : Colors.white60,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    nextState
                        ? AppLocalizations.of(context)!.wakelockEnabledMsg
                        : AppLocalizations.of(context)!.wakelockDisabledMsg,
                    style: GoogleFonts.inter(fontSize: 12),
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('Wakelock toggle error: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final node in _terminalFocusNodes.values) {
      node.dispose();
    }
    _terminalFocusNodes.clear();
    _terminalKeys.clear();
    _clearSearchHighlights();
    _suggestionsDebounceTimer?.cancel();
    _suggestionsNotifier.dispose();
    _searchController.dispose();
    _composeController.dispose();
    _composeFocusNode.dispose();
    super.dispose();
  }

  void _clearSearchHighlights() {
    for (final h in _searchHighlights) {
      h.dispose();
    }
    _searchHighlights.clear();
  }

  void _syncSearchHighlights(
    TerminalSession session,
    String query,
    AppPalette palette,
    int activeIdx,
  ) {
    _clearSearchHighlights();
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return;
    final term = session.xtermTerminal;
    final buf = term.buffer;
    final vc = session.xtermViewController;
    var matchIdx = 0;
    for (var y = 0; y < buf.lines.length && matchIdx < 80; y++) {
      final lineText = buf.lines[y].getText(0, term.viewWidth);
      final low = lineText.toLowerCase();
      var start = 0;
      while (matchIdx < 80) {
        final col = low.indexOf(q, start);
        if (col < 0) break;
        final endCol = (col + q.length).clamp(col + 1, term.viewWidth);
        final isActive = matchIdx == activeIdx;
        final h = vc.highlight(
          p1: buf.createAnchor(col, y),
          p2: buf.createAnchor(endCol, y),
          color: (isActive ? palette.warning : palette.accent).withValues(
            alpha: isActive ? 0.48 : 0.24,
          ),
        );
        _searchHighlights.add(h);
        matchIdx++;
        start = col + q.length;
      }
    }
  }

  Future<void> _loadPathBinaries() async {
    final runtime = ref.read(runtimeServiceProvider);
    final appDir = runtime.appDirectory;

    final home = Platform.environment['HOME'] ?? '';
    final pathDirs = [
      p.join(appDir, 'rootfs', 'ubuntu', 'bin'),
      p.join(appDir, 'rootfs', 'ubuntu', 'usr', 'bin'),
      p.join(appDir, 'rootfs', 'ubuntu', 'usr', 'sbin'),
      p.join(appDir, 'rootfs', 'ubuntu', 'sbin'),
      p.join(appDir, 'rootfs', 'ubuntu', 'usr', 'local', 'bin'),
      p.join(appDir, 'rootfs', 'ubuntu', 'root', 'flutter', 'bin'),
      p.join(
        appDir,
        'rootfs',
        'ubuntu',
        'root',
        'android-sdk',
        'cmdline-tools',
        'latest',
        'bin',
      ),
      p.join(
        appDir,
        'rootfs',
        'ubuntu',
        'root',
        'android-sdk',
        'platform-tools',
      ),
      '/usr/bin',
      '/usr/local/bin',
      if (home.isNotEmpty) p.join(home, '.local', 'bin'),
    ];

    final binaries = <String>{};
    const defaultCliTools = [
      'git',
      'flutter',
      'dart',
      'npm',
      'npx',
      'node',
      'yarn',
      'pnpm',
      'python3',
      'python',
      'pip',
      'pip3',
      'cargo',
      'rustc',
      'docker',
      'curl',
      'wget',
      'cat',
      'grep',
      'find',
      'ssh',
      'scp',
      'apt',
      'apt-get',
      'tar',
      'zip',
      'unzip',
      'ps',
      'kill',
      'htop',
      'ls',
      'cd',
      'mkdir',
      'rm',
      'cp',
      'mv',
      'chmod',
      'chown',
      'clear',
      'bash',
      'sh',
      'nano',
      'vim',
      'df',
      'free',
      'uname',
      'which',
      'export',
      'source',
      'env',
    ];
    binaries.addAll(defaultCliTools);

    for (final dirPath in pathDirs) {
      try {
        final dir = Directory(dirPath);
        if (await dir.exists()) {
          await for (final entity in dir.list()) {
            if (entity is File) {
              final name = p.basename(entity.path);
              binaries.add(name);
            }
          }
        }
      } catch (_) {}
    }
    _pathBinaries = binaries.toList()..sort();
  }

  String _mapGuestToHostForAutocomplete(
    String guestPath,
    RuntimeService runtime,
  ) {
    return PathMapper.mapToHost(guestPath, runtime.appDirectory);
  }

  bool _isAtShellPrompt(TerminalSession session) {
    if (session.xtermTerminal.isUsingAltBuffer) return false;
    try {
      final buf = session.xtermTerminal.buffer;
      final y = buf.absoluteCursorY;
      if (y >= 0 && y < buf.lines.length) {
        final line = buf.lines[y].toString();
        return line.contains('boss@') ||
            line.contains('root@') ||
            line.contains(r'$ ') ||
            line.contains('# ');
      }
    } catch (_) {}
    return false;
  }

  void _handleInputForAutocomplete(TerminalSession session, String data) {
    if (!_isAtShellPrompt(session)) {
      if (_suggestionsNotifier.value != null) {
        _suggestionsNotifier.value = null;
      }
      _currentInput = '';
      return;
    }

    if (data == '\r' || data == '\n') {
      _suggestionsNotifier.value = null;
      _currentInput = '';
      return;
    }

    if (data == '\x7f' || data == '\b') {
      if (_currentInput.isNotEmpty) {
        _currentInput = _currentInput.substring(0, _currentInput.length - 1);
      }
    } else if (data == '\t') {
      final suggestions = _suggestionsNotifier.value;
      if (suggestions != null && suggestions.isNotEmpty) {
        _acceptSuggestion(session, suggestions[_selectedSuggestionIndex]);
      }
      return;
    } else if (data == ' ' || data.contains('\x1b')) {
      _suggestionsNotifier.value = null;
      _currentInput = '';
      return;
    } else if (data.length == 1 && data.codeUnitAt(0) >= 32) {
      _currentInput += data;
    } else {
      return;
    }

    _suggestionsDebounceTimer?.cancel();
    _suggestionsDebounceTimer = Timer(const Duration(milliseconds: 70), () {
      if (mounted) _updateSuggestions(session);
    });
  }

  Future<void> _updateSuggestions(TerminalSession session) async {
    if (_currentInput.isEmpty) {
      _suggestionsNotifier.value = null;
      return;
    }

    final query = _currentInput.trim();
    if (query.isEmpty) {
      _suggestionsNotifier.value = null;
      return;
    }

    List<String> matches = [];

    if (_currentInput.startsWith('./') ||
        _currentInput.startsWith('/') ||
        _currentInput.startsWith('~/') ||
        _currentInput.contains('/')) {
      final pathSuggestions = await _getPathSuggestions(session, _currentInput);
      if (pathSuggestions.isNotEmpty) {
        if (query.length >= 2) {
          final queryLower = query.toLowerCase();
          matches = pathSuggestions
              .where((p) => p.toLowerCase().contains(queryLower))
              .take(10)
              .toList();
        } else {
          matches = pathSuggestions.take(10).toList();
        }
      }
    } else {
      if (_pathBinaries.isNotEmpty) {
        final queryLower = query.toLowerCase();
        final prefixMatches = _pathBinaries
            .where((bin) => bin.toLowerCase().startsWith(queryLower))
            .take(6)
            .toList();

        final containsMatches = _pathBinaries
            .where(
              (bin) =>
                  bin.toLowerCase().contains(queryLower) &&
                  !bin.toLowerCase().startsWith(queryLower),
            )
            .take(8)
            .toList();

        final combined = <String>{...prefixMatches, ...containsMatches};
        matches = combined.take(10).toList();
      }
    }

    if (matches.isEmpty) {
      _suggestionsNotifier.value = null;
    } else {
      _selectedSuggestionIndex = 0;
      _suggestionsNotifier.value = matches;
    }
  }

  Future<List<String>> _getPathSuggestions(
    TerminalSession session,
    String input,
  ) async {
    try {
      final runtime = ref.read(runtimeServiceProvider);
      final workspace = ref.read(workspaceProvider);

      final hostProjectDir =
          workspace.currentPath ?? p.join(runtime.appDirectory, 'projects');
      final hostHomeDir = p.join(
        runtime.appDirectory,
        'rootfs',
        'ubuntu',
        'root',
      );

      String searchPath;
      String prefix = '';

      if (input.startsWith('~/')) {
        searchPath = p.join(hostHomeDir, input.substring(2));
        prefix = '~/';
      } else if (input.startsWith('./')) {
        searchPath = p.join(hostProjectDir, input.substring(2));
        prefix = './';
      } else if (input.startsWith('/')) {
        searchPath = _mapGuestToHostForAutocomplete(input, runtime);
        prefix = '';
      } else {
        searchPath = p.join(hostProjectDir, input);
        prefix = '';
      }

      final lastSlash = searchPath.lastIndexOf('/');
      final dirPath = lastSlash >= 0
          ? searchPath.substring(0, lastSlash + 1)
          : searchPath;
      final partial = lastSlash >= 0
          ? searchPath.substring(lastSlash + 1).toLowerCase()
          : '';

      final dir = Directory(dirPath);
      if (!await dir.exists()) return [];

      final suggestions = <String>[];
      await for (final entity in dir.list()) {
        final name = p.basename(entity.path);
        if (partial.isEmpty || name.toLowerCase().startsWith(partial)) {
          final isDir = entity is Directory;
          String displayPath = prefix;
          if (prefix == '~/') {
            displayPath += p.relative(entity.path, from: hostHomeDir);
          } else if (prefix == './') {
            displayPath += p.relative(entity.path, from: hostProjectDir);
          } else if (input.startsWith('/')) {
            final relativeToRootfs = p.relative(
              entity.path,
              from: p.join(runtime.appDirectory, 'rootfs', 'ubuntu'),
            );
            displayPath = relativeToRootfs.startsWith('.')
                ? entity.path
                : '/$relativeToRootfs';
          } else {
            displayPath = name;
          }
          suggestions.add(isDir ? '$displayPath/' : displayPath);
        }
      }

      suggestions.sort();
      return suggestions.take(10).toList();
    } catch (_) {
      return [];
    }
  }

  void _acceptSuggestion(TerminalSession session, String suggestion) {
    if (suggestion.startsWith(_currentInput)) {
      final toSend = suggestion.substring(_currentInput.length);
      session.pty.write(Uint8List.fromList(utf8.encode(toSend)));
    } else {
      final delSequence = '\x7f' * _currentInput.length;
      session.pty.write(
        Uint8List.fromList(utf8.encode('$delSequence$suggestion')),
      );
    }
    _currentInput = suggestion;
    _suggestionsNotifier.value = null;
  }

  static final RegExp _multilineEscapeRe = RegExp(r'\\\r?\n\s*');
  static final RegExp _trailingNewlineRe = RegExp(r'[\r\n]+$');

  static String _sanitizeTerminalInput(String text) {
    return text
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('«', '"')
        .replaceAll('»', '"')
        .replaceAll('‘', "'")
        .replaceAll('’', "'")
        .replaceAll('—', '--')
        .replaceAll('–', '-')
        .replaceAll('\u200B', '')
        .replaceAll('\u200C', '')
        .replaceAll('\u200D', '')
        .replaceAll('\uFEFF', '')
        .replaceAll('\u00A0', ' ')
        .replaceAll('\u202F', ' ')
        .replaceAll(_multilineEscapeRe, ' ');
  }

  void _attachTerminalOutputListener(TerminalSession session) {
    session.xtermTerminal.onOutput = (data) {
      final hadCtrl = _activeModifiers.contains('CTRL');
      final hadAlt = _activeModifiers.contains('ALT');
      final hadShift = _activeModifiers.contains('SHIFT');

      String sequence = '';
      if (hadCtrl) {
        if (data.length == 1) {
          final int code = data.toUpperCase().codeUnitAt(0);
          if (code >= 65 && code <= 90) {
            sequence = String.fromCharCode(code - 64);
          } else {
            sequence = data;
          }
        } else {
          sequence = data;
        }
      } else if (hadAlt) {
        sequence = '\x1b$data';
      } else if (hadShift) {
        sequence = data.toUpperCase();
      } else {
        sequence = data;
      }

      if (sequence.isNotEmpty) {
        final sanitized = _sanitizeTerminalInput(sequence);
        session.pty.write(Uint8List.fromList(utf8.encode(sanitized)));
        if (sanitized.length == 1 && data.length == 1) {
          _handleInputForAutocomplete(session, sanitized);
        }
      }

      if (hadCtrl || hadAlt || hadShift) {
        setState(() {
          _activeModifiers.remove('CTRL');
          _activeModifiers.remove('ALT');
          _activeModifiers.remove('SHIFT');
        });
      }
    };
  }

  void _toggleInlineSelectionMode(TerminalSession session) {
    setState(() {
      _inlineSelectionMode = !_inlineSelectionMode;
      _inlineSelectedText = '';
    });
    if (_inlineSelectionMode) {
      _closeTerminalKeyboard(session);
    }
  }

  @override
  Widget build(BuildContext context) {
    final panelState = ref.watch(panelProvider);
    final sessions = ref.watch(terminalTabsProvider);
    final notifier = ref.read(terminalTabsProvider.notifier);

    final termSettings = ref.watch(settingsProvider);
    final pluginState = ref.watch(quantumPluginServiceProvider);
    final brightness = Theme.of(context).brightness;
    final termPalette = resolveConduitPalette(termSettings.terminalTheme);
    final showVirtualKeys =
        !termSettings.hardwareKeyboardMode &&
        (pluginState.terminalLayout?.showVirtualKeys ?? true);
    final showActionBar = pluginState.terminalLayout?.showActionBar ?? true;

    final contentColumn = Column(
      children: [
        Expanded(
          child: widget.onlyTerminal
              ? _buildTerminalView(
                  sessions,
                  notifier,
                  key: const ValueKey('terminal'),
                  isActive: true,
                )
              : _buildBody(panelState, sessions, notifier),
        ),
        if (showActionBar &&
            (widget.onlyTerminal ||
                panelState.selectedTab == PanelTab.terminal) &&
            sessions.isNotEmpty &&
            notifier.currentIndex < sessions.length &&
            (!_isKeyboardVisible && !_isMobileKeyboardActive))
          _buildPluginCommandsBar(sessions[notifier.currentIndex]),
        if (showVirtualKeys &&
            (widget.onlyTerminal ||
                panelState.selectedTab == PanelTab.terminal) &&
            (Platform.isAndroid ||
                Platform.isIOS ||
                MediaQuery.sizeOf(context).width < 650))
          _buildVirtualKeys(sessions, notifier),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: termSettings.syncAppWithTerminalPalette
            ? termPalette.panelFor(brightness)
            : Theme.of(context).colorScheme.surfaceContainerLowest,
      ),
      child: SafeArea(
        bottom: true,
        child: widget.onlyTerminal
            ? Builder(
                builder: (insetCtx) => Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.viewInsetsOf(insetCtx).bottom,
                  ),
                  child: contentColumn,
                ),
              )
            : contentColumn,
      ),
    );
  }

  final Set<PanelTab> _visitedTabs = {PanelTab.terminal};

  Widget _buildBody(
    PanelState state,
    List<TerminalSession> sessions,
    TerminalTabsNotifier notifier,
  ) {
    const tabs = PanelTab.values;
    final index = tabs.indexOf(state.selectedTab);
    _visitedTabs.add(state.selectedTab);

    return IndexedStack(
      index: index,
      children: tabs.map((tab) {
        if (!_visitedTabs.contains(tab)) {
          return const SizedBox.shrink();
        }
        return _getTabWidget(
          tab,
          sessions,
          notifier,
          tab == state.selectedTab,
        );
      }).toList(),
    );
  }

  Widget _getTabWidget(
    PanelTab tab,
    List<TerminalSession> sessions,
    TerminalTabsNotifier notifier, [
    bool isCurrent = false,
  ]) {
    switch (tab) {
      case PanelTab.terminal:
        return _buildTerminalView(
          sessions,
          notifier,
          key: const ValueKey('terminal'),
          isActive: isCurrent,
        );
      case PanelTab.run:
        return SidebarRunPanel(
          key: const ValueKey('bottom_run'),
          isActive: isCurrent,
        );
      case PanelTab.buildLogs:
        return SidebarBuildPanel(
          key: const ValueKey('bottom_build'),
          isActive: isCurrent,
        );
      case PanelTab.appLogs:
        return _buildAppLogsView(
          key: const ValueKey('appLogs'),
          isActive: isCurrent,
        );
      case PanelTab.problems:
        return Consumer(
          key: const ValueKey('problems'),
          builder: (context, ref, _) => _buildProblemsView(
            ref.watch(editorProvider.select((s) => s.allDiagnostics)),
          ),
        );
      case PanelTab.git:
        return _buildGitView();
      case PanelTab.debug:
        return const DebuggerPanel(key: ValueKey('debug'));
      case PanelTab.deviceMirror:
        // Unload heavy screen-mirror widget when another tab is active to save RAM.
        return isCurrent
            ? DeviceMirrorPanel(
                key: const ValueKey('deviceMirror'),
                isActive: true,
              )
            : const SizedBox.shrink();
      case PanelTab.aiAgent:
        return const QuantumAiAgentPanel(key: ValueKey('aiAgent'));
    }
  }

  Widget _buildGitView() {
    return const SidebarGitPanel(isBottomPanel: true);
  }

  Widget _buildAppLogsView({Key? key, bool isActive = true}) {
    return Consumer(
      key: key,
      builder: (context, ref, _) {
        final l10n = AppLocalizations.of(context)!;
        final dedicatedState = ref.watch(dedicatedTerminalProvider);
        final session = dedicatedState.sessions[DedicatedTerminalType.appLogs];

        return Column(
          children: [
            _buildActionHeader(l10n.appLogs, [
              _buildActionButton(
                'Logs',
                LucideIcons.list,
                Colors.cyanAccent,
                () => _runDedicatedCommand(
                  DedicatedTerminalType.appLogs,
                  'flutter logs',
                ),
              ),
              _buildActionButton(
                'ADB Logcat',
                LucideIcons.smartphone,
                Colors.greenAccent,
                () => _runDedicatedCommand(
                  DedicatedTerminalType.appLogs,
                  'if [ -f /usr/bin/adb ]; then mkdir -p /root/android-sdk/platform-tools && cp -f /usr/bin/adb /root/android-sdk/platform-tools/adb 2>/dev/null && chmod +x /root/android-sdk/platform-tools/adb 2>/dev/null; fi ; adb logcat -v time *:V',
                ),
              ),
              _buildActionButton(
                l10n.copy,
                LucideIcons.copy,
                Colors.white60,
                () => _copyTerminalOutput(DedicatedTerminalType.appLogs),
              ),
              _buildActionButton(
                l10n.setupSdk,
                LucideIcons.settings,
                Colors.purpleAccent,
                () => _runDedicatedCommand(
                  DedicatedTerminalType.appLogs,
                  '$aptProotPrefix'
                  'apt-get install -y --no-install-recommends debianutils libz1 libexpat1 openjdk-21-jdk-headless wget unzip libstdc++6 zlib1g zlib1g-dev libncurses6 libtinfo6 libc++1 libc6 aapt adb zipalign apksigner clang lld cmake ninja-build pkg-config && git config --global --add safe.directory \'*\' && mkdir -p /root/android-sdk/licenses /root/android-sdk/platform-tools && cp -f /usr/bin/adb /root/android-sdk/platform-tools/adb 2>/dev/null && chmod +x /root/android-sdk/platform-tools/adb 2>/dev/null && printf "24333f8a63b6825ea9c5514f83c2829b004d1fee\\nd56f5187479451eabf01fb78af6dfcb131a6481e\\n2fa2d150aa0a1204d10e5ed57ab8369e7b50077c\\n" > /root/android-sdk/licenses/android-sdk-license && printf "84831b9409646a918e30573bab4c9c91346d8abd\\n" > /root/android-sdk/licenses/android-sdk-preview-license && printf "859f317696f67ef3d7f30a50a5560e7834b43903\\n" > /root/android-sdk/licenses/android-sdk-arm-dbt-license && (flutter config --android-sdk /root/android-sdk 2>/dev/null || true) && (flutter config --jdk-dir /usr/lib/jvm/java-17-openjdk-arm64 2>/dev/null || flutter config --jdk-dir /usr/lib/jvm/java-21-openjdk-arm64 2>/dev/null || true) && (which which >/dev/null || (printf \'#!/bin/sh\\ncommand -v "\$1"\\n\' > /usr/bin/which && chmod +x /usr/bin/which))',
                ),
              ),
            ]),
            Expanded(
              child: session != null
                  ? _buildTerminalWidget(session, autoResize: isActive)
                  : Center(
                      child: Text(
                        l10n.appLogs,
                        style: const TextStyle(color: Colors.white38),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildActionHeader(String title, List<Widget> actions) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.02),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.cyanAccent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              title.toUpperCase(),
              style: GoogleFonts.inter(
                color: Colors.cyanAccent,
                fontSize: 8.5,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(children: actions),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, top: 2, bottom: 2),
      child: Tooltip(
        message: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: color.withValues(alpha: 0.32),
                  width: 0.9,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 13.5, color: color),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      color: Colors.white.withValues(alpha: 0.95),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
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

  void _runDedicatedCommand(
    DedicatedTerminalType type,
    String cmd, {
    String? displayCmd,
  }) {
    ref.read(projectSyncProvider.notifier).cancelSync();

    final workspace = ref.read(workspaceProvider);
    final path = workspace.currentPath;
    final runtime = ref.read(runtimeServiceProvider);
    final guestPath = path != null
        ? PathMapper.mapToGuest(path, runtime.appDirectory)
        : null;

    final cdCmd = guestPath != null
        ? 'mkdir -p "$guestPath" 2>/dev/null; cd "$guestPath"'
        : '';
    final shown = displayCmd ?? cmd;
    final safeLabel = shown
        .replaceAll(r'\', r'\\')
        .replaceAll('"', r'\"')
        .replaceAll(r'$', r'\$');
    const clearScreen = 'printf "\\033[2J\\033[H\\033[3J"';
    final banner =
        'printf "\\033[1;36m▶ %s\\033[0m\\n\\033[0;34m──────────────────────────────────────────────────\\033[0m\\n" "$safeLabel"';
    const restoreTty = '; (stty sane 2>/dev/null || true); printf "\\r\\n"';
    final fullCmd = cdCmd.isNotEmpty
        ? '$clearScreen && $cdCmd && $banner && ($cmd)$restoreTty'
        : '$clearScreen && $banner && ($cmd)$restoreTty';
    ref
        .read(dedicatedTerminalProvider.notifier)
        .sendCommand(type, fullCmd, interrupt: true, clear: false);
  }

  String _extractTerminalText(xt.Terminal terminal) {
    final buffer = terminal.buffer;
    final rawLines = <String>[];
    for (var i = 0; i < buffer.lines.length; i++) {
      rawLines.add(buffer.lines[i].toString().trimRight());
    }
    while (rawLines.isNotEmpty && rawLines.last.isEmpty) {
      rawLines.removeLast();
    }
    final deduped = _deduplicateTerminalLines(rawLines);
    return deduped.join('\n');
  }

  /// Removes consecutive duplicate multi-line blocks caused by TUI redraws
  /// overflowing into the scrollback buffer.
  List<String> _deduplicateTerminalLines(List<String> lines) {
    if (lines.length < 6) return lines;
    final result = <String>[];
    int i = 0;
    while (i < lines.length) {
      bool skippedBlock = false;
      final maxWindow = ((lines.length - i) ~/ 2).clamp(0, 80);
      for (int w = maxWindow; w >= 3; w--) {
        int nonEmpty = 0;
        bool matches = true;
        for (int k = 0; k < w; k++) {
          if (lines[i + k] != lines[i + w + k]) {
            matches = false;
            break;
          }
          if (lines[i + k].trim().isNotEmpty) nonEmpty++;
        }
        if (matches && nonEmpty >= 2) {
          // Skip the first copy of the repeated block and advance to the second copy
          i += w;
          skippedBlock = true;
          break;
        }
      }
      if (!skippedBlock) {
        result.add(lines[i]);
        i++;
      }
    }
    return result;
  }

  Future<void> _copyTerminalOutput(DedicatedTerminalType type) async {
    final dedicatedState = ref.read(dedicatedTerminalProvider);
    final session = dedicatedState.sessions[type];
    if (session == null) return;

    final text = _extractTerminalText(session.xtermTerminal);

    if (text.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.copiedToClipboard),
            duration: const Duration(seconds: 1),
          ),
        );
      }
    }
  }

  Future<void> _copyTerminalOutputDirect(TerminalSession session) async {
    final text = _extractTerminalText(session.xtermTerminal);
    if (text.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  LucideIcons.check,
                  color: Colors.greenAccent,
                  size: 15,
                ),
                const SizedBox(width: 8),
                Text(AppLocalizations.of(context)!.copiedToClipboard),
              ],
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    }
  }

  Widget _buildTerminalActionButton(
    IconData icon,
    String tooltip,
    VoidCallback onTap, {
    Color? color,
    bool active = false,
  }) {
    final brightness = Theme.of(context).brightness;
    final palette = resolveConduitPalette(
      ref.watch(settingsProvider.select((s) => s.terminalTheme)),
    );
    final baseFg = color ?? palette.mutedForegroundFor(brightness);
    final borderColor = active
        ? (color ?? palette.accent).withValues(alpha: 0.55)
        : palette.hairlineFor(brightness);
    final bgColor = active
        ? (color ?? palette.accent).withValues(alpha: 0.16)
        : palette.panelElevatedFor(brightness).withValues(alpha: 0.55);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1.5),
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: borderColor, width: 0.7),
              ),
              child: Icon(icon, size: 13.5, color: baseFg),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTerminalInfoStrip(
    TerminalSession session,
    List<TerminalSession> sessions,
    TerminalTabsNotifier notifier,
    AppPalette palette,
    Brightness brightness,
  ) {
    final settings = ref.watch(settingsProvider);
    final gitBranch = ref.watch(gitProvider).status?.currentBranch ?? '';
    final fg = palette.foregroundFor(brightness);
    final muted = palette.mutedForegroundFor(brightness);
    final hairline = palette.hairlineFor(brightness);
    final cols = session.xtermTerminal.viewWidth;
    final rows = session.xtermTerminal.viewHeight;
    final cwdParts = session.workingDir
        .split('/')
        .where((s) => s.isNotEmpty)
        .toList();
    final shortCwd = cwdParts.length > 2
        ? '…/${cwdParts.sublist(cwdParts.length - 2).join('/')}'
        : (session.workingDir.isEmpty ? '~' : session.workingDir);
    final envLabel = Platform.isAndroid ? 'Ubuntu 24.04' : Platform.operatingSystem;

    Widget chip({
      IconData? icon,
      required String label,
      Color? color,
      Color? bg,
      VoidCallback? onTap,
      String? tooltip,
    }) {
      final child = Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        margin: const EdgeInsets.only(right: 5),
        decoration: BoxDecoration(
          color: bg ?? palette.panelElevatedFor(brightness).withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: (color ?? hairline).withValues(alpha: color != null ? 0.35 : 0.7),
            width: 0.6,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 10.5, color: color ?? muted),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: color ?? fg.withValues(alpha: 0.82),
              ),
            ),
          ],
        ),
      );
      final wrapped = onTap == null
          ? child
          : InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(5),
              child: child,
            );
      return tooltip == null ? wrapped : Tooltip(message: tooltip, child: wrapped);
    }

    return Container(
      height: 26,
      decoration: BoxDecoration(
        color: palette.canvasFor(brightness),
        border: Border(bottom: BorderSide(color: hairline, width: 0.7)),
      ),
      child: ShaderMask(
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
          stops: [0.0, 0.015, 0.96, 1.0],
        ).createShader(bounds),
        blendMode: BlendMode.dstIn,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          children: [
            chip(
              label: session.isExited ? 'exit' : 'live',
              color: session.isExited ? palette.danger : palette.success,
              bg: (session.isExited ? palette.danger : palette.success)
                  .withValues(alpha: 0.14),
            ),
            ListenableBuilder(
              listenable: session.keyboardController,
              builder: (_, __) {
                final c = session.keyboardController.ctrl;
                final a = session.keyboardController.alt;
                if (!c && !a) return const SizedBox.shrink();
                return chip(
                  label: [if (c) 'CTRL', if (a) 'ALT'].join('+'),
                  color: palette.accent,
                  bg: palette.accent.withValues(alpha: 0.18),
                );
              },
            ),
            chip(icon: LucideIcons.terminal, label: envLabel),
            chip(
              icon: LucideIcons.folder,
              label: shortCwd,
              tooltip: 'Копировать путь: ${session.workingDir}',
              onTap: () {
                Clipboard.setData(ClipboardData(text: session.workingDir));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Путь скопирован: ${session.workingDir}'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
            ),
            if (gitBranch.isNotEmpty)
              chip(
                icon: LucideIcons.git_branch,
                label: gitBranch,
                color: palette.accentSecondary,
              ),
            chip(label: '${cols}×$rows', tooltip: 'Размер терминала (колонки×строки)'),
            Container(
              margin: const EdgeInsets.only(right: 5),
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
              decoration: BoxDecoration(
                color: palette.panelElevatedFor(brightness).withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: hairline, width: 0.6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .setTerminalFontSize(settings.terminalFontSize - 1),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Icon(LucideIcons.minus, size: 10, color: muted),
                    ),
                  ),
                  Text(
                    '${settings.terminalFontSize.round()}px',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: fg.withValues(alpha: 0.85),
                    ),
                  ),
                  InkWell(
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .setTerminalFontSize(settings.terminalFontSize + 1),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Icon(LucideIcons.plus, size: 10, color: muted),
                    ),
                  ),
                ],
              ),
            ),
            chip(label: '${notifier.currentIndex + 1}/${sessions.length}'),
          ],
        ),
      ),
    );
  }

  void _sendComposeBarText(TerminalSession session, {bool submit = true}) {
    final text = _composeController.text;
    if (text.isEmpty) {
      if (submit) {
        session.xtermTerminal.keyInput(xt.TerminalKey.enter);
      }
      return;
    }
    session.xtermTerminal.paste(text);
    if (submit) {
      // Short micro-delay lets TUI bracketed-paste handler absorb the payload
      // before Enter submits the prompt.
      Future<void>.delayed(const Duration(milliseconds: 30), () {
        if (!session.isExited) {
          session.xtermTerminal.keyInput(xt.TerminalKey.enter);
        }
      });
    }
    _composeController.clear();
  }

  Future<void> _copyLastCommandOutput(TerminalSession session) async {
    final term = session.xtermTerminal;
    final lines = term.buffer.lines;
    if (lines.length == 0) return;
    final markers = term.commandMarkerLines;
    final startLine = markers.length >= 2
        ? markers[markers.length - 2].clamp(0, lines.length - 1)
        : (lines.length - 40).clamp(0, lines.length - 1);
    final endLine = markers.isNotEmpty
        ? markers.last.clamp(startLine, lines.length - 1)
        : lines.length - 1;
    final buf = StringBuffer();
    for (var i = startLine; i <= endLine; i++) {
      buf.writeln(lines[i].getText(0, term.viewWidth).trimRight());
    }
    final out = buf.toString().trim();
    if (out.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: out));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          markers.length >= 2
              ? 'Скопирован вывод последней команды (OSC 133)'
              : 'Скопированы последние строки терминала',
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildCliComposeBar(
    TerminalSession session,
    AppPalette palette,
    Brightness brightness,
  ) {
    final fg = palette.foregroundFor(brightness);
    final muted = palette.mutedForegroundFor(brightness);
    final hairline = palette.hairlineFor(brightness);
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
      decoration: BoxDecoration(
        color: palette.panelFor(brightness),
        border: Border(top: BorderSide(color: hairline)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 6,
        children: [
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 110),
              child: TextField(
                controller: _composeController,
                focusNode: _composeFocusNode,
                minLines: 1,
                maxLines: 4,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                style: GoogleFonts.jetBrainsMono(fontSize: 12.5, color: fg),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  hintText: 'Напишите текст / команду для CLI (без сбоев IME)…',
                  hintStyle: TextStyle(fontSize: 11.5, color: muted),
                  filled: true,
                  fillColor: palette.canvasFor(brightness),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: hairline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: hairline),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: palette.accent),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Вставить без Enter',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            onPressed: () => _sendComposeBarText(session, submit: false),
            icon: Icon(LucideIcons.corner_down_left, size: 15, color: muted),
          ),
          FilledButton.tonal(
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: const Size(0, 34),
            ),
            onPressed: () => _sendComposeBarText(session, submit: true),
            child: const Icon(LucideIcons.send_horizontal, size: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildTerminalSearchBar(
    TerminalSession session,
    AppPalette palette,
    Brightness brightness,
  ) {
    final fullText = _extractTerminalText(session.xtermTerminal);
    final query = _searchQuery.trim().toLowerCase();
    final matches = <({int line, String text})>[];
    if (query.isNotEmpty) {
      final lines = fullText.split('\n');
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].toLowerCase().contains(query)) {
          matches.add((line: i + 1, text: lines[i]));
          if (matches.length >= 60) break;
        }
      }
    }
    final fg = palette.foregroundFor(brightness);
    final muted = palette.mutedForegroundFor(brightness);
    final hairline = palette.hairlineFor(brightness);

    return Container(
      decoration: BoxDecoration(
        color: palette.panelFor(brightness),
        border: Border(bottom: BorderSide(color: hairline)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 5, 6, 5),
            child: Row(
              children: [
                Icon(LucideIcons.search, size: 13, color: palette.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    style: GoogleFonts.jetBrainsMono(fontSize: 11.5, color: fg),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: 'Поиск по выводу терминала…',
                      hintStyle: TextStyle(fontSize: 11.5, color: muted),
                    ),
                    onChanged: (v) {
                      setState(() {
                        _searchQuery = v;
                        _activeSearchMatchIdx = 0;
                      });
                      _syncSearchHighlights(session, v, palette, 0);
                    },
                  ),
                ),
                if (query.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      matches.isEmpty
                          ? '0'
                          : '${(_activeSearchMatchIdx % matches.length) + 1}/${matches.length}${matches.length >= 60 ? '+' : ''}',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: matches.isEmpty ? palette.danger : palette.accent,
                      ),
                    ),
                  ),
                  if (matches.isNotEmpty) ...[
                    IconButton(
                      tooltip: 'Предыдущее совпадение',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 24,
                        minHeight: 24,
                      ),
                      onPressed: () {
                        final next =
                            (_activeSearchMatchIdx - 1 + matches.length) %
                            matches.length;
                        setState(() => _activeSearchMatchIdx = next);
                        _syncSearchHighlights(session, _searchQuery, palette, next);
                      },
                      icon: Icon(LucideIcons.chevron_up, size: 14, color: muted),
                    ),
                    IconButton(
                      tooltip: 'Следующее совпадение',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 24,
                        minHeight: 24,
                      ),
                      onPressed: () {
                        final next = (_activeSearchMatchIdx + 1) % matches.length;
                        setState(() => _activeSearchMatchIdx = next);
                        _syncSearchHighlights(session, _searchQuery, palette, next);
                      },
                      icon: Icon(LucideIcons.chevron_down, size: 14, color: muted),
                    ),
                  ],
                ],
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  onPressed: () {
                    _searchController.clear();
                    _clearSearchHighlights();
                    setState(() {
                      _searchQuery = '';
                      _activeSearchMatchIdx = 0;
                      _isSearchOpen = false;
                    });
                  },
                  icon: Icon(LucideIcons.x, size: 14, color: muted),
                ),
              ],
            ),
          ),
          if (query.isNotEmpty)
            Container(
              constraints: const BoxConstraints(maxHeight: 110),
              decoration: BoxDecoration(
                color: palette.canvasFor(brightness),
                border: Border(top: BorderSide(color: hairline.withValues(alpha: 0.6))),
              ),
              child: matches.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        'Совпадений не найдено',
                        style: TextStyle(fontSize: 11, color: muted),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: matches.length,
                      itemBuilder: (_, idx) {
                        final m = matches[idx];
                        return InkWell(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: m.text));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Строка скопирована'),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 34,
                                  child: Text(
                                    '${m.line}:',
                                    style: GoogleFonts.jetBrainsMono(
                                      fontSize: 10,
                                      color: palette.accent,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    m.text,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.jetBrainsMono(
                                      fontSize: 10,
                                      color: fg.withValues(alpha: 0.88),
                                    ),
                                  ),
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
    );
  }

  Widget _buildSessionsSidebarList(
    List<TerminalSession> sessions,
    TerminalTabsNotifier notifier, {
    bool isOverlay = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHigh
            .withValues(alpha: 0.96),
        border: Border(
          right: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 8),
            child: Row(
              children: [
                const Icon(
                  LucideIcons.terminal,
                  size: 14,
                  color: Colors.cyanAccent,
                ),
                const SizedBox(width: 8),
                Text(
                  AppLocalizations.of(context)!.sessionsTitle,
                  style: GoogleFonts.inter(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${sessions.length}',
                    style: const TextStyle(
                      color: Colors.cyanAccent,
                      fontSize: 8.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => notifier.createNewSession(),
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.cyanAccent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: Colors.cyanAccent.withValues(alpha: 0.2),
                          width: 0.8,
                        ),
                      ),
                      child: const Icon(
                        LucideIcons.plus,
                        size: 13,
                        color: Colors.cyanAccent,
                      ),
                    ),
                  ),
                ),
                if (isOverlay) ...[
                  const SizedBox(width: 6),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => setState(() => _isSidebarOpen = false),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        child: const Icon(
                          LucideIcons.x,
                          size: 14,
                          color: Colors.white54,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white10),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              itemCount: sessions.length,
              itemBuilder: (context, index) {
                final isActive = index == notifier.currentIndex;
                final session = sessions[index];
                final isExited = session.isExited;
                final statusColor = isExited
                    ? Colors.redAccent
                    : Colors.greenAccent;

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: isActive
                        ? Colors.cyanAccent.withValues(alpha: 0.1)
                        : Colors.white.withValues(alpha: 0.02),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isActive
                          ? Colors.cyanAccent.withValues(alpha: 0.4)
                          : Colors.white.withValues(alpha: 0.04),
                      width: isActive ? 1.0 : 0.6,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        notifier.currentIndex = index;
                        if (isOverlay) {
                          setState(() => _isSidebarOpen = false);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: statusColor,
                                boxShadow: [
                                  BoxShadow(
                                    color: statusColor.withValues(alpha: 0.6),
                                    blurRadius: 4,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    session.title,
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: isActive
                                          ? Colors.white
                                          : Colors.white70,
                                      fontWeight: isActive
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    isExited
                                        ? AppLocalizations.of(
                                            context,
                                          )!.sessionExited
                                        : AppLocalizations.of(
                                            context,
                                          )!.sessionRunning,
                                    style: GoogleFonts.inter(
                                      fontSize: 8.5,
                                      color: statusColor.withValues(alpha: 0.7),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isActive || sessions.length > 1)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () =>
                                          notifier.restartSession(index),
                                      borderRadius: BorderRadius.circular(4),
                                      child: Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: Icon(
                                          isExited
                                              ? LucideIcons.play
                                              : LucideIcons.refresh_cw,
                                          size: 11,
                                          color: isExited
                                              ? Colors.greenAccent
                                              : Colors.white54,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () => notifier.closeSession(index),
                                      borderRadius: BorderRadius.circular(4),
                                      child: const Padding(
                                        padding: EdgeInsets.all(4),
                                        child: Icon(
                                          LucideIcons.trash_2,
                                          size: 11,
                                          color: Colors.redAccent,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTerminalView(
    List<TerminalSession> sessions,
    TerminalTabsNotifier notifier, {
    Key? key,
    bool isActive = true,
  }) {
    if (sessions.isEmpty) {
      if (isActive && ref.read(runtimeServiceProvider).isInitialized) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) notifier.createNewSession(deduplicate: true);
        });
      }
      return const Center(child: CircularProgressIndicator());
    }
    final currentSession = sessions[notifier.currentIndex];

    return LayoutBuilder(
      key: key,
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 650;
        final l10n = AppLocalizations.of(context)!;
        final termPalette = resolveConduitPalette(
          ref.watch(settingsProvider.select((s) => s.terminalTheme)),
        );
        final termBrightness = Theme.of(context).brightness;
        final hdrFg = termPalette.foregroundFor(termBrightness);
        final hdrMuted = termPalette.mutedForegroundFor(termBrightness);
        final hdrHairline = termPalette.hairlineFor(termBrightness);

        final terminalContent = Column(
          children: [
            Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: termPalette.panelFor(termBrightness),
                border: Border(bottom: BorderSide(color: hdrHairline)),
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: () =>
                        setState(() => _isSidebarOpen = !_isSidebarOpen),
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _isSidebarOpen
                            ? termPalette.accent.withValues(alpha: 0.16)
                            : termPalette
                                  .panelElevatedFor(termBrightness)
                                  .withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: _isSidebarOpen
                              ? termPalette.accent.withValues(alpha: 0.45)
                              : hdrHairline,
                          width: 0.7,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.terminal,
                            size: 13,
                            color: _isSidebarOpen
                                ? termPalette.accent
                                : hdrMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${sessions.length}',
                            style: GoogleFonts.jetBrainsMono(
                              color: _isSidebarOpen
                                  ? termPalette.accent
                                  : hdrMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: sessions.length,
                      itemBuilder: (_, idx) {
                        final s = sessions[idx];
                        final selected = idx == notifier.currentIndex;
                        final dotColor = s.isExited
                            ? termPalette.danger
                            : termPalette.success;
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 4,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: () => notifier.currentIndex = idx,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? termPalette.canvasFor(termBrightness)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: selected
                                      ? termPalette.accent.withValues(alpha: 0.45)
                                      : Colors.transparent,
                                  width: 0.7,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: dotColor,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 110,
                                    ),
                                    child: Text(
                                      s.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        color: selected ? hdrFg : hdrMuted,
                                        fontSize: 11,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  if (sessions.length > 1) ...[
                                    const SizedBox(width: 4),
                                    InkWell(
                                      onTap: () => notifier.closeSession(idx),
                                      child: Icon(
                                        LucideIcons.x,
                                        size: 11,
                                        color: hdrMuted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (!isCompact) ...[
                    _buildTerminalActionButton(
                      _isTerminalSplit
                          ? LucideIcons.square
                          : LucideIcons.columns_2,
                      _isTerminalSplit ? l10n.mergeScreen : l10n.splitScreen,
                      () {
                        setState(() {
                          _isTerminalSplit = !_isTerminalSplit;
                          if (_isTerminalSplit && sessions.length < 2) {
                            notifier.createNewSession();
                          }
                        });
                      },
                    ),
                    _buildTerminalActionButton(
                      LucideIcons.coffee,
                      _isWakelockEnabled
                          ? l10n.keepScreenOnActive
                          : l10n.keepScreenOn,
                      _toggleWakelock,
                      color: _isWakelockEnabled
                          ? termPalette.warning
                          : hdrMuted,
                      active: _isWakelockEnabled,
                    ),
                  ],
                  _buildTerminalActionButton(
                    LucideIcons.message_square_text,
                    'Поле ввода CLI (русский текст / длинные промпты)',
                    () {
                      setState(() => _isComposeBarOpen = !_isComposeBarOpen);
                      if (_isComposeBarOpen) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) _composeFocusNode.requestFocus();
                        });
                      }
                    },
                    color: _isComposeBarOpen ? termPalette.accent : hdrMuted,
                    active: _isComposeBarOpen,
                  ),
                  _buildTerminalActionButton(
                    LucideIcons.history,
                    'Копировать вывод последней команды',
                    () => _copyLastCommandOutput(currentSession),
                    color: hdrMuted,
                  ),
                  _buildTerminalActionButton(
                    LucideIcons.search,
                    'Поиск по выводу (Ctrl+F)',
                    () => setState(() => _isSearchOpen = !_isSearchOpen),
                    color: _isSearchOpen ? termPalette.accent : hdrMuted,
                    active: _isSearchOpen,
                  ),
                  _buildTerminalActionButton(
                    LucideIcons.clipboard_paste,
                    'Вставить',
                    () => _pasteToTerminal(currentSession),
                    color: hdrMuted,
                  ),
                  _buildTerminalActionButton(
                    LucideIcons.palette,
                    l10n.terminalAppearanceTooltip,
                    () => showConduitAppearanceSheet(context, ref),
                    color: termPalette.accent,
                  ),
                  _buildTerminalActionButton(
                    LucideIcons.plus,
                    l10n.newSession,
                    () => notifier.createNewSession(),
                    color: termPalette.accent,
                  ),
                  _buildTerminalActionButton(
                    LucideIcons.sparkles,
                    l10n.terminalHubTooltip,
                    () =>
                        QuantumTerminalToolsModal.show(context, currentSession),
                    color: termPalette.accentSecondary,
                  ),
                  _buildTerminalActionButton(
                    LucideIcons.trash_2,
                    'Очистить экран',
                    () {
                      currentSession.xtermTerminal.eraseDisplay();
                      currentSession.xtermTerminal.eraseScrollbackOnly();
                    },
                    color: hdrMuted,
                  ),
                  _buildTerminalActionButton(
                    LucideIcons.ellipsis_vertical,
                    l10n.terminalMenu,
                    () => _showTerminalContextMenu(
                      context,
                      Offset.zero,
                      currentSession,
                      fromToolbar: true,
                    ),
                    color: hdrMuted,
                  ),
                ],
              ),
            ),
            _buildTerminalInfoStrip(
              currentSession,
              sessions,
              notifier,
              termPalette,
              termBrightness,
            ),
            if (_isSearchOpen)
              _buildTerminalSearchBar(
                currentSession,
                termPalette,
                termBrightness,
              ),
            Expanded(
              child: (_isTerminalSplit && sessions.length >= 2)
                  ? Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 3,
                                  horizontal: 8,
                                ),
                                color: Colors.white.withValues(alpha: 0.02),
                                width: double.infinity,
                                child: Text(
                                  '${AppLocalizations.of(context)!.panel1}: ${sessions[notifier.currentIndex].title}',
                                  style: GoogleFonts.inter(
                                    fontSize: 8.5,
                                    color: Colors.cyanAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: _buildTerminalWidget(
                                  sessions[notifier.currentIndex],
                                  autoResize: isActive,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 3,
                                  horizontal: 8,
                                ),
                                color: Colors.white.withValues(alpha: 0.02),
                                width: double.infinity,
                                child: Row(
                                  children: [
                                    Text(
                                      '${AppLocalizations.of(context)!.panel2}: ${sessions[(notifier.currentIndex + 1) % sessions.length].title}',
                                      style: GoogleFonts.inter(
                                        fontSize: 8.5,
                                        color: Colors.cyanAccent.withValues(
                                          alpha: 0.7,
                                        ),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const Spacer(),
                                    InkWell(
                                      onTap: () => setState(
                                        () => _isTerminalSplit = false,
                                      ),
                                      child: const Icon(
                                        LucideIcons.x,
                                        size: 10,
                                        color: Colors.white38,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: _buildTerminalWidget(
                                  sessions[(notifier.currentIndex + 1) %
                                      sessions.length],
                                  isSecondary: true,
                                  autoResize: isActive,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : _buildTerminalWidget(currentSession, autoResize: isActive),
            ),
            if (_isComposeBarOpen)
              _buildCliComposeBar(
                currentSession,
                termPalette,
                termBrightness,
              ),
          ],
        );

        return Stack(
          children: [
            terminalContent,
            if (_isSidebarOpen) ...[
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => setState(() => _isSidebarOpen = false),
                  child: Container(color: Colors.black.withValues(alpha: 0.55)),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: isCompact ? 230 : 240,
                child: _buildSessionsSidebarList(
                  sessions,
                  notifier,
                  isOverlay: true,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildInlineSelectableTerminal(
    TerminalSession session,
    xt.TerminalTheme theme,
    double terminalFontSize,
  ) {
    final fullText = _extractTerminalText(session.xtermTerminal);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      margin: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: theme.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.cyanAccent.withValues(alpha: 0.45),
          width: 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.25),
                ),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  LucideIcons.mouse_pointer_click,
                  size: 13,
                  color: Colors.cyanAccent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _inlineSelectedText.isNotEmpty
                        ? l10n.selectedCharsCount(_inlineSelectedText.length)
                        : l10n.selectTextHint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.cyanAccent,
                    ),
                  ),
                ),
                if (_inlineSelectedText.isNotEmpty) ...[
                  InkWell(
                    onTap: () async {
                      await Clipboard.setData(
                        ClipboardData(text: _inlineSelectedText),
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.copiedToClipboard),
                            duration: const Duration(seconds: 1),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(5),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.cyanAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            LucideIcons.copy,
                            size: 12,
                            color: Colors.cyanAccent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.copy,
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                InkWell(
                  onTap: () => _copyTerminalOutputDirect(session),
                  borderRadius: BorderRadius.circular(5),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      l10n.copyAll,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => setState(() {
                    _inlineSelectionMode = false;
                    _inlineSelectedText = '';
                  }),
                  borderRadius: BorderRadius.circular(5),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amberAccent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      l10n.closeSelection,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.amberAccent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Scrollbar(
              thumbVisibility: true,
              child: SingleChildScrollView(
                reverse: true,
                padding: const EdgeInsets.all(10),
                child: SizedBox(
                  width: double.infinity,
                  child: SelectableText(
                    fullText.isEmpty ? l10n.emptyTerminalOutput : fullText,
                    style: TextStyle(
                      fontFamily: resolveBundledMonoFont(
                        ref.watch(settingsProvider).terminalFontFamily,
                      ),
                      fontFamilyFallback: kBundledMonoFallbacks,
                      fontSize: terminalFontSize,
                      color: theme.foreground,
                      height: 1.35,
                    ),
                    onSelectionChanged: (selection, cause) {
                      if (selection.start >= 0 &&
                          selection.end <= fullText.length &&
                          selection.start != selection.end) {
                        final selected = fullText.substring(
                          selection.start,
                          selection.end,
                        );
                        if (selected != _inlineSelectedText) {
                          setState(() => _inlineSelectedText = selected);
                        }
                      } else if (_inlineSelectedText.isNotEmpty) {
                        setState(() => _inlineSelectedText = '');
                      }
                    },
                    contextMenuBuilder: (context, editableTextState) {
                      final List<ContextMenuButtonItem> buttonItems =
                          editableTextState.contextMenuButtonItems;
                      return AdaptiveTextSelectionToolbar.buttonItems(
                        anchors: editableTextState.contextMenuAnchors,
                        buttonItems: buttonItems,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTerminalWidget(
    TerminalSession session, {
    bool isSecondary = false,
    bool autoResize = true,
  }) {
    final terminalFontSize =
        ref.watch(settingsProvider.select((s) => s.terminalFontSize));
    final terminalThemeName =
        ref.watch(settingsProvider.select((s) => s.terminalTheme));
    final theme = _getTerminalTheme(terminalThemeName);
    final isMobile =
        Platform.isAndroid ||
        Platform.isIOS ||
        MediaQuery.sizeOf(context).width < 650;
    final keyId = isSecondary ? '${session.id}_sec' : session.id;

    if (!isSecondary) {
      if (_lastAttachedSession != session) {
        _lastAttachedSession = session;
        _currentInput = '';
        _suggestionsNotifier.value = null;
        _attachTerminalOutputListener(session);
      }

      if (!_initializedSessions.contains(session)) {
        _initializedSessions.add(session);
      }
    }

    if (_inlineSelectionMode && !isSecondary) {
      return _buildInlineSelectableTerminal(session, theme, terminalFontSize);
    }

    return Stack(
      children: [
        Column(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(color: theme.background),
                clipBehavior: Clip.antiAlias,
                child: Actions(
                  actions: <Type, Action<Intent>>{
                    CopyTextIntent: CallbackAction<CopyTextIntent>(
                      onInvoke: (intent) => _copySelection(session),
                    ),
                    PasteTextIntent: CallbackAction<PasteTextIntent>(
                      onInvoke: (intent) => _pasteToTerminal(session),
                    ),
                    SelectAllTextIntent: CallbackAction<SelectAllTextIntent>(
                      onInvoke: (intent) => _selectAllInTerminal(session),
                    ),
                    FindInTerminalIntent: CallbackAction<FindInTerminalIntent>(
                      onInvoke: (intent) {
                        setState(() => _isSearchOpen = !_isSearchOpen);
                        return null;
                      },
                    ),
                  },
                  child: Shortcuts(
                    shortcuts: <LogicalKeySet, Intent>{
                      LogicalKeySet(
                        LogicalKeyboardKey.control,
                        LogicalKeyboardKey.keyF,
                      ): const FindInTerminalIntent(),
                      LogicalKeySet(
                        LogicalKeyboardKey.meta,
                        LogicalKeyboardKey.keyF,
                      ): const FindInTerminalIntent(),
                      LogicalKeySet(
                        LogicalKeyboardKey.control,
                        LogicalKeyboardKey.keyC,
                      ): const CopyTextIntent(),
                      LogicalKeySet(
                        LogicalKeyboardKey.meta,
                        LogicalKeyboardKey.keyC,
                      ): const CopyTextIntent(),
                      LogicalKeySet(
                        LogicalKeyboardKey.control,
                        LogicalKeyboardKey.keyV,
                      ): const PasteTextIntent(),
                      LogicalKeySet(
                        LogicalKeyboardKey.meta,
                        LogicalKeyboardKey.keyV,
                      ): const PasteTextIntent(),
                      LogicalKeySet(
                        LogicalKeyboardKey.control,
                        LogicalKeyboardKey.keyA,
                      ): const SelectAllTextIntent(),
                      LogicalKeySet(
                        LogicalKeyboardKey.meta,
                        LogicalKeyboardKey.keyA,
                      ): const SelectAllTextIntent(),
                    },
                    child: ConduitTerminalSurface(
                      key: _getTerminalKey(keyId),
                      terminal: session.xtermTerminal,
                      controller: session.xtermViewController,
                      focusNode: _getFocusNode(keyId),
                      autofocus: !isMobile,
                      autoResize: autoResize,
                      hardwareKeyboardOnly:
                          ref.watch(settingsProvider).hardwareKeyboardMode,
                      palette: resolveConduitPalette(
                        ref.watch(settingsProvider).terminalTheme,
                      ),
                      customTheme: theme,
                      brightness: Theme.of(context).brightness,
                      cursorType: resolveTerminalCursorType(
                        ref.watch(settingsProvider).terminalCursorStyle,
                      ),
                      backgroundOpacity:
                          ref.watch(settingsProvider).terminalBackgroundOpacity,
                      fontFamily: _getFontFamily(
                        ref.watch(settingsProvider).terminalFontFamily,
                      ),
                      fontSize: terminalFontSize,
                      onFontSizeChanged: (newSize) {
                        ref
                            .read(settingsProvider.notifier)
                            .setTerminalFontSize(newSize);
                      },
                      onSecondaryTapDown: (details, offset) {
                        if (session.xtermViewController.selection != null) {
                          _copySelection(session);
                        } else {
                          _pasteToTerminal(session);
                        }
                      },
                      onTapUp: (details, offset) {
                        final buffer = session.xtermTerminal.buffer;
                        final link = QuantumLinkDetector.findLinkInBuffer(
                          buffer,
                          offset.y,
                          offset.x,
                        );
                        if (link != null) {
                          QuantumLinkDetector.handleLinkTap(
                            context,
                            ref,
                            link,
                          );
                          return;
                        }

                        if (session.xtermViewController.selection != null) {
                          session.xtermViewController.clearSelection();
                          return;
                        }

                        _openTerminalKeyboard(
                          session,
                          isSecondary: isSecondary,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        _buildSuggestionBox(session),
      ],
    );
  }

  Widget _buildSuggestionBox(TerminalSession session) {
    return ValueListenableBuilder<List<String>?>(
      valueListenable: _suggestionsNotifier,
      builder: (context, suggestions, _) {
        if (suggestions == null || suggestions.isEmpty) {
          _selectedSuggestionIndex = 0;
          return const SizedBox.shrink();
        }

        return _SuggestionBox(
          suggestions: suggestions,
          selectedSuggestionIndex: _selectedSuggestionIndex,
          session: session,
          onAccept: _acceptSuggestion,
        );
      },
    );
  }

  xt.TerminalTheme _getTerminalTheme(String themeName) {
    final brightness = Theme.of(context).brightness;
    final palette = resolveConduitPalette(themeName);
    final base = palette.terminalThemeFor(brightness);
    final sync = ref.read(settingsProvider).syncAppWithTerminalPalette;
    if (sync) return base;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return xt.TerminalTheme(
      cursor: Theme.of(context).colorScheme.primary,
      selection: base.selection,
      foreground: Theme.of(context).colorScheme.onSurface,
      background: bg,
      black: base.black,
      red: base.red,
      green: base.green,
      yellow: base.yellow,
      blue: base.blue,
      magenta: base.magenta,
      cyan: base.cyan,
      white: base.white,
      brightBlack: base.brightBlack,
      brightRed: base.brightRed,
      brightGreen: base.brightGreen,
      brightYellow: base.brightYellow,
      brightBlue: base.brightBlue,
      brightMagenta: base.brightMagenta,
      brightCyan: base.brightCyan,
      brightWhite: base.brightWhite,
      searchHitBackground: base.searchHitBackground,
      searchHitBackgroundCurrent: base.searchHitBackgroundCurrent,
      searchHitForeground: base.searchHitForeground,
    );
  }

  Widget _buildProblemsView(Map<String, List<CodeDiagnostic>> rawDiagnostics) {
    final workspacePath = ref.read(workspaceProvider).currentPath ?? '';
    final allDiagnostics = <String, List<CodeDiagnostic>>{};
    rawDiagnostics.forEach((filePath, diags) {
      if (PathMapper.isInWorkspace(filePath, workspacePath)) {
        allDiagnostics[filePath] = diags;
      }
    });

    final totalErrors = allDiagnostics.values.fold<int>(
      0,
      (sum, diags) =>
          sum +
          diags.where((d) => d.severity == CodeDiagnosticSeverity.error).length,
    );
    final totalWarnings = allDiagnostics.values.fold<int>(
      0,
      (sum, diags) =>
          sum +
          diags
              .where((d) => d.severity == CodeDiagnosticSeverity.warning)
              .length,
    );
    final totalHints = allDiagnostics.values.fold<int>(
      0,
      (sum, diags) =>
          sum +
          diags.where((d) => d.severity == CodeDiagnosticSeverity.hint).length,
    );
    final totalProblems = totalErrors + totalWarnings + totalHints;

    final l10n = AppLocalizations.of(context)!;

    // Flatten and filter diagnostics into a sleek compact list.
    // By default (filter 0), hide noisy `info` hints when errors or warnings exist
    // so urgent problems are always visible without scrolling past style hints.
    final hideHintsByDefault =
        _problemsSeverityFilter == 0 && (totalErrors > 0 || totalWarnings > 0);
    final flatEntries = <MapEntry<String, CodeDiagnostic>>[];
    allDiagnostics.forEach((filePath, diags) {
      for (final d in diags) {
        if (hideHintsByDefault && d.severity == CodeDiagnosticSeverity.hint) {
          continue;
        }
        if (_problemsSeverityFilter == 1 &&
            d.severity != CodeDiagnosticSeverity.error)
          continue;
        if (_problemsSeverityFilter == 2 &&
            d.severity != CodeDiagnosticSeverity.warning)
          continue;
        if (_problemsSeverityFilter == 3 &&
            d.severity != CodeDiagnosticSeverity.hint)
          continue;
        flatEntries.add(MapEntry(filePath, d));
      }
    });

    Widget buildFilterPill(
      int index,
      String label,
      int count,
      Color color,
      IconData icon,
    ) {
      final isSelected = _problemsSeverityFilter == index;
      return InkWell(
        onTap: () => setState(() => _problemsSeverityFilter = index),
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isSelected
                  ? color.withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.07),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 11, color: isSelected ? color : Colors.white54),
              const SizedBox(width: 4),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? Colors.white : Colors.white60,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '$count',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final headerWidget = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  buildFilterPill(
                    0,
                    l10n.filterAll,
                    totalProblems,
                    Colors.cyanAccent,
                    LucideIcons.list_filter,
                  ),
                  const SizedBox(width: 6),
                  buildFilterPill(
                    1,
                    l10n.filterErrors,
                    totalErrors,
                    Colors.redAccent,
                    LucideIcons.circle_x,
                  ),
                  const SizedBox(width: 6),
                  buildFilterPill(
                    2,
                    l10n.filterWarnings,
                    totalWarnings,
                    Colors.amberAccent,
                    LucideIcons.triangle_alert,
                  ),
                  if (totalHints > 0) ...[
                    const SizedBox(width: 6),
                    buildFilterPill(
                      3,
                      l10n.filterInfo,
                      totalHints,
                      Colors.blueAccent,
                      LucideIcons.info,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (flatEntries.isEmpty) {
      return Column(
        children: [
          headerWidget,
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.greenAccent.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        LucideIcons.shield_check,
                        color: Colors.greenAccent,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.noErrorsFound,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            l10n.noErrorsDescription,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              color: Colors.white38,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    final hasMissingDepsError = flatEntries.any((entry) {
      final msg = entry.value.message.toLowerCase();
      return msg.contains("target of uri doesn't exist") ||
          msg.contains('pub get') ||
          msg.contains('package:flutter/');
    });

    return Column(
      children: [
        headerWidget,
        if (hasMissingDepsError)
          Container(
            margin: const EdgeInsets.fromLTRB(8, 6, 8, 2),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.amberAccent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.amberAccent.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  LucideIcons.package_search,
                  size: 14,
                  color: Colors.amberAccent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Не установлены зависимости Flutter/Dart. Запустите pub get:',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: Colors.amberAccent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    ref
                        .read(terminalTabsProvider.notifier)
                        .sendCommand('flutter pub get\n');
                    ref
                        .read(panelProvider.notifier)
                        .selectTab(PanelTab.terminal);
                  },
                  borderRadius: BorderRadius.circular(5),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amberAccent.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      'flutter pub get',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.amberAccent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            itemCount: flatEntries.length,
            separatorBuilder: (_, _) => const SizedBox(height: 3),
            itemBuilder: (context, index) {
              final entry = flatEntries[index];
              return _buildDiagnosticTile(entry.key, entry.value);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDiagnosticTile(String path, CodeDiagnostic d) {
    Color color;
    IconData icon;
    switch (d.severity) {
      case CodeDiagnosticSeverity.error:
        color = const Color(0xFFFF5555);
        icon = LucideIcons.circle_x;
        break;
      case CodeDiagnosticSeverity.warning:
        color = const Color(0xFFFFB86C);
        icon = LucideIcons.triangle_alert;
        break;
      case CodeDiagnosticSeverity.hint:
        color = const Color(0xFF58A6FF);
        icon = LucideIcons.info;
        break;
    }

    final fileName = path.split('/').last;
    final lineNum = d.range.index + 1;
    final colNum = d.range.start + 1;

    return Material(
      color: Colors.white.withValues(alpha: 0.02),
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: () async {
          await ref.read(editorProvider.notifier).openFile(
                path,
                line: d.range.index,
                column: d.range.start,
              );
        },
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border(left: BorderSide(color: color, width: 2.5)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 13),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  d.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 11.5,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '$fileName:$lineNum:$colNum',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.jetBrainsMono(
                      color: Colors.cyanAccent.withValues(alpha: 0.85),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () {
                  Clipboard.setData(
                    ClipboardData(
                      text: '$fileName:$lineNum:$colNum - ${d.message}',
                    ),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(AppLocalizations.of(context)!.errorCopied),
                      duration: const Duration(seconds: 1),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(4),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    LucideIcons.copy,
                    color: Colors.white38,
                    size: 12,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () async {
                  await ref.read(editorProvider.notifier).openFile(path);
                  if (!mounted) return;
                  {
                    final scaffold = Scaffold.maybeOf(context);
                    if (MediaQuery.sizeOf(context).width < 768 &&
                        scaffold != null &&
                        scaffold.hasEndDrawer) {
                      scaffold.openEndDrawer();
                    } else {
                      ref.read(panelProvider.notifier).closePanel();
                      ref.read(rightAiPanelOpenProvider.notifier).state = true;
                    }
                  }
                  final prompt =
                      'Пожалуйста, исправь следующую ошибку в файле $fileName на строке $lineNum:\n'
                      '```\n${d.message}\n```\n'
                      'Файл: $path\n'
                      'Изучи контекст и код вокруг строки $lineNum и примени исправление.';
                  ref.read(roxumChatProvider.notifier).setChatMode(
                        RoxumChatMode.agent,
                      );
                  await ref.read(roxumChatProvider.notifier).sendPrompt(prompt);
                },
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: const Color(0xFF818CF8).withValues(alpha: 0.45),
                      width: 0.7,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.sparkles,
                        color: Color(0xFFA5B4FC),
                        size: 10,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'AI Fix',
                        style: GoogleFonts.inter(
                          color: const Color(0xFFE0E7FF),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ОБНОВЛЕННОЕ ХАКЕРСКОЕ КОНТЕКСТНОЕ МЕНЮ (Как в Termux)
  void _showTerminalContextMenu(
    BuildContext context,
    Offset position,
    TerminalSession session, {
    bool fromToolbar = false,
  }) async {
    HapticFeedback.mediumImpact();
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    if (isMobile || fromToolbar) {
      _showMobileTerminalBottomSheet(context, session);
      return;
    }

    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final hasSelection = session.xtermViewController.selection != null;
    final l10n = AppLocalizations.of(context)!;

    final result = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy - 60,
        overlay.size.width - position.dx,
        overlay.size.height - position.dy,
      ),
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      elevation: 12,
      useRootNavigator: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      items: [
        PopupMenuItem(
          value: 'inline_selection',
          height: 38,
          child: Row(
            children: [
              const Icon(
                LucideIcons.mouse_pointer_click,
                size: 15,
                color: Colors.cyanAccent,
              ),
              const SizedBox(width: 10),
              Text(
                l10n.selectTextInTerminal,
                style: const TextStyle(color: Colors.cyanAccent, fontSize: 13),
              ),
            ],
          ),
        ),
        if (hasSelection)
          PopupMenuItem(
            value: 'copy',
            height: 38,
            child: Row(
              children: [
                const Icon(LucideIcons.copy, size: 15, color: Colors.white70),
                const SizedBox(width: 10),
                Text(
                  l10n.copy,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
        PopupMenuItem(
          value: 'copy_all',
          height: 38,
          child: Row(
            children: [
              const Icon(LucideIcons.files, size: 15, color: Colors.white70),
              const SizedBox(width: 10),
              Text(
                l10n.copyAll,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'paste',
          height: 38,
          child: Row(
            children: [
              const Icon(
                LucideIcons.clipboard_paste,
                size: 15,
                color: Colors.white70,
              ),
              const SizedBox(width: 10),
              Text(
                l10n.paste,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'split',
          height: 38,
          child: Row(
            children: [
              Icon(
                _isTerminalSplit ? LucideIcons.square : LucideIcons.columns_2,
                size: 15,
                color: Colors.cyanAccent,
              ),
              const SizedBox(width: 10),
              Text(
                _isTerminalSplit ? l10n.mergeScreen : l10n.splitScreen,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'wakelock',
          height: 38,
          child: Row(
            children: [
              Icon(
                LucideIcons.coffee,
                size: 15,
                color: _isWakelockEnabled
                    ? Colors.orangeAccent
                    : Colors.white70,
              ),
              const SizedBox(width: 10),
              Text(
                _isWakelockEnabled
                    ? l10n.keepScreenOnActive
                    : l10n.keepScreenOn,
                style: TextStyle(
                  color: _isWakelockEnabled
                      ? Colors.orangeAccent
                      : Colors.white,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem(
          value: 'ctrl_c',
          height: 38,
          child: Row(
            children: [
              const Icon(LucideIcons.square, size: 15, color: Colors.redAccent),
              const SizedBox(width: 10),
              Text(
                l10n.interruptProcess,
                style: const TextStyle(color: Colors.redAccent, fontSize: 13),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'clear',
          height: 38,
          child: Row(
            children: [
              const Icon(
                LucideIcons.trash_2,
                size: 15,
                color: Colors.orangeAccent,
              ),
              const SizedBox(width: 10),
              Text(
                l10n.clearTerminal,
                style: const TextStyle(
                  color: Colors.orangeAccent,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (!mounted || !context.mounted) return;

    if (result == 'inline_selection') {
      _toggleInlineSelectionMode(session);
    } else if (result == 'selection_mode') {
      _selectAllInTerminal(session);
    } else if (result == 'copy') {
      final selectedText = session.xtermViewController.selection != null
          ? session.xtermTerminal.buffer.getText(
              session.xtermViewController.selection!,
            )
          : '';
      if (selectedText.isNotEmpty) {
        final messenger = ScaffoldMessenger.of(context);
        final copiedMsg = AppLocalizations.of(context)!.copiedToClipboard;
        await Clipboard.setData(ClipboardData(text: selectedText));
        if (mounted && context.mounted) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(copiedMsg),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 1),
            ),
          );
        }
      }
      session.xtermViewController.clearSelection();
    } else if (result == 'copy_all') {
      _copyTerminalOutputDirect(session);
    } else if (result == 'paste') {
      _pasteToTerminal(session);
    } else if (result == 'ctrl_c') {
      session.pty.write(Uint8List.fromList([3]));
    } else if (result == 'clear') {
      session.xtermTerminal.eraseDisplay();
      session.xtermTerminal.eraseScrollbackOnly();
    } else if (result == 'split') {
      setState(() {
        _isTerminalSplit = !_isTerminalSplit;
        final sessions = ref.read(terminalTabsProvider);
        if (_isTerminalSplit && sessions.length < 2) {
          ref.read(terminalTabsProvider.notifier).createNewSession();
        }
      });
    } else if (result == 'wakelock') {
      _toggleWakelock();
    }
  }

  void _showMobileTerminalBottomSheet(
    BuildContext context,
    TerminalSession session,
  ) {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.only(top: 8, bottom: 20),
          decoration: BoxDecoration(
            color: Theme.of(ctx).colorScheme.surfaceContainerHigh,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.all(
              color: Theme.of(ctx).colorScheme.outlineVariant,
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: session.isExited
                              ? Colors.redAccent
                              : Colors.greenAccent,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        session.title,
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(
                          LucideIcons.x,
                          size: 16,
                          color: Colors.white54,
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 12, color: Colors.white10),
                _buildMenuTile(
                  icon: LucideIcons.mouse_pointer_click,
                  iconColor: Colors.cyanAccent,
                  title: _inlineSelectionMode
                      ? l10n.closeSelection
                      : l10n.selectTextInTerminal,
                  subtitle: l10n.selectTextInTerminal,
                  onTap: () {
                    Navigator.pop(ctx);
                    _toggleInlineSelectionMode(session);
                  },
                ),
                _buildMenuTile(
                  icon: LucideIcons.copy,
                  iconColor: Colors.greenAccent,
                  title: l10n.copyAll,
                  subtitle: l10n.copyAll,
                  onTap: () {
                    Navigator.pop(ctx);
                    _copyTerminalOutputDirect(session);
                  },
                ),
                _buildMenuTile(
                  icon: LucideIcons.clipboard_paste,
                  iconColor: Colors.blueAccent,
                  title: l10n.paste,
                  subtitle: l10n.paste,
                  onTap: () {
                    Navigator.pop(ctx);
                    _pasteToTerminal(session);
                  },
                ),
                _buildMenuTile(
                  icon: LucideIcons.square,
                  iconColor: Colors.redAccent,
                  title: l10n.interruptProcess,
                  subtitle: l10n.interruptProcess,
                  onTap: () {
                    Navigator.pop(ctx);
                    session.pty.write(Uint8List.fromList([3]));
                  },
                ),
                _buildMenuTile(
                  icon: LucideIcons.trash_2,
                  iconColor: Colors.orangeAccent,
                  title: l10n.clearTerminal,
                  subtitle: l10n.clearTerminal,
                  onTap: () {
                    Navigator.pop(ctx);
                    session.xtermTerminal.eraseDisplay();
                    session.xtermTerminal.eraseScrollbackOnly();
                  },
                ),
                _buildMenuTile(
                  icon: LucideIcons.refresh_cw,
                  iconColor: Colors.purpleAccent,
                  title: l10n.newSession,
                  subtitle: session.title,
                  onTap: () {
                    Navigator.pop(ctx);
                    final tabsNotifier = ref.read(
                      terminalTabsProvider.notifier,
                    );
                    final idx = ref.read(terminalTabsProvider).indexOf(session);
                    if (idx != -1) {
                      tabsNotifier.restartSession(idx);
                    }
                  },
                ),
                _buildMenuTile(
                  icon: _isTerminalSplit
                      ? LucideIcons.square
                      : LucideIcons.columns_2,
                  iconColor: Colors.cyanAccent,
                  title: _isTerminalSplit ? l10n.mergeScreen : l10n.splitScreen,
                  subtitle: l10n.splitScreen,
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _isTerminalSplit = !_isTerminalSplit;
                      final sessions = ref.read(terminalTabsProvider);
                      if (_isTerminalSplit && sessions.length < 2) {
                        ref
                            .read(terminalTabsProvider.notifier)
                            .createNewSession();
                      }
                    });
                  },
                ),
                _buildMenuTile(
                  icon: LucideIcons.coffee,
                  iconColor: _isWakelockEnabled
                      ? Colors.orangeAccent
                      : Colors.white60,
                  title: _isWakelockEnabled
                      ? l10n.keepScreenOnActive
                      : l10n.keepScreenOn,
                  subtitle: l10n.keepScreenOn,
                  onTap: () {
                    Navigator.pop(ctx);
                    _toggleWakelock();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        color: Colors.white38,
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                LucideIcons.chevron_right,
                size: 14,
                color: Colors.white24,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPluginCommandsBar(TerminalSession session) {
    final pluginService = ref.watch(quantumPluginServiceProvider);
    final cmds = pluginService.activeTerminalCommands;
    if (cmds.isEmpty) return const SizedBox.shrink();

    final settings = ref.watch(settingsProvider);
    final brightness = Theme.of(context).brightness;
    final palette = resolveConduitPalette(settings.terminalTheme);
    final bg = palette.panelFor(brightness);
    final chipBg = palette.panelElevatedFor(brightness);
    final border = palette.borderFor(brightness);
    final fg = palette.foregroundFor(brightness);

    return Container(
      height: 30,
      decoration: BoxDecoration(
        color: bg,
        border: Border(
          top: BorderSide(color: border, width: 0.7),
          bottom: BorderSide(color: border.withValues(alpha: 0.6), width: 0.6),
        ),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        itemCount: cmds.length,
        separatorBuilder: (context, index) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final item = cmds[index];
          return Tooltip(
            message: item.description.isNotEmpty
                ? '${item.description}\n${item.command}'
                : item.command,
            child: InkWell(
              onTap: () {
                if (settings.hapticFeedback) {
                  HapticFeedback.selectionClick();
                }
                session.pty.write(
                  Uint8List.fromList(utf8.encode('${item.command}\n')),
                );
              },
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: border, width: 0.7),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(item.icon, size: 11, color: palette.accent),
                    const SizedBox(width: 5),
                    Text(
                      item.name,
                      style: TextStyle(
                        color: fg,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        fontFamily: resolveBundledMonoFont(
                          settings.terminalFontFamily,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  TerminalKeyboardItem? _mapCustomKeyToKeyboardItem(CustomVirtualKey key) {
    final id = key.id.trim().toLowerCase();
    final val = key.value.trim();
    final valLower = val.toLowerCase();

    // Legacy SHIFT toggle has no modifier slot in ConduitKeyboardController.
    if (id == 'shift' && valLower == 'shift') return null;

    if (id == 'esc' || val == '\x1b') {
      return const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.escape);
    }
    if (id == 'tab' || val == '\t') {
      return const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.tab);
    }
    if (id == 'ctrl' || valLower == 'ctrl') {
      return const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.control);
    }
    if (id == 'alt' || valLower == 'alt') {
      return const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.alt);
    }
    if (id == 'paste' || valLower == 'paste') {
      return const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.paste);
    }
    if (id == 'cc' || valLower == 'ctrl+c' || val == '\x03') {
      return const TerminalKeyboardItem.builtIn(
        TerminalKeyboardAction.controlC,
      );
    }
    if (id == 'cd' || valLower == 'ctrl+d' || val == '\x04') {
      return const TerminalKeyboardItem.builtIn(
        TerminalKeyboardAction.controlD,
      );
    }
    if (id == 'cz' || valLower == 'ctrl+z' || val == '\x1a') {
      return const TerminalKeyboardItem.builtIn(
        TerminalKeyboardAction.controlZ,
      );
    }
    if (id == 'cl' || valLower == 'ctrl+l' || val == '\x0c') {
      return const TerminalKeyboardItem.builtIn(
        TerminalKeyboardAction.controlL,
      );
    }
    if (id == 'arr_u' || id == 'up' || val == '\x1b[A') {
      return const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.arrowUp);
    }
    if (id == 'arr_d' || id == 'down' || val == '\x1b[B') {
      return const TerminalKeyboardItem.builtIn(
        TerminalKeyboardAction.arrowDown,
      );
    }
    if (id == 'arr_l' || id == 'left' || val == '\x1b[D') {
      return const TerminalKeyboardItem.builtIn(
        TerminalKeyboardAction.arrowLeft,
      );
    }
    if (id == 'arr_r' || id == 'right' || val == '\x1b[C') {
      return const TerminalKeyboardItem.builtIn(
        TerminalKeyboardAction.arrowRight,
      );
    }
    if (id == 'home' || val == '\x1b[H') {
      return const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.home);
    }
    if (id == 'end' || val == '\x1b[F') {
      return const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.end);
    }
    if (id == 'pgup' || val == '\x1b[5~') {
      return const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.pageUp);
    }
    if (id == 'pgdn' || val == '\x1b[6~') {
      return const TerminalKeyboardItem.builtIn(
        TerminalKeyboardAction.pageDown,
      );
    }
    if (id == 'fn' || valLower == 'fn') {
      return const TerminalKeyboardItem.builtIn(
        TerminalKeyboardAction.functionKeys,
      );
    }
    if (val == ':') {
      return const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.colon);
    }
    if (val == '/') {
      return const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.slash);
    }
    if (val == '|') {
      return const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.pipe);
    }
    if (val == '-') {
      return const TerminalKeyboardItem.builtIn(TerminalKeyboardAction.dash);
    }
    if (key.value.isEmpty) return null;

    return TerminalKeyboardItem(
      id: key.id.isNotEmpty ? key.id : key.label,
      kind: TerminalKeyboardItemKind.customText,
      label: key.label.isNotEmpty ? key.label : key.value,
      text: key.value,
    );
  }

  List<TerminalKeyboardRow>? _buildCustomKeyboardRows(
    TerminalUiLayoutConfig? layout,
  ) {
    if (layout == null || layout.keys.isEmpty) return null;
    final enabledKeys = layout.keys.where((k) => k.isEnabled).toList();
    if (enabledKeys.isEmpty) return null;

    final rowHeight = clampTerminalKeyboardRowHeight(
      layout.isCompact ? (layout.keyHeight + 6.0) : (layout.keyHeight + 11.0),
    );
    final row1 = <TerminalKeyboardItem>[];
    final row2 = <TerminalKeyboardItem>[];
    for (final key in enabledKeys) {
      final mapped = _mapCustomKeyToKeyboardItem(key);
      if (mapped == null) continue;
      if (key.row == 2) {
        row2.add(mapped);
      } else {
        row1.add(mapped);
      }
    }

    final rows = <TerminalKeyboardRow>[];
    if (row1.isNotEmpty) {
      rows.add(TerminalKeyboardRow(items: row1, height: rowHeight));
    }
    if (row2.isNotEmpty) {
      rows.add(TerminalKeyboardRow(items: row2, height: rowHeight));
    }
    return rows.isEmpty ? null : rows;
  }

  Widget _buildVirtualKeys(
    List<TerminalSession> sessions,
    TerminalTabsNotifier notifier,
  ) {
    if (sessions.isEmpty || notifier.currentIndex >= sessions.length) {
      return const SizedBox.shrink();
    }
    final currentSession = sessions[notifier.currentIndex];
    final settings = ref.watch(settingsProvider);
    final layout = ref.watch(quantumPluginServiceProvider).terminalLayout;
    final palette = resolveConduitPalette(settings.terminalTheme);
    final brightness = Theme.of(context).brightness;
    final keyId = currentSession.id;
    final customRows = _buildCustomKeyboardRows(layout);
    final keyFontSize = (layout?.keyFontSize ?? 12.0).clamp(9.0, 18.0);

    return ConduitKeyboardBar(
      terminal: currentSession.xtermTerminal,
      keyboardController: currentSession.keyboardController,
      focusNode: _getFocusNode(keyId),
      palette: palette,
      brightness: brightness,
      fullscreen: ref.watch(panelProvider).isMaximized,
      hapticFeedback: settings.hapticFeedback,
      keyFontSize: keyFontSize,
      rows: customRows,
      onToggleFullscreen: widget.onlyTerminal
          ? null
          : () {
              ref.read(panelProvider.notifier).toggleMaximized();
            },
      onToggleKeyboard: () {
        final isOpen =
            _isKeyboardVisible ||
            _isMobileKeyboardActive ||
            _readKeyboardOpenFromView();
        if (isOpen) {
          _closeTerminalKeyboard(currentSession);
        } else {
          _openTerminalKeyboard(currentSession);
        }
      },
      onPaste: () => _pasteToTerminal(currentSession),
    );
  }

  String _getFontFamily(String fontName) => resolveBundledMonoFont(fontName);

  Future<void> _copySelection(TerminalSession session) async {
    final selection = session.xtermViewController.selection;
    String text = '';
    bool hasSel = false;
    if (selection != null) {
      text = session.xtermTerminal.buffer.getText(selection);
      session.xtermViewController.clearSelection();
      hasSel = true;
    } else {
      text = _extractTerminalText(session.xtermTerminal);
    }
    if (text.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              hasSel
                  ? AppLocalizations.of(context)!.copiedToClipboard
                  : AppLocalizations.of(context)!.copyAll,
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    }
  }

  Future<void> _pasteToTerminal(TerminalSession session) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text != null && text.isNotEmpty) {
      final sanitized = _sanitizeTerminalInput(
        text,
      ).replaceAll(_trailingNewlineRe, '');
      if (sanitized.isEmpty) return;
      if (session.xtermTerminal.bracketedPasteMode) {
        session.xtermTerminal.paste(sanitized);
      } else {
        session.pty.write(Uint8List.fromList(utf8.encode(sanitized)));
      }
    }
  }

  void _selectAllInTerminal(TerminalSession session) {
    final buffer = session.xtermTerminal.buffer;
    if (buffer.height == 0) return;
    final firstLine = buffer.lines[0];
    final lastLine = buffer.lines[buffer.height - 1];
    final base = xt.CellAnchor(0, owner: firstLine);
    final extent = xt.CellAnchor(lastLine.length, owner: lastLine);
    session.xtermViewController.setSelection(base, extent);
  }
}

class _SuggestionBox extends StatefulWidget {
  final List<String> suggestions;
  final int selectedSuggestionIndex;
  final TerminalSession session;
  final Function(TerminalSession, String) onAccept;

  const _SuggestionBox({
    required this.suggestions,
    required this.selectedSuggestionIndex,
    required this.session,
    required this.onAccept,
  });

  @override
  State<_SuggestionBox> createState() => _SuggestionBoxState();
}

class _SuggestionBoxState extends State<_SuggestionBox> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const itemHeight = 36.0;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isKeyboardOpen = bottomInset > 20;
    final maxHeight = (widget.suggestions.length * itemHeight).clamp(
      0.0,
      isKeyboardOpen ? 95.0 : 180.0,
    );

    return Positioned(
      left: 16,
      right: 16,
      bottom: 16,
      child: Material(
        color: Colors.transparent,
        child: Container(
          height: maxHeight,
          decoration: BoxDecoration(
            color: Theme.of(context)
                .colorScheme
                .surfaceContainerHigh
                .withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: RawScrollbar(
            thumbVisibility: true,
            thumbColor: Colors.white.withValues(alpha: 0.15),
            controller: _scrollController,
            child: ListView.builder(
              controller: _scrollController,
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemExtent: itemHeight,
              itemCount: widget.suggestions.length,
              itemBuilder: (context, index) {
                final suggestion = widget.suggestions[index];
                final isSelected = index == widget.selectedSuggestionIndex;
                final isDirectory = suggestion.endsWith('/');
                final isPath = suggestion.contains('/');

                return InkWell(
                  onTap: () => widget.onAccept(widget.session, suggestion),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    color: isSelected
                        ? Colors.cyanAccent.withValues(alpha: 0.15)
                        : Colors.transparent,
                    child: Row(
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: isDirectory
                                ? Colors.amber.withValues(alpha: 0.1)
                                : isPath
                                ? Colors.blueAccent.withValues(alpha: 0.1)
                                : Colors.greenAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Icon(
                            isDirectory
                                ? LucideIcons.folder
                                : isPath
                                ? LucideIcons.file
                                : LucideIcons.terminal,
                            size: 12,
                            color: isDirectory
                                ? Colors.amber
                                : isPath
                                ? Colors.blueAccent
                                : Colors.greenAccent,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            suggestion,
                            style: GoogleFonts.jetBrainsMono(
                              color: isSelected
                                  ? Colors.cyanAccent
                                  : Colors.white70,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!isPath)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.greenAccent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'cmd',
                              style: GoogleFonts.inter(
                                color: Colors.greenAccent,
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        if (isDirectory)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'dir',
                              style: GoogleFonts.inter(
                                color: Colors.amber,
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        if (isPath && !isDirectory)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blueAccent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'file',
                              style: GoogleFonts.inter(
                                color: Colors.blueAccent,
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class CollapsibleConsole extends StatefulWidget {
  final String content;
  const CollapsibleConsole({super.key, required this.content});

  @override
  State<CollapsibleConsole> createState() => _CollapsibleConsoleState();
}

class _CollapsibleConsoleState extends State<CollapsibleConsole> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black12,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.terminal,
                    size: 12,
                    color: Colors.white54,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Console Log',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 10,
                      color: Colors.white54,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _isExpanded
                        ? LucideIcons.chevron_up
                        : LucideIcons.chevron_down,
                    size: 12,
                    color: Colors.white54,
                  ),
                ],
              ),
            ),
          ),
          if (_isExpanded)
            Container(
              padding: const EdgeInsets.all(10),
              color: Colors.black26,
              child: SelectableText(
                widget.content.trim(),
                style: GoogleFonts.jetBrainsMono(
                  color: Colors.white70,
                  fontSize: 10.5,
                  height: 1.4,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

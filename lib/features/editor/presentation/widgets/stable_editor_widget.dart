import 'dart:async';

import 'package:code_forge/code_forge.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:quantum_ide/core/providers/locale_provider.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/models/code_diagnostic.dart';
import 'package:quantum_ide/core/services/diff_service.dart';
import 'package:quantum_ide/core/services/inline_completion_service.dart';
import 'package:quantum_ide/core/services/language_service.dart';
import 'package:quantum_ide/core/services/lsp_service.dart';
import 'package:quantum_ide/core/services/quantum_plugin_service.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/core/theme/bundled_fonts.dart';
import 'package:quantum_ide/core/theme/conduit_palette.dart';
import 'package:quantum_ide/features/terminal/conduit/conduit_appearance_sheet.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/features/editor/presentation/handlers/editor_suggestion_engine.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/code_find_panel.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/image_viewer_panel.dart';
import 'package:quantum_ide/features/editor/utils/forge_controller_ext.dart';
import 'package:quantum_ide/features/terminal/presentation/notifiers/terminal_tabs_notifier.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';
import 'package:re_highlight/languages/cpp.dart';
import 'package:re_highlight/languages/dart.dart';
import 'package:re_highlight/languages/java.dart';
import 'package:re_highlight/languages/javascript.dart';
import 'package:re_highlight/languages/json.dart';
import 'package:re_highlight/languages/markdown.dart';
import 'package:re_highlight/languages/php.dart';
import 'package:re_highlight/languages/python.dart';
import 'package:re_highlight/languages/xml.dart';
import 'package:re_highlight/languages/yaml.dart';
import 'package:re_highlight/re_highlight.dart';
import 'package:re_highlight/styles/androidstudio.dart';
import 'package:re_highlight/styles/atom-one-dark.dart';
import 'package:re_highlight/styles/github-dark-dimmed.dart';
import 'package:re_highlight/styles/github-dark.dart';
import 'package:re_highlight/styles/monokai.dart';
import 'package:re_highlight/styles/night-owl.dart';
import 'package:re_highlight/styles/nord.dart';
import 'package:re_highlight/styles/tokyo-night-dark.dart';
import 'package:re_highlight/styles/vs2015.dart';

import '../../../../core/theme/editor_syntax_themes.dart';

/// Единственный редактор кода IDE: `code_forge` (rope + виртуальная отрисовка
/// строк, как в Zed). Контроллер [EditorFile.controller] — единственный
/// источник правды о тексте, поэтому никакого копирования текста между
/// несколькими редакторами нет.
class StableEditorWidget extends ConsumerStatefulWidget {
  final EditorFile file;
  final SettingsState settings;

  const StableEditorWidget({
    super.key,
    required this.file,
    required this.settings,
  });

  @override
  ConsumerState<StableEditorWidget> createState() => StableEditorWidgetState();
}

class StableEditorWidgetState extends ConsumerState<StableEditorWidget> {
  late final FindController _findController;
  late final EditorSuggestionEngine _suggestions;
  StateController<FindController?>? _activeFindNotifier;

  final Map<int, Offset> _pinchPointers = {};
  double _pinchInitialDistance = 0.0;
  double _pinchInitialFontSize = 14.0;

  Timer? _aiTimer;
  CancelToken? _aiCancel;
  int _seenVersion = 0;
  int _seenLength = 0;
  int _seenLine = -1;
  String _seenComposing = '';
  int _aiVersion = -1;
  List<CodeDiagnostic> _lineDiagnostics = const [];

  static final Map<String, Map<String, TextStyle>> _themeStyles = {
    'atom-one-dark': atomOneDarkTheme,
    'tokyo-night': tokyoNightDarkTheme,
    'dracula': draculaTheme,
    'catppuccin': catppuccinMochaTheme,
    'aurora-neon': auroraNeonTheme,
    'night-owl': nightOwlTheme,
    'github-dark': githubDarkTheme,
    'github-dark-dimmed': githubDarkDimmedTheme,
    'nord': nordTheme,
    'monokai': monokaiTheme,
    'android-studio': androidstudioTheme,
  };

  CodeForgeController get _controller => widget.file.controller;

  String _fontFamily(String name) => resolveBundledMonoFont(name);

  @override
  void initState() {
    super.initState();
    final c = _controller;
    c.useSpaceAsTab = true;
    c.tabSize = 2;
    c.enableLocalSuggestions = false;

    _findController = FindController(c);
    _suggestions = EditorSuggestionEngine(
      controller: c,
      filePath: widget.file.path,
      lsp: ref.read(lspServiceProvider),
    );
    _seenVersion = c.contentVersion;
    _seenLength = c.length;
    _seenLine = c.cursorLine;
    c.addListener(_onControllerChanged);

    _pushDiagnostics(widget.file.diagnostics);
    _syncLineDiagnostics(notify: false);
    _pushDiffDecorations(widget.file.diffMarkers);

    _activeFindNotifier = ref.read(activeFindControllerProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _activeFindNotifier?.state = _findController;
    });
  }

  @override
  void didUpdateWidget(StableEditorWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.file.diagnostics != oldWidget.file.diagnostics) {
      _pushDiagnostics(widget.file.diagnostics);
    }
    if (widget.file.diffMarkers != oldWidget.file.diffMarkers) {
      _pushDiffDecorations(widget.file.diffMarkers);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _aiTimer?.cancel();
    _aiCancel?.cancel();
    _suggestions.dispose();
    final notifier = _activeFindNotifier;
    if (notifier != null && notifier.mounted && notifier.state == _findController) {
      notifier.state = null;
    }
    _findController.dispose();
    super.dispose();
  }

  // ─── Реакция на изменения контроллера ────────────────────────────────────

  void _onControllerChanged() {
    final c = _controller;
    final version = c.contentVersion;
    final composingText = c.imeComposition?.displayText ?? '';
    final curLine = c.cursorLine;

    if (version == _seenVersion && composingText == _seenComposing) {
      // Cursor moved without editing text: dismiss stale suggestions if user
      // jumped to another line or created a selection.
      if ((!c.selection.isCollapsed || curLine != _seenLine) &&
          c.suggestionsNotifier.value != null) {
        _suggestions.dismiss();
      }
      if (curLine != _seenLine) {
        _seenLine = curLine;
        _syncLineDiagnostics();
      }
      return;
    }

    final prevLength = _seenLength;
    final lineChanged = curLine != _seenLine;
    _seenVersion = version;
    _seenLength = c.length;
    _seenComposing = composingText;
    _seenLine = curLine;
    if (lineChanged) {
      _syncLineDiagnostics();
    }

    // CodeForge buffers normal single-line keystrokes in `_bufferLineText`
    // (`isBufferActive == true`) WITHOUT setting `dirtyRegion`, whereas full
    // document reloads set `dirtyRegion = 0..length` with `isBufferActive == false`.
    final region = c.dirtyRegion;
    final lengthDelta = (c.length - prevLength).abs();
    final isFullReload = !c.isBufferActive &&
        composingText.isEmpty &&
        region != null &&
        region.start == 0 &&
        region.end == c.length &&
        lengthDelta > 64;
    if (isFullReload) {
      _suggestions.dismiss();
      return;
    }

    final isSingleLineEdit = c.isBufferActive ||
        composingText.isNotEmpty ||
        (region != null && (region.end - region.start) <= 2) ||
        lengthDelta <= 2;

    if (widget.settings.autoCompletion && isSingleLineEdit) {
      _suggestions.onTextChanged();
    } else if (!isSingleLineEdit) {
      // Multi-char replacement (e.g. accepting a completion or pasting a block).
      _suggestions.dismiss();
    }
    _scheduleAiCompletion();
  }

  void _scheduleAiCompletion() {
    _aiTimer?.cancel();
    _aiCancel?.cancel();
    if (!widget.settings.aiAutoCompletion) return;
    final c = _controller;
    if (c.length < 8) return;

    final version = c.contentVersion;
    _aiTimer = Timer(const Duration(milliseconds: 1100), () async {
      if (!mounted || c.contentVersion != version || _aiVersion == version) return;
      if (!c.selection.isCollapsed) return;
      _aiVersion = version;

      final chat = ref.read(roxumChatProvider.notifier);
      final models = chat.availableModels(ref.read(settingsProvider));
      if (models.isEmpty) return;

      final cancel = CancelToken();
      _aiCancel = cancel;
      final pos = c.cursorPosition;
      final suggestion = await InlineCompletionService.complete(
        text: c.text,
        cursorOffset: c.cursorOffset,
        models: models,
        selectedModelId: ref.read(roxumChatProvider).selectedModelId,
        filePath: widget.file.path,
        cancelToken: cancel,
      );
      if (!mounted || cancel.isCancelled || c.contentVersion != version) return;
      if (suggestion == null || suggestion.isEmpty) return;
      c.setGhostText(GhostText(line: pos.line, column: pos.column, text: suggestion));
    });
  }

  // ─── Диагностика и diff ──────────────────────────────────────────────────

  void _pushDiagnostics(List<CodeDiagnostic> diagnostics) {
    _controller.diagnosticsNotifier.value = [
      for (final d in diagnostics)
        LspErrors(
          severity: switch (d.severity) {
            CodeDiagnosticSeverity.error => 1,
            CodeDiagnosticSeverity.warning => 2,
            CodeDiagnosticSeverity.hint => 4,
          },
          range: {
            'start': {'line': d.range.index, 'character': d.range.start},
            'end': {'line': d.range.index, 'character': d.range.end},
          },
          message: d.message,
        ),
    ];
    _syncLineDiagnostics();
  }

  void _syncLineDiagnostics({bool notify = true}) {
    final curLine = _controller.cursorLine;
    final next = widget.file.diagnostics
        .where((d) => d.range.index == curLine)
        .toList(growable: false);
    final changed = next.length != _lineDiagnostics.length ||
        [
          for (int i = 0; i < next.length; i++)
            next[i].message == _lineDiagnostics[i].message &&
                next[i].severity == _lineDiagnostics[i].severity,
        ].any((eq) => !eq);
    if (!changed) return;
    if (notify && mounted) {
      setState(() => _lineDiagnostics = next);
    } else {
      _lineDiagnostics = next;
    }
  }

  void _pushDiffDecorations(List<DiffMarker> markers) {
    if (markers.isEmpty) {
      _controller.clearGitDiffDecorations();
      return;
    }
    List<(int, int)> ranges(bool Function(DiffMarker) test) {
      final lines = markers.where(test).map((m) => m.line).toList()..sort();
      final result = <(int, int)>[];
      for (final line in lines) {
        if (result.isNotEmpty && result.last.$2 + 1 >= line) {
          result[result.length - 1] = (result.last.$1, line);
        } else {
          result.add((line, line));
        }
      }
      return result;
    }

    _controller.setGitDiffDecorations(
      addedRanges: ranges((m) => m.type == DiffType.added),
      modifiedRanges: ranges(
        (m) => m.type == DiffType.modified || m.type == DiffType.removed,
      ),
    );
  }

  // ─── Сборка ──────────────────────────────────────────────────────────────

  Map<String, TextStyle> _buildTheme(SettingsState settings, Color? canvas) {
    final base = _themeStyles[settings.editorTheme] ?? vs2015Theme;
    if (canvas == null) return base;
    final theme = Map<String, TextStyle>.from(base);
    theme['root'] = (base['root'] ?? const TextStyle()).copyWith(
      backgroundColor: canvas,
    );
    return theme;
  }

  Mode? _languageFor(String path) {
    final fromConfig = LanguageService.getConfigForFile(path)?.highlightMode;
    if (fromConfig != null) return fromConfig;
    switch (p.extension(path).toLowerCase()) {
      case '.dart':
        return langDart;
      case '.json':
      case '.arb':
        return langJson;
      case '.js':
      case '.jsx':
      case '.ts':
      case '.tsx':
      case '.mjs':
        return langJavascript;
      case '.yaml':
      case '.yml':
        return langYaml;
      case '.md':
      case '.markdown':
        return langMarkdown;
      case '.py':
        return langPython;
      case '.cpp':
      case '.cc':
      case '.c':
      case '.h':
      case '.hpp':
        return langCpp;
      case '.java':
      case '.kt':
      case '.kts':
        return langJava;
      case '.xml':
      case '.html':
      case '.svg':
        return langXml;
      case '.php':
        return langPhp;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    final file = widget.file;

    if (file.isImage) return ImageViewerPanel(file: file);

    final brightness = Theme.of(context).brightness;
    final palette = settings.syncAppWithTerminalPalette
        ? resolveConduitPalette(settings.terminalTheme)
        : null;
    final editorCanvas =
        palette?.canvasFor(brightness) ?? Theme.of(context).scaffoldBackgroundColor;
    final accent = palette?.accent ?? Theme.of(context).colorScheme.primary;
    final muted =
        palette?.mutedForegroundFor(brightness) ??
        Theme.of(context).colorScheme.onSurfaceVariant;
    final fontFamily = _fontFamily(settings.editorFontFamily);
    final isDark = brightness == Brightness.dark;
    final textColor =
        palette?.foregroundFor(brightness) ??
        Theme.of(context).colorScheme.onSurface;

    // The editor may live in a secondary FlutterView without the root
    // MaterialApp Localizations ancestor; framework widgets inside
    // CodeForge (selection toolbar etc.) call MaterialLocalizations.of
    // and threw null-check errors that blanked the editor into a grey
    // RenderErrorBox band on every text selection. Provide delegates
    // locally so the whole subtree is safe.
    final editorLocale = ref.watch(localeProvider);
    final editor = Localizations(
      locale: editorLocale,
      delegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      child: ColoredBox(
        color: editorCanvas,
        child: CodeForge(
      key: ValueKey('forge:${file.path}'),
      controller: _controller,
      undoController: file.undoController,
      findController: _findController,
      filePath: file.path,
      language: _languageFor(file.path),
      editorTheme: _buildTheme(settings, editorCanvas),
      tabSize: 2,
      innerPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      backgroundOpacity: 0,
      scrollbarDecoration: ScrollbarDecoration(
        thickness: 8,
        thumbColor: muted.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(4),
        showLineNumberIndicator: false,
      ),
      codeForgeFeatures: CodeForgeFeatures(
        lineWrap: settings.wordWrap,
        enableMinimap: settings.minimap,
        enableFolding: true,
        enableGuideLines: true,
        enableBracketPairMatching: true,
        enableGutter: settings.lineNumbers,
        enableGutterDivider: true,
        enableLocalSuggestions: false,
        enableKeyboardSuggestions: false,
        useSpaceAsTab: true,
        deleteFoldRangeOnDeletingFirstLine: true,
      ),
      codeForgeStyling: CodeForgeStyling(
        textStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: kBundledMonoFallbacks,
          fontSize: settings.fontSize,
          height: 1.4,
          fontFeatures: settings.editorFontLigatures
              ? null
              : const [FontFeature.disable('liga'), FontFeature.disable('calt')],
        ),
        selectionStyle: CodeSelectionStyle(
          cursorColor: palette?.foregroundFor(brightness) ?? accent,
          selectionColor: accent.withValues(alpha: 0.28),
          cursorBubbleColor: accent,
          currentLineColor:
              (palette?.panelElevatedFor(brightness) ??
                      Theme.of(context).colorScheme.surfaceContainerHigh)
                  .withValues(alpha: isDark ? 0.55 : 0.45),
        ),
        bracketPairStyle: BracketPairStyle(
          color: accent.withValues(alpha: 0.30),
          style: PaintingStyle.stroke,
        ),
        minimapStyle: MinimapStyle(
          width: 76,
          backgroundColor: editorCanvas,
          overlayColor: accent.withValues(alpha: 0.10),
          overlayHoverColor: accent.withValues(alpha: 0.20),
          overlayBorderRadius: 4,
        ),
        matchedWordStyle: MatchedWordStyle(
          currentMatchStyle: TextStyle(backgroundColor: accent.withValues(alpha: 0.55)),
          otherMatchStyle: TextStyle(backgroundColor: accent.withValues(alpha: 0.22)),
        ),
        ghostTextStyle: TextStyle(
          color: accent.withValues(alpha: 0.45),
          fontStyle: FontStyle.italic,
          fontFamily: fontFamily,
          fontSize: settings.fontSize,
        ),
        gutterStyle: GutterStyle(
          backgroundColor: editorCanvas,
          lineNumberStyle: TextStyle(
            color: muted,
            fontFamily: fontFamily,
            fontSize: (settings.fontSize * 0.88).clamp(11.0, 20.0),
          ),
          activeLineNumberColor: palette?.foregroundFor(brightness) ?? textColor,
          inactiveLineNumberColor: palette?.subtleForeground ?? muted,
          errorLineNumberColor: palette?.danger ?? Colors.redAccent,
          warningLineNumberColor: palette?.warning ?? Colors.orangeAccent,
          foldedIconColor: muted,
          unfoldedIconColor: palette?.subtleForeground ?? muted,
          foldedLineHighlightColor: accent.withValues(alpha: 0.10),
        ),
        suggestionStyle: SuggestionStyle(
          elevation: 8,
          backgroundColor: palette?.panelElevatedFor(brightness) ??
              Theme.of(context).colorScheme.surfaceContainerHigh,
          focusColor: accent.withValues(alpha: isDark ? 0.24 : 0.18),
          selectedBackgroundColor: accent.withValues(alpha: isDark ? 0.24 : 0.18),
          hoverColor: accent.withValues(alpha: 0.12),
          splashColor: accent.withValues(alpha: 0.22),
          borderColor: palette?.hairlineFor(brightness) ??
              Theme.of(context).colorScheme.outlineVariant,
          borderWidth: 1.0,
          itemHeight: 30.0,
          iconSize: 15.0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(
              color: palette?.hairlineFor(brightness) ??
                  Theme.of(context).colorScheme.outlineVariant,
              width: 1.0,
            ),
          ),
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 12.5,
            color: textColor,
          ),
          labelTextStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: textColor,
          ),
          detailTextStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 10.5,
            color: muted,
          ),
        ),
      ),
      lspSuggestionBuilder: (context, suggestion, isSelected) =>
          _buildSuggestionRow(
            suggestion: suggestion,
            isSelected: isSelected,
            fontFamily: fontFamily,
            textColor: textColor,
            mutedColor: muted,
            accentColor: accent,
          ),
      customCodeSnippets: _snippetsFor(file.path),
      customContextMenuItems: _contextMenuItems(context),
      finderBuilder: (context, finder) => CodeFindPanelView(controller: finder),
        ),
      ),
    );

    return Listener(
      onPointerDown: (e) {
        _pinchPointers[e.pointer] = e.position;
        if (_pinchPointers.length == 2) {
          final pts = _pinchPointers.values.toList();
          _pinchInitialDistance = (pts[0] - pts[1]).distance;
          _pinchInitialFontSize = widget.settings.fontSize;
        }
      },
      onPointerMove: (e) {
        _pinchPointers[e.pointer] = e.position;
        if (_pinchPointers.length == 2 && _pinchInitialDistance > 10) {
          final pts = _pinchPointers.values.toList();
          final scale = (pts[0] - pts[1]).distance / _pinchInitialDistance;
          final rounded =
              ((_pinchInitialFontSize * scale).clamp(11.0, 32.0) * 2).round() / 2.0;
          if ((rounded - widget.settings.fontSize).abs() >= 0.5) {
            ref.read(settingsProvider.notifier).setFontSize(rounded);
          }
        }
      },
      onPointerUp: (e) {
        _pinchPointers.remove(e.pointer);
        if (widget.settings.hardwareKeyboardMode) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            SystemChannels.textInput.invokeMethod('TextInput.hide');
          });
        }
      },
      onPointerCancel: (e) => _pinchPointers.remove(e.pointer),
      onPointerSignal: (e) {
        if (e is PointerScrollEvent && HardwareKeyboard.instance.isControlPressed) {
          final delta = e.scrollDelta.dy < 0 ? 1.0 : -1.0;
          final size = (widget.settings.fontSize + delta).clamp(11.0, 32.0);
          ref.read(settingsProvider.notifier).setFontSize(size);
        }
      },
      child: RepaintBoundary(
        child: Column(
          children: [
            Expanded(child: editor),
            if (_lineDiagnostics.isNotEmpty)
              _buildInlineDiagnosticBar(context, _lineDiagnostics),
          ],
        ),
      ),
    );
  }

  List<CustomCodeSnippet>? _snippetsFor(String path) {
    final config = LanguageService.getConfigForFile(path);
    final pluginSnippets = ref
        .watch(quantumPluginServiceProvider)
        .activeSnippets
        .where((s) => s.matchesFile(path))
        .toList();

    final list = <CustomCodeSnippet>[
      if (config != null)
        for (final s in config.snippets)
          CustomCodeSnippet(
            label: s.label,
            value: s.snippet,
            cursorLocations: {
              s.selection.baseOffset.clamp(0, s.snippet.length),
            },
          ),
      for (final ps in pluginSnippets)
        CustomCodeSnippet(
          label: ps.prefix,
          value: ps.body,
          cursorLocations: {ps.body.length},
        ),
    ];
    return list.isEmpty ? null : list;
  }

  List<CustomContextMenu> _contextMenuItems(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return [
      CustomContextMenu(
        label: 'Quick Fix',
        description: 'LSP / AI',
        onPress: () => _showQuickFixSheet(context),
      ),
      CustomContextMenu(
        label: l10n.usages,
        description: '',
        onPress: () => _findUsages(context),
      ),
      CustomContextMenu(
        label: l10n.rename,
        description: 'F2',
        onPress: () => _renameSymbol(context),
      ),
    ];
  }

  Widget _buildInlineDiagnosticBar(
    BuildContext context,
    List<CodeDiagnostic> lineDiags,
  ) {
    final primary = lineDiags.first;
    final cs = Theme.of(context).colorScheme;
    final isError = primary.severity == CodeDiagnosticSeverity.error;
    final isWarning = primary.severity == CodeDiagnosticSeverity.warning;
    final color = isError
        ? const Color(0xFFFF6B6B)
        : (isWarning ? Colors.amberAccent : const Color(0xFF38BDF8));
    final lowerMsg = primary.message.toLowerCase();
    final isMissingUri = lowerMsg.contains("target of uri doesn't exist") ||
        lowerMsg.contains('package:flutter/') ||
        lowerMsg.contains('pub get');

    return Material(
      color: cs.surfaceContainerHigh,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: color.withValues(alpha: 0.45), width: 1),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isError
                  ? LucideIcons.circle_x
                  : (isWarning ? LucideIcons.triangle_alert : LucideIcons.info),
              size: 14,
              color: color,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () => _showQuickFixSheet(context, diagnostic: primary),
                child: Text(
                  lineDiags.length > 1
                      ? '${primary.message} (+${lineDiags.length - 1})'
                      : primary.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: cs.onSurface,
                    height: 1.25,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            if (isMissingUri) ...[
              InkWell(
                onTap: () {
                  ref
                      .read(terminalTabsProvider.notifier)
                      .sendCommand('flutter pub get\n');
                  final panel = ref.read(panelProvider.notifier);
                  panel.selectTab(PanelTab.terminal);
                  panel.openPanel();
                },
                borderRadius: BorderRadius.circular(5),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amberAccent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: Colors.amberAccent.withValues(alpha: 0.5),
                      width: 0.7,
                    ),
                  ),
                  child: const Text(
                    'pub get',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.amberAccent,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 5),
            ],
            InkWell(
              onTap: () => _showQuickFixSheet(context, diagnostic: primary),
              borderRadius: BorderRadius.circular(5),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: color.withValues(alpha: 0.45),
                    width: 0.7,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.wrench, size: 11, color: color),
                    const SizedBox(width: 4),
                    Text(
                      'Fix',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 5),
            InkWell(
              onTap: () => _sendDiagnosticToAiFix(context, primary),
              borderRadius: BorderRadius.circular(5),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: const Color(0xFF818CF8).withValues(alpha: 0.5),
                    width: 0.7,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.sparkles,
                      size: 11,
                      color: Color(0xFFA5B4FC),
                    ),
                    SizedBox(width: 4),
                    Text(
                      'AI Fix',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFE0E7FF),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _sendDiagnosticToAiFix(BuildContext context, CodeDiagnostic d) {
    final path = widget.file.path;
    final fileName = p.basename(path);
    final lineNum = d.range.index + 1;
    final scaffold = Scaffold.maybeOf(context);
    if (MediaQuery.sizeOf(context).width < 768 &&
        scaffold != null &&
        scaffold.hasEndDrawer) {
      scaffold.openEndDrawer();
    } else {
      ref.read(rightAiPanelOpenProvider.notifier).state = true;
    }
    final prompt =
        'Пожалуйста, исправь следующую ошибку в файле $fileName на строке $lineNum:\n'
        '```\n${d.message}\n```\n'
        'Файл: $path\n'
        'Изучи контекст и код вокруг строки $lineNum и примени исправление.';
    ref.read(roxumChatProvider.notifier).setChatMode(RoxumChatMode.agent);
    ref.read(roxumChatProvider.notifier).sendPrompt(prompt);
  }

  Future<void> _showQuickFixSheet(
    BuildContext context, {
    CodeDiagnostic? diagnostic,
  }) async {
    final curLine = diagnostic?.range.index ?? _controller.cursorLine;
    final startCol = diagnostic?.range.start ?? 0;
    final endCol = diagnostic?.range.end ?? 200;
    final targetDiag = diagnostic ??
        (_lineDiagnostics.isNotEmpty ? _lineDiagnostics.first : null);
    final lsp = ref.read(lspServiceProvider);

    List<CodeAction> actions = const [];
    try {
      await lsp.onFileChanged(widget.file.path, _controller.text);
      actions = await lsp.getCodeActions(
        widget.file.path,
        curLine,
        startCol,
        curLine,
        endCol,
      );
    } catch (_) {}

    if (!context.mounted) return;
    final cs = Theme.of(context).colorScheme;
    final editableActions = actions.where((a) => a.edit != null).toList();
    final lowerMsg = (targetDiag?.message ?? '').toLowerCase();
    final isMissingUri = lowerMsg.contains("target of uri doesn't exist") ||
        lowerMsg.contains('package:flutter/') ||
        lowerMsg.contains('pub get');

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: cs.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.wrench, size: 16, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Quick Fix · строка ${curLine + 1}',
                      style: TextStyle(
                        color: cs.onSurface,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
              if (targetDiag != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    targetDiag.message,
                    style: TextStyle(
                      color: cs.onSurfaceVariant,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              if (isMissingUri)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    LucideIcons.package_search,
                    color: Colors.amberAccent,
                    size: 18,
                  ),
                  title: Text(
                    'Запустить flutter pub get',
                    style: TextStyle(color: cs.onSurface, fontSize: 13.5),
                  ),
                  subtitle: Text(
                    'Установит недостающие пакеты и уберёт ошибки импортов',
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 11.5),
                  ),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    ref
                        .read(terminalTabsProvider.notifier)
                        .sendCommand('flutter pub get\n');
                    final panel = ref.read(panelProvider.notifier);
                    panel.selectTab(PanelTab.terminal);
                    panel.openPanel();
                  },
                ),
              for (final action in editableActions)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    LucideIcons.sparkles,
                    color: cs.primary,
                    size: 18,
                  ),
                  title: Text(
                    action.title,
                    style: TextStyle(color: cs.onSurface, fontSize: 13.5),
                  ),
                  subtitle: action.kind != null
                      ? Text(
                          action.kind!,
                          style: TextStyle(
                            color: cs.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        )
                      : null,
                  onTap: () async {
                    Navigator.pop(sheetCtx);
                    await lsp.applyWorkspaceEdit(action.edit!);
                  },
                ),
              if (editableActions.isEmpty && !isMissingUri)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'LSP не предложил автоисправление для этой строки — используйте AI Fix ниже.',
                    style: TextStyle(
                      color: cs.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ),
              if (targetDiag != null)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    LucideIcons.bot,
                    color: Color(0xFFA5B4FC),
                    size: 18,
                  ),
                  title: Text(
                    'Исправить с помощью AI Fix (Roxum Agent)',
                    style: TextStyle(color: cs.onSurface, fontSize: 13.5),
                  ),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _sendDiagnosticToAiFix(context, targetDiag);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── LSP-действия ────────────────────────────────────────────────────────

  void _findUsages(BuildContext context) async {
    final locations = await ref.read(editorProvider.notifier).getReferences();
    if (locations.isEmpty || !context.mounted) return;
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: cs.surfaceContainerHigh,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              AppLocalizations.of(context)!.usages,
              style: TextStyle(
                color: cs.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 300),
            child: ListView.builder(
              itemCount: locations.length,
              itemBuilder: (context, index) {
                final loc = locations[index];
                final path = Uri.parse(loc.uri).toFilePath();
                return ListTile(
                  title: Text(
                    p.basename(path),
                    style: TextStyle(color: cs.onSurface, fontSize: 14),
                  ),
                  subtitle: Text(
                    'Line ${loc.range.start.line + 1}, Column ${loc.range.start.character + 1}',
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    ref.read(editorProvider.notifier).openFile(
                          path,
                          line: loc.range.start.line,
                          column: loc.range.start.character,
                        );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _renameSymbol(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final input = TextEditingController();
    final String? newName;
    try {
      newName = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: cs.surfaceContainerHigh,
          title: Text(l10n.rename, style: TextStyle(color: cs.onSurface)),
          content: TextField(
            controller: input,
            autofocus: true,
            style: TextStyle(color: cs.onSurface),
            decoration: InputDecoration(
              hintText: l10n.rename,
              hintStyle: TextStyle(color: cs.onSurfaceVariant),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, input.text),
              child: Text(l10n.ok),
            ),
          ],
        ),
      );
    } finally {
      input.dispose();
    }
    if (newName != null && newName.isNotEmpty) {
      ref.read(editorProvider.notifier).rename(newName);
    }
  }

  Widget _buildSuggestionRow({
    required LspCompletion suggestion,
    required bool isSelected,
    required String fontFamily,
    required Color textColor,
    required Color mutedColor,
    required Color accentColor,
  }) {
    final (IconData icon, Color color, String kindTag) = switch (suggestion.itemType) {
      CompletionItemType.keyword => (
          LucideIcons.key_round,
          const Color(0xFFC084FC),
          'kw',
        ),
      CompletionItemType.class_ ||
      CompletionItemType.struct ||
      CompletionItemType.interface => (
          LucideIcons.box,
          const Color(0xFFFBBF24),
          'class',
        ),
      CompletionItemType.method ||
      CompletionItemType.function ||
      CompletionItemType.constructor => (
          LucideIcons.braces,
          const Color(0xFF38BDF8),
          'fn',
        ),
      CompletionItemType.property ||
      CompletionItemType.field ||
      CompletionItemType.enumMember => (
          LucideIcons.wrench,
          const Color(0xFF34D399),
          'prop',
        ),
      CompletionItemType.variable ||
      CompletionItemType.constant => (
          LucideIcons.code,
          const Color(0xFF60A5FA),
          'var',
        ),
      CompletionItemType.snippet => (
          LucideIcons.sparkles,
          const Color(0xFFF472B6),
          'snip',
        ),
      CompletionItemType.typeParameter ||
      CompletionItemType.enum_ => (
          LucideIcons.tag,
          const Color(0xFFFB923C),
          'type',
        ),
      CompletionItemType.module ||
      CompletionItemType.file ||
      CompletionItemType.folder => (
          LucideIcons.file_code,
          const Color(0xFF94A3B8),
          'mod',
        ),
      _ => (
          LucideIcons.hash,
          mutedColor,
          'text',
        ),
    };

    final rawDetail = suggestion.completionItem['detail']?.toString().trim();
    final importHint = suggestion.importUri?.isNotEmpty == true
        ? suggestion.importUri!.first
        : null;
    final trailingText = (rawDetail != null && rawDetail.isNotEmpty)
        ? rawDetail
        : (importHint ?? kindTag);

    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: color.withValues(alpha: isSelected ? 0.25 : 0.14),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Icon(icon, size: 12.5, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            suggestion.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: fontFamily,
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              color: isSelected ? accentColor : textColor,
            ),
          ),
        ),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 96),
          child: Text(
            trailingText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: fontFamily,
              fontSize: 10.5,
              color: mutedColor.withValues(alpha: 0.85),
            ),
          ),
        ),
      ],
    );
  }
}

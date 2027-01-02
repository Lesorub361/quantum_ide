import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/storage/prefs_provider.dart';
import 'package:quantum_ide/core/storage/secure_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shared bounds for terminal font size across pinch-zoom and sliders.
const double kTerminalFontSizeMin = 8.0;
const double kTerminalFontSizeMax = 28.0;

class SettingsState {
  final ThemeMode themeMode;
  final double fontSize;
  final bool autoCompletion;
  final bool aiAutoCompletion;
  final bool wordWrap;
  final bool lineNumbers;
  final bool minimap;
  final bool autoSave;
  final double terminalFontSize;
  final String terminalTheme;
  final String terminalCursorStyle; // 'block' | 'bar' | 'underline'
  final double terminalBackgroundOpacity; // 0.65 .. 1.0
  final bool hapticFeedback;
  final bool showHiddenFiles;
  final String geminiModel;
  final String flexScheme;
  final int? customPrimaryColor;
  final String editorTheme;
  final String editorFontFamily;
  final String terminalFontFamily;
  final bool editorFontLigatures;
  final double glassmorphismOpacity;
  final bool formatOnSave;
  final bool hardwareKeyboardMode;
  final bool syncAppWithTerminalPalette;

  /// When true, Roxum asks for confirmation before destructive tools
  /// (writes, shell, installs, git commits, device input) instead of the
  /// default fully-autonomous allow-all.
  final bool agentConfirmDestructive;
  /// When true, Roxum AI Agent may run privileged root/Shizuku shell commands
  /// (`runRootCommand` or `runCommand(asRoot: true)`) on rooted devices.
  final bool agentAllowRoot;

  /// Optional dedicated web search API provider: `'auto'`, `'tavily'`, `'brave'`, or `'free'`.
  final String webSearchProvider;

  /// Securely stored Tavily / Brave Search API key (empty = free fallback scrapers).
  final String webSearchApiKey;

  /// When true, automatically routes light queries (Q&A / lookups) to a fast
  /// economical model while keeping heavy coding/debugging on the primary model.
  final bool agentAutoModelRouting;

  /// When true, runs an automatic read-only adversarial reviewer pass on large
  /// multi-file edits before presenting the final answer.
  final bool agentAdversarialReview;

  /// When true, injects the Red -> Green bugfix protocol for bug/crash prompts.
  final bool agentRedGreenBugfix;
  final String deepseekApiKey;
  final String openrouterApiKey;
  final String openaiApiKey;
  final String anthropicApiKey;
  final String geminiApiKey;
  final String groqApiKey;
  final String xaiApiKey;
  final String mistralApiKey;
  final String customApiBaseUrl;
  final String customApiModel;
  final String customApiKey;
  final String aiConnectionsJson;
  final bool isInitialized;

  SettingsState({
    this.themeMode = ThemeMode.dark,
    this.fontSize = 14.0,
    this.autoCompletion = true,
    this.aiAutoCompletion = true,
    this.wordWrap = false,
    this.lineNumbers = true,
    this.minimap = true,
    this.autoSave = true,
    this.terminalFontSize = 13.0,
    this.terminalTheme = 'catppuccin',
    this.terminalCursorStyle = 'block',
    this.terminalBackgroundOpacity = 1.0,
    this.hapticFeedback = true,
    this.showHiddenFiles = false,
    this.geminiModel = 'gemini-2.5-flash',
    this.flexScheme = 'deepBlue',
    this.customPrimaryColor,
    this.editorTheme = 'catppuccin',
    this.editorFontFamily = 'JetBrains Mono',
    this.terminalFontFamily = 'JetBrains Mono',
    this.editorFontLigatures = true,
    this.glassmorphismOpacity = 0.15,
    this.formatOnSave = false,
    this.hardwareKeyboardMode = false,
    this.syncAppWithTerminalPalette = true,
    this.agentConfirmDestructive = false,
    this.agentAllowRoot = false,
    this.webSearchProvider = 'auto',
    this.webSearchApiKey = '',
    this.agentAutoModelRouting = false,
    this.agentAdversarialReview = true,
    this.agentRedGreenBugfix = true,
    this.deepseekApiKey = '',
    this.openrouterApiKey = '',
    this.openaiApiKey = '',
    this.anthropicApiKey = '',
    this.geminiApiKey = '',
    this.groqApiKey = '',
    this.xaiApiKey = '',
    this.mistralApiKey = '',
    this.customApiBaseUrl = 'http://127.0.0.1:11434/v1',
    this.customApiModel = 'qwen2.5-coder:7b',
    this.customApiKey = '',
    this.aiConnectionsJson = '',
    this.isInitialized = false,
  });

  SettingsState copyWith({
    ThemeMode? themeMode,
    double? fontSize,
    bool? autoCompletion,
    bool? aiAutoCompletion,
    bool? wordWrap,
    bool? lineNumbers,
    bool? minimap,
    bool? autoSave,
    double? terminalFontSize,
    String? terminalTheme,
    String? terminalCursorStyle,
    double? terminalBackgroundOpacity,
    bool? hapticFeedback,
    bool? showHiddenFiles,
    String? geminiModel,
    String? flexScheme,
    int? customPrimaryColor,
    bool clearCustomColor = false,
    String? editorTheme,
    String? editorFontFamily,
    String? terminalFontFamily,
    bool? editorFontLigatures,
    double? glassmorphismOpacity,
    bool? formatOnSave,
    bool? hardwareKeyboardMode,
    bool? syncAppWithTerminalPalette,
    bool? agentConfirmDestructive,
    bool? agentAllowRoot,
    String? webSearchProvider,
    String? webSearchApiKey,
    bool? agentAutoModelRouting,
    bool? agentAdversarialReview,
    bool? agentRedGreenBugfix,
    String? deepseekApiKey,
    String? openrouterApiKey,
    String? openaiApiKey,
    String? anthropicApiKey,
    String? geminiApiKey,
    String? groqApiKey,
    String? xaiApiKey,
    String? mistralApiKey,
    String? customApiBaseUrl,
    String? customApiModel,
    String? customApiKey,
    String? aiConnectionsJson,
    bool? isInitialized,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      fontSize: fontSize ?? this.fontSize,
      autoCompletion: autoCompletion ?? this.autoCompletion,
      aiAutoCompletion: aiAutoCompletion ?? this.aiAutoCompletion,
      wordWrap: wordWrap ?? this.wordWrap,
      lineNumbers: lineNumbers ?? this.lineNumbers,
      minimap: minimap ?? this.minimap,
      autoSave: autoSave ?? this.autoSave,
      terminalFontSize: terminalFontSize ?? this.terminalFontSize,
      terminalTheme: terminalTheme ?? this.terminalTheme,
      terminalCursorStyle: terminalCursorStyle ?? this.terminalCursorStyle,
      terminalBackgroundOpacity:
          terminalBackgroundOpacity ?? this.terminalBackgroundOpacity,
      hapticFeedback: hapticFeedback ?? this.hapticFeedback,
      showHiddenFiles: showHiddenFiles ?? this.showHiddenFiles,
      geminiModel: geminiModel ?? this.geminiModel,
      flexScheme: flexScheme ?? this.flexScheme,
      customPrimaryColor: clearCustomColor
          ? null
          : (customPrimaryColor ?? this.customPrimaryColor),
      editorTheme: editorTheme ?? this.editorTheme,
      editorFontFamily: editorFontFamily ?? this.editorFontFamily,
      terminalFontFamily: terminalFontFamily ?? this.terminalFontFamily,
      editorFontLigatures: editorFontLigatures ?? this.editorFontLigatures,
      glassmorphismOpacity: glassmorphismOpacity ?? this.glassmorphismOpacity,
      formatOnSave: formatOnSave ?? this.formatOnSave,
      hardwareKeyboardMode: hardwareKeyboardMode ?? this.hardwareKeyboardMode,
      syncAppWithTerminalPalette:
          syncAppWithTerminalPalette ?? this.syncAppWithTerminalPalette,
      agentConfirmDestructive:
          agentConfirmDestructive ?? this.agentConfirmDestructive,
      agentAllowRoot: agentAllowRoot ?? this.agentAllowRoot,
      webSearchProvider: webSearchProvider ?? this.webSearchProvider,
      webSearchApiKey: webSearchApiKey ?? this.webSearchApiKey,
      agentAutoModelRouting:
          agentAutoModelRouting ?? this.agentAutoModelRouting,
      agentAdversarialReview:
          agentAdversarialReview ?? this.agentAdversarialReview,
      agentRedGreenBugfix: agentRedGreenBugfix ?? this.agentRedGreenBugfix,
      deepseekApiKey: deepseekApiKey ?? this.deepseekApiKey,
      openrouterApiKey: openrouterApiKey ?? this.openrouterApiKey,
      openaiApiKey: openaiApiKey ?? this.openaiApiKey,
      anthropicApiKey: anthropicApiKey ?? this.anthropicApiKey,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      groqApiKey: groqApiKey ?? this.groqApiKey,
      xaiApiKey: xaiApiKey ?? this.xaiApiKey,
      mistralApiKey: mistralApiKey ?? this.mistralApiKey,
      customApiBaseUrl: customApiBaseUrl ?? this.customApiBaseUrl,
      customApiModel: customApiModel ?? this.customApiModel,
      customApiKey: customApiKey ?? this.customApiKey,
      aiConnectionsJson: aiConnectionsJson ?? this.aiConnectionsJson,
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }
}

class SettingsService extends StateNotifier<SettingsState> {
  SettingsService(this._prefs, {SecureKeyStore? secureKeyStore})
      : _secureKeys = secureKeyStore ?? SecureKeyStore(),
        super(_loadFromPrefs(_prefs)) {
    // API keys live in the keystore, so they cannot be read synchronously.
    unawaited(_hydrateApiKeys());
  }

  final SharedPreferences _prefs;
  final SecureKeyStore _secureKeys;

  static const _keyTheme = 'settings_theme';
  static const _keyFontSize = 'settings_font_size';
  static const _keyAutoCompletion = 'settings_auto_completion';
  static const _keyAiAutoCompletion = 'settings_ai_auto_completion';
  static const _keyWordWrap = 'settings_word_wrap';
  static const _keyLineNumbers = 'settings_line_numbers';
  static const _keyMinimap = 'settings_minimap';
  static const _keyAutoSave = 'settings_auto_save';
  static const _keyTerminalFontSize = 'settings_terminal_font_size';
  static const _keyTerminalTheme = 'settings_terminal_theme';
  static const _keyTerminalCursorStyle = 'settings_terminal_cursor_style';
  static const _keyTerminalBgOpacity = 'settings_terminal_bg_opacity';
  static const _keyHapticFeedback = 'settings_haptic_feedback';
  static const _keyShowHiddenFiles = 'settings_show_hidden_files';
  static const _keyGeminiModel = 'settings_gemini_model';
  static const _keyFlexScheme = 'settings_flex_scheme';
  static const _keyCustomColor = 'settings_custom_color';
  static const _keyEditorTheme = 'settings_editor_theme';
  static const _keyEditorFontFamily = 'settings_editor_font_family';
  static const _keyTerminalFontFamily = 'settings_terminal_font_family';
  static const _keyEditorFontLigatures = 'settings_editor_font_ligatures';
  static const _keyGlassmorphismOpacity = 'settings_glassmorphism_opacity';
  static const _keyFormatOnSave = 'settings_format_on_save_v2';
  static const _keyHardwareKeyboard = 'settings_hardware_keyboard_mode';
  static const _keySyncPalette = 'settings_sync_app_with_terminal_palette';
  static const _keyAgentConfirmDestructive =
      'settings_agent_confirm_destructive';
  static const _keyAgentAllowRoot = 'settings_agent_allow_root';
  static const _keyWebSearchProvider = 'settings_web_search_provider';
  static const _keyWebSearchApiKey = 'settings_web_search_api_key';
  static const _keyAgentAutoModelRouting = 'settings_agent_auto_model_routing';
  static const _keyAgentAdversarialReview = 'settings_agent_adversarial_review';
  static const _keyAgentRedGreenBugfix = 'settings_agent_red_green_bugfix';
  static const _keyDeepseekApiKey = 'settings_deepseek_api_key';
  static const _keyOpenrouterApiKey = 'settings_openrouter_api_key';
  static const _keyOpenaiApiKey = 'settings_openai_api_key';
  static const _keyAnthropicApiKey = 'settings_anthropic_api_key';
  static const _keyGeminiApiKey = 'settings_gemini_api_key';
  static const _keyGroqApiKey = 'settings_groq_api_key';
  static const _keyXaiApiKey = 'settings_xai_api_key';
  static const _keyMistralApiKey = 'settings_mistral_api_key';
  static const _keyCustomApiBaseUrl = 'settings_custom_api_base_url';
  static const _keyCustomApiModel = 'settings_custom_api_model';
  static const _keyCustomApiKey = 'settings_custom_api_key';
  static const _keyAiConnections = 'settings_ai_connections';

  /// Legacy SharedPreferences key -> `SecureKeyStore` provider-config id.
  static const Map<String, String> _apiKeySecureIds = <String, String>{
    _keyDeepseekApiKey: 'settings-deepseek',
    _keyOpenrouterApiKey: 'settings-openrouter',
    _keyOpenaiApiKey: 'settings-openai',
    _keyAnthropicApiKey: 'settings-anthropic',
    _keyGeminiApiKey: 'settings-gemini',
    _keyGroqApiKey: 'settings-groq',
    _keyXaiApiKey: 'settings-xai',
    _keyMistralApiKey: 'settings-mistral',
    _keyCustomApiKey: 'settings-custom',
    _keyWebSearchApiKey: 'settings-web-search',
  };

  static SettingsState _loadFromPrefs(SharedPreferences prefs) {
    final savedGemini = prefs.getString(_keyGeminiModel);
    final rawTermFont = prefs.getDouble(_keyTerminalFontSize) ?? 13.0;
    final rawCursor = prefs.getString(_keyTerminalCursorStyle) ?? 'block';
    final rawOpacity = prefs.getDouble(_keyTerminalBgOpacity) ?? 1.0;
    return SettingsState(
      themeMode:
          ThemeMode.values[
              (prefs.getInt(_keyTheme) ?? ThemeMode.dark.index)
                  .clamp(0, ThemeMode.values.length - 1)],
      fontSize: (prefs.getDouble(_keyFontSize) ?? 14.0).clamp(8.0, 32.0),
      autoCompletion: prefs.getBool(_keyAutoCompletion) ?? true,
      aiAutoCompletion: prefs.getBool(_keyAiAutoCompletion) ?? true,
      wordWrap: prefs.getBool(_keyWordWrap) ?? false,
      lineNumbers: prefs.getBool(_keyLineNumbers) ?? true,
      minimap: prefs.getBool(_keyMinimap) ?? true,
      autoSave: prefs.getBool(_keyAutoSave) ?? true,
      terminalFontSize: rawTermFont.clamp(
        kTerminalFontSizeMin,
        kTerminalFontSizeMax,
      ),
      terminalTheme: prefs.getString(_keyTerminalTheme) ?? 'catppuccin',
      terminalCursorStyle:
          (rawCursor == 'bar' || rawCursor == 'underline') ? rawCursor : 'block',
      terminalBackgroundOpacity: rawOpacity.clamp(0.65, 1.0),
      hapticFeedback: prefs.getBool(_keyHapticFeedback) ?? true,
      showHiddenFiles: prefs.getBool(_keyShowHiddenFiles) ?? false,
      geminiModel: savedGemini == 'gemini-2.0-flash'
          ? 'gemini-2.5-flash'
          : (savedGemini ?? 'gemini-2.5-flash'),
      flexScheme: prefs.getString(_keyFlexScheme) ?? 'deepBlue',
      customPrimaryColor: prefs.getInt(_keyCustomColor),
      editorTheme: prefs.getString(_keyEditorTheme) ?? 'catppuccin',
      editorFontFamily:
          prefs.getString(_keyEditorFontFamily) ?? 'JetBrains Mono',
      terminalFontFamily:
          prefs.getString(_keyTerminalFontFamily) ?? 'JetBrains Mono',
      editorFontLigatures: prefs.getBool(_keyEditorFontLigatures) ?? true,
      glassmorphismOpacity:
          (prefs.getDouble(_keyGlassmorphismOpacity) ?? 0.15).clamp(0.0, 1.0),
      formatOnSave: prefs.getBool(_keyFormatOnSave) ?? false,
      hardwareKeyboardMode: prefs.getBool(_keyHardwareKeyboard) ?? false,
      syncAppWithTerminalPalette: prefs.getBool(_keySyncPalette) ?? true,
      agentConfirmDestructive:
          prefs.getBool(_keyAgentConfirmDestructive) ?? false,
      agentAllowRoot: prefs.getBool(_keyAgentAllowRoot) ?? false,
      webSearchProvider: prefs.getString(_keyWebSearchProvider) ?? 'auto',
      agentAutoModelRouting:
          prefs.getBool(_keyAgentAutoModelRouting) ?? false,
      agentAdversarialReview:
          prefs.getBool(_keyAgentAdversarialReview) ?? true,
      agentRedGreenBugfix: prefs.getBool(_keyAgentRedGreenBugfix) ?? true,
      customApiBaseUrl:
          prefs.getString(_keyCustomApiBaseUrl) ?? 'http://127.0.0.1:11434/v1',
      customApiModel: prefs.getString(_keyCustomApiModel) ?? 'qwen2.5-coder:7b',
      aiConnectionsJson: prefs.getString(_keyAiConnections) ?? '',
      isInitialized: true,
    );
  }

  /// Reads every provider key from the keystore, migrating any legacy
  /// plaintext copy out of SharedPreferences exactly once.
  Future<void> _hydrateApiKeys() async {
    final values = <String, String>{};
    for (final entry in _apiKeySecureIds.entries) {
      final prefsKey = entry.key;
      final secureId = entry.value;

      String? value;
      try {
        value = await _secureKeys.readProviderKey(secureId);
      } catch (e) {
        debugPrint('SettingsService: secure read failed ($secureId): $e');
      }

      if (value == null || value.isEmpty) {
        final legacy = _prefs.getString(prefsKey);
        if (legacy != null && legacy.isNotEmpty) {
          value = legacy;
          try {
            await _secureKeys.writeProviderKey(secureId, legacy);
            await _prefs.remove(prefsKey);
          } catch (e) {
            debugPrint('SettingsService: key migration failed ($prefsKey): $e');
          }
        }
      } else if (_prefs.containsKey(prefsKey)) {
        try {
          await _prefs.remove(prefsKey);
        } catch (e) {
          debugPrint('SettingsService: plaintext cleanup failed ($prefsKey): $e');
        }
      }

      values[prefsKey] = value ?? '';
    }

    if (!mounted) return;
    state = state.copyWith(
      deepseekApiKey: values[_keyDeepseekApiKey]!,
      openrouterApiKey: values[_keyOpenrouterApiKey]!,
      openaiApiKey: values[_keyOpenaiApiKey]!,
      anthropicApiKey: values[_keyAnthropicApiKey]!,
      geminiApiKey: values[_keyGeminiApiKey]!,
      groqApiKey: values[_keyGroqApiKey]!,
      xaiApiKey: values[_keyXaiApiKey]!,
      mistralApiKey: values[_keyMistralApiKey]!,
      customApiKey: values[_keyCustomApiKey]!,
      webSearchApiKey: values[_keyWebSearchApiKey]!,
    );
  }

  Future<bool> _writeApiKey(String prefsKey, String key) async {
    final secureId = _apiKeySecureIds[prefsKey]!;
    try {
      if (key.isEmpty) {
        await _secureKeys.deleteProviderKey(secureId);
      } else {
        await _secureKeys.writeProviderKey(secureId, key);
      }
      if (_prefs.containsKey(prefsKey)) {
        await _prefs.remove(prefsKey);
      }
      return true;
    } catch (e) {
      debugPrint('SettingsService: secure write failed ($secureId): $e');
      return false;
    }
  }

  Future<void> _update(SettingsState next, Future<bool> Function() write) async {
    state = next;
    await write();
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _update(state.copyWith(themeMode: mode), () => _prefs.setInt(_keyTheme, mode.index));

  Future<void> setSyncAppWithTerminalPalette(bool enabled) => _update(
    state.copyWith(syncAppWithTerminalPalette: enabled),
    () => _prefs.setBool(_keySyncPalette, enabled),
  );

  Future<void> applyWorkspacePreset({
    required String terminalTheme,
    required String editorTheme,
    required String fontFamily,
  }) async {
    state = state.copyWith(
      terminalTheme: terminalTheme,
      editorTheme: editorTheme,
      terminalFontFamily: fontFamily,
      editorFontFamily: fontFamily,
      syncAppWithTerminalPalette: true,
    );
    await _prefs.setString(_keyTerminalTheme, terminalTheme);
    await _prefs.setString(_keyEditorTheme, editorTheme);
    await _prefs.setString(_keyTerminalFontFamily, fontFamily);
    await _prefs.setString(_keyEditorFontFamily, fontFamily);
    await _prefs.setBool(_keySyncPalette, true);
  }

  Future<void> setFontSize(double size) {
    final clamped = size.clamp(8.0, 32.0);
    return _update(
      state.copyWith(fontSize: clamped),
      () => _prefs.setDouble(_keyFontSize, clamped),
    );
  }

  Future<void> setAutoCompletion(bool v) =>
      _update(state.copyWith(autoCompletion: v), () => _prefs.setBool(_keyAutoCompletion, v));

  Future<void> setAiAutoCompletion(bool v) =>
      _update(state.copyWith(aiAutoCompletion: v), () => _prefs.setBool(_keyAiAutoCompletion, v));

  Future<void> setHardwareKeyboardMode(bool v) =>
      _update(state.copyWith(hardwareKeyboardMode: v), () => _prefs.setBool(_keyHardwareKeyboard, v));

  Future<void> setAgentConfirmDestructive(bool v) => _update(
    state.copyWith(agentConfirmDestructive: v),
    () => _prefs.setBool(_keyAgentConfirmDestructive, v),
  );

  Future<void> setAgentAllowRoot(bool v) => _update(
    state.copyWith(agentAllowRoot: v),
    () => _prefs.setBool(_keyAgentAllowRoot, v),
  );

  Future<void> setWebSearchProvider(String provider) => _update(
    state.copyWith(webSearchProvider: provider),
    () => _prefs.setString(_keyWebSearchProvider, provider),
  );

  Future<void> setWebSearchApiKey(String key) => _update(
    state.copyWith(webSearchApiKey: key.trim()),
    () => _writeApiKey(_keyWebSearchApiKey, key.trim()),
  );

  Future<void> setAgentAutoModelRouting(bool v) => _update(
    state.copyWith(agentAutoModelRouting: v),
    () => _prefs.setBool(_keyAgentAutoModelRouting, v),
  );

  Future<void> setAgentAdversarialReview(bool v) => _update(
    state.copyWith(agentAdversarialReview: v),
    () => _prefs.setBool(_keyAgentAdversarialReview, v),
  );

  Future<void> setAgentRedGreenBugfix(bool v) => _update(
    state.copyWith(agentRedGreenBugfix: v),
    () => _prefs.setBool(_keyAgentRedGreenBugfix, v),
  );

  Future<void> setWordWrap(bool v) =>
      _update(state.copyWith(wordWrap: v), () => _prefs.setBool(_keyWordWrap, v));

  Future<void> setLineNumbers(bool v) =>
      _update(state.copyWith(lineNumbers: v), () => _prefs.setBool(_keyLineNumbers, v));

  Future<void> setMinimap(bool v) =>
      _update(state.copyWith(minimap: v), () => _prefs.setBool(_keyMinimap, v));

  Future<void> setAutoSave(bool v) =>
      _update(state.copyWith(autoSave: v), () => _prefs.setBool(_keyAutoSave, v));

  Future<void> setTerminalFontSize(double size) {
    final clamped = size.clamp(kTerminalFontSizeMin, kTerminalFontSizeMax);
    return _update(
      state.copyWith(terminalFontSize: clamped),
      () => _prefs.setDouble(_keyTerminalFontSize, clamped),
    );
  }

  Future<void> setTerminalTheme(String theme) async {
    state = state.copyWith(
      terminalTheme: theme,
      syncAppWithTerminalPalette: true,
    );
    await _prefs.setString(_keyTerminalTheme, theme);
    await _prefs.setBool(_keySyncPalette, true);
  }

  Future<void> setTerminalCursorStyle(String style) {
    final normalized =
        (style == 'bar' || style == 'underline') ? style : 'block';
    return _update(
      state.copyWith(terminalCursorStyle: normalized),
      () => _prefs.setString(_keyTerminalCursorStyle, normalized),
    );
  }

  Future<void> setTerminalBackgroundOpacity(double opacity) {
    final clamped = opacity.clamp(0.65, 1.0);
    return _update(
      state.copyWith(terminalBackgroundOpacity: clamped),
      () => _prefs.setDouble(_keyTerminalBgOpacity, clamped),
    );
  }

  Future<void> setTerminalFontFamily(String family) => _update(
    state.copyWith(terminalFontFamily: family),
    () => _prefs.setString(_keyTerminalFontFamily, family),
  );

  Future<void> setHapticFeedback(bool v) =>
      _update(state.copyWith(hapticFeedback: v), () => _prefs.setBool(_keyHapticFeedback, v));

  Future<void> setShowHiddenFiles(bool v) =>
      _update(state.copyWith(showHiddenFiles: v), () => _prefs.setBool(_keyShowHiddenFiles, v));

  Future<void> setGeminiModel(String model) =>
      _update(state.copyWith(geminiModel: model), () => _prefs.setString(_keyGeminiModel, model));

  /// Picking a Flex color scheme disables terminal-palette lock automatically
  /// so the chosen scheme takes effect immediately.
  Future<void> setFlexScheme(String scheme) async {
    state = state.copyWith(
      flexScheme: scheme,
      clearCustomColor: true,
      syncAppWithTerminalPalette: false,
    );
    await _prefs.setString(_keyFlexScheme, scheme);
    await _prefs.remove(_keyCustomColor);
    await _prefs.setBool(_keySyncPalette, false);
  }

  /// Picking a custom primary color disables terminal-palette lock automatically
  /// so the chosen color takes effect immediately.
  Future<void> setCustomPrimaryColor(Color? color) async {
    state = color == null
        ? state.copyWith(clearCustomColor: true)
        : state.copyWith(
            customPrimaryColor: color.toARGB32(),
            syncAppWithTerminalPalette: false,
          );
    if (color != null) {
      await _prefs.setInt(_keyCustomColor, color.toARGB32());
      await _prefs.setBool(_keySyncPalette, false);
    } else {
      await _prefs.remove(_keyCustomColor);
    }
  }

  Future<void> setEditorTheme(String theme) =>
      _update(state.copyWith(editorTheme: theme), () => _prefs.setString(_keyEditorTheme, theme));

  Future<void> setEditorFontFamily(String family) => _update(
    state.copyWith(editorFontFamily: family),
    () => _prefs.setString(_keyEditorFontFamily, family),
  );

  Future<void> setEditorFontLigatures(bool v) => _update(
    state.copyWith(editorFontLigatures: v),
    () => _prefs.setBool(_keyEditorFontLigatures, v),
  );

  Future<void> setGlassmorphismOpacity(double v) => _update(
    state.copyWith(glassmorphismOpacity: v.clamp(0.0, 1.0)),
    () => _prefs.setDouble(_keyGlassmorphismOpacity, v.clamp(0.0, 1.0)),
  );

  Future<void> setFormatOnSave(bool v) =>
      _update(state.copyWith(formatOnSave: v), () => _prefs.setBool(_keyFormatOnSave, v));

  Future<void> setDeepseekApiKey(String key) => _update(
    state.copyWith(deepseekApiKey: key),
    () => _writeApiKey(_keyDeepseekApiKey, key),
  );

  Future<void> setOpenrouterApiKey(String key) => _update(
    state.copyWith(openrouterApiKey: key),
    () => _writeApiKey(_keyOpenrouterApiKey, key),
  );

  Future<void> setOpenaiApiKey(String key) => _update(
    state.copyWith(openaiApiKey: key),
    () => _writeApiKey(_keyOpenaiApiKey, key),
  );

  Future<void> setAnthropicApiKey(String key) => _update(
    state.copyWith(anthropicApiKey: key),
    () => _writeApiKey(_keyAnthropicApiKey, key),
  );

  Future<void> setGeminiApiKey(String key) => _update(
    state.copyWith(geminiApiKey: key),
    () => _writeApiKey(_keyGeminiApiKey, key),
  );

  Future<void> setGroqApiKey(String key) => _update(
    state.copyWith(groqApiKey: key),
    () => _writeApiKey(_keyGroqApiKey, key),
  );

  Future<void> setXaiApiKey(String key) => _update(
    state.copyWith(xaiApiKey: key),
    () => _writeApiKey(_keyXaiApiKey, key),
  );

  Future<void> setMistralApiKey(String key) => _update(
    state.copyWith(mistralApiKey: key),
    () => _writeApiKey(_keyMistralApiKey, key),
  );

  Future<void> setCustomApiBaseUrl(String url) => _update(
    state.copyWith(customApiBaseUrl: url),
    () => _prefs.setString(_keyCustomApiBaseUrl, url),
  );

  Future<void> setCustomApiModel(String model) => _update(
    state.copyWith(customApiModel: model),
    () => _prefs.setString(_keyCustomApiModel, model),
  );

  Future<void> setCustomApiKey(String key) => _update(
    state.copyWith(customApiKey: key),
    () => _writeApiKey(_keyCustomApiKey, key),
  );

  Future<void> setAiConnectionsJson(String json) => _update(
    state.copyWith(aiConnectionsJson: json),
    () => _prefs.setString(_keyAiConnections, json),
  );

  /// Clears the legacy per-vendor key slot corresponding to a `legacy-*`
  /// [AiConnection.id] when the user deletes or migrates that connection.
  Future<void> clearLegacyConnection(String connectionId) async {
    switch (connectionId) {
      case 'legacy-openai':
        await setOpenaiApiKey('');
      case 'legacy-anthropic':
        await setAnthropicApiKey('');
      case 'legacy-gemini':
        await setGeminiApiKey('');
      case 'legacy-deepseek':
        await setDeepseekApiKey('');
      case 'legacy-openrouter':
        await setOpenrouterApiKey('');
      case 'legacy-groq':
        await setGroqApiKey('');
      case 'legacy-xai':
        await setXaiApiKey('');
      case 'legacy-mistral':
        await setMistralApiKey('');
      case 'legacy-custom':
        await setCustomApiKey('');
        await setCustomApiBaseUrl('http://127.0.0.1:11434/v1');
        await setCustomApiModel('qwen2.5-coder:7b');
    }
  }
}

final settingsProvider = StateNotifierProvider<SettingsService, SettingsState>((
  ref,
) {
  return SettingsService(
    ref.watch(sharedPreferencesProvider),
    secureKeyStore: ref.watch(secureKeyStoreProvider),
  );
});

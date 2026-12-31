import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:quantum_ide/core/models/agent_activity_item.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:quantum_ide/core/providers/locale_provider.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/core/services/system_stats_service.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/core/services/keyboard_sound_service.dart';
import 'package:quantum_ide/core/services/network_inspector_service.dart';
import 'package:quantum_ide/features/preview/presentation/widgets/device_simulator_dialog.dart';
import 'package:quantum_ide/core/services/cli_installer_service.dart';
import 'package:quantum_ide/core/services/package_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_brand_icon.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_connection.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/features/local_models/ui/ai_cluster_screen.dart';
import 'package:quantum_ide/features/rest_client/presentation/pages/rest_client_page.dart';
import 'package:quantum_ide/features/settings/ui/local_models_screen.dart';
import 'package:quantum_ide/features/workstation/device_hub_panel.dart';
import 'package:quantum_ide/features/workstation/github_ci_panel.dart';
import 'package:quantum_ide/features/workstation/ssh_remote_panel.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_connections_sheet.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/ui_customizer_modal.dart';
import 'package:quantum_ide/core/theme/bundled_fonts.dart';
import 'package:quantum_ide/core/theme/conduit_palette.dart';
import 'package:quantum_ide/features/terminal/conduit/conduit_appearance_sheet.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  String _selectedCategory = 'all';

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final sn = ref.read(settingsProvider.notifier);
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isRu = Localizations.localeOf(context).languageCode == 'ru';
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 760;

    final categories = [
      (
        id: 'all',
        icon: LucideIcons.layout_grid,
        label: l10n.allSettingsCategory,
      ),
      (id: 'editor', icon: LucideIcons.code, label: l10n.codeEditor),
      (
        id: 'terminal',
        icon: LucideIcons.terminal,
        label: l10n.terminalAndBuildCategory,
      ),
      (id: 'dsh', icon: LucideIcons.bot, label: 'AI'),
      (
        id: 'appearance',
        icon: LucideIcons.palette,
        label: l10n.interfaceAndLocalization,
      ),
      (id: 'system', icon: LucideIcons.cpu, label: l10n.system),
    ];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            LucideIcons.arrow_left,
            color: theme.colorScheme.onSurface,
          ),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        title: Text(
          AppLocalizations.of(context)!.settings,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: theme.colorScheme.onSurface,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Center(
              child: Consumer(
                builder: (context, ref, _) {
                  final stats = ref.watch(systemStatsProvider);
                  final narrow = MediaQuery.sizeOf(context).width < 420;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.28,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.memory_stick,
                          size: 12,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          narrow
                              ? stats.appRamFormatted
                              : 'RAM ${stats.appRamFormatted}',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
      body: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 240,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                  decoration: BoxDecoration(
                    border: Border(
                      right: BorderSide(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.06,
                        ),
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ...categories.map((cat) {
                        final selected = _selectedCategory == cat.id;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: InkWell(
                            onTap: () =>
                                setState(() => _selectedCategory = cat.id),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? theme.colorScheme.primary.withValues(
                                        alpha: 0.14,
                                      )
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? theme.colorScheme.primary.withValues(
                                          alpha: 0.45,
                                        )
                                      : Colors.transparent,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    cat.icon,
                                    size: 16,
                                    color: selected
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      cat.label,
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: selected
                                            ? theme.colorScheme.onSurface
                                            : theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(28, 12, 28, 40),
                    children: _buildCategorySections(context, s, sn, isRu),
                  ),
                ),
              ],
            )
          : Column(
              children: [
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = categories[index];
                      final selected = _selectedCategory == cat.id;
                      return InkWell(
                        onTap: () => setState(() => _selectedCategory = cat.id),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? theme.colorScheme.primary.withValues(
                                    alpha: 0.15,
                                  )
                                : theme.colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected
                                  ? theme.colorScheme.primary.withValues(
                                      alpha: 0.5,
                                    )
                                  : theme.colorScheme.onSurface.withValues(
                                      alpha: 0.07,
                                    ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                cat.icon,
                                size: 14,
                                color: selected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                cat.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? theme.colorScheme.onSurface
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                    children: _buildCategorySections(context, s, sn, isRu),
                  ),
                ),
              ],
            ),
    );
  }

  List<Widget> _buildCategorySections(
    BuildContext context,
    SettingsState s,
    SettingsService sn,
    bool isRu,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final showAll = _selectedCategory == 'all';
    final widgets = <Widget>[];

    // ─── 1. Editor ───────────────────────────────────────────────────────────
    if (showAll || _selectedCategory == 'editor') {
      widgets.addAll([
        _sectionHeader(context, l10n.codeEditor),
        _settingsGroup(context, [
          _tile(
            context,
            icon: LucideIcons.type,
            title: l10n.editorFontSize,
            subtitle: '${s.fontSize.toInt()} px',
            onTap: () => _showSliderDialog(
              context,
              l10n.editorFontSize,
              s.fontSize,
              8,
              32,
              sn.setFontSize,
            ),
          ),
          _tile(
            context,
            icon: LucideIcons.code,
            title: l10n.editorFontFamily,
            subtitle: bundledMonoFontLabel(s.editorFontFamily),
            onTap: () => _showFontFamilyDialog(
              context,
              s.editorFontFamily,
              sn.setEditorFontFamily,
            ),
          ),
          _tile(
            context,
            icon: LucideIcons.palette,
            title: l10n.editorSyntaxThemeTitle,
            subtitle: _editorThemeName(context, s.editorTheme),
            onTap: () => _showEditorThemeDialog(
              context,
              s.editorTheme,
              sn.setEditorTheme,
            ),
          ),
          _switchTile(
            context,
            title: l10n.fontLigatures,
            subtitle: l10n.fontLigaturesDescription,
            value: s.editorFontLigatures,
            onChanged: sn.setEditorFontLigatures,
          ),
          _switchTile(
            context,
            title: l10n.autoCompletion,
            subtitle: l10n.showCodeHints,
            value: s.autoCompletion,
            onChanged: sn.setAutoCompletion,
          ),
          _switchTile(
            context,
            title: isRu
                ? 'AI-дополнение кода (Ghost Text)'
                : 'AI inline completions (Ghost Text)',
            subtitle: isRu
                ? 'Подсказки следующей строки кода от выбранной AI-модели'
                : 'Inline next-line suggestions powered by your active AI model',
            value: s.aiAutoCompletion,
            onChanged: sn.setAiAutoCompletion,
          ),
          _switchTile(
            context,
            title: l10n.wordWrap,
            subtitle: l10n.wordWrapDescription,
            value: s.wordWrap,
            onChanged: sn.setWordWrap,
          ),
          _switchTile(
            context,
            title: l10n.lineNumbers,
            subtitle: l10n.showLineNumbers,
            value: s.lineNumbers,
            onChanged: sn.setLineNumbers,
          ),
          _switchTile(
            context,
            title: l10n.minimap,
            subtitle: l10n.showMinimap,
            value: s.minimap,
            onChanged: sn.setMinimap,
          ),
          _switchTile(
            context,
            title: l10n.autoSave,
            subtitle: l10n.autoSaveDescription,
            value: s.autoSave,
            onChanged: sn.setAutoSave,
          ),
          _switchTile(
            context,
            title: l10n.formatOnSaveTitle,
            subtitle: l10n.formatOnSaveSubtitle,
            value: s.formatOnSave,
            onChanged: sn.setFormatOnSave,
          ),
          _tile(
            context,
            icon: LucideIcons.keyboard,
            title: l10n.keyboardSoundTitle,
            subtitle: l10n.keyboardSoundSubtitle,
            onTap: () => KeyboardSoundService.showSwitchSelectorDialog(context),
          ),
        ]),
        const SizedBox(height: 24),
      ]);
    }

    // ─── 4. Terminal, Build & SDK ────────────────────────────────────────────
    if (showAll || _selectedCategory == 'terminal') {
      widgets.addAll([
        _sectionHeader(context, l10n.terminalApkSdkHeader),
        _settingsGroup(context, [
          _tile(
            context,
            icon: LucideIcons.sliders_horizontal,
            title: l10n.customizeUiVirtualKeysTitle,
            subtitle: l10n.customizeUiVirtualKeysSubtitle,
            onTap: () => UiCustomizerModal.show(context, isRu: isRu),
          ),
          _tile(
            context,
            icon: LucideIcons.terminal,
            title: l10n.terminalFontSize,
            subtitle: '${s.terminalFontSize.toStringAsFixed(1)} px',
            onTap: () => _showSliderDialog(
              context,
              l10n.terminalFontSize,
              s.terminalFontSize,
              kTerminalFontSizeMin,
              kTerminalFontSizeMax,
              sn.setTerminalFontSize,
              divisions: ((kTerminalFontSizeMax - kTerminalFontSizeMin) * 2)
                  .round(),
            ),
          ),
          _tile(
            context,
            icon: LucideIcons.type,
            title: l10n.terminalFontFamilyTitle,
            subtitle: bundledMonoFontLabel(s.terminalFontFamily),
            onTap: () => _showFontFamilyDialog(
              context,
              s.terminalFontFamily,
              sn.setTerminalFontFamily,
            ),
          ),
          _tile(
            context,
            icon: LucideIcons.palette,
            title: l10n.terminalTheme,
            subtitle: resolveConduitPalette(s.terminalTheme).label,
            onTap: () => showConduitAppearanceSheet(context, ref),
          ),
          _tile(
            context,
            icon: LucideIcons.text_cursor_input,
            title: isRu ? 'Стиль курсора терминала' : 'Terminal cursor style',
            subtitle: _cursorStyleLabel(s.terminalCursorStyle, isRu),
            onTap: () => _showCursorStyleDialog(
              context,
              s.terminalCursorStyle,
              sn.setTerminalCursorStyle,
              isRu,
            ),
          ),
          _tile(
            context,
            icon: LucideIcons.contrast,
            title: isRu
                ? 'Плотность фона терминала'
                : 'Terminal background opacity',
            subtitle: '${(s.terminalBackgroundOpacity * 100).round()}%',
            onTap: () => _showSliderDialog(
              context,
              isRu ? 'Плотность фона терминала' : 'Terminal background opacity',
              s.terminalBackgroundOpacity,
              0.65,
              1.0,
              sn.setTerminalBackgroundOpacity,
              isPercentage: true,
              divisions: 35,
            ),
          ),
          _switchTile(
            context,
            title: isRu
                ? 'Режим аппаратной клавиатуры'
                : 'Hardware keyboard mode',
            subtitle: isRu
                ? 'Скрывать экранную клавиатуру и виртуальный ряд клавиш в терминале'
                : 'Hide on-screen IME and virtual key bar when using Bluetooth/USB keyboard',
            value: s.hardwareKeyboardMode,
            onChanged: sn.setHardwareKeyboardMode,
          ),
          _tile(
            context,
            icon: LucideIcons.package,
            title: l10n.ubuntuPackages,
            subtitle: l10n.manageCliTools,
            onTap: () => context.push('/packages'),
          ),
          _tile(
            context,
            icon: LucideIcons.smartphone,
            title: l10n.deviceScreenSimulatorTitle,
            subtitle: l10n.deviceScreenSimulatorSubtitle,
            onTap: () => DeviceSimulatorDialog.show(context),
          ),
        ]),
        const SizedBox(height: 24),
      ]);
    }

    // ─── 4.5. DeepSeek Harness (AI Agent) ────────────────────────────────────
    if (showAll || _selectedCategory == 'dsh') {
      widgets.addAll([
        _sectionHeader(context, l10n.aiAgentApiKeysHeader),
        _settingsGroup(context, [
          ...() {
            final connections = AiConnection.allFromSettings(s);
            if (connections.isEmpty) {
              return [
                _tile(
                  context,
                  icon: LucideIcons.plug,
                  title: 'Провайдеры',
                  subtitle: 'OpenAI, Responses API, Claude или Gemini — не подключено',
                  onTap: () => showAiConnectionsSheet(context, ref),
                ),
              ];
            }
            return [
              for (final item in connections)
                _tile(
                  context,
                  icon: LucideIcons.plug,
                  leading: AiProviderIcon(
                    provider: item.name,
                    url: item.baseUrl,
                    kind: item.kind,
                    size: 24,
                  ),
                  title: item.name,
                  subtitle: '${item.kindLabel} · ${item.capabilityLine}',
                  onTap: () => showAiConnectionsSheet(context, ref),
                ),
              _tile(
                context,
                icon: LucideIcons.plus,
                title: 'Добавить провайдер',
                subtitle: 'Совместимый API: адрес, ключ, модели',
                onTap: () => showAiConnectionsSheet(context, ref),
              ),
            ];
          }(),
          _tile(
            context,
            icon: LucideIcons.bot,
            title: 'Агент и режим в чате',
            subtitle: _cliAgentLabel(ref),
            onTap: () => _pickCliAgent(context, ref),
          ),
          _tile(
            context,
            icon: LucideIcons.shield_alert,
            title: 'Root-права для AI-агента (su / Shizuku)',
            subtitle: s.agentAllowRoot
                ? 'Разрешено: агент может запускать runRootCommand на устройствах с Root/Shizuku'
                : 'Отключено: агент выполняет только обычные команды проекта',
            trailing: Switch(
              value: s.agentAllowRoot,
              onChanged: (v) =>
                  ref.read(settingsProvider.notifier).setAgentAllowRoot(v),
              activeThumbColor: Colors.white,
              activeTrackColor: Colors.redAccent,
              inactiveThumbColor: theme.colorScheme.outline.withValues(
                alpha: 0.5,
              ),
              inactiveTrackColor: theme.colorScheme.surfaceContainerHighest,
            ),
            onTap: () => ref
                .read(settingsProvider.notifier)
                .setAgentAllowRoot(!s.agentAllowRoot),
          ),
          _tile(
            context,
            icon: LucideIcons.cpu,
            title: 'Локальные GGUF / Vision модели',
            subtitle: 'Скачать Qwen2.5-Coder (0.5B–32B), DeepSeek-R1, Qwen2.5-VL (Android & Linux)',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const LocalModelsScreen(),
              ),
            ),
          ),
          _tile(
            context,
            icon: LucideIcons.network,
            title: 'AI-Кластер (мульти-телефон RPC)',
            subtitle: 'Объединить CPU/GPU/RAM нескольких телефонов и ПК Linux через llama.cpp RPC',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AiClusterScreen()),
            ),
          ),
        ]),
        const SizedBox(height: 24),
      ]);
    }

    if (showAll ||
        _selectedCategory == 'terminal' ||
        _selectedCategory == 'dsh') {
      widgets.addAll([
        _sectionHeader(context, isRu ? 'Рабочая станция' : 'Workstation'),
        _settingsGroup(context, [
          _tile(
            context,
            icon: LucideIcons.git_pull_request,
            title: 'GitHub Actions / CI',
            subtitle: isRu
                ? 'Сборки, логи ошибок, перезапуск и отправка лога в ИИ'
                : 'Workflow runs, failed logs, rerun, and AI auto-fix',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const GitHubCiPanel()),
            ),
          ),
          _tile(
            context,
            icon: LucideIcons.server,
            title: isRu ? 'SSH & Удалённая сборка' : 'SSH & Remote Build',
            subtitle: isRu
                ? 'Хосты Linux/Mac, быстрые команды сборки и синхронизация rsync'
                : 'Saved SSH hosts, build presets, and rsync sync',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SshRemotePanel()),
            ),
          ),
          _tile(
            context,
            icon: LucideIcons.smartphone,
            title: isRu
                ? 'Устройство (Shizuku / ADB)'
                : 'Device Hub (Shizuku / ADB)',
            subtitle: isRu
                ? 'Живой скриншот, UI-дерево, logcat и отправка в чат ИИ'
                : 'Live screenshot, UI tree, logcat, and send to AI chat',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const DeviceHubPanel()),
            ),
          ),
          _tile(
            context,
            icon: LucideIcons.globe,
            title: isRu ? 'HTTP / REST клиент' : 'HTTP / REST Client',
            subtitle: isRu
                ? 'Тестирование API, заголовки, JSON-ответы и локальный сервер'
                : 'API testing, headers, JSON responses, and local server',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const RestClientPage()),
            ),
          ),
        ]),
        const SizedBox(height: 24),
      ]);
    }

    // ─── 2. Внешний вид и Локализация ────────────────────────────────────────
    if (showAll || _selectedCategory == 'appearance') {
      widgets.addAll([
        _sectionHeader(
          context,
          AppLocalizations.of(context)!.interfaceAndLocalization,
        ),
        _settingsGroup(context, [
          _tile(
            context,
            icon: LucideIcons.languages,
            title: AppLocalizations.of(context)!.language,
            subtitle: _getLanguageName(
              Localizations.localeOf(context).languageCode,
            ),
            trailing: _badge(
              context,
              Localizations.localeOf(context).languageCode.toUpperCase(),
              theme.colorScheme.primary,
            ),
            onTap: () => _showLanguageDialog(context, ref),
          ),
          _tile(
            context,
            icon: LucideIcons.palette,
            title: AppLocalizations.of(context)!.theme,
            subtitle: s.themeMode == ThemeMode.dark
                ? AppLocalizations.of(context)!.darkTheme
                : AppLocalizations.of(context)!.lightTheme,
            trailing: Icon(
              s.themeMode == ThemeMode.dark
                  ? LucideIcons.moon
                  : LucideIcons.sun,
              size: 18,
              color: theme.colorScheme.primary,
            ),
            onTap: () => sn.setThemeMode(
              s.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
            ),
          ),
          _tile(
            context,
            icon: LucideIcons.sparkles,
            title: AppLocalizations.of(context)!.colorPalette,
            subtitle: s.syncAppWithTerminalPalette
                ? (isRu
                      ? 'Управляется палитрой терминала · нажмите, чтобы выбрать схему'
                      : 'Synced with terminal palette · tap to pick custom scheme')
                : (s.customPrimaryColor != null
                      ? AppLocalizations.of(context)!.customColor
                      : s.flexScheme),
            onTap: () =>
                _showSchemeDialog(context, s.flexScheme, sn.setFlexScheme),
          ),
          _tile(
            context,
            icon: LucideIcons.pipette,
            title: AppLocalizations.of(context)!.accentColor,
            subtitle: s.syncAppWithTerminalPalette
                ? (isRu
                      ? 'Управляется палитрой терминала · нажмите, чтобы задать цвет'
                      : 'Synced with terminal palette · tap to pick custom color')
                : (s.customPrimaryColor != null
                      ? '#${s.customPrimaryColor!.toRadixString(16).toUpperCase().substring(2)}'
                      : AppLocalizations.of(context)!.defaultAccent),
            trailing: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color:
                    s.customPrimaryColor != null &&
                        !s.syncAppWithTerminalPalette
                    ? Color(s.customPrimaryColor!)
                    : theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
            ),
            onTap: () => _showColorPickerDialog(
              context,
              s.customPrimaryColor != null
                  ? Color(s.customPrimaryColor!)
                  : null,
              sn.setCustomPrimaryColor,
            ),
          ),
          _switchTile(
            context,
            title: AppLocalizations.of(context)!.unifiedThemeTitle,
            subtitle: AppLocalizations.of(context)!.unifiedThemeSubtitle,
            value: s.syncAppWithTerminalPalette,
            onChanged: sn.setSyncAppWithTerminalPalette,
          ),
          _tile(
            context,
            icon: LucideIcons.sparkles,
            title: AppLocalizations.of(context)!.palettesAndPresets,
            subtitle: resolveConduitPalette(s.terminalTheme).label,
            onTap: () => showConduitAppearanceSheet(context, ref),
          ),
        ]),
        const SizedBox(height: 12),
        ConduitThemeLivePreview(
          palette: resolveConduitPalette(s.terminalTheme),
          fontFamily: resolveBundledMonoFont(s.terminalFontFamily),
          fontSize: s.terminalFontSize,
        ),
        const SizedBox(height: 24),
      ]);
    }

    // ─── 5. System & RAM Optimization ────────────────────────────────────────
    if (showAll || _selectedCategory == 'system') {
      widgets.addAll([
        _sectionHeader(context, l10n.system),
        _settingsGroup(context, [
          Consumer(
            builder: (context, ref, _) {
              final stats = ref.watch(systemStatsProvider);
              return _tile(
                context,
                icon: LucideIcons.memory_stick,
                title: l10n.freeBackgroundRamTitle,
                subtitle: l10n.freeBackgroundRamSubtitle(
                  stats.appRamFormatted,
                  stats.deviceRamAvailableGB.toStringAsFixed(1),
                  stats.ramTotalGB.toStringAsFixed(1),
                ),
                trailing: _badge(context, l10n.freeRamBadge, Colors.cyanAccent),
                onTap: () async {
                  await ref
                      .read(systemStatsProvider.notifier)
                      .freeBackgroundMemory(force: true);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.backgroundDaemonsStoppedMsg)),
                    );
                  }
                },
              );
            },
          ),
          _switchTile(
            context,
            title: l10n.showHiddenFiles,
            subtitle: l10n.showHiddenFilesDescription,
            value: s.showHiddenFiles,
            onChanged: sn.setShowHiddenFiles,
          ),
          _switchTile(
            context,
            title: l10n.vibration,
            subtitle: l10n.hapticFeedback,
            value: s.hapticFeedback,
            onChanged: sn.setHapticFeedback,
          ),
          _tile(
            context,
            icon: LucideIcons.network,
            title: 'Network Inspector & cURL',
            subtitle: l10n.networkInspectorSubtitle,
            onTap: () => NetworkInspectorService.showInspector(context),
          ),
          _tile(
            context,
            icon: LucideIcons.shield_check,
            title: isRu
                ? 'Unkillable Mode (Phantom Process Killer)'
                : 'Unkillable Mode (Phantom Process Killer)',
            subtitle: isRu
                ? 'Отключение лимита 32 процессов Android 12+, бэкапы .zip и шаблоны'
                : 'Disable Android 12+ 32-process cap, .zip backups & templates',
            onTap: () => context.push('/services-hub?tab=system'),
          ),
          _tile(
            context,
            icon: LucideIcons.activity,
            title: l10n.systemLogsTitle,
            subtitle: l10n.systemLogsSubtitle,
            onTap: () => context.push('/logs'),
          ),
          _tile(
            context,
            icon: LucideIcons.info,
            title: l10n.aboutApp,
            subtitle: l10n.aboutAppSubtitle,
            onTap: () => _showAbout(context),
          ),
        ]),
      ]);
    }

    return widgets;
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 2),
      child: Text(
        title.toUpperCase(),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.inter(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
          fontSize: 10.5,
          letterSpacing: 0.4,
          height: 1.2,
        ),
      ),
    );
  }

  Widget _settingsGroup(BuildContext context, List<Widget> children) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        children: children.asMap().entries.map((e) {
          final isLast = e.key == children.length - 1;
          return Column(
            children: [
              e.value,
              if (!isLast)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Divider(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
                    height: 1,
                  ),
                ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _badge(BuildContext context, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    Widget? leading,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    return Theme(
      data: Theme.of(context).copyWith(
        visualDensity: VisualDensity.standard,
        listTileTheme: const ListTileThemeData(
          dense: false,
          minVerticalPadding: 8,
          visualDensity: VisualDensity.standard,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading:
            leading ??
            Icon(
              icon,
              color: theme.colorScheme.primary.withValues(alpha: 0.75),
              size: 18,
            ),
        title: Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            color: theme.colorScheme.onSurface,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 11,
            height: 1.25,
          ),
        ),
        trailing:
            trailing ??
            Icon(
              LucideIcons.chevron_right,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
      ),
    );
  }

  Widget _switchTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final theme = Theme.of(context);
    return Theme(
      data: Theme.of(context).copyWith(
        visualDensity: VisualDensity.standard,
        listTileTheme: const ListTileThemeData(
          dense: false,
          minVerticalPadding: 8,
          visualDensity: VisualDensity.standard,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        title: Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            color: theme.colorScheme.onSurface,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 11,
            height: 1.25,
          ),
        ),
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: Colors.white,
          activeTrackColor: theme.colorScheme.primary,
          inactiveThumbColor: theme.colorScheme.outline.withValues(alpha: 0.5),
          inactiveTrackColor: theme.colorScheme.surfaceContainerHighest,
        ),
      ),
    );
  }

  Future<void> _showAbout(BuildContext context) async {
    final theme = Theme.of(context);
    final info = await PackageInfo.fromPlatform();
    if (!context.mounted) return;
    showAboutDialog(
      context: context,
      applicationName: 'Quantum IDE',
      applicationVersion: info.version,
      applicationIcon: Icon(
        LucideIcons.zap,
        color: theme.colorScheme.primary,
        size: 48,
      ),
      children: [Text(AppLocalizations.of(context)!.aboutDialogContent)],
    );
  }

  void _showSliderDialog(
    BuildContext context,
    String title,
    double current,
    double min,
    double max,
    ValueChanged<double> onChanged, {
    bool isPercentage = false,
    int? divisions,
  }) {
    final theme = Theme.of(context);
    var v = current.clamp(min, max).toDouble();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: GoogleFonts.inter(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: StatefulBuilder(
          builder: (ctx, setState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ShaderMask(
                  shaderCallback: (b) => LinearGradient(
                    colors: [
                      theme.colorScheme.primary,
                      theme.colorScheme.secondary,
                    ],
                  ).createShader(b),
                  child: Text(
                    isPercentage
                        ? '${(v * 100).round()}%'
                        : '${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1)} px',
                    style: GoogleFonts.inter(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SliderTheme(
                  data: SliderTheme.of(ctx).copyWith(
                    activeTrackColor: theme.colorScheme.primary,
                    thumbColor: theme.colorScheme.primary,
                    inactiveTrackColor: theme.colorScheme.onSurface.withValues(
                      alpha: 0.12,
                    ),
                    overlayColor: theme.colorScheme.primary.withValues(
                      alpha: 0.2,
                    ),
                  ),
                  child: Slider(
                    value: v.clamp(min, max),
                    min: min,
                    max: max,
                    divisions: divisions ?? (max - min).toInt(),
                    onChanged: (nv) {
                      setState(() => v = nv);
                      onChanged(nv);
                    },
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              AppLocalizations.of(context)!.close,
              style: TextStyle(color: theme.colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dialogOptionTile(
    ThemeData theme, {
    required Widget title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected
            ? theme.colorScheme.primary.withValues(alpha: 0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurface.withValues(alpha: 0.08),
        ),
      ),
      child: ListTile(
        dense: true,
        title: title,
        trailing: isSelected
            ? Icon(
                LucideIcons.check,
                color: theme.colorScheme.primary,
                size: 16,
              )
            : null,
        onTap: onTap,
      ),
    );
  }

  String _cursorStyleLabel(String style, bool isRu) {
    return switch (style.toLowerCase()) {
      'bar' => isRu ? 'Вертикальная черта (|)' : 'Vertical bar (|)',
      'underline' => isRu ? 'Подчёркивание (_)' : 'Underline (_)',
      _ => isRu ? 'Блок (█)' : 'Block (█)',
    };
  }

  void _showCursorStyleDialog(
    BuildContext context,
    String current,
    ValueChanged<String> onChanged,
    bool isRu,
  ) {
    final theme = Theme.of(context);
    const styles = ['block', 'bar', 'underline'];
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isRu ? 'Стиль курсора терминала' : 'Terminal cursor style',
          style: GoogleFonts.inter(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final style in styles)
              _dialogOptionTile(
                theme,
                isSelected: current.toLowerCase() == style,
                title: Text(
                  _cursorStyleLabel(style, isRu),
                  style: GoogleFonts.inter(
                    color: theme.colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  onChanged(style);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showFontFamilyDialog(
    BuildContext context,
    String current,
    ValueChanged<String> onChanged,
  ) {
    final theme = Theme.of(context);
    final currentResolved = resolveBundledMonoFont(current);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppLocalizations.of(context)!.selectFontFamily,
          style: GoogleFonts.inter(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: kBundledMonoFonts.length,
            itemBuilder: (ctx, i) {
              final font = kBundledMonoFonts[i];
              final isSel = currentResolved == font.assetFamily;
              return _dialogOptionTile(
                theme,
                isSelected: isSel,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      font.label,
                      style: TextStyle(
                        fontFamily: font.assetFamily,
                        fontFamilyFallback: kBundledMonoFallbacks,
                        color: theme.colorScheme.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'fn main() => 0 != 1;',
                      style: TextStyle(
                        fontFamily: font.assetFamily,
                        fontFamilyFallback: kBundledMonoFallbacks,
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                onTap: () {
                  onChanged(font.id);
                  Navigator.pop(ctx);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  static const _editorThemes = <String, String>{
    'vs-dark': 'VS Code Dark+ (Standard)',
    'atom-one-dark': 'Atom One Dark',
    'tokyo-night': 'Tokyo Night',
    'dracula': 'Dracula',
    'catppuccin': 'Catppuccin Mocha',
    'aurora-neon': 'Aurora Neon ✨',
    'night-owl': 'Night Owl',
    'github-dark': 'GitHub Dark',
    'github-dark-dimmed': 'GitHub Dark Dimmed',
    'nord': 'Nord',
    'monokai': 'Monokai',
    'android-studio': 'Android Studio (Darcula)',
  };

  String _editorThemeName(BuildContext context, String theme) =>
      _editorThemes[theme] ?? 'VS Code Dark+';

  void _showEditorThemeDialog(
    BuildContext context,
    String current,
    ValueChanged<String> onChanged,
  ) {
    final theme = Theme.of(context);
    final entries = _editorThemes.entries.toList();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppLocalizations.of(context)!.editorSyntaxThemeTitle,
          style: GoogleFonts.inter(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: entries.length,
            itemBuilder: (ctx, i) {
              final item = entries[i];
              final isSel = current == item.key;
              return _dialogOptionTile(
                theme,
                isSelected: isSel,
                title: Text(
                  item.value,
                  style: GoogleFonts.inter(
                    color: theme.colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
                onTap: () {
                  onChanged(item.key);
                  Navigator.pop(ctx);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              AppLocalizations.of(context)!.close,
              style: TextStyle(color: theme.colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  void _showSchemeDialog(
    BuildContext context,
    String current,
    ValueChanged<String> onChanged,
  ) {
    final theme = Theme.of(context);
    const schemes = [
      ['mandyRed', 'Mandy Red'],
      ['deepBlue', 'Deep Blue'],
      ['emerald', 'Emerald Green'],
      ['vesuviusBurn', 'Vesuvius Burn'],
      ['gold', 'Gold'],
      ['greyLaw', 'Grey Law'],
      ['ebonyClay', 'Ebony Clay'],
      ['outerSpace', 'Outer Space'],
      ['mallardGreen', 'Mallard Green'],
    ];
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppLocalizations.of(context)!.selectPalette,
          style: GoogleFonts.inter(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: schemes.length,
            itemBuilder: (ctx, i) {
              final id = schemes[i][0];
              final name = schemes[i][1];
              final isSel = current == id;
              return ListTile(
                title: Text(
                  name,
                  style: GoogleFonts.inter(
                    color: theme.colorScheme.onSurface,
                    fontSize: 14,
                  ),
                ),
                trailing: isSel
                    ? Icon(
                        LucideIcons.check,
                        color: theme.colorScheme.primary,
                        size: 16,
                      )
                    : null,
                onTap: () {
                  onChanged(id);
                  Navigator.pop(ctx);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  void _showColorPickerDialog(
    BuildContext context,
    Color? current,
    ValueChanged<Color?> onChanged,
  ) {
    final theme = Theme.of(context);
    const colors = [
      Colors.blueAccent,
      Colors.cyanAccent,
      Colors.greenAccent,
      Colors.orangeAccent,
      Colors.redAccent,
      Colors.purpleAccent,
      Colors.pinkAccent,
      Colors.amberAccent,
      Colors.tealAccent,
      Color(0xFF6C63FF),
    ];
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppLocalizations.of(context)!.accentColor,
          style: GoogleFonts.inter(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: colors
                  .map(
                    (c) => GestureDetector(
                      onTap: () {
                        onChanged(c);
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: current?.toARGB32() == c.toARGB32()
                                ? theme.colorScheme.onSurface
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () {
                onChanged(null);
                Navigator.pop(ctx);
              },
              child: Text(
                AppLocalizations.of(context)!.resetToDefault,
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.5,
                  ),
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _languages = <String, String>{
    'en': 'English',
    'ru': 'Русский',
    'es': 'Español',
    'fr': 'Français',
    'zh': '中文',
  };

  String _getLanguageName(String code) =>
      _languages[code] ?? code.toUpperCase();

  void _showLanguageDialog(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currentLocale = Localizations.localeOf(context);
    final entries = _languages.entries.toList();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppLocalizations.of(context)!.selectLanguage,
          style: GoogleFonts.inter(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: entries.length,
            itemBuilder: (ctx, i) {
              final item = entries[i];
              return _dialogOptionTile(
                theme,
                isSelected: currentLocale.languageCode == item.key,
                title: Text(
                  item.value,
                  style: GoogleFonts.inter(
                    color: theme.colorScheme.onSurface,
                    fontSize: 14,
                  ),
                ),
                onTap: () {
                  ref.read(localeProvider.notifier).setLocale(Locale(item.key));
                  Navigator.pop(ctx);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  String _cliAgentLabel(WidgetRef ref) {
    final mode = ref.watch(roxumChatProvider.select((s) => s.chatMode));
    final id = ref.watch(roxumChatProvider.select((s) => s.cliAgentId));
    if (mode == RoxumChatMode.ask) return 'Ask · Быстрый вопрос (без правок)';
    if (mode == RoxumChatMode.plan) return 'Plan · Архитектор (только чтение)';
    return switch (AgentKind.fromStored(id)) {
      AgentKind.native => 'Agent · Встроенный агент (Roxum)',
      AgentKind.claudeCode => 'Agent · Claude Code CLI',
      AgentKind.antigravity => 'Agent · Antigravity CLI (agy)',
      AgentKind.deepseekHarness => 'Agent · DeepSeek Harness (dsh)',
      AgentKind.geminiCli => 'Agent · Gemini CLI (gemini)',
      AgentKind.opencode => 'Agent · OpenCode CLI (opencode)',
      AgentKind.codex => 'Agent · Codex CLI (codex)',
    };
  }

  Future<void> _pickCliAgent(BuildContext context, WidgetRef ref) async {
    final packages = ref.read(packageServiceProvider);
    final versions = ref.read(cliInstallerProvider).installedVersions;
    bool ready(String packageId, AgentKind kind) {
      if (kind == AgentKind.native) return true;
      if (versions[kind]?.isNotEmpty == true) return true;
      return packages.any((p) => p.id == packageId && p.isInstalled);
    }

    final chatState = ref.read(roxumChatProvider);
    final currentMode = chatState.chatMode;
    final currentKind = AgentKind.fromStored(chatState.cliAgentId);
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Агент и режим в чате'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'native'),
            child: Text(
              currentMode == RoxumChatMode.agent &&
                      currentKind == AgentKind.native
                  ? 'Agent · Встроенный (Roxum) · выбран'
                  : 'Agent · Встроенный (Roxum)',
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'plan'),
            child: Text(
              currentMode == RoxumChatMode.plan
                  ? 'Plan · Архитектор (только чтение) · выбран'
                  : 'Plan · Архитектор (только чтение)',
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'ask'),
            child: Text(
              currentMode == RoxumChatMode.ask
                  ? 'Ask · Быстрый вопрос (без правок) · выбран'
                  : 'Ask · Быстрый вопрос (без правок)',
            ),
          ),
          const Divider(height: 12),
          for (final item in const [
            ('claude-code', AgentKind.claudeCode, 'Claude Code CLI'),
            ('antigravity-cli', AgentKind.antigravity, 'Antigravity CLI (agy)'),
            (
              'deepseek-harness',
              AgentKind.deepseekHarness,
              'DeepSeek Harness (dsh)',
            ),
            ('gemini-cli', AgentKind.geminiCli, 'Gemini CLI (gemini)'),
            ('opencode-ai', AgentKind.opencode, 'OpenCode CLI (opencode)'),
            ('codex-cli', AgentKind.codex, 'Codex CLI (codex)'),
          ])
            SimpleDialogOption(
              onPressed: ready(item.$1, item.$2)
                  ? () => Navigator.pop(ctx, item.$2.stableId)
                  : null,
              child: Text(
                ready(item.$1, item.$2)
                    ? (currentMode == RoxumChatMode.agent &&
                              currentKind == item.$2
                          ? '${item.$3} · выбран'
                          : item.$3)
                    : '${item.$3} · сначала установите в Пакетах',
              ),
            ),
        ],
      ),
    );
    if (choice == null) return;
    final notifier = ref.read(roxumChatProvider.notifier);
    if (choice == 'ask') {
      notifier.setChatMode(RoxumChatMode.ask);
      await notifier.setCliAgent(AgentKind.native.stableId);
      return;
    }
    if (choice == 'plan') {
      notifier.setChatMode(RoxumChatMode.plan);
      await notifier.setCliAgent(AgentKind.native.stableId);
      return;
    }
    notifier.setChatMode(RoxumChatMode.agent);
    await notifier.setCliAgent(choice);
  }
}

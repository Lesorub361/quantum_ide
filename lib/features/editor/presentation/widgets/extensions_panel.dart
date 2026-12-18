import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/core/services/dependency_checker_service.dart';
import 'package:quantum_ide/core/services/quantum_plugin_service.dart';
import 'package:quantum_ide/core/services/remote_skill_registry_service.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/core/services/test_runner_service.dart';
import 'package:quantum_ide/core/services/todo_tree_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/theme/bundled_fonts.dart';
import 'package:quantum_ide/core/theme/conduit_palette.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_project_hooks.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_skill_loader.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/ui_customizer_modal.dart';
import 'package:quantum_ide/features/editor/utils/forge_controller_ext.dart';
import 'package:quantum_ide/features/mcp/application/mcp_controller.dart';
import 'package:quantum_ide/features/mcp/data/mcp_connection_manager.dart';
import 'package:quantum_ide/features/mcp/presentation/mcp_center_screen.dart';
import 'package:quantum_ide/features/terminal/conduit/conduit_appearance_sheet.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';

class ExtensionsPanel extends ConsumerStatefulWidget {
  const ExtensionsPanel({super.key});

  @override
  ConsumerState<ExtensionsPanel> createState() => _ExtensionsPanelState();
}

class _ExtensionsPanelState extends ConsumerState<ExtensionsPanel> {
  int _selectedTabSection = 0; // 0: Плагины, 1: Инструменты, 2: AI (Скиллы/MCP)
  int _selectedExtension = -1;
  bool _isDocExpanded = false;
  final TextEditingController _todoFilterCtrl = TextEditingController();

  @override
  void dispose() {
    _todoFilterCtrl.dispose();
    super.dispose();
  }

  void _askRoxum(String prompt) {
    final scaffold = Scaffold.maybeOf(context);
    if (scaffold != null && scaffold.isDrawerOpen) {
      Navigator.of(context).pop();
    }
    ref.read(rightAiPanelOpenProvider.notifier).state = true;
    ref.read(roxumChatProvider.notifier).sendPrompt(prompt);
  }

  void _closeMobileDrawerIfNeeded() {
    final scaffold = Scaffold.maybeOf(context);
    if (scaffold != null && scaffold.isDrawerOpen) {
      Navigator.of(context).pop();
    }
  }

  ({
    Color bg,
    Color card,
    Color fg,
    Color muted,
    Color accent,
    Color onAccent,
    Color border,
    Color error,
  }) _colors(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final brightness = Theme.of(context).brightness;
    final palette = settings.syncAppWithTerminalPalette
        ? resolveConduitPalette(settings.terminalTheme)
        : null;
    final cs = Theme.of(context).colorScheme;
    final accent = palette?.accent ?? cs.primary;
    final onAccent =
        accent.computeLuminance() > 0.5 ? Colors.black : Colors.white;
    return (
      bg: palette?.panelFor(brightness) ?? cs.surface,
      card: palette?.panelElevatedFor(brightness) ?? cs.surfaceContainerLow,
      fg: palette?.foregroundFor(brightness) ?? cs.onSurface,
      muted: palette?.mutedForegroundFor(brightness) ?? cs.onSurfaceVariant,
      accent: accent,
      onAccent: onAccent,
      border: palette?.borderFor(brightness) ?? cs.outlineVariant,
      error: cs.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final pluginCount = ref.watch(
      quantumPluginServiceProvider.select((s) => s.plugins.length),
    );
    final c = _colors(context);

    return Container(
      color: c.bg,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
            child: Row(
              children: [
                Icon(LucideIcons.puzzle, color: c.accent, size: 17),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Плагины и расширения',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: c.fg,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(LucideIcons.refresh_cw, size: 14, color: c.muted),
                  tooltip: 'Обновить плагины',
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      ref.read(quantumPluginServiceProvider.notifier).loadPlugins(),
                ),
              ],
            ),
          ),

          // Segmented Tabs: [Плагины] | [Инструменты] | [AI: Скиллы]
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 2, 10, 8),
            child: Row(
              children: [
                _buildSegmentButton(
                  0,
                  'Плагины ($pluginCount)',
                  LucideIcons.blocks,
                  c,
                ),
                const SizedBox(width: 5),
                _buildSegmentButton(1, 'Инструменты', LucideIcons.wrench, c),
                const SizedBox(width: 5),
                _buildSegmentButton(2, 'Скиллы / MCP', LucideIcons.sparkles, c),
              ],
            ),
          ),

          Divider(height: 1, color: c.border.withValues(alpha: 0.7)),

          Expanded(
            child: IndexedStack(
              index: _selectedTabSection,
              children: [
                _buildUserPluginsView(c),
                _selectedExtension == -1
                    ? _buildExtensionsList(c)
                    : _buildExtensionView(_selectedExtension, l10n, c),
                _buildAiSkillsAndMcpView(c),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentButton(
    int index,
    String label,
    IconData icon,
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) {
    final isSelected = _selectedTabSection == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() {
          _selectedTabSection = index;
          _selectedExtension = -1;
        }),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected
                ? c.accent.withValues(alpha: 0.16)
                : c.card.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? c.accent.withValues(alpha: 0.55)
                  : c.border.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 11, color: isSelected ? c.accent : c.muted),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? c.fg : c.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TAB 1: USER PLUGINS
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildUserPluginsView(
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) {
    final pluginState = ref.watch(quantumPluginServiceProvider);
    final pluginService = ref.read(quantumPluginServiceProvider.notifier);
    final mono = resolveBundledMonoFont('JetBrains Mono');

    return RefreshIndicator(
      onRefresh: () => pluginService.loadPlugins(),
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // Primary AI CTA + Manual template creation
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _askRoxum(
                    'Помоги мне создать или улучшить плагин для QuantumIDE. '
                    'Сначала вызови `listPlugins` и `getPluginSchema`, кратко покажи мои текущие плагины '
                    'и спроси, какие кнопки, команды терминала, иконки, сниппеты или AI-персоны я хочу добавить.',
                  ),
                  icon: const Icon(LucideIcons.sparkles, size: 13),
                  label: const Text(
                    'Создать с Roxum',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: c.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              OutlinedButton.icon(
                onPressed: () => _showAddPluginDialog(context, c),
                icon: const Icon(LucideIcons.plus, size: 13),
                label: const Text('Шаблон', style: TextStyle(fontSize: 11)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.fg,
                  side: BorderSide(color: c.border),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Visual UI Customizer Banner
          InkWell(
            onTap: () => UiCustomizerModal.show(
              context,
              isRu: Localizations.localeOf(context).languageCode == 'ru',
            ),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: c.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.accent.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: c.accent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      LucideIcons.sliders_horizontal,
                      size: 18,
                      color: c.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Интерфейс и Conduit-клавиши',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.fg,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Клавиши терминала, вкладки панели и порядок бокового меню',
                          style: GoogleFonts.inter(fontSize: 10, color: c.muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(LucideIcons.chevron_right, size: 15, color: c.accent),
                ],
              ),
            ),
          ),

          // Plugin JSON parse errors alert (if any)
          if (pluginState.pluginErrors.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: c.error.withValues(alpha: 0.38)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(LucideIcons.triangle_alert, size: 14, color: c.error),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Ошибки в JSON-плагинах (${pluginState.pluginErrors.length})',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: c.error,
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _askRoxum(
                          'В папке `.quantum/plugins/` есть ошибки JSON:\n'
                          '${pluginState.pluginErrors.entries.map((e) => '- ${e.key}: ${e.value}').join('\n')}\n\n'
                          'Прочитай сломанные файлы и почини их через `upsertPlugin`.',
                        ),
                        child: Text(
                          'Починить ИИ',
                          style: TextStyle(fontSize: 10.5, color: c.error),
                        ),
                      ),
                    ],
                  ),
                  for (final entry in pluginState.pluginErrors.entries)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${entry.key}: ${entry.value}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: mono,
                          fontSize: 9.5,
                          color: c.fg.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),
          Text(
            'УСТАНОВЛЕННЫЕ ПЛАГИНЫ (${pluginState.plugins.length})',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: c.muted,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 8),

          if (pluginState.plugins.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.border),
              ),
              child: Column(
                children: [
                  Icon(LucideIcons.puzzle, size: 26, color: c.accent),
                  const SizedBox(height: 8),
                  Text(
                    'Нет установленных плагинов',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: c.fg,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Создайте плагин через Roxum ИИ или из шаблона выше — он сразу заработает в редакторе и терминале.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(fontSize: 10.5, color: c.muted),
                  ),
                ],
              ),
            ),

          for (final plugin in pluginState.plugins)
            _buildPluginCard(plugin, pluginService, c, mono),

          const SizedBox(height: 10),
          _buildPluginDocumentationCard(c, mono),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildPluginCard(
    QuantumPlugin plugin,
    QuantumPluginService pluginService,
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
    String mono,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: plugin.isEnabled
              ? c.accent.withValues(alpha: 0.42)
              : c.border.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: c.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(LucideIcons.puzzle, size: 15, color: c.accent),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            plugin.name,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: c.fg,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'v${plugin.version}',
                          style: TextStyle(
                            fontFamily: mono,
                            fontSize: 9.5,
                            color: c.muted,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${plugin.id} · ${plugin.author}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(fontSize: 10, color: c.muted),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: plugin.isEnabled,
                activeThumbColor: Colors.white,
                activeTrackColor: c.accent,
                onChanged: (val) => pluginService.togglePlugin(plugin.id, val),
              ),
            ],
          ),
          if (plugin.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              plugin.description,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: c.fg.withValues(alpha: 0.8),
                height: 1.32,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 5,
            runSpacing: 4,
            children: [
              if (plugin.folderIcons.isNotEmpty || plugin.fileIcons.isNotEmpty)
                _buildFeaturePill(
                  LucideIcons.palette,
                  '${plugin.folderIcons.length + plugin.fileIcons.length} иконок',
                  c.accent,
                ),
              if (plugin.terminalCommands.isNotEmpty)
                _buildFeaturePill(
                  LucideIcons.terminal,
                  '${plugin.terminalCommands.length} команд',
                  const Color(0xFF10B981),
                ),
              if (plugin.customBots.isNotEmpty)
                _buildFeaturePill(
                  LucideIcons.bot,
                  '${plugin.customBots.length} AI-персон',
                  const Color(0xFFF59E0B),
                ),
              if (plugin.customButtons.isNotEmpty)
                _buildFeaturePill(
                  LucideIcons.sparkles,
                  '${plugin.customButtons.length} кнопок',
                  c.accent,
                ),
              if (plugin.snippets.isNotEmpty)
                _buildFeaturePill(
                  LucideIcons.code,
                  '${plugin.snippets.length} сниппетов',
                  const Color(0xFF06B6D4),
                ),
              if (plugin.terminalLayout != null || plugin.sidebarLayout != null)
                _buildFeaturePill(
                  LucideIcons.layout_grid,
                  'Раскладка UI',
                  const Color(0xFFA855F7),
                ),
              if (plugin.disabledTabs.isNotEmpty)
                _buildFeaturePill(
                  LucideIcons.eye_off,
                  '${plugin.disabledTabs.length} скрыто',
                  const Color(0xFFF97316),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Divider(color: c.border.withValues(alpha: 0.5), height: 1),
          const SizedBox(height: 4),
          Row(
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => _askRoxum(
                  'Улучши мой плагин QuantumIDE `${plugin.id}` ("${plugin.name}", файл `${plugin.filePath}`). '
                  'Прочитай его содержимое через `listPlugins` и `readFile`, предложи улучшения и спроси, что добавить.',
                ),
                icon: Icon(LucideIcons.sparkles, size: 12, color: c.accent),
                label: Text(
                  'Улучшить ИИ',
                  style: TextStyle(fontSize: 10.5, color: c.accent),
                ),
              ),
              const Spacer(),
              if (plugin.filePath.isNotEmpty)
                IconButton(
                  icon: Icon(LucideIcons.file_code, size: 14, color: c.muted),
                  tooltip: 'Открыть JSON в редакторе',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    ref.read(editorProvider.notifier).openFile(plugin.filePath);
                    _closeMobileDrawerIfNeeded();
                  },
                ),
              IconButton(
                icon: Icon(LucideIcons.trash_2, size: 14, color: c.error),
                tooltip: 'Удалить плагин',
                visualDensity: VisualDensity.compact,
                onPressed: () => _confirmDeletePlugin(plugin.id, plugin.name, c),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturePill(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 9.5,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeletePlugin(
    String pluginId,
    String pluginName,
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          'Удалить плагин?',
          style: TextStyle(
            color: c.fg,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Удалить "$pluginName" с диска?',
          style: TextStyle(color: c.muted, fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Отмена', style: TextStyle(color: c.muted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: c.error),
            onPressed: () {
              Navigator.pop(ctx);
              ref
                  .read(quantumPluginServiceProvider.notifier)
                  .deletePlugin(pluginId);
            },
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }

  void _showAddPluginDialog(
    BuildContext context,
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) {
    String selectedTemplate = 'buttons';
    final nameController = TextEditingController(text: 'Кнопки быстрых действий');

    const templates = [
      (
        type: 'buttons',
        title: 'Кнопки панели и Command Palette',
        desc: 'Свои кнопки в шапке редактора (команды, AI-промпты, сниппеты)',
      ),
      (
        type: 'terminal',
        title: 'Команды Conduit-терминала',
        desc: 'Быстрые чипы команд в нижней панели терминала',
      ),
      (
        type: 'snippets',
        title: 'Свои сниппеты кода',
        desc: 'Шаблоны для автодополнения в редакторе и панели Snippets',
      ),
      (
        type: 'chatbot',
        title: 'AI-персона для чата Roxum',
        desc: 'Собственный ментор / ревьюер с системным промптом',
      ),
      (
        type: 'icons',
        title: 'Иконки папок и файлов',
        desc: 'Кастомные иконки и цвета в Проводнике',
      ),
      (
        type: 'ui_layout',
        title: 'Раскладка UI и клавиш',
        desc: 'Конфигурация клавиш Conduit-терминала и боковой панели',
      ),
      (
        type: 'tabs',
        title: 'Минималистичные вкладки',
        desc: 'Скрытие лишних разделов боковой панели',
      ),
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          backgroundColor: c.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(LucideIcons.puzzle, color: c.accent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Создать плагин QuantumIDE',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: c.fg,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Выберите шаблон:',
                    style: GoogleFonts.inter(fontSize: 11.5, color: c.muted),
                  ),
                  const SizedBox(height: 8),
                  for (final t in templates)
                    InkWell(
                      onTap: () {
                        setDlgState(() {
                          selectedTemplate = t.type;
                          nameController.text = t.title;
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: selectedTemplate == t.type
                              ? c.accent.withValues(alpha: 0.14)
                              : c.bg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: selectedTemplate == t.type
                                ? c.accent
                                : c.border.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selectedTemplate == t.type
                                  ? LucideIcons.circle_check
                                  : LucideIcons.circle_dot,
                              size: 15,
                              color: selectedTemplate == t.type
                                  ? c.accent
                                  : c.muted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.title,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: c.fg,
                                    ),
                                  ),
                                  Text(
                                    t.desc,
                                    style: GoogleFonts.inter(
                                      fontSize: 10.5,
                                      color: c.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameController,
                    style: GoogleFonts.inter(fontSize: 12, color: c.fg),
                    decoration: InputDecoration(
                      labelText: 'Название плагина',
                      labelStyle: TextStyle(color: c.accent, fontSize: 11),
                      filled: true,
                      fillColor: c.bg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Отмена', style: TextStyle(color: c.muted)),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: c.accent,
                foregroundColor: c.onAccent,
              ),
              onPressed: () async {
                final customName = nameController.text.trim();
                Navigator.pop(ctx);
                final service = ref.read(quantumPluginServiceProvider.notifier);
                final created = await service.createPluginFromTemplate(
                  selectedTemplate,
                  customName: customName.isNotEmpty ? customName : null,
                );
                if (created.filePath.isNotEmpty) {
                  ref.read(editorProvider.notifier).openFile(created.filePath);
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Плагин "${created.name}" создан в .quantum/plugins/ и активирован',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(LucideIcons.check, size: 14),
              label: const Text('Создать'),
            ),
          ],
        ),
      ),
    ).whenComplete(nameController.dispose);
  }

  Widget _buildPluginDocumentationCard(
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
    String mono,
  ) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _isDocExpanded = !_isDocExpanded),
            child: Row(
              children: [
                Icon(LucideIcons.book_open, size: 14, color: c.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Формат JSON-плагинов QuantumIDE',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: c.fg,
                    ),
                  ),
                ),
                Icon(
                  _isDocExpanded
                      ? LucideIcons.chevron_up
                      : LucideIcons.chevron_down,
                  size: 13,
                  color: c.muted,
                ),
              ],
            ),
          ),
          if (_isDocExpanded) ...[
            const SizedBox(height: 8),
            Divider(color: c.border.withValues(alpha: 0.5), height: 1),
            const SizedBox(height: 8),
            Text(
              'Файлы в `.quantum/plugins/*.json` и `~/.quantum/plugins/*.json` подхватываются мгновенно. '
              'Roxum умеет создавать и обновлять их напрямую инструментами `listPlugins` / `upsertPlugin`.',
              style: GoogleFonts.inter(
                fontSize: 10.5,
                color: c.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: c.border.withValues(alpha: 0.6)),
              ),
              child: SelectableText(
                '{\n'
                '  "id": "my_plugin",\n'
                '  "name": "Мой плагин",\n'
                '  "folderIcons": {"widgets": {"icon": "palette", "color": "#E91E63"}},\n'
                '  "terminalCommands": [{"name": "Pub Get", "command": "flutter pub get"}],\n'
                '  "customButtons": [{"id": "b1", "label": "Review", "action": "ai_prompt", "payload": "..."}],\n'
                '  "customBots": [{"id": "mentor", "name": "Ментор", "systemPrompt": "..."}],\n'
                '  "snippets": [{"prefix": "qcard", "label": "Card", "body": "...", "languages": ["dart"]}]\n'
                '}',
                style: TextStyle(
                  fontFamily: mono,
                  fontSize: 9.5,
                  color: c.accent,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TAB 2: BUILT-IN IDE TOOLS (Todo Tree, Test Runner, Deps, Snippets)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildExtensionsList(
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) {
    final todoCount = ref.watch(todoTreeProvider.select((s) => s.items.length));
    final testState = ref.watch(testRunnerProvider);
    final depOutdated = ref.watch(
      dependencyCheckerProvider.select((s) => s.outdatedCount),
    );
    final pluginSnippetsCount = ref.watch(
      quantumPluginServiceProvider.select((s) => s.activeSnippets.length),
    );

    final extensions = [
      _ExtensionData(
        icon: LucideIcons.list_todo,
        name: 'Todo Tree',
        description: 'Поиск TODO / FIXME / BUG в комментариях с переходом в код',
        color: const Color(0xFFF59E0B),
        badge: todoCount > 0 ? '$todoCount' : null,
      ),
      _ExtensionData(
        icon: LucideIcons.play,
        name: 'Test Runner',
        description: 'Запуск Flutter/Dart/Node тестов с подробными логами ошибок',
        color: const Color(0xFF10B981),
        badge: testState.results.isNotEmpty
            ? '${testState.passed}/${testState.results.length}'
            : null,
      ),
      _ExtensionData(
        icon: LucideIcons.package,
        name: 'Dependency Checker',
        description: 'Проверка pubspec.yaml / package.json и свежих версий pub',
        color: const Color(0xFFF97316),
        badge: depOutdated > 0 ? '$depOutdated обн.' : null,
      ),
      _ExtensionData(
        icon: LucideIcons.code,
        name: 'Snippets',
        description: 'Вставка готовых шаблонов кода и сниппетов из плагинов',
        color: const Color(0xFF06B6D4),
        badge: '${_builtInSnippets.length + pluginSnippetsCount}',
      ),
    ];

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: extensions.length,
      itemBuilder: (context, index) =>
          _buildExtensionCard(extensions[index], index, c),
    );
  }

  Widget _buildExtensionCard(
    _ExtensionData ext,
    int index,
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _selectedExtension = index),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: c.border.withValues(alpha: 0.65)),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: ext.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(ext.icon, size: 17, color: ext.color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            ext.name,
                            style: GoogleFonts.inter(
                              color: c.fg,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (ext.badge != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: ext.color.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              ext.badge!,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: ext.color,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ext.description,
                      style: GoogleFonts.inter(color: c.muted, fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              Icon(LucideIcons.chevron_right, size: 14, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExtensionView(
    int index,
    AppLocalizations l10n,
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) {
    return switch (index) {
      0 => _buildTodoTreeView(l10n, c),
      1 => _buildTestRunnerView(c),
      2 => _buildDependencyCheckerView(c),
      3 => _buildSnippetsView(c),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _buildBackHeader(
    String title,
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      child: Row(
        children: [
          InkWell(
            onTap: () => setState(() => _selectedExtension = -1),
            borderRadius: BorderRadius.circular(7),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: c.border.withValues(alpha: 0.6)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.arrow_left, size: 12, color: c.fg),
                  const SizedBox(width: 4),
                  Text(
                    'Назад',
                    style: GoogleFonts.inter(color: c.fg, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                color: c.fg,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodoTreeView(
    AppLocalizations l10n,
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) {
    final todoState = ref.watch(todoTreeProvider);
    final mono = resolveBundledMonoFont('JetBrains Mono');

    return Column(
      children: [
        _buildBackHeader('Todo Tree', c),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: todoState.isLoading
                      ? null
                      : () => ref.read(todoTreeProvider.notifier).scan(),
                  icon: const Icon(LucideIcons.refresh_cw, size: 12),
                  label: Text(
                    l10n.scrScanProject997f01,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (todoState.items.isNotEmpty) ...[
                const SizedBox(height: 6),
                TextField(
                  controller: _todoFilterCtrl,
                  style: GoogleFonts.inter(fontSize: 11.5, color: c.fg),
                  decoration: InputDecoration(
                    hintText: 'Фильтр по тексту, файлу или тегу...',
                    hintStyle: GoogleFonts.inter(fontSize: 11, color: c.muted),
                    prefixIcon: Icon(LucideIcons.search, size: 13, color: c.muted),
                    isDense: true,
                    filled: true,
                    fillColor: c.card,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 7,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: c.border),
                    ),
                  ),
                  onChanged: (v) =>
                      ref.read(todoTreeProvider.notifier).setFilter(v),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 4),
        if (todoState.isLoading)
          const Expanded(
            child: Center(
              child: CircularProgressIndicator(
                color: Color(0xFFF59E0B),
                strokeWidth: 2,
              ),
            ),
          )
        else if (todoState.filtered.isEmpty)
          Expanded(
            child: Center(
              child: Text(
                todoState.items.isEmpty
                    ? 'Нажмите «Сканировать проект» для поиска TODO/FIXME'
                    : 'Ничего не найдено по фильтру',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(color: c.muted, fontSize: 11.5),
              ),
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: todoState.filtered.length,
              itemBuilder: (context, index) {
                final item = todoState.filtered[index];
                final typeColor = item.type == 'FIXME' || item.type == 'BUG'
                    ? c.error
                    : item.type == 'TODO'
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFFA855F7);

                return InkWell(
                  onTap: () {
                    ref
                        .read(editorProvider.notifier)
                        .openFile(item.absolutePath, line: item.line - 1);
                    _closeMobileDrawerIfNeeded();
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: c.border.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: typeColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.type,
                            style: TextStyle(
                              fontFamily: mono,
                              color: typeColor,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.text,
                                style: GoogleFonts.inter(
                                  color: c.fg,
                                  fontSize: 11,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${item.filePath}:${item.line}',
                                style: TextStyle(
                                  fontFamily: mono,
                                  color: c.muted,
                                  fontSize: 9.5,
                                ),
                              ),
                            ],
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
    );
  }

  Widget _buildTestRunnerView(
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) {
    final testState = ref.watch(testRunnerProvider);
    final activePath = ref.watch(editorProvider.select((s) => s.activeFilePath));
    final isActiveTestFile =
        activePath != null && activePath.endsWith('_test.dart');
    final mono = resolveBundledMonoFont('JetBrains Mono');

    return Column(
      children: [
        _buildBackHeader('Test Runner', c),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: testState.isRunning
                      ? null
                      : () => ref.read(testRunnerProvider.notifier).runAll(),
                  icon: testState.isRunning
                      ? const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            color: Colors.black,
                          ),
                        )
                      : const Icon(LucideIcons.play, size: 12),
                  label: Text(
                    testState.isRunning ? 'Запуск...' : 'Все тесты',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (isActiveTestFile) ...[
                const SizedBox(width: 6),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: c.fg,
                    side: BorderSide(color: c.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: testState.isRunning
                      ? null
                      : () => ref
                            .read(testRunnerProvider.notifier)
                            .runFile(activePath),
                  child: const Text('Файл', style: TextStyle(fontSize: 11)),
                ),
              ],
            ],
          ),
        ),
        if (testState.results.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                _buildTestBadge('${testState.passed} OK', const Color(0xFF10B981)),
                const SizedBox(width: 6),
                _buildTestBadge('${testState.failed} упало', c.error),
                const Spacer(),
                if (testState.failed > 0 || testState.status == TestStatus.error)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () {
                      final failedSummary = testState.results
                          .where((r) => r.status != TestStatus.passed)
                          .take(5)
                          .map(
                            (r) =>
                                '- ${r.name}${r.error != null ? '\n  ${r.error}' : ''}',
                          )
                          .join('\n');
                      _askRoxum(
                        'Тесты проекта упали. Проанализируй ошибки и исправь код:\n\n$failedSummary',
                      );
                    },
                    icon: Icon(LucideIcons.sparkles, size: 12, color: c.accent),
                    label: Text(
                      'Починить ИИ',
                      style: TextStyle(fontSize: 10.5, color: c.accent),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: testState.results.isEmpty
              ? Center(
                  child: Text(
                    testState.isRunning
                        ? 'Выполняю тесты...'
                        : 'Нажмите «Все тесты» для запуска',
                    style: GoogleFonts.inter(color: c.muted, fontSize: 11.5),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: testState.results.length,
                  itemBuilder: (context, index) {
                    final result = testState.results[index];
                    final color = result.status == TestStatus.passed
                        ? const Color(0xFF10B981)
                        : result.status == TestStatus.failed
                        ? c.error
                        : const Color(0xFFF59E0B);
                    final icon = result.status == TestStatus.passed
                        ? LucideIcons.circle_check
                        : result.status == TestStatus.failed
                        ? LucideIcons.circle_x
                        : LucideIcons.triangle_alert;

                    return Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: c.card,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: result.status == TestStatus.passed
                              ? c.border.withValues(alpha: 0.5)
                              : color.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(icon, size: 13, color: color),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  result.name,
                                  style: GoogleFonts.inter(
                                    color: c.fg,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (result.duration != null)
                                Text(
                                  '${result.duration!.inMilliseconds}ms',
                                  style: TextStyle(
                                    fontFamily: mono,
                                    color: c.muted,
                                    fontSize: 9.5,
                                  ),
                                ),
                            ],
                          ),
                          if (result.error != null &&
                              result.error!.trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: c.bg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: SelectableText(
                                result.error!.length > 500
                                    ? '${result.error!.substring(0, 500)}...'
                                    : result.error!,
                                style: TextStyle(
                                  fontFamily: mono,
                                  color: color,
                                  fontSize: 9.5,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildTestBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildDependencyCheckerView(
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) {
    final depState = ref.watch(dependencyCheckerProvider);
    final mono = resolveBundledMonoFont('JetBrains Mono');

    return Column(
      children: [
        _buildBackHeader('Dependency Checker', c),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFF97316),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: depState.isLoading
                  ? null
                  : () => ref.read(dependencyCheckerProvider.notifier).check(),
              icon: depState.isLoading
                  ? const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.8,
                        color: Colors.black,
                      ),
                    )
                  : const Icon(LucideIcons.refresh_cw, size: 12),
              label: Text(
                depState.isLoading
                    ? 'Проверка...'
                    : 'Проверить зависимости',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
        if (depState.sourceLabel != null || depState.outdatedCount > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 2),
            child: Row(
              children: [
                if (depState.sourceLabel != null)
                  Text(
                    depState.sourceLabel!,
                    style: TextStyle(fontFamily: mono, fontSize: 9.5, color: c.muted),
                  ),
                const Spacer(),
                if (depState.outdatedCount > 0)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () {
                      final outdated = depState.dependencies
                          .where((d) => d.status == DependencyStatus.outdated)
                          .map((d) => '${d.name}: ${d.currentVersion} -> ${d.latestVersion}')
                          .join('\n');
                      _askRoxum(
                        'Проверь и безопасно обнови устаревшие зависимости проекта:\n$outdated',
                      );
                    },
                    icon: Icon(LucideIcons.sparkles, size: 12, color: c.accent),
                    label: Text(
                      'Обновить ИИ (${depState.outdatedCount})',
                      style: TextStyle(fontSize: 10.5, color: c.accent),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: depState.dependencies.isEmpty
              ? Center(
                  child: Text(
                    depState.isLoading
                        ? 'Анализ зависимостей...'
                        : (depState.error ?? 'Нажмите «Проверить зависимости»'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(color: c.muted, fontSize: 11.5),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: depState.dependencies.length,
                  itemBuilder: (context, index) {
                    final dep = depState.dependencies[index];
                    final isOutdated = dep.status == DependencyStatus.outdated;
                    final badgeColor = isOutdated
                        ? const Color(0xFFF97316)
                        : const Color(0xFF10B981);

                    return Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: c.card,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isOutdated
                              ? badgeColor.withValues(alpha: 0.4)
                              : c.border.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(LucideIcons.package, size: 13, color: badgeColor),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        dep.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                          color: c.fg,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (dep.isDev) ...[
                                      const SizedBox(width: 5),
                                      Text(
                                        'dev',
                                        style: TextStyle(
                                          fontSize: 9,
                                          color: c.muted,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  isOutdated && dep.latestVersion != null
                                      ? '${dep.currentVersion} → ${dep.latestVersion}'
                                      : dep.currentVersion,
                                  style: TextStyle(
                                    fontFamily: mono,
                                    color: isOutdated ? badgeColor : c.muted,
                                    fontSize: 9.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              isOutdated ? 'Обновить' : 'OK',
                              style: GoogleFonts.inter(
                                color: badgeColor,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  static const List<CustomPluginSnippet> _builtInSnippets = [
    CustomPluginSnippet(
      prefix: 'stless',
      label: 'StatelessWidget',
      description: 'Базовый StatelessWidget',
      languages: ['dart'],
      body:
          'class MyWidget extends StatelessWidget {\n'
          '  const MyWidget({super.key});\n\n'
          '  @override\n'
          '  Widget build(BuildContext context) {\n'
          '    return const SizedBox();\n'
          '  }\n'
          '}',
    ),
    CustomPluginSnippet(
      prefix: 'stful',
      label: 'StatefulWidget',
      description: 'Базовый StatefulWidget со State',
      languages: ['dart'],
      body:
          'class MyWidget extends StatefulWidget {\n'
          '  const MyWidget({super.key});\n\n'
          '  @override\n'
          '  State<MyWidget> createState() => _MyWidgetState();\n'
          '}\n\n'
          'class _MyWidgetState extends State<MyWidget> {\n'
          '  @override\n'
          '  Widget build(BuildContext context) {\n'
          '    return const SizedBox();\n'
          '  }\n'
          '}',
    ),
    CustomPluginSnippet(
      prefix: 'stlessp',
      label: 'ConsumerWidget (Riverpod)',
      description: 'Riverpod ConsumerWidget',
      languages: ['dart'],
      body:
          'class MyView extends ConsumerWidget {\n'
          '  const MyView({super.key});\n\n'
          '  @override\n'
          '  Widget build(BuildContext context, WidgetRef ref) {\n'
          '    return const SizedBox();\n'
          '  }\n'
          '}',
    ),
    CustomPluginSnippet(
      prefix: 'stfulp',
      label: 'ConsumerStatefulWidget',
      description: 'Riverpod ConsumerStatefulWidget',
      languages: ['dart'],
      body:
          'class MyView extends ConsumerStatefulWidget {\n'
          '  const MyView({super.key});\n\n'
          '  @override\n'
          '  ConsumerState<MyView> createState() => _MyViewState();\n'
          '}\n\n'
          'class _MyViewState extends ConsumerState<MyView> {\n'
          '  @override\n'
          '  Widget build(BuildContext context) {\n'
          '    return const SizedBox();\n'
          '  }\n'
          '}',
    ),
    CustomPluginSnippet(
      prefix: 'provider',
      label: 'StateProvider',
      description: 'Riverpod StateProvider',
      languages: ['dart'],
      body: 'final counterProvider = StateProvider<int>((ref) => 0);',
    ),
    CustomPluginSnippet(
      prefix: 'listview',
      label: 'ListView.builder',
      description: 'Список с отступами',
      languages: ['dart'],
      body:
          'ListView.builder(\n'
          '  itemCount: items.length,\n'
          '  itemBuilder: (context, index) {\n'
          '    final item = items[index];\n'
          '    return ListTile(title: Text(item.toString()));\n'
          '  },\n'
          ')',
    ),
    CustomPluginSnippet(
      prefix: 'try',
      label: 'Try-Catch-Finally',
      description: 'Безопасный блок try/catch',
      languages: ['dart'],
      body:
          'try {\n'
          '  // TODO\n'
          '} catch (e, st) {\n'
          '  debugPrint(\'Error: \$e\\n\$st\');\n'
          '}',
    ),
    CustomPluginSnippet(
      prefix: 'testwidget',
      label: 'Widget Test',
      description: 'Flutter testWidgets шаблон',
      languages: ['dart'],
      body:
          'testWidgets(\'renders widget\', (tester) async {\n'
          '  await tester.pumpWidget(const MaterialApp(home: MyWidget()));\n'
          '  expect(find.byType(MyWidget), findsOneWidget);\n'
          '});',
    ),
  ];

  void _insertOrCopySnippet(CustomPluginSnippet snippet) {
    final ed = ref.read(editorProvider);
    final hasFile =
        ed.openFiles.isNotEmpty &&
        ed.activeTabIndex >= 0 &&
        ed.activeTabIndex < ed.openFiles.length;
    if (hasFile) {
      ed.openFiles[ed.activeTabIndex].controller.replaceSelection(snippet.body);
      _closeMobileDrawerIfNeeded();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Сниппет «${snippet.label}» вставлен в редактор'),
          duration: const Duration(seconds: 1),
        ),
      );
    } else {
      Clipboard.setData(ClipboardData(text: snippet.body));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Код сниппета «${snippet.label}» скопирован в буфер обмена',
          ),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  Widget _buildSnippetsView(
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) {
    final pluginSnippets = ref.watch(
      quantumPluginServiceProvider.select((s) => s.activeSnippets),
    );
    final mono = resolveBundledMonoFont('JetBrains Mono');
    final all = [...pluginSnippets, ..._builtInSnippets];

    return Column(
      children: [
        _buildBackHeader('Сниппеты кода', c),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
          child: Text(
            'Нажмите на сниппет — полный шаблон кода вставится в позицию курсора активного файла.',
            style: GoogleFonts.inter(color: c.muted, fontSize: 10.5),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: all.length,
            itemBuilder: (context, index) {
              final s = all[index];
              final isFromPlugin = index < pluginSnippets.length;
              final badgeColor = isFromPlugin ? c.accent : const Color(0xFF06B6D4);

              return InkWell(
                onTap: () => _insertOrCopySnippet(s),
                child: Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: c.card,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isFromPlugin
                          ? c.accent.withValues(alpha: 0.4)
                          : c.border.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          s.prefix,
                          style: TextStyle(
                            fontFamily: mono,
                            color: badgeColor,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.label,
                              style: GoogleFonts.inter(
                                color: c.fg,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (s.description.isNotEmpty)
                              Text(
                                s.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  color: c.muted,
                                  fontSize: 10,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Icon(LucideIcons.plus, size: 13, color: badgeColor),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TAB 3: AI SKILLS & MCP
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildAiSkillsAndMcpView(
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) {
    final workspace = ref.watch(workspaceProvider).currentPath ?? '';
    final remoteState = ref.watch(remoteSkillRegistryProvider);
    final allSkills = RoxumSkillLoader.loadAllSkills(
      workspace,
      overrideManagedDir:
          remoteState.skillsDir.isNotEmpty ? remoteState.skillsDir : null,
    );
    final remoteSkills = allSkills.where((s) => s.scope == 'global').toList();
    final projectSkills = allSkills.where((s) => s.scope == 'project').toList();
    final builtinSkills = allSkills.where((s) => s.scope == 'builtin').toList();
    final installedIds = allSkills.map((s) => s.id.toLowerCase()).toSet();
    final missingFeatured = RemoteSkillRegistryService.featuredSkills
        .where((f) => !installedIds.contains(f.id.toLowerCase()))
        .toList();

    final mcpServersAsync = ref.watch(mcpServersProvider);
    final mcpConns = ref.watch(mcpConnectionsProvider);
    final mono = resolveBundledMonoFont('JetBrains Mono');

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        if (workspace.isNotEmpty) ...[
          _buildHooksGuardrailsCard(workspace, c),
          const SizedBox(height: 14),
        ],
        // MCP Servers card
        Row(
          children: [
            Text(
              'MCP-СЕРВЕРЫ',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: c.muted,
                letterSpacing: 0.7,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const McpCenterScreen()),
              ),
              icon: Icon(LucideIcons.plug, size: 12, color: c.accent),
              label: Text(
                'Центр MCP',
                style: TextStyle(fontSize: 10.5, color: c.accent),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        mcpServersAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
          error: (err, _) => Text(
            '$err',
            style: TextStyle(color: c.error, fontSize: 11),
          ),
          data: (servers) {
            if (servers.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.border.withValues(alpha: 0.6)),
                ),
                child: Text(
                  'Нет настроенных MCP-серверов. Откройте Центр MCP, чтобы подключить Dart/Flutter MCP, Context7 или GitMCP.',
                  style: GoogleFonts.inter(fontSize: 11, color: c.muted),
                ),
              );
            }
            return Column(
              children: [
                for (final srv in servers)
                  Builder(
                    builder: (_) {
                      final conn = mcpConns[srv.id];
                      final isConnected = conn?.status == McpStatus.connected;
                      final statusColor = isConnected
                          ? const Color(0xFF10B981)
                          : conn?.status == McpStatus.error
                          ? c.error
                          : c.muted;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: c.card,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: isConnected
                                ? statusColor.withValues(alpha: 0.4)
                                : c.border.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: statusColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    srv.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.fg,
                                    ),
                                  ),
                                  Text(
                                    isConnected
                                        ? 'Подключён · ${conn!.tools.length} инструментов'
                                        : (conn?.errorMessage ??
                                              (srv.enabled
                                                  ? 'Ожидание подключения'
                                                  : 'Отключён')),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 10,
                                      color: statusColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),

        // Roxum Skills header + GitHub updater toolbar
        Row(
          children: [
            Expanded(
              child: Text(
                'СКИЛЛЫ ROXUM (${allSkills.length})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: c.muted,
                  letterSpacing: 0.7,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Проверить обновления скиллов с GitHub',
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              padding: const EdgeInsets.all(4),
              onPressed: remoteState.isChecking
                  ? null
                  : () async {
                      final summary = await ref
                          .read(remoteSkillRegistryProvider.notifier)
                          .checkAndUpdateAll(silent: false);
                      if (!mounted) return;
                      final msg = summary.checked == 0
                          ? 'Нет GitHub-скиллов для проверки'
                          : (summary.updated > 0
                                ? 'Обновлено скиллов: ${summary.updated} (${summary.updatedLabels.join(', ')})'
                                : (summary.failed > 0 && summary.upToDate == 0
                                      ? 'Не удалось проверить обновления'
                                      : 'Все GitHub-скиллы актуальны'));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(msg),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
              icon: remoteState.isChecking
                  ? SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.8,
                        color: c.accent,
                      ),
                    )
                  : Icon(LucideIcons.refresh_cw, size: 13, color: c.accent),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(0, 28),
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () => _showInstallGitHubSkillDialog(c),
              icon: Icon(LucideIcons.cloud_download, size: 12, color: c.accent),
              label: Text(
                'GitHub',
                style: TextStyle(fontSize: 10.5, color: c.accent),
              ),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(0, 28),
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () => _askRoxum(
                'Создай новый проектный скилл в `.quantum/skills/<id>/SKILL.md` (с YAML frontmatter `name`, `description`, `keywords`). '
                'Спроси меня, какую задачу или правило должен автоматизировать этот скилл.',
              ),
              icon: Icon(LucideIcons.plus, size: 12, color: c.accent),
              label: Text(
                'Новый',
                style: TextStyle(fontSize: 10.5, color: c.accent),
              ),
            ),
          ],
        ),
        if (remoteState.statusMessage != null ||
            remoteState.lastError != null) ...[
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: (remoteState.lastError != null ? c.error : c.accent)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: (remoteState.lastError != null ? c.error : c.accent)
                    .withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              remoteState.lastError ?? remoteState.statusMessage!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 10,
                color: remoteState.lastError != null ? c.error : c.fg,
              ),
            ),
          ),
        ],
        const SizedBox(height: 6),

        // Curated missing featured skills (1-tap restore/install)
        for (final featured in missingFeatured)
          _buildFeaturedSkillPromoCard(
            featured: featured,
            busy: remoteState.busySkillIds.contains(featured.id) ||
                remoteState.busySkillIds.contains(featured.repo),
            c: c,
            mono: mono,
          ),

        // Installed GitHub / global skills
        for (final skill in remoteSkills)
          _buildSkillCard(
            skill: skill,
            meta: remoteState.metaById(skill.id),
            isBusy: remoteState.busySkillIds.contains(skill.id) ||
                (skill.repo != null &&
                    remoteState.busySkillIds.contains(skill.repo)),
            c: c,
            mono: mono,
          ),

        // Project-local skills & built-in recipes
        for (final skill in [...projectSkills, ...builtinSkills])
          _buildSkillCard(
            skill: skill,
            meta: null,
            isBusy: false,
            c: c,
            mono: mono,
          ),
      ],
    );
  }

  Widget _buildFeaturedSkillPromoCard({
    required FeaturedRemoteSkill featured,
    required bool busy,
    required ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
    required String mono,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.sparkles, size: 13, color: c.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  featured.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: c.fg,
                  ),
                ),
              ),
              if (featured.bundledVersion != null)
                Text(
                  'v${featured.bundledVersion}',
                  style: TextStyle(
                    fontFamily: mono,
                    fontSize: 9.5,
                    color: c.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            featured.summary,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              color: c.muted,
              height: 1.32,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 28,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: c.accent,
                foregroundColor: c.onAccent,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                textStyle: GoogleFonts.inter(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: busy
                  ? null
                  : () async {
                      try {
                        final meta = await ref
                            .read(remoteSkillRegistryProvider.notifier)
                            .installFeaturedSkill(featured);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Установлен ${featured.title} (${meta.displayVersion})',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Ошибка установки: $e')),
                        );
                      }
                    },
              icon: busy
                  ? SizedBox(
                      width: 11,
                      height: 11,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.8,
                        color: c.onAccent,
                      ),
                    )
                  : const Icon(LucideIcons.download, size: 12),
              label: Text(busy ? 'Установка…' : 'Установить скилл'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillCard({
    required RoxumSkill skill,
    required InstalledRemoteSkillMeta? meta,
    required bool isBusy,
    required ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
    required String mono,
  }) {
    final isRemote = meta != null && meta.repo.isNotEmpty;
    final hasUpdate = meta?.hasUpdateAvailable == true;
    final versionLabel = meta != null
        ? meta.displayVersion
        : (skill.version != null && skill.version!.isNotEmpty
              ? 'v${skill.version}'
              : null);
    final scopeBadge = isRemote
        ? (versionLabel ?? 'GitHub')
        : (skill.scope == 'project'
              ? (versionLabel != null ? 'проект · $versionLabel' : 'проект')
              : (skill.scope == 'global'
                    ? (versionLabel ?? 'глобальный')
                    : 'встроен'));

    return InkWell(
      onTap: skill.sourcePath != null
          ? () {
              ref.read(editorProvider.notifier).openFile(skill.sourcePath!);
              _closeMobileDrawerIfNeeded();
            }
          : null,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: hasUpdate
                ? const Color(0xFF10B981).withValues(alpha: 0.6)
                : (isRemote || skill.sourcePath != null
                      ? c.accent.withValues(alpha: 0.38)
                      : c.border.withValues(alpha: 0.55)),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isRemote
                      ? LucideIcons.globe
                      : (skill.sourcePath != null
                            ? LucideIcons.file_text
                            : LucideIcons.sparkles),
                  size: 13,
                  color: isRemote ? const Color(0xFF10B981) : c.accent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    skill.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: c.fg,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5.5,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: (isRemote ? c.accent : c.muted).withValues(
                      alpha: 0.14,
                    ),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    scopeBadge,
                    style: TextStyle(
                      fontFamily: mono,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: isRemote ? c.accent : c.muted,
                    ),
                  ),
                ),
                if (meta != null &&
                    hasUpdate &&
                    meta.latestKnownTag != null) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      '→ ${meta.latestKnownTag}',
                      style: TextStyle(
                        fontFamily: mono,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF10B981),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (isRemote || skill.resources.isNotEmpty) ...[
              const SizedBox(height: 2.5),
              Text(
                [
                  if (meta != null && meta.repo.isNotEmpty) meta.repo,
                  if (skill.resources.isNotEmpty)
                    '${skill.resources.length} файлов (references/scripts)',
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: mono,
                  fontSize: 9.2,
                  color: c.muted,
                ),
              ),
            ],
            if (skill.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                skill.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  color: c.muted,
                  height: 1.32,
                ),
              ),
            ],
            if (meta != null && meta.repo.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 5,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _skillActionPill(
                    icon: meta.autoUpdate
                        ? LucideIcons.check
                        : LucideIcons.refresh_cw,
                    label: meta.autoUpdate ? 'Автообновление' : 'Авто: выкл',
                    color: meta.autoUpdate
                        ? const Color(0xFF10B981)
                        : c.muted,
                    onTap: isBusy
                        ? null
                        : () => ref
                              .read(remoteSkillRegistryProvider.notifier)
                              .toggleAutoUpdate(meta.id, !meta.autoUpdate),
                  ),
                  _skillActionPill(
                    icon: LucideIcons.refresh_cw,
                    label: isBusy
                        ? 'Обновление…'
                        : (hasUpdate ? 'Обновить сейчас' : 'Проверить'),
                    color: hasUpdate ? const Color(0xFF10B981) : c.accent,
                    loading: isBusy,
                    onTap: isBusy
                        ? null
                        : () async {
                            final res = await ref
                                .read(remoteSkillRegistryProvider.notifier)
                                .updateSingleSkill(meta.id);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(res.message),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                  ),
                  if (skill.sourcePath != null)
                    _skillActionPill(
                      icon: LucideIcons.file_text,
                      label: 'SKILL.md',
                      color: c.muted,
                      onTap: () {
                        ref
                            .read(editorProvider.notifier)
                            .openFile(skill.sourcePath!);
                        _closeMobileDrawerIfNeeded();
                      },
                    ),
                  _skillActionPill(
                    icon: LucideIcons.trash_2,
                    label: 'Удалить',
                    color: c.error,
                    onTap: isBusy
                        ? null
                        : () => _confirmDeleteRemoteSkill(meta, c),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _skillActionPill({
    required IconData icon,
    required String label,
    required Color color,
    bool loading = false,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              SizedBox(
                width: 10,
                height: 10,
                child: CircularProgressIndicator(
                  strokeWidth: 1.6,
                  color: color,
                ),
              )
            else
              Icon(icon, size: 10.5, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteRemoteSkill(
    InstalledRemoteSkillMeta meta,
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.card,
        title: Text(
          'Удалить скилл?',
          style: GoogleFonts.inter(
            color: c.fg,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Скилл «${meta.id}» (${meta.repo}) будет удалён из глобальной папки скиллов. Его можно будет установить снова в любой момент.',
          style: GoogleFonts.inter(color: c.muted, fontSize: 12.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Отмена', style: TextStyle(color: c.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Удалить', style: TextStyle(color: c.error)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(remoteSkillRegistryProvider.notifier).removeSkill(meta.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Скилл «${meta.id}» удалён'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _showInstallGitHubSkillDialog(
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) async {
    final ctrl = TextEditingController();
    var autoUpdate = true;
    String? errorText;
    var installing = false;

    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: c.card,
            title: Row(
              children: [
                Icon(LucideIcons.cloud_download, size: 17, color: c.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Установить скилл с GitHub',
                    style: GoogleFonts.inter(
                      color: c.fg,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Вставьте ссылку или owner/repo репозитория с SKILL.md. QuantumIDE скачает последний релиз и будет автоматически обновлять скилл.',
                    style: GoogleFonts.inter(
                      color: c.muted,
                      fontSize: 11.5,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    style: GoogleFonts.inter(color: c.fg, fontSize: 12.5),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'asimawdah/material-expressive-skill',
                      hintStyle: TextStyle(
                        color: c.muted.withValues(alpha: 0.65),
                        fontSize: 12,
                      ),
                      errorText: errorText,
                      filled: true,
                      fillColor: c.bg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: c.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final f in RemoteSkillRegistryService.featuredSkills)
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          backgroundColor: c.accent.withValues(alpha: 0.12),
                          side: BorderSide(
                            color: c.accent.withValues(alpha: 0.35),
                          ),
                          label: Text(
                            f.repo,
                            style: TextStyle(fontSize: 10, color: c.accent),
                          ),
                          onPressed: installing
                              ? null
                              : () {
                                  ctrl.text = f.repo;
                                  setDialogState(() => errorText = null);
                                },
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  CheckboxListTile(
                    value: autoUpdate,
                    onChanged: installing
                        ? null
                        : (v) => setDialogState(() => autoUpdate = v ?? true),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: c.accent,
                    title: Text(
                      'Автообновление при выходе новых релизов',
                      style: GoogleFonts.inter(color: c.fg, fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: installing ? null : () => Navigator.of(ctx).pop(),
                child: Text('Отмена', style: TextStyle(color: c.muted)),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: c.accent,
                  foregroundColor: c.onAccent,
                ),
                onPressed: installing
                    ? null
                    : () async {
                        final input = ctrl.text.trim();
                        if (RemoteSkillRegistryService.normalizeGitHubRepo(
                              input,
                            ) ==
                            null) {
                          setDialogState(
                            () => errorText =
                                'Введите owner/repo или URL github.com',
                          );
                          return;
                        }
                        setDialogState(() {
                          installing = true;
                          errorText = null;
                        });
                        try {
                          final meta = await ref
                              .read(remoteSkillRegistryProvider.notifier)
                              .installFromGitHub(
                                input,
                                autoUpdate: autoUpdate,
                              );
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Установлен скилл «${meta.id}» (${meta.displayVersion})',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        } catch (e) {
                          if (!ctx.mounted) return;
                          setDialogState(() {
                            installing = false;
                            errorText = '$e';
                          });
                        }
                      },
                icon: installing
                    ? SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: c.onAccent,
                        ),
                      )
                    : const Icon(LucideIcons.download, size: 13),
                label: Text(installing ? 'Загрузка…' : 'Установить'),
              ),
            ],
          ),
        ),
      );
    } finally {
      ctrl.dispose();
    }
  }

  Widget _buildHooksGuardrailsCard(
    String workspace,
    ({
      Color bg,
      Color card,
      Color fg,
      Color muted,
      Color accent,
      Color onAccent,
      Color border,
      Color error,
    })
    c,
  ) {
    final cfg = RoxumHooksConfig.loadForWorkspace(workspace);
    final activePostCount =
        cfg.postEditHooks.where((h) => h.enabled).length +
        (cfg.autoFormatDart ? 1 : 0);

    Future<void> updateCfg(RoxumHooksConfig next) async {
      await RoxumHooksConfig.saveForWorkspace(workspace, next);
      if (mounted) setState(() {});
    }

    Widget toggleRow({
      required String title,
      required String subtitle,
      required bool value,
      required ValueChanged<bool> onChanged,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: c.fg,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(fontSize: 10, color: c.muted),
                  ),
                ],
              ),
            ),
            Transform.scale(
              scale: 0.78,
              child: Switch.adaptive(
                value: value,
                activeThumbColor: Colors.white,
                activeTrackColor: c.accent,
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'ХУКИ И ЗАЩИТА (GUARDRAILS)',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: c.muted,
                letterSpacing: 0.7,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () async {
                final file = await RoxumHooksConfig.saveForWorkspace(
                  workspace,
                  cfg,
                );
                ref.read(editorProvider.notifier).openFile(file.path);
              },
              icon: Icon(LucideIcons.file_cog, size: 12, color: c.accent),
              label: Text(
                'hooks.json',
                style: TextStyle(fontSize: 10.5, color: c.accent),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: c.border.withValues(alpha: 0.65)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              toggleRow(
                title: 'Защита от опасных команд',
                subtitle: 'Блокирует rm -rf /, git push --force, reset --hard',
                value: cfg.enableSafetyGuardrails,
                onChanged: (v) =>
                    updateCfg(cfg.copyWith(enableSafetyGuardrails: v)),
              ),
              Divider(height: 8, color: c.border.withValues(alpha: 0.35)),
              toggleRow(
                title: 'Защита секретных файлов',
                subtitle: 'Блокирует правку .env, *.jks, *.keystore, SSH-ключей',
                value: cfg.protectSecretFiles,
                onChanged: (v) => updateCfg(cfg.copyWith(protectSecretFiles: v)),
              ),
              Divider(height: 8, color: c.border.withValues(alpha: 0.35)),
              toggleRow(
                title: 'Автоформат dart format',
                subtitle: activePostCount > 0
                    ? 'Активно пост-хуков: $activePostCount (.quantum/hooks.json)'
                    : 'Запускает dart format после правки .dart файлов',
                value: cfg.autoFormatDart,
                onChanged: (v) => updateCfg(cfg.copyWith(autoFormatDart: v)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ExtensionData {
  final IconData icon;
  final String name;
  final String description;
  final Color color;
  final String? badge;

  const _ExtensionData({
    required this.icon,
    required this.name,
    required this.description,
    required this.color,
    this.badge,
  });
}

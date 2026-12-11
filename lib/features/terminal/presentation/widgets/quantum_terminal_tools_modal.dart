import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/theme/bundled_fonts.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/features/terminal/presentation/notifiers/terminal_tabs_notifier.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';

enum TerminalToolTab {
  aiAssistant,
  filePicker,
  commandHistory,
  processManager,
}

class QuantumTerminalToolsModal extends ConsumerStatefulWidget {
  final TerminalSession session;
  final TerminalToolTab initialTab;

  const QuantumTerminalToolsModal({
    super.key,
    required this.session,
    this.initialTab = TerminalToolTab.aiAssistant,
  });

  static Future<void> show(
    BuildContext context,
    TerminalSession session, {
    TerminalToolTab initialTab = TerminalToolTab.aiAssistant,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => QuantumTerminalToolsModal(
        session: session,
        initialTab: initialTab,
      ),
    );
  }

  @override
  ConsumerState<QuantumTerminalToolsModal> createState() =>
      _QuantumTerminalToolsModalState();
}

class _QuantumTerminalToolsModalState
    extends ConsumerState<QuantumTerminalToolsModal>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _aiPromptController = TextEditingController();
  final TextEditingController _fileSearchController = TextEditingController();
  final TextEditingController _historySearchController =
      TextEditingController();

  List<String> _workspaceFiles = [];
  bool _isLoadingFiles = false;
  List<String> _commandHistory = [];
  bool _isAiGenerating = false;

  String _detectedErrorContext = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.index,
    );
    _extractRecentError();
    _loadWorkspaceFiles();
    _loadCommandHistory();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _aiPromptController.dispose();
    _fileSearchController.dispose();
    _historySearchController.dispose();
    super.dispose();
  }

  void _extractRecentError() {
    final buffer = widget.session.xtermTerminal.buffer;
    final lines = <String>[];
    final count = buffer.lines.length;
    final start = (count - 80).clamp(0, count);
    for (int i = start; i < count; i++) {
      final line = buffer.lines[i].toString().trimRight();
      if (line.isNotEmpty) lines.add(line);
    }

    final fullText = lines.join('\n');
    final hasErrorMarkers = fullText.contains('Error') ||
        fullText.contains('FAILURE') ||
        fullText.contains('Exception') ||
        fullText.contains('fatal') ||
        fullText.contains('panic') ||
        fullText.contains('FAILED');

    if (hasErrorMarkers && lines.length > 5) {
      _detectedErrorContext =
          lines.sublist((lines.length - 40).clamp(0, lines.length)).join('\n');
    }
  }

  Future<void> _loadWorkspaceFiles() async {
    setState(() => _isLoadingFiles = true);
    final wsPath =
        ref.read(workspaceProvider).currentPath ?? widget.session.workingDir;
    if (wsPath.isEmpty || !Directory(wsPath).existsSync()) {
      setState(() => _isLoadingFiles = false);
      return;
    }

    final results = <String>[];
    try {
      final dir = Directory(wsPath);
      await for (final entity in dir.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is File) {
          final rel = p.relative(entity.path, from: wsPath);
          if (!rel.startsWith('.') &&
              !rel.startsWith('build/') &&
              !rel.startsWith('.dart_tool/') &&
              !rel.contains('/.')) {
            results.add(rel);
            if (results.length >= 500) break;
          }
        }
      }
    } catch (_) {}

    results.sort();
    if (mounted) {
      setState(() {
        _workspaceFiles = results;
        _isLoadingFiles = false;
      });
    }
  }

  Future<void> _loadCommandHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final history = prefs.getStringList('quantum_terminal_history_v1') ?? [];
    if (history.isEmpty) {
      _commandHistory = [
        'flutter build apk --release --split-per-abi',
        'lazygit',
        'micro',
        'htop',
        'git status',
        'git diff',
        'flutter pub get',
        'flutter clean',
        './build.sh release android-split',
        'df -h && free -m',
      ];
    } else {
      _commandHistory = history;
    }
    if (mounted) setState(() {});
  }

  void _sendToTerminal(String text, {bool execute = false}) {
    final payload = execute ? '$text\n' : text;
    widget.session.pty.write(Uint8List.fromList(utf8.encode(payload)));
    _saveCommandToHistory(text.trim());
    Navigator.of(context).pop();
  }

  Future<void> _saveCommandToHistory(String cmd) async {
    if (cmd.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('quantum_terminal_history_v1') ?? [];
    list.remove(cmd);
    list.insert(0, cmd);
    if (list.length > 50) list.removeLast();
    await prefs.setStringList('quantum_terminal_history_v1', list);
  }

  void _explainErrorWithAi(String errorLog) {
    Navigator.of(context).pop();
    final prompt =
        'Пожалуйста, проанализируй эту ошибку терминала и исправь её в проекте:\n\n```text\n$errorLog\n```';
    ref.read(rightAiPanelOpenProvider.notifier).state = true;
    ref.read(roxumChatProvider.notifier).sendPrompt(prompt);
  }

  void _generateAiCommand(String request) {
    if (request.trim().isEmpty) return;
    setState(() => _isAiGenerating = true);

    String generatedCmd = '';
    final lower = request.toLowerCase();
    if (lower.contains('split') ||
        lower.contains('несколько версий') ||
        lower.contains('v7') ||
        lower.contains('v8')) {
      generatedCmd = 'flutter build apk --release --split-per-abi';
    } else if (lower.contains('gradle') && lower.contains('kill')) {
      generatedCmd = 'pkill -9 -f gradle';
    } else if (lower.contains('node') && lower.contains('kill')) {
      generatedCmd = 'killall -9 node';
    } else if (lower.contains('память') || lower.contains('ram')) {
      generatedCmd = 'free -m && ps aux --sort=-%mem | head -n 10';
    } else if (lower.contains('git') &&
        (lower.contains('визуальн') || lower.contains('интерфейс'))) {
      generatedCmd = 'lazygit';
    } else if (lower.contains('редактор') || lower.contains('micro')) {
      generatedCmd = 'micro';
    } else if (lower.contains('найти') && lower.contains('файл')) {
      generatedCmd = 'find . -name "*.dart"';
    }

    if (generatedCmd.isNotEmpty) {
      setState(() => _isAiGenerating = false);
      _sendToTerminal(generatedCmd, execute: false);
      return;
    }

    // Route directly to Roxum AI right dock / drawer (not dead PanelTab.aiAgent)
    Navigator.of(context).pop();
    final prompt =
        'Сгенерируй только Bash команду для Linux/PRoot терминала: $request';
    ref.read(rightAiPanelOpenProvider.notifier).state = true;
    ref.read(roxumChatProvider.notifier).sendPrompt(prompt);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.75,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 8, bottom: 6),
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(LucideIcons.terminal, color: cs.primary, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Terminal Hub',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: cs.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    LucideIcons.x,
                    color: cs.onSurfaceVariant,
                    size: 18,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: cs.primary,
            unselectedLabelColor: cs.onSurfaceVariant,
            indicatorColor: cs.primary,
            indicatorSize: TabBarIndicatorSize.label,
            dividerColor: cs.outlineVariant.withValues(alpha: 0.4),
            labelStyle: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
            labelPadding: const EdgeInsets.symmetric(horizontal: 10),
            tabs: [
              Tab(
                height: 36,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.bot, size: 14),
                    const SizedBox(width: 6),
                    Text(l10n.hubTabAiAssistant),
                  ],
                ),
              ),
              Tab(
                height: 36,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.folder, size: 14),
                    const SizedBox(width: 6),
                    Text(l10n.hubTabInsertPath),
                  ],
                ),
              ),
              Tab(
                height: 36,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.history, size: 14),
                    const SizedBox(width: 6),
                    Text(l10n.hubTabHistory),
                  ],
                ),
              ),
              Tab(
                height: 36,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.cpu, size: 14),
                    const SizedBox(width: 6),
                    Text(l10n.hubTabProcesses),
                  ],
                ),
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildAiTab(l10n),
                _buildFilePickerTab(l10n),
                _buildCommandHistoryTab(l10n),
                _buildProcessManagerTab(l10n),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 1. AI Tab ─────────────────────────────────────────────────────────────
  Widget _buildAiTab(AppLocalizations l10n) {
    final cs = Theme.of(context).colorScheme;
    final mono = resolveBundledMonoFont('JetBrains Mono');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_detectedErrorContext.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: cs.error.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(LucideIcons.triangle_alert, color: cs.error, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.terminalErrorDetected,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            color: cs.error,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: cs.error,
                          foregroundColor: cs.onError,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(LucideIcons.bot, size: 14),
                        label: Text(
                          l10n.analyzeWithAi,
                          style: const TextStyle(fontSize: 11),
                        ),
                        onPressed: () =>
                            _explainErrorWithAi(_detectedErrorContext),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 90),
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: SingleChildScrollView(
                      child: Text(
                        _detectedErrorContext,
                        style: TextStyle(
                          fontFamily: mono,
                          color: cs.onSurfaceVariant,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            l10n.naturalLangCmdGen,
            style: GoogleFonts.inter(
              color: cs.onSurface,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _aiPromptController,
            style: GoogleFonts.inter(color: cs.onSurface, fontSize: 13),
            decoration: InputDecoration(
              hintText: l10n.cmdGenHint,
              hintStyle: GoogleFonts.inter(
                color: cs.onSurfaceVariant,
                fontSize: 11.5,
              ),
              filled: true,
              fillColor: cs.surfaceContainerHigh,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: cs.outlineVariant),
              ),
              suffixIcon: IconButton(
                icon: _isAiGenerating
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(LucideIcons.sparkles, color: cs.primary, size: 16),
                onPressed: () => _generateAiCommand(_aiPromptController.text),
              ),
            ),
            onSubmitted: _generateAiCommand,
          ),
          const SizedBox(height: 12),
          Text(
            l10n.quickSmartScenarios,
            style: GoogleFonts.inter(color: cs.onSurfaceVariant, fontSize: 11),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildQuickActionChip(
                l10n.buildApkArm64Chip,
                LucideIcons.zap,
                () => _sendToTerminal(
                  'flutter build apk --release --target-platform android-arm64',
                  execute: true,
                ),
              ),
              _buildQuickActionChip(
                l10n.buildApkArmv7Chip,
                LucideIcons.smartphone,
                () => _sendToTerminal(
                  'flutter build apk --release --target-platform android-arm',
                  execute: true,
                ),
              ),
              _buildQuickActionChip(
                l10n.buildApkX8664Chip,
                LucideIcons.monitor,
                () => _sendToTerminal(
                  'flutter build apk --release --target-platform android-x64',
                  execute: true,
                ),
              ),
              _buildQuickActionChip(
                l10n.buildAabChip,
                LucideIcons.rocket,
                () => _sendToTerminal(
                  'flutter build appbundle --release',
                  execute: true,
                ),
              ),
              _buildQuickActionChip(
                l10n.buildSplitApksChip,
                LucideIcons.boxes,
                () => _sendToTerminal(
                  'flutter build apk --release --split-per-abi',
                  execute: true,
                ),
              ),
              _buildQuickActionChip(
                l10n.visualGitLazygit,
                LucideIcons.git_branch,
                () => _sendToTerminal('lazygit', execute: true),
              ),
              _buildQuickActionChip(
                l10n.touchEditorMicro,
                LucideIcons.file_text,
                () => _sendToTerminal('micro', execute: true),
              ),
              _buildQuickActionChip(
                l10n.systemDoctorChip,
                LucideIcons.stethoscope,
                () => _sendToTerminal('/tmp/quantum_doctor.sh', execute: true),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionChip(
    String label,
    IconData icon,
    VoidCallback onTap,
  ) {
    final cs = Theme.of(context).colorScheme;
    return ActionChip(
      avatar: Icon(icon, size: 13, color: cs.primary),
      label: Text(
        label,
        style: GoogleFonts.inter(color: cs.onSurface, fontSize: 11),
      ),
      backgroundColor: cs.surfaceContainerHigh,
      side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onPressed: onTap,
    );
  }

  // ── 2. File Picker Tab ────────────────────────────────────────────────────
  Widget _buildFilePickerTab(AppLocalizations l10n) {
    final cs = Theme.of(context).colorScheme;
    final mono = resolveBundledMonoFont('JetBrains Mono');
    final query = _fileSearchController.text.toLowerCase();
    final filtered = query.isEmpty
        ? _workspaceFiles
        : _workspaceFiles.where((f) => f.toLowerCase().contains(query)).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _fileSearchController,
            style: GoogleFonts.inter(color: cs.onSurface, fontSize: 13),
            decoration: InputDecoration(
              hintText: l10n.searchProjectFilesHint,
              hintStyle: GoogleFonts.inter(
                color: cs.onSurfaceVariant,
                fontSize: 12,
              ),
              prefixIcon: Icon(
                LucideIcons.search,
                size: 16,
                color: cs.onSurfaceVariant,
              ),
              filled: true,
              fillColor: cs.surfaceContainerHigh,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        if (_isLoadingFiles)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (filtered.isEmpty)
          Expanded(
            child: Center(
              child: Text(
                l10n.noFilesFound,
                style: GoogleFonts.inter(color: cs.onSurfaceVariant),
              ),
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final file = filtered[index];
                return ListTile(
                  dense: true,
                  leading: Icon(LucideIcons.file, size: 15, color: cs.primary),
                  title: Text(
                    file,
                    style: TextStyle(
                      fontFamily: mono,
                      color: cs.onSurface,
                      fontSize: 11,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          LucideIcons.copy,
                          size: 14,
                          color: cs.onSurfaceVariant,
                        ),
                        tooltip: l10n.insertIntoTerminal,
                        onPressed: () => _sendToTerminal(file, execute: false),
                      ),
                      IconButton(
                        icon: Icon(
                          LucideIcons.pencil,
                          size: 14,
                          color: cs.tertiary,
                        ),
                        tooltip: l10n.editInMicro,
                        onPressed: () =>
                            _sendToTerminal('micro "$file"', execute: true),
                      ),
                    ],
                  ),
                  onTap: () => _sendToTerminal(file, execute: false),
                );
              },
            ),
          ),
      ],
    );
  }

  // ── 3. Command History Tab ────────────────────────────────────────────────
  Widget _buildCommandHistoryTab(AppLocalizations l10n) {
    final cs = Theme.of(context).colorScheme;
    final mono = resolveBundledMonoFont('JetBrains Mono');
    final query = _historySearchController.text.toLowerCase();
    final filtered = query.isEmpty
        ? _commandHistory
        : _commandHistory
              .where((c) => c.toLowerCase().contains(query))
              .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _historySearchController,
            style: GoogleFonts.inter(color: cs.onSurface, fontSize: 13),
            decoration: InputDecoration(
              hintText: l10n.searchCmdHistoryHint,
              hintStyle: GoogleFonts.inter(
                color: cs.onSurfaceVariant,
                fontSize: 12,
              ),
              prefixIcon: Icon(
                LucideIcons.history,
                size: 16,
                color: cs.onSurfaceVariant,
              ),
              filled: true,
              fillColor: cs.surfaceContainerHigh,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final cmd = filtered[index];
              return ListTile(
                dense: true,
                leading: Icon(
                  LucideIcons.terminal,
                  size: 14,
                  color: cs.onSurfaceVariant,
                ),
                title: Text(
                  cmd,
                  style: TextStyle(
                    fontFamily: mono,
                    color: cs.primary,
                    fontSize: 11,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(
                        LucideIcons.corner_down_left,
                        size: 14,
                        color: cs.onSurfaceVariant,
                      ),
                      tooltip: l10n.insertAction,
                      onPressed: () => _sendToTerminal(cmd, execute: false),
                    ),
                    IconButton(
                      icon: const Icon(
                        LucideIcons.play,
                        size: 14,
                        color: Color(0xFF10B981),
                      ),
                      tooltip: l10n.executeCmd,
                      onPressed: () => _sendToTerminal(cmd, execute: true),
                    ),
                  ],
                ),
                onTap: () => _sendToTerminal(cmd, execute: true),
              );
            },
          ),
        ),
      ],
    );
  }

  // ── 4. Process Manager Tab ────────────────────────────────────────────────
  Widget _buildProcessManagerTab(AppLocalizations l10n) {
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.emergencyKillBgTasks,
            style: GoogleFonts.inter(
              color: cs.onSurface,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),
          _buildProcessActionButton(
            title: l10n.killGradleDaemons,
            subtitle: l10n.killGradleDaemonsDesc,
            icon: LucideIcons.trash_2,
            color: cs.error,
            onTap: () => _sendToTerminal(
              'pkill -9 -f gradle 2>/dev/null; echo "✓ Gradle daemons killed"',
              execute: true,
            ),
          ),
          const SizedBox(height: 8),
          _buildProcessActionButton(
            title: l10n.killNodeProcesses,
            subtitle: l10n.killNodeProcessesDesc,
            icon: LucideIcons.power,
            color: const Color(0xFFF59E0B),
            onTap: () => _sendToTerminal(
              'killall -9 node 2>/dev/null; echo "✓ Node processes killed"',
              execute: true,
            ),
          ),
          const SizedBox(height: 8),
          _buildProcessActionButton(
            title: l10n.cleanRamAndDiskCache,
            subtitle: l10n.cleanRamAndDiskCacheDesc,
            icon: LucideIcons.sparkles,
            color: const Color(0xFF10B981),
            onTap: () => _sendToTerminal(
              'sync; apt-get clean 2>/dev/null; free -m',
              execute: true,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.interactiveTuiTools,
            style: GoogleFonts.inter(
              color: cs.onSurface,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildTileButton(
                  title: 'Lazygit',
                  subtitle: 'Git TUI',
                  icon: LucideIcons.git_branch,
                  color: cs.secondary,
                  onTap: () => _sendToTerminal('lazygit', execute: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildTileButton(
                  title: 'Micro',
                  subtitle: l10n.touchEditor,
                  icon: LucideIcons.pencil,
                  color: cs.primary,
                  onTap: () => _sendToTerminal('micro', execute: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildTileButton(
                  title: 'Htop',
                  subtitle: l10n.cpuMonitor,
                  icon: LucideIcons.activity,
                  color: const Color(0xFF06B6D4),
                  onTap: () => _sendToTerminal('htop', execute: true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProcessActionButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      color: cs.onSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      color: cs.onSurfaceVariant,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            Icon(LucideIcons.chevron_right, color: color, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildTileButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              title,
              style: GoogleFonts.inter(
                color: cs.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
            Text(
              subtitle,
              style: GoogleFonts.inter(
                color: cs.onSurfaceVariant,
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

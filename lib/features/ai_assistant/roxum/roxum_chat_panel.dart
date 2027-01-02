// Ported & adapted from roxum-ide (MIT License) - https://github.com/heckmon/roxum-ide

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:quantum_ide/core/models/agent_activity_item.dart';
import 'package:quantum_ide/features/editor/utils/forge_controller_ext.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/services/cli_installer_service.dart';
import 'package:quantum_ide/core/services/package_service.dart';
import 'package:quantum_ide/core/services/quantum_plugin_service.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/core/services/voice_input_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/shared/widgets/confirm_action_sheet.dart';
import 'package:quantum_ide/core/theme/conduit_palette.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_brand_icon.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_connection.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_connections_sheet.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/cli_agent_controls.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/gemini_status_sheet.dart';
import 'package:quantum_ide/features/providers/data/gemini_quota_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_agentic_tools.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_skill_loader.dart';
import 'package:quantum_ide/features/mcp/application/mcp_controller.dart';
import 'package:quantum_ide/features/mcp/presentation/mcp_center_screen.dart';
import 'package:quantum_ide/features/agent/data/inline_tool_calls.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_genui_surface.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_memory_sheet.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_modern_cards.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/features/terminal/conduit/conduit_appearance_sheet.dart';
import 'package:quantum_ide/features/terminal/presentation/notifiers/dedicated_terminal_notifier.dart';
import 'package:quantum_ide/features/terminal/presentation/notifiers/terminal_tabs_notifier.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/incremental_markdown.dart';

class RoxumChatPanel extends ConsumerStatefulWidget {
  final VoidCallback? onClose;
  final VoidCallback? onToggleExpand;
  final bool isExpanded;

  const RoxumChatPanel({
    super.key,
    this.onClose,
    this.onToggleExpand,
    this.isExpanded = false,
  });

  @override
  ConsumerState<RoxumChatPanel> createState() => _RoxumChatPanelState();
}

class _RoxumChatPanelState extends ConsumerState<RoxumChatPanel> {
  final TextEditingController _promptController = TextEditingController();
  final FocusNode _promptFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  StreamSubscription<void>? _openDiffSub;
  // Saved in initState: `ref` is unusable inside dispose() under Riverpod 3
  // (throws "using ref when unmounted"), which blanked the whole screen
  // with an error widget whenever this panel unmounted (close/expand/copy).
  RoxumChatNotifier? _roxumNotifier;
  bool _pendingExpanded = false;
  bool _showAllPendingEdits = false;
  int? _editingTurnIndex;
  final List<RoxumAttachment> _attachments = [];
  bool _isInputFocused = false;
  bool _hasPromptText = false;
  String _slashQuery = '';
  String _mentionQuery = '';
  int _mentionStartIndex = -1;
  bool _isListeningVoice = false;
  bool _showScrollToBottom = false;
  String? _dismissedActiveFilePath;
  final Set<String> _expandedFooterTurnIds = {};
  final GlobalKey _composerKey = GlobalKey();

  static const List<({String cmd, String desc, bool needsArg})>
  _slashCommands = [
    (
      cmd: '/help',
      desc: 'Все команды активного агента / чата',
      needsArg: false,
    ),
    (
      cmd: '/status',
      desc: 'Версия CLI, модель, провайдер, вход и сессия',
      needsArg: false,
    ),
    (
      cmd: '/models',
      desc: 'Загрузить реальный список моделей из CLI',
      needsArg: false,
    ),
    (
      cmd: '/model',
      desc: 'Выбрать модель (/model <id> или default)',
      needsArg: true,
    ),
    (
      cmd: '/providers',
      desc: 'Провайдеры IDE, статус входа CLI и привязка',
      needsArg: false,
    ),
    (cmd: '/auth', desc: 'Проверить вход / аккаунт CLI', needsArg: false),
    (
      cmd: '/usage',
      desc: 'Показать квоту agy или лимиты OpenRouter',
      needsArg: false,
    ),
    (
      cmd: '/skills',
      desc: 'Показать скиллы и агенты IDE / CLI',
      needsArg: false,
    ),
    (
      cmd: '/mcp',
      desc: 'MCP-серверы IDE/CLI (/mcp import — синхронизировать)',
      needsArg: false,
    ),
    (cmd: '/plugins', desc: 'Плагины и расширения CLI', needsArg: false),
    (
      cmd: '/mode',
      desc: 'Режим разрешений CLI (bypass/auto/plan…)',
      needsArg: true,
    ),
    (cmd: '/new', desc: 'Сбросить сессию CLI и начать заново', needsArg: false),
    (cmd: '/plan', desc: 'Составить и выполнить план задачи', needsArg: true),
    (
      cmd: '/learn',
      desc: 'Запомнить правило навсегда или создать SKILL.md',
      needsArg: true,
    ),
    (cmd: '/compact', desc: 'Сжать историю диалога', needsArg: false),
    (cmd: '/undo', desc: 'Откатить правки последнего хода', needsArg: false),
  ];

  static const List<({String tag, String label, String desc, IconData icon})>
  _mentionItems = [
    (
      tag: '@terminal',
      label: '@terminal',
      desc: 'Последние 60 строк активного терминала / Run',
      icon: LucideIcons.terminal,
    ),
    (
      tag: '@errors',
      label: '@errors',
      desc: 'Все текущие ошибки анализатора / LSP',
      icon: LucideIcons.circle_alert,
    ),
    (
      tag: '@diff',
      label: '@diff',
      desc: 'Незакоммиченные правки git diff',
      icon: LucideIcons.git_branch,
    ),
    (
      tag: '@file',
      label: '@file',
      desc: 'Прикрепить файл из проекта / вкладок',
      icon: LucideIcons.file_code,
    ),
    (
      tag: '@skill',
      label: '@skill',
      desc: 'Подключить установленный скилл (SKILL.md)',
      icon: LucideIcons.sparkles,
    ),
  ];

  @override
  void initState() {
    super.initState();
    // Confirmation bridge for optional destructive-tool confirmation
    // (Settings -> Agent tools). Consulted only when that setting is on.
    _roxumNotifier = ref.read(roxumChatProvider.notifier);
    _roxumNotifier!.confirmHandler = (tool, call) => ConfirmActionSheet.show(
      context,
      title: 'Выполнить ${tool.name}?',
      description: tool.description,
      arguments: _decodeConfirmArgs(call.argumentsJson),
      showAllowAlways: true,
    );
    _promptFocusNode.addListener(_handleFocusChange);
    _promptFocusNode.onKeyEvent = _handlePromptKeyEvent;
    _promptController.addListener(_handlePromptTextChange);
    _scrollController.addListener(_handleScrollChange);
    _openDiffSub = ref.read(runtimeServiceProvider).onOpenAgentDiff.listen((_) {
      if (!mounted) return;
      setState(() => _pendingExpanded = true);
      _scrollToBottom();
    });
  }

  Map<String, dynamic> _decodeConfirmArgs(String json) {
    try {
      final decoded = jsonDecode(json);
      return decoded is Map<String, dynamic> ? decoded : const {};
    } catch (_) {
      return const {};
    }
  }

  @override
  void dispose() {
    _roxumNotifier?.confirmHandler = null;
    _openDiffSub?.cancel();
    _promptFocusNode.removeListener(_handleFocusChange);
    _promptFocusNode.dispose();
    _promptController.removeListener(_handlePromptTextChange);
    _promptController.dispose();
    _scrollController.removeListener(_handleScrollChange);
    _scrollController.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (_isInputFocused != _promptFocusNode.hasFocus) {
      setState(() => _isInputFocused = _promptFocusNode.hasFocus);
    }
  }

  void _handlePromptTextChange() {
    final raw = _promptController.text;
    final trimmedLeft = raw.trimLeft();
    final hasText = trimmedLeft.trim().isNotEmpty;
    final nextSlash =
        trimmedLeft.startsWith('/') &&
            !trimmedLeft.contains('\n') &&
            !trimmedLeft.contains(' ')
        ? trimmedLeft.toLowerCase()
        : '';

    String nextMention = '';
    int nextMentionStart = -1;
    if (nextSlash.isEmpty) {
      final sel = _promptController.selection;
      final cursor =
          (sel.isValid && sel.baseOffset >= 0 && sel.baseOffset <= raw.length)
          ? sel.baseOffset
          : raw.length;
      final beforeCursor = raw.substring(0, cursor);
      final match = RegExp(r'(?:^|\s)(@[^\s@]*)$').firstMatch(beforeCursor);
      if (match != null) {
        final token = match.group(1) ?? '';
        nextMention = token.toLowerCase();
        nextMentionStart = cursor - token.length;
      }
    }

    if (_hasPromptText != hasText ||
        _slashQuery != nextSlash ||
        _mentionQuery != nextMention ||
        _mentionStartIndex != nextMentionStart) {
      setState(() {
        _hasPromptText = hasText;
        _slashQuery = nextSlash;
        _mentionQuery = nextMention;
        _mentionStartIndex = nextMentionStart;
      });
    }
  }

  void _stripActiveMentionToken({String replaceWith = ''}) {
    final raw = _promptController.text;
    if (_mentionStartIndex < 0 || _mentionStartIndex > raw.length) {
      if (replaceWith.isNotEmpty) {
        final prefix = raw.isEmpty || raw.endsWith(' ') ? raw : '$raw ';
        final next = '$prefix$replaceWith';
        _promptController.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
      }
      return;
    }
    final sel = _promptController.selection;
    final cursor =
        (sel.isValid &&
            sel.baseOffset >= _mentionStartIndex &&
            sel.baseOffset <= raw.length)
        ? sel.baseOffset
        : raw.length;
    final before = raw.substring(0, _mentionStartIndex);
    final after = raw.substring(cursor);
    final next = '$before$replaceWith$after';
    final nextOffset = before.length + replaceWith.length;
    _promptController.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: nextOffset),
    );
    setState(() {
      _mentionQuery = '';
      _mentionStartIndex = -1;
    });
  }

  void _showCompactToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  void _upsertMentionAttachment(RoxumAttachment att) {
    setState(() {
      _attachments.removeWhere((a) => a.name == att.name);
      _attachments.add(att);
    });
  }

  Future<void> _handleMentionSelected(String tag) async {
    _stripActiveMentionToken();
    switch (tag) {
      case '@terminal':
        _attachTerminalMention();
      case '@errors':
        _attachErrorsMention();
      case '@diff':
        await _attachDiffMention();
      case '@file':
        await _pickFileMention();
      case '@skill':
        await _pickSkillMention();
    }
    _promptFocusNode.requestFocus();
  }

  void _attachTerminalMention() {
    String readTail(TerminalSession? session, {int maxLines = 60}) {
      if (session == null) return '';
      try {
        final buf = session.xtermTerminal.buffer;
        final lines = <String>[];
        for (
          var i = buf.lines.length - 1;
          i >= 0 && lines.length < maxLines;
          i--
        ) {
          final l = buf.lines[i].toString().trimRight();
          if (l.isEmpty && lines.isEmpty) continue;
          lines.add(l);
        }
        return lines.reversed.join('\n').trim();
      } catch (_) {
        return '';
      }
    }

    final tabs = ref.read(terminalTabsProvider);
    final activeIdx = ref.read(terminalTabsProvider.notifier).currentIndex;
    TerminalSession? activeTab;
    if (tabs.isNotEmpty) {
      activeTab = tabs[activeIdx.clamp(0, tabs.length - 1)];
    }
    var output = readTail(activeTab);
    var sourceLabel = activeTab?.title ?? 'Terminal';
    if (output.isEmpty) {
      final dedicated = ref.read(dedicatedTerminalProvider).sessions;
      for (final kind in const [
        DedicatedTerminalType.build,
        DedicatedTerminalType.run,
        DedicatedTerminalType.appLogs,
      ]) {
        final tail = readTail(dedicated[kind]);
        if (tail.isNotEmpty) {
          output = tail;
          sourceLabel = kind.name;
          break;
        }
      }
    }
    if (output.isEmpty) {
      _showCompactToast('Терминал пока пуст — нечего прикреплять.');
      return;
    }
    final lineCount = output.split('\n').length;
    final bytes = utf8.encode(output).length;
    _upsertMentionAttachment(
      RoxumAttachment(
        name: '@terminal ($sourceLabel · $lineCount стр.)',
        mimeType: 'text/plain',
        textContent:
            '=== Terminal Output ($sourceLabel, last $lineCount lines) ===\n$output',
        sizeBytes: bytes,
      ),
    );
    _showCompactToast('Прикреплён вывод терминала ($lineCount строк)');
  }

  void _attachErrorsMention() {
    final editorState = ref.read(editorProvider);
    final ws = ref.read(workspaceProvider).currentPath ?? '';
    final lines = <String>[];
    var count = 0;
    editorState.allDiagnostics.forEach((filePath, diags) {
      if (diags.isEmpty) return;
      final rel = ws.isNotEmpty && filePath.startsWith(ws)
          ? p.relative(filePath, from: ws)
          : filePath;
      for (final d in diags) {
        count++;
        lines.add(
          '[${d.severity.name.toUpperCase()}] $rel:${d.range.index + 1} — ${d.message}',
        );
      }
    });
    if (lines.isEmpty) {
      _showCompactToast('Ошибок и предупреждений анализатора не найдено.');
      return;
    }
    final text =
        '=== Current IDE/LSP Diagnostics ($count) ===\n${lines.take(80).join('\n')}';
    _upsertMentionAttachment(
      RoxumAttachment(
        name: '@errors ($count)',
        mimeType: 'text/plain',
        textContent: text,
        sizeBytes: utf8.encode(text).length,
      ),
    );
    _showCompactToast('Прикреплено диагностик: $count');
  }

  Future<void> _attachDiffMention() async {
    final ws = ref.read(workspaceProvider).currentPath ?? '';
    if (ws.isEmpty) {
      _showCompactToast('Откройте проект, чтобы прикрепить git diff.');
      return;
    }
    try {
      final runtime = ref.read(runtimeServiceProvider);
      final res = await runtime.runCommandDetailed(
        'git diff --stat && echo "---" && git diff',
        workingDirectory: ws,
        timeout: const Duration(seconds: 10),
      );
      var diff = res.combined.trim();
      if (diff.isEmpty || diff == '---') {
        _showCompactToast('Нет незакоммиченных изменений в git diff.');
        return;
      }
      if (diff.length > 14000) {
        diff = '${diff.substring(0, 14000)}\n... [truncated]';
      }
      _upsertMentionAttachment(
        RoxumAttachment(
          name: '@diff (git)',
          mimeType: 'text/plain',
          textContent: '=== Uncommitted git diff ===\n$diff',
          sizeBytes: utf8.encode(diff).length,
        ),
      );
      _showCompactToast('Прикреплён текущий git diff');
    } catch (e) {
      _showCompactToast('Не удалось получить git diff: $e');
    }
  }

  Future<void> _pickFileMention() async {
    final ws = ref.read(workspaceProvider).currentPath ?? '';
    final openFiles = ref.read(editorProvider).openFiles;
    final candidates = <String>[for (final f in openFiles) f.path];
    if (ws.isNotEmpty) {
      try {
        final dir = Directory(ws);
        if (dir.existsSync()) {
          final seen = candidates.toSet();
          for (final ent in dir.listSync(recursive: true, followLinks: false)) {
            if (candidates.length >= 60) break;
            if (ent is! File) continue;
            final rel = p.relative(ent.path, from: ws).replaceAll('\\', '/');
            if (rel.startsWith('.') ||
                rel.contains('/.') ||
                rel.startsWith('build/') ||
                rel.contains('/build/') ||
                rel.contains('node_modules/')) {
              continue;
            }
            if (seen.add(ent.path)) candidates.add(ent.path);
          }
        }
      } catch (_) {}
    }
    if (!mounted || candidates.isEmpty) {
      _showCompactToast('Нет доступных файлов для прикрепления.');
      return;
    }
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: 360,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  'Прикрепить файл (@file)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: candidates.length,
                  itemBuilder: (_, idx) {
                    final fp = candidates[idx];
                    final rel = ws.isNotEmpty && fp.startsWith(ws)
                        ? p.relative(fp, from: ws)
                        : fp;
                    return ListTile(
                      dense: true,
                      leading: const Icon(LucideIcons.file_code, size: 16),
                      title: Text(p.basename(fp)),
                      subtitle: Text(
                        rel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => Navigator.pop(ctx, fp),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null) return;
    try {
      var text = await File(picked).readAsString();
      if (text.length > 16000) {
        text = '${text.substring(0, 16000)}\n... [truncated]';
      }
      final rel = ws.isNotEmpty && picked.startsWith(ws)
          ? p.relative(picked, from: ws)
          : picked;
      _upsertMentionAttachment(
        RoxumAttachment(
          name: '@file:${p.basename(picked)}',
          mimeType: 'text/plain',
          textContent: '=== File: $rel ===\n$text',
          sizeBytes: utf8.encode(text).length,
        ),
      );
    } catch (e) {
      _showCompactToast('Не удалось прочитать файл: $e');
    }
  }

  Future<void> _pickSkillMention() async {
    final ws = ref.read(workspaceProvider).currentPath ?? '';
    final skills = RoxumSkillLoader.loadAllSkills(ws);
    if (!mounted || skills.isEmpty) {
      _showCompactToast('Нет установленных скиллов.');
      return;
    }
    final picked = await showModalBottomSheet<RoxumSkill>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: 360,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  'Подключить скилл (@skill)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: skills.length,
                  itemBuilder: (_, idx) {
                    final s = skills[idx];
                    return ListTile(
                      dense: true,
                      leading: const Icon(LucideIcons.sparkles, size: 16),
                      title: Text(s.id),
                      subtitle: Text(
                        s.description.isNotEmpty ? s.description : s.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => Navigator.pop(ctx, s),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null) return;
    final body = picked.instructions.trim();
    final clipped = body.length > 10000
        ? '${body.substring(0, 10000)}\n...'
        : body;
    _upsertMentionAttachment(
      RoxumAttachment(
        name: '@skill:${picked.id}',
        mimeType: 'text/markdown',
        textContent:
            '=== Active Requested Skill: ${picked.id} (${picked.name}) ===\n'
            'Follow these skill guidelines strictly (and call useSkill(name: "${picked.id}", file: ...) for bundled references if needed):\n\n$clipped',
        sizeBytes: utf8.encode(clipped).length,
      ),
    );
    _showCompactToast('Скилл @${picked.id} подключён к запросу');
  }

  Future<void> _startVoiceDictation({bool preferOffline = false}) async {
    if (_isListeningVoice || !VoiceInputService.isSupported) return;
    setState(() => _isListeningVoice = true);
    if (preferOffline) {
      _showCompactToast('Офлайн-диктовка (on-device)…');
    }
    try {
      final spoken = await VoiceInputService.listenOnce(
        preferOffline: preferOffline,
        prompt: preferOffline
            ? 'Офлайн-диктовка для Roxum…'
            : 'Продиктуйте задачу для Roxum…',
      );
      if (!mounted) return;
      if (spoken != null && spoken.isNotEmpty) {
        final cur = _promptController.text;
        final next = cur.trim().isEmpty
            ? spoken
            : (cur.endsWith(' ') ? '$cur$spoken' : '$cur $spoken');
        _promptController.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
        _promptFocusNode.requestFocus();
      }
    } catch (e) {
      _showCompactToast('Голосовой ввод недоступен: $e');
    } finally {
      if (mounted) setState(() => _isListeningVoice = false);
    }
  }

  Future<void> _showLearnRuleDialog({String? prefill}) async {
    final ctrl = TextEditingController(text: prefill ?? '');
    var isGlobal = true;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Row(
            children: [
              Icon(LucideIcons.brain, size: 18),
              SizedBox(width: 8),
              Text(
                'Запомнить правило (/learn)',
                style: TextStyle(fontSize: 16),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                maxLines: 3,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Например: Всегда собирай APK под arm64 и используй Riverpod Notifier',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Глобально'),
                    selected: isGlobal,
                    onSelected: (_) => setDlgState(() => isGlobal = true),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Только проект'),
                    selected: !isGlobal,
                    onSelected: (_) => setDlgState(() => isGlobal = false),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () async {
                final rule = ctrl.text.trim();
                if (rule.isEmpty) return;
                await ref
                    .read(roxumChatProvider.notifier)
                    .teachRule(rule, global: isGlobal);
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('Запомнить'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (saved == true) {
      _showCompactToast(
        isGlobal
            ? 'Правило сохранено глобально для всех проектов'
            : 'Правило сохранено в .quantum/agent_memory.md',
      );
    }
  }

  void _handleScrollChange() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final distFromBottom = pos.maxScrollExtent - pos.pixels;
    final shouldShow = pos.maxScrollExtent > 120 && distFromBottom > 120;
    if (_showScrollToBottom != shouldShow) {
      setState(() => _showScrollToBottom = shouldShow);
    }
  }

  KeyEventResult _handlePromptKeyEvent(FocusNode node, KeyEvent event) {
    final isDesktop =
        Platform.isLinux || Platform.isWindows || Platform.isMacOS;
    if (!isDesktop) return KeyEventResult.ignored;
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter)) {
      final isShift = HardwareKeyboard.instance.isShiftPressed;
      if (!isShift) {
        final isGenerating = ref.read(roxumChatProvider).isGenerating;
        if (!isGenerating) {
          _sendPrompt();
        }
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  static String _redactExportSecrets(String text) =>
      RoxumAgenticTools.redactSecrets(text);

  Future<void> _copyFullChatToClipboard(
    RoxumChatSession session, {
    String? modelId,
  }) async {
    final buf = StringBuffer();
    buf.writeln('# QuantumIDE Roxum Chat Export');
    buf.writeln('- Session: ${session.title}');
    if (modelId != null && modelId.isNotEmpty) {
      buf.writeln('- Model: $modelId');
    }
    buf.writeln('- Turns: ${session.turns.length}');
    buf.writeln();

    for (var i = 0; i < session.turns.length; i++) {
      final t = session.turns[i];
      buf.writeln('---');
      buf.writeln('## Turn ${i + 1} (${t.timestamp.toIso8601String()})');
      buf.writeln('### User');
      buf.writeln(_redactExportSecrets(t.userRequest));
      if (t.attachmentNames.isNotEmpty) {
        buf.writeln('\nAttachments: ${t.attachmentNames.join(', ')}');
      }
      if (t.reasoningText.trim().isNotEmpty) {
        buf.writeln();
        buf.writeln('### Thinking (${t.thinkingDurationMs} ms)');
        final noise = RegExp(
          r'^(Executing \d+ tool calls?…|Thinking \(step \d+\)…)$',
        );
        final reasoning = t.reasoningText
            .split('\n')
            .where((l) => !noise.hasMatch(l.trim()))
            .join('\n')
            .replaceAll(RegExp(r'\n{3,}'), '\n\n')
            .trim();
        if (reasoning.isNotEmpty) buf.writeln(_redactExportSecrets(reasoning));
      }
      if (t.toolCalls.isNotEmpty) {
        buf.writeln();
        buf.writeln('### Tool Calls (${t.toolCalls.length})');
        var stepNo = 0;
        for (final tc in t.toolCalls) {
          stepNo++;
          final status = tc.isRunning
              ? 'RUNNING'
              : (tc.success ? 'OK' : 'ERROR');
          buf.writeln('$stepNo. `${tc.name}` [$status]');
          if (tc.arguments.isNotEmpty) {
            buf.writeln(
              '  Args: `${_redactExportSecrets(jsonEncode(tc.arguments))}`',
            );
          }
          if (tc.output.trim().isNotEmpty) {
            buf.writeln('  Output:');
            buf.writeln('  ```');
            final out = _redactExportSecrets(tc.output.trim());
            const maxOut = 3000;
            buf.writeln(
              out.length > maxOut
                  ? '${out.substring(0, 1000)}\n… [обрезано ${out.length - maxOut} симв.] …\n${out.substring(out.length - 2000)}'
                  : out,
            );
            buf.writeln('  ```');
          }
        }
      }
      if (t.fileEdits.isNotEmpty) {
        buf.writeln();
        buf.writeln('### File Edits');
        for (final fe in t.fileEdits) {
          buf.writeln(
            '- `${fe.filePath}` (+${fe.addedLines} / -${fe.removedLines})',
          );
        }
      }
      if (t.aiResponse.trim().isNotEmpty) {
        buf.writeln();
        buf.writeln('### Assistant');
        buf.writeln(t.aiResponse.trim());
      }
      if (t.usage.totalTokens > 0) {
        final ctx = t.usage.lastContextTokens > 0
            ? 'context=${t.usage.lastContextTokens}, '
            : '';
        final cache = t.usage.cachedTokens > 0
            ? ', cached=${t.usage.cachedTokens}'
            : '';
        final reas = t.usage.reasoningTokens > 0
            ? ', reasoning=${t.usage.reasoningTokens}'
            : '';
        final cost = t.usage.costUsd > 0
            ? ', cost=\$${t.usage.costUsd.toStringAsFixed(4)}'
            : '';
        buf.writeln();
        buf.writeln(
          '_Tokens: ${ctx}prompt=${t.usage.promptTokens}$cache, '
          'completion=${t.usage.completionTokens}$reas, '
          'total=${t.usage.totalTokens}${cost}_',
        );
      }
      buf.writeln();
    }

    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.chatExportedCopied),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _pickAttachment({required bool imagesOnly}) async {
    try {
      final files = await FilePicker.pickFiles(
        type: imagesOnly ? FileType.image : FileType.any,
      );
      if (files.isEmpty || !mounted) return;

      final added = <RoxumAttachment>[];
      for (final file in files) {
        final filePath = file.path;
        if (filePath == null) continue;
        final bytes = await File(filePath).readAsBytes();
        final ext = p.extension(file.name).toLowerCase();
        final isImg =
            imagesOnly ||
            const ['.png', '.jpg', '.jpeg', '.webp', '.gif'].contains(ext);
        if (isImg) {
          final mime = switch (ext) {
            '.png' => 'image/png',
            '.webp' => 'image/webp',
            '.gif' => 'image/gif',
            _ => 'image/jpeg',
          };
          added.add(
            RoxumAttachment(
              name: file.name,
              mimeType: mime,
              base64Data: base64Encode(bytes),
              sizeBytes: bytes.length,
            ),
          );
        } else {
          String? textContent;
          if (bytes.length <= 120 * 1024) {
            try {
              textContent = utf8.decode(bytes);
            } catch (_) {}
          }
          added.add(
            RoxumAttachment(
              name: file.name,
              mimeType: 'text/plain',
              textContent: textContent,
              sizeBytes: bytes.length,
            ),
          );
        }
      }
      if (!mounted) return;
      if (added.isNotEmpty) {
        setState(() => _attachments.addAll(added));
      }
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.attachFileFailed('$e'))));
    }
  }

  void _sendPrompt() {
    final text = _promptController.text.trim();
    if (text.isEmpty && _attachments.isEmpty) return;
    final attached = List<RoxumAttachment>.from(_attachments);
    if (_blockedImages(attached)) return;
    final truncateIdx = _editingTurnIndex;
    _editingTurnIndex = null;
    _promptController.clear();
    setState(() {
      _attachments.clear();
      _hasPromptText = false;
    });
    ref
        .read(roxumChatProvider.notifier)
        .sendPrompt(
          text,
          truncateFromIndex: truncateIdx,
          attachments: attached,
        );
    _scrollToBottom();
  }

  void _sendNow() {
    final text = _promptController.text.trim();
    if (text.isEmpty && _attachments.isEmpty) return;
    final attached = List<RoxumAttachment>.from(_attachments);
    if (_blockedImages(attached)) return;
    _editingTurnIndex = null;
    _promptController.clear();
    setState(() {
      _attachments.clear();
      _hasPromptText = false;
    });
    ref
        .read(roxumChatProvider.notifier)
        .sendImmediately(text, attachments: attached);
    _scrollToBottom();
  }

  void _enqueuePrompt() {
    final text = _promptController.text.trim();
    if (text.isEmpty && _attachments.isEmpty) return;
    final attached = List<RoxumAttachment>.from(_attachments);
    if (_blockedImages(attached)) return;
    _promptController.clear();
    setState(() {
      _attachments.clear();
      _hasPromptText = false;
    });
    ref
        .read(roxumChatProvider.notifier)
        .enqueuePrompt(text, attachments: attached);
  }

  void _submitGenUiReply(String reply) {
    final clean = reply.trim();
    if (clean.isEmpty) return;
    final chat = ref.read(roxumChatProvider);
    if (chat.isGenerating) {
      ref.read(roxumChatProvider.notifier).enqueuePrompt(clean);
    } else {
      ref.read(roxumChatProvider.notifier).sendPrompt(clean);
    }
    _scrollToBottom();
  }

  bool _blockedImages(List<RoxumAttachment> attached) {
    if (!attached.any((a) => a.isImage)) return false;
    final chat = ref.read(roxumChatProvider);
    // External CLI agents receive materialized image files on disk and do not
    // use Roxum's API provider image toggle.
    if (chat.chatMode == RoxumChatMode.agent &&
        chat.cliAgentId != AgentKind.native.stableId) {
      return false;
    }
    final settings = ref.read(settingsProvider);
    final connection = AiConnection.findForModelInSettings(
      chat.selectedModelId,
      settings,
    );
    if (connection == null || connection.images) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Провайдер «${connection.name}» без картинок. Включите «Картинки» в его карточке.',
        ),
      ),
    );
    return true;
  }

  Future<void> _showImagePreviewDialog({
    required String title,
    Uint8List? bytes,
    String? filePath,
  }) async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.88),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(14),
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                maxScale: 5.0,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: bytes != null
                      ? Image.memory(bytes, fit: BoxFit.contain)
                      : (filePath != null && File(filePath).existsSync()
                            ? Image.file(File(filePath), fit: BoxFit.contain)
                            : const Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'Файл изображения недоступен',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              )),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () => Navigator.pop(ctx),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.65),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(LucideIcons.x, size: 18),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _clearCurrentChat(RoxumChatState chatState) {
    final notifier = ref.read(roxumChatProvider.notifier);
    if (chatState.currentSession.turns.isNotEmpty) {
      notifier.deleteSession(chatState.currentSessionId);
      if (ref.read(roxumChatProvider).currentSession.turns.isNotEmpty) {
        notifier.createNewSession();
      }
    } else {
      notifier.createNewSession();
    }
    setState(() {
      _editingTurnIndex = null;
      _attachments.clear();
    });
    _promptController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(roxumChatProvider);
    final settings = ref.watch(settingsProvider);
    final activeFilePathForChat = ref.watch(
      editorProvider.select((s) => s.activeFilePath),
    );
    final models = ref
        .read(roxumChatProvider.notifier)
        .availableModels(settings);
    final session = chatState.currentSession;

    // Auto-scroll while the agent streams, unless the user scrolled up.
    ref.listen(roxumChatProvider, (prev, next) {
      if (next.isGenerating && !_showScrollToBottom) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
      }
    });

    final systemIsDark = Theme.of(context).brightness == Brightness.dark;
    final palette = settings.syncAppWithTerminalPalette
        ? resolveConduitPalette(settings.terminalTheme)
        : null;
    final bgColor =
        palette?.canvas ??
        (systemIsDark ? const Color(0xFF0D0F14) : const Color(0xFFF8FAFC));
    final isDark =
        ThemeData.estimateBrightnessForColor(bgColor) == Brightness.dark;
    final rawSurface =
        palette?.panel ??
        (isDark ? const Color(0xFF151924) : const Color(0xFFFFFFFF));
    final surfaceIsDark =
        ThemeData.estimateBrightnessForColor(rawSurface) == Brightness.dark;
    final surfaceColor = (surfaceIsDark == isDark)
        ? rawSurface
        : (isDark ? const Color(0xFF151924) : const Color(0xFFFFFFFF));
    final rawFg = palette?.foreground;
    final textColor =
        (rawFg != null &&
            (ThemeData.estimateBrightnessForColor(rawFg) == Brightness.dark) !=
                isDark)
        ? rawFg
        : (isDark ? const Color(0xFFE2E8F0) : const Color(0xFF0F172A));
    final mutedColor = textColor.withValues(alpha: 0.65);
    final accentColor =
        palette?.accent ??
        (isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7));

    final selectedModelId = models.any((m) => m.id == chatState.selectedModelId)
        ? chatState.selectedModelId
        : (models.isNotEmpty ? models.first.id : null);

    final activeFilePath = activeFilePathForChat;
    if (activeFilePath != _dismissedActiveFilePath &&
        _dismissedActiveFilePath != null &&
        activeFilePath != null) {
      // User switched to a different file; re-show chip cleanly on next frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _dismissedActiveFilePath != null) {
          setState(() => _dismissedActiveFilePath = null);
        }
      });
    }
    final showActiveFileChip =
        activeFilePath != null && activeFilePath != _dismissedActiveFilePath;

    final mcpConnections = ref.watch(mcpConnectionsProvider);
    final enabledMcpCount = mcpConnections.values
        .where((c) => c.status.name == 'connected')
        .length;
    final hasOpenRouterKey = AiConnection.findOpenRouterApiKey(settings)
        .isNotEmpty;

    final panelTheme = Theme.of(context).copyWith(
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: Theme.of(context).colorScheme.copyWith(
        brightness: isDark ? Brightness.dark : Brightness.light,
        surface: surfaceColor,
        surfaceContainerHighest: isDark
            ? Color.lerp(surfaceColor, Colors.white, 0.08)!
            : Color.lerp(surfaceColor, Colors.black, 0.06)!,
        onSurface: textColor,
        primary: accentColor,
      ),
      textTheme: Theme.of(context).textTheme
          .apply(bodyColor: textColor, displayColor: textColor),
    );

    return Theme(
      data: panelTheme,
      child: Material(
        color: bgColor,
        child: SafeArea(
          top: true,
          bottom: true,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final panelWidth = constraints.maxWidth;
              final isNarrow = panelWidth < 400;

              Widget wrapExpanded(Widget child) => child;

              return Column(
                children: [
                  // ── Compact Modern Header (1 row, 42px) ──
                  _buildCompactHeader(
                    context: context,
                    chatState: chatState,
                    session: session,
                    models: models,
                    enabledMcpCount: enabledMcpCount,
                    isNarrow: isNarrow,
                    textColor: textColor,
                    mutedColor: mutedColor,
                    accentColor: accentColor,
                  ),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: textColor.withValues(alpha: 0.08),
                  ),

                  // ── Plugin AI Personas Switcher (when customBots exist) ──
                  Builder(
                    builder: (context) {
                      final bots = ref.watch(
                        quantumPluginServiceProvider.select(
                          (s) => s.activeCustomBots,
                        ),
                      );
                      if (bots.isEmpty) return const SizedBox.shrink();
                      final activeId = chatState.activePersonaId;
                      return Container(
                        height: 34,
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: surfaceColor.withValues(alpha: 0.6),
                          border: Border(
                            bottom: BorderSide(
                              color: textColor.withValues(alpha: 0.07),
                            ),
                          ),
                        ),
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () => ref
                                    .read(roxumChatProvider.notifier)
                                    .setActivePersona(null),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: activeId == null
                                        ? accentColor.withValues(alpha: 0.16)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: activeId == null
                                          ? accentColor.withValues(alpha: 0.55)
                                          : textColor.withValues(alpha: 0.12),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        LucideIcons.sparkles,
                                        size: 11,
                                        color: activeId == null
                                            ? accentColor
                                            : mutedColor,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Roxum',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: activeId == null
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: activeId == null
                                              ? textColor
                                              : mutedColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            for (final bot in bots)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(6, 4, 0, 4),
                                child: Tooltip(
                                  message: bot.description.isNotEmpty
                                      ? '${bot.role}: ${bot.description}'
                                      : bot.role,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () => ref
                                        .read(roxumChatProvider.notifier)
                                        .setActivePersona(
                                          activeId == bot.id ? null : bot.id,
                                        ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                      ),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: activeId == bot.id
                                            ? accentColor.withValues(
                                                alpha: 0.16,
                                              )
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        border: Border.all(
                                          color: activeId == bot.id
                                              ? accentColor.withValues(
                                                  alpha: 0.55,
                                                )
                                              : textColor.withValues(
                                                  alpha: 0.12,
                                                ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            bot.icon,
                                            size: 11,
                                            color: activeId == bot.id
                                                ? accentColor
                                                : mutedColor,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            bot.name,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: activeId == bot.id
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: activeId == bot.id
                                                  ? textColor
                                                  : mutedColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),

                  // ── Pending Edits Banner (Keep All / Undo All) ──
                  if (chatState.pendingEdits.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                      child: wrapExpanded(
                        _buildPendingEditsBanner(
                          chatState,
                          surfaceColor,
                          textColor,
                          accentColor,
                        ),
                      ),
                    ),

                  // ── Messages List + Floating Scroll-to-Bottom Button ──
                  Expanded(
                    child: Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: session.turns.isEmpty
                              ? wrapExpanded(
                                  _buildEmptyState(
                                    context: context,
                                    chatState: chatState,
                                    models: models,
                                    activeFilePath: activeFilePath,
                                    textColor: textColor,
                                    mutedColor: mutedColor,
                                    surfaceColor: surfaceColor,
                                    accentColor: accentColor,
                                  ),
                                )
                              : wrapExpanded(
                                  ListView.builder(
                                    controller: _scrollController,
                                    physics: const BouncingScrollPhysics(),
                                    padding: const EdgeInsets.only(
                                      top: 10,
                                      bottom: 18,
                                    ),
                                    itemCount: session.turns.length,
                                    itemBuilder: (context, index) {
                                      final turn = session.turns[index];
                                      final isLast =
                                          index == session.turns.length - 1;
                                      return _buildTurnItem(
                                        context: context,
                                        index: index,
                                        turn: turn,
                                        isGeneratingThis:
                                            isLast && chatState.isGenerating,
                                        panelWidth: widget.isExpanded
                                            ? panelWidth.clamp(0.0, 780.0)
                                            : panelWidth,
                                        textColor: textColor,
                                        surfaceColor: surfaceColor,
                                        accentColor: accentColor,
                                        isDark: isDark,
                                      );
                                    },
                                  ),
                                ),
                        ),
                        if (_showScrollToBottom && session.turns.isNotEmpty)
                          Positioned(
                            bottom: 10,
                            right: 12,
                            child: Material(
                              color: surfaceColor,
                              elevation: 3,
                              shadowColor: Colors.black.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(18),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: _scrollToBottom,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: accentColor.withValues(alpha: 0.4),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        LucideIcons.arrow_down,
                                        size: 13,
                                        color: accentColor,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        AppLocalizations.of(context)!
                                            .scrollToBottomLabel,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: textColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // ── Unified Modern Composer ──
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      10,
                      4,
                      10,
                      8 + MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    child: wrapExpanded(
                      _buildUnifiedComposer(
                        context: context,
                        chatState: chatState,
                        models: models,
                        selectedModelId: selectedModelId,
                        activeFilePath: showActiveFileChip
                            ? activeFilePath
                            : null,
                        hasOpenRouterKey: hasOpenRouterKey,
                        surfaceColor: surfaceColor,
                        textColor: textColor,
                        mutedColor: mutedColor,
                        accentColor: accentColor,
                        isDark: isDark,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCompactHeader({
    required BuildContext context,
    required RoxumChatState chatState,
    required RoxumChatSession session,
    required List<RoxumModelOption> models,
    required int enabledMcpCount,
    required bool isNarrow,
    required Color textColor,
    required Color mutedColor,
    required Color accentColor,
  }) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          // Clickable session title pill -> opens chat history
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: () => _showHistoryDialog(context, chatState, accentColor),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: textColor.withValues(alpha: 0.045),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: textColor.withValues(alpha: 0.08)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        LucideIcons.sparkles,
                        size: 12,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        session.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                          letterSpacing: -0.1,
                          color: textColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(LucideIcons.chevron_down, size: 14, color: mutedColor),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          // New chat
          IconButton(
            onPressed: () =>
                ref.read(roxumChatProvider.notifier).createNewSession(),
            icon: Icon(LucideIcons.square_pen, size: 17, color: mutedColor),
            tooltip: l10n.newChatTooltip,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            padding: EdgeInsets.zero,
          ),
          // History
          IconButton(
            onPressed: () =>
                _showHistoryDialog(context, chatState, accentColor),
            icon: Icon(LucideIcons.history, size: 17, color: mutedColor),
            tooltip: l10n.chatHistoryTitle,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            padding: EdgeInsets.zero,
          ),
          if (isNarrow)
            PopupMenuButton<String>(
              tooltip: l10n.moreTooltip,
              padding: EdgeInsets.zero,
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    LucideIcons.ellipsis_vertical,
                    size: 18,
                    color: mutedColor,
                  ),
                  if (models.isEmpty || enabledMcpCount > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: models.isEmpty
                              ? Colors.orangeAccent
                              : const Color(0xFF22C55E),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              onSelected: (value) {
                switch (value) {
                  case 'copy_chat':
                    _copyFullChatToClipboard(
                      session,
                      modelId: chatState.selectedModelId,
                    );
                    break;
                  case 'mcp':
                    _showMcpServersDialog(context, accentColor);
                    break;
                  case 'memory':
                    showRoxumMemoryAndIntelligenceSheet(context, ref);
                    break;
                  case 'providers':
                    showAiConnectionsSheet(context, ref);
                    break;
                  case 'clear':
                    _clearCurrentChat(chatState);
                    break;
                }
              },
              itemBuilder: (ctx) => [
                if (session.turns.isNotEmpty)
                  PopupMenuItem(
                    value: 'copy_chat',
                    child: Row(
                      children: [
                        Icon(LucideIcons.copy, size: 16, color: accentColor),
                        const SizedBox(width: 10),
                        Text(l10n.copyFullChatTooltip),
                      ],
                    ),
                  ),
                PopupMenuItem(
                  value: 'memory',
                  child: Row(
                    children: [
                      Icon(LucideIcons.brain, size: 16, color: accentColor),
                      const SizedBox(width: 10),
                      const Text('Память 2.0 и Агент'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'mcp',
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.blocks,
                        size: 16,
                        color: enabledMcpCount > 0
                            ? const Color(0xFF22C55E)
                            : mutedColor,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(l10n.mcpServersLabel)),
                      if (enabledMcpCount > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF22C55E)
                                .withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$enabledMcpCount',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF22C55E),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'providers',
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.plug,
                        size: 16,
                        color: models.isEmpty
                            ? Colors.orangeAccent
                            : accentColor,
                      ),
                      const SizedBox(width: 10),
                      Text(l10n.apiProvidersLabel),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'clear',
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.trash_2,
                        size: 16,
                        color: Colors.redAccent,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        l10n.clearChatTooltip,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else ...[
            IconButton(
              onPressed: () => _showMcpServersDialog(context, accentColor),
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    LucideIcons.blocks,
                    size: 17,
                    color: enabledMcpCount > 0
                        ? const Color(0xFF22C55E)
                        : mutedColor,
                  ),
                  if (enabledMcpCount > 0)
                    Positioned(
                      right: -5,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3.5,
                          vertical: 0.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF22C55E),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$enabledMcpCount',
                          style: const TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              tooltip: l10n.mcpServersLabel,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              padding: EdgeInsets.zero,
            ),
            IconButton(
              onPressed: () => showRoxumMemoryAndIntelligenceSheet(context, ref),
              icon: Icon(LucideIcons.brain, size: 17, color: accentColor),
              tooltip: 'Память 2.0 и Агент',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              padding: EdgeInsets.zero,
            ),
            IconButton(
              onPressed: () => showAiConnectionsSheet(context, ref),
              icon: Icon(
                LucideIcons.plug,
                size: 17,
                color: models.isEmpty ? Colors.orangeAccent : accentColor,
              ),
              tooltip: l10n.apiProvidersLabel,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              padding: EdgeInsets.zero,
            ),
            if (session.turns.isNotEmpty) ...[
              IconButton(
                onPressed: () => _copyFullChatToClipboard(
                  session,
                  modelId: chatState.selectedModelId,
                ),
                icon: Icon(LucideIcons.copy, size: 16.5, color: mutedColor),
                tooltip: l10n.copyFullChatTooltip,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                padding: EdgeInsets.zero,
              ),
              IconButton(
                onPressed: () => _clearCurrentChat(chatState),
                icon: Icon(LucideIcons.trash_2, size: 17, color: mutedColor),
                tooltip: l10n.clearChatTooltip,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                padding: EdgeInsets.zero,
              ),
            ],
          ],
          if (widget.onToggleExpand != null)
            IconButton(
              onPressed: widget.onToggleExpand,
              icon: Icon(
                widget.isExpanded
                    ? LucideIcons.minimize_2
                    : LucideIcons.maximize_2,
                size: 17,
                color: mutedColor,
              ),
              tooltip: widget.isExpanded
                  ? l10n.collapseTooltip
                  : l10n.expandTooltip,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              padding: EdgeInsets.zero,
            ),
          if (widget.onClose != null)
            IconButton(
              onPressed: widget.onClose,
              icon: Icon(LucideIcons.x, size: 18, color: mutedColor),
              tooltip: l10n.close,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              padding: EdgeInsets.zero,
            ),
        ],
      ),
    );
  }

  Widget _buildUnifiedComposer({
    required BuildContext context,
    required RoxumChatState chatState,
    required List<RoxumModelOption> models,
    required String? selectedModelId,
    required String? activeFilePath,
    required bool hasOpenRouterKey,
    required Color surfaceColor,
    required Color textColor,
    required Color mutedColor,
    required Color accentColor,
    required bool isDark,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final canSend = _hasPromptText || _attachments.isNotEmpty;
    final hasTopChips =
        activeFilePath != null ||
        _attachments.isNotEmpty ||
        chatState.queue.isNotEmpty;

    final selectedModel = models.isEmpty
        ? null
        : models.firstWhere(
            (m) => m.id == selectedModelId,
            orElse: () => models.first,
          );

    return KeyedSubtree(
      key: _composerKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Editing indicator banner directly above input
          if (_editingTurnIndex != null)
            Container(
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: accentColor.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.pencil, size: 13, color: accentColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.editingMessageBanner,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: textColor,
                      ),
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() => _editingTurnIndex = null);
                      _promptController.clear();
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(LucideIcons.x, size: 15, color: mutedColor),
                    ),
                  ),
                ],
              ),
            ),

          // Unified Adaptive Mobile-First Composer Card
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: isDark
                  ? Color.lerp(surfaceColor, Colors.white, 0.025)
                  : surfaceColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isInputFocused
                    ? accentColor.withValues(alpha: 0.65)
                    : textColor.withValues(alpha: isDark ? 0.13 : 0.11),
                width: _isInputFocused ? 1.25 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: _isInputFocused
                      ? accentColor.withValues(alpha: 0.12)
                      : Colors.black.withValues(alpha: isDark ? 0.24 : 0.05),
                  blurRadius: _isInputFocused ? 16 : 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top sleek strip: hairline context fill bar + Mode + Model + compact Context pill
                _buildComposerTopStrip(
                  context: context,
                  chatState: chatState,
                  models: models,
                  selectedModel: selectedModel,
                  hasOpenRouterKey: hasOpenRouterKey,
                  textColor: textColor,
                  mutedColor: mutedColor,
                  accentColor: accentColor,
                  surfaceColor: surfaceColor,
                  isDark: isDark,
                  l10n: l10n,
                ),
                // Top context / attachments strip
                if (hasTopChips)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 2),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          if (activeFilePath != null)
                            Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.13),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: accentColor.withValues(alpha: 0.32),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.file_code,
                                    size: 12,
                                    color: accentColor,
                                  ),
                                  const SizedBox(width: 5),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 160,
                                    ),
                                    child: Text(
                                      p.basename(activeFilePath),
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: accentColor,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () => setState(
                                      () => _dismissedActiveFilePath =
                                          activeFilePath,
                                    ),
                                    child: Tooltip(
                                      message: l10n.hideFileFromContext,
                                      child: Icon(
                                        LucideIcons.x,
                                        size: 12,
                                        color: accentColor.withValues(
                                          alpha: 0.8,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ...chatState.queue.asMap().entries.map((entry) {
                            final text = entry.value.text;
                            return Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: textColor.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: textColor.withValues(alpha: 0.14),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.list_ordered,
                                    size: 12,
                                    color: mutedColor,
                                  ),
                                  const SizedBox(width: 5),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 140,
                                    ),
                                    child: Text(
                                      text.isEmpty ? 'Вложение' : text,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: textColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  InkWell(
                                    onTap: () => ref
                                        .read(roxumChatProvider.notifier)
                                        .removeQueued(entry.key),
                                    child: Icon(
                                      LucideIcons.x,
                                      size: 12,
                                      color: mutedColor,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          ..._attachments.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final att = entry.value;
                            Uint8List? previewBytes;
                            if (att.isImage && att.base64Data != null) {
                              try {
                                previewBytes = base64Decode(att.base64Data!);
                              } catch (_) {}
                            }
                            return Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: previewBytes != null
                                  ? const EdgeInsets.fromLTRB(3, 3, 6, 3)
                                  : const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3.5,
                                    ),
                              decoration: BoxDecoration(
                                color: textColor.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: textColor.withValues(alpha: 0.14),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (previewBytes != null) ...[
                                    GestureDetector(
                                      onTap: () => _showImagePreviewDialog(
                                        title: att.name,
                                        bytes: previewBytes,
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: Image.memory(
                                          previewBytes,
                                          width: 34,
                                          height: 34,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                  ] else ...[
                                    Icon(
                                      att.isImage
                                          ? LucideIcons.image
                                          : LucideIcons.paperclip,
                                      size: 12,
                                      color: accentColor,
                                    ),
                                    const SizedBox(width: 5),
                                  ],
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 130,
                                    ),
                                    child: GestureDetector(
                                      onTap: previewBytes != null
                                          ? () => _showImagePreviewDialog(
                                              title: att.name,
                                              bytes: previewBytes,
                                            )
                                          : null,
                                      child: Text(
                                        att.name,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: textColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () => setState(
                                      () => _attachments.removeAt(idx),
                                    ),
                                    child: Icon(
                                      LucideIcons.x,
                                      size: 12,
                                      color: mutedColor,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),

                if (chatState.pendingLearnSuggestion != null &&
                    chatState.pendingLearnSuggestion!.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.08),
                      border: Border(
                        bottom: BorderSide(
                          color: accentColor.withValues(alpha: 0.22),
                        ),
                      ),
                    ),
                    child: Row(
                      spacing: 6,
                      children: [
                        Icon(LucideIcons.brain, size: 14, color: accentColor),
                        Expanded(
                          child: Text(
                            'Запомнить правило: «${chatState.pendingLearnSuggestion}»',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, color: textColor),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            minimumSize: const Size(0, 26),
                          ),
                          onPressed: () async {
                            await ref
                                .read(roxumChatProvider.notifier)
                                .acceptLearnSuggestion(global: false);
                            if (mounted) {
                              _showCompactToast(
                                'Правило сохранено в память проекта',
                              );
                            }
                          },
                          child: const Text(
                            'Проект',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            minimumSize: const Size(0, 26),
                          ),
                          onPressed: () async {
                            await ref
                                .read(roxumChatProvider.notifier)
                                .acceptLearnSuggestion(global: true);
                            if (mounted) {
                              _showCompactToast('Правило сохранено глобально');
                            }
                          },
                          child: const Text(
                            'Глобально',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => ref
                              .read(roxumChatProvider.notifier)
                              .dismissLearnSuggestion(),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Icon(
                              LucideIcons.x,
                              size: 13,
                              color: mutedColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (_slashQuery.isNotEmpty) ...[
                  Builder(
                    builder: (context) {
                      final matches = _slashCommands
                          .where((c) => c.cmd.startsWith(_slashQuery))
                          .toList();
                      if (matches.isEmpty) return const SizedBox.shrink();
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: textColor.withValues(alpha: 0.08),
                            ),
                          ),
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 220),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final item in matches)
                                  InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () {
                                      if (item.needsArg) {
                                        _promptController.text = '${item.cmd} ';
                                        _promptController.selection =
                                            TextSelection.collapsed(
                                              offset:
                                                  _promptController.text.length,
                                            );
                                        _promptFocusNode.requestFocus();
                                      } else {
                                        _promptController.text = item.cmd;
                                        _sendPrompt();
                                      }
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 5,
                                      ),
                                      child: Row(
                                        children: [
                                          Text(
                                            item.cmd,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: accentColor,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              item.desc,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: mutedColor,
                                              ),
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
                    },
                  ),
                ],

                if (_mentionQuery.isNotEmpty) ...[
                  Builder(
                    builder: (context) {
                      final matches = _mentionItems
                          .where((m) => m.tag.startsWith(_mentionQuery))
                          .toList();
                      if (matches.isEmpty) return const SizedBox.shrink();
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: textColor.withValues(alpha: 0.08),
                            ),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final item in matches)
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => _handleMentionSelected(item.tag),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 5.5,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        item.icon,
                                        size: 13.5,
                                        color: accentColor,
                                      ),
                                      const SizedBox(width: 7),
                                      Text(
                                        item.label,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: accentColor,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          item.desc,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: mutedColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ],

                // Center: Clean full-width TextField (explicitly overrides global
                // InputDecorationTheme filled/OutlineInputBorder to avoid double-box borders).
                Padding(
                  padding: EdgeInsets.fromLTRB(14, hasTopChips ? 4 : 7, 14, 3),
                  child: TextField(
                    controller: _promptController,
                    focusNode: _promptFocusNode,
                    cursorColor: accentColor,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14,
                      height: 1.42,
                    ),
                    minLines: 1,
                    maxLines: 5,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      hintText: switch (chatState.chatMode) {
                        RoxumChatMode.agent =>
                          '${l10n.describeTaskForAgentHint} (@ контекст, / команды)',
                        RoxumChatMode.plan => 'Опишите задачу — агент изучит проект и составит план…',
                        RoxumChatMode.ask => l10n.askAboutCodeHint,
                      },
                      hintStyle: TextStyle(
                        color: mutedColor.withValues(alpha: 0.62),
                        fontSize: 13.5,
                      ),
                      filled: false,
                      fillColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.fromLTRB(0, 3, 0, 3),
                    ),
                  ),
                ),

                // Bottom action bar inside card (spacious, zero collision on mobile)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 2, 8, 7),
                  child: Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _composerIconBtn(
                                icon: LucideIcons.at_sign,
                                tooltip: 'Контекст: @terminal, @errors, @diff, @file, @skill',
                                color: _mentionQuery.isNotEmpty
                                    ? accentColor
                                    : mutedColor,
                                active: _mentionQuery.isNotEmpty,
                                accentColor: accentColor,
                                onTap: chatState.isGenerating
                                    ? null
                                    : () {
                                        final raw = _promptController.text;
                                        final prefix =
                                            raw.isEmpty || raw.endsWith(' ')
                                            ? raw
                                            : '$raw ';
                                        final next = '$prefix@';
                                        _promptController
                                            .value = TextEditingValue(
                                          text: next,
                                          selection: TextSelection.collapsed(
                                            offset: next.length,
                                          ),
                                        );
                                        _promptFocusNode.requestFocus();
                                      },
                              ),
                              const SizedBox(width: 4),
                              _composerIconBtn(
                                icon: LucideIcons.paperclip,
                                tooltip: l10n.attachFileTooltip,
                                color: mutedColor,
                                onTap: chatState.isGenerating
                                    ? null
                                    : () => _pickAttachment(imagesOnly: false),
                              ),
                              const SizedBox(width: 4),
                              _composerIconBtn(
                                icon: LucideIcons.image,
                                tooltip: l10n.attachPhotoTooltip,
                                color: mutedColor,
                                onTap: chatState.isGenerating
                                    ? null
                                    : () => _pickAttachment(imagesOnly: true),
                              ),
                              if (VoiceInputService.isSupported) ...[
                                const SizedBox(width: 4),
                                GestureDetector(
                                  onLongPress: chatState.isGenerating
                                      ? null
                                      : () => _startVoiceDictation(
                                          preferOffline: true,
                                        ),
                                  child: _composerIconBtn(
                                    icon: LucideIcons.mic,
                                    tooltip: _isListeningVoice
                                        ? 'Слушаю речь…'
                                        : 'Голосовой ввод (удерживайте для офлайн)',
                                    color: _isListeningVoice
                                        ? Colors.redAccent
                                        : mutedColor,
                                    active: _isListeningVoice,
                                    accentColor: Colors.redAccent,
                                    onTap: chatState.isGenerating
                                        ? null
                                        : () => _startVoiceDictation(),
                                  ),
                                ),
                              ],
                              if (chatState.chatMode != RoxumChatMode.agent ||
                                  chatState.cliAgentId ==
                                      AgentKind.native.stableId) ...[
                                const SizedBox(width: 4),
                                Builder(
                                  builder: (_) {
                                    final internetOn =
                                        (chatState
                                                .toolSelections['webSearch'] ??
                                            true) ||
                                        (chatState
                                                .toolSelections['fetchWebPage'] ??
                                            true);
                                    const webBlue = Color(0xFF0EA5E9);
                                    return Tooltip(
                                      message: internetOn
                                          ? 'Интернет включён (поиск и чтение веб-страниц)'
                                          : 'Интернет выключен (нажмите, чтобы включить)',
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(10),
                                        onTap: chatState.isGenerating
                                            ? null
                                            : () => ref
                                                  .read(
                                                    roxumChatProvider.notifier,
                                                  )
                                                  .toggleInternetAccess(
                                                    !internetOn,
                                                  ),
                                        child: Container(
                                          height: 30,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: internetOn
                                                ? webBlue.withValues(
                                                    alpha: 0.14,
                                                  )
                                                : textColor.withValues(
                                                    alpha: 0.04,
                                                  ),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: internetOn
                                                  ? webBlue.withValues(
                                                      alpha: 0.35,
                                                    )
                                                  : textColor.withValues(
                                                      alpha: 0.08,
                                                    ),
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                LucideIcons.globe,
                                                size: 14,
                                                color: chatState.isGenerating
                                                    ? (internetOn
                                                              ? webBlue
                                                              : mutedColor)
                                                          .withValues(
                                                            alpha: 0.4,
                                                          )
                                                    : (internetOn
                                                          ? webBlue
                                                          : mutedColor),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Web',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: chatState.isGenerating
                                                      ? (internetOn
                                                                ? webBlue
                                                                : mutedColor)
                                                            .withValues(
                                                              alpha: 0.4,
                                                            )
                                                      : (internetOn
                                                            ? webBlue
                                                            : mutedColor),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Builder(
                        builder: (btnContext) {
                          final queueReady = chatState.isGenerating && canSend;
                          final activeBtnColor = chatState.isGenerating
                              ? Colors.redAccent
                              : (canSend
                                    ? accentColor
                                    : textColor.withValues(alpha: 0.10));
                          return Tooltip(
                            message: chatState.isGenerating
                                ? (queueReady
                                      ? 'Стоп. Удерживайте: сразу или в очередь'
                                      : l10n.stopGenerationTooltip)
                                : l10n.sendAction,
                            child: GestureDetector(
                              onLongPress: queueReady
                                  ? () => _openQueueMenu(btnContext)
                                  : null,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: (canSend || chatState.isGenerating)
                                      ? [
                                          BoxShadow(
                                            color: activeBtnColor.withValues(
                                              alpha: 0.34,
                                            ),
                                            blurRadius: 10,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Material(
                                  color: activeBtnColor,
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: chatState.isGenerating
                                        ? () => ref
                                              .read(roxumChatProvider.notifier)
                                              .stopGeneration()
                                        : (canSend ? _sendPrompt : null),
                                    child: SizedBox(
                                      width: 34,
                                      height: 34,
                                      child: Icon(
                                        chatState.isGenerating
                                            ? Icons.stop_rounded
                                            : LucideIcons.arrow_up,
                                        size: 18,
                                        color: chatState.isGenerating
                                            ? Colors.white
                                            : (canSend
                                                  ? (ThemeData.estimateBrightnessForColor(
                                                              accentColor,
                                                            ) ==
                                                            Brightness.dark
                                                        ? Colors.white
                                                        : const Color(
                                                            0xFF0F172A,
                                                          ))
                                                  : mutedColor.withValues(
                                                      alpha: 0.45,
                                                    )),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _composerIconBtn({
    required IconData icon,
    required String tooltip,
    required Color color,
    required VoidCallback? onTap,
    bool active = false,
    Color? accentColor,
  }) {
    final tint = accentColor ?? color;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: active ? tint.withValues(alpha: 0.14) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: active
                ? Border.all(color: tint.withValues(alpha: 0.32))
                : null,
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 15.5,
            color: onTap == null ? color.withValues(alpha: 0.35) : color,
          ),
        ),
      ),
    );
  }

  Future<void> _openQueueMenu(BuildContext btnContext) async {
    final box = btnContext.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(btnContext).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return;
    final origin = box.localToGlobal(Offset.zero, ancestor: overlay);
    final scheme = Theme.of(btnContext).colorScheme;
    const width = 108.0;
    const menuHeight = 84.0;
    final left = (origin.dx + box.size.width - width).clamp(
      12.0,
      overlay.size.width - width - 12,
    );
    final top = (origin.dy - menuHeight - 14).clamp(
      8.0,
      overlay.size.height - menuHeight,
    );
    final choice = await showGeneralDialog<String>(
      context: btnContext,
      barrierDismissible: true,
      barrierLabel: 'queue',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 120),
      pageBuilder: (ctx, _, __) {
        Widget item(String value, String label) {
          return InkWell(
            onTap: () => Navigator.pop(ctx, value),
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 36,
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ),
          );
        }

        return Stack(
          children: [
            Positioned(
              left: left,
              top: top,
              width: width,
              child: Material(
                color: scheme.surfaceContainerHigh,
                elevation: 8,
                shadowColor: Colors.black54,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 4,
                    horizontal: 4,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [item('now', 'Сразу'), item('queue', 'Очередь')],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    if (choice == 'now') _sendNow();
    if (choice == 'queue') _enqueuePrompt();
  }

  Widget _buildCompactModePill({
    required RoxumChatMode mode,
    required Color textColor,
    required Color accentColor,
    required bool isDark,
    required AppLocalizations l10n,
  }) {
    final cliId = ref.watch(roxumChatProvider.select((s) => s.cliAgentId));
    final kind = AgentKind.fromStored(cliId);
    final isAgent = mode == RoxumChatMode.agent;
    final isPlan = mode == RoxumChatMode.plan;
    const planAmber = Color(0xFFF59E0B);
    final pillColor = isAgent ? accentColor : (isPlan ? planAmber : textColor);
    final hasAccent = isAgent || isPlan;
    final label = switch (mode) {
      RoxumChatMode.ask => 'Ask',
      RoxumChatMode.plan => 'Plan',
      RoxumChatMode.agent => switch (kind) {
        AgentKind.native => 'Agent',
        AgentKind.claudeCode => 'Claude',
        AgentKind.antigravity => 'agy',
        AgentKind.deepseekHarness => 'dsh',
        AgentKind.geminiCli => 'Gemini',
        AgentKind.opencode => 'OpenCode',
        AgentKind.codex => 'Codex',
      },
    };
    final icon = switch (mode) {
      RoxumChatMode.ask => LucideIcons.message_circle,
      RoxumChatMode.plan => LucideIcons.compass,
      RoxumChatMode.agent => kind.icon,
    };
    return Builder(
      builder: (pillContext) {
        return Tooltip(
          message: 'Режим чата: Ask · Plan (Архитектор) · Agent',
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _openAgentMenu(pillContext, accentColor),
            child: Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                color: hasAccent
                    ? pillColor.withValues(alpha: 0.15)
                    : (isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.black.withValues(alpha: 0.05)),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasAccent
                      ? pillColor.withValues(alpha: 0.38)
                      : textColor.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 12,
                    color: hasAccent
                        ? pillColor
                        : textColor.withValues(alpha: 0.75),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: hasAccent
                          ? pillColor
                          : textColor.withValues(alpha: 0.85),
                    ),
                  ),
                  Icon(
                    LucideIcons.chevron_down,
                    size: 11,
                    color: textColor.withValues(alpha: 0.55),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openAgentMenu(BuildContext pillContext, Color accent) async {
    final scheme = Theme.of(pillContext).colorScheme;
    final currentMode = ref.read(roxumChatProvider).chatMode;
    final currentCliId = ref.read(roxumChatProvider).cliAgentId;
    final currentKind = AgentKind.fromStored(currentCliId);
    final packages = ref.read(packageServiceProvider);
    final versions = ref.read(cliInstallerProvider).installedVersions;
    bool cliReady(String packageId, AgentKind kind) {
      if (kind == AgentKind.native) return true;
      final pkg = packages.where((p) => p.id == packageId).firstOrNull;
      if (pkg != null) return pkg.isInstalled;
      return versions[kind]?.isNotEmpty == true;
    }

    const planAmber = Color(0xFFF59E0B);
    final choice = await showModalBottomSheet<String>(
      context: pillContext,
      isScrollControlled: true,
      backgroundColor: scheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        Widget modeCard({
          required String value,
          required IconData icon,
          required Color color,
          required String title,
          required String subtitle,
          required bool selected,
          bool enabled = true,
        }) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: enabled ? () => Navigator.pop(ctx, value) : null,
              child: Opacity(
                opacity: enabled ? 1.0 : 0.5,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? color.withValues(alpha: 0.14)
                        : scheme.onSurface.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? color.withValues(alpha: 0.45)
                          : scheme.onSurface.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Icon(icon, size: 17, color: color),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: scheme.onSurface.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (selected)
                        Icon(LucideIcons.circle_check, size: 18, color: color),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: scheme.onSurface.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  child: Text(
                    'РЕЖИМ РАБОТЫ',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: scheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                modeCard(
                  value: 'native',
                  icon: LucideIcons.bot,
                  color: accent,
                  title: 'Agent · Автономный режим (Roxum)',
                  subtitle: 'Правки кода, команды, установка пакетов, UI-превью и проверки',
                  selected:
                      currentMode == RoxumChatMode.agent &&
                      currentKind == AgentKind.native,
                ),
                modeCard(
                  value: 'plan',
                  icon: LucideIcons.compass,
                  color: planAmber,
                  title: 'Plan · Архитектор (только чтение)',
                  subtitle: 'Изучает код и составляет пошаговый план с кнопкой «Утвердить»',
                  selected: currentMode == RoxumChatMode.plan,
                ),
                modeCard(
                  value: 'ask',
                  icon: LucideIcons.message_circle,
                  color: scheme.onSurface.withValues(alpha: 0.8),
                  title: 'Ask · Быстрый вопрос',
                  subtitle: 'Ответы и объяснения без запуска инструментов',
                  selected: currentMode == RoxumChatMode.ask,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                  child: Text(
                    'ВНЕШНИЕ CLI-АГЕНТЫ',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: scheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                for (final item in const [
                  (
                    'claude-code',
                    AgentKind.claudeCode,
                    'Claude Code CLI',
                    'Автономный агент Anthropic Claude Code в терминале',
                    Color(0xFFF97316),
                  ),
                  (
                    'antigravity-cli',
                    AgentKind.antigravity,
                    'Antigravity CLI (agy)',
                    'Автономный агент Google Antigravity CLI',
                    Color(0xFF38BDF8),
                  ),
                  (
                    'deepseek-harness',
                    AgentKind.deepseekHarness,
                    'DeepSeek Harness (dsh)',
                    'Автономный CLI-агент DeepSeek Harness',
                    Color(0xFF6366F1),
                  ),
                  (
                    'gemini-cli',
                    AgentKind.geminiCli,
                    'Gemini CLI (gemini)',
                    'Опенсорс CLI-агент Google Gemini в терминале',
                    Color(0xFF3B82F6),
                  ),
                  (
                    'opencode-ai',
                    AgentKind.opencode,
                    'OpenCode CLI (opencode)',
                    'Мультипровайдерный CLI-агент с JSON-потоком',
                    Color(0xFF14B8A6),
                  ),
                  (
                    'codex-cli',
                    AgentKind.codex,
                    'Codex CLI (codex)',
                    'Автономный CLI-агент OpenAI Codex',
                    Color(0xFF10B981),
                  ),
                ])
                  modeCard(
                    value: item.$2.stableId,
                    icon: item.$2.icon,
                    color: item.$5,
                    title: item.$3,
                    subtitle: cliReady(item.$1, item.$2)
                        ? item.$4
                        : 'Не установлен — установите в Пакеты → CLI-агенты',
                    selected:
                        currentMode == RoxumChatMode.agent &&
                        currentKind == item.$2,
                    enabled: cliReady(item.$1, item.$2),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Divider(
                    height: 1,
                    color: scheme.onSurface.withValues(alpha: 0.1),
                  ),
                ),
                Consumer(
                  builder: (context, innerRef, _) {
                    final allowRoot = innerRef.watch(
                      settingsProvider.select((s) => s.agentAllowRoot),
                    );
                    const rootColor = Color(0xFFEF4444);
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: (allowRoot ? rootColor : scheme.onSurface)
                              .withValues(alpha: allowRoot ? 0.12 : 0.04),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: (allowRoot ? rootColor : scheme.onSurface)
                                .withValues(alpha: allowRoot ? 0.45 : 0.1),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: rootColor.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                LucideIcons.shield_alert,
                                size: 17,
                                color: rootColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Root-права агента (su / Shizuku)',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                  Text(
                                    allowRoot
                                        ? 'Включено: агент может выполнять runRootCommand'
                                        : 'Отключено: только обычные команды проекта',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: scheme.onSurface.withValues(
                                        alpha: 0.65,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: allowRoot,
                              activeThumbColor: rootColor,
                              onChanged: (v) => innerRef
                                  .read(settingsProvider.notifier)
                                  .setAgentAllowRoot(v),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                Builder(
                  builder: (_) {
                    final chatState = ref.read(roxumChatProvider);
                    final allModels = ref
                        .read(roxumChatProvider.notifier)
                        .availableModels(ref.read(settingsProvider));
                    final subId = chatState.subagentModelId;
                    String subLabel;
                    if (subId == 'primary') {
                      subLabel = 'Как основная модель';
                    } else if (subId == 'auto' || subId.isEmpty) {
                      subLabel = 'Авто (быстрая модель)';
                    } else {
                      final match = allModels
                          .where((m) => m.id == subId)
                          .firstOrNull;
                      subLabel = match?.name ?? 'Авто (быстрая модель)';
                    }
                    const routerColor = Color(0xFF8B5CF6);
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Navigator.pop(ctx, '__subagent_router__'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: routerColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: routerColor.withValues(alpha: 0.34),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: routerColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  LucideIcons.zap,
                                  size: 17,
                                  color: routerColor,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Модель подагентов (Router)',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      subLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: routerColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: scheme.onSurface.withValues(alpha: 0.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
    if (choice == null) return;
    if (choice == '__subagent_router__') {
      if (mounted) await _openSubagentModelPicker(this.context, accent);
      return;
    }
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

  Future<void> _openSubagentModelPicker(
    BuildContext context,
    Color accent,
  ) async {
    final scheme = Theme.of(context).colorScheme;
    final notifier = ref.read(roxumChatProvider.notifier);
    final current = ref.read(roxumChatProvider).subagentModelId;
    final models = notifier.availableModels(ref.read(settingsProvider));
    const routerColor = Color(0xFF8B5CF6);

    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: scheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        Widget optionTile({
          required String id,
          required String title,
          required String subtitle,
          required IconData icon,
          required Color color,
        }) {
          final selected = current == id;
          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 7),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.pop(ctx, id),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? color.withValues(alpha: 0.14)
                      : scheme.onSurface.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected
                        ? color.withValues(alpha: 0.45)
                        : scheme.onSurface.withValues(alpha: 0.09),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 17, color: color),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurface,
                            ),
                          ),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (selected)
                      Icon(LucideIcons.circle_check, size: 17, color: color),
                  ],
                ),
              ),
            ),
          );
        }

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.zap, size: 17, color: routerColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Smart Model Router · Подагенты',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.only(bottom: 12),
                    children: [
                      optionTile(
                        id: 'auto',
                        title: 'Авто (быстрая модель)',
                        subtitle: 'research/tester → быстрая/бесплатная модель, reviewer → основная',
                        icon: LucideIcons.sparkles,
                        color: routerColor,
                      ),
                      optionTile(
                        id: 'primary',
                        title: 'Всегда основная модель',
                        subtitle: 'Отключить маршрутизацию подагентов',
                        icon: LucideIcons.bot,
                        color: accent,
                      ),
                      if (models.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                          child: Text(
                            'Выбрать модель вручную (${models.length})',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurface.withValues(alpha: 0.55),
                            ),
                          ),
                        ),
                        for (final m in models.take(60))
                          optionTile(
                            id: m.id,
                            title: m.name,
                            subtitle:
                                '${m.provider} · ${RoxumModelOption.formatTokenCount(m.contextWindowTokens)} окна'
                                '${m.effectiveIsFree ? ' · FREE' : ''}',
                            icon: LucideIcons.zap,
                            color: m.effectiveIsFree
                                ? const Color(0xFF22C55E)
                                : accent,
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (picked != null) {
      await notifier.setSubagentModelId(picked);
    }
  }

  /// "DeepSeek: DeepSeek V4.1 Flash 1017" -> "DeepSeek V4.1 Flash":
  /// drops the provider prefix (already shown by the avatar badge) and
  /// trailing build-number tokens so the pill stays readable at ~100dp.
  String _shortModelLabel(String name) {
    var result = name.trim();
    final delimiter = result.indexOf(': ');
    if (delimiter > 0 && delimiter <= 24) {
      result = result.substring(delimiter + 2).trim();
    }
    final words = result
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.length > 3) {
      // Drop trailing purely-numeric build tokens ("1017").
      while (words.length > 2 && RegExp(r'^\d+$').hasMatch(words.last)) {
        words.removeLast();
      }
      result = words.join(' ');
    }
    return result;
  }

  Widget _buildCompactModelPill({
    required BuildContext context,
    required List<RoxumModelOption> models,
    required RoxumModelOption? selectedModel,
    required bool isRefreshing,
    required Color textColor,
    required Color mutedColor,
    required Color accentColor,
    required Color surfaceColor,
    required bool isDark,
    required AppLocalizations l10n,
  }) {
    if (models.isEmpty || selectedModel == null) {
      return InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => showAiConnectionsSheet(context, ref),
        child: Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.orange.withValues(alpha: 0.42)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                LucideIcons.plug,
                size: 12,
                color: Colors.orangeAccent,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  l10n.connectApiLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.orangeAccent,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _showComposerMenu(
        models: models,
        selectedModel: selectedModel,
        textColor: textColor,
        mutedColor: mutedColor,
        accentColor: accentColor,
        surfaceColor: surfaceColor,
        isDark: isDark,
      ),
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: textColor.withValues(alpha: 0.055),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: textColor.withValues(alpha: 0.10)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _modelAvatar(selectedModel, size: 16),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                _shortModelLabel(selectedModel.name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: textColor.withValues(alpha: 0.92),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (isRefreshing) ...[
              const SizedBox(width: 4),
              const SizedBox(
                width: 10,
                height: 10,
                child: CircularProgressIndicator(strokeWidth: 1.5),
              ),
            ] else ...[
              const SizedBox(width: 3),
              Icon(LucideIcons.chevron_down, size: 12, color: mutedColor),
            ],
          ],
        ),
      ),
    );
  }

  /// Rich Context / Token gauge bar (loved full telemetry header) stacked
  /// cleanly above a dedicated [Mode] + [Expanded Model] strip so the model
  /// selector NEVER overlaps the send button on narrow mobile viewports.
  Widget _buildComposerTopStrip({
    required BuildContext context,
    required RoxumChatState chatState,
    required List<RoxumModelOption> models,
    required RoxumModelOption? selectedModel,
    required bool hasOpenRouterKey,
    required Color textColor,
    required Color mutedColor,
    required Color accentColor,
    required Color surfaceColor,
    required bool isDark,
    required AppLocalizations l10n,
  }) {
    final activeCliKind = chatState.chatMode == RoxumChatMode.agent
        ? AgentKind.fromStored(chatState.cliAgentId)
        : AgentKind.native;
    if (activeCliKind != AgentKind.native) {
      return CliAgentTopBar(
        modePill: _buildCompactModePill(
          mode: chatState.chatMode,
          textColor: textColor,
          accentColor: accentColor,
          isDark: isDark,
          l10n: l10n,
        ),
        kind: activeCliKind,
        textColor: textColor,
        mutedColor: mutedColor,
        accentColor: accentColor,
        surfaceColor: surfaceColor,
        isDark: isDark,
      );
    }

    final turns = chatState.currentSession.turns;
    RoxumConversationTurn? last;
    for (final t in turns.reversed) {
      if (t.usage.totalTokens > 0) {
        last = t;
        break;
      }
    }
    final session = chatState.sessionUsage;
    final completion = session.completionTokens > 0
        ? session.completionTokens
        : (last?.usage.completionTokens ?? 0);
    final cached = session.cachedTokens > 0
        ? session.cachedTokens
        : (last?.usage.cachedTokens ?? 0);
    final prompt = session.promptTokens > 0
        ? session.promptTokens
        : (last?.usage.promptTokens ?? 0);
    var currentContext = (last != null && last.usage.lastContextTokens > 0)
        ? last.usage.lastContextTokens
        : (session.lastContextTokens > 0 ? session.lastContextTokens : prompt);
    var contextEstimated = false;
    if (currentContext == 0 && last != null) {
      final est =
          last.usage.estimatedSystemTokens +
          last.usage.estimatedToolsTokens +
          last.usage.estimatedHistoryTokens;
      if (est > 0) {
        currentContext = est;
        contextEstimated = true;
      }
    }
    var reasoning = session.reasoningTokens > 0
        ? session.reasoningTokens
        : (last?.usage.reasoningTokens ?? 0);
    var reasoningEstimated = false;
    if (reasoning == 0 && (last?.reasoningText.isNotEmpty ?? false)) {
      reasoning = last!.reasoningText.length ~/ 4;
      reasoningEstimated = true;
    }
    final window = selectedModel?.contextWindowTokens ?? 0;
    final pct = window > 0 ? (currentContext / window).clamp(0.0, 1.0) : 0.0;
    final cachePct = prompt > 0 && cached > 0
        ? ((cached / prompt) * 100).round().clamp(0, 100)
        : 0;
    final showSessionSpend =
        session.totalTokens > currentContext && currentContext > 0;
    String fmt(int v) => RoxumModelOption.formatTokenCount(v);

    Widget seg(IconData icon, String label, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: textColor.withValues(alpha: 0.82),
          ),
        ),
      ],
    );

    final barColor = pct > 0.9
        ? Colors.redAccent
        : (pct > 0.7 ? const Color(0xFFF59E0B) : accentColor);
    final hasUsage =
        currentContext > 0 || completion > 0 || reasoning > 0 || prompt > 0;
    final subtitleParts = <String>[
      if (hasUsage)
        '${contextEstimated ? '~' : ''}${fmt(currentContext)} / ${fmt(window)} · ${(pct * 100).round()}% окна'
      else
        'окно ${fmt(window)} · ещё нет запросов',
      if (hasUsage && showSessionSpend) 'сессия: ${fmt(session.totalTokens)}',
      if (hasUsage && cachePct > 0) 'кэш $cachePct%',
    ];
    final canCompact = turns.length >= 2 && !chatState.isGenerating;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (selectedModel != null)
          InkWell(
            onTap: () => _showUsageTelemetrySheet(
              context: context,
              hasOpenRouterKey: hasOpenRouterKey,
              accentColor: accentColor,
              selectedModel: selectedModel,
              currentContextTokens: currentContext,
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 7),
              decoration: BoxDecoration(
                color: textColor.withValues(alpha: isDark ? 0.025 : 0.02),
                border: Border(
                  bottom: BorderSide(color: textColor.withValues(alpha: 0.07)),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(LucideIcons.gauge, size: 12.5, color: barColor),
                      const SizedBox(width: 5),
                      Text(
                        'Контекст',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: mutedColor,
                        ),
                      ),
                      if (selectedModel.method ==
                              RoxumToolCallingMethod.geminiFunctionCalling ||
                          selectedModel.provider.toLowerCase().contains(
                            'gemini',
                          )) ...[
                        const SizedBox(width: 7),
                        Consumer(
                          builder: (context, ref, _) {
                            final tracker = ref.watch(
                              geminiQuotaTrackerProvider,
                            );
                            final snap = tracker.snapshotFor(
                              selectedModel.model,
                            );
                            final retrySecs = snap.retrySecondsRemaining;
                            final chipColor = retrySecs > 0
                                ? Colors.amberAccent
                                : (snap.lastStatusCode == 400 ||
                                          snap.lastStatusCode == 403
                                      ? Colors.redAccent
                                      : const Color(0xFF38BDF8));
                            final label = retrySecs > 0
                                ? '429 · $retrySecsс'
                                : 'RPM ${snap.rpmUsed}/${snap.tierLimit.rpm}';
                            return Tooltip(
                              message:
                                  'Лимиты Gemini и проверка доступных моделей',
                              child: InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: () => showGeminiQuotaSheet(context, ref),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: chipColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: chipColor.withValues(alpha: 0.35),
                                      width: 0.7,
                                    ),
                                  ),
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: chipColor,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                      const Spacer(),
                      if (hasUsage) ...[
                        seg(
                          LucideIcons.arrow_down,
                          '${contextEstimated ? '~' : ''}${fmt(currentContext)}',
                          const Color(0xFF38BDF8),
                        ),
                        if (cached > 0) ...[
                          const SizedBox(width: 9),
                          seg(
                            LucideIcons.zap,
                            fmt(cached),
                            const Color(0xFF10B981),
                          ),
                        ],
                        const SizedBox(width: 9),
                        seg(
                          LucideIcons.arrow_up,
                          fmt(completion),
                          const Color(0xFF22C55E),
                        ),
                        if (reasoning > 0) ...[
                          const SizedBox(width: 9),
                          seg(
                            LucideIcons.brain,
                            '${reasoningEstimated ? '~' : ''}${fmt(reasoning)}',
                            const Color(0xFFA78BFA),
                          ),
                        ],
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: hasUsage ? pct.clamp(0.015, 1.0) : 0.0,
                      minHeight: 3.5,
                      backgroundColor: textColor.withValues(alpha: 0.10),
                      valueColor: AlwaysStoppedAnimation(barColor),
                    ),
                  ),
                  const SizedBox(height: 4.5),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          subtitleParts.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10.5, color: mutedColor),
                        ),
                      ),
                      if (canCompact) ...[
                        const SizedBox(width: 8),
                        Tooltip(
                          message: 'Сжать тяжёлые выводы и историю (/compact)',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(7),
                            onTap: () {
                              final n = ref
                                  .read(roxumChatProvider.notifier)
                                  .compactSession();
                              _showCompactToast(
                                n > 0
                                    ? 'Сжато старых шагов: $n'
                                    : 'Контекст уже компактный',
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: accentColor.withValues(alpha: 0.28),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.minimize_2,
                                    size: 10.5,
                                    color: accentColor,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    'Сжать',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: accentColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        // Dedicated Mode + Model strip (always full-width, zero collision with Send button)
        Container(
          padding: const EdgeInsets.fromLTRB(9, 6, 9, 4),
          child: Row(
            children: [
              _buildCompactModePill(
                mode: chatState.chatMode,
                textColor: textColor,
                accentColor: accentColor,
                isDark: isDark,
                l10n: l10n,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildCompactModelPill(
                  context: context,
                  models: models,
                  selectedModel: selectedModel,
                  isRefreshing: chatState.isRefreshingModels,
                  textColor: textColor,
                  mutedColor: mutedColor,
                  accentColor: accentColor,
                  surfaceColor: surfaceColor,
                  isDark: isDark,
                  l10n: l10n,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showUsageTelemetrySheet({
    required BuildContext context,
    required bool hasOpenRouterKey,
    required Color accentColor,
    RoxumModelOption? selectedModel,
    int currentContextTokens = 0,
  }) async {
    final isNarrow = MediaQuery.sizeOf(context).width < 600;

    Widget buildContent(BuildContext ctx) {
      final l10n = AppLocalizations.of(ctx)!;
      return Consumer(
        builder: (context, modalRef, _) {
          final liveState = modalRef.watch(roxumChatProvider);
          final u = liveState.sessionUsage;
          final orLimits = liveState.openRouterLimits;
          final settings = modalRef.watch(settingsProvider);
          final allModels = modalRef
              .read(roxumChatProvider.notifier)
              .availableModels(settings);
          final liveModel = selectedModel == null
              ? null
              : allModels.cast<RoxumModelOption?>().firstWhere(
                  (m) => m!.id == selectedModel.id,
                  orElse: () => selectedModel,
                );
          final sessionCachePct = u.promptTokens > 0 && u.cachedTokens > 0
              ? ((u.cachedTokens / u.promptTokens) * 100).round().clamp(0, 100)
              : 0;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.gauge, size: 18, color: accentColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tokenTelemetryTitle,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (hasOpenRouterKey)
                      IconButton(
                        onPressed: () => modalRef
                            .read(roxumChatProvider.notifier)
                            .refreshOpenRouterLimits(),
                        icon: const Icon(LucideIcons.refresh_cw, size: 16),
                        tooltip: l10n.refreshOpenRouterLimits,
                      ),
                  ],
                ),
                if (liveModel != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      AiModelIcon(
                        model: liveModel,
                        size: 28,
                        showProviderBadge: true,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              liveModel.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${liveModel.provider} · окно ${RoxumModelOption.formatTokenCount(liveModel.contextWindowTokens)} · вывод ${RoxumModelOption.formatTokenCount(liveModel.maxOutputTokens)}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Theme.of(context).colorScheme.onSurface
                                    .withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildModelCapabilityBadges(liveModel, accentColor),
                ],
                const Divider(height: 16),
                if (liveModel != null && currentContextTokens > 0)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      LucideIcons.database,
                      size: 16,
                      color: accentColor,
                    ),
                    title: const Text('Текущее окно контекста'),
                    subtitle: const Text(
                      'Размер последнего запроса к модели',
                      style: TextStyle(fontSize: 11),
                    ),
                    trailing: Text(
                      '${RoxumModelOption.formatTokenCount(currentContextTokens)} / ${RoxumModelOption.formatTokenCount(liveModel.contextWindowTokens)}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    LucideIcons.arrow_down,
                    size: 16,
                    color: accentColor,
                  ),
                  title: Text(l10n.promptTokensLabel),
                  subtitle: const Text(
                    'Сумма входных токенов по всем шагам',
                    style: TextStyle(fontSize: 11),
                  ),
                  trailing: Text(
                    '${u.promptTokens}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (u.cachedTokens > 0)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      LucideIcons.zap,
                      size: 16,
                      color: Color(0xFF10B981),
                    ),
                    title: const Text('Из кэша (Prompt Cache)'),
                    trailing: Text(
                      '${u.cachedTokens} ($sessionCachePct%)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF10B981),
                      ),
                    ),
                  ),
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    LucideIcons.arrow_up,
                    size: 16,
                    color: accentColor,
                  ),
                  title: Text(l10n.completionTokensLabel),
                  trailing: Text(
                    '${u.completionTokens}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (u.reasoningTokens > 0)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      LucideIcons.brain,
                      size: 16,
                      color: Color(0xFFA78BFA),
                    ),
                    title: const Text('Рассуждения (Reasoning)'),
                    trailing: Text(
                      '${u.reasoningTokens}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFA78BFA),
                      ),
                    ),
                  ),
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.sigma, size: 16),
                  title: Text(l10n.totalSessionTokensLabel),
                  trailing: Text(
                    '${u.totalTokens}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (u.costUsd > 0)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      LucideIcons.dollar_sign,
                      size: 16,
                      color: Color(0xFF22C55E),
                    ),
                    title: Text(l10n.sessionCostLabel),
                    trailing: Text(
                      '\$${u.costUsd.toStringAsFixed(4)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF22C55E),
                      ),
                    ),
                  ),
                if (orLimits != null) ...[
                  const Divider(height: 16),
                  Text(
                    'OpenRouter (${orLimits.label})',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.spentTotalAndToday(
                      orLimits.usageUsd.toStringAsFixed(4),
                      orLimits.usageDailyUsd.toStringAsFixed(4),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                  if (orLimits.limitRemainingUsd != null)
                    Text(
                      l10n.remainingLimitLabel(
                        orLimits.limitRemainingUsd!.toStringAsFixed(2),
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFA78BFA),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (orLimits.freeDailyRemaining != null)
                    Text(
                      l10n.freeRequestsTodayLabel(
                        orLimits.freeDailyRemaining!,
                        orLimits.freeDailyLimit ?? 0,
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFA78BFA),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(l10n.close),
                  ),
                ),
              ],
            ),
          );
        },
      );
    }

    if (isNarrow) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (sheetCtx) => SafeArea(child: buildContent(sheetCtx)),
      );
    } else {
      await showDialog<void>(
        context: context,
        builder: (dialogCtx) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: buildContent(dialogCtx),
          ),
        ),
      );
    }
  }

  Widget _buildPendingEditsBanner(
    RoxumChatState chatState,
    Color surfaceColor,
    Color textColor,
    Color accentColor,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final currentSessionPaths = <String>{
      for (final t in chatState.currentSession.turns)
        for (final e in t.fileEdits) e.filePath,
    };
    final allEdits = chatState.pendingEdits.values.toList();
    final sessionEdits = allEdits
        .where((e) => currentSessionPaths.contains(e.filePath))
        .toList();
    final hasForeignEdits = sessionEdits.length < allEdits.length;
    final showScoped =
        hasForeignEdits && !_showAllPendingEdits && sessionEdits.isNotEmpty;
    final edits = showScoped ? sessionEdits : allEdits;
    final totalAdded = edits.fold<int>(0, (s, e) => s + e.addedLines);
    final totalRemoved = edits.fold<int>(0, (s, e) => s + e.removedLines);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accentColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () =>
                    setState(() => _pendingExpanded = !_pendingExpanded),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _pendingExpanded
                            ? Icons.expand_less
                            : Icons.expand_more,
                        size: 18,
                        color: textColor.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l10n.filesChangedCount(edits.length),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '+$totalAdded',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF22C55E),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '-$totalRemoved',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFFEF4444),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (hasForeignEdits) ...[
                        const SizedBox(width: 6),
                        if (sessionEdits.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: textColor.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'другой чат',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: textColor.withValues(alpha: 0.72),
                              ),
                            ),
                          )
                        else
                          InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: () => setState(
                              () =>
                                  _showAllPendingEdits = !_showAllPendingEdits,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                showScoped
                                    ? 'Этот чат (${sessionEdits.length}/${allEdits.length})'
                                    : 'Все (${allEdits.length})',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: accentColor,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () {
                      final notifier = ref.read(roxumChatProvider.notifier);
                      if (showScoped) {
                        for (final e in edits) {
                          notifier.undoEdit(e.filePath);
                        }
                      } else {
                        notifier.undoAllEdits();
                      }
                    },
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(0, 30),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: Text(
                      l10n.undoAction,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      final notifier = ref.read(roxumChatProvider.notifier);
                      if (showScoped) {
                        for (final e in edits) {
                          notifier.keepEdit(e.filePath);
                        }
                      } else {
                        notifier.keepAllEdits();
                      }
                    },
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(0, 30),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: Text(
                      l10n.acceptAction,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF22C55E),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (_pendingExpanded)
            ...edits.map((e) {
              return Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.basename(e.filePath),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: textColor.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '+${e.addedLines} -${e.removedLines}',
                      style: TextStyle(
                        fontSize: 11,
                        color: textColor.withValues(alpha: 0.55),
                      ),
                    ),
                    IconButton(
                      onPressed: () => ref
                          .read(roxumChatProvider.notifier)
                          .undoEdit(e.filePath),
                      icon: const Icon(
                        Icons.undo,
                        size: 15,
                        color: Color(0xFFEF4444),
                      ),
                      visualDensity: VisualDensity.compact,
                      tooltip: l10n.undoFileTooltip,
                    ),
                    IconButton(
                      onPressed: () => ref
                          .read(roxumChatProvider.notifier)
                          .keepEdit(e.filePath),
                      icon: const Icon(
                        Icons.check,
                        size: 15,
                        color: Color(0xFF22C55E),
                      ),
                      visualDensity: VisualDensity.compact,
                      tooltip: l10n.acceptFileTooltip,
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required BuildContext context,
    required RoxumChatState chatState,
    required List<RoxumModelOption> models,
    required String? activeFilePath,
    required Color textColor,
    required Color mutedColor,
    required Color surfaceColor,
    required Color accentColor,
  }) {
    final l10n = AppLocalizations.of(context)!;
    if (models.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.plug,
                    size: 28,
                    color: Colors.orangeAccent,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.connectAiProviderTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.connectAiProviderDesc,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: mutedColor,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () => showAiConnectionsSheet(context, ref),
                  icon: const Icon(LucideIcons.plug, size: 16),
                  label: Text(l10n.configureApiOpenRouterBtn),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final isAgent = chatState.chatMode == RoxumChatMode.agent;
    final isPlan = chatState.chatMode == RoxumChatMode.plan;
    const planAmber = Color(0xFFF59E0B);
    final heroColor = isPlan ? planAmber : accentColor;
    final activeFileName = activeFilePath != null
        ? p.basename(activeFilePath)
        : null;

    final List<({IconData icon, String title, String prompt})> quickCards;
    if (isPlan) {
      quickCards = [
        (
          icon: LucideIcons.compass,
          title: 'Спроектировать новую фичу с пошаговым планом',
          prompt: 'Изучи архитектуру проекта и составь детальный пошаговый план улучшения ключевого экрана или функции.',
        ),
        (
          icon: LucideIcons.folder_tree,
          title: 'Аудит архитектуры и план рефакторинга',
          prompt: 'Проанализируй структуру проекта, найди архитектурные узкие места и предложи пошаговый план рефакторинга.',
        ),
        (
          icon: LucideIcons.shield_alert,
          title: activeFileName != null
              ? 'Составить план оптимизации $activeFileName'
              : 'Составить план покрытия тестами и оптимизации',
          prompt: activeFileName != null
              ? 'Изучи $activeFileName и зависимости, составь пошаговый план оптимизации и тестов.'
              : 'Изучи ключевые модули и составь план покрытия unit/widget тестами.',
        ),
      ];
    } else if (isAgent) {
      quickCards = [
        if (activeFileName != null)
          (
            icon: LucideIcons.bug,
            title: 'Найти и исправить ошибки в $activeFileName',
            prompt:
                'Проверь ошибки и предупреждения в активном файле $activeFileName и исправь их.',
          )
        else
          (
            icon: LucideIcons.wrench,
            title: 'Проверить диагностику и исправить проблемы',
            prompt: 'Проверь диагностику проекта и исправь найденные ошибки компиляции или анализа.',
          ),
        (
          icon: LucideIcons.sparkles,
          title: activeFileName != null
              ? 'Отрефакторить и оптимизировать $activeFileName'
              : 'Найти TODO и узкие места производительности',
          prompt: activeFileName != null
              ? 'Улучши читаемость и производительность кода в $activeFileName.'
              : 'Найди TODO и возможные проблемы производительности в проекте.',
        ),
        (
          icon: LucideIcons.folder_tree,
          title: 'Разобрать архитектуру проекта',
          prompt: 'Изучи структуру проекта и кратко опиши основные модули.',
        ),
      ];
    } else {
      quickCards = [
        if (activeFileName != null)
          (
            icon: LucideIcons.file_search,
            title: 'Объяснить, как работает $activeFileName',
            prompt:
                'Объясни подробно логику и ключевые части файла $activeFileName.',
          )
        else
          (
            icon: LucideIcons.folder_tree,
            title: 'Объяснить структуру этого проекта',
            prompt: 'Объясни структуру и архитектуру этого проекта.',
          ),
        (
          icon: LucideIcons.shield_alert,
          title: activeFileName != null
              ? 'Найти потенциальные баги в $activeFileName'
              : 'Найти потенциальные баги и уязвимости',
          prompt: activeFileName != null
              ? 'Проверь $activeFileName на потенциальные баги, утечки и edge cases.'
              : 'Какие потенциальные ошибки и узкие места есть в текущем коде?',
        ),
        (
          icon: LucideIcons.lightbulb,
          title: 'Предложить улучшения и тесты',
          prompt: 'Предложи план рефакторинга и ключевые unit-тесты для текущего модуля.',
        ),
      ];
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: heroColor.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPlan
                        ? LucideIcons.compass
                        : (isAgent
                              ? LucideIcons.bot
                              : LucideIcons.message_circle),
                    size: 26,
                    color: heroColor,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isPlan
                    ? 'Roxum AI Plan · Архитектор'
                    : (isAgent ? 'Roxum AI Agent' : 'Roxum AI Ask'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isPlan
                    ? 'Режим только для чтения: агент изучит проект, составит пошаговый план и предложит кнопку «Утвердить и выполнить».'
                    : (isAgent
                          ? l10n.roxumAgentEmptyDesc
                          : l10n.roxumAskEmptyDesc),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, height: 1.4, color: mutedColor),
              ),
              const SizedBox(height: 16),
              for (final card in quickCards)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(11),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(11),
                      onTap: () {
                        _promptController.text = card.prompt;
                        _sendPrompt();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: textColor.withValues(alpha: 0.1),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(card.icon, size: 16, color: accentColor),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                card.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: textColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              LucideIcons.arrow_up_right,
                              size: 14,
                              color: mutedColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTurnItem({
    required BuildContext context,
    required int index,
    required RoxumConversationTurn turn,
    required bool isGeneratingThis,
    required double panelWidth,
    required Color textColor,
    required Color surfaceColor,
    required Color accentColor,
    required bool isDark,
  }) {
    final bubbleMaxWidth = (panelWidth * 0.85).clamp(200.0, 560.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── User Bubble ──
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onLongPress: () => _showUserBubbleActions(index, turn),
              child: Container(
                constraints: BoxConstraints(maxWidth: bubbleMaxWidth),
                padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.34),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (turn.attachmentNames.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (
                                    var i = 0;
                                    i < turn.attachmentNames.length;
                                    i++
                                  )
                                    Builder(
                                      builder: (_) {
                                        final name = turn.attachmentNames[i];
                                        final path =
                                            i < turn.attachmentPaths.length
                                            ? turn.attachmentPaths[i]
                                            : '';
                                        final ext = p
                                            .extension(name)
                                            .toLowerCase();
                                        final isImg = const [
                                          '.png',
                                          '.jpg',
                                          '.jpeg',
                                          '.webp',
                                          '.gif',
                                        ].contains(ext);
                                        final exists =
                                            isImg &&
                                            path.isNotEmpty &&
                                            File(path).existsSync();
                                        if (exists) {
                                          return GestureDetector(
                                            onTap: () =>
                                                _showImagePreviewDialog(
                                                  title: name,
                                                  filePath: path,
                                                ),
                                            child: Stack(
                                              children: [
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  child: Image.file(
                                                    File(path),
                                                    width: 84,
                                                    height: 84,
                                                    fit: BoxFit.cover,
                                                  ),
                                                ),
                                                Positioned(
                                                  left: 4,
                                                  right: 4,
                                                  bottom: 4,
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 4,
                                                          vertical: 1.5,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black
                                                          .withValues(
                                                            alpha: 0.62,
                                                          ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            5,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      name,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 9,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }
                                        return Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: textColor.withValues(
                                              alpha: 0.08,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                isImg
                                                    ? LucideIcons.image
                                                    : LucideIcons.paperclip,
                                                size: 11,
                                                color: accentColor,
                                              ),
                                              const SizedBox(width: 4),
                                              ConstrainedBox(
                                                constraints:
                                                    const BoxConstraints(
                                                      maxWidth: 150,
                                                    ),
                                                child: Text(
                                                  name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    color: textColor.withValues(
                                                      alpha: 0.85,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ),
                          SelectableText(
                            turn.userRequest,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 2),
                    SizedBox(
                      width: 26,
                      height: 26,
                      child: Builder(
                        builder: (ctx) {
                          final l10n = AppLocalizations.of(ctx)!;
                          return PopupMenuButton<String>(
                            tooltip: l10n.actionsTooltip,
                            padding: EdgeInsets.zero,
                            iconSize: 15,
                            icon: Icon(
                              LucideIcons.ellipsis_vertical,
                              size: 15,
                              color: textColor.withValues(alpha: 0.55),
                            ),
                            onSelected: (action) {
                              if (action == 'copy') {
                                Clipboard.setData(
                                  ClipboardData(text: turn.userRequest),
                                );
                              } else if (action == 'edit') {
                                setState(() => _editingTurnIndex = index);
                                _promptController.text = turn.userRequest;
                                _promptFocusNode.requestFocus();
                              } else if (action == 'retry') {
                                ref
                                    .read(roxumChatProvider.notifier)
                                    .sendPrompt(
                                      turn.userRequest,
                                      truncateFromIndex: index,
                                    );
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'copy',
                                child: Row(
                                  children: [
                                    const Icon(LucideIcons.copy, size: 15),
                                    const SizedBox(width: 8),
                                    Text(l10n.copyAction),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    const Icon(LucideIcons.pencil, size: 15),
                                    const SizedBox(width: 8),
                                    Text(l10n.editAction),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'retry',
                                child: Row(
                                  children: [
                                    const Icon(
                                      LucideIcons.refresh_cw,
                                      size: 15,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(l10n.retryAction),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          if (turn.timeline.isNotEmpty) ...[
            ..._buildChronologicalTimeline(
              turn: turn,
              isGeneratingThis: isGeneratingThis,
              surfaceColor: surfaceColor,
              textColor: textColor,
              accentColor: accentColor,
            ),
            if (turn.planItems.isNotEmpty)
              RoxumCollapsiblePlanCard(
                items: turn.planItems,
                isGenerating: isGeneratingThis,
                showApproveButton:
                    !isGeneratingThis &&
                    !ref.read(roxumChatProvider).isGenerating &&
                    index ==
                        ref
                                .read(roxumChatProvider)
                                .currentSession
                                .turns
                                .length -
                            1 &&
                    turn.fileEdits.isEmpty &&
                    turn.planItems.any((e) => e.status != 'completed'),
                onApprove: () => ref
                    .read(roxumChatProvider.notifier)
                    .approveAndExecutePlan(turn),
                onAdjust: () {
                  const prefix = 'Скорректируй план: ';
                  _promptController.value = const TextEditingValue(
                    text: prefix,
                    selection: TextSelection.collapsed(offset: prefix.length),
                  );
                  _promptFocusNode.requestFocus();
                },
                surfaceColor: surfaceColor,
                textColor: textColor,
                accentColor: accentColor,
              ),
            if (isGeneratingThis)
              _buildGeneratingIndicator(
                isToolRunning: turn.toolCalls.any((t) => t.isRunning),
                surfaceColor: surfaceColor,
                textColor: textColor,
              )
            else if (turn.aiResponse.isNotEmpty)
              _buildTurnFooter(index, turn, textColor),
          ] else ...[
            // ── Legacy / persisted turn rendering ──
            if (turn.reasoningText.isNotEmpty)
              RoxumThinkingCard(
                reasoningText: turn.reasoningText,
                durationMs: turn.thinkingDurationMs,
                isStreaming: isGeneratingThis && turn.aiResponse.isEmpty,
                surfaceColor: surfaceColor,
                textColor: textColor,
              ),
            if (turn.toolCalls.isNotEmpty)
              RoxumAgentTimeline(
                toolCalls: turn.toolCalls,
                surfaceColor: surfaceColor,
                textColor: textColor,
                onOpenFile: (fp) =>
                    ref.read(editorProvider.notifier).openFile(fp),
              ),
            if (turn.fileEdits.isNotEmpty)
              ...turn.fileEdits.map(
                (edit) => _buildDiffCard(edit, surfaceColor, textColor),
              ),
            if (isGeneratingThis && turn.aiResponse.isEmpty)
              _buildGeneratingIndicator(
                isToolRunning: turn.toolCalls.any((t) => t.isRunning),
                surfaceColor: surfaceColor,
                textColor: textColor,
              )
            else if (turn.aiResponse.isNotEmpty) ...[
              _buildAssistantTextCard(
                text: turn.aiResponse,
                isError: turn.isError,
                surfaceColor: surfaceColor,
                textColor: textColor,
                accentColor: accentColor,
              ),
              if (turn.planItems.isNotEmpty)
                RoxumCollapsiblePlanCard(
                  items: turn.planItems,
                  isGenerating: isGeneratingThis,
                  showApproveButton:
                      !isGeneratingThis &&
                      !ref.read(roxumChatProvider).isGenerating &&
                      index ==
                          ref
                                  .read(roxumChatProvider)
                                  .currentSession
                                  .turns
                                  .length -
                              1 &&
                      turn.fileEdits.isEmpty &&
                      turn.planItems.any((e) => e.status != 'completed'),
                  onApprove: () => ref
                      .read(roxumChatProvider.notifier)
                      .approveAndExecutePlan(turn),
                  onAdjust: () {
                    const prefix = 'Скорректируй план: ';
                    _promptController.value = const TextEditingValue(
                      text: prefix,
                      selection: TextSelection.collapsed(offset: prefix.length),
                    );
                    _promptFocusNode.requestFocus();
                  },
                  surfaceColor: surfaceColor,
                  textColor: textColor,
                  accentColor: accentColor,
                ),
              _buildTurnFooter(index, turn, textColor),
            ],
          ],
        ],
      ),
    );
  }

  List<Widget> _buildChronologicalTimeline({
    required RoxumConversationTurn turn,
    required bool isGeneratingThis,
    required Color surfaceColor,
    required Color textColor,
    required Color accentColor,
  }) {
    final widgets = <Widget>[];
    final items = turn.timeline;

    // Final-text item: the last non-empty text item with a visible body,
    // rendered as the emphasized answer card. Intermediate per-step
    // narration is NOT dropped anymore (it used to vanish the moment the
    // next step started, which read as "the answer disappeared before the
    // command"); it renders chronologically as compact narration instead.
    var lastTextIndex = -1;
    for (var i = items.length - 1; i >= 0; i--) {
      final item = items[i];
      if (item.kind == RoxumTimelineKind.text &&
          item.id != 'mcp_availability' &&
          InlineToolCalls.strip(item.text).trim().isNotEmpty) {
        lastTextIndex = i;
        break;
      }
    }

    // One merged thinking card, anchored at the first reasoning item.
    // Per-step cards repeated "Thinking · 2s" on every step and buried the
    // actual tool calls.
    final reasoningItems = items
        .where(
          (e) =>
              e.kind == RoxumTimelineKind.reasoning && e.text.trim().isNotEmpty,
        )
        .toList();
    final firstReasoningIndex = reasoningItems.isEmpty
        ? -1
        : items.indexOf(reasoningItems.first);
    final mergedReasoningText = reasoningItems
        .map((e) => e.text.trim())
        .join('\n\n');
    final summedReasoningMs = reasoningItems.fold<int>(
      0,
      (s, e) => s + e.durationMs,
    );

    final mcpServerNames = <String, String>{
      for (final conn in ref.read(mcpConnectionsProvider).values)
        conn.server.id: conn.server.name,
    };

    final toolBuffer = <RoxumToolCallRecord>[];
    void flushTools() {
      if (toolBuffer.isEmpty) return;
      widgets.add(
        RoxumAgentTimeline(
          toolCalls: List.of(toolBuffer),
          surfaceColor: surfaceColor,
          textColor: textColor,
          onOpenFile: (fp) => ref.read(editorProvider.notifier).openFile(fp),
        ),
      );
      toolBuffer.clear();
    }

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      switch (item.kind) {
        case RoxumTimelineKind.reasoning:
          flushTools();
          if (i == firstReasoningIndex) {
            widgets.add(
              RoxumThinkingCard(
                reasoningText: mergedReasoningText,
                durationMs: summedReasoningMs > 0
                    ? summedReasoningMs
                    : turn.thinkingDurationMs,
                isStreaming:
                    isGeneratingThis &&
                    items.isNotEmpty &&
                    items.last.kind == RoxumTimelineKind.reasoning,
                surfaceColor: surfaceColor,
                textColor: textColor,
              ),
            );
          }
        case RoxumTimelineKind.toolCall:
          final call = item.toolCall;
          if (call != null) {
            if (isMcpServerCall(call.name)) {
              flushTools();
              widgets.add(
                RoxumMcpCallCard(
                  record: call,
                  serverNamesById: mcpServerNames,
                  surfaceColor: surfaceColor,
                  textColor: textColor,
                ),
              );
            } else if (isWebToolName(call.name)) {
              flushTools();
              widgets.add(
                RoxumWebCallCard(
                  record: call,
                  surfaceColor: surfaceColor,
                  textColor: textColor,
                ),
              );
            } else if (isUiPreviewToolName(call.name)) {
              flushTools();
              widgets.add(
                RoxumUiPreviewCard(
                  record: call,
                  surfaceColor: surfaceColor,
                  textColor: textColor,
                ),
              );
            } else if (call.name == 'askUser' ||
                call.name == 'renderInteractiveUi' ||
                call.output.contains('[ASK_USER_CARD:') ||
                call.output.contains('[GENUI_SURFACE:')) {
              flushTools();
              final payloads = RoxumGenUiPayload.extractFromText(call.output);
              if (payloads.isEmpty) {
                toolBuffer.add(call);
              } else {
                for (final payload in payloads) {
                  widgets.add(
                    RoxumGenUiSurface(
                      payload: payload,
                      onSubmitResponse: _submitGenUiReply,
                    ),
                  );
                }
              }
            } else {
              toolBuffer.add(call);
            }
          }
        case RoxumTimelineKind.fileEdit:
          flushTools();
          final edit = item.fileEdit;
          if (edit != null) {
            widgets.add(_buildDiffCard(edit, surfaceColor, textColor));
          }
        case RoxumTimelineKind.text:
          flushTools();
          if (item.id == 'mcp_availability') break;
          final rawVisible = InlineToolCalls.strip(item.text);
          final embeddedSurfaces = RoxumGenUiPayload.extractFromText(
            rawVisible,
          );
          final visible = embeddedSurfaces.isEmpty
              ? rawVisible
              : RoxumGenUiPayload.stripMarkers(rawVisible);
          if (visible.trim().isNotEmpty) {
            if (i != lastTextIndex) {
              // Intermediate narration: stays visible in chronological order
              // (compact, muted, left rail) instead of disappearing when the
              // next step/tool starts.
              widgets.add(_buildNarrationText(visible, textColor, accentColor));
            } else {
              widgets.add(
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: _buildAssistantTextCard(
                    text: visible,
                    isError: turn.isError && i == items.length - 1,
                    surfaceColor: surfaceColor,
                    textColor: textColor,
                    accentColor: accentColor,
                  ),
                ),
              );
            }
          }
          for (final payload in embeddedSurfaces) {
            widgets.add(
              RoxumGenUiSurface(
                payload: payload,
                onSubmitResponse: _submitGenUiReply,
              ),
            );
          }
      }
    }
    flushTools();
    return widgets;
  }

  Widget _buildDiffCard(
    RoxumPendingEdit edit,
    Color surfaceColor,
    Color textColor,
  ) {
    final pendingMap = ref.read(roxumChatProvider).pendingEdits;
    final isPending = pendingMap.containsKey(edit.filePath);
    final liveEdit = pendingMap[edit.filePath] ?? edit;
    return RoxumFileDiffCard(
      edit: liveEdit,
      isPending: isPending,
      surfaceColor: surfaceColor,
      textColor: textColor,
      onOpenFile: () =>
          ref.read(editorProvider.notifier).openFile(edit.filePath),
      onKeep: () =>
          ref.read(roxumChatProvider.notifier).keepEdit(edit.filePath),
      onUndo: () =>
          ref.read(roxumChatProvider.notifier).undoEdit(edit.filePath),
      onRevertHunk: isPending
          ? (hunk) async {
              final ok = await ref
                  .read(roxumChatProvider.notifier)
                  .revertFileHunk(edit.filePath, hunk);
              if (ok) {
                _showCompactToast('Блок ${hunk.rangeLabel} откачен');
              }
            }
          : null,
      onDiscussHunk: (hunk) {
        final name = p.basename(edit.filePath);
        final prefix = 'По файлу `$name` (${hunk.rangeLabel}): ';
        _promptController.value = TextEditingValue(
          text: prefix,
          selection: TextSelection.collapsed(offset: prefix.length),
        );
        _promptFocusNode.requestFocus();
      },
    );
  }

  Widget _buildGeneratingIndicator({
    required bool isToolRunning,
    required Color surfaceColor,
    required Color textColor,
  }) {
    final status = ref.read(roxumChatProvider).statusLine;
    final baseLabel =
        (status == null || status.isEmpty || status.startsWith('Thinking'))
        ? (isToolRunning ? 'Выполняю…' : 'Думаю…')
        : status;
    final usage = ref.read(roxumChatProvider).sessionUsage;
    final ctxTokens = usage.lastContextTokens > 0
        ? usage.lastContextTokens
        : usage.totalTokens;
    final tokenLabel = ctxTokens > 0
        ? RoxumModelOption.formatTokenCount(ctxTokens)
        : null;

    final lower = baseLabel.toLowerCase();
    final isMcp = baseLabel.startsWith('MCP');
    final isWeb =
        baseLabel.startsWith('Ищу в интернете') ||
        baseLabel.startsWith('Читаю страницу') ||
        baseLabel.startsWith('Загружаю веб-страницу');
    final isPreview = baseLabel.startsWith('Рендерю превью');
    final isSymbol =
        baseLabel.startsWith('Ищу символ') ||
        baseLabel.startsWith('Ищу ссылки');
    final isSubagent = baseLabel.startsWith('Подагент');
    final isPlan = baseLabel.startsWith('План:');
    final isDiag =
        lower.contains('диагностик') || lower.contains('zero-error');
    final isCmd =
        lower.contains('команд') ||
        lower.contains('терминал') ||
        lower.contains('выполн');

    final IconData statusIcon = isMcp
        ? LucideIcons.plug
        : (isWeb
              ? LucideIcons.globe
              : (isPreview
                    ? LucideIcons.eye
                    : (isSymbol
                          ? LucideIcons.compass
                          : (isSubagent
                                ? LucideIcons.bot
                                : (isPlan
                                      ? LucideIcons.list_checks
                                      : (isDiag
                                            ? LucideIcons.activity
                                            : (isCmd
                                                  ? LucideIcons.terminal
                                                  : LucideIcons.sparkles)))))));

    final Color statusColor = isMcp || isSubagent
        ? const Color(0xFF8B5CF6)
        : (isWeb || isSymbol
              ? const Color(0xFF0EA5E9)
              : (isPreview
                    ? const Color(0xFFEC4899)
                    : (isPlan
                          ? const Color(0xFFF59E0B)
                          : (isDiag
                                ? const Color(0xFF22C55E)
                                : (isCmd
                                      ? const Color(0xFF38BDF8)
                                      : const Color(0xFF60A5FA))))));

    return _LiveAgentStatusPill(
      label: baseLabel,
      tokenLabel: tokenLabel,
      icon: statusIcon,
      accentColor: statusColor,
      surfaceColor: surfaceColor,
      textColor: textColor,
      isToolRunning: isToolRunning,
    );
  }

  /// Compact in-flight narration for intermediate steps: visible in place,
  /// visually lighter than the final answer card.
  Widget _buildNarrationText(String text, Color textColor, Color accentColor) {
    return Container(
      margin: const EdgeInsets.only(left: 2, top: 3, bottom: 5),
      padding: const EdgeInsets.only(left: 10, right: 6, top: 2, bottom: 2),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            color: accentColor.withValues(alpha: 0.35),
            width: 2,
          ),
        ),
      ),
      child: GptMarkdown(
        text,
        style: TextStyle(
          color: textColor.withValues(alpha: 0.78),
          fontSize: 13,
          height: 1.45,
        ),
      ),
    );
  }

  Widget _buildAssistantTextCard({
    required String text,
    required bool isError,
    required Color surfaceColor,
    required Color textColor,
    required Color accentColor,
  }) {
    final isDark =
        ThemeData.estimateBrightnessForColor(surfaceColor) == Brightness.dark;
    final inlineAccent = accentColor;
    Widget buildMarkdown(String chunk) => GptMarkdown(
      chunk,
      style: TextStyle(
        color: isError ? Colors.redAccent : textColor,
        fontSize: 14.5,
        height: 1.55,
      ),
      styleSheet: GptMarkdownStyleSheet(
        heading: HeadingStyle(
          textStyle: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w700,
            fontSize: 16,
            height: 1.3,
          ),
          showDivider: false,
        ),
        inlineCode: InlineCodeStyle(
          color: isDark
              ? (Color.lerp(inlineAccent, textColor, 0.28) ?? inlineAccent)
              : inlineAccent,
          backgroundColor: inlineAccent.withValues(alpha: isDark ? 0.10 : 0.08),
          borderColor: inlineAccent.withValues(alpha: isDark ? 0.18 : 0.15),
        ),
        table: TableStyle(
          headerBackground: isDark
              ? Colors.white.withValues(alpha: 0.09)
              : Colors.black.withValues(alpha: 0.06),
          headerTextStyle: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
          borderColor: textColor.withValues(alpha: 0.18),
          rowStripeColor: textColor.withValues(alpha: 0.03),
          overflow: TableOverflow.wrap,
        ),
        hr: HrStyle(color: textColor.withValues(alpha: 0.14), thickness: 1),
        link: LinkStyle(color: inlineAccent),
      ),
      codeBuilder: (ctx, name, code, closed) {
        final isShell = _isShellCommandBlock(name, code);
        final ed = ref.read(editorProvider);
        final activeFile =
            (ed.openFiles.isNotEmpty &&
                ed.activeTabIndex >= 0 &&
                ed.activeTabIndex < ed.openFiles.length)
            ? ed.openFiles[ed.activeTabIndex]
            : null;
        return RoxumCodeBlockCard(
          code: code,
          language: name,
          isTerminalCommand: isShell,
          surfaceColor: surfaceColor,
          textColor: textColor,
          onRunInTerminal: isShell
              ? () {
                  final cleaned = code
                      .split('\n')
                      .map((l) => l.trim())
                      .where((l) => l.isNotEmpty && !l.startsWith('#'))
                      .map((l) => l.startsWith(r'$ ') ? l.substring(2) : l)
                      .join(' && ');
                  if (cleaned.isEmpty) return;
                  final panel = ref.read(panelProvider.notifier);
                  panel.selectTab(PanelTab.terminal);
                  panel.openPanel();
                  ref.read(terminalTabsProvider.notifier).sendCommand(cleaned);
                }
              : null,
          onInsertIntoEditor: (!isShell)
              ? () => _applyCodeBlockToTargetFile(code, activeFile)
              : null,
        );
      },
    );

    final markdown = IncrementalMarkdown(
      text: text,
      styleKey: Object.hash(textColor, accentColor, isError, isDark),
      builder: buildMarkdown,
    );

    if (isError) {
      // Long provider errors (e.g. key_ip_locked essays) used to fill the
      // whole chat. Collapse them to a preview; tap expands the full text.
      final firstLine = text.trim().split('\n').first;
      final preview = firstLine.length > 140
          ? '${firstLine.substring(0, 140)}…'
          : firstLine;
      return Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.35)),
        ),
        child: text.length <= 300
            ? markdown
            : ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(top: 8),
                iconColor: Colors.redAccent,
                collapsedIconColor: Colors.redAccent.withValues(alpha: 0.7),
                title: Text(
                  preview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: Colors.redAccent,
                  ),
                ),
                subtitle: Text(
                  'Нажмите, чтобы раскрыть ошибку полностью',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.redAccent.withValues(alpha: 0.65),
                  ),
                ),
                children: [markdown],
              ),
      );
    }

    // Final answer: editorial clean tonal surface with soft hairline border.
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      decoration: BoxDecoration(
        color: isDark
            ? (Color.lerp(surfaceColor, Colors.white, 0.02) ?? surfaceColor)
                  .withValues(alpha: 0.72)
            : surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: textColor.withValues(alpha: isDark ? 0.09 : 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.045),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: markdown,
    );
  }

  bool _isShellCommandBlock(String lang, String code) {
    final l = lang.trim().toLowerCase();
    if (const {
      'bash',
      'sh',
      'zsh',
      'shell',
      'console',
      'terminal',
      'cmd',
      'powershell',
    }.contains(l)) {
      return true;
    }
    if (l.isNotEmpty) return false;
    final firstLine = code
        .split('\n')
        .map((e) => e.trim())
        .firstWhere((e) => e.isNotEmpty, orElse: () => '');
    const prefixes = [
      r'$ ',
      'flutter ',
      'dart ',
      'git ',
      'npm ',
      'pnpm ',
      'yarn ',
      'cd ',
      'ls ',
      'mkdir ',
      'rm ',
      'python ',
      'pip ',
      'cargo ',
      'adb ',
    ];
    return prefixes.any(firstLine.startsWith);
  }

  Future<void> _applyCodeBlockToTargetFile(
    String code,
    EditorFile? activeFile,
  ) async {
    final workspace = ref.read(workspaceProvider).currentPath ?? '';
    final lines = code.split('\n');
    EditorFile? target = activeFile;
    var payload = code;

    if (lines.isNotEmpty && workspace.isNotEmpty) {
      final first = lines.first.trim();
      final match = RegExp(
        r'^(?://|#|--|/\*)\s*(?:file:\s*)?([^\s*]+?\.[a-zA-Z0-9]+)',
      ).firstMatch(first);
      if (match != null) {
        final rel = match.group(1)!;
        final candidatePath = p.isAbsolute(rel) ? rel : p.join(workspace, rel);
        if (File(candidatePath).existsSync()) {
          await ref.read(editorProvider.notifier).openFile(candidatePath);
          final ed = ref.read(editorProvider);
          final openedIdx = ed.openFiles.indexWhere(
            (f) => f.path == candidatePath,
          );
          if (openedIdx >= 0) {
            target = ed.openFiles[openedIdx];
            payload = lines.skip(1).join('\n').trimLeft();
          }
        }
      }
    }

    if (target == null) return;
    final ctrl = target.controller;
    final hasSelection = !ctrl.selection.isCollapsed;
    final looksLikeFullFile =
        !hasSelection &&
        lines.length >= 12 &&
        (payload.trimLeft().startsWith('import ') ||
            payload.trimLeft().startsWith('library ') ||
            payload.trimLeft().startsWith('<!DOCTYPE'));

    if (looksLikeFullFile) {
      ctrl.replaceAllText(payload);
    } else {
      ctrl.replaceSelection(payload);
    }

    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.appliedToFile(p.basename(target.path))),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildTurnFooter(
    int index,
    RoxumConversationTurn turn,
    Color textColor,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final hitStepLimit =
        turn.aiResponse.contains('Достигнут лимит шагов') ||
        turn.aiResponse.contains('Step limit reached');
    final canUndoTurn = ref.read(roxumChatProvider.notifier).canUndoTurn(turn);
    final muted = textColor.withValues(alpha: 0.58);
    final isExpandedStats = _expandedFooterTurnIds.contains(turn.id);
    final u = turn.usage;
    String fmt(int v) => RoxumModelOption.formatTokenCount(v);
    final cachePct = u.promptTokens > 0 && u.cachedTokens > 0
        ? (u.cachedTokens * 100 / u.promptTokens).clamp(0, 100).round()
        : 0;
    final compactStatLabel = <String>[
      if (u.lastContextTokens > 0)
        fmt(u.lastContextTokens)
      else if (u.totalTokens > 0)
        fmt(u.totalTokens),
      if (cachePct > 0) '⚡$cachePct%',
      if (u.costUsd > 0) '\$${u.costUsd.toStringAsFixed(4)}',
    ].join(' · ');

    Widget actionPill({
      required String tooltip,
      required IconData icon,
      required VoidCallback onTap,
      String? label,
    }) => Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          height: 28,
          padding: EdgeInsets.symmetric(horizontal: label != null ? 8 : 7),
          decoration: BoxDecoration(
            color: textColor.withValues(alpha: 0.045),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: textColor.withValues(alpha: 0.07)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13.5, color: muted),
              if (label != null) ...[
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: muted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 4, left: 4, right: 4, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hitStepLimit)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: FilledButton.tonalIcon(
                onPressed: () {
                  ref
                      .read(roxumChatProvider.notifier)
                      .sendPrompt(l10n.continueExecutionPrompt);
                },
                icon: const Icon(Icons.play_arrow_rounded, size: 16),
                label: Text(
                  l10n.continueExecutionBtn,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          Row(
            children: [
              if (compactStatLabel.isNotEmpty)
                InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => setState(() {
                    if (!_expandedFooterTurnIds.remove(turn.id)) {
                      _expandedFooterTurnIds.add(turn.id);
                    }
                  }),
                  child: Container(
                    height: 26,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: textColor.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          compactStatLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: textColor.withValues(alpha: 0.50),
                          ),
                        ),
                        const SizedBox(width: 3),
                        Icon(
                          LucideIcons.chevron_down,
                          size: 11,
                          color: textColor.withValues(alpha: 0.38),
                        ),
                      ],
                    ),
                  ),
                ),
              const Spacer(),
              if (canUndoTurn) ...[
                actionPill(
                  tooltip: 'Откатить правки хода',
                  icon: Icons.undo_rounded,
                  label: 'Откатить',
                  onTap: () async {
                    final count = await ref
                        .read(roxumChatProvider.notifier)
                        .undoTurnEdits(turn);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          count > 0
                              ? 'Откачены правки хода (файлов: $count)'
                              : 'Нет правок для отката',
                        ),
                        action: count > 0
                            ? SnackBarAction(
                                label: 'Запомнить правило',
                                onPressed: () => _showLearnRuleDialog(
                                  prefill: turn.userRequest.length <= 160
                                      ? 'Не делай так при задаче: ${turn.userRequest}'
                                      : null,
                                ),
                              )
                            : null,
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 5),
              ],
              actionPill(
                tooltip: 'Запомнить правило (/learn)',
                icon: LucideIcons.brain,
                onTap: () => _showLearnRuleDialog(
                  prefill: turn.userRequest.length <= 160
                      ? turn.userRequest
                      : null,
                ),
              ),
              const SizedBox(width: 5),
              actionPill(
                tooltip: l10n.retryResponseTooltip,
                icon: LucideIcons.refresh_cw,
                onTap: () {
                  unawaited(
                    ref.read(roxumChatProvider.notifier).retryTurn(index, turn),
                  );
                },
              ),
              const SizedBox(width: 5),
              actionPill(
                tooltip: l10n.copyResponseTooltip,
                icon: LucideIcons.copy,
                onTap: () {
                  final transcript = StringBuffer();
                  for (final item in turn.timeline) {
                    switch (item.kind) {
                      case RoxumTimelineKind.text:
                        final t = item.text.trim();
                        if (t.isNotEmpty) transcript.writeln(t);
                      case RoxumTimelineKind.toolCall:
                        final call = item.toolCall;
                        if (call != null) {
                          transcript.writeln('> ${call.name}');
                          if (call.output.trim().isNotEmpty) {
                            final out = call.output.length > 2000
                                ? call.output.substring(0, 2000)
                                : call.output;
                            transcript.writeln(out);
                          }
                        }
                      case RoxumTimelineKind.reasoning:
                      case RoxumTimelineKind.fileEdit:
                        break;
                    }
                  }
                  Clipboard.setData(
                    ClipboardData(
                      text: transcript.isNotEmpty
                          ? transcript.toString().trim()
                          : turn.aiResponse,
                    ),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(l10n.responseCopied),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                },
              ),
            ],
          ),
          if (isExpandedStats && u.totalTokens > 0)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: textColor.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: textColor.withValues(alpha: 0.07)),
              ),
              child: Text(
                [
                  if (u.lastContextTokens > 0)
                    'окно ${fmt(u.lastContextTokens)}',
                  '↓${fmt(u.promptTokens)}',
                  if (u.cachedTokens > 0)
                    '⚡${fmt(u.cachedTokens)} ($cachePct% кэш)',
                  '↑${fmt(u.completionTokens)}',
                  if (u.reasoningTokens > 0) '🧠${fmt(u.reasoningTokens)}',
                  if (u.estimatedSystemTokens > 0)
                    'система ${fmt(u.estimatedSystemTokens)}',
                  if (u.estimatedToolsTokens > 0)
                    'инстр. ${fmt(u.estimatedToolsTokens)}',
                  if (u.estimatedHistoryTokens > 0)
                    'ист. ${fmt(u.estimatedHistoryTokens)}',
                ].join(' · '),
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.4,
                  color: textColor.withValues(alpha: 0.55),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showUserBubbleActions(
    int index,
    RoxumConversationTurn turn,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.copy_outlined),
                title: Text(l10n.copyAction),
                onTap: () => Navigator.of(sheetContext).pop('copy'),
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(l10n.editAndSendAction),
                onTap: () => Navigator.of(sheetContext).pop('edit'),
              ),
              ListTile(
                leading: const Icon(Icons.refresh_outlined),
                title: Text(l10n.retryRequestAction),
                onTap: () => Navigator.of(sheetContext).pop('retry'),
              ),
            ],
          ),
        );
      },
    );

    if (!mounted || action == null) return;
    if (action == 'copy') {
      Clipboard.setData(ClipboardData(text: turn.userRequest));
    } else if (action == 'edit') {
      setState(() => _editingTurnIndex = index);
      _promptController.text = turn.userRequest;
    } else if (action == 'retry') {
      ref
          .read(roxumChatProvider.notifier)
          .sendPrompt(turn.userRequest, truncateFromIndex: index);
    }
  }

  Future<void> _showHistoryDialog(
    BuildContext context,
    RoxumChatState chatState,
    Color accentColor,
  ) async {
    final isNarrow = MediaQuery.sizeOf(context).width < 600;

    Widget buildBody(BuildContext modalCtx) {
      return Consumer(
        builder: (ctx, modalRef, _) {
          final l10n = AppLocalizations.of(ctx)!;
          final liveState = modalRef.watch(roxumChatProvider);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
                child: Row(
                  children: [
                    Icon(LucideIcons.history, size: 18, color: accentColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.chatHistoryTitle,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        modalRef
                            .read(roxumChatProvider.notifier)
                            .createNewSession();
                        Navigator.of(modalCtx).pop();
                      },
                      icon: const Icon(LucideIcons.square_pen, size: 17),
                      tooltip: l10n.newChatTooltip,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: liveState.sessions.length,
                  itemBuilder: (_, i) {
                    final s = liveState.sessions[i];
                    final isCurrent = s.id == liveState.currentSessionId;
                    return ListTile(
                      dense: true,
                      selected: isCurrent,
                      leading: Icon(
                        isCurrent
                            ? LucideIcons.message_square_dot
                            : LucideIcons.message_square,
                        size: 16,
                        color: isCurrent ? accentColor : null,
                      ),
                      title: Text(
                        s.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        l10n.messagesCountSubtitle(s.turns.length),
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: IconButton(
                        icon: const Icon(LucideIcons.trash_2, size: 16),
                        tooltip: l10n.deleteChatTooltip,
                        onPressed: () {
                          modalRef
                              .read(roxumChatProvider.notifier)
                              .deleteSession(s.id);
                        },
                      ),
                      onTap: () {
                        modalRef
                            .read(roxumChatProvider.notifier)
                            .switchSession(s.id);
                        Navigator.of(modalCtx).pop();
                      },
                    );
                  },
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(modalCtx).pop(),
                    child: const Text('Закрыть'),
                  ),
                ),
              ),
            ],
          );
        },
      );
    }

    if (isNarrow) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (sheetCtx) {
          final maxHeight = MediaQuery.sizeOf(sheetCtx).height * 0.72;
          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: SafeArea(child: buildBody(sheetCtx)),
          );
        },
      );
    } else {
      await showDialog<void>(
        context: context,
        builder: (dialogCtx) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400, maxHeight: 460),
            child: buildBody(dialogCtx),
          ),
        ),
      );
    }
  }

  Future<void> _showMcpServersDialog(
    BuildContext context,
    Color accentColor,
  ) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const McpCenterScreen()));
  }

  Future<void> _showComposerMenu({
    required List<RoxumModelOption> models,
    required RoxumModelOption selectedModel,
    required Color textColor,
    required Color mutedColor,
    required Color accentColor,
    required Color surfaceColor,
    required bool isDark,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: surfaceColor,
      builder: (sheetCtx) {
        final height = MediaQuery.sizeOf(sheetCtx).height;
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: height * 0.62),
            child: _ComposerMenuCard(
              models: models,
              selectedId: selectedModel.id,
              textColor: textColor,
              mutedColor: mutedColor,
              accentColor: accentColor,
              surfaceColor: surfaceColor,
              isDark: isDark,
            ),
          ),
        );
      },
    );
  }
}

/// Brand logo avatar for a model (official cached PNG with crisp vector fallback).
Widget _modelAvatar(
  RoxumModelOption model, {
  double size = 22,
  bool showProviderBadge = false,
}) {
  return AiModelIcon(
    model: model,
    size: size,
    showProviderBadge: showProviderBadge,
  );
}

/// Shared capability chip strip rendered in the model picker, root model menu,
/// and usage telemetry sheet (context window, Code, Vision, Audio, Video,
/// Files, Thinking, Tools, Image/Video gen, Free / Price).
Widget _buildModelCapabilityBadges(
  RoxumModelOption m,
  Color accentColor, {
  bool compact = false,
}) {
  Widget badge(IconData icon, String label, Color color) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: compact ? 4.5 : 5.5,
      vertical: compact ? 1.5 : 2,
    ),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.13),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: compact ? 9.5 : 10, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: compact ? 9.5 : 10,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    ),
  );

  final priceLabel = m.formattedPriceLabel;
  return Wrap(
    spacing: 4,
    runSpacing: 3,
    children: [
      badge(
        LucideIcons.database,
        RoxumModelOption.formatTokenCount(m.contextWindowTokens),
        accentColor,
      ),
      if (m.supportsCoding)
        badge(LucideIcons.code, 'Code', const Color(0xFF10B981)),
      if (m.supportsVision)
        badge(LucideIcons.eye, 'Vision', const Color(0xFF38BDF8)),
      if (m.supportsReasoning)
        badge(LucideIcons.brain, 'Thinking', const Color(0xFFA78BFA)),
      if (m.supportsTools)
        badge(LucideIcons.wrench, 'Tools', const Color(0xFF22C55E)),
      if (m.supportsFiles)
        badge(LucideIcons.file_text, 'Files', const Color(0xFF60A5FA)),
      if (m.supportsAudio)
        badge(LucideIcons.audio_lines, 'Audio', const Color(0xFF14B8A6)),
      if (m.supportsVideo)
        badge(LucideIcons.film, 'Video', const Color(0xFFFB923C)),
      if (m.supportsImageGen)
        badge(LucideIcons.image, 'Img Gen', const Color(0xFFF472B6)),
      if (m.supportsVideoGen)
        badge(LucideIcons.video, 'Vid Gen', const Color(0xFFF97316)),
      if (priceLabel != null)
        badge(
          m.effectiveIsFree ? LucideIcons.sparkles : LucideIcons.coins,
          priceLabel,
          m.effectiveIsFree ? const Color(0xFF34D399) : const Color(0xFFF59E0B),
        ),
    ],
  );
}

class _ComposerMenuCard extends ConsumerStatefulWidget {
  final List<RoxumModelOption> models;
  final String selectedId;
  final Color textColor;
  final Color mutedColor;
  final Color accentColor;
  final Color surfaceColor;
  final bool isDark;

  const _ComposerMenuCard({
    required this.models,
    required this.selectedId,
    required this.textColor,
    required this.mutedColor,
    required this.accentColor,
    required this.surfaceColor,
    required this.isDark,
  });

  @override
  ConsumerState<_ComposerMenuCard> createState() => _ComposerMenuCardState();
}

class _ComposerMenuCardState extends ConsumerState<_ComposerMenuCard> {
  /// 0 — модель и мышление, 1 — список моделей, 2 — мышление.
  int _page = 0;
  String _query = '';

  /// Selected provider filter on page 1 (`null` = show all providers).
  String? _selectedProvider;

  static const _efforts = ['auto', 'off', 'low', 'medium', 'high'];

  String _effortTitle(String value) => switch (value) {
    'off' => 'Выкл',
    'low' => 'Низкое',
    'medium' => 'Среднее',
    'high' => 'Высокое',
    _ => 'По умолчанию',
  };

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final chat = ref.watch(roxumChatProvider);
    final models = ref
        .read(roxumChatProvider.notifier)
        .availableModels(settings);
    final shown = models.isEmpty ? widget.models : models;
    final selected = shown.cast<RoxumModelOption?>().firstWhere(
      (m) => m!.id == (chat.selectedModelId ?? widget.selectedId),
      orElse: () => shown.isEmpty ? null : shown.first,
    );
    final connection = AiConnection.findForModelInSettings(
      selected?.id,
      settings,
    );
    final effort = connection?.effort ?? chat.thinkingEffort;
    final line = widget.textColor.withValues(alpha: 0.1);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: switch (_page) {
          1 => _modelPage(shown, selected?.id, line, chat.isRefreshingModels),
          2 => _effortPage(effort, selected?.id, line),
          _ => _rootPage(selected, effort, line),
        },
      ),
    );
  }

  Widget _rootPage(RoxumModelOption? selected, String effort, Color line) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (selected != null)
              AiModelIcon(model: selected, size: 22, showProviderBadge: true)
            else
              Icon(LucideIcons.sparkles, size: 18, color: widget.accentColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Модель и мышление',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: widget.textColor,
                ),
              ),
            ),
          ],
        ),
        if (selected != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: _buildModelCapabilityBadges(
              selected,
              widget.accentColor,
              compact: true,
            ),
          ),
        ],
        Divider(height: 16, color: line),
        _navRow(
          label: 'Провайдер',
          value: selected?.provider ?? 'Все',
          leading: selected == null
              ? null
              : AiProviderIcon(
                  provider: selected.provider,
                  url: selected.url,
                  size: 18,
                ),
          onTap: () => setState(() {
            _selectedProvider = null;
            _page = 1;
          }),
        ),
        Divider(height: 1, color: line),
        _navRow(
          label: 'Модель',
          value: selected?.name ?? '—',
          leading: selected == null
              ? null
              : AiModelIcon(model: selected, size: 20),
          onTap: () => setState(() {
            _selectedProvider = selected?.provider;
            _page = 1;
          }),
        ),
        Divider(height: 1, color: line),
        _navRow(
          label: 'Мышление',
          value: _effortTitle(effort),
          onTap: () => setState(() => _page = 2),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Закрыть'),
          ),
        ),
      ],
    );
  }

  Widget _navRow({
    required String label,
    required String value,
    Widget? leading,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            if (leading != null) ...[leading, const SizedBox(width: 8)],
            Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: widget.textColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 13.5, color: widget.mutedColor),
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: widget.mutedColor),
          ],
        ),
      ),
    );
  }

  Widget _backHeader(String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() {
              _page = 0;
              _query = '';
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.chevron_left, size: 22, color: widget.textColor),
                  const SizedBox(width: 2),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: widget.textColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _modelPage(
    List<RoxumModelOption> models,
    String? selectedId,
    Color line,
    bool isRefreshing,
  ) {
    final providerCounts = <String, int>{};
    final providerSampleUrl = <String, String>{};
    for (final m in models) {
      providerCounts[m.provider] = (providerCounts[m.provider] ?? 0) + 1;
      providerSampleUrl.putIfAbsent(m.provider, () => m.url);
    }
    final activeProvider =
        (_selectedProvider != null &&
            providerCounts.containsKey(_selectedProvider))
        ? _selectedProvider
        : null;

    final q = _query.trim().toLowerCase();
    final byProvider = activeProvider == null
        ? models
        : models.where((m) => m.provider == activeProvider).toList();
    final filtered = q.isEmpty
        ? byProvider
        : byProvider
              .where(
                (m) =>
                    m.name.toLowerCase().contains(q) ||
                    m.model.toLowerCase().contains(q) ||
                    m.provider.toLowerCase().contains(q),
              )
              .toList();
    final groups = <String, List<RoxumModelOption>>{};
    for (final m in filtered) {
      groups.putIfAbsent(m.provider, () => []).add(m);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _backHeader(
          activeProvider == null
              ? 'Модели (${filtered.length})'
              : '$activeProvider (${filtered.length})',
          trailing: IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Обновить список и метаданные моделей',
            onPressed: isRefreshing
                ? null
                : () => ref.read(roxumChatProvider.notifier).refreshAllModels(),
            icon: isRefreshing
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 1.8),
                  )
                : Icon(
                    LucideIcons.refresh_cw,
                    size: 15,
                    color: widget.mutedColor,
                  ),
          ),
        ),
        if (providerCounts.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        'Все (${models.length})',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      selected: activeProvider == null,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) =>
                          setState(() => _selectedProvider = null),
                    ),
                  ),
                  for (final entry in providerCounts.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        avatar: AiProviderIcon(
                          provider: entry.key,
                          url: providerSampleUrl[entry.key] ?? '',
                          size: 14,
                        ),
                        label: Text(
                          '${entry.key} (${entry.value})',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        selected: activeProvider == entry.key,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(
                          () => _selectedProvider = activeProvider == entry.key
                              ? null
                              : entry.key,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
          child: TextField(
            autofocus: false,
            style: TextStyle(fontSize: 14, color: widget.textColor),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Поиск моделей и провайдеров...',
              hintStyle: TextStyle(fontSize: 13.5, color: widget.mutedColor),
              prefixIcon: Icon(
                LucideIcons.search,
                size: 16,
                color: widget.mutedColor,
              ),
              filled: true,
              fillColor: widget.textColor.withValues(alpha: 0.05),
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Divider(height: 1, color: line),
        SizedBox(
          height: filtered.isEmpty
              ? 64
              : (filtered.length * 64.0 + groups.length * 32.0).clamp(
                  80.0,
                  360.0,
                ),
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'Ничего не найдено',
                    style: TextStyle(color: widget.mutedColor),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 6),
                  shrinkWrap: true,
                  children: [
                    for (final entry in groups.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                        child: Row(
                          children: [
                            AiProviderIcon(
                              provider: entry.key,
                              url: entry.value.first.url,
                              size: 18,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                entry.key,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: widget.mutedColor,
                                ),
                              ),
                            ),
                            Text(
                              '${entry.value.length}',
                              style: TextStyle(
                                fontSize: 11,
                                color: widget.mutedColor.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (final m in entry.value)
                        InkWell(
                          onTap: () {
                            ref
                                .read(roxumChatProvider.notifier)
                                .selectModel(m.id);
                            Navigator.of(context).pop();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 1),
                                  child: _modelAvatar(
                                    m,
                                    size: 30,
                                    showProviderBadge: true,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        m.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: m.id == selectedId
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: widget.textColor,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      _buildModelCapabilityBadges(
                                        m,
                                        widget.accentColor,
                                        compact: true,
                                      ),
                                    ],
                                  ),
                                ),
                                if (m.id == selectedId)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 6,
                                      top: 4,
                                    ),
                                    child: Icon(
                                      Icons.check,
                                      size: 16,
                                      color: widget.accentColor,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _effortPage(String effort, String? modelId, Color line) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _backHeader('Мышление'),
        Divider(height: 1, color: line),
        for (final level in _efforts)
          InkWell(
            onTap: () {
              ref
                  .read(roxumChatProvider.notifier)
                  .setThinkingEffort(level, modelId);
              Navigator.of(context).pop();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _effortTitle(level),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: level == effort
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: widget.textColor,
                      ),
                    ),
                  ),
                  if (level == effort)
                    Icon(Icons.check, size: 16, color: widget.accentColor),
                ],
              ),
            ),
          ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _LiveAgentStatusPill extends StatefulWidget {
  final String label;
  final String? tokenLabel;
  final IconData icon;
  final Color accentColor;
  final Color surfaceColor;
  final Color textColor;
  final bool isToolRunning;

  const _LiveAgentStatusPill({
    required this.label,
    this.tokenLabel,
    required this.icon,
    required this.accentColor,
    required this.surfaceColor,
    required this.textColor,
    required this.isToolRunning,
  });

  @override
  State<_LiveAgentStatusPill> createState() => _LiveAgentStatusPillState();
}

class _LiveAgentStatusPillState extends State<_LiveAgentStatusPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  late final Stopwatch _watch;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _watch = Stopwatch()..start();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  String _elapsedText() {
    final secs = _watch.elapsed.inSeconds;
    if (secs < 60) return '${secs}s';
    final mins = secs ~/ 60;
    final rem = (secs % 60).toString().padLeft(2, '0');
    return '$mins:$rem';
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor;
    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: accent.withValues(alpha: 0.28),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 7,
            children: [
              if (widget.isToolRunning)
                SizedBox(
                  width: 11,
                  height: 11,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.7,
                    color: accent,
                  ),
                )
              else
                FadeTransition(
                  opacity: Tween<double>(begin: 0.35, end: 1).animate(
                    CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
                  ),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.6),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ),
              Icon(widget.icon, size: 13.5, color: accent),
              Flexible(
                child: QuantumShimmer(
                  highlightColor: accent,
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: widget.textColor.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: widget.textColor.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _elapsedText(),
                  style: TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: widget.textColor.withValues(alpha: 0.62),
                  ),
                ),
              ),
              if (widget.tokenLabel != null)
                Text(
                  '${widget.tokenLabel} ток.',
                  style: TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 10,
                    color: widget.textColor.withValues(alpha: 0.5),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

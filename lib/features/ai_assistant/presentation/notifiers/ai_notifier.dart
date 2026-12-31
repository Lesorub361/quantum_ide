import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/services/ai_service.dart';
import 'package:quantum_ide/models/chat_message.dart';
import 'package:quantum_ide/models/chat_session.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/features/terminal/presentation/notifiers/terminal_tabs_notifier.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/core/models/code_diagnostic.dart';
import 'package:quantum_ide/core/providers/locale_provider.dart';
import 'package:quantum_ide/core/services/ai_permission_service.dart';
import 'package:quantum_ide/core/services/ai_context_compressor.dart';
import 'package:quantum_ide/core/services/analysis_service.dart';
import 'package:quantum_ide/core/services/git_service.dart';
import 'package:quantum_ide/features/git/presentation/notifiers/git_notifier.dart';
import 'package:quantum_ide/core/services/plan_service.dart';

import 'dart:convert';
import 'dart:io';

import 'ai_prompts.dart';

import 'package:quantum_ide/core/services/mcp_service.dart';
import 'package:quantum_ide/core/services/json_chat_service.dart';
import 'package:dio/dio.dart';
import 'package:quantum_ide/core/services/symbol_indexer_service.dart';
import 'package:diff_match_patch/diff_match_patch.dart';
import 'package:quantum_ide/features/file_explorer/presentation/notifiers/file_explorer_notifier.dart';
import 'package:quantum_ide/core/services/local_inference_service.dart';
import 'package:quantum_ide/core/models/agent_activity_item.dart';
import 'package:quantum_ide/core/services/cli_agent_bridge.dart';
import 'package:quantum_ide/core/services/cli_auth_service.dart';
import 'package:quantum_ide/core/services/local_action_translator.dart';
import 'package:quantum_ide/core/services/ghost_qa_service.dart';

// ─── Top-level функция для Isolate — не должна быть методом класса ───
/// Запускается через compute() — не блокирует UI поток.
/// args[0] = workspacePath, args[1] = query
List<String> _grepSearchIsolate(List<String> args) {
  final workspacePath = args[0];
  final query = args[1].toLowerCase();
  final dir = Directory(workspacePath);
  final results = <String>[];
  int matchCount = 0;

  try {
    final entities = dir.listSync(recursive: true, followLinks: false);
    for (final file in entities) {
      if (file is! File) continue;
      final path = file.path;
      // Игнорируем бинарные и служебные директории
      if (path.contains('/.git/') ||
          path.contains('/.dart_tool/') ||
          path.contains('/build/') ||
          path.contains('/.idea/') ||
          path.contains('/ios/Pods/') ||
          path.endsWith('.png') ||
          path.endsWith('.jpg') ||
          path.endsWith('.ico') ||
          path.endsWith('.apk') ||
          path.endsWith('.pdf') ||
          path.endsWith('.ttf') ||
          path.endsWith('.otf')) {
        continue;
      }
      try {
        final fileContent = file.readAsStringSync();
        if (fileContent.toLowerCase().contains(query)) {
          final lines = fileContent.split('\n');
          for (int i = 0; i < lines.length; i++) {
            if (lines[i].toLowerCase().contains(query)) {
              final relPath = p.relative(path, from: workspacePath);
              results.add('$relPath:${i + 1}: ${lines[i].trim()}');
              matchCount++;
              if (matchCount >= 50) break;
            }
          }
        }
      } catch (_) {}
      if (matchCount >= 50) break;
    }
  } catch (_) {}
  return results;
}

enum AiApprovalMode { manual, semiAutonomous, fullAutonomous }

class AIState {
  final bool isLoading;
  final List<ChatMessage> messages;
  final String? error;
  final int totalTokens;
  final List<AIAction> proposedActions;
  final AiApprovalMode approvalMode;
  final AiInteractionMode interactionMode;
  final String? activeAgentRole; // 'Planner', 'Coder', 'Validator', or null
  /// Пути файлов, которые агент прочитал (для отображения в проводнике)
  final List<String> agentReadFiles;
  final String? currentStatusMessage;
  final String? currentThought;
  final List<ChatSession> sessions;
  final String? currentSessionId;
  final String? sessionGoal;
  final int lastPromptTokens;
  final int lastCompletionTokens;
  final List<ActivityItem> liveActivityItems;
  final AgentKind activeAgentKind;
  final DateTime? taskStartedAt;
  final bool canRollback;

  AIState({
    this.isLoading = false,
    this.messages = const [],
    this.error,
    this.totalTokens = 0,
    this.proposedActions = const [],
    this.approvalMode = AiApprovalMode.fullAutonomous,
    this.interactionMode = AiInteractionMode.autopilot,
    this.activeAgentRole,
    this.agentReadFiles = const [],
    this.currentStatusMessage,
    this.currentThought,
    this.sessions = const [],
    this.currentSessionId,
    this.sessionGoal,
    this.lastPromptTokens = 0,
    this.lastCompletionTokens = 0,
    this.liveActivityItems = const [],
    this.activeAgentKind = AgentKind.native,
    this.taskStartedAt,
    this.canRollback = false,
  });

  bool get isAutopilot => approvalMode != AiApprovalMode.manual;

  AIState copyWith({
    bool? isLoading,
    List<ChatMessage>? messages,
    String? error,
    bool clearError = false,
    int? totalTokens,
    List<AIAction>? proposedActions,
    AiApprovalMode? approvalMode,
    AiInteractionMode? interactionMode,
    String? activeAgentRole,
    bool? isAutopilot,
    List<String>? agentReadFiles,
    String? currentStatusMessage,
    String? currentThought,
    List<ChatSession>? sessions,
    String? currentSessionId,
    String? sessionGoal,
    int? lastPromptTokens,
    int? lastCompletionTokens,
    List<ActivityItem>? liveActivityItems,
    AgentKind? activeAgentKind,
    DateTime? taskStartedAt,
    bool? canRollback,
  }) {
    return AIState(
      isLoading: isLoading ?? this.isLoading,
      messages: messages ?? this.messages,
      error: clearError ? null : (error ?? this.error),
      totalTokens: totalTokens ?? this.totalTokens,
      proposedActions: proposedActions ?? this.proposedActions,
      approvalMode:
          approvalMode ??
          (isAutopilot != null
              ? (isAutopilot
                    ? AiApprovalMode.semiAutonomous
                    : AiApprovalMode.manual)
              : this.approvalMode),
      interactionMode: interactionMode ?? this.interactionMode,
      activeAgentRole: activeAgentRole ?? this.activeAgentRole,
      agentReadFiles: agentReadFiles ?? this.agentReadFiles,
      currentStatusMessage: currentStatusMessage ?? this.currentStatusMessage,
      currentThought: currentThought ?? this.currentThought,
      sessions: sessions ?? this.sessions,
      currentSessionId: currentSessionId ?? this.currentSessionId,
      sessionGoal: sessionGoal ?? this.sessionGoal,
      lastPromptTokens: lastPromptTokens ?? this.lastPromptTokens,
      lastCompletionTokens: lastCompletionTokens ?? this.lastCompletionTokens,
      liveActivityItems: liveActivityItems ?? this.liveActivityItems,
      activeAgentKind: activeAgentKind ?? this.activeAgentKind,
      taskStartedAt: taskStartedAt ?? this.taskStartedAt,
      canRollback: canRollback ?? this.canRollback,
    );
  }
}

class AINotifier extends StateNotifier<AIState> {
  final Ref _ref;
  final Map<String, String?> _currentStepBackups = {};
  final AiContextCompressor _contextCompressor = AiContextCompressor();
  final AiPermissionService _permissionService = const AiPermissionService();
  // Shared Dio instance — не создаём новый на каждый запрос
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  String? _pendingRunPlanContent;
  String? _lastCheckpointRef;
  Timer? _saveDebounceTimer;
  final Map<AgentKind, List<ChatMessage>> _agentMessages = {};
  final Map<AgentKind, String?> _agentSessions = {};

  AINotifier(this._ref) : super(AIState()) {
    _ref.listen<WorkspaceState>(workspaceProvider, (previous, next) {
      if (next.currentPath != previous?.currentPath) {
        if (next.currentPath != null) {
          loadSessionsForWorkspace(next.currentPath!);
        } else {
          clear();
        }
      }
    });

    // Load initial workspace if already set
    final initPath = _ref.read(workspaceProvider).currentPath;
    if (initPath != null) {
      loadSessionsForWorkspace(initPath);
    }

    // Initialize approval mode from user settings
    final savedMode = _ref.read(aiServiceProvider).approvalMode;
    final initialApproval = savedMode == 'manual'
        ? AiApprovalMode.manual
        : (savedMode == 'semiAutonomous'
              ? AiApprovalMode.semiAutonomous
              : AiApprovalMode.fullAutonomous);
    state = state.copyWith(approvalMode: initialApproval);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  void setAgentKind(AgentKind kind) {
    if (state.activeAgentKind == kind) return;

    // Save previous agent's messages & session
    _agentMessages[state.activeAgentKind] = List<ChatMessage>.from(
      state.messages,
    );
    _agentSessions[state.activeAgentKind] = state.currentSessionId;

    // Restore new agent's messages & session
    final restoredMessages = _agentMessages[kind] ?? <ChatMessage>[];
    final restoredSessionId = _agentSessions[kind] ?? state.currentSessionId;

    state = state.copyWith(
      activeAgentKind: kind,
      messages: restoredMessages,
      currentSessionId: restoredSessionId,
      liveActivityItems: [],
      currentStatusMessage: null,
      currentThought: null,
      isLoading: false,
    );

    final curModel = _ref.read(activeAiModelProvider);
    switch (kind) {
      case AgentKind.native:
        if (!curModel.contains('gemma') && !curModel.contains('free')) {
          _ref.read(activeAiModelProvider.notifier).state =
              'google/gemma-4-31b-it:free';
        }
        break;
      case AgentKind.antigravity:
        if (!curModel.contains('gemini') && !curModel.contains('antigravity')) {
          _ref.read(activeAiModelProvider.notifier).state =
              'gemini-3.8-flash-high';
        }
        break;
      case AgentKind.claudeCode:
        if (!curModel.contains('claude')) {
          _ref.read(activeAiModelProvider.notifier).state =
              'claude-3-7-sonnet-20250219';
        }
        break;
      case AgentKind.deepseekHarness:
        if (curModel.contains('gemini') ||
            curModel.contains('claude') ||
            curModel.isEmpty) {
          _ref.read(activeAiModelProvider.notifier).state = 'deepseek-chat';
        }
        break;
      default:
        break;
    }
  }

  void addLiveActivity(ActivityItem item) {
    state = state.copyWith(
      liveActivityItems: [...state.liveActivityItems, item],
    );
  }

  void updateLiveActivity(ActivityItem item) {
    final list = List<ActivityItem>.from(state.liveActivityItems);
    final idx = list.lastIndexWhere((a) => a.title == item.title);
    if (idx != -1) {
      list[idx] = item;
    } else {
      list.add(item);
    }
    state = state.copyWith(liveActivityItems: list);
  }

  void clearLiveActivities() {
    state = state.copyWith(liveActivityItems: []);
  }

  void stopActiveAgent() {
    try {
      _ref.read(cliAgentBridgeProvider).stopActiveSession();
    } catch (_) {}
    stopAutopilot();
    addLiveActivity(
      const ActivityItem(
        title: 'Остановлено',
        detail: 'Выполнение остановлено пользователем',
        isComplete: true,
      ),
    );
    state = state.copyWith(
      isLoading: false,
      isAutopilot: false,
      taskStartedAt: null,
      currentStatusMessage: null,
      activeAgentRole: null,
    );
  }

  Future<void> executeCliTask(
    String prompt, {
    String? imageBase64,
    List<String>? contextFiles,
    AgentKind? overrideKind,
  }) async {
    final workspacePath = _ref.read(workspaceProvider).currentPath ?? '';
    final agentKind = overrideKind ?? state.activeAgentKind;
    final bridge = _ref.read(cliAgentBridgeProvider);
    final auth = _ref.read(cliAuthProvider);

    final binaryPath = bridge.resolveBinary(agentKind);
    if (binaryPath == null || agentKind == AgentKind.native) {
      if (agentKind != AgentKind.native) {
        addLiveActivity(
          ActivityItem(
            title: '${agentKind.title} не найден в системе',
            detail:
                'Используется встроенный автономный движок Quantum IDE. Нажмите на иконку агента в заголовке, чтобы открыть настройки и установить ${agentKind.title}.',
            isComplete: true,
          ),
        );
      }
      // Direct call to internal autonomous agent engine (EnhancedAiToolExecutor)
      // which has full project reading/writing/bash capabilities via API
      setInteractionMode(AiInteractionMode.autopilot);
      await askAI(prompt, imageBase64: imageBase64, contextFiles: contextFiles);
      return;
    }

    // 1. Add User message
    final userMsg = ChatMessage(
      role: MessageRole.user,
      content: prompt,
      timestamp: DateTime.now(),
      imageBase64: imageBase64,
      contextFiles: contextFiles,
    );

    // Initial assistant streaming message
    final assistantMsg = ChatMessage(
      role: MessageRole.assistant,
      content: '',
      timestamp: DateTime.now(),
      isThinking: true,
      thinkingContent: 'Запуск ${agentKind.title}...',
    );

    final priorHistory = List<ChatMessage>.from(state.messages);

    state = state.copyWith(
      messages: [...state.messages, userMsg, assistantMsg],
      isLoading: true,
      clearError: true,
      taskStartedAt: DateTime.now(),
      currentStatusMessage: '${agentKind.title} выполняет задачу...',
      liveActivityItems: [],
    );

    String accumulatedText = '';
    String? apiKey;
    if (agentKind == AgentKind.antigravity) {
      apiKey = auth.geminiApiKey;
    } else if (agentKind == AgentKind.claudeCode) {
      apiKey = auth.claudeProviderType == 'openrouter'
          ? (auth.openRouterApiKey ?? auth.anthropicApiKey)
          : (auth.anthropicApiKey ?? auth.openRouterApiKey);
    } else if (agentKind == AgentKind.deepseekHarness) {
      apiKey = auth.deepseekProviderType == 'openrouter'
          ? (auth.openRouterApiKey ?? auth.deepseekApiKey)
          : (auth.deepseekApiKey ?? auth.openRouterApiKey);
    }

    final activeModel = _ref.read(activeAiModelProvider);
    final isCompatibleModel =
        activeModel.isNotEmpty &&
        bridge.getCliModels(agentKind).contains(activeModel);
    final effectiveModel = isCompatibleModel
        ? activeModel
        : (agentKind == AgentKind.antigravity
              ? 'gemini-2.5-flash'
              : (agentKind == AgentKind.claudeCode
                    ? (auth.claudeProviderType == 'openrouter'
                          ? 'anthropic/claude-3.7-sonnet'
                          : 'claude-3-7-sonnet-20250219')
                    : (auth.deepseekProviderType == 'openrouter'
                          ? 'google/gemma-4-31b-it:free'
                          : 'deepseek-chat')));

    await bridge.startSession(
      projectId: p.basename(workspacePath),
      projectPath: workspacePath,
      prompt: prompt,
      agentKind: agentKind,
      model: effectiveModel,
      apiKey: apiKey,
      conversationHistory: priorHistory,
      onActivity: (activity) {
        addLiveActivity(activity);
      },
      onDeltaText: (delta) {
        accumulatedText += delta;
        _updateLastAssistantMessage(accumulatedText, isDone: false);
      },
      onThinking: (thinking) {
        state = state.copyWith(currentStatusMessage: thinking);
      },
      onUsage: (usage) {
        final total = usage['total_tokens'] as int? ?? 0;
        final input = usage['input_tokens'] as int? ?? 0;
        final output = usage['output_tokens'] as int? ?? 0;
        state = state.copyWith(
          totalTokens: total > 0 ? total : state.totalTokens,
          lastPromptTokens: input > 0 ? input : state.lastPromptTokens,
          lastCompletionTokens: output > 0
              ? output
              : state.lastCompletionTokens,
        );
      },
      onComplete: (durationMillis) {
        _updateLastAssistantMessage(
          accumulatedText.isNotEmpty ? accumulatedText : 'Задача выполнена.',
          isDone: true,
          durationMillis: durationMillis,
        );
        state = state.copyWith(isLoading: false, currentStatusMessage: null);
        _saveSessions();
      },
      onError: (error) {
        if (accumulatedText.isEmpty) {
          accumulatedText = '⚠️ $error';
        } else {
          accumulatedText += '\n\n⚠️ $error';
        }
        _updateLastAssistantMessage(accumulatedText, isDone: true);
        state = state.copyWith(isLoading: false, currentStatusMessage: null);
        _saveSessions();
      },
    );
  }

  void _updateLastAssistantMessage(
    String text, {
    required bool isDone,
    int durationMillis = 0,
  }) {
    if (state.messages.isEmpty) return;
    final list = List<ChatMessage>.from(state.messages);
    final lastIdx = list.lastIndexWhere((m) => m.role == MessageRole.assistant);
    if (lastIdx != -1) {
      list[lastIdx] = list[lastIdx].copyWith(
        content: text,
        isThinking: !isDone,
        workedMillis: durationMillis > 0
            ? durationMillis
            : list[lastIdx].workedMillis,
        workItems: state.liveActivityItems,
      );
      state = state.copyWith(messages: list);
    }
  }

  Future<void> loadSessionsForWorkspace(String workspacePath) async {
    await _loadSessions(workspacePath);
  }

  Future<void> _saveSessions() async {
    final workspacePath = _ref.read(workspaceProvider).currentPath;
    if (workspacePath == null) return;

    try {
      final jsonService = _ref.read(jsonChatServiceProvider);
      await jsonService.saveSessions(workspacePath, state.sessions);
      debugPrint(
        '[AINotifier] Saved ${state.sessions.length} session(s) via JSON',
      );
      await _saveMemory(workspacePath);
    } catch (e) {
      debugPrint('[AINotifier] Error saving sessions: $e');
    }
  }

  void _debouncedSaveSessions() {
    _saveDebounceTimer?.cancel();
    _saveDebounceTimer = Timer(const Duration(milliseconds: 1500), () {
      _saveSessions();
    });
  }

  Future<void> _saveMemory(String workspacePath) async {
    try {
      final dir = Directory(p.join(workspacePath, '.quantum'));
      if (!dir.existsSync()) return;

      final file = File(p.join(dir.path, 'memory.md'));
      final buf = StringBuffer();
      buf.writeln('# Session Memory');
      buf.writeln('Last updated: ${DateTime.now().toIso8601String()}');
      buf.writeln('');

      if (state.messages.isNotEmpty) {
        final userMessages = state.messages
            .where((m) => m.role == MessageRole.user)
            .toList();
        if (userMessages.isNotEmpty) {
          buf.writeln('## Recent User Requests');
          for (final msg in userMessages.take(10)) {
            final preview = msg.content.length > 100
                ? msg.content.substring(0, 100)
                : msg.content;
            buf.writeln('- $preview');
          }
          buf.writeln('');
        }

        if (state.agentReadFiles.isNotEmpty) {
          buf.writeln('## Files Read by Agent');
          for (final f in state.agentReadFiles.take(20)) {
            final rel = p.relative(f, from: workspacePath);
            buf.writeln('- $rel');
          }
          buf.writeln('');
        }

        buf.writeln('## Session Stats');
        buf.writeln('- Total messages: ${state.messages.length}');
        buf.writeln('- Total tokens used: ${state.totalTokens}');
        buf.writeln('- Files read: ${state.agentReadFiles.length}');
      }

      await file.writeAsString(buf.toString());
    } catch (e) {
      debugPrint('[AINotifier] Error saving memory: $e');
    }
  }

  Future<void> _loadSessions(String workspacePath) async {
    try {
      final jsonService = _ref.read(jsonChatServiceProvider);
      final List<ChatSession> sessions = await jsonService.loadSessions(
        workspacePath,
      );

      debugPrint(
        '[AINotifier] Loaded ${sessions.length} session(s) for workspace: $workspacePath',
      );

      if (sessions.isEmpty) {
        final defaultSession = ChatSession(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: 'New Chat',
          messages: [],
          createdAt: DateTime.now(),
          workspacePath: workspacePath,
        );
        state = state.copyWith(
          sessions: [defaultSession],
          currentSessionId: defaultSession.id,
          messages: [],
        );
        await jsonService.saveSessions(workspacePath, [defaultSession]);
        return;
      }

      final lastSession = sessions.last;
      final restoredCount = lastSession.messages.length;
      state = state.copyWith(
        sessions: sessions,
        currentSessionId: lastSession.id,
        messages: lastSession.messages,
      );

      await _restoreMemory(workspacePath);

      if (restoredCount > 0 &&
          lastSession.messages.any((m) => m.role == MessageRole.user)) {
        final l10n = _ref.read(localizationsProvider);
        _updateMessagesAndSync([
          ...state.messages,
          ChatMessage(
            role: MessageRole.system,
            content:
                '🔄 **${l10n.sessionRestored}**\n\n'
                '${l10n.sessionRestoredDetail(restoredCount, state.agentReadFiles.length)}',
            timestamp: DateTime.now(),
          ),
        ]);
      }
    } catch (e) {
      debugPrint('[AINotifier] Error loading sessions: $e');
    }
  }

  Future<void> _restoreMemory(String workspacePath) async {
    try {
      final memoryFile = File(p.join(workspacePath, '.quantum', 'memory.md'));
      if (!memoryFile.existsSync()) return;

      final content = await memoryFile.readAsString();
      debugPrint('[AINotifier] Restored memory from ${memoryFile.path}');

      final readFiles = <String>[];
      final lines = content.split('\n');
      bool inFilesSection = false;
      for (final line in lines) {
        if (line.startsWith('## Files Read by Agent')) {
          inFilesSection = true;
          continue;
        }
        if (inFilesSection && line.startsWith('- ')) {
          final relPath = line.substring(2).trim();
          if (relPath.isNotEmpty) {
            readFiles.add(p.join(workspacePath, relPath));
          }
        } else if (line.startsWith('##')) {
          inFilesSection = false;
        }
      }

      if (readFiles.isNotEmpty) {
        state = state.copyWith(agentReadFiles: readFiles);
      }
    } catch (e) {
      debugPrint('[AINotifier] Error restoring memory: $e');
    }
  }

  void _updateMessagesAndSync(List<ChatMessage> newMessages) {
    final currentId = state.currentSessionId;
    if (currentId == null) {
      state = state.copyWith(messages: newMessages);
      return;
    }

    // Auto-generate title from first user message
    String? customTitle;
    try {
      final firstUserMsg = newMessages.firstWhere(
        (m) => m.role == MessageRole.user,
      );
      if (firstUserMsg.content.isNotEmpty) {
        final session = state.sessions.firstWhere((s) => s.id == currentId);
        if (session.title == 'New Chat' || session.title.isEmpty) {
          customTitle = firstUserMsg.content.length > 30
              ? '${firstUserMsg.content.substring(0, 30)}...'
              : firstUserMsg.content;
        }
      }
    } catch (_) {}

    final updatedSessions = state.sessions.map((s) {
      if (s.id == currentId) {
        return s.copyWith(messages: newMessages, title: customTitle ?? s.title);
      }
      return s;
    }).toList();

    state = state.copyWith(messages: newMessages, sessions: updatedSessions);
    _debouncedSaveSessions();
  }

  void startNewSession() {
    final newSession = ChatSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: '${state.activeAgentKind.title} Chat',
      messages: [],
      createdAt: DateTime.now(),
    );
    _agentMessages[state.activeAgentKind] = [];
    _agentSessions[state.activeAgentKind] = newSession.id;
    state = state.copyWith(
      sessions: [...state.sessions, newSession],
      currentSessionId: newSession.id,
      messages: [],
      liveActivityItems: [],
      currentStatusMessage: null,
      currentThought: null,
    );
    _debouncedSaveSessions();
  }

  void selectSession(String sessionId) {
    final session = state.sessions.firstWhere(
      (s) => s.id == sessionId,
      orElse: () => state.sessions.first,
    );
    state = state.copyWith(
      currentSessionId: sessionId,
      messages: session.messages,
    );
  }

  void deleteSession(String sessionId) {
    final updatedSessions = state.sessions
        .where((s) => s.id != sessionId)
        .toList();

    if (updatedSessions.isEmpty) {
      final defaultSession = ChatSession(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: 'New Chat',
        messages: [],
        createdAt: DateTime.now(),
      );
      state = state.copyWith(
        sessions: [defaultSession],
        currentSessionId: defaultSession.id,
        messages: [],
      );
    } else {
      String? nextActiveId = state.currentSessionId;
      List<ChatMessage> nextMessages = state.messages;
      if (state.currentSessionId == sessionId) {
        final nextActiveSession = updatedSessions.last;
        nextActiveId = nextActiveSession.id;
        nextMessages = nextActiveSession.messages;
      }
      state = state.copyWith(
        sessions: updatedSessions,
        currentSessionId: nextActiveId,
        messages: nextMessages,
      );
      _debouncedSaveSessions();
    }
    _saveSessions();
  }

  Future<void> rollbackToMessage(int messageIndex) async {
    if (messageIndex < 0 || messageIndex >= state.messages.length) return;

    final messagesToRollback = state.messages.sublist(messageIndex + 1);

    // Roll back in reverse order
    for (int i = messagesToRollback.length - 1; i >= 0; i--) {
      final msg = messagesToRollback[i];
      if (msg.fileBackups != null) {
        for (final entry in msg.fileBackups!.entries) {
          final filePath = entry.key;
          final originalContent = entry.value;
          try {
            final file = File(filePath);
            if (originalContent == null) {
              if (file.existsSync()) {
                file.deleteSync();
              }
            } else {
              file.parent.createSync(recursive: true);
              file.writeAsStringSync(originalContent);
            }

            final isOpen = _ref
                .read(editorProvider)
                .openFiles
                .any((f) => f.path == filePath);
            if (isOpen) {
              await _ref.read(editorProvider.notifier).openFile(filePath);
            }
          } catch (e) {
            debugPrint('Failed to rollback file $filePath: $e');
          }
        }
      }
    }

    final keptMessages = state.messages.sublist(0, messageIndex + 1);
    _updateMessagesAndSync(keptMessages);
  }

  Future<void> editUserRequest(int messageIndex, String newPrompt) async {
    await rollbackToMessage(messageIndex);

    final keptMessages = List<ChatMessage>.from(state.messages);
    if (keptMessages.isNotEmpty && keptMessages.length > messageIndex) {
      keptMessages[messageIndex] = ChatMessage(
        role: MessageRole.user,
        content: newPrompt,
        timestamp: DateTime.now(),
      );
    }

    _updateMessagesAndSync(keptMessages);

    // Run askAI with the updated prompt
    await askAI(newPrompt);
  }

  AIService get _aiService => _ref.read(aiServiceProvider);

  void toggleAutopilot() {
    if (state.approvalMode == AiApprovalMode.manual) {
      setApprovalMode(AiApprovalMode.fullAutonomous);
      state = state.copyWith(interactionMode: AiInteractionMode.autopilot);
    } else {
      setApprovalMode(AiApprovalMode.manual);
      state = state.copyWith(interactionMode: AiInteractionMode.chat);
    }
  }

  void setApprovalMode(AiApprovalMode mode) {
    state = state.copyWith(approvalMode: mode);
    final modeStr = mode == AiApprovalMode.fullAutonomous
        ? 'fullAutonomous'
        : (mode == AiApprovalMode.semiAutonomous ? 'semiAutonomous' : 'manual');
    _aiService.setApprovalMode(modeStr);
  }

  void setInteractionMode(AiInteractionMode mode) {
    // If user is in full autonomous mode, do not force them into manual confirmation!
    final approval = state.approvalMode == AiApprovalMode.fullAutonomous
        ? AiApprovalMode.fullAutonomous
        : (mode == AiInteractionMode.autopilot
              ? AiApprovalMode.semiAutonomous
              : AiApprovalMode.manual);
    state = state.copyWith(interactionMode: mode, approvalMode: approval);
  }

  void stopAutopilot() {
    state = state.copyWith(
      isLoading: false,
      isAutopilot: false,
      taskStartedAt: null,
      currentStatusMessage: null,
      activeAgentRole: null,
    );
  }

  Future<void> rollbackAgentChanges() async {
    if (_lastCheckpointRef == null) {
      _updateMessagesAndSync([
        ...state.messages,
        ChatMessage(
          role: MessageRole.system,
          content: 'Нет активного checkpoint для отката.',
          timestamp: DateTime.now(),
        ),
      ]);
      return;
    }
    try {
      final gitService = _ref.read(gitServiceProvider);
      final rolled = await gitService.rollbackAgentCheckpoint(
        _lastCheckpointRef,
      );
      if (rolled) {
        _updateMessagesAndSync([
          ...state.messages,
          ChatMessage(
            role: MessageRole.system,
            content: '✅ Выполнен откат изменений агента к checkpoint.',
            timestamp: DateTime.now(),
          ),
        ]);
      } else {
        _updateMessagesAndSync([
          ...state.messages,
          ChatMessage(
            role: MessageRole.system,
            content: 'Не удалось выполнить откат. Checkpoint не найден.',
            timestamp: DateTime.now(),
          ),
        ]);
      }
    } catch (e) {
      _updateMessagesAndSync([
        ...state.messages,
        ChatMessage(
          role: MessageRole.system,
          content: 'Ошибка отката: $e',
          timestamp: DateTime.now(),
        ),
      ]);
    } finally {
      _lastCheckpointRef = null;
      state = state.copyWith(
        isLoading: false,
        activeAgentRole: null,
        currentStatusMessage: null,
        canRollback: false,
      );
    }
  }

  Future<void> askAI(
    String prompt, {
    String? imageBase64,
    List<String>? contextFiles,
  }) async {
    final l10n = _ref.read(localizationsProvider);

    if (prompt.trim() == '/dream') {
      await _executeDream();
      return;
    }

    if (prompt.trim() == '/init') {
      await _executeInit();
      return;
    }

    if (prompt.trim() == '/runplan') {
      await _executeRunPlan();
      if (_pendingRunPlanContent == null) {
        return;
      }
    }

    if (prompt.trim() == '/diff') {
      await _executeDiffCommand();
      return;
    }

    if (prompt.trim().startsWith('/goal ')) {
      final goal = prompt.trim().substring(6).trim();
      state = state.copyWith(sessionGoal: goal);
      // We will proceed to pass this goal to the LLM to start Autopilot
    }

    // If Native AI is selected but no cloud API key is configured, and Antigravity CLI is available,
    // seamlessly route through Antigravity CLI so the chat works out-of-the-box.
    final providerId = _aiService.selectedProviderId;
    final hasCloudKey =
        providerId == 'local_edge' ||
        _aiService.getApiKey(providerId).trim().isNotEmpty;
    if (!hasCloudKey) {
      final bridge = _ref.read(cliAgentBridgeProvider);
      if (bridge.resolveBinary(AgentKind.antigravity) != null) {
        final effectivePrompt = _pendingRunPlanContent ?? prompt;
        _pendingRunPlanContent = null;
        await executeCliTask(
          effectivePrompt,
          imageBase64: imageBase64,
          contextFiles: contextFiles,
          overrideKind: AgentKind.antigravity,
        );
        return;
      }
    }

    final userMessage = ChatMessage(
      role: MessageRole.user,
      content: prompt,
      timestamp: DateTime.now(),
      imageBase64: imageBase64,
    );

    final userTokens = _estimateTokens(prompt);

    final isAutopilot = state.interactionMode == AiInteractionMode.autopilot;
    final isRefactor = state.interactionMode == AiInteractionMode.refactor;
    final isAsk = state.interactionMode == AiInteractionMode.ask;
    final isDebug = state.interactionMode == AiInteractionMode.debug;

    String? checkpointRef;
    if (isAutopilot || isRefactor) {
      try {
        final gitService = _ref.read(gitServiceProvider);
        checkpointRef = await gitService.createAgentCheckpoint();
        _lastCheckpointRef = checkpointRef;
        if (checkpointRef != null) {
          debugPrint('[AINotifier] Created git checkpoint: $checkpointRef');
        }
      } catch (e) {
        debugPrint('[AINotifier] Git checkpoint failed: $e');
      }
    }

    final taskStart = DateTime.now();
    clearLiveActivities();
    addLiveActivity(
      ActivityItem(
        title: 'Think',
        detail: isAutopilot
            ? l10n.analyzingTaskAndPlanning
            : (isDebug ? 'Анализ бага...' : 'Analyzing prompt'),
        isComplete: false,
      ),
    );

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      taskStartedAt: taskStart,
      totalTokens: state.totalTokens + userTokens,
      canRollback: _lastCheckpointRef != null,
      activeAgentRole: isAutopilot ? 'Planner' : (isDebug ? 'Debugger' : null),
      currentStatusMessage: isAutopilot
          ? l10n.analyzingTaskAndPlanning
          : (isDebug ? 'Анализ бага...' : null),
    );
    _updateMessagesAndSync([...state.messages, userMessage]);

    final workspacePath = _ref.read(workspaceProvider).currentPath;
    if (state.totalTokens > 30000 && state.messages.length > 20) {
      // Run compression asynchronously
      _compressOldMessages(workspacePath);
    }

    int currentStep = 0;
    const maxSteps = 50;
    String nextPrompt = prompt;
    if (_pendingRunPlanContent != null) {
      nextPrompt = _pendingRunPlanContent!;
      _pendingRunPlanContent = null;
    }
    // Anti-loop: track which files had errors and how many consecutive fix attempts
    int consecutiveErrorFixAttempts = 0;
    const maxErrorFixAttempts = 3;
    Set<String> lastErrorFiles = {};

    try {
      // Используем уже считанный workspacePath, не читаем повторно (убрана переменная-тень)
      if (workspacePath == null) {
        throw Exception(l10n.projectNotOpened);
      }

      while (state.isLoading) {
        currentStep++;
        if (currentStep > maxSteps) {
          state = state.copyWith(isLoading: false, activeAgentRole: null);
          _updateMessagesAndSync([
            ...state.messages,
            ChatMessage(
              role: MessageRole.system,
              content: l10n.agentStepLimitExceeded(maxSteps),
              timestamp: DateTime.now(),
            ),
          ]);
          break;
        }

        // Build system prompt dynamically using Prefix Memory context compressor and MCA
        final editorState = _ref.read(editorProvider);
        final openFiles = editorState.openFiles
            .map((f) => p.relative(f.path, from: workspacePath))
            .toList();
        final activeFile = editorState.activeFilePath != null
            ? p.relative(editorState.activeFilePath!, from: workspacePath)
            : 'None';

        final workspaceDiagnostics = <String, List<CodeDiagnostic>>{};
        editorState.allDiagnostics.forEach((filePath, list) {
          if (workspacePath.isNotEmpty && filePath.startsWith(workspacePath)) {
            workspaceDiagnostics[filePath] = list;
          }
        });

        final compressedContext = await _contextCompressor.getCompressedContext(
          workspaceRoot: workspacePath,
          openFiles: openFiles,
          activeFile: activeFile,
          diagnostics: workspaceDiagnostics,
        );

        final activeComponents = <String>[];
        if (state.activeAgentRole != null) {
          final role = state.activeAgentRole!.toLowerCase();
          if (role == 'planner') {
            activeComponents.add('planning');
          } else if (role == 'coder') {
            activeComponents.add('coding');
          } else if (role == 'validator') {
            activeComponents.add('validation');
          } else {
            activeComponents.add(role);
          }
        }
        if (workspaceDiagnostics.values.any((list) => list.isNotEmpty)) {
          activeComponents.add('linter');
        }
        activeComponents.add('git');

        final mcpService = _ref.read(mcpServiceProvider.notifier);
        final mcpTools = await mcpService.getAvailableMcpTools();
        final internetAccess = mcpService.internetAccess;

        String rulesContent = '';
        final rulesFiles = [
          File(p.join(workspacePath, '.agentrules')),
          File(p.join(workspacePath, '.cursorrules')),
          File(p.join(workspacePath, '.quantum', 'AGENTS.md')),
          File(p.join(workspacePath, '.quantum', 'memory.md')),
          File(p.join(workspacePath, '.quantum', 'checkpoint.md')),
          File(p.join(workspacePath, '.quantum', 'tasks.md')),
        ];
        for (final f in rulesFiles) {
          if (await f.exists()) {
            try {
              final content = await f.readAsString();
              rulesContent += '\n\n=== ${p.basename(f.path)} ===\n$content';
            } catch (e) {
              debugPrint('Failed to read rules file ${f.path}: $e');
            }
          }
        }

        final isLocalAi = _aiService.selectedProviderId == 'local_edge';

        // ── Load session memory for local model ──────────────────────────────
        // If we have a saved session memory, append it to the system instruction
        // so the model "remembers" what it did before context was reset.
        String sessionMemoryAddendum = '';
        if (isLocalAi) {
          final memory = await _ref
              .read(localInferenceProvider.notifier)
              .loadSessionMemory(workspacePath);
          if (memory != null) {
            sessionMemoryAddendum =
                '\n\n## ПАМЯТЬ ПРЕДЫДУЩИХ СЕССИЙ (Предыдущая работа):\n$memory\n\n'
                'Если пользователь напишет "продолжи" — используй эту память чтобы продолжить работу.\n';
          }

          // ── Auto-save & reset context before it overflows ─────────────────
          // Check if LiteRT/GGUF context is 80%+ full. If so, save memory and
          // reset NOW — before garbage starts generating.
          final localState = _ref.read(localInferenceProvider);
          final totalCtx = localState.contextTokensTotal;
          final usedCtx = localState.contextTokensUsed;
          if (totalCtx > 0 &&
              usedCtx > 0 &&
              usedCtx >= (totalCtx * 0.80).toInt()) {
            debugPrint(
              '[AINotifier] Context $usedCtx/$totalCtx (80%+) — saving memory and resetting',
            );
            final historyToSave = state.messages
                .map(
                  (m) => {
                    'role': m.role == MessageRole.user ? 'user' : 'assistant',
                    'content': m.content,
                  },
                )
                .toList();
            await _ref
                .read(localInferenceProvider.notifier)
                .resetContext(
                  messagesToSave: historyToSave,
                  workspacePath: workspacePath,
                );
            _contextCompressor.reset();
            // Notify user
            _updateMessagesAndSync([
              ...state.messages,
              ChatMessage(
                role: MessageRole.system,
                content:
                    '🔄 **Контекст сброшен** (80% заполнен)\n\n'
                    'История сохранена в `.quantum/local_memory.md`.\n'
                    'Модель помнит что делала — просто продолжай!',
                timestamp: DateTime.now(),
              ),
            ]);
          }
        }

        String systemInstruction = AIPrompts.getSystemInstruction(
          compressedContext,
          activeComponents: activeComponents,
          mcpTools: mcpTools,
          internetAccess: internetAccess && !isLocalAi,
          rulesContent: rulesContent,
          interactionMode: state.interactionMode,
          isLocalModel: isLocalAi,
          isGhostQaEnabled: GhostQAService.instance.isAuthorized,
        );

        // Append session memory to local model instruction
        if (sessionMemoryAddendum.isNotEmpty) {
          systemInstruction = systemInstruction + sessionMemoryAddendum;
        }

        // Prepare conversation history
        final history = state.messages
            .where((m) => m != state.messages.last)
            .map(
              (m) => {
                'role': m.role == MessageRole.user
                    ? 'user'
                    : (m.role == MessageRole.system ? 'user' : 'assistant'),
                'content': m.content,
              },
            )
            .toList();

        // Get completion from AI service
        String responseText;
        int responseTokens = 0;
        int promptTokens = 0;
        int completionTokens = 0;

        final localInferenceState = _ref.read(localInferenceProvider);
        bool isLocalModelLoaded =
            localInferenceState.status == LocalModelStatus.ready &&
            localInferenceState.loadedModel != null;

        if (_aiService.selectedProviderId == 'local_edge' &&
            !isLocalModelLoaded) {
          // Attempt auto-load of last downloaded or selected local model
          final downloaded = localInferenceState.downloadedFiles;
          final targetFilename = _ref.read(activeAiModelProvider);
          LocalModelInfo? modelToLoad;
          for (final m in localInferenceState.availableModels) {
            if (m.filename == targetFilename ||
                downloaded.contains(m.filename)) {
              modelToLoad = m;
              break;
            }
          }
          if (modelToLoad != null) {
            state = state.copyWith(
              currentStatusMessage:
                  'Загрузка модели ${modelToLoad.name} в оперативную память...',
            );
            await _ref
                .read(localInferenceProvider.notifier)
                .loadModel(modelToLoad);
            final refreshedState = _ref.read(localInferenceProvider);
            isLocalModelLoaded =
                refreshedState.status == LocalModelStatus.ready &&
                refreshedState.loadedModel != null;
          }
        }

        if (_aiService.selectedProviderId == 'local_edge' &&
            isLocalModelLoaded) {
          // Add assistant placeholder message to stream tokens into
          final tempAssistantMsg = ChatMessage(
            role: MessageRole.assistant,
            content: '',
            timestamp: DateTime.now(),
            isThinking: true,
          );
          _updateMessagesAndSync([...state.messages, tempAssistantMsg]);

          String streamAccumulator = '';
          responseText = await _ref
              .read(localInferenceProvider.notifier)
              .generate(
                prompt: nextPrompt,
                history: history,
                systemInstruction: systemInstruction,
                onToken: (token) {
                  streamAccumulator += token;
                  final displayContent = streamAccumulator
                      .replaceAll(
                        RegExp(
                          r'<thought>[\s\S]*?(?:</thought>|$)',
                          caseSensitive: false,
                        ),
                        '',
                      )
                      .replaceAll(
                        RegExp(
                          r'<actions>[\s\S]*?(?:</actions>|$)',
                          caseSensitive: false,
                        ),
                        '',
                      )
                      .replaceAll(
                        RegExp(
                          r'<action>[\s\S]*?(?:</action>|$)',
                          caseSensitive: false,
                        ),
                        '',
                      )
                      .replaceAll(RegExp(r'\[\s*\{\s*"type"[\s\S]*$'), '')
                      .trimLeft();

                  if (state.messages.isNotEmpty) {
                    final msgs = List<ChatMessage>.from(state.messages);
                    if (msgs.last.role == MessageRole.assistant) {
                      msgs[msgs.length - 1] = msgs.last.copyWith(
                        content: displayContent,
                        isThinking: false,
                      );
                      state = state.copyWith(messages: msgs);
                    }
                  }
                },
              );
          responseTokens = _estimateTokens(responseText);

          // Remove placeholder before adding finalized assistantMessage
          if (state.messages.isNotEmpty &&
              state.messages.last.role == MessageRole.assistant) {
            final msgs = List<ChatMessage>.from(state.messages);
            msgs.removeLast();
            state = state.copyWith(messages: msgs);
          }
        } else if (_aiService.selectedProviderId == 'local_edge' &&
            !isLocalModelLoaded) {
          // local_edge selected but no model loaded → check if it's desktop
          // On desktop: llama-server might or might not be running
          // Try the HTTP request but catch connection errors gracefully
          try {
            final chatResponse = await _aiService.sendChatMessage(
              nextPrompt,
              history,
              systemInstruction: systemInstruction,
              imageBase64: imageBase64,
            );
            responseText = chatResponse.text;
            promptTokens = chatResponse.tokenUsage?.promptTokens ?? 0;
            completionTokens = chatResponse.tokenUsage?.completionTokens ?? 0;
            responseTokens =
                chatResponse.tokenUsage?.totalTokens ??
                _estimateTokens(responseText);
          } catch (e) {
            final errorStr = e.toString();
            final isConnectionError =
                errorStr.contains('connection error') ||
                errorStr.contains('В соединении отказано') ||
                errorStr.contains('Connection refused') ||
                errorStr.contains('SocketException') ||
                errorStr.contains('errno = 111');

            if (isConnectionError) {
              responseText =
                  '⚠️ **Локальная модель не загружена в память**\n\n'
                  '• Откройте меню моделей (вверху чата) → перейдите во вкладку **💾 Скачанные** или **🔥 Каталог**.\n'
                  '• Если модель уже скачана, нажмите кнопку **Run / Запустить**.\n'
                  '• На ПК (Desktop): в панели моделей запустите **llama-server**.\n'
                  '• Либо выберите облачного провайдера (OpenRouter, DeepSeek, Google, OpenAI) в настройках.';
            } else {
              rethrow;
            }
            responseTokens = 0;
          }
        } else {
          // Add assistant placeholder message to stream tokens into
          final tempAssistantMsg = ChatMessage(
            role: MessageRole.assistant,
            content: '',
            timestamp: DateTime.now(),
            isThinking: true,
          );
          _updateMessagesAndSync([...state.messages, tempAssistantMsg]);

          String streamAccumulator = '';
          ChatResponse? streamChatResponse;
          try {
            streamChatResponse = await _aiService.streamChatMessage(
              nextPrompt,
              history,
              systemInstruction: systemInstruction,
              onToken: (token) {
                streamAccumulator += token;
                // Filter raw action and thought tags from streaming display
                final displayContent = streamAccumulator
                    .replaceAll(
                      RegExp(
                        r'<thought>[\s\S]*?(?:</thought>|$)',
                        caseSensitive: false,
                      ),
                      '',
                    )
                    .replaceAll(
                      RegExp(
                        r'<actions>[\s\S]*?(?:</actions>|$)',
                        caseSensitive: false,
                      ),
                      '',
                    )
                    .replaceAll(
                      RegExp(
                        r'<action>[\s\S]*?(?:</action>|$)',
                        caseSensitive: false,
                      ),
                      '',
                    )
                    .replaceAll(
                      RegExp(
                        r'(?:<\|tool_call_start\|>|<\|tool_call_begin\|>|<tool_call>|<\|action_start\|>)[\s\S]*?(?:<\|tool_call_end\|>|<\|tool_call_finish\|>|</tool_call>|<\|action_end\|>|$)',
                        caseSensitive: false,
                      ),
                      '',
                    )
                    .replaceAll(
                      RegExp(
                        r'<dots_function_call>[\s\S]*?(?:</dots_function_call>|$)',
                        caseSensitive: false,
                      ),
                      '',
                    )
                    .replaceAll(
                      RegExp(
                        r'<function_call\b[\s\S]*?(?:</function_call>|$)',
                        caseSensitive: false,
                      ),
                      '',
                    )
                    .replaceAll(
                      RegExp(
                        r'<invoke\b[\s\S]*?(?:</invoke>|$)',
                        caseSensitive: false,
                      ),
                      '',
                    )
                    .replaceAll(RegExp(r'\[\s*\{\s*"type"[\s\S]*$'), '')
                    .replaceAll(
                      RegExp(
                        r'\[\s*(?:read_file|write_file|edit_file|list_dir|flutter_analyze|dart_analyze|run_command|command)\b[\s\S]*$',
                      ),
                      '',
                    )
                    .trimLeft();

                if (state.messages.isNotEmpty) {
                  final msgs = List<ChatMessage>.from(state.messages);
                  if (msgs.last.role == MessageRole.assistant) {
                    msgs[msgs.length - 1] = msgs.last.copyWith(
                      content: displayContent,
                      isThinking: false,
                    );
                    state = state.copyWith(messages: msgs);
                  }
                }
              },
            );
          } catch (_) {
            streamChatResponse = await _aiService.sendChatMessage(
              nextPrompt,
              history,
              systemInstruction: systemInstruction,
              imageBase64: imageBase64,
            );
          }

          responseText = streamChatResponse.text.isNotEmpty
              ? streamChatResponse.text
              : streamAccumulator;
          promptTokens = streamChatResponse.tokenUsage?.promptTokens ?? 0;
          completionTokens =
              streamChatResponse.tokenUsage?.completionTokens ?? 0;
          responseTokens =
              streamChatResponse.tokenUsage?.totalTokens ??
              _estimateTokens(responseText);

          // Remove placeholder before adding finalized assistantMessage
          if (state.messages.isNotEmpty &&
              state.messages.last.role == MessageRole.assistant) {
            final msgs = List<ChatMessage>.from(state.messages);
            msgs.removeLast();
            state = state.copyWith(messages: msgs);
          }
        }

        // Parse proposed actions from <actions> blocks
        var actions = _parseActions(responseText);

        // Extract internal thought for UI (if present)
        final thoughtMatch = RegExp(
          r'<thought>([\s\S]*?)</thought>',
          caseSensitive: false,
        ).firstMatch(responseText);
        if (thoughtMatch != null) {
          final thought = thoughtMatch.group(1)?.trim();
          if (thought != null && thought.isNotEmpty) {
            state = state.copyWith(currentThought: thought);
          }
        }

        // For local models: translate natural language into actions
        if (isLocalAi && actions.isEmpty) {
          actions = LocalActionTranslator.translateResponse(
            responseText,
            workspacePath,
          );
          if (actions.isNotEmpty) {
            // Log that we translated actions from natural language
            debugPrint(
              '[LocalActionTranslator] Translated ${actions.length} action(s) from model response',
            );
          }
        }

        // Intercept and auto-execute web_search / web_fetch actions for live internet access
        final webActions = actions
            .where((a) => a.type == 'web_search' || a.type == 'web_fetch')
            .toList();
        if (webActions.isNotEmpty) {
          final webAction = webActions.first;
          final statusMsg = webAction.type == 'web_search'
              ? 'Поиск в интернете: "${webAction.content}"...'
              : 'Загрузка страницы: "${webAction.path}"...';
          state = state.copyWith(currentStatusMessage: statusMsg);

          final searchResult = await applyAction(
            webAction,
            runInBackground: true,
          );

          // Feed search results back to the model as context and continue loop
          nextPrompt =
              '$nextPrompt\n\n[Результаты поиска из интернета]\n$searchResult\n\nПожалуйста, сформулируй окончательный ответ пользователю на русском языке на основе этих свежих данных.';

          // Clean the actions tags from the response before continuing
          responseText = responseText
              .replaceAll(
                RegExp(
                  r'<actions>[\s\S]*?(?:</actions>|$)',
                  caseSensitive: false,
                ),
                '',
              )
              .replaceAll(
                RegExp(
                  r'<action>[\s\S]*?(?:</action>|$)',
                  caseSensitive: false,
                ),
                '',
              )
              .replaceAll(
                RegExp(
                  r'(?:<\|tool_call_start\|>|<\|tool_call_begin\|>|<tool_call>|<\|action_start\|>)[\s\S]*?(?:<\|tool_call_end\|>|<\|tool_call_finish\|>|</tool_call>|<\|action_end\|>|$)',
                  caseSensitive: false,
                ),
                '',
              )
              .replaceAll(
                RegExp(
                  r'<dots_function_call>[\s\S]*?(?:</dots_function_call>|$)',
                  caseSensitive: false,
                ),
                '',
              )
              .replaceAll(
                RegExp(
                  r'<function_call\b[\s\S]*?(?:</function_call>|$)',
                  caseSensitive: false,
                ),
                '',
              )
              .replaceAll(
                RegExp(
                  r'<invoke\b[\s\S]*?(?:</invoke>|$)',
                  caseSensitive: false,
                ),
                '',
              );

          continue;
        }

        final cleanContent = responseText
            .replaceAll(
              RegExp(
                r'<actions>[\s\S]*?(?:</actions>|$)',
                caseSensitive: false,
              ),
              '',
            )
            .replaceAll(
              RegExp(r'<action>[\s\S]*?(?:</action>|$)', caseSensitive: false),
              '',
            )
            .replaceAll(
              RegExp(
                r'(?:<\|tool_call_start\|>|<\|tool_call_begin\|>|<tool_call>|<\|action_start\|>)[\s\S]*?(?:<\|tool_call_end\|>|<\|tool_call_finish\|>|</tool_call>|<\|action_end\|>|$)',
                caseSensitive: false,
              ),
              '',
            )
            .replaceAll(
              RegExp(
                r'<dots_function_call>[\s\S]*?(?:</dots_function_call>|$)',
                caseSensitive: false,
              ),
              '',
            )
            .replaceAll(
              RegExp(
                r'<function_call\b[\s\S]*?(?:</function_call>|$)',
                caseSensitive: false,
              ),
              '',
            )
            .replaceAll(
              RegExp(r'<invoke\b[\s\S]*?(?:</invoke>|$)', caseSensitive: false),
              '',
            )
            .replaceAll(RegExp(r'\[\s*\{\s*"type"[\s\S]*(?:\]|$)'), '')
            .replaceAll(
              RegExp(
                r'\[\s*(?:read_file|write_file|edit_file|list_dir|flutter_analyze|dart_analyze|run_command|command)\s*\([\s\S]*?\)\s*\]',
                caseSensitive: false,
              ),
              '',
            )
            .trim();

        final effectiveContent = cleanContent.isNotEmpty
            ? cleanContent
            : (actions.isNotEmpty
                  ? ''
                  : (responseText.trim().isNotEmpty
                        ? responseText.trim()
                        : '⚠️ Модель вернула пустой ответ. Проверьте настройки модели или повторите запрос.'));

        final duration = DateTime.now().difference(taskStart).inMilliseconds;
        final assistantMessage = ChatMessage(
          role: MessageRole.assistant,
          content: effectiveContent,
          timestamp: DateTime.now(),
          actions: actions.isNotEmpty ? actions : null,
          workItems: List<ActivityItem>.from(state.liveActivityItems),
          workedMillis: duration,
        );

        state = state.copyWith(
          totalTokens: state.totalTokens + responseTokens,
          lastPromptTokens: promptTokens,
          lastCompletionTokens: completionTokens,
        );
        _updateMessagesAndSync([...state.messages, assistantMessage]);

        // Plan → Build flow: save plan to file if in plan mode
        if (state.interactionMode == AiInteractionMode.plan &&
            cleanContent.isNotEmpty) {
          try {
            final planService = _ref.read(planServiceProvider);
            final planPath = await planService.savePlan(
              cleanContent,
              title: state.messages.isNotEmpty
                  ? state.messages.first.content
                  : null,
            );
            if (planPath != null) {
              // Open plan in editor
              final editorNotifier = _ref.read(editorProvider.notifier);
              await editorNotifier.openFile(planPath);
              _updateMessagesAndSync([
                ...state.messages,
                ChatMessage(
                  role: MessageRole.system,
                  content:
                      '📄 План сохранен в `.quantum/plans/` и открыт в редакторе.\n'
                      'Нажмите **"▶ Выполнить план"** в редакторе или переключитесь в режим **Агент** и напишите "выполни план".',
                  timestamp: DateTime.now(),
                ),
              ]);
            }
          } catch (e) {
            debugPrint('[PlanService] Failed to save plan: $e');
          }
        }

        if (!isAutopilot) {
          final readOnlyActions = actions.where(_isReadOnlyAction).toList();
          final modificationActions = actions
              .where((a) => !_isReadOnlyAction(a))
              .toList();

          if (modificationActions.isNotEmpty) {
            if (isAsk) {
              // Ask mode: do not propose modifications, ask user to switch mode
              final askMsg = ChatMessage(
                role: MessageRole.system,
                content: 'Этот запрос требует изменения файлов. Переключитесь в режим **Редактор** или **Агент** для выполнения изменений.',
                timestamp: DateTime.now(),
              );
              _updateMessagesAndSync([...state.messages, askMsg]);
              state = state.copyWith(
                isLoading: false,
                activeAgentRole: null,
                currentStatusMessage: null,
              );
              break;
            }
            // Modification actions (edit/create/delete/command/mcp) require user confirmation in Chat/Refactor modes
            state = state.copyWith(
              proposedActions: [
                ...state.proposedActions,
                ...modificationActions,
              ],
              isLoading: false,
              activeAgentRole: null,
              currentStatusMessage: null,
            );
            break;
          } else if (readOnlyActions.isNotEmpty) {
            // Auto-execute read-only actions to collect context
            final results = <String>[];
            for (final action in readOnlyActions) {
              final res = await applyAction(action, runInBackground: true);
              results.add(res);
            }

            final resultsMap = <String, String>{};
            for (int i = 0; i < readOnlyActions.length; i++) {
              final act = readOnlyActions[i];
              resultsMap[act.path.isNotEmpty ? act.path : act.content] =
                  results[i];
            }

            final resultsText = readOnlyActions
                .asMap()
                .map(
                  (idx, act) => MapEntry(
                    idx,
                    '[Результат действия ${act.type} для ${act.path.isNotEmpty ? act.path : act.content}]\n${results[idx]}',
                  ),
                )
                .values
                .join('\n\n');

            // Add step summary to messages so it becomes part of the conversation history!
            final actionsListText = readOnlyActions
                .map(
                  (a) =>
                      '- ${a.type.toUpperCase()}: ${a.path.isNotEmpty ? p.relative(a.path, from: workspacePath) : a.content}',
                )
                .join('\n');
            final feedbackContent = l10n.autopilotStepSummary(
              1,
              actionsListText,
              results.join('\n'),
            );

            _updateMessagesAndSync([
              ...state.messages,
              ChatMessage(
                role: MessageRole.system,
                content: feedbackContent,
                timestamp: DateTime.now(),
                executedActions: readOnlyActions,
                actionResults: resultsMap,
                isStepSummary: true,
              ),
            ]);

            nextPrompt =
                '$nextPrompt\n\n$resultsText\n\nПожалуйста, продолжи выполнение запроса пользователя на основе полученных данных.';
            continue;
          } else {
            // No actions proposed, or all executed. Finish chat turn.
            state = state.copyWith(
              isLoading: false,
              activeAgentRole: null,
              currentStatusMessage: null,
            );
            break;
          }
        }

        // Sub-Agent State Machine processing (Autopilot only)
        if (state.activeAgentRole == 'Judge') {
          if (cleanContent.trim().toUpperCase().startsWith('YES')) {
            state = state.copyWith(
              isLoading: false,
              activeAgentRole: null,
              currentStatusMessage: null,
              sessionGoal: null,
            );
            _updateMessagesAndSync([
              ...state.messages,
              ChatMessage(
                role: MessageRole.system,
                content: 'Goal achieved! The Judge approved the completion.',
                timestamp: DateTime.now(),
              ),
            ]);
            break;
          } else {
            state = state.copyWith(
              activeAgentRole: 'Coder',
              currentStatusMessage:
                  'Goal not met. Resuming work based on Judge feedback...',
            );
            nextPrompt =
                'Judge feedback: $cleanContent\n\nPlease implement the missing requirements.';
            continue;
          }
        }

        if (state.activeAgentRole == 'Planner') {
          // Move from Planner to Coder once the plan is made
          state = state.copyWith(
            activeAgentRole: 'Coder',
            currentStatusMessage: l10n.generatingCodeChanges,
          );
          nextPrompt = 'Plan accepted. Please implement the changes according to the proposed plan and output the actions.';
          // Убрана искусственная задержка 500мс — она не нужна, только замедляет агента
          continue;
        }

        if (actions.isEmpty) {
          if (isAutopilot) {
            final lowerClean = cleanContent.toLowerCase();
            final mentionsCheck =
                lowerClean.contains('провер') ||
                lowerClean.contains('анализ') ||
                lowerClean.contains('check') ||
                lowerClean.contains('verify') ||
                lowerClean.contains('analyze');

            final mentionsIntent =
                lowerClean.contains('сейчас') ||
                lowerClean.contains('перехожу') ||
                lowerClean.contains('начинаю') ||
                lowerClean.contains('буду') ||
                lowerClean.contains('шаг') ||
                lowerClean.contains('следующ') ||
                lowerClean.contains('исправл') ||
                lowerClean.contains('создам') ||
                lowerClean.contains('добавлю') ||
                lowerClean.contains('will') ||
                lowerClean.contains('next step');

            if (mentionsCheck) {
              // Model intended to check for errors/analysis — auto-run static analysis and feed results
              state = state.copyWith(
                activeAgentRole: 'Validator',
                currentStatusMessage: l10n.runningStaticAnalysis,
              );
              await _ref.read(analysisServiceProvider).runAnalysis();

              final allDiagnostics = _ref.read(editorProvider).allDiagnostics;
              final currentDiagnostics = <String, List<CodeDiagnostic>>{};
              allDiagnostics.forEach((filePath, list) {
                if (workspacePath.isNotEmpty &&
                    filePath.startsWith(workspacePath)) {
                  currentDiagnostics[filePath] = list;
                }
              });
              final hasErrors = currentDiagnostics.values.any(
                (list) =>
                    list.any((d) => d.severity == CodeDiagnosticSeverity.error),
              );

              if (hasErrors) {
                final errorReport = _formatDiagnosticsForPrompt(
                  currentDiagnostics,
                  workspacePath,
                );
                nextPrompt =
                    'Статический анализ выявил ошибки компиляции:\n\n$errorReport\n\n'
                    'Исправь проблемные места точечными хирургическими правками (replace_code_block). Обязательно выведи блок <actions>!';
              } else {
                nextPrompt =
                    'Статический анализ завершен: ОШИБОК КОМПИЛЯЦИИ НЕТ (0 ошибок).\n\n'
                    'Продолжай автономное выполнение задачи по плану: переходи к реализации следующего шага и обязательно выведи действия в блоке <actions>!';
              }
              continue;
            } else if (mentionsIntent) {
              state = state.copyWith(
                activeAgentRole: 'Coder',
                currentStatusMessage: l10n.generatingCodeChanges,
              );
              nextPrompt =
                  'Ты сообщил: "$cleanContent".\n\n'
                  'Не останавливайся! Сразу выполни это действие: выведи команды или изменения файлов в формате <actions>.';
              continue;
            } else if (state.activeAgentRole == 'Coder') {
              state = state.copyWith(
                activeAgentRole: 'Validator',
                currentStatusMessage: l10n.verifyingImplementation,
              );
              nextPrompt = 'Please verify the implementation. Are there any compilation or analyzer errors? If all is good, write "Task completed".';
              continue;
            }
          }

          // Task has completed. Finish turn and stop loop.
          state = state.copyWith(
            isLoading: false,
            activeAgentRole: null,
            currentStatusMessage: null,
          );
          break;
        }

        // We have actions to execute. Evaluate risk and security.
        final allowedActions = <AIAction>[];
        final blockedActions = <AIAction>[];
        final highRiskPendingActions = <AIAction>[];

        for (final action in actions) {
          final risk = _permissionService.evaluateActionRisk(
            action,
            workspacePath,
          );

          // Check if path scope is violated (risk evaluation detects out of scope as HIGH)
          if ((action.type == 'edit' ||
                  action.type == 'create' ||
                  action.type == 'delete' ||
                  action.type == 'replace_code_block' ||
                  action.type == 'rewrite_whole_file' ||
                  action.type == 'insert_log') &&
              !_permissionService.isPathInScope(action.path, workspacePath)) {
            blockedActions.add(action);
            continue;
          }

          // Evaluate auto-approval eligibility based on Mode and Risk
          if (state.approvalMode == AiApprovalMode.fullAutonomous) {
            allowedActions.add(action);
          } else if (state.approvalMode == AiApprovalMode.semiAutonomous) {
            if (risk == AiRiskLevel.low || risk == AiRiskLevel.medium) {
              allowedActions.add(action);
            } else {
              highRiskPendingActions.add(action);
            }
          } else {
            // Manual approval mode
            highRiskPendingActions.add(action);
          }
        }

        // Handle blocked operations
        if (blockedActions.isNotEmpty) {
          final blockedText = blockedActions
              .map((a) => '- ${a.type.toUpperCase()}: ${a.path}')
              .join('\n');
          state = state.copyWith(isLoading: false, activeAgentRole: null);
          _updateMessagesAndSync([
            ...state.messages,
            ChatMessage(
              role: MessageRole.system,
              content: l10n.blockedUnsafeActions(blockedText),
              timestamp: DateTime.now(),
            ),
          ]);
          break;
        }

        // Handle manual approval gating
        if (highRiskPendingActions.isNotEmpty) {
          state = state.copyWith(
            proposedActions: [
              ...state.proposedActions,
              ...highRiskPendingActions,
              ...allowedActions,
            ],
            isLoading: false, // Stop loop to wait for user approval
            activeAgentRole: null,
          );
          _updateMessagesAndSync([
            ...state.messages,
            ChatMessage(
              role: MessageRole.system,
              content: l10n.awaitingApprovalHighRisk,
              timestamp: DateTime.now(),
            ),
          ]);
          break;
        }

        // Execute allowed/silent actions
        if (allowedActions.isNotEmpty) {
          final results = <String>[];
          for (final action in allowedActions) {
            final emoji = _getActionEmoji(action.type);
            final label = _getActionLabel(action.type);
            final target = action.path.isNotEmpty
                ? p.basename(action.path)
                : action.content;
            addLiveActivity(
              ActivityItem(
                title: '$emoji $label',
                detail: target,
                isComplete: false,
              ),
            );
            final res = await applyAction(action, runInBackground: true);
            results.add(res);
          }

          final resultsMap = <String, String>{};
          for (int i = 0; i < allowedActions.length; i++) {
            final action = allowedActions[i];
            final res = results[i];
            resultsMap[action.path.isNotEmpty ? action.path : action.content] =
                res;
          }

          final actionsListText = allowedActions
              .map(
                (a) =>
                    '- ${a.type.toUpperCase()}: ${a.path.isNotEmpty ? p.relative(a.path, from: workspacePath) : a.content}',
              )
              .join('\n');
          final feedbackContent = l10n.autopilotStepSummary(
            currentStep,
            actionsListText,
            results.join('\n'),
          );

          final taskName = state.messages.isNotEmpty
              ? state.messages.first.content
              : 'AI Assistant Task';

          final backupsToSave = Map<String, String?>.from(_currentStepBackups);
          _currentStepBackups.clear();

          _updateMessagesAndSync([
            ...state.messages,
            ChatMessage(
              role: MessageRole.system,
              content: feedbackContent,
              timestamp: DateTime.now(),
              taskName: taskName,
              stepNumber: currentStep,
              totalSteps: maxSteps,
              executedActions: allowedActions,
              actionResults: resultsMap,
              isStepSummary: true,
              fileBackups: backupsToSave,
            ),
          ]);

          final isReadOnlyBatch = allowedActions.every(_isReadOnlyAction);
          if (isReadOnlyBatch) {
            final resultsText = allowedActions
                .asMap()
                .map(
                  (idx, act) => MapEntry(
                    idx,
                    '[Результат действия ${act.type} для ${act.path.isNotEmpty ? act.path : act.content}]\n${results[idx]}',
                  ),
                )
                .values
                .join('\n\n');
            nextPrompt =
                '$nextPrompt\n\n$resultsText\n\nПожалуйста, ответь на вопрос пользователя или продолжи анализ задачи на основе полученных данных.';
            continue;
          }

          // Transition to Validator to verify the compile state for modifications
          state = state.copyWith(
            activeAgentRole: 'Validator',
            currentStatusMessage: l10n.runningStaticAnalysis,
          );

          // Trigger compiler analysis first and await it
          await _ref.read(analysisServiceProvider).runAnalysis();

          // Auto-run tests if available
          final testOutput = await _runTestsIfAvailable(workspacePath);
          if (testOutput != null) {
            _updateMessagesAndSync([
              ...state.messages,
              ChatMessage(
                role: MessageRole.system,
                content: '🧪 **Результат тестов:**\n```\n$testOutput\n```',
                timestamp: DateTime.now(),
                isStepSummary: true,
              ),
            ]);
          }

          // Re-fetch errors in Validator phase to see if there are issues
          final allDiagnostics = _ref.read(editorProvider).allDiagnostics;
          final currentDiagnostics = <String, List<CodeDiagnostic>>{};
          allDiagnostics.forEach((filePath, list) {
            if (workspacePath.isNotEmpty &&
                filePath.startsWith(workspacePath)) {
              currentDiagnostics[filePath] = list;
            }
          });
          final hasErrors = currentDiagnostics.values.any(
            (list) =>
                list.any((d) => d.severity == CodeDiagnosticSeverity.error),
          );
          final hasTestFailures =
              testOutput != null &&
              (testOutput.contains('Some tests failed') ||
                  testOutput.contains('[E]') ||
                  testOutput.contains('FAILED'));

          if (hasErrors || hasTestFailures) {
            final errorReport = hasErrors
                ? _formatDiagnosticsForPrompt(currentDiagnostics, workspacePath)
                : 'Flutter tests failed:\n$testOutput';
            final errorFiles = currentDiagnostics.entries
                .where(
                  (e) => e.value.any(
                    (d) => d.severity == CodeDiagnosticSeverity.error,
                  ),
                )
                .map((e) => e.key)
                .toSet();

            // Anti-loop: check if same files/failures are failing again
            if (lastErrorFiles.isNotEmpty &&
                (errorFiles.isEmpty ||
                    errorFiles.containsAll(lastErrorFiles))) {
              consecutiveErrorFixAttempts++;
            } else {
              consecutiveErrorFixAttempts = 1;
              lastErrorFiles = errorFiles;
            }

            if (consecutiveErrorFixAttempts > maxErrorFixAttempts) {
              // Stuck in a loop — stop and report to user
              state = state.copyWith(
                isLoading: false,
                activeAgentRole: null,
                currentStatusMessage: null,
                canRollback: _lastCheckpointRef != null,
              );
              _updateMessagesAndSync([
                ...state.messages,
                ChatMessage(
                  role: MessageRole.system,
                  content: l10n.agentFailedToFixErrors(
                    maxErrorFixAttempts,
                    errorReport,
                  ),
                  timestamp: DateTime.now(),
                ),
              ]);
              break;
            }

            state = state.copyWith(
              activeAgentRole: 'Coder',
              currentStatusMessage: hasErrors
                  ? l10n.fixingCompilationErrors
                  : 'Устранение падения тестов...',
            );
            nextPrompt =
                'Validation found ${hasErrors ? "compilation errors" : "failing tests"} (attempt $consecutiveErrorFixAttempts/$maxErrorFixAttempts).\n\n'
                '**Exact error/test report:**\n$errorReport\n\n'
                'CRITICAL RULES FOR FIXING ERRORS:\n'
                '1. NEVER rewrite the whole file (DO NOT use "rewrite_whole_file")!\n'
                '2. Use surgical fixes: use "replace_code_block" with exact "search_block" and "replace_block" for ONLY the broken lines.\n'
                '3. If needed, read the file first with "read_file" to see the exact context before editing.';
          } else {
            consecutiveErrorFixAttempts = 0;
            lastErrorFiles = {};
            // Code applied and verified cleanly without any compilation or test errors.
            state = state.copyWith(
              isLoading: false,
              activeAgentRole: null,
              currentStatusMessage: null,
              canRollback: _lastCheckpointRef != null,
            );
            break;
          }
        }
      }

      // Preserve _lastCheckpointRef so user can roll back if needed
    } catch (e) {
      if (_lastCheckpointRef != null) {
        try {
          final gitService = _ref.read(gitServiceProvider);
          final rolled = await gitService.rollbackAgentCheckpoint(
            _lastCheckpointRef,
          );
          if (rolled) {
            _updateMessagesAndSync([
              ...state.messages,
              ChatMessage(
                role: MessageRole.system,
                content: '⚠️ Ошибка агента. Выполнен откат изменений через Git checkpoint.',
                timestamp: DateTime.now(),
              ),
            ]);
          }
        } catch (rollbackErr) {
          debugPrint('[AINotifier] Rollback failed: $rollbackErr');
        }
        _lastCheckpointRef = null;
      }
      final cleanError = e.toString().replaceAll('Exception: ', '');
      _updateMessagesAndSync([
        ...state.messages,
        ChatMessage(
          role: MessageRole.assistant,
          content: '❌ **Ошибка ИИ-ассистента:**\n\n$cleanError',
          timestamp: DateTime.now(),
        ),
      ]);
      state = state.copyWith(
        isLoading: false,
        error: cleanError,
        activeAgentRole: null,
        currentStatusMessage: null,
        canRollback: false,
      );
    }
  }

  Future<String?> _runTestsIfAvailable(String workspacePath) async {
    final pubspec = File(p.join(workspacePath, 'pubspec.yaml'));
    if (!await pubspec.exists()) return null;

    final testDir = Directory(p.join(workspacePath, 'test'));
    if (!await testDir.exists()) return null;

    try {
      final runtime = _ref.read(runtimeServiceProvider);
      final result = await runtime.runCommand(
        'cd "$workspacePath" && flutter test 2>&1 || dart test 2>&1',
      );
      return result.isEmpty ? 'Tests passed (no output)' : result;
    } catch (e) {
      return null;
    }
  }

  List<AIAction> _parseActions(String text) {
    final List<AIAction> actions = [];
    final workspacePath = _ref.read(workspaceProvider).currentPath;

    // Strip internal thoughts before parsing actions
    final cleanText = text.replaceAll(
      RegExp(r'<thought>[\s\S]*?</thought>', caseSensitive: false),
      '',
    );

    // ── 0. Parse Aider / Antigravity SEARCH/REPLACE blocks ─────────────────
    final searchReplaceRegex = RegExp(
      r'(?:(?:###\s*|File:\s*|Файл:\s*|//\s*|#\s*)?([a-zA-Z0-9_\-\.\/]+\.[a-zA-Z0-9]+)\s*\n)?'
      r'<<<<<<< SEARCH\r?\n([\s\S]*?)\r?\n=======\r?\n([\s\S]*?)\r?\n>>>>>>> REPLACE',
      caseSensitive: false,
    );

    final srMatches = searchReplaceRegex.allMatches(cleanText).toList();
    if (srMatches.isNotEmpty) {
      String? defaultFile;
      final fileMatch = RegExp(r'([a-zA-Z0-9_\-\.\/]+\.[a-zA-Z0-9]+)')
          .firstMatch(cleanText);
      if (fileMatch != null) defaultFile = fileMatch.group(1);

      for (final m in srMatches) {
        final capturedFile = m.group(1)?.trim() ?? defaultFile;
        final searchBlock = m.group(2) ?? '';
        final replaceBlock = m.group(3) ?? '';
        if (capturedFile != null && searchBlock.isNotEmpty) {
          String fullPath = capturedFile;
          if (workspacePath != null && !p.isAbsolute(fullPath)) {
            fullPath = p.join(workspacePath, fullPath);
          }
          final action = AIAction(
            type: 'replace_code_block',
            path: fullPath,
            content: replaceBlock,
            oldText: searchBlock,
            newText: replaceBlock,
            description: 'Точечное исправление в ${p.basename(fullPath)}',
          );
          _computeActionDiffs(action);
          actions.add(action);
        }
      }
      if (actions.isNotEmpty) return actions;
    }

    final regExp = RegExp(
      r'<actions>([\s\S]*?)<\/actions>',
      caseSensitive: false,
    );
    var matches = regExp.allMatches(cleanText);

    if (matches.isEmpty) {
      final singularRegExp = RegExp(
        r'<action>([\s\S]*?)<\/action>',
        caseSensitive: false,
      );
      matches = singularRegExp.allMatches(cleanText);
    }

    final List<String> candidateBlocks = [];
    for (final match in matches) {
      candidateBlocks.add(match.group(1)?.trim() ?? '');
    }

    if (candidateBlocks.isEmpty) {
      final jsonArrayRegExp = RegExp(r'\[\s*\{\s*"type"[\s\S]*?\}\s*\]');
      final arrayMatch = jsonArrayRegExp.firstMatch(cleanText);
      if (arrayMatch != null) {
        candidateBlocks.add(arrayMatch.group(0)!);
      }
    }

    for (var jsonStr in candidateBlocks) {
      try {
        if (jsonStr.contains('```')) {
          jsonStr = jsonStr
              .split('\n')
              .where(
                (line) => !line.trim().startsWith(
                  RegExp(r'```(json)?', caseSensitive: false),
                ),
              )
              .join('\n')
              .trim();
        }

        final decoded = jsonDecode(jsonStr);
        final List<dynamic> jsonList;
        if (decoded is List) {
          jsonList = decoded;
        } else if (decoded is Map) {
          jsonList = [decoded];
        } else {
          jsonList = [];
        }
        for (final item in jsonList) {
          final actionJson = Map<String, dynamic>.from(item);
          final rawPath = actionJson['path'] as String?;
          if (rawPath != null && rawPath.isNotEmpty && workspacePath != null) {
            if (!p.isAbsolute(rawPath)) {
              actionJson['path'] = p.join(workspacePath, rawPath);
            }
          }
          final action = AIAction.fromJson(actionJson);
          _computeActionDiffs(action);
          actions.add(action);
        }
      } catch (e) {
        debugPrint('Error parsing AI actions: $e');
      }
    }

    // XML-style tool calls (<invoke name="..."> inside <dots_function_call>, <function_call>, etc.)
    if (actions.isEmpty) {
      final invokeRegExp = RegExp(
        r'''<invoke\s+name=['"]([^'"]+)['"]>([\s\S]*?)</invoke>''',
        caseSensitive: false,
      );
      for (final match in invokeRegExp.allMatches(cleanText)) {
        final toolName = match.group(1)?.trim() ?? '';
        final body = match.group(2) ?? '';

        String? extractTag(String tag) {
          final m = RegExp(
            '<$tag>([\\s\\S]*?)</$tag>',
            caseSensitive: false,
          ).firstMatch(body);
          return m?.group(1)?.trim();
        }

        String actionType = toolName.toLowerCase();
        if (actionType == 'bash' ||
            actionType == 'terminal' ||
            actionType == 'run_command' ||
            actionType == 'sh') {
          actionType = 'command';
        }

        String rawPath = extractTag('path') ?? extractTag('file') ?? '';
        String content =
            extractTag('content') ??
            extractTag('command') ??
            extractTag('cmd') ??
            extractTag('query') ??
            '';
        final description = extractTag('description') ?? '';
        final searchBlock = extractTag('search_block') ?? extractTag('search');
        final replaceBlock =
            extractTag('replace_block') ?? extractTag('replace');

        if (actionType == 'command' && content.isEmpty) {
          content = body
              .replaceAll(
                RegExp(
                  r'<description>[\s\S]*?<\/description>',
                  caseSensitive: false,
                ),
                '',
              )
              .trim();
        }

        if (rawPath.isNotEmpty &&
            workspacePath != null &&
            !p.isAbsolute(rawPath)) {
          rawPath = p.join(workspacePath, rawPath);
        }

        final actionMap = <String, dynamic>{
          'type': actionType,
          'path': rawPath,
          'content': content,
          'description': description.isNotEmpty
              ? description
              : 'Вызов инструмента $toolName',
        };
        if (searchBlock != null) actionMap['search_block'] = searchBlock;
        if (replaceBlock != null) actionMap['replace_block'] = replaceBlock;

        try {
          final action = AIAction.fromJson(actionMap);
          actions.add(action);
        } catch (e) {
          debugPrint('Error parsing XML action ($toolName): $e');
        }
      }
    }

    // Also support <tool_call> JSON format
    if (actions.isEmpty) {
      final toolCallRegExp = RegExp(
        r'<tool_call>([\s\S]*?)<\/tool_call>',
        caseSensitive: false,
      );
      for (final match in toolCallRegExp.allMatches(cleanText)) {
        final raw = match.group(1)?.trim() ?? '';
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic>) {
            final name = (decoded['name'] ?? decoded['type'] ?? '').toString();
            final args = decoded['arguments'] ?? decoded['params'] ?? {};
            if (name.isNotEmpty && args is Map) {
              String type = name.toLowerCase();
              if (type == 'bash' ||
                  type == 'terminal' ||
                  type == 'run_command' ||
                  type == 'sh')
                type = 'command';
              String path = (args['path'] ?? args['file'] ?? '').toString();
              final content =
                  (args['content'] ??
                          args['command'] ??
                          args['cmd'] ??
                          args['query'] ??
                          '')
                      .toString();
              final desc = (args['description'] ?? 'Инструмент $name')
                  .toString();
              if (path.isNotEmpty &&
                  workspacePath != null &&
                  !p.isAbsolute(path)) {
                path = p.join(workspacePath, path);
              }
              actions.add(
                AIAction(
                  type: type,
                  path: path,
                  content: content,
                  description: desc,
                  oldText:
                      args['search_block']?.toString() ??
                      args['old_text']?.toString(),
                  newText:
                      args['replace_block']?.toString() ??
                      args['new_text']?.toString(),
                ),
              );
            }
          }
        } catch (_) {}
      }
    }

    // Special token tool calls (<|tool_call_start|>...<|tool_call_end|>, etc.)
    // or bare function call lists: [read_file(...), ...]
    if (actions.isEmpty) {
      final parsed = _parseSpecialToolCalls(cleanText, workspacePath);
      for (final a in parsed) {
        _computeActionDiffs(a);
        actions.add(a);
      }
    }

    return actions;
  }

  List<AIAction> _parseSpecialToolCalls(String text, String? workspacePath) {
    final actions = <AIAction>[];

    final toolBlockRegex = RegExp(
      r'(?:<\|tool_call_start\|>|<\|tool_call_begin\|>|<tool_call>|<\|action_start\|>)([\s\S]*?)(?:<\|tool_call_end\|>|<\|tool_call_finish\|>|</tool_call>|<\|action_end\|>|$)',
      caseSensitive: false,
    );

    final List<String> candidateBlocks = [];
    for (final match in toolBlockRegex.allMatches(text)) {
      final block = match.group(1)?.trim();
      if (block != null && block.isNotEmpty) {
        candidateBlocks.add(block);
      }
    }

    if (candidateBlocks.isEmpty) {
      final listFuncRegex = RegExp(r'\[\s*[a-zA-Z0-9_\-]+\s*\([\s\S]*?\)\s*\]');
      final match = listFuncRegex.firstMatch(text);
      if (match != null) {
        candidateBlocks.add(match.group(0)!);
      }
    }

    for (final block in candidateBlocks) {
      // 1. Try JSON
      try {
        var jsonStr = block;
        if (jsonStr.contains('```')) {
          jsonStr = jsonStr
              .split('\n')
              .where(
                (l) => !l.trim().startsWith(
                  RegExp(r'```(json)?', caseSensitive: false),
                ),
              )
              .join('\n')
              .trim();
        }
        final decoded = jsonDecode(jsonStr);
        final List<dynamic> list = decoded is List ? decoded : [decoded];
        for (final item in list) {
          if (item is Map) {
            final map = Map<String, dynamic>.from(item);
            final name = (map['name'] ?? map['type'] ?? '').toString();
            final args = map['arguments'] is Map
                ? Map<String, dynamic>.from(map['arguments'])
                : (map['params'] is Map
                      ? Map<String, dynamic>.from(map['params'])
                      : map);
            final act = _buildActionFromCall(name, args, workspacePath);
            if (act != null) actions.add(act);
          }
        }
        if (actions.isNotEmpty) continue;
      } catch (_) {}

      // 2. Python-style function call syntax: name(k=v, ...)
      final funcRegex = RegExp(
        r'([a-zA-Z0-9_\-]+)\s*\(([\s\S]*?)\)(?=\s*(?:,|$|\]|\n))',
      );
      for (final fm in funcRegex.allMatches(block)) {
        final name = fm.group(1)?.trim() ?? '';
        final argsStr = fm.group(2)?.trim() ?? '';
        final args = <String, String>{};

        final argRegex = RegExp(
          r'''([a-zA-Z0-9_]+)\s*=\s*(?:"""([\s\S]*?)"""|'''
          r"'''([\s\S]*?)'''"
          r'''|"([^"\\]*(?:\\.[^"\\]*)*)"|'([^'\\]*(?:\\.[^'\\]*)*)'|([^,)]*))''',
        );
        for (final am in argRegex.allMatches(argsStr)) {
          final key = am.group(1)!.trim();
          var val =
              am.group(2) ??
              am.group(3) ??
              am.group(4) ??
              am.group(5) ??
              am.group(6) ??
              '';
          val = val
              .replaceAll(r'\"', '"')
              .replaceAll(r"\'", "'")
              .replaceAll(r'\n', '\n');
          args[key] = val.trim();
        }

        if (args.isEmpty && argsStr.isNotEmpty) {
          final posMatch = RegExp(r'''^['"]([\s\S]*?)['"]$''')
              .firstMatch(argsStr);
          if (posMatch != null) {
            args['path'] = posMatch.group(1)!;
          }
        }

        final act = _buildActionFromCall(name, args, workspacePath);
        if (act != null) actions.add(act);
      }
    }

    // Deduplicate identical actions in this batch
    final uniqueActions = <AIAction>[];
    final seen = <String>{};
    for (final a in actions) {
      final key = '${a.type}:${a.path}:${a.content}';
      if (seen.add(key)) {
        uniqueActions.add(a);
      }
    }
    return uniqueActions;
  }

  AIAction? _buildActionFromCall(
    String rawName,
    Map<dynamic, dynamic> args,
    String? workspacePath,
  ) {
    if (rawName.isEmpty) return null;
    String type = rawName.toLowerCase();
    String path = (args['path'] ?? args['file'] ?? args['target'] ?? '')
        .toString()
        .trim();
    String content =
        (args['content'] ??
                args['code'] ??
                args['command'] ??
                args['cmd'] ??
                args['query'] ??
                '')
            .toString()
            .trim();
    final String? oldText =
        args['old_string']?.toString() ??
        args['search_block']?.toString() ??
        args['search']?.toString() ??
        args['old_text']?.toString();
    final String? newText =
        args['new_string']?.toString() ??
        args['replace_block']?.toString() ??
        args['replace']?.toString() ??
        args['new_text']?.toString();
    String desc = args['description']?.toString() ?? '';

    if (type == 'read_file' || type == 'cat' || type == 'view_file') {
      type = 'read_file';
      desc = desc.isNotEmpty ? desc : 'Чтение файла ${p.basename(path)}';
    } else if (type == 'write_file' ||
        type == 'create_file' ||
        type == 'save_file' ||
        type == 'create') {
      type = 'create';
      desc = desc.isNotEmpty ? desc : 'Создание файла ${p.basename(path)}';
    } else if (type == 'edit_file' ||
        type == 'replace_code_block' ||
        type == 'replace' ||
        type == 'edit') {
      type = 'replace_code_block';
      desc = desc.isNotEmpty
          ? desc
          : 'Точечное исправление в ${p.basename(path)}';
    } else if (type == 'rewrite_whole_file') {
      type = 'rewrite_whole_file';
      desc = desc.isNotEmpty ? desc : 'Перезапись файла ${p.basename(path)}';
    } else if (type == 'delete_file' || type == 'delete' || type == 'rm') {
      type = 'delete';
      desc = desc.isNotEmpty ? desc : 'Удаление файла ${p.basename(path)}';
    } else if (type == 'flutter_analyze' ||
        type == 'dart_analyze' ||
        type == 'analyze') {
      type = 'command';
      content = (type == 'dart_analyze') ? 'dart analyze' : 'flutter analyze';
      path = '';
      desc = 'Статический анализ проекта';
    } else if (type == 'flutter_test' ||
        type == 'dart_test' ||
        type == 'test') {
      type = 'command';
      content = (type == 'dart_test') ? 'dart test' : 'flutter test';
      path = '';
      desc = 'Запуск тестов';
    } else if (type == 'run_command' ||
        type == 'bash' ||
        type == 'terminal' ||
        type == 'sh' ||
        type == 'exec' ||
        type == 'command') {
      type = 'command';
      content = content.isNotEmpty ? content : path;
      path = '';
      desc = desc.isNotEmpty ? desc : 'Команда: $content';
    } else if (type == 'list_dir' ||
        type == 'list_directory' ||
        type == 'ls' ||
        type == 'dir') {
      type = 'list_dir';
      desc = desc.isNotEmpty ? desc : 'Просмотр каталога ${p.basename(path)}';
    } else if (type == 'grep_search' ||
        type == 'search_code' ||
        type == 'find_in_files' ||
        type == 'grep') {
      type = 'grep_search';
      content = content.isNotEmpty ? content : path;
      path = '';
      desc = desc.isNotEmpty ? desc : 'Поиск: $content';
    } else if (type == 'find_symbols' || type == 'search_symbols') {
      type = 'find_symbols';
      content = content.isNotEmpty ? content : path;
      path = '';
      desc = desc.isNotEmpty ? desc : 'Поиск символов: $content';
    } else if (type == 'web_search') {
      type = 'web_search';
      content = content.isNotEmpty ? content : path;
      path = '';
      desc = desc.isNotEmpty ? desc : 'Поиск в сети: $content';
    } else if (type == 'web_fetch') {
      type = 'web_fetch';
      path = path.isNotEmpty ? path : content;
      content = '';
      desc = desc.isNotEmpty ? desc : 'Загрузка URL: $path';
    }

    if (path.isNotEmpty && workspacePath != null && !p.isAbsolute(path)) {
      path = p.join(workspacePath, path);
    }

    return AIAction(
      type: type,
      path: path,
      content: content,
      description: desc,
      oldText: oldText,
      newText: newText,
    );
  }

  /// Robust targeted replacement matching exact, trimmed, CRLF-normalized,
  /// or line-by-line whitespace-tolerant code blocks.
  static String? performTargetedReplacement(
    String original,
    String search,
    String replace,
  ) {
    if (search.isEmpty) return null;

    // 1. Exact match
    if (original.contains(search)) {
      return original.replaceFirst(search, replace);
    }

    // 2. Trimmed match
    if (search.trim().isNotEmpty && original.contains(search.trim())) {
      return original.replaceFirst(search.trim(), replace.trim());
    }

    // 3. Line-ending normalization (\r\n -> \n)
    final normOriginal = original.replaceAll('\r\n', '\n');
    final normSearch = search.replaceAll('\r\n', '\n');
    final normReplace = replace.replaceAll('\r\n', '\n');
    if (normOriginal.contains(normSearch)) {
      final replaced = normOriginal.replaceFirst(normSearch, normReplace);
      return original.contains('\r\n')
          ? replaced.replaceAll('\n', '\r\n')
          : replaced;
    }
    if (normSearch.trim().isNotEmpty &&
        normOriginal.contains(normSearch.trim())) {
      final replaced = normOriginal.replaceFirst(
        normSearch.trim(),
        normReplace.trim(),
      );
      return original.contains('\r\n')
          ? replaced.replaceAll('\n', '\r\n')
          : replaced;
    }

    // 4. Line-by-line whitespace & indentation tolerant match
    final origLines = normOriginal.split('\n');
    final searchLines = normSearch
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .toList();
    if (searchLines.isNotEmpty && origLines.length >= searchLines.length) {
      final cleanSearchLines = searchLines.map((l) => l.trim()).toList();
      for (int i = 0; i <= origLines.length - cleanSearchLines.length; i++) {
        bool match = true;
        for (int j = 0; j < cleanSearchLines.length; j++) {
          if (origLines[i + j].trim() != cleanSearchLines[j]) {
            match = false;
            break;
          }
        }
        if (match) {
          final before = origLines.sublist(0, i);
          final after = origLines.sublist(i + cleanSearchLines.length);
          final replaceLines = normReplace.split('\n');
          final result = [...before, ...replaceLines, ...after].join('\n');
          return original.contains('\r\n')
              ? result.replaceAll('\n', '\r\n')
              : result;
        }
      }
    }

    return null;
  }

  void _computeActionDiffs(AIAction action) {
    if (action.type == 'edit' ||
        action.type == 'replace_code_block' ||
        action.type == 'rewrite_whole_file') {
      try {
        final file = File(action.path);
        if (file.existsSync()) {
          final original = file.readAsStringSync();
          final targetPreview =
              (action.oldText != null && action.oldText!.isNotEmpty)
              ? (performTargetedReplacement(
                      original,
                      action.oldText!,
                      action.newText ?? action.content,
                    ) ??
                    original)
              : (action.content.isNotEmpty
                    ? action.content
                    : (action.newText ?? original));
          final dmp = DiffMatchPatch();
          final diffs = dmp.diff(original, targetPreview);
          dmp.diffCleanupSemantic(diffs);
          int additions = 0;
          int deletions = 0;
          for (final d in diffs) {
            final lineCount =
                '\n'.allMatches(d.text).length + (d.text.isNotEmpty ? 1 : 0);
            if (d.operation == DIFF_INSERT) {
              additions += lineCount;
            } else if (d.operation == DIFF_DELETE) {
              deletions += lineCount;
            }
          }
          action.additions = additions;
          action.deletions = deletions;
        }
      } catch (_) {}
    } else if (action.type == 'create') {
      final lineCount =
          '\n'.allMatches(action.content).length +
          (action.content.isNotEmpty ? 1 : 0);
      action.additions = lineCount;
      action.deletions = 0;
    }
  }

  int _estimateTokens(String text) {
    if (text.isEmpty) return 0;
    return (text.length / 4).ceil() + (text.split(' ').length);
  }

  void clear() {
    _contextCompressor.reset();
    state = AIState();
  }

  /// Форматирует диагностику LSP в читаемый список ошибок для промпта
  String _formatDiagnosticsForPrompt(
    Map<String, List<CodeDiagnostic>> diagnostics,
    String? workspacePath,
  ) {
    final lines = <String>[];
    for (final entry in diagnostics.entries) {
      final errors = entry.value.where(
        (d) => d.severity == CodeDiagnosticSeverity.error,
      );
      if (errors.isEmpty) continue;
      final relPath =
          workspacePath != null && entry.key.startsWith(workspacePath)
          ? p.relative(entry.key, from: workspacePath)
          : entry.key;
      for (final diag in errors) {
        final line = (diag.range.index + 1).toString();
        final col = (diag.range.start + 1).toString();
        lines.add('$relPath:$line:$col  ERROR  ${diag.message}');
      }
    }
    return lines.isEmpty ? '(no errors)' : lines.join('\n');
  }

  String _mapActionToActivityTitle(String type) {
    switch (type) {
      case 'command':
        return 'Bash';
      case 'edit':
      case 'create':
      case 'rewrite_whole_file':
      case 'replace_code_block':
      case 'delete':
        return 'Write';
      case 'read_file':
        return 'Read';
      case 'grep_search':
      case 'list_dir':
      case 'find_symbols':
      case 'web_search':
      case 'web_fetch':
        return 'Search';
      case 'qa_inspect_ui':
      case 'qa_get_errors':
      case 'qa_take_screenshot':
        return 'QA Inspect';
      case 'qa_tap':
      case 'qa_audit':
      case 'qa_clear_errors':
        return 'QA Test';
      default:
        return 'Action';
    }
  }

  Future<String> applyAction(
    AIAction action, {
    bool runInBackground = true,
  }) async {
    final l10n = _ref.read(localizationsProvider);
    final workspacePath = _ref.read(workspaceProvider).currentPath;

    final relPath =
        workspacePath != null && action.path.startsWith(workspacePath)
        ? p.relative(action.path, from: workspacePath)
        : action.path;

    final activityTitle = _mapActionToActivityTitle(action.type);
    final activityDetail = action.type == 'command'
        ? action.content
        : (relPath.isNotEmpty ? relPath : action.content);
    final actItem = ActivityItem(
      title: activityTitle,
      detail: activityDetail,
      isComplete: false,
      isCommand: action.type == 'command',
    );
    addLiveActivity(actItem);

    final actionStepMessage = ChatMessage(
      role: MessageRole.system,
      content: _getActionFriendlyLogText(action, workspacePath ?? ''),
      timestamp: DateTime.now(),
      isActionStep: true,
      actionStepType: action.type,
      actionStepPath: relPath.isNotEmpty ? relPath : action.content,
    );
    _updateMessagesAndSync([...state.messages, actionStepMessage]);

    if (state.isLoading) {
      String statusMsg;
      switch (action.type) {
        case 'read_file':
          statusMsg = l10n.readingFile(relPath);
          break;
        case 'edit':
        case 'create':
        case 'replace_code_block':
        case 'rewrite_whole_file':
        case 'insert_log':
          statusMsg = l10n.savingFile(relPath);
          break;
        case 'delete':
          statusMsg = l10n.deletingFile(relPath);
          break;
        case 'command':
          statusMsg = l10n.runningCommandStatus(action.content);
          break;
        case 'grep_search':
          statusMsg = l10n.searchingCode(action.content);
          break;
        case 'list_dir':
          statusMsg = l10n.listingDirectory(relPath);
          break;
        case 'find_symbols':
          statusMsg = l10n.findingSymbols(action.content);
          break;
        case 'web_search':
          statusMsg = l10n.searchingWeb(action.content);
          break;
        case 'web_fetch':
          statusMsg = l10n.fetchingWebPage(action.path);
          break;
        case 'mcp':
          statusMsg = 'MCP Server ${action.server} -> ${action.tool}...';
          break;
        default:
          statusMsg = l10n.executingAction;
      }
      state = state.copyWith(currentStatusMessage: statusMsg);
    }

    // Safety guard
    if (workspacePath != null &&
        (action.type == 'edit' ||
            action.type == 'create' ||
            action.type == 'delete' ||
            action.type == 'replace_code_block' ||
            action.type == 'rewrite_whole_file' ||
            action.type == 'insert_log') &&
        !_permissionService.isPathInScope(action.path, workspacePath)) {
      return l10n.safetyGuardFileOutsideWorkspace;
    }

    try {
      switch (action.type) {
        case 'read_file':
          // Агент запрашивает содержимое файла перед правкой
          final targetFile = File(action.path);
          if (!await targetFile.exists()) {
            return l10n.fileNotFound(action.path);
          }
          final content = await targetFile.readAsString();
          // Отмечаем что агент прочитал файл (для проводника)
          final relPath =
              workspacePath != null && action.path.startsWith(workspacePath)
              ? p.relative(action.path, from: workspacePath)
              : action.path;
          if (!state.agentReadFiles.contains(action.path)) {
            state = state.copyWith(
              agentReadFiles: [...state.agentReadFiles, action.path],
            );
          }
          final lineCount = '\n'.allMatches(content).length + 1;
          final truncatedSuffix = content.length > 8000
              ? '\n\n${l10n.fileTruncatedSuffix(lineCount)}'
              : '';
          final truncated = content.length > 8000
              ? '${content.substring(0, 8000)}$truncatedSuffix'
              : content;
          return l10n.fileContentsHeader(relPath, lineCount, truncated);
        case 'replace_code_block':
        case 'edit':
        case 'create':
        case 'rewrite_whole_file':
        case 'insert_log':
          final file = File(action.path);
          String originalContent = '';
          if (await file.exists()) {
            originalContent = await file.readAsString();
            if (!_currentStepBackups.containsKey(action.path)) {
              _currentStepBackups[action.path] = originalContent;
            }
          } else {
            if (!_currentStepBackups.containsKey(action.path)) {
              _currentStepBackups[action.path] = null;
            }
          }
          // Ensure parent dir exists
          await file.parent.create(recursive: true);

          String updatedContent = action.content;
          if (action.type == 'replace_code_block' ||
              (action.type == 'edit' &&
                  action.oldText != null &&
                  action.oldText!.isNotEmpty)) {
            final searchBlock = action.oldText ?? '';
            final replaceBlock = action.newText ?? action.content;
            final replaced = performTargetedReplacement(
              originalContent,
              searchBlock,
              replaceBlock,
            );
            if (replaced != null) {
              updatedContent = replaced;
            } else {
              removeAction(action);
              return 'Блок кода для точечной замены не найден в файле $relPath.\n'
                  'Убедитесь, что блок SEARCH точно совпадает с текущим содержимым файла (используйте read_file для проверки актуального кода).';
            }
          } else if (action.type == 'edit') {
            // Guard against accidental whole-file overwrite by snippets
            if (originalContent.isNotEmpty) {
              final origLinesCount = originalContent.split('\n').length;
              final newLinesCount = action.content.split('\n').length;
              final isSnippet =
                  action.content.contains('// ...') ||
                  action.content.contains('/* ... */') ||
                  action.content.contains('# ...') ||
                  action.content.contains('// rest of') ||
                  action.content.contains('// существующий') ||
                  (origLinesCount > 15 &&
                      newLinesCount < origLinesCount * 0.45);
              if (isSnippet) {
                removeAction(action);
                return 'Защита от перезаписи: файл $relPath ($origLinesCount строк) не был заменен коротким фрагментом кода ($newLinesCount строк).\n'
                    'Пожалуйста, используйте точечную замену SEARCH/REPLACE или replace_code_block для изменений конкретных строк.';
              }
            }
            updatedContent = action.content;
          } else if (action.type == 'insert_log') {
            final logStatement = action.content.isNotEmpty
                ? action.content
                : (action.newText ?? '');
            if (action.oldText != null &&
                action.oldText!.isNotEmpty &&
                originalContent.contains(action.oldText!)) {
              updatedContent = originalContent.replaceFirst(
                action.oldText!,
                '${action.oldText!}\n$logStatement',
              );
            } else {
              updatedContent = '$originalContent\n$logStatement';
            }
          } else if (updatedContent.isEmpty &&
              action.newText != null &&
              action.newText!.isNotEmpty) {
            updatedContent = action.newText!;
          }

          // Write new content to disk
          await file.writeAsString(updatedContent);
          // Open in editor in normal view with the applied content
          await _ref
              .read(editorProvider.notifier)
              .openFile(action.path, isDiffView: false);
          _refreshFileExplorer(action.path);
          removeAction(action);
          return l10n.fileSuccessfullyWritten(action.path);
        case 'delete':
          final file = File(action.path);
          if (await file.exists()) {
            if (!_currentStepBackups.containsKey(action.path)) {
              _currentStepBackups[action.path] = await file.readAsString();
            }
            await file.delete(recursive: true);
          }
          _refreshFileExplorer(action.path);
          removeAction(action);
          return l10n.fileSuccessfullyDeleted(action.path);
        case 'command':
          final cmdText = action.content.trim().toLowerCase();

          // Skip empty commands
          if (cmdText.isEmpty) {
            removeAction(action);
            return 'Skipped empty command';
          }

          // Double safety check
          final paths = _permissionService.extractPathCandidates(
            action.content,
          );
          for (final path in paths) {
            final absPath = p.isAbsolute(path)
                ? path
                : p.join(workspacePath ?? '', path);
            if (workspacePath != null &&
                !_permissionService.isPathInScope(absPath, workspacePath)) {
              return l10n.commandRefPathOutsideWorkspace;
            }
          }

          const blacklist = [
            'rm -rf /',
            'rm -rf ~',
            'rm -rf /home',
            'rm -rf /usr',
            'rm -rf /etc',
            'rm -rf /var',
            'rm -rf /boot',
            'dd ',
            'mkfs',
            'shutdown',
            'reboot',
            'chmod -r 777 /',
          ];
          bool isBlocked = false;
          String blockedReason = '';
          for (final pattern in blacklist) {
            if (cmdText.contains(pattern)) {
              isBlocked = true;
              blockedReason = pattern;
              break;
            }
          }
          if (isBlocked) {
            removeAction(action);
            return l10n.commandBlockedUnsafe(blockedReason);
          }

          if (runInBackground) {
            final runtime = _ref.read(runtimeServiceProvider);
            final result = await runtime.runCommand(
              action.content,
              workingDirectory: workspacePath,
            );
            removeAction(action);
            return l10n.commandExecutedResult(action.content, result);
          } else {
            await _ref
                .read(terminalTabsProvider.notifier)
                .sendCommand(action.content);
            _ref.read(panelProvider.notifier).selectTab(PanelTab.terminal);
            removeAction(action);
            return l10n.commandSentToTerminal(action.content);
          }
        case 'grep_search':
          final query = action.content.trim();
          if (query.isEmpty) {
            return l10n.searchQueryEmpty;
          }
          if (workspacePath == null) {
            return l10n.workspaceNotFound;
          }
          // Запускаем в отдельном Isolate — не замораживаем UI!
          final results = await compute(_grepSearchIsolate, [
            workspacePath,
            query,
          ]);
          removeAction(action);
          if (results.isEmpty) {
            return l10n.aiSearchNoMatches(query);
          }
          return l10n.aiSearchMatchesFound(
            results.length,
            query,
            results.join('\n'),
          );
        case 'find_symbols':
          final query = action.content.trim();
          if (workspacePath == null) {
            return l10n.failedToApplyActionWithError('Workspace not found');
          }
          final symbols = _ref
              .read(symbolIndexerProvider.notifier)
              .searchSymbols(query);
          removeAction(action);
          if (symbols.isEmpty) {
            return l10n.searchSymbolsNoMatches(query);
          }
          final List<String> symbolLines = [];
          for (final symbol in symbols) {
            final symbolRelPath = p.relative(
              symbol.filePath,
              from: workspacePath,
            );
            symbolLines.add(
              l10n.searchSymbolsItem(
                symbol.type.toUpperCase(),
                symbol.name,
                symbolRelPath,
                symbol.lineNumber,
              ),
            );
          }
          return l10n.searchSymbolsMatchesFound(
            symbols.length,
            query,
            symbolLines.join('\n'),
          );
        case 'list_dir':
          final targetPath = action.path.isEmpty
              ? (workspacePath ?? '')
              : (p.isAbsolute(action.path)
                    ? action.path
                    : p.join(workspacePath ?? '', action.path));
          final directory = Directory(targetPath);
          if (!directory.existsSync()) {
            return l10n.directoryNotFound(targetPath);
          }
          final items = <String>[];
          try {
            await for (final item in directory.list(recursive: false)) {
              final name = workspacePath != null
                  ? p.relative(item.path, from: workspacePath)
                  : item.path;
              final type = item is Directory ? '[DIR]' : '[FILE]';
              items.add('$type $name');
            }
          } catch (e) {
            return l10n.failedToApplyActionWithError('reading directory: $e');
          }
          removeAction(action);
          if (items.isEmpty) {
            return l10n.directoryEmpty;
          }
          return l10n.directoryContentsHeader(items.join('\n'));
        case 'web_search':
          final searchResult = await _performWebSearch(action.content);
          removeAction(action);
          return searchResult;
        case 'web_fetch':
          final fetchResult = await _performWebFetch(action.path);
          removeAction(action);
          return fetchResult;
        case 'mcp':
          if (action.server == null || action.tool == null) {
            return l10n.mcpMissingParams;
          }
          final mcpService = _ref.read(mcpServiceProvider.notifier);
          final mcpResult = await mcpService.executeMcpTool(
            action.server!,
            action.tool!,
            action.arguments ?? {},
          );
          removeAction(action);
          return jsonEncode(mcpResult);
        case 'qa_inspect_ui':
          if (!GhostQAService.instance.isAuthorized) {
            removeAction(action);
            return 'Ghost QA Engine не активирован (требуется ключ владельца).';
          }
          final uiData = await GhostQAService.instance.inspectUiElements();
          removeAction(action);
          final elements = (uiData['elements'] as List<dynamic>?) ?? [];
          final clickables = elements
              .where((e) => e['isClickable'] == true)
              .map((e) => '• [${e['type']}] "${e['label']}" (id: ${e['id']})')
              .join('\n');
          return '🔍 **Инспекция интерфейса экрана:**\nВсего элементов: ${elements.length}\nИнтерактивные:\n$clickables';
        case 'qa_tap':
          if (!GhostQAService.instance.isAuthorized) {
            removeAction(action);
            return 'Ghost QA Engine не активирован (требуется ключ владельца).';
          }
          final query = action.content.isNotEmpty
              ? action.content
              : action.path;
          bool ok = false;
          if (query.contains(',')) {
            final parts = query.split(',');
            final x = double.tryParse(parts[0].trim());
            final y = double.tryParse(parts[1].trim());
            if (x != null && y != null) {
              ok = await GhostQAService.instance.tapAt(x, y);
            }
          } else {
            ok = await GhostQAService.instance.tapByLabel(query);
          }
          removeAction(action);
          return ok
              ? '👆 Успешный клик по элементу "$query"'
              : '⚠️ Элемент "$query" не найден на экране для клика';
        case 'qa_get_errors':
          if (!GhostQAService.instance.isAuthorized) {
            removeAction(action);
            return 'Ghost QA Engine не активирован.';
          }
          final errors = GhostQAService.instance.getErrors();
          removeAction(action);
          if (errors.isEmpty) {
            return '✅ Ошибок интерфейса / RenderFlex переполнений не зафиксировано.';
          }
          final errorList = errors
              .map((e) => '⚠️ [${e['timestamp']}] ${e['message']}')
              .join('\n\n');
          return '🚨 **Обнаружено ошибок Flutter (${errors.length}):**\n$errorList';
        case 'qa_clear_errors':
          GhostQAService.instance.clearErrors();
          removeAction(action);
          return '🧹 Журнал ошибок UI очищен.';
        case 'qa_take_screenshot':
          if (!GhostQAService.instance.isAuthorized) {
            removeAction(action);
            return 'Ghost QA Engine не активирован.';
          }
          final path = await GhostQAService.instance.saveScreenshot();
          removeAction(action);
          return path != null
              ? '📸 Скриншот экрана сохранен: $path'
              : '⚠️ Не удалось сделать скриншот';
        case 'qa_audit':
          if (!GhostQAService.instance.isAuthorized) {
            removeAction(action);
            return 'Ghost QA Engine не активирован.';
          }
          final report = await GhostQAService.instance.runAutonomousAudit();
          removeAction(action);
          return '🤖 **Отчет автономного аудита UI:**\nПроверено интерактивных элементов: ${report['audited_count']}\nНовых ошибок: ${report['total_new_errors']}';
        default:
          return l10n.unknownAction(action.type);
      }
    } catch (e) {
      final errMsg = l10n.failedToApplyActionWithError(e.toString());
      state = state.copyWith(error: errMsg);
      return errMsg;
    } finally {
      updateLiveActivity(actItem.copyWith(isComplete: true));
    }
  }

  Future<void> executeActionManually(AIAction action) async {
    removeAction(action);
    final l10n = _ref.read(localizationsProvider);
    final workspacePath = _ref.read(workspaceProvider).currentPath ?? '';
    final relPath =
        workspacePath.isNotEmpty && action.path.startsWith(workspacePath)
        ? p.relative(action.path, from: workspacePath)
        : action.path;

    final actionDesc = action.type == 'command'
        ? l10n.runningCommandLabel(action.content)
        : action.type == 'mcp'
        ? 'MCP Server ${action.server}: ${action.tool}'
        : l10n.applyingChangeLabel(relPath);

    _currentStepBackups.clear();
    final result = await applyAction(action, runInBackground: true);
    final backupsToSave = Map<String, String?>.from(_currentStepBackups);
    _currentStepBackups.clear();

    _updateMessagesAndSync([
      ...state.messages,
      ChatMessage(
        role: MessageRole.system,
        content: result,
        timestamp: DateTime.now(),
        taskName: actionDesc,
        executedActions: [action],
        actionResults: {
          action.path.isNotEmpty ? action.path : action.content: result,
        },
        isStepSummary: true,
        fileBackups: backupsToSave,
      ),
    ]);

    if (action.type == 'command') {
      final analysisPrompt =
          'Result of running command "${action.content}":\n$result\n\nAnalyze the result. If errors occurred, fix them.';
      await askAI(analysisPrompt);
    }
  }

  Future<void> executeActionsManually(List<AIAction> actions) async {
    final actionsCopy = List<AIAction>.from(actions);
    String commandResult = '';
    String lastCommand = '';
    final l10n = _ref.read(localizationsProvider);
    final workspacePath = _ref.read(workspaceProvider).currentPath ?? '';

    final resultsMap = <String, String>{};
    final executedActions = <AIAction>[];
    final allBackups = <String, String?>{};

    for (final action in actionsCopy) {
      removeAction(action);
      _currentStepBackups.clear();
      final result = await applyAction(action, runInBackground: true);
      allBackups.addAll(_currentStepBackups);

      resultsMap[action.path.isNotEmpty ? action.path : action.content] =
          result;
      executedActions.add(action);

      if (action.type == 'command') {
        commandResult = result;
        lastCommand = action.content;
      }
    }
    _currentStepBackups.clear();

    final actionsListText = executedActions
        .map((a) {
          if (a.type == 'mcp') return '- MCP: ${a.server} -> ${a.tool}';
          return '- ${a.type.toUpperCase()}: ${a.path.isNotEmpty ? p.relative(a.path, from: workspacePath) : a.content}';
        })
        .join('\n');
    final feedbackContent = l10n.autopilotStepSummary(
      1,
      actionsListText,
      resultsMap.values.join('\n'),
    );

    _updateMessagesAndSync([
      ...state.messages,
      ChatMessage(
        role: MessageRole.system,
        content: feedbackContent,
        timestamp: DateTime.now(),
        taskName: 'Manual Action Batch',
        executedActions: executedActions,
        actionResults: resultsMap,
        isStepSummary: true,
        fileBackups: allBackups,
      ),
    ]);

    // Refresh git status so explorer and git view show modified/added files immediately
    try {
      await _ref.read(gitProvider.notifier).refreshStatus();
    } catch (_) {}

    if (state.interactionMode == AiInteractionMode.autopilot) {
      if (commandResult.isNotEmpty && lastCommand.isNotEmpty) {
        final analysisPrompt =
            'Результат выполнения команды "$lastCommand":\n$commandResult\n\n'
            'Проанализируй результат. Если возникли ошибки, исправь только проблемные места точечными правками (replace_code_block). '
            'Если все успешно, переходи к следующим шагам плана.';
        await askAI(analysisPrompt);
      } else {
        final continuePrompt =
            'Изменения успешно применены (${executedActions.length} действий).\n'
            'Продолжай выполнение задачи по плану: запусти в терминале проверку (dart analyze или тесты), '
            'проверь отсутствие ошибок компиляции и переходи к реализации следующих шагов. '
            'ВАЖНО: Если обнаружены ошибки, исправляй их только точечно через "replace_code_block", не переписывай файлы целиком!';
        await askAI(continuePrompt);
      }
    } else if (commandResult.isNotEmpty && lastCommand.isNotEmpty) {
      final analysisPrompt =
          'Result of running command "$lastCommand":\n$commandResult\n\nAnalyze the result. If errors occurred, fix them.';
      await askAI(analysisPrompt);
    }
  }

  void _refreshFileExplorer(String filePath) {
    final workspacePath = _ref.read(workspaceProvider).currentPath;
    if (workspacePath == null) return;

    final parentDir = p.dirname(filePath);
    if (parentDir == workspacePath || parentDir.startsWith(workspacePath)) {
      _ref.read(fileExplorerProvider.notifier).scanDirectory(parentDir);
    }

    if (filePath.startsWith(workspacePath)) {
      _ref.read(fileExplorerProvider.notifier).scanDirectory(workspacePath);
    }
  }

  Future<void> _compressOldMessages(String? workspacePath) async {
    if (workspacePath == null) return;

    // We leave the last 10 messages. The rest are compressed.
    if (state.messages.length <= 10) return;

    final messagesToCompress = state.messages.sublist(
      0,
      state.messages.length - 10,
    );
    final history = messagesToCompress
        .map(
          (m) =>
              '${m.role == MessageRole.user ? "User" : "Agent"}: ${m.content}',
        )
        .join('\n\n');

    try {
      final prompt =
          '''
The following is an older part of our conversation history. Please summarize it concisely, keeping any important technical context, decisions, and tasks.

HISTORY:
$history
''';
      final summary = (await _aiService.sendChatMessage(prompt, [])).text;

      final checkpointFile = File(
        p.join(workspacePath, '.quantum', 'checkpoint.md'),
      );
      if (!await checkpointFile.parent.exists()) {
        await checkpointFile.parent.create(recursive: true);
      }

      String existing = '';
      if (await checkpointFile.exists()) {
        existing = '${await checkpointFile.readAsString()}\n\n';
      }
      await checkpointFile.writeAsString(
        '$existing## Checkpoint - \${DateTime.now().toIso8601String()}\n$summary',
      );

      // Remove compressed messages from state
      final remainingMessages = state.messages.sublist(
        state.messages.length - 10,
      );
      state = state.copyWith(
        messages: remainingMessages,
        totalTokens: state.totalTokens ~/ 2, // rough estimation
      );
    } catch (e) {
      debugPrint('Context compression failed: \$e');
    }
  }

  Future<void> _executeDream() async {
    final workspacePath = _ref.read(workspaceProvider).currentPath;
    if (workspacePath == null) return;

    state = state.copyWith(
      isLoading: true,
      currentStatusMessage: 'Dreaming: Extracting knowledge to memory...',
    );

    _updateMessagesAndSync([
      ...state.messages,
      ChatMessage(
        role: MessageRole.user,
        content: '/dream',
        timestamp: DateTime.now(),
      ),
    ]);

    try {
      final history = state.messages
          .map(
            (m) =>
                '${m.role == MessageRole.user ? "User" : "Agent"}: ${m.content}',
          )
          .join('\n\n');

      final prompt =
          '''
Review the recent session history below and extract all important architectural decisions, new rules, project structures, or general project knowledge that should be remembered for future sessions.
Format this as a concise Markdown document. Do not include introductory text.

HISTORY:
$history
''';

      final responseText = (await _aiService.sendChatMessage(prompt, [])).text;

      final memoryFile = File(p.join(workspacePath, '.quantum', 'memory.md'));
      if (!await memoryFile.parent.exists()) {
        await memoryFile.parent.create(recursive: true);
      }

      String existingMemory = '';
      if (await memoryFile.exists()) {
        existingMemory = '${await memoryFile.readAsString()}\n\n';
      }

      await memoryFile.writeAsString(
        '$existingMemory## Dream Entry - ${DateTime.now().toIso8601String()}\n$responseText',
      );

      _updateMessagesAndSync([
        ...state.messages,
        ChatMessage(
          role: MessageRole.system,
          content: 'Dream complete! Knowledge distilled and saved to `.quantum/memory.md`.',
          timestamp: DateTime.now(),
        ),
      ]);
    } catch (e) {
      _updateMessagesAndSync([
        ...state.messages,
        ChatMessage(
          role: MessageRole.system,
          content: 'Dream failed: $e',
          timestamp: DateTime.now(),
        ),
      ]);
    } finally {
      state = state.copyWith(isLoading: false, currentStatusMessage: null);
    }
  }

  Future<void> _executeInit() async {
    final workspacePath = _ref.read(workspaceProvider).currentPath;
    if (workspacePath == null) {
      _updateMessagesAndSync([
        ...state.messages,
        ChatMessage(
          role: MessageRole.system,
          content: 'Ошибка: проект не открыт. Откройте папку проекта и повторите /init.',
          timestamp: DateTime.now(),
        ),
      ]);
      return;
    }

    state = state.copyWith(
      isLoading: true,
      currentStatusMessage: 'Генерация .quantum/AGENTS.md...',
    );

    try {
      final agentsFile = File(p.join(workspacePath, '.quantum', 'AGENTS.md'));
      final existing = await agentsFile.exists();
      if (existing) {
        _updateMessagesAndSync([
          ...state.messages,
          ChatMessage(
            role: MessageRole.system,
            content: 'Файл `.quantum/AGENTS.md` уже существует. Удалите его вручную, если хотите перегенерировать.',
            timestamp: DateTime.now(),
          ),
        ]);
        state = state.copyWith(isLoading: false, currentStatusMessage: null);
        return;
      }

      final dir = Directory(workspacePath);
      final entries = dir.listSync(recursive: true, followLinks: false);
      final libDirs = entries
          .whereType<Directory>()
          .map((d) => p.relative(d.path, from: workspacePath))
          .where((p) => p.startsWith('lib/'))
          .toList();
      final hasPubspec = File(p.join(workspacePath, 'pubspec.yaml'))
          .existsSync();
      final hasAndroid = Directory(p.join(workspacePath, 'android'))
          .existsSync();
      final hasIos = Directory(p.join(workspacePath, 'ios')).existsSync();
      final hasWeb = Directory(p.join(workspacePath, 'web')).existsSync();
      final isFlutter = hasPubspec && (hasAndroid || hasIos || hasWeb);

      final buffer = StringBuffer();
      buffer.writeln('# Quantum IDE — Project Rules');
      buffer.writeln('> Generated by /init at ${DateTime.now().toLocal()}');
      buffer.writeln('');
      buffer.writeln('## Project Overview');
      if (isFlutter) {
        buffer.writeln('This is a Flutter/Dart project.');
      } else {
        buffer.writeln('Project type: general.');
      }
      buffer.writeln('');
      buffer.writeln('## Structure');
      buffer.writeln('```');
      for (final d in libDirs.take(20)) {
        buffer.writeln(d);
      }
      if (libDirs.length > 20)
        buffer.writeln('... and ${libDirs.length - 20} more');
      buffer.writeln('```');
      buffer.writeln('');
      buffer.writeln('## Coding Standards');
      buffer.writeln('- Use clean, type-safe code.');
      buffer.writeln(
        '- Follow the existing architecture and naming conventions.',
      );
      buffer.writeln('- Do not rewrite entire files unless necessary.');
      buffer.writeln(
        '- Run `flutter analyze` or `dart analyze` after changes.',
      );
      buffer.writeln('');
      buffer.writeln('## AI Agent Behavior');
      buffer.writeln('- Always read a file before editing it.');
      buffer.writeln('- Use minimal diffs (replace_code_block) for fixes.');
      buffer.writeln('- Do not modify files outside the workspace.');
      buffer.writeln('');

      await agentsFile.parent.create(recursive: true);
      await agentsFile.writeAsString(buffer.toString());

      _updateMessagesAndSync([
        ...state.messages,
        ChatMessage(
          role: MessageRole.system,
          content:
              '✅ Создан `.quantum/AGENTS.md`.\n\n'
              'Теперь ИИ будет автоматически учитывать эти правила во всех режимах.',
          timestamp: DateTime.now(),
        ),
      ]);
    } catch (e) {
      _updateMessagesAndSync([
        ...state.messages,
        ChatMessage(
          role: MessageRole.system,
          content: 'Ошибка создания AGENTS.md: $e',
          timestamp: DateTime.now(),
        ),
      ]);
    } finally {
      state = state.copyWith(isLoading: false, currentStatusMessage: null);
    }
  }

  Future<void> _executeRunPlan() async {
    final editorState = _ref.read(editorProvider);
    final activePath = editorState.activeFilePath;
    if (activePath == null || !activePath.contains('.quantum/plans/')) {
      _updateMessagesAndSync([
        ...state.messages,
        ChatMessage(
          role: MessageRole.system,
          content: 'Откройте файл плана из `.quantum/plans/` в редакторе и снова запустите `/runplan`.',
          timestamp: DateTime.now(),
        ),
      ]);
      return;
    }

    try {
      final planFile = File(activePath);
      final planContent = await planFile.readAsString();

      state = state.copyWith(
        interactionMode: AiInteractionMode.autopilot,
        approvalMode: AiApprovalMode.semiAutonomous,
        isLoading: true,
        currentStatusMessage: 'Выполнение плана...',
      );

      _pendingRunPlanContent =
          'Execute the following plan exactly as described:\n\n$planContent';
    } catch (e) {
      _updateMessagesAndSync([
        ...state.messages,
        ChatMessage(
          role: MessageRole.system,
          content: 'Не удалось прочитать план: $e',
          timestamp: DateTime.now(),
        ),
      ]);
    }
  }

  Future<void> _executeDiffCommand() async {
    final workspacePath = _ref.read(workspaceProvider).currentPath;
    if (workspacePath == null || workspacePath.isEmpty) {
      _updateMessagesAndSync([
        ...state.messages,
        ChatMessage(
          role: MessageRole.system,
          content: 'Откройте проект, чтобы просмотреть Git diff.',
          timestamp: DateTime.now(),
        ),
      ]);
      return;
    }

    _updateMessagesAndSync([
      ...state.messages,
      ChatMessage(
        role: MessageRole.user,
        content: '/diff',
        timestamp: DateTime.now(),
      ),
    ]);

    try {
      final runtime = _ref.read(runtimeServiceProvider);
      final stat = (await runtime.runCommand(
        'git status --short',
        workingDirectory: workspacePath,
      )).trim();
      final diffStat = (await runtime.runCommand(
        'git diff --stat',
        workingDirectory: workspacePath,
      )).trim();
      final rawDiff = (await runtime.runCommand(
        'git diff',
        workingDirectory: workspacePath,
      )).trim();

      if (stat.isEmpty && rawDiff.isEmpty) {
        _updateMessagesAndSync([
          ...state.messages,
          ChatMessage(
            role: MessageRole.assistant,
            content: '✅ **Рабочая область чиста**\n\nВ текущем репозитории нет незакоммиченных изменений (`git status` пуст).',
            timestamp: DateTime.now(),
          ),
        ]);
        return;
      }

      final truncatedDiff = rawDiff.length > 3500
          ? '${rawDiff.substring(0, 3500)}\n... (diff обрезан)'
          : rawDiff;
      final summary =
          '📊 **Текущие изменения Git (`/diff`):**\n\n'
          '**Статус файлов:**\n```text\n$stat\n```\n'
          '${diffStat.isNotEmpty ? '**Статистика:**\n```text\n$diffStat\n```\n' : ''}'
          '${truncatedDiff.isNotEmpty ? '**Фрагмент Diff:**\n```diff\n$truncatedDiff\n```' : ''}';

      _updateMessagesAndSync([
        ...state.messages,
        ChatMessage(
          role: MessageRole.assistant,
          content: summary,
          timestamp: DateTime.now(),
        ),
      ]);
    } catch (e) {
      _updateMessagesAndSync([
        ...state.messages,
        ChatMessage(
          role: MessageRole.system,
          content: 'Не удалось получить Git diff: $e',
          timestamp: DateTime.now(),
        ),
      ]);
    }
  }

  void removeAction(AIAction action) {
    state = state.copyWith(
      proposedActions: state.proposedActions.where((a) => a != action).toList(),
    );
    try {
      _ref.read(editorProvider.notifier).setDiffView(action.path, false);
    } catch (_) {}
  }

  @override
  void dispose() {
    _saveDebounceTimer?.cancel();
    _dio.close(force: true);
    super.dispose();
  }

  Future<String> _performWebSearch(String query) async {
    // Try lite.duckduckgo.com first (simpler, less anti-bot)
    try {
      final response = await _dio.get(
        'https://lite.duckduckgo.com/lite/?q=${Uri.encodeComponent(query)}',
        options: Options(
          headers: {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            'Accept': 'text/html,application/xhtml+xml',
            'Accept-Language': 'ru-RU,ru;q=0.9,en-US;q=0.8,en;q=0.7',
          },
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      final html = response.data.toString();
      final results = <String>[];

      // lite.duckduckgo.com uses <a rel="nofollow" href="..."> for results
      final linkMatches = RegExp(
        r'<a[^>]*rel="nofollow"[^>]*href="([^"]*)"[^>]*>([\s\S]*?)<\/a>',
        caseSensitive: false,
      ).allMatches(html);
      final snippetMatches = RegExp(
        r'<td class="result-snippet">([\s\S]*?)<\/td>',
        caseSensitive: false,
      ).allMatches(html);

      final links = linkMatches.map((m) => m.group(1)?.trim() ?? '').toList();
      final titles = linkMatches
          .map(
            (m) => m.group(2)?.replaceAll(RegExp(r'<[^>]*>'), '').trim() ?? '',
          )
          .toList();
      final snippets = snippetMatches
          .map(
            (m) => m.group(1)?.replaceAll(RegExp(r'<[^>]*>'), '').trim() ?? '',
          )
          .toList();

      for (int i = 0; i < titles.length && i < 8; i++) {
        final snippet = i < snippets.length ? snippets[i] : '';
        results.add(
          '[${i + 1}] ${titles[i]}\nURL: ${links[i]}\nSnippet: $snippet\n',
        );
      }

      if (results.isEmpty) {
        // Fallback: try classic DuckDuckGo HTML
        final classicResult = await _performWebSearchClassic(query);
        if (classicResult.startsWith('No search results') ||
            classicResult.startsWith('Web search failed')) {
          return await _performWebSearchGoogle(query);
        }
        return classicResult;
      }
      return results.join('\n');
    } catch (e) {
      // Fallback to classic, then to Google
      try {
        final classicResult = await _performWebSearchClassic(query);
        if (classicResult.startsWith('No search results') ||
            classicResult.startsWith('Web search failed')) {
          return await _performWebSearchGoogle(query);
        }
        return classicResult;
      } catch (_) {
        return await _performWebSearchGoogle(query);
      }
    }
  }

  Future<String> _performWebSearchClassic(String query) async {
    try {
      final response = await _dio.get(
        'https://html.duckduckgo.com/html/?q=${Uri.encodeComponent(query)}',
        options: Options(
          headers: {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            'Accept': 'text/html,application/xhtml+xml',
            'Accept-Language': 'ru-RU,ru;q=0.9,en-US;q=0.8,en;q=0.7',
          },
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      final html = response.data.toString();
      final results = <String>[];

      final titleMatches = RegExp(
        r'<a class="result__a"[^>]*>([\s\S]*?)<\/a>',
        caseSensitive: false,
      ).allMatches(html);
      final snippetMatches = RegExp(
        r'<a class="result__snippet"[^>]*>([\s\S]*?)<\/a>',
        caseSensitive: false,
      ).allMatches(html);
      final urlMatches = RegExp(
        r'<a class="result__url"[^>]*>([\s\S]*?)<\/a>',
        caseSensitive: false,
      ).allMatches(html);

      final titles = titleMatches
          .map(
            (m) => m.group(1)?.replaceAll(RegExp(r'<[^>]*>'), '').trim() ?? '',
          )
          .toList();
      final snippets = snippetMatches
          .map(
            (m) => m.group(1)?.replaceAll(RegExp(r'<[^>]*>'), '').trim() ?? '',
          )
          .toList();
      final urls = urlMatches
          .map(
            (m) => m.group(1)?.replaceAll(RegExp(r'<[^>]*>'), '').trim() ?? '',
          )
          .toList();

      for (int i = 0; i < titles.length && i < 8; i++) {
        final url = i < urls.length ? urls[i] : '';
        final snippet = i < snippets.length ? snippets[i] : '';
        results.add('[${i + 1}] ${titles[i]}\nURL: $url\nSnippet: $snippet\n');
      }

      if (results.isEmpty) {
        return 'No search results found.';
      }
      return results.join('\n');
    } catch (e) {
      return 'Web search failed: $e';
    }
  }

  Future<String> _performWebSearchGoogle(String query) async {
    try {
      final response = await _dio.get(
        'https://www.google.com/search?q=${Uri.encodeComponent(query)}',
        options: Options(
          headers: {
            'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1',
            'Accept': 'text/html,application/xhtml+xml',
            'Accept-Language': 'ru-RU,ru;q=0.9,en-US;q=0.8,en;q=0.7',
          },
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      final html = response.data.toString();
      final results = <String>[];

      // Google search mobile links: <a href="/url?q=URL..."
      final matches = RegExp(
        r'<a href="/url\?q=([^&"]*)[^"]*">([\s\S]*?)<\/a>',
        caseSensitive: false,
      ).allMatches(html);
      int index = 1;
      for (final match in matches) {
        final rawUrl = match.group(1) ?? '';
        final titleHtml = match.group(2) ?? '';

        // Skip helper/system links
        if (rawUrl.startsWith('https://support.google.com') ||
            rawUrl.startsWith('https://accounts.google.com') ||
            rawUrl.startsWith('https://maps.google.com')) {
          continue;
        }

        final decodedUrl = Uri.decodeComponent(rawUrl);
        final title = titleHtml.replaceAll(RegExp(r'<[^>]*>'), '').trim();

        if (title.isNotEmpty && decodedUrl.startsWith('http')) {
          results.add('[$index] $title\nURL: $decodedUrl\n');
          index++;
          if (index > 8) break;
        }
      }

      if (results.isEmpty) {
        return 'No search results found on Google.';
      }
      return results.join('\n');
    } catch (e) {
      return 'Google Search failed: $e';
    }
  }

  String _getActionEmoji(String type) {
    switch (type) {
      case 'read_file':
        return '📖';
      case 'list_dir':
        return '📂';
      case 'grep_search':
        return '🔍';
      case 'find_symbols':
        return '🔎';
      case 'create':
        return '✨';
      case 'edit':
      case 'replace_code_block':
      case 'rewrite_whole_file':
      case 'insert_log':
        return '✏️';
      case 'delete':
        return '🗑️';
      case 'command':
        return '💻';
      case 'web_search':
        return '🌐';
      case 'web_fetch':
        return '📥';
      case 'mcp':
        return '🔧';
      default:
        return '⚙️';
    }
  }

  String _getActionLabel(String type) {
    final l10n = _ref.read(localizationsProvider);
    switch (type) {
      case 'read_file':
        return l10n.actionReadingFile;
      case 'list_dir':
        return l10n.actionViewingFolder;
      case 'grep_search':
        return l10n.actionSearchingCode;
      case 'find_symbols':
        return l10n.actionFindingSymbol;
      case 'create':
        return l10n.actionCreatingFile;
      case 'edit':
      case 'replace_code_block':
      case 'rewrite_whole_file':
      case 'insert_log':
        return l10n.actionEditingFile;
      case 'delete':
        return l10n.actionDeletingFile;
      case 'command':
        return l10n.actionRunningCommand;
      case 'web_search':
        return l10n.actionWebSearch;
      case 'web_fetch':
        return l10n.actionFetchingPage;
      case 'mcp':
        return l10n.actionMcpTool;
      default:
        return l10n.actionExecuting;
    }
  }

  String _getActionFriendlyLogText(AIAction action, String workspacePath) {
    final relPath = action.path.isNotEmpty && workspacePath.isNotEmpty
        ? (action.path.startsWith(workspacePath)
              ? p.relative(action.path, from: workspacePath)
              : action.path)
        : action.path;

    switch (action.type) {
      case 'read_file':
        return '📁 **Чтение файла:** `$relPath`';
      case 'list_dir':
        return '📂 **Просмотр папки:** `$relPath`';
      case 'grep_search':
        return '🔍 **Поиск по тексту ("${action.content}") в:** `$relPath`';
      case 'find_symbols':
        return '🔎 **Поиск символа "${action.content}"**';
      case 'create':
        return '✨ **Создание нового файла:** `$relPath`';
      case 'edit':
      case 'replace_code_block':
      case 'rewrite_whole_file':
      case 'insert_log':
        return '✏️ **Редактирование файла:** `$relPath`';
      case 'delete':
        return '🗑️ **Удаление файла:** `$relPath`';
      case 'command':
        return '💻 **Выполнение команды:** `${action.content}`';
      case 'web_search':
        return '🌐 **Поиск в интернете:** *"${action.content}"*';
      case 'web_fetch':
        return '📥 **Загрузка веб-страницы:** *"${action.path}"*';
      case 'qa_inspect_ui':
        return '🔍 **Инспекция интерфейса экрана (Ghost QA)**';
      case 'qa_tap':
        return '👆 **Клик по элементу интерфейса:** *"${action.content.isNotEmpty ? action.content : action.path}"*';
      case 'qa_get_errors':
        return '🚨 **Проверка ошибок UI и RenderFlex переполнений**';
      case 'qa_clear_errors':
        return '🧹 **Очистка журнала ошибок UI**';
      case 'qa_take_screenshot':
        return '📸 **Снимок экрана приложения**';
      case 'qa_audit':
        return '🤖 **Автономный аудит интерактивных элементов UI**';
      default:
        return '⚙️ **Выполнение действия (${action.type}):** `$relPath`';
    }
  }

  bool _isReadOnlyAction(AIAction action) {
    return action.type == 'read_file' ||
        action.type == 'list_dir' ||
        action.type == 'grep_search' ||
        action.type == 'find_symbols' ||
        action.type == 'web_search' ||
        action.type == 'web_fetch' ||
        action.type == 'qa_inspect_ui' ||
        action.type == 'qa_get_errors' ||
        action.type == 'qa_take_screenshot';
  }

  Future<String> _performWebFetch(String url) async {
    try {
      final resp = await _dio.get(
        url,
        options: Options(
          headers: {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
          },
        ),
      );
      final html = resp.data.toString();
      String text = html.replaceAll(
        RegExp(r'<style[^>]*>[\s\S]*?<\/style>'),
        '',
      );
      text = text.replaceAll(RegExp(r'<script[^>]*>[\s\S]*?<\/script>'), '');
      text = text.replaceAll(RegExp(r'<[^>]*>'), '');
      text = text
          .replaceAll('&nbsp;', ' ')
          .replaceAll('&lt;', '<')
          .replaceAll('&gt;', '>')
          .replaceAll('&amp;', '&')
          .replaceAll('&quot;', '"');
      text = text.replaceAll(RegExp(r'\n\s*\n+'), '\n\n').trim();

      if (text.length > 5000) {
        text =
            '${text.substring(0, 5000)}...\n[Content truncated to 5000 chars]';
      }
      return text;
    } catch (e) {
      return 'Web fetch failed: $e';
    }
  }
}

final aiProvider = StateNotifierProvider<AINotifier, AIState>((ref) {
  return AINotifier(ref);
});

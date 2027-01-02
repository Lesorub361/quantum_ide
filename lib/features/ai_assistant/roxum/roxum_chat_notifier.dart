// Ported & adapted from roxum-ide (MIT License) - https://github.com/heckmon/roxum-ide

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/services.dart' show rootBundle;
import 'package:quantum_ide/core/models/agent_activity_item.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_agent/quantum_agent.dart' as qa;
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:quantum_ide/core/db/app_database.dart';
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/core/services/quantum_plugin_service.dart';
import 'package:quantum_ide/core/services/remote_skill_registry_service.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/utils/shell_utils.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/core/services/talker_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/storage/prefs_provider.dart';
import 'package:quantum_ide/features/agent/data/agent_engine.dart';
import 'package:quantum_ide/features/agent/data/cron_task_store.dart';
import 'package:quantum_ide/features/agent/data/hermes_memory_store.dart';
import 'package:quantum_ide/features/agent/data/inline_tool_calls.dart';
import 'package:quantum_ide/features/agent/data/built_in_tools.dart';
import 'package:quantum_ide/features/agent/data/web_agent_tools.dart';
import 'package:quantum_ide/features/agent/domain/agent_event.dart';
import 'package:quantum_ide/features/agent/domain/agent_tool.dart' as ps;
import 'package:quantum_ide/features/ai_assistant/roxum/ai_connection.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/cli_agent_config.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/cli_mcp_importer.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/code_symbol_index.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/diff_hunk_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/infinite_context_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/mission_engine.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/project_graph_index.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/provider_circuit_breaker.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_agentic_tools.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_learned_rules.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_next_gen_tools.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_project_hooks.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_provider_factory.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_skill_loader.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_tool_catalog.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/smart_model_router.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/worktree_subagent_tool.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/features/local_models/data/edge_ai_service.dart';
import 'package:quantum_ide/features/local_models/data/local_cluster_service.dart';
import 'package:quantum_ide/features/local_models/data/local_model_engine.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';
import 'package:quantum_ide/features/local_models/data/local_model_store.dart';
import 'package:quantum_ide/features/mcp/application/mcp_controller.dart';
import 'package:quantum_ide/features/mcp/data/mcp_connection_manager.dart'
    show McpStatus;
import 'package:quantum_ide/features/providers/domain/ai_provider.dart';
import 'package:quantum_ide/shared/widgets/confirm_action_sheet.dart'
    show ConfirmResult;

enum RoxumChatMode { ask, plan, agent }

enum RoxumTimelineKind { reasoning, text, toolCall, fileEdit }

class RoxumTimelineItem {
  final String id;
  final RoxumTimelineKind kind;
  final String text;
  final int durationMs;
  final RoxumToolCallRecord? toolCall;
  final RoxumPendingEdit? fileEdit;

  const RoxumTimelineItem({
    required this.id,
    required this.kind,
    this.text = '',
    this.durationMs = 0,
    this.toolCall,
    this.fileEdit,
  });

  static Map<String, dynamic> _toolCallToJson(RoxumToolCallRecord tc) => {
    'id': tc.id,
    'name': tc.name,
    'arguments': tc.arguments,
    'isRunning': false,
    'success': tc.success,
    'output': tc.output.length > 4000
        ? '${tc.output.substring(0, 4000)}\n... [truncated]'
        : tc.output,
  };

  static RoxumToolCallRecord _toolCallFromJson(Map<String, dynamic> j) =>
      RoxumToolCallRecord(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        arguments: (j['arguments'] is Map)
            ? Map<String, dynamic>.from(j['arguments'] as Map)
            : const {},
        isRunning: false,
        success: j['success'] != false,
        output: j['output']?.toString() ?? '',
      );

  static Map<String, dynamic> _pendingEditToJson(RoxumPendingEdit fe) {
    final diffLines = fe.savedDiffLines.isNotEmpty
        ? fe.savedDiffLines
        : (fe.originalContent.isNotEmpty || fe.updatedContent.isNotEmpty)
        ? RoxumPendingEdit.computeCompactDiffLines(
            fe.originalContent,
            fe.updatedContent,
          )
        : const <String>[];
    return {
      'filePath': fe.filePath,
      'existedBefore': fe.existedBefore,
      'addedLines': fe.addedLines,
      'removedLines': fe.removedLines,
      if (diffLines.isNotEmpty) 'savedDiffLines': diffLines,
    };
  }

  static RoxumPendingEdit _pendingEditFromJson(Map<String, dynamic> j) =>
      RoxumPendingEdit(
        filePath: j['filePath']?.toString() ?? '',
        originalContent: '',
        updatedContent: '',
        existedBefore: j['existedBefore'] != false,
        addedLines: (j['addedLines'] as num?)?.toInt() ?? 0,
        removedLines: (j['removedLines'] as num?)?.toInt() ?? 0,
        restored: true,
        savedDiffLines:
            (j['savedDiffLines'] as List?)?.map((e) => e.toString()).toList() ??
            const [],
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'text': text,
    'durationMs': durationMs,
    if (toolCall != null) 'toolCall': _toolCallToJson(toolCall!),
    if (fileEdit != null) 'fileEdit': _pendingEditToJson(fileEdit!),
  };

  factory RoxumTimelineItem.fromJson(Map<String, dynamic> json) {
    final kindStr = json['kind']?.toString() ?? 'text';
    final kind = RoxumTimelineKind.values.firstWhere(
      (k) => k.name == kindStr,
      orElse: () => RoxumTimelineKind.text,
    );
    return RoxumTimelineItem(
      id: json['id']?.toString() ?? const Uuid().v4(),
      kind: kind,
      text: json['text']?.toString() ?? '',
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
      toolCall: json['toolCall'] is Map
          ? _toolCallFromJson(
              Map<String, dynamic>.from(json['toolCall'] as Map),
            )
          : null,
      fileEdit: json['fileEdit'] is Map
          ? _pendingEditFromJson(
              Map<String, dynamic>.from(json['fileEdit'] as Map),
            )
          : null,
    );
  }
}

class RoxumPlanItem {
  final String step;

  /// One of `pending`, `in_progress`, `completed`, `blocked`.
  final String status;
  final String? note;

  const RoxumPlanItem({required this.step, required this.status, this.note});

  Map<String, dynamic> toJson() => {
    'step': step,
    'status': status,
    if (note != null && note!.isNotEmpty) 'note': note,
  };

  factory RoxumPlanItem.fromJson(Map<String, dynamic> json) => RoxumPlanItem(
    step: json['step']?.toString() ?? '',
    status: json['status']?.toString() ?? 'pending',
    note: json['note']?.toString(),
  );
}

class RoxumConversationTurn {
  final String id;
  final String userRequest;
  final String aiResponse;
  final String reasoningText;
  final int thinkingDurationMs;
  final List<RoxumToolCallRecord> toolCalls;
  final List<RoxumPendingEdit> fileEdits;
  final List<RoxumPlanItem> planItems;
  final List<RoxumTimelineItem> timeline;
  final List<String> attachmentNames;
  final List<String> attachmentPaths;
  final RoxumUsageStats usage;
  final String? cliAgentId;
  final bool isError;
  final bool budgetExhausted;
  final DateTime timestamp;

  const RoxumConversationTurn({
    required this.id,
    required this.userRequest,
    this.aiResponse = '',
    this.reasoningText = '',
    this.thinkingDurationMs = 0,
    this.toolCalls = const [],
    this.fileEdits = const [],
    this.planItems = const [],
    this.timeline = const [],
    this.attachmentNames = const [],
    this.attachmentPaths = const [],
    this.usage = const RoxumUsageStats(),
    this.cliAgentId,
    this.isError = false,
    this.budgetExhausted = false,
    required this.timestamp,
  });

  RoxumConversationTurn copyWith({
    String? userRequest,
    String? aiResponse,
    String? reasoningText,
    int? thinkingDurationMs,
    List<RoxumToolCallRecord>? toolCalls,
    List<RoxumPendingEdit>? fileEdits,
    List<RoxumPlanItem>? planItems,
    List<RoxumTimelineItem>? timeline,
    List<String>? attachmentNames,
    List<String>? attachmentPaths,
    RoxumUsageStats? usage,
    String? cliAgentId,
    bool? isError,
    bool? budgetExhausted,
  }) {
    return RoxumConversationTurn(
      id: id,
      userRequest: userRequest ?? this.userRequest,
      aiResponse: aiResponse ?? this.aiResponse,
      reasoningText: reasoningText ?? this.reasoningText,
      thinkingDurationMs: thinkingDurationMs ?? this.thinkingDurationMs,
      toolCalls: toolCalls ?? this.toolCalls,
      fileEdits: fileEdits ?? this.fileEdits,
      planItems: planItems ?? this.planItems,
      timeline: timeline ?? this.timeline,
      attachmentNames: attachmentNames ?? this.attachmentNames,
      attachmentPaths: attachmentPaths ?? this.attachmentPaths,
      usage: usage ?? this.usage,
      cliAgentId: cliAgentId ?? this.cliAgentId,
      isError: isError ?? this.isError,
      budgetExhausted: budgetExhausted ?? this.budgetExhausted,
      timestamp: timestamp,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'userRequest': userRequest,
    'aiResponse': aiResponse,
    'reasoningText': reasoningText,
    'thinkingDurationMs': thinkingDurationMs,
    'toolCalls': toolCalls.map(RoxumTimelineItem._toolCallToJson).toList(),
    'fileEdits': fileEdits.map(RoxumTimelineItem._pendingEditToJson).toList(),
    'planItems': planItems.map((e) => e.toJson()).toList(),
    'timeline': timeline.map((e) => e.toJson()).toList(),
    'attachmentNames': attachmentNames,
    if (attachmentPaths.isNotEmpty) 'attachmentPaths': attachmentPaths,
    'promptTokens': usage.promptTokens,
    'completionTokens': usage.completionTokens,
    'totalTokens': usage.totalTokens,
    'reasoningTokens': usage.reasoningTokens,
    'cachedTokens': usage.cachedTokens,
    'lastContextTokens': usage.lastContextTokens,
    'estimatedSystemTokens': usage.estimatedSystemTokens,
    'estimatedToolsTokens': usage.estimatedToolsTokens,
    'estimatedHistoryTokens': usage.estimatedHistoryTokens,
    'costUsd': usage.costUsd,
    if (cliAgentId != null && cliAgentId!.isNotEmpty) 'cliAgentId': cliAgentId,
    'isError': isError,
    'budgetExhausted': budgetExhausted,
    'timestamp': timestamp.toIso8601String(),
  };

  factory RoxumConversationTurn.fromJson(Map<String, dynamic> json) {
    final pTok = (json['promptTokens'] as num?)?.toInt() ?? 0;
    final cTok = (json['completionTokens'] as num?)?.toInt() ?? 0;
    final tTok = (json['totalTokens'] as num?)?.toInt() ?? (pTok + cTok);
    final lastCtx = (json['lastContextTokens'] as num?)?.toInt() ?? 0;
    final cost = (json['costUsd'] as num?)?.toDouble() ?? 0.0;
    final rawTools = (json['toolCalls'] as List?) ?? const [];
    final rawEdits = (json['fileEdits'] as List?) ?? const [];
    final rawPlan = (json['planItems'] as List?) ?? const [];
    final rawTimeline = (json['timeline'] as List?) ?? const [];
    final rawAtts = (json['attachmentNames'] as List?) ?? const [];
    final rawAttPaths = (json['attachmentPaths'] as List?) ?? const [];
    return RoxumConversationTurn(
      id: json['id']?.toString() ?? const Uuid().v4(),
      userRequest: json['userRequest']?.toString() ?? '',
      aiResponse: json['aiResponse']?.toString() ?? '',
      reasoningText: json['reasoningText']?.toString() ?? '',
      thinkingDurationMs: (json['thinkingDurationMs'] as num?)?.toInt() ?? 0,
      toolCalls: rawTools
          .whereType<Map>()
          .map(
            (e) => RoxumTimelineItem._toolCallFromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
      fileEdits: rawEdits
          .whereType<Map>()
          .map(
            (e) => RoxumTimelineItem._pendingEditFromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
      planItems: rawPlan
          .whereType<Map>()
          .map((e) => RoxumPlanItem.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.step.isNotEmpty)
          .toList(),
      timeline: rawTimeline
          .whereType<Map>()
          .map((e) => RoxumTimelineItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      attachmentNames: rawAtts.map((e) => e.toString()).toList(),
      attachmentPaths: rawAttPaths.map((e) => e.toString()).toList(),
      usage: RoxumUsageStats(
        promptTokens: pTok,
        completionTokens: cTok,
        totalTokens: tTok,
        reasoningTokens: (json['reasoningTokens'] as num?)?.toInt() ?? 0,
        cachedTokens: (json['cachedTokens'] as num?)?.toInt() ?? 0,
        lastContextTokens: lastCtx,
        estimatedSystemTokens:
            (json['estimatedSystemTokens'] as num?)?.toInt() ?? 0,
        estimatedToolsTokens:
            (json['estimatedToolsTokens'] as num?)?.toInt() ?? 0,
        estimatedHistoryTokens:
            (json['estimatedHistoryTokens'] as num?)?.toInt() ?? 0,
        costUsd: cost,
      ),
      cliAgentId: json['cliAgentId']?.toString(),
      isError: json['isError'] == true,
      budgetExhausted: json['budgetExhausted'] == true,
      timestamp:
          DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class RoxumChatSession {
  final String id;
  final String title;
  final List<RoxumConversationTurn> turns;
  final DateTime updatedAt;

  /// Persisted external CLI conversation/session IDs keyed by [AgentKind.stableId].
  final Map<String, String> cliSessionIds;

  const RoxumChatSession({
    required this.id,
    required this.title,
    required this.turns,
    required this.updatedAt,
    this.cliSessionIds = const {},
  });

  RoxumChatSession copyWith({
    String? title,
    List<RoxumConversationTurn>? turns,
    DateTime? updatedAt,
    Map<String, String>? cliSessionIds,
  }) {
    return RoxumChatSession(
      id: id,
      title: title ?? this.title,
      turns: turns ?? this.turns,
      updatedAt: updatedAt ?? this.updatedAt,
      cliSessionIds: cliSessionIds ?? this.cliSessionIds,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'turns': turns.map((t) => t.toJson()).toList(),
    'updatedAt': updatedAt.toIso8601String(),
    if (cliSessionIds.isNotEmpty) 'cliSessionIds': cliSessionIds,
  };

  factory RoxumChatSession.fromJson(Map<String, dynamic> json) {
    final rawTurns = (json['turns'] as List?) ?? const [];
    final rawCliSessions = json['cliSessionIds'];
    final cliSessions = rawCliSessions is Map
        ? <String, String>{
            for (final e in rawCliSessions.entries)
              if (e.value != null && e.value.toString().isNotEmpty)
                e.key.toString(): e.value.toString(),
          }
        : const <String, String>{};
    return RoxumChatSession(
      id: json['id']?.toString() ?? const Uuid().v4(),
      title: json['title']?.toString() ?? 'Новый чат',
      turns: rawTurns
          .whereType<Map>()
          .map((e) => RoxumConversationTurn.fromJson(e.cast<String, dynamic>()))
          .toList(),
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
      cliSessionIds: cliSessions,
    );
  }
}

class RoxumQueuedPrompt {
  final String text;
  final List<RoxumAttachment> attachments;

  const RoxumQueuedPrompt(this.text, [this.attachments = const []]);
}

const Object _keep = Object();

class RoxumChatState {
  final List<RoxumChatSession> sessions;
  final String currentSessionId;
  final RoxumChatMode chatMode;
  final String? selectedModelId;
  final bool isGenerating;
  final Map<String, bool> toolSelections;
  final Map<String, RoxumPendingEdit> pendingEdits;
  final RoxumUsageStats sessionUsage;
  final OpenRouterKeyLimits? openRouterLimits;
  final List<RoxumModelOption> discoveredCustomModels;
  final bool isRefreshingModels;
  final String thinkingEffort;
  final String cliAgentId;
  final Map<String, CliAgentConfig> cliAgentConfigs;
  final Map<String, List<CliAgentModelInfo>> cliDiscoveredModels;
  final Map<String, String> cliModelsErrors;
  final bool isLoadingCliModels;
  final AgyQuotaSnapshot? agyQuota;
  final bool isLoadingAgyQuota;
  final AgyAccountInfo? agyAccount;
  final bool isLoadingAgyAccount;
  final List<RoxumQueuedPrompt> queue;

  /// Smart Model Router setting for read-only subagents:
  /// `'auto'` (automatic fast model), `'primary'` (same as main model),
  /// or an explicit [RoxumModelOption.id].
  final String subagentModelId;

  /// Incremented whenever [ModelMetadataCatalog] updates so widgets rebuild
  /// with freshly fetched context windows and capabilities.
  final int metadataRevision;

  /// Short transient label of what the agent is doing right now.
  final String? statusLine;

  /// Active plugin AI persona id (`CustomAiBotPersona.id`) or null for default Roxum.
  final String? activePersonaId;

  /// Optional auto-`/learn` rule suggestion surfaced when the user corrects the
  /// agent or reverts a turn's edits.
  final String? pendingLearnSuggestion;

  const RoxumChatState({
    required this.sessions,
    required this.currentSessionId,
    this.chatMode = RoxumChatMode.agent,
    this.selectedModelId,
    this.isGenerating = false,
    required this.toolSelections,
    this.pendingEdits = const {},
    this.sessionUsage = const RoxumUsageStats(),
    this.openRouterLimits,
    this.discoveredCustomModels = const [],
    this.isRefreshingModels = false,
    this.thinkingEffort = 'auto',
    this.cliAgentId = 'native',
    this.cliAgentConfigs = const {},
    this.cliDiscoveredModels = const {},
    this.cliModelsErrors = const {},
    this.isLoadingCliModels = false,
    this.agyQuota,
    this.isLoadingAgyQuota = false,
    this.agyAccount,
    this.isLoadingAgyAccount = false,
    this.queue = const [],
    this.subagentModelId = 'auto',
    this.metadataRevision = 0,
    this.statusLine,
    this.activePersonaId,
    this.pendingLearnSuggestion,
  });

  RoxumChatSession get currentSession {
    return sessions.firstWhere(
      (s) => s.id == currentSessionId,
      orElse: () => sessions.first,
    );
  }

  RoxumChatState copyWith({
    List<RoxumChatSession>? sessions,
    String? currentSessionId,
    RoxumChatMode? chatMode,
    String? selectedModelId,
    bool? isGenerating,
    Map<String, bool>? toolSelections,
    Map<String, RoxumPendingEdit>? pendingEdits,
    RoxumUsageStats? sessionUsage,
    OpenRouterKeyLimits? openRouterLimits,
    List<RoxumModelOption>? discoveredCustomModels,
    bool? isRefreshingModels,
    String? thinkingEffort,
    String? cliAgentId,
    Map<String, CliAgentConfig>? cliAgentConfigs,
    Map<String, List<CliAgentModelInfo>>? cliDiscoveredModels,
    Map<String, String>? cliModelsErrors,
    bool? isLoadingCliModels,
    AgyQuotaSnapshot? agyQuota,
    bool clearAgyQuota = false,
    bool? isLoadingAgyQuota,
    AgyAccountInfo? agyAccount,
    bool? isLoadingAgyAccount,
    List<RoxumQueuedPrompt>? queue,
    String? subagentModelId,
    int? metadataRevision,
    Object? statusLine = _keep,
    Object? activePersonaId = _keep,
    Object? pendingLearnSuggestion = _keep,
  }) {
    return RoxumChatState(
      sessions: sessions ?? this.sessions,
      currentSessionId: currentSessionId ?? this.currentSessionId,
      chatMode: chatMode ?? this.chatMode,
      selectedModelId: selectedModelId ?? this.selectedModelId,
      isGenerating: isGenerating ?? this.isGenerating,
      toolSelections: toolSelections ?? this.toolSelections,
      pendingEdits: pendingEdits ?? this.pendingEdits,
      sessionUsage: sessionUsage ?? this.sessionUsage,
      openRouterLimits: openRouterLimits ?? this.openRouterLimits,
      discoveredCustomModels:
          discoveredCustomModels ?? this.discoveredCustomModels,
      isRefreshingModels: isRefreshingModels ?? this.isRefreshingModels,
      thinkingEffort: thinkingEffort ?? this.thinkingEffort,
      cliAgentId: cliAgentId ?? this.cliAgentId,
      cliAgentConfigs: cliAgentConfigs ?? this.cliAgentConfigs,
      cliDiscoveredModels: cliDiscoveredModels ?? this.cliDiscoveredModels,
      cliModelsErrors: cliModelsErrors ?? this.cliModelsErrors,
      isLoadingCliModels: isLoadingCliModels ?? this.isLoadingCliModels,
      agyQuota: clearAgyQuota ? null : (agyQuota ?? this.agyQuota),
      isLoadingAgyQuota: isLoadingAgyQuota ?? this.isLoadingAgyQuota,
      agyAccount: agyAccount ?? this.agyAccount,
      isLoadingAgyAccount: isLoadingAgyAccount ?? this.isLoadingAgyAccount,
      queue: queue ?? this.queue,
      subagentModelId: subagentModelId ?? this.subagentModelId,
      metadataRevision: metadataRevision ?? this.metadataRevision,
      statusLine: identical(statusLine, _keep)
          ? this.statusLine
          : statusLine as String?,
      activePersonaId: identical(activePersonaId, _keep)
          ? this.activePersonaId
          : activePersonaId as String?,
      pendingLearnSuggestion: identical(pendingLearnSuggestion, _keep)
          ? this.pendingLearnSuggestion
          : pendingLearnSuggestion as String?,
    );
  }
}

final roxumChatProvider = NotifierProvider<RoxumChatNotifier, RoxumChatState>(
  RoxumChatNotifier.new,
);

typedef RoxumConfirmHandler = Future<ConfirmResult> Function(
  ps.AgentTool tool,
  ToolCallInfo call,
);

class RoxumChatNotifier extends Notifier<RoxumChatState> {
  /// UI-installed confirmation bridge (panel shows ConfirmActionSheet).
  /// Only consulted when the user enabled "confirm destructive" in settings.
  RoxumConfirmHandler? confirmHandler;

  final Set<String> _sessionApprovedTools = {};

  CancelToken? _activeCancelToken;
  StreamingCommand? _activeCli;
  bool _cancelled = false;
  bool _budgetWasExhausted = false;
  int _activeRunToken = 0;
  bool _sessionsDirty = false;
  final Set<String> _dirtySessionIds = {};
  final Set<String> _deletedSessionIds = {};
  bool _sessionOrderDirty = false;
  bool _agentInForeground = false;
  String _activePrefsKey = 'roxum_chat_sessions_v2_global';

  void _markSessionDirty(String sessionId, {bool orderChanged = false}) {
    _sessionsDirty = true;
    _dirtySessionIds.add(sessionId);
    _deletedSessionIds.remove(sessionId);
    if (orderChanged) _sessionOrderDirty = true;
  }

  /// Live wire-level message transcript per session so Turn 2+ continues
  /// seamlessly instead of resetting context to a short summary.
  final Map<String, List<ChatMessage>> _sessionWireHistory = {};

  /// Frozen static `messages[0]` system prompt per `(sessionId::mode::workspace)`
  /// so prompt KV-cache remains warm across turns.
  final Map<String, String> _sessionFrozenSystemPrompt = {};

  /// Last dynamic `.quantum/agent_memory.md` content injected per session so
  /// we only resend memory in `<turn_context>` when it actually changed.
  final Map<String, String> _sessionLastMemoryBlock = {};

  void _clearSessionWireCache(String sessionId) {
    _sessionWireHistory.remove(sessionId);
    _sessionLastMemoryBlock.remove(sessionId);
    _sessionFrozenSystemPrompt.removeWhere(
      (k, _) => k.startsWith('$sessionId::'),
    );
  }

  static String _prefsKeyForWorkspace(String? workspacePath) {
    final normalized = (workspacePath ?? '').trim();
    if (normalized.isEmpty) return 'roxum_chat_sessions_v2_global';
    final encoded = base64Url.encode(utf8.encode(normalized));
    return 'roxum_chat_sessions_v2_$encoded';
  }

  @override
  RoxumChatState build() {
    void onCatalogUpdated() {
      try {
        state = state.copyWith(metadataRevision: state.metadataRevision + 1);
      } catch (_) {}
    }

    ModelMetadataCatalog.instance.addListener(onCatalogUpdated);
    ref.onDispose(() {
      ModelMetadataCatalog.instance.removeListener(onCatalogUpdated);
      _persistDebounceTimer?.cancel();
      _persistDebounceTimer = null;
      _activeCancelToken?.cancel('disposed');
      _endAgentForeground();
      if (_sessionsDirty) {
        unawaited(_persistSessions());
      }
    });
    ref.listen<SettingsState>(settingsProvider, (prev, next) {
      if (prev == null) return;
      if (AiConnection.credentialsFingerprint(prev) !=
          AiConnection.credentialsFingerprint(next)) {
        unawaited(refreshAllModels());
      }
    });
    final workspacePath = ref.watch(
      workspaceProvider.select((w) => w.currentPath),
    );
    final prefsKey = _prefsKeyForWorkspace(workspacePath);
    _activePrefsKey = prefsKey;
    final initialId = const Uuid().v4();
    final initialSession = RoxumChatSession(
      id: initialId,
      title: 'Новый чат',
      turns: const [],
      updatedAt: DateTime.now(),
    );
    String? restoredModelId;
    RoxumChatMode restoredChatMode = RoxumChatMode.agent;
    try {
      final syncPrefs = ref.read(sharedPreferencesProvider);
      final savedModel = syncPrefs.getString(_selectedModelPrefsKey)?.trim();
      if (savedModel != null && savedModel.isNotEmpty) {
        restoredModelId = savedModel;
      }
      final savedMode = syncPrefs.getString(_chatModePrefsKey)?.trim();
      restoredChatMode = switch (savedMode) {
        'ask' => RoxumChatMode.ask,
        'plan' => RoxumChatMode.plan,
        _ => RoxumChatMode.agent,
      };
    } catch (_) {}
    _restoreSessions(prefsKey);
    Future.microtask(_restoreToolSelections);
    Future.microtask(_restoreThinkingEffort);
    Future.microtask(_restoreCliAgent);
    Future.microtask(_restoreCliConfigs);
    Future.microtask(_restoreSubagentModel);
    Future.microtask(() => ModelMetadataCatalog.instance.ensureLoaded());
    Future.microtask(refreshAllModels);
    return RoxumChatState(
      sessions: [initialSession],
      currentSessionId: initialId,
      chatMode: restoredChatMode,
      selectedModelId: restoredModelId,
      toolSelections: normalizeAgenticToolSelections(null),
    );
  }

  static const String _toolSelectionsPrefsKey = 'roxum_tool_selections_v2';
  static const String _thinkingPrefsKey = 'roxum_thinking_effort';
  static const String _cliAgentPrefsKey = 'roxum_cli_agent';
  static const String _cliConfigsPrefsKey = 'roxum_cli_agent_configs_v1';
  static const String _subagentModelPrefsKey = 'roxum_subagent_model_id';
  static const String _selectedModelPrefsKey = 'roxum_selected_model_id';
  static const String _chatModePrefsKey = 'roxum_chat_mode';

  Future<void> _restoreSubagentModel() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_subagentModelPrefsKey)?.trim();
      if (saved == null || saved.isEmpty) return;
      state = state.copyWith(subagentModelId: saved);
    } catch (_) {}
  }

  Future<void> setSubagentModelId(String id) async {
    final normalized = id.trim().isEmpty ? 'auto' : id.trim();
    state = state.copyWith(subagentModelId: normalized);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_subagentModelPrefsKey, normalized);
    } catch (_) {}
  }

  Future<void> _restoreCliAgent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_cliAgentPrefsKey);
      if (saved == null || saved.isEmpty) return;
      final kind = AgentKind.fromStored(saved);
      state = state.copyWith(
        cliAgentId: kind.stableId,
        chatMode: kind == AgentKind.native
            ? state.chatMode
            : RoxumChatMode.agent,
      );
    } catch (_) {}
  }

  Future<void> setCliAgent(String id) async {
    final kind = AgentKind.fromStored(id);
    state = state.copyWith(
      cliAgentId: kind.stableId,
      chatMode: kind == AgentKind.native ? state.chatMode : RoxumChatMode.agent,
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cliAgentPrefsKey, kind.stableId);
    } catch (_) {}
    if (CliAgentCommandBuilder.supportsModelDiscovery(kind) &&
        (state.cliDiscoveredModels[kind.stableId]?.isEmpty ?? true)) {
      unawaited(refreshCliModels(kind));
    }
    if (kind == AgentKind.antigravity) {
      unawaited(refreshAgyQuota());
      unawaited(refreshAgyAccount());
    }
  }

  CliAgentConfig cliConfigFor(AgentKind kind) {
    return state.cliAgentConfigs[kind.stableId] ??
        CliAgentConfig.defaultsFor(kind);
  }

  /// Resolves the connected QuantumIDE [AiConnection] bound to [kind], if any.
  AiConnection? cliProviderFor(AgentKind kind) {
    if (kind == AgentKind.antigravity || kind == AgentKind.native) return null;
    final id = cliConfigFor(kind).providerConnectionId.trim();
    if (id.isEmpty) return null;
    final all = AiConnection.allFromSettings(ref.read(settingsProvider));
    for (final conn in all) {
      if (conn.id == id) return conn;
    }
    return null;
  }

  List<CliAgentModelInfo> cliModelsFor(AgentKind kind) {
    final discovered = state.cliDiscoveredModels[kind.stableId] ?? const [];
    final provider = cliProviderFor(kind);
    if (provider != null && provider.models.isNotEmpty) {
      final seen = <String>{};
      final out = <CliAgentModelInfo>[];
      for (final m in provider.models) {
        final trimmed = kind == AgentKind.opencode
            ? CliAgentCommandBuilder.qualifyOpencodeModel(m, provider)
            : m.trim();
        if (trimmed.isEmpty || !seen.add(trimmed)) continue;
        out.add(
          CliAgentModelInfo(id: trimmed, label: '$trimmed (${provider.name})'),
        );
      }
      for (final b in discovered) {
        if (seen.add(b.id)) out.add(b);
      }
      return out;
    }
    return discovered;
  }

  Future<void> _restoreCliConfigs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cliConfigsPrefsKey);
      final decoded = CliAgentConfig.decodeMap(raw);
      if (decoded.isNotEmpty) {
        state = state.copyWith(cliAgentConfigs: decoded);
      }
    } catch (_) {}
  }

  Future<void> updateCliAgentConfig(
    AgentKind kind,
    CliAgentConfig config,
  ) async {
    final next = Map<String, CliAgentConfig>.from(state.cliAgentConfigs)
      ..[kind.stableId] = config;
    state = state.copyWith(cliAgentConfigs: next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cliConfigsPrefsKey,
        CliAgentConfig.encodeMap(next),
      );
    } catch (_) {}
  }

  void resetCliSession(AgentKind kind) {
    final current = state.currentSession;
    if (!current.cliSessionIds.containsKey(kind.stableId)) return;
    final nextIds = Map<String, String>.from(current.cliSessionIds)
      ..remove(kind.stableId);
    final nextSessions = state.sessions
        .map(
          (s) => s.id == current.id
              ? s.copyWith(cliSessionIds: nextIds, updatedAt: DateTime.now())
              : s,
        )
        .toList();
    state = state.copyWith(sessions: nextSessions);
    _markSessionDirty(current.id);
    unawaited(_persistSessions());
  }

  void _saveCliSessionId(
    String chatSessionId,
    AgentKind kind,
    String cliSessionId,
  ) {
    if (cliSessionId.trim().isEmpty) return;
    final target = state.sessions
        .where((s) => s.id == chatSessionId)
        .firstOrNull;
    if (target == null) return;
    if (target.cliSessionIds[kind.stableId] == cliSessionId) return;
    final nextIds = Map<String, String>.from(target.cliSessionIds)
      ..[kind.stableId] = cliSessionId;
    final nextSessions = state.sessions
        .map(
          (s) => s.id == chatSessionId ? s.copyWith(cliSessionIds: nextIds) : s,
        )
        .toList();
    state = state.copyWith(sessions: nextSessions);
    _markSessionDirty(chatSessionId);
    _schedulePersistSessions();
  }

  Future<List<CliAgentModelInfo>> refreshCliModels(AgentKind kind) async {
    if (!CliAgentCommandBuilder.supportsModelDiscovery(kind)) {
      return CliAgentModelInfo.presetsFor(kind);
    }
    if (state.isLoadingCliModels) {
      return cliModelsFor(kind);
    }
    state = state.copyWith(isLoadingCliModels: true);
    try {
      final runtime = ref.read(runtimeServiceProvider);
      final boundProvider = cliProviderFor(kind);
      final providerEnv = CliAgentCommandBuilder.buildProviderEnvExports(
        kind: kind,
        connection: boundProvider,
      );
      final envPrefix = providerEnv.isNotEmpty
          ? '${CliAgentCommandBuilder.baseEnvExport} && $providerEnv'
          : CliAgentCommandBuilder.baseEnvExport;
      final cmd = switch (kind) {
        AgentKind.antigravity => '$envPrefix && agy models',
        AgentKind.opencode =>
          '$envPrefix && ${CliAgentCommandBuilder.opencodeHealShell}; opencode models 2>&1',
        AgentKind.geminiCli => '$envPrefix && gemini --list-models 2>&1',
        _ => '',
      };
      if (cmd.isEmpty) return cliModelsFor(kind);
      final out = await runtime.runCommand(
        cmd,
        timeout: const Duration(seconds: 25),
        throwOnError: false,
      );
      final parsed = switch (kind) {
        AgentKind.antigravity => CliAgentModelInfo.parseAgyModelsOutput(out),
        AgentKind.opencode => CliAgentModelInfo.parseOpencodeModelsOutput(out),
        AgentKind.geminiCli => CliAgentModelInfo.parseGeminiModelsOutput(out),
        _ => const <CliAgentModelInfo>[],
      };
      if (parsed.isNotEmpty) {
        final next = Map<String, List<CliAgentModelInfo>>.from(
          state.cliDiscoveredModels,
        )..[kind.stableId] = parsed;
        final nextErr = Map<String, String>.from(state.cliModelsErrors)
          ..remove(kind.stableId);
        state = state.copyWith(
          cliDiscoveredModels: next,
          cliModelsErrors: nextErr,
        );
        return parsed;
      }
      final reason = CliAgentCommandBuilder.stripAnsi(out)
          .split('\n')
          .map((l) => l.trim())
          .firstWhere(
            (l) => l.isNotEmpty && !l.startsWith('ERROR: logging before'),
            orElse: () => 'CLI не вернул список моделей.',
          );
      final nextErr = Map<String, String>.from(state.cliModelsErrors)
        ..[kind.stableId] = reason;
      state = state.copyWith(cliModelsErrors: nextErr);
      return cliModelsFor(kind);
    } catch (e) {
      final nextErr = Map<String, String>.from(state.cliModelsErrors)
        ..[kind.stableId] = '$e';
      state = state.copyWith(cliModelsErrors: nextErr);
      return cliModelsFor(kind);
    } finally {
      state = state.copyWith(isLoadingCliModels: false);
    }
  }

  Future<AgyQuotaSnapshot?> refreshAgyQuota({bool force = false}) async {
    if (state.isLoadingAgyQuota) return state.agyQuota;
    final prev = state.agyQuota;
    if (!force &&
        prev != null &&
        !prev.isEmpty &&
        DateTime.now().difference(prev.fetchedAt).inSeconds < 90) {
      return prev;
    }
    state = state.copyWith(isLoadingAgyQuota: true);
    try {
      final runtime = ref.read(runtimeServiceProvider);
      final out = await runtime.runCommand(
        '${CliAgentCommandBuilder.baseEnvExport} && agy usage --json 2>&1',
        timeout: const Duration(seconds: 25),
        throwOnError: false,
      );
      final parsed = AgyQuotaSnapshot.parse(out);
      if (!parsed.isEmpty || prev == null || prev.isEmpty) {
        state = state.copyWith(agyQuota: parsed);
      }
      return state.agyQuota;
    } catch (e) {
      final errSnap = AgyQuotaSnapshot(
        fetchedAt: DateTime.now(),
        error: 'Ошибка чтения квоты: $e',
      );
      if (prev == null || prev.isEmpty) {
        state = state.copyWith(agyQuota: errSnap);
      }
      return state.agyQuota;
    } finally {
      state = state.copyWith(isLoadingAgyQuota: false);
    }
  }

  Future<AgyAccountInfo?> refreshAgyAccount() async {
    if (state.isLoadingAgyAccount) return state.agyAccount;
    state = state.copyWith(isLoadingAgyAccount: true);
    try {
      final runtime = ref.read(runtimeServiceProvider);
      final out = await runtime.runCommand(
        '${CliAgentCommandBuilder.baseEnvExport} && agy login --status 2>&1',
        timeout: const Duration(seconds: 15),
        throwOnError: false,
      );
      final info = AgyAccountInfo.parse(out);
      state = state.copyWith(agyAccount: info);
      return info;
    } catch (e) {
      final errInfo = AgyAccountInfo(
        signedIn: false,
        rawStatus: 'Ошибка проверки аккаунта: $e',
        checkedAt: DateTime.now(),
      );
      state = state.copyWith(agyAccount: errInfo);
      return errInfo;
    } finally {
      state = state.copyWith(isLoadingAgyAccount: false);
    }
  }

  Future<String> logoutAgyAccount() async {
    final runtime = ref.read(runtimeServiceProvider);
    final out = await runtime.runCommand(
      '${CliAgentCommandBuilder.baseEnvExport} && agy logout 2>&1',
      timeout: const Duration(seconds: 15),
      throwOnError: false,
    );
    resetCliSession(AgentKind.antigravity);
    state = state.copyWith(
      clearAgyQuota: true,
      agyAccount: AgyAccountInfo(
        signedIn: false,
        rawStatus: 'Выход выполнен',
        checkedAt: DateTime.now(),
      ),
    );
    return CliAgentCommandBuilder.stripAnsi(out).trim();
  }

  /// Launches `agy login --no-browser` with stdin kept open so the UI can
  /// display the OAuth URL and submit the verification code directly.
  StreamingCommand startAgyLoginNoBrowser({
    required void Function(String line, {bool isError, bool replace}) onLine,
  }) {
    final runtime = ref.read(runtimeServiceProvider);
    return runtime.runCommandStream(
      '${CliAgentCommandBuilder.baseEnvExport} && agy login --no-browser',
      keepStdinOpen: true,
      onLine: onLine,
    );
  }

  Future<CliToolsSnapshot> loadCliTools(AgentKind kind) async {
    final runtime = ref.read(runtimeServiceProvider);
    final boundProvider = cliProviderFor(kind);
    final providerEnv = CliAgentCommandBuilder.buildProviderEnvExports(
      kind: kind,
      connection: boundProvider,
    );
    final envPrefix = providerEnv.isNotEmpty
        ? '${CliAgentCommandBuilder.baseEnvExport} && $providerEnv'
        : CliAgentCommandBuilder.baseEnvExport;

    if (kind == AgentKind.antigravity) {
      try {
        final results = await Future.wait([
          runtime.runCommand(
            '$envPrefix && agy mcp list 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
          runtime.runCommand(
            '$envPrefix && agy agents 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
          runtime.runCommand(
            '$envPrefix && agy plugin list 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
          runtime.runCommand(
            '$envPrefix && agy login --status 2>&1',
            timeout: const Duration(seconds: 12),
            throwOnError: false,
          ),
        ]);
        final acc = AgyAccountInfo.parse(results[3]);
        return CliToolsSnapshot(
          mcpServers: CliToolsSnapshot.parseAgyMcpList(results[0]),
          agents: CliToolsSnapshot.parseSimpleList(results[1]),
          plugins: CliToolsSnapshot.parseSimpleList(results[2]),
          authSummary: acc.signedIn
              ? '${acc.email} (${acc.method})'
              : acc.rawStatus,
          rawSummary: [
            if (results[0].trim().isNotEmpty) 'MCP:\n${results[0].trim()}',
            if (results[1].trim().isNotEmpty) 'Agents:\n${results[1].trim()}',
            if (results[2].trim().isNotEmpty) 'Plugins:\n${results[2].trim()}',
          ].join('\n\n'),
        );
      } catch (e) {
        return CliToolsSnapshot(error: '$e');
      }
    }
    if (kind == AgentKind.claudeCode) {
      try {
        final results = await Future.wait([
          runtime.runCommand(
            '$envPrefix && claude mcp list 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
          runtime.runCommand(
            '$envPrefix && claude agents 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
          runtime.runCommand(
            '$envPrefix && claude plugin list 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
          runtime.runCommand(
            '$envPrefix && claude auth status 2>&1',
            timeout: const Duration(seconds: 12),
            throwOnError: false,
          ),
        ]);
        return CliToolsSnapshot(
          mcpServers: CliToolsSnapshot.parseAgyMcpList(results[0]),
          agents: CliToolsSnapshot.parseSimpleList(results[1]),
          plugins: CliToolsSnapshot.parseSimpleList(results[2]),
          authSummary: CliToolsSnapshot.parseClaudeAuthStatus(results[3]),
          rawSummary: '',
        );
      } catch (e) {
        return CliToolsSnapshot(error: '$e');
      }
    }
    if (kind == AgentKind.deepseekHarness) {
      try {
        final results = await Future.wait([
          runtime.runCommand(
            '$envPrefix && dsh --profile headless --dump-config 2>&1 | head -n 60',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
          runtime.runCommand(
            '$envPrefix && ls -la ~/.dsh 2>&1',
            timeout: const Duration(seconds: 10),
            throwOnError: false,
          ),
        ]);
        return CliToolsSnapshot(
          authSummary: boundProvider != null
              ? 'Провайдер: ${boundProvider.name}'
              : 'Через DEEPSEEK_API_KEY или ~/.dsh/settings.yaml',
          rawSummary: CliAgentCommandBuilder.stripAnsi(
            '${results[1].trim()}\n\n${results[0].trim()}',
          ).trim(),
        );
      } catch (e) {
        return CliToolsSnapshot(error: '$e');
      }
    }
    if (kind == AgentKind.geminiCli) {
      try {
        final results = await Future.wait([
          runtime.runCommand(
            '$envPrefix && gemini mcp list 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
          runtime.runCommand(
            '$envPrefix && GEMINI_CLI_TRUST_WORKSPACE=true gemini skills list 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
          runtime.runCommand(
            '$envPrefix && gemini extensions list 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
        ]);
        return CliToolsSnapshot(
          mcpServers: CliToolsSnapshot.parseAgyMcpList(results[0]),
          skills: CliToolsSnapshot.parseSimpleList(results[1]),
          plugins: CliToolsSnapshot.parseSimpleList(results[2]),
          authSummary: boundProvider != null
              ? 'Провайдер: ${boundProvider.name}'
              : 'Google-вход (NO_BROWSER=true) или GEMINI_API_KEY',
          rawSummary: '',
        );
      } catch (e) {
        return CliToolsSnapshot(error: '$e');
      }
    }
    if (kind == AgentKind.opencode) {
      try {
        final results = await Future.wait([
          runtime.runCommand(
            '$envPrefix && ${CliAgentCommandBuilder.opencodeHealShell}; opencode mcp list 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
          runtime.runCommand(
            '$envPrefix && ${CliAgentCommandBuilder.opencodeHealShell}; opencode debug skill 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
          runtime.runCommand(
            '$envPrefix && ${CliAgentCommandBuilder.opencodeHealShell}; opencode agent list 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
          runtime.runCommand(
            '$envPrefix && ${CliAgentCommandBuilder.opencodeHealShell}; opencode auth list 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
        ]);
        return CliToolsSnapshot(
          mcpServers: CliToolsSnapshot.parseAgyMcpList(results[0]),
          skills: CliToolsSnapshot.parseOpencodeSkills(results[1]),
          agents: CliToolsSnapshot.parseOpencodeAgents(results[2]),
          authSummary: CliAgentCommandBuilder.stripAnsi(results[3])
              .split('\n')
              .where(
                (l) => !l.trim().toLowerCase().startsWith('proot warning:'),
              )
              .join('\n')
              .trim(),
          rawSummary: '',
        );
      } catch (e) {
        return CliToolsSnapshot(error: '$e');
      }
    }
    if (kind == AgentKind.codex) {
      try {
        final results = await Future.wait([
          runtime.runCommand(
            '$envPrefix && codex mcp list 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
          runtime.runCommand(
            '$envPrefix && codex plugin list 2>&1',
            timeout: const Duration(seconds: 15),
            throwOnError: false,
          ),
          runtime.runCommand(
            '$envPrefix && codex login status 2>&1',
            timeout: const Duration(seconds: 12),
            throwOnError: false,
          ),
        ]);
        return CliToolsSnapshot(
          mcpServers: CliToolsSnapshot.parseAgyMcpList(results[0]),
          plugins: CliToolsSnapshot.parseSimpleList(results[1]),
          authSummary: CliAgentCommandBuilder.stripAnsi(results[2]).trim(),
          rawSummary: '',
        );
      } catch (e) {
        return CliToolsSnapshot(error: '$e');
      }
    }
    return const CliToolsSnapshot();
  }

  Future<String> toggleAgyMcpServer(String name, bool enable) async {
    final runtime = ref.read(runtimeServiceProvider);
    final action = enable ? 'enable' : 'disable';
    final out = await runtime.runCommand(
      '${CliAgentCommandBuilder.baseEnvExport} && agy mcp $action ${shellQuote(name)} 2>&1',
      timeout: const Duration(seconds: 15),
      throwOnError: false,
    );
    return CliAgentCommandBuilder.stripAnsi(out).trim();
  }

  Future<String> detectCliVersion(AgentKind kind) async {
    final runtime = ref.read(runtimeServiceProvider);
    final cmd = switch (kind) {
      AgentKind.antigravity => 'agy --version 2>&1',
      AgentKind.claudeCode => 'claude --version 2>&1',
      AgentKind.deepseekHarness => 'dsh --version 2>&1',
      AgentKind.geminiCli => 'gemini --version 2>&1',
      AgentKind.opencode =>
        '${CliAgentCommandBuilder.opencodeHealShell}; opencode --version 2>&1',
      AgentKind.codex => 'codex --version 2>&1',
      AgentKind.native => '',
    };
    if (cmd.isEmpty) return '';
    final out = await runtime.runCommand(
      '${CliAgentCommandBuilder.baseEnvExport} && $cmd',
      timeout: const Duration(seconds: 10),
      throwOnError: false,
    );
    final clean = CliAgentCommandBuilder.stripAnsi(out)
        .split('\n')
        .where((l) {
          final t = l.trim().toLowerCase();
          return !t.startsWith('error: logging before') &&
              !t.startsWith('proot warning:') &&
              !t.startsWith('proot info:');
        })
        .join(' ')
        .trim();
    return clean;
  }

  void setActivePersona(String? personaId) {
    final normalized = (personaId == null || personaId.trim().isEmpty)
        ? null
        : personaId.trim();
    state = state.copyWith(activePersonaId: normalized);
  }

  Future<void> _restoreThinkingEffort() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_thinkingPrefsKey);
      if (saved == null || !AiConnection.efforts.contains(saved)) return;
      state = state.copyWith(thinkingEffort: saved);
    } catch (_) {}
  }

  String effortForModel(RoxumModelOption model) {
    final connection = AiConnection.findForModelInSettings(
      model.id,
      ref.read(settingsProvider),
    );
    if (connection != null) return connection.effort;
    return state.thinkingEffort;
  }

  Future<void> setThinkingEffort(String effort, [String? modelId]) async {
    final nextEffort = AiConnection.efforts.contains(effort) ? effort : 'auto';
    state = state.copyWith(thinkingEffort: nextEffort);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_thinkingPrefsKey, nextEffort);
    } catch (_) {}
    if (modelId == null || modelId.isEmpty) return;
    final settings = ref.read(settingsProvider);
    final matched = AiConnection.findForModelInSettings(modelId, settings);
    if (matched == null) return;
    final explicit = AiConnection.decode(settings.aiConnectionsJson);
    final updatedConn = matched.copyWith(
      effort: nextEffort,
      reasoning: nextEffort != 'off',
    );
    final existsInExplicit = explicit.any((c) => c.id == matched.id);
    final next = existsInExplicit
        ? [
            for (final c in explicit)
              if (c.id == matched.id) updatedConn else c,
          ]
        : [...explicit, updatedConn];
    final notifier = ref.read(settingsProvider.notifier);
    await notifier.setAiConnectionsJson(AiConnection.encode(next));
    if (matched.isLegacy) {
      await notifier.clearLegacyConnection(matched.id);
    }
  }

  void enqueuePrompt(
    String prompt, {
    List<RoxumAttachment> attachments = const [],
  }) {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty && attachments.isEmpty) return;
    state = state.copyWith(
      queue: [...state.queue, RoxumQueuedPrompt(trimmed, attachments)],
    );
  }

  void removeQueued(int index) {
    if (index < 0 || index >= state.queue.length) return;
    final next = [...state.queue]..removeAt(index);
    state = state.copyWith(queue: next);
  }

  Future<void> sendImmediately(
    String prompt, {
    List<RoxumAttachment> attachments = const [],
  }) async {
    if (state.isGenerating) {
      stopGeneration();
      await Future<void>.delayed(Duration.zero);
    }
    await sendPrompt(prompt, attachments: attachments);
  }

  Future<void> _restoreToolSelections() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_toolSelectionsPrefsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final mapped = <String, bool>{
          for (final entry in decoded.entries)
            if (entry.value is bool) entry.key.toString(): entry.value as bool,
        };
        state = state.copyWith(
          toolSelections: normalizeAgenticToolSelections(mapped),
        );
      }
    } catch (e) {
      TalkerService.warning(
        '[RoxumChat] Failed to restore tool selections: $e',
      );
    }
  }

  Future<void> _persistToolSelections(Map<String, bool> selections) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_toolSelectionsPrefsKey, jsonEncode(selections));
    } catch (_) {}
  }

  List<RoxumChatSession> _parseSessions(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    final out = <RoxumChatSession>[];
    for (final entry in decoded) {
      try {
        if (entry is Map) {
          out.add(RoxumChatSession.fromJson(entry.cast<String, dynamic>()));
        }
      } catch (_) {
        // One corrupt session must not wipe the whole history.
      }
    }
    return out;
  }

  String? _rustKvDir() {
    if (!QuantumCoreBridge.instance.isAvailable) return null;
    try {
      final appDir = ref.read(runtimeServiceProvider).appDirectory;
      if (appDir.isNotEmpty) {
        return p.join(appDir, 'quantum_kv');
      }
    } catch (_) {}
    return null;
  }

  String? _rustRedbPath() {
    final kvDir = _rustKvDir();
    if (kvDir == null) return null;
    return p.join(kvDir, 'roxum_chats.redb');
  }

  static String _redbIndexKey(String prefsKey) => 'idx:$prefsKey';
  static String _redbSessionKey(String prefsKey, String sessionId) =>
      'sess:$prefsKey:$sessionId';

  Map<String, dynamic> _slimSingleSessionJson(
    RoxumChatSession session, {
    int responseLimit = 12000,
    int reasoningLimit = 6000,
    int timelineLimit = 60,
    int toolOutputLimit = 4000,
    int maxTurnsPerSession = 100,
  }) {
    String clipText(String value, int limit) =>
        value.length > limit ? '${value.substring(0, limit)}…' : value;

    final json = session.toJson();
    final turns = json['turns'];
    if (turns is List) {
      final keptTurns = turns.length > maxTurnsPerSession
          ? turns.sublist(turns.length - maxTurnsPerSession)
          : turns;
      json['turns'] = [
        for (final raw in keptTurns)
          if (raw is Map)
            () {
              final turn = Map<String, dynamic>.from(raw);
              turn['aiResponse'] = clipText(
                turn['aiResponse']?.toString() ?? '',
                responseLimit,
              );
              turn['reasoningText'] = clipText(
                turn['reasoningText']?.toString() ?? '',
                reasoningLimit,
              );
              final timeline = turn['timeline'];
              if (timeline is List) {
                final keptTimeline = timeline.length > timelineLimit
                    ? timeline.sublist(timeline.length - timelineLimit)
                    : timeline;
                turn['timeline'] = [
                  for (final rawItem in keptTimeline)
                    if (rawItem is Map)
                      () {
                        final item = Map<String, dynamic>.from(rawItem);
                        if (item['text'] is String) {
                          item['text'] = clipText(
                            item['text'] as String,
                            toolOutputLimit,
                          );
                        }
                        final call = item['toolCall'];
                        if (call is Map) {
                          final callMap = Map<String, dynamic>.from(call);
                          if (callMap['output'] is String) {
                            callMap['output'] = clipText(
                              callMap['output'] as String,
                              toolOutputLimit,
                            );
                          }
                          item['toolCall'] = callMap;
                        }
                        return item;
                      }(),
                ];
              }
              return turn;
            }(),
      ];
    }
    return json;
  }

  Future<void> _restoreSessions(String prefsKey) async {
    try {
      final kvDir = _rustKvDir();
      final redbPath = _rustRedbPath();
      String? raw;
      var loadedFromRust = false;
      var loadedFromRedb = false;
      List<RoxumChatSession> parsed = const [];

      // Fast path: per-session ACID `redb` store (off UI thread).
      if (redbPath != null) {
        final idxRaw = await QuantumCoreBridge.instance.redbGet(
          dbPath: redbPath,
          key: _redbIndexKey(prefsKey),
        );
        if (_activePrefsKey != prefsKey) return;
        if (idxRaw != null && idxRaw.isNotEmpty) {
          try {
            final ids = (jsonDecode(idxRaw) as List)
                .map((e) => e.toString())
                .where((id) => id.isNotEmpty)
                .toList();
            final payloads = await Future.wait([
              for (final id in ids)
                QuantumCoreBridge.instance.redbGet(
                  dbPath: redbPath,
                  key: _redbSessionKey(prefsKey, id),
                ),
            ]);
            if (_activePrefsKey != prefsKey) return;
            final restored = <RoxumChatSession>[];
            for (final sRaw in payloads) {
              if (sRaw == null || sRaw.isEmpty) continue;
              try {
                final decoded = jsonDecode(sRaw);
                if (decoded is Map) {
                  restored.add(
                    RoxumChatSession.fromJson(
                      Map<String, dynamic>.from(decoded),
                    ),
                  );
                }
              } catch (_) {}
            }
            if (restored.isNotEmpty) {
              parsed = restored;
              loadedFromRust = true;
              loadedFromRedb = true;
            }
          } catch (_) {}
        }
      }

      if (!loadedFromRedb && kvDir != null) {
        final res = await QuantumCoreBridge.instance.kvGet(
          dir: kvDir,
          key: prefsKey,
        );
        if (res != null &&
            res.ok &&
            res.found &&
            (res.value?.isNotEmpty ?? false)) {
          raw = res.value;
          loadedFromRust = true;
        }
      }

      if (_activePrefsKey != prefsKey) return;

      SharedPreferences? prefs;
      if (!loadedFromRedb && (raw == null || raw.isEmpty)) {
        prefs = await SharedPreferences.getInstance();
        if (_activePrefsKey != prefsKey) return;
        raw = prefs.getString(prefsKey);
      }

      if (!loadedFromRedb) {
        if (raw == null || raw.isEmpty) return;
        parsed = _parseSessions(raw);
        if (parsed.isEmpty && !loadedFromRust) {
          // Main copy unreadable: fall back to the pre-write backup.
          prefs ??= await SharedPreferences.getInstance();
          final backup = prefs.getString('${prefsKey}_bak');
          if (backup != null && backup.isNotEmpty) {
            parsed = _parseSessions(backup);
            if (parsed.isNotEmpty) raw = backup;
          }
        }
      }

      // One-time transparent migration into per-session ACID `redb` storage.
      if (!loadedFromRedb && redbPath != null && parsed.isNotEmpty) {
        final kept = parsed.take(25).toList();
        var allOk = true;
        for (final s in kept) {
          final ok = await QuantumCoreBridge.instance.redbPut(
            dbPath: redbPath,
            key: _redbSessionKey(prefsKey, s.id),
            value: jsonEncode(_slimSingleSessionJson(s)),
          );
          if (!ok) allOk = false;
        }
        if (allOk) {
          final idxOk = await QuantumCoreBridge.instance.redbPut(
            dbPath: redbPath,
            key: _redbIndexKey(prefsKey),
            value: jsonEncode([for (final s in kept) s.id]),
          );
          if (idxOk) {
            prefs ??= await SharedPreferences.getInstance();
            await prefs.remove(prefsKey);
            await prefs.remove('${prefsKey}_bak');
          }
        }
      } else if (!loadedFromRust &&
          kvDir != null &&
          parsed.isNotEmpty &&
          raw != null &&
          raw.isNotEmpty) {
        final migrated = await QuantumCoreBridge.instance.kvPut(
          dir: kvDir,
          key: prefsKey,
          value: raw,
        );
        if (migrated != null && migrated.ok) {
          prefs ??= await SharedPreferences.getInstance();
          await prefs.remove(prefsKey);
          await prefs.remove('${prefsKey}_bak');
        }
      }

      if (_activePrefsKey != prefsKey) return;
      final stillInitial =
          state.sessions.length == 1 && state.sessions.first.turns.isEmpty;
      if (parsed.isNotEmpty && !_sessionsDirty && stillInitial) {
        state = state.copyWith(
          sessions: parsed,
          currentSessionId: parsed.first.id,
          sessionUsage: _usageForSession(parsed.first),
        );
      } else if (parsed.isNotEmpty && _sessionsDirty) {
        final ids = state.sessions.map((s) => s.id).toSet();
        state = state.copyWith(
          sessions: [
            ...state.sessions,
            ...parsed.where((s) => !ids.contains(s.id)),
          ],
        );
      }
    } catch (e) {
      TalkerService.warning('[RoxumChat] Failed to restore sessions: $e');
    }
  }

  static RoxumUsageStats _usageForSession(RoxumChatSession session) {
    var acc = const RoxumUsageStats();
    for (final t in session.turns) {
      if (t.usage.totalTokens > 0) {
        acc = acc + t.usage;
      }
    }
    return acc;
  }

  Future<void>? _persistChain;
  Timer? _persistDebounceTimer;
  final Set<String> _backedUpKeys = {};

  /// Schedules session persistence with a debounce window so rapid streaming
  /// deltas (12+ flushes/sec) do not synchronously JSON-encode and rewrite
  /// `SharedPreferences` on every frame.
  void _schedulePersistSessions({
    Duration delay = const Duration(milliseconds: 1500),
  }) {
    if (!_sessionsDirty) return;
    _persistDebounceTimer?.cancel();
    _persistDebounceTimer = Timer(delay, () {
      _persistDebounceTimer = null;
      unawaited(_persistSessions());
    });
  }

  Future<void> _persistSessions() async {
    _persistDebounceTimer?.cancel();
    _persistDebounceTimer = null;
    if (!_sessionsDirty) return;
    // Capture key + snapshot SYNCHRONOUSLY: encoding after an await let a
    // workspace switch overwrite the old workspace history with the new
    // workspace's fresh state, and concurrent unawaited writes could land
    // out of order (older snapshot finishing last).
    final key = _activePrefsKey;
    final kvDir = _rustKvDir();
    final redbPath = _rustRedbPath();
    final keptSessions = state.sessions.take(25).toList();
    final orderedIds = [for (final s in keptSessions) s.id];
    final dirtyIds = _dirtySessionIds.isEmpty
        ? orderedIds.toSet()
        : Set<String>.from(_dirtySessionIds);
    final deletedIds = Set<String>.from(_deletedSessionIds);
    final orderDirty = _sessionOrderDirty || !_backedUpKeys.contains(key);
    final dirtyPayloads = <String, String>{};
    for (final s in keptSessions) {
      if (dirtyIds.contains(s.id)) {
        dirtyPayloads[s.id] = jsonEncode(_slimSingleSessionJson(s));
      }
    }
    _persistChain = (_persistChain ?? Future<void>.value()).then((_) async {
      try {
        // Fast path: write ONLY changed sessions into ACID `redb` off UI thread.
        if (redbPath != null) {
          var allOk = true;
          for (final entry in dirtyPayloads.entries) {
            final ok = await QuantumCoreBridge.instance.redbPut(
              dbPath: redbPath,
              key: _redbSessionKey(key, entry.key),
              value: entry.value,
            );
            if (ok) {
              _dirtySessionIds.remove(entry.key);
            } else {
              allOk = false;
            }
          }
          for (final delId in deletedIds) {
            final ok = await QuantumCoreBridge.instance.redbDelete(
              dbPath: redbPath,
              key: _redbSessionKey(key, delId),
            );
            if (ok) {
              _deletedSessionIds.remove(delId);
            } else {
              allOk = false;
            }
          }
          if (orderDirty) {
            final idxOk = await QuantumCoreBridge.instance.redbPut(
              dbPath: redbPath,
              key: _redbIndexKey(key),
              value: jsonEncode(orderedIds),
            );
            if (idxOk) {
              _sessionOrderDirty = false;
            } else {
              allOk = false;
            }
          }
          if (allOk) {
            _sessionsDirty =
                _dirtySessionIds.isNotEmpty ||
                _deletedSessionIds.isNotEmpty ||
                _sessionOrderDirty;
            if (_backedUpKeys.add(key)) {
              try {
                final prefs = await SharedPreferences.getInstance();
                if (prefs.containsKey(key)) await prefs.remove(key);
                if (prefs.containsKey('${key}_bak')) {
                  await prefs.remove('${key}_bak');
                }
              } catch (_) {}
            }
            return;
          }
        }
        final encoded = _encodeSessionsForDisk();
        if (kvDir != null) {
          final put = await QuantumCoreBridge.instance.kvPut(
            dir: kvDir,
            key: key,
            value: encoded,
          );
          if (put != null && put.ok) {
            _sessionsDirty = false;
            _dirtySessionIds.clear();
            _deletedSessionIds.clear();
            _sessionOrderDirty = false;
            if (_backedUpKeys.add(key)) {
              // Ensure legacy SharedPreferences blob is purged so startup XML stays tiny.
              try {
                final prefs = await SharedPreferences.getInstance();
                if (prefs.containsKey(key)) await prefs.remove(key);
                if (prefs.containsKey('${key}_bak')) {
                  await prefs.remove('${key}_bak');
                }
              } catch (_) {}
            }
            return;
          }
        }
        final prefs = await SharedPreferences.getInstance();
        if (_backedUpKeys.add(key)) {
          final previous = prefs.getString(key);
          if (previous != null && previous.isNotEmpty && previous != encoded) {
            await prefs.setString('${key}_bak', previous);
          }
        }
        final ok = await prefs.setString(key, encoded);
        if (ok) {
          _sessionsDirty = false;
          _dirtySessionIds.clear();
          _deletedSessionIds.clear();
          _sessionOrderDirty = false;
        }
      } catch (_) {
        // Keep dirty: next update / dispose retries the write.
      }
    });
    await _persistChain;
  }

  String _encodeSessionsForDisk() {
    String clipText(String value, int limit) =>
        value.length > limit ? '${value.substring(0, limit)}…' : value;

    List<Map<String, dynamic>> slim({
      required int responseLimit,
      required int reasoningLimit,
      required int timelineLimit,
      required int toolOutputLimit,
      required int maxTurnsPerSession,
    }) {
      return [
        for (final session in state.sessions.take(25))
          () {
            final json = session.toJson();
            final turns = json['turns'];
            if (turns is List) {
              final keptTurns = turns.length > maxTurnsPerSession
                  ? turns.sublist(turns.length - maxTurnsPerSession)
                  : turns;
              json['turns'] = [
                for (final raw in keptTurns)
                  if (raw is Map)
                    () {
                      final turn = Map<String, dynamic>.from(raw);
                      turn['aiResponse'] = clipText(
                        turn['aiResponse']?.toString() ?? '',
                        responseLimit,
                      );
                      turn['reasoningText'] = clipText(
                        turn['reasoningText']?.toString() ?? '',
                        reasoningLimit,
                      );
                      final timeline = turn['timeline'];
                      if (timeline is List) {
                        final keptTimeline = timeline.length > timelineLimit
                            ? timeline.sublist(timeline.length - timelineLimit)
                            : timeline;
                        turn['timeline'] = [
                          for (final rawItem in keptTimeline)
                            if (rawItem is Map)
                              () {
                                final item = Map<String, dynamic>.from(rawItem);
                                if (item['text'] is String) {
                                  item['text'] = clipText(
                                    item['text'] as String,
                                    toolOutputLimit,
                                  );
                                }
                                final call = item['toolCall'];
                                if (call is Map) {
                                  final callMap = Map<String, dynamic>.from(
                                    call,
                                  );
                                  if (callMap['output'] is String) {
                                    callMap['output'] = clipText(
                                      callMap['output'] as String,
                                      toolOutputLimit,
                                    );
                                  }
                                  item['toolCall'] = callMap;
                                }
                                return item;
                              }(),
                        ];
                      }
                      return turn;
                    }(),
              ];
            }
            return json;
          }(),
      ];
    }

    // SharedPreferences holds the whole file in memory and silently drops
    // oversized commits: guarantee the payload stays well under the danger
    // zone instead of failing writes forever for heavy histories.
    const maxEncodedLength = 900000;
    var responseLimit = 12000;
    var reasoningLimit = 6000;
    var timelineLimit = 60;
    var toolOutputLimit = 4000;
    var maxTurns = 100;
    while (true) {
      final encoded = jsonEncode(
        slim(
          responseLimit: responseLimit,
          reasoningLimit: reasoningLimit,
          timelineLimit: timelineLimit,
          toolOutputLimit: toolOutputLimit,
          maxTurnsPerSession: maxTurns,
        ),
      );
      if (encoded.length <= maxEncodedLength) return encoded;
      if (timelineLimit <= 6) {
        return jsonEncode(
          slim(
            responseLimit: 1200,
            reasoningLimit: 400,
            timelineLimit: 6,
            toolOutputLimit: 600,
            maxTurnsPerSession: 25,
          ),
        );
      }
      responseLimit = (responseLimit / 2).round().clamp(1200, 12000);
      reasoningLimit = (reasoningLimit / 2).round().clamp(400, 6000);
      timelineLimit = (timelineLimit / 2).round().clamp(6, 60);
      toolOutputLimit = (toolOutputLimit / 2).round().clamp(600, 4000);
      maxTurns = (maxTurns / 2).round().clamp(25, 100);
    }
  }

  void setChatMode(RoxumChatMode mode) {
    state = state.copyWith(chatMode: mode);
    try {
      ref
          .read(sharedPreferencesProvider)
          .setString(_chatModePrefsKey, mode.name);
    } catch (_) {}
  }

  void selectModel(String modelId) {
    state = state.copyWith(selectedModelId: modelId);
    try {
      ref
          .read(sharedPreferencesProvider)
          .setString(_selectedModelPrefsKey, modelId);
    } catch (_) {}
  }

  void toggleTool(String toolName, bool enabled) {
    final next = Map<String, bool>.from(state.toolSelections);
    next[toolName] = enabled;
    state = state.copyWith(toolSelections: next);
    _persistToolSelections(next);
  }

  void toggleInternetAccess(bool enabled) {
    final next = Map<String, bool>.from(state.toolSelections);
    next['webSearch'] = enabled;
    next['fetchWebPage'] = enabled;
    next['fetchLlmsDocs'] = enabled;
    state = state.copyWith(toolSelections: next);
    _persistToolSelections(next);
  }

  /// Detects when a follow-up user message looks like a reusable correction
  /// ("нет, используй...", "не надо...", "don't use...", "always use...") so
  /// the UI can offer a 1-tap auto-`/learn` suggestion chip.
  static String? detectCorrectionSuggestion(String prompt) {
    final clean = prompt.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.length < 14 || clean.length > 180) return null;
    if (clean.startsWith('/')) return null;
    final isCorrection = RegExp(
      r'^(нет[,\s]|не\s+так|не\s+надо|никогда\s+не|всегда\s+используй|'
      r'используй\s+всегда|не\s+используй|запомни[,\s:]|'
      r"don'?t\s+use|never\s+use|always\s+use|no,\s+use|stop\s+using)",
      caseSensitive: false,
    ).hasMatch(clean);
    return isCorrection ? clean : null;
  }

  /// Decides whether an automatic adversarial code review pass should run
  /// before finishing (substantial edits: >= 3 files or >= 80 changed lines).
  static bool shouldTriggerAdversarialReview({
    required bool enabled,
    required bool isAgentMode,
    required bool alreadyReviewed,
    required int editedFileCount,
    required int totalChangedLines,
  }) =>
      enabled &&
      isAgentMode &&
      !alreadyReviewed &&
      (editedFileCount >= 3 || totalChangedLines >= 80);

  /// Extracts lines marked `CRITICAL:` from an adversarial reviewer report.
  static String? extractCriticalReviewFindings(String report) {
    final critical = report
        .split('\n')
        .map((l) => l.trim())
        .where(
          (l) => RegExp(r'^(?:[-*]\s*)?CRITICAL\b', caseSensitive: false)
              .hasMatch(l),
        )
        .toList();
    if (critical.isEmpty) return null;
    return critical.take(8).join('\n');
  }

  void dismissLearnSuggestion() {
    if (state.pendingLearnSuggestion != null) {
      state = state.copyWith(pendingLearnSuggestion: null);
    }
  }

  Future<String?> acceptLearnSuggestion({required bool global}) async {
    final rule = state.pendingLearnSuggestion?.trim() ?? '';
    state = state.copyWith(pendingLearnSuggestion: null);
    if (rule.isEmpty) return null;
    return await teachRule(rule, global: global);
  }

  void resetToolSelections() {
    final defaults = normalizeAgenticToolSelections(null);
    state = state.copyWith(toolSelections: defaults);
    _persistToolSelections(defaults);
  }

  void createNewSession() {
    if (state.isGenerating) return;
    final id = const Uuid().v4();
    final session = RoxumChatSession(
      id: id,
      title: 'Новый чат',
      turns: const [],
      updatedAt: DateTime.now(),
    );
    state = state.copyWith(
      sessions: [session, ...state.sessions],
      currentSessionId: id,
      sessionUsage: const RoxumUsageStats(),
    );
    _markSessionDirty(id, orderChanged: true);
    _persistSessions();
  }

  void switchSession(String id) {
    if (state.isGenerating) return;
    final target = state.sessions.firstWhere(
      (s) => s.id == id,
      orElse: () => state.currentSession,
    );
    state = state.copyWith(
      currentSessionId: id,
      sessionUsage: _usageForSession(target),
    );
  }

  void deleteSession(String id) {
    if (state.isGenerating) return;
    _clearSessionWireCache(id);
    final remaining = state.sessions.where((s) => s.id != id).toList();
    if (remaining.isEmpty) {
      createNewSession();
      return;
    }
    final nextId = state.currentSessionId == id
        ? remaining.first.id
        : state.currentSessionId;
    final nextSession = remaining.firstWhere(
      (s) => s.id == nextId,
      orElse: () => remaining.first,
    );
    state = state.copyWith(
      sessions: remaining,
      currentSessionId: nextId,
      sessionUsage: _usageForSession(nextSession),
    );
    _sessionsDirty = true;
    _dirtySessionIds.remove(id);
    _deletedSessionIds.add(id);
    _sessionOrderDirty = true;
    _persistSessions();
  }

  void stopGeneration() {
    _cancelled = true;
    _activeRunToken++;
    _activeCancelToken?.cancel('stopped_by_user');
    _activeCancelToken = null;
    _activeCli?.cancel();
    _activeCli = null;
    state = state.copyWith(isGenerating: false, statusLine: null);
  }

  Future<void> keepEdit(String filePath) async {
    final next = Map<String, RoxumPendingEdit>.from(state.pendingEdits);
    next.remove(filePath);
    state = state.copyWith(pendingEdits: next);
  }

  Future<void> undoEdit(String filePath) async {
    final edit = state.pendingEdits[filePath];
    if (edit == null) return;
    // Restored sessions don't carry the original content; writing an empty
    // string would destroy the file. Skip the write and just clear the entry.
    if (edit.restored && edit.originalContent.isEmpty) {
      final next = Map<String, RoxumPendingEdit>.from(state.pendingEdits);
      next.remove(filePath);
      state = state.copyWith(pendingEdits: next);
      return;
    }
    try {
      final file = File(filePath);
      if (edit.existedBefore) {
        await file.writeAsString(edit.originalContent);
      } else if (await file.exists()) {
        await file.delete();
      }
      await ref.read(editorProvider.notifier).reloadFileFromDisk(filePath);
    } catch (e) {
      TalkerService.error('[RoxumChat] Failed to undo edit for $filePath: $e');
    }
    final next = Map<String, RoxumPendingEdit>.from(state.pendingEdits);
    next.remove(filePath);
    state = state.copyWith(pendingEdits: next);
  }

  Future<void> keepAllEdits() async {
    state = state.copyWith(pendingEdits: {});
  }

  Future<void> undoAllEdits() async {
    final paths = state.pendingEdits.keys.toList();
    for (final path in paths) {
      await undoEdit(path);
    }
  }

  /// Reverts a single diff hunk in a pending file edit without discarding the
  /// remaining changes in that file.
  Future<bool> revertFileHunk(String filePath, DiffHunk hunk) async {
    final existing = state.pendingEdits[filePath];
    if (existing == null || existing.restored) return false;
    final nextContent = DiffHunkService.revertSingleHunk(
      original: existing.originalContent,
      updated: existing.updatedContent,
      hunk: hunk,
    );
    if (nextContent == existing.updatedContent) return false;
    try {
      final file = File(filePath);
      await file.writeAsString(nextContent);
      await ref.read(editorProvider.notifier).reloadFileFromDisk(filePath);
    } catch (e) {
      TalkerService.error(
        '[RoxumChat] Failed to revert hunk for $filePath: $e',
      );
      return false;
    }
    final nextPending = Map<String, RoxumPendingEdit>.from(state.pendingEdits);
    if (nextContent == existing.originalContent) {
      nextPending.remove(filePath);
    } else {
      final remaining = DiffHunkService.computeHunks(
        existing.originalContent,
        nextContent,
      );
      var added = 0;
      var removed = 0;
      for (final h in remaining) {
        added += h.addedCount;
        removed += h.removedCount;
      }
      nextPending[filePath] = RoxumPendingEdit(
        filePath: existing.filePath,
        originalContent: existing.originalContent,
        updatedContent: nextContent,
        existedBefore: existing.existedBefore,
        addedLines: added,
        removedLines: removed,
        savedDiffLines: RoxumPendingEdit.computeCompactDiffLines(
          existing.originalContent,
          nextContent,
        ),
      );
    }
    state = state.copyWith(pendingEdits: nextPending);
    return true;
  }

  /// Saves a user-taught preference/rule globally or for the current project
  /// and invalidates cached system prompts so the very next turn obeys it.
  Future<String> teachRule(String rawRule, {bool global = true}) async {
    final workspace = ref.read(workspaceProvider).currentPath ?? '';
    final path = await RoxumLearnedRules.addRule(
      rawRule,
      global: global,
      workspace: workspace,
    );
    _sessionFrozenSystemPrompt.clear();
    _sessionLastMemoryBlock.clear();
    return path;
  }

  String _checkpointDirForTurn(String workspace, String turnId) {
    final safeId = turnId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return p.join(workspace, '.quantum', 'checkpoints', safeId);
  }

  void _saveTurnFileCheckpoint(
    String workspace,
    String turnId,
    RoxumPendingEdit edit,
  ) {
    if (workspace.isEmpty) return;
    if (edit.originalContent.length > 2 * 1024 * 1024) return;
    try {
      final dir = Directory(_checkpointDirForTurn(workspace, turnId));
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      final manifestFile = File(p.join(dir.path, 'manifest.json'));
      final manifest = <String, dynamic>{};
      if (manifestFile.existsSync()) {
        final decoded = jsonDecode(manifestFile.readAsStringSync());
        if (decoded is Map) {
          manifest.addAll(decoded.cast<String, dynamic>());
        }
      }
      // Keep the earliest pre-turn baseline for each filePath.
      if (manifest.containsKey(edit.filePath)) return;
      String? backupName;
      if (edit.existedBefore) {
        backupName = 'file_${manifest.length}.bak';
        File(p.join(dir.path, backupName))
            .writeAsStringSync(edit.originalContent);
      }
      manifest[edit.filePath] = {
        'existedBefore': edit.existedBefore,
        if (backupName != null) 'backup': backupName,
      };
      manifestFile.writeAsStringSync(jsonEncode(manifest));
      _pruneOldCheckpoints(workspace);
    } catch (_) {}
  }

  void _pruneOldCheckpoints(String workspace) {
    try {
      final root = Directory(p.join(workspace, '.quantum', 'checkpoints'));
      if (!root.existsSync()) return;
      final dirs = root.listSync().whereType<Directory>().toList();
      if (dirs.length <= 12) return;
      dirs.sort(
        (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
      );
      for (final old in dirs.skip(12)) {
        try {
          old.deleteSync(recursive: true);
        } catch (_) {}
      }
    } catch (_) {}
  }

  /// Captures a lightweight non-invasive Git tree snapshot (tracked + unstaged
  /// modifications via a temporary index file, plus pre-turn untracked list)
  /// without modifying `.git/index` or `git stash`. Allows full rollback even
  /// after arbitrary `runCommand` shell mutations.
  Future<void> _captureTurnGitSnapshot(
    String workspace,
    String guestWorkspace,
    String turnId,
  ) async {
    if (workspace.isEmpty || guestWorkspace.isEmpty) return;
    try {
      if (!Directory(p.join(workspace, '.git')).existsSync()) return;
      final runtime = ref.read(runtimeServiceProvider);
      final cwd = shellQuote(guestWorkspace);
      final out = await runtime
          .runCommand(
            'cd $cwd && tmpidx=\$(mktemp) && '
            '(cp .git/index "\$tmpidx" 2>/dev/null || true) && '
            'GIT_INDEX_FILE="\$tmpidx" git add -u 2>/dev/null || true; '
            'tree=\$(GIT_INDEX_FILE="\$tmpidx" git write-tree 2>/dev/null); '
            'rm -f "\$tmpidx"; '
            'echo "__QIDE_TREE__:\$tree"; '
            'git ls-files --others --exclude-standard 2>/dev/null | head -n 500',
          )
          .timeout(const Duration(seconds: 6));
      final match = RegExp(r'__QIDE_TREE__:([0-9a-fA-F]{40})').firstMatch(out);
      final treeSha = match?.group(1);
      if (treeSha == null || treeSha.isEmpty) return;

      final afterMarker = out.substring(match!.end).split('\n');
      final untracked = <String>[
        for (final line in afterMarker)
          if (line.trim().isNotEmpty && !line.trim().startsWith('.quantum/'))
            line.trim(),
      ];

      final dir = Directory(_checkpointDirForTurn(workspace, turnId));
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final manifestFile = File(p.join(dir.path, 'manifest.json'));
      final manifest = <String, dynamic>{};
      if (manifestFile.existsSync()) {
        final decoded = jsonDecode(manifestFile.readAsStringSync());
        if (decoded is Map) manifest.addAll(decoded.cast<String, dynamic>());
      }
      manifest['__gitTreeSha__'] = treeSha;
      manifest['__gitUntrackedBefore__'] = untracked;
      manifestFile.writeAsStringSync(jsonEncode(manifest));
      _pruneOldCheckpoints(workspace);
    } catch (_) {}
  }

  /// Returns true if [turn] has file edits or shell-command mutations that can
  /// be rolled back from memory or from `.quantum/checkpoints/<turnId>`.
  bool canUndoTurn(RoxumConversationTurn turn) {
    final ranShell = turn.toolCalls.any((c) => c.name == 'runCommand');
    if (turn.fileEdits.isEmpty && !ranShell) return false;
    final hasInMemory = turn.fileEdits.any(
      (e) =>
          (!e.restored && (e.originalContent.isNotEmpty || !e.existedBefore)) ||
          state.pendingEdits.containsKey(e.filePath),
    );
    if (hasInMemory) return true;
    final workspace = ref.read(workspaceProvider).currentPath ?? '';
    if (workspace.isEmpty) return false;
    try {
      final manifestFile = File(
        p.join(_checkpointDirForTurn(workspace, turn.id), 'manifest.json'),
      );
      if (!manifestFile.existsSync()) return false;
      if (turn.fileEdits.isNotEmpty) return true;
      final decoded = jsonDecode(manifestFile.readAsStringSync());
      return decoded is Map && decoded['__gitTreeSha__'] is String;
    } catch (_) {
      return false;
    }
  }

  /// Reverts all revertible file edits and (when available) Git tree snapshot
  /// mutations made during [turn], returning the number of restored items.
  Future<int> undoTurnEdits(RoxumConversationTurn turn) async {
    var reverted = 0;
    final nextPending = Map<String, RoxumPendingEdit>.from(state.pendingEdits);
    final seen = <String>{};
    final workspace = ref.read(workspaceProvider).currentPath ?? '';
    Map<String, dynamic>? diskManifest;
    String? checkpointDir;
    if (workspace.isNotEmpty) {
      try {
        checkpointDir = _checkpointDirForTurn(workspace, turn.id);
        final mf = File(p.join(checkpointDir, 'manifest.json'));
        if (mf.existsSync()) {
          final decoded = jsonDecode(mf.readAsStringSync());
          if (decoded is Map) {
            diskManifest = decoded.cast<String, dynamic>();
          }
        }
      } catch (_) {}
    }

    for (final edit in turn.fileEdits) {
      if (!seen.add(edit.filePath)) continue;
      final source = nextPending[edit.filePath] ?? edit;
      var canUseMemory = !source.restored || source.originalContent.isNotEmpty;
      var existedBefore = source.existedBefore;
      var restoreContent = source.originalContent;

      if (!canUseMemory &&
          diskManifest != null &&
          checkpointDir != null &&
          diskManifest[edit.filePath] is Map) {
        final entry = Map<String, dynamic>.from(
          diskManifest[edit.filePath] as Map,
        );
        existedBefore = entry['existedBefore'] == true;
        if (!existedBefore) {
          canUseMemory = true;
        } else {
          final backupName = entry['backup']?.toString();
          if (backupName != null && backupName.isNotEmpty) {
            final bf = File(p.join(checkpointDir, backupName));
            if (bf.existsSync()) {
              restoreContent = bf.readAsStringSync();
              canUseMemory = true;
            }
          }
        }
      }

      if (!canUseMemory) {
        nextPending.remove(edit.filePath);
        continue;
      }
      try {
        final file = File(source.filePath);
        if (existedBefore) {
          await file.writeAsString(restoreContent);
        } else if (await file.exists()) {
          await file.delete();
        }
        await ref
            .read(editorProvider.notifier)
            .reloadFileFromDisk(source.filePath);
        reverted++;
      } catch (e) {
        TalkerService.error(
          '[RoxumChat] Failed to undo turn edit for ${source.filePath}: $e',
        );
      }
      nextPending.remove(edit.filePath);
    }

    // If a Git snapshot exists and the turn ran shell commands (or had no
    // direct file backups), restore the pre-turn Git tree and remove only
    // newly created untracked files (never touching `.quantum/` or gitignored).
    final gitTreeSha = diskManifest?['__gitTreeSha__']?.toString();
    final ranShell = turn.toolCalls.any((c) => c.name == 'runCommand');
    if (gitTreeSha != null &&
        RegExp(r'^[0-9a-fA-F]{40}$').hasMatch(gitTreeSha) &&
        workspace.isNotEmpty &&
        (ranShell || reverted == 0)) {
      try {
        final runtime = ref.read(runtimeServiceProvider);
        final guestWorkspace = runtime.toProotPath(workspace);
        if (guestWorkspace.isNotEmpty) {
          final cwd = shellQuote(guestWorkspace);
          await runtime
              .runCommand('cd $cwd && git checkout $gitTreeSha -- .')
              .timeout(const Duration(seconds: 10));
          final beforeUntracked =
              (diskManifest?['__gitUntrackedBefore__'] as List?)
                  ?.map((e) => e.toString())
                  .toSet() ??
              <String>{};
          final currentUntrackedOut = await runtime
              .runCommand(
                'cd $cwd && git ls-files --others --exclude-standard 2>/dev/null | head -n 500',
              )
              .timeout(const Duration(seconds: 6));
          for (final rel in currentUntrackedOut.split('\n')) {
            final trimmed = rel.trim();
            if (trimmed.isEmpty ||
                trimmed.startsWith('.quantum/') ||
                beforeUntracked.contains(trimmed)) {
              continue;
            }
            final f = File(p.join(workspace, trimmed));
            if (await f.exists()) {
              await f.delete();
            }
          }
          for (final open in ref.read(editorProvider).openFiles) {
            await ref
                .read(editorProvider.notifier)
                .reloadFileFromDisk(open.path);
          }
          if (reverted == 0) reverted = 1;
        }
      } catch (e) {
        TalkerService.warning('[RoxumChat] Git snapshot restore failed: $e');
      }
    }

    state = state.copyWith(pendingEdits: nextPending);
    if (reverted > 0) {
      if (checkpointDir != null) {
        try {
          final d = Directory(checkpointDir);
          if (d.existsSync()) d.deleteSync(recursive: true);
        } catch (_) {}
      }
      _updateTurn(
        turn.id,
        (t) => t.copyWith(
          fileEdits: [
            for (final fe in t.fileEdits)
              RoxumPendingEdit(
                filePath: fe.filePath,
                originalContent: '',
                updatedContent: fe.updatedContent,
                existedBefore: fe.existedBefore,
                addedLines: fe.addedLines,
                removedLines: fe.removedLines,
                restored: true,
                savedDiffLines: fe.savedDiffLines.isNotEmpty
                    ? fe.savedDiffLines
                    : RoxumPendingEdit.computeCompactDiffLines(
                        fe.originalContent,
                        fe.updatedContent,
                      ),
              ),
          ],
        ),
      );
    }
    return reverted;
  }

  /// Switches from Architect/Plan mode to Agent mode and executes the approved
  /// plan while keeping the live exploration context warm.
  Future<void> approveAndExecutePlan(RoxumConversationTurn turn) async {
    if (state.isGenerating) return;
    setChatMode(RoxumChatMode.agent);
    final steps = [
      for (var i = 0; i < turn.planItems.length; i++)
        '${i + 1}. ${turn.planItems[i].step}',
    ].join('\n');
    final prompt = steps.isEmpty
        ? 'Утверждаю план. Выполни все шаги плана аккуратно и проверь результат (`verifyProject` / `getLspDiagnostics`).'
        : 'Утверждаю план. Выполни все шаги плана по порядку, обновляя статусы через `updatePlan`, и проверь результат (`verifyProject` / `getLspDiagnostics`):\n$steps';
    await sendPrompt(prompt);
  }

  /// Compacts earlier turns in the active session into a single factual
  /// summary turn to reduce prompt token usage while keeping recent context.
  int compactSession() {
    final turns = state.currentSession.turns;
    if (turns.length <= 1) return 0;
    _clearSessionWireCache(state.currentSessionId);
    final workspace = ref.read(workspaceProvider).currentPath ?? '';
    final toCompact = turns.sublist(0, turns.length - 1);
    final kept = turns.last;
    final buf = StringBuffer('Сжата история (${toCompact.length} ходов):\n');
    for (var i = 0; i < toCompact.length; i++) {
      final t = toCompact[i];
      final summary = _buildTurnHistorySummary(t, workspace);
      final shortSummary = summary.length > 400
          ? '${summary.substring(0, 400)}…'
          : summary;
      buf.writeln('- **Ход ${i + 1}**: ${t.userRequest}');
      if (shortSummary.trim().isNotEmpty) {
        buf.writeln('  ${shortSummary.replaceAll('\n', ' ')}');
      }
    }
    final summaryTurn = RoxumConversationTurn(
      id: const Uuid().v4(),
      userRequest: '/compact',
      aiResponse: buf.toString().trimRight(),
      timestamp: DateTime.now(),
    );
    _updateCurrentSession(turns: [summaryTurn, kept]);
    return toCompact.length;
  }

  void _appendInfoTurn(String request, String text) {
    final turn = RoxumConversationTurn(
      id: const Uuid().v4(),
      userRequest: request,
      aiResponse: text,
      timestamp: DateTime.now(),
    );
    _updateCurrentSession(turns: [...state.currentSession.turns, turn]);
  }

  /// Executes built-in CLI-style slash commands (`/plan`, `/compact`,
  /// `/skills`, `/mcp`, `/undo`). Returns `true` if handled locally.
  Future<bool> handleSlashCommand(String raw) async {
    final trimmed = raw.trim();
    if (!trimmed.startsWith('/')) return false;
    final spaceIdx = trimmed.indexOf(RegExp(r'\s'));
    final cmd = (spaceIdx == -1 ? trimmed : trimmed.substring(0, spaceIdx))
        .toLowerCase();
    final arg = spaceIdx == -1 ? '' : trimmed.substring(spaceIdx + 1).trim();

    final activeKind = AgentKind.fromStored(state.cliAgentId);
    if (activeKind != AgentKind.native &&
        await _handleCliSlashCommand(activeKind, cmd, arg, trimmed)) {
      return true;
    }

    switch (cmd) {
      case '/learn':
        final learnArg = arg.trim();
        final ws = ref.read(workspaceProvider).currentPath ?? '';
        if (learnArg.isEmpty) {
          final existing = RoxumLearnedRules.loadGlobalRulesBlock(
            maxChars: 1200,
          );
          final b = StringBuffer(
            '**Автообучение Roxum (`/learn`)**:\n'
            '- `/learn <правило>` — запомнить глобально для всех проектов (например: `/learn всегда собирай APK под arm64`)\n'
            '- `/learn project <правило>` — сохранить в `.quantum/agent_memory.md` текущего проекта\n'
            '- `/learn skill <id>: <инструкция>` — создать переиспользуемый `SKILL.md`',
          );
          if (existing.isNotEmpty) {
            b.writeln('\n\n**Текущие глобальные правила**:\n$existing');
          }
          _appendInfoTurn(trimmed, b.toString());
          return true;
        }
        try {
          if (learnArg.toLowerCase().startsWith('skill ')) {
            final rest = learnArg.substring('skill '.length).trim();
            final colon = rest.indexOf(':');
            final rawId = colon > 0
                ? rest.substring(0, colon).trim()
                : 'custom-rule';
            final body = colon > 0 ? rest.substring(colon + 1).trim() : rest;
            if (body.isEmpty) {
              _appendInfoTurn(
                trimmed,
                'Укажите инструкцию после двоеточия, например: `/learn skill riverpod: Используй Riverpod Notifier вместо ChangeNotifier`.',
              );
              return true;
            }
            final skillPath = await RoxumLearnedRules.createSkillFromRule(
              id: rawId,
              title: rawId,
              description: body.length > 110
                  ? '${body.substring(0, 110)}…'
                  : body,
              body: body,
              workspace: ws,
              global: true,
            );
            _sessionFrozenSystemPrompt.clear();
            _appendInfoTurn(
              trimmed,
              'Создан новый скилл `$rawId` → `$skillPath`. Он автоматически активен со следующего шага.',
            );
            return true;
          }
          final isProjectOnly = learnArg.toLowerCase().startsWith('project ');
          final ruleText = isProjectOnly
              ? learnArg.substring('project '.length).trim()
              : learnArg;
          final savedPath = await teachRule(ruleText, global: !isProjectOnly);
          _appendInfoTurn(
            trimmed,
            'Запомнил правило (${isProjectOnly ? 'проект' : 'глобально'}):\n> $ruleText\n\nСохранено в `$savedPath`.',
          );
        } catch (e) {
          _appendInfoTurn(trimmed, 'Не удалось сохранить правило: $e');
        }
        return true;

      case '/skills':
        final trimmedArg = arg.trim();
        if (trimmedArg.toLowerCase() == 'update' ||
            trimmedArg.toLowerCase() == 'check') {
          final summary = await ref
              .read(remoteSkillRegistryProvider.notifier)
              .checkAndUpdateAll(silent: false, forceDownload: true);
          final b = StringBuffer('**Проверка обновлений скиллов**:\n');
          if (summary.checked == 0) {
            b.writeln('Нет установленных GitHub-скиллов для обновления.');
          } else {
            b.writeln(
              'Проверено: ${summary.checked} · обновлено: ${summary.updated} · актуально: ${summary.upToDate}'
              '${summary.failed > 0 ? ' · ошибок: ${summary.failed}' : ''}',
            );
            for (final label in summary.updatedLabels) {
              b.writeln('- Обновлён: `$label`');
            }
            for (final err in summary.errors) {
              b.writeln('- Ошибка: $err');
            }
          }
          _appendInfoTurn(trimmed, b.toString().trimRight());
          return true;
        }
        if (trimmedArg.toLowerCase().startsWith('install ')) {
          final repoArg = trimmedArg.substring('install '.length).trim();
          try {
            final installed = await ref
                .read(remoteSkillRegistryProvider.notifier)
                .installFromGitHub(repoArg);
            _appendInfoTurn(
              trimmed,
              'Установлен скилл `${installed.id}` (${installed.displayVersion}) из `${installed.repo}`. Автообновление включено.',
            );
          } catch (e) {
            _appendInfoTurn(
              trimmed,
              'Не удалось установить скилл из `$repoArg`: $e',
            );
          }
          return true;
        }
        final workspace = ref.read(workspaceProvider).currentPath ?? '';
        final skills = RoxumSkillLoader.loadAllSkills(workspace);
        if (skills.isEmpty) {
          _appendInfoTurn(trimmed, 'Установленных скиллов пока нет.');
          return true;
        }
        final b = StringBuffer('**Доступные скиллы (${skills.length})**:\n');
        for (final s in skills) {
          final ver = s.version != null && s.version!.isNotEmpty
              ? ' v${s.version}'
              : '';
          final src = s.repo != null && s.repo!.isNotEmpty
              ? 'GitHub: ${s.repo}$ver'
              : (s.scope == 'cli'
                    ? 'CLI SKILL.md$ver'
                    : (s.sourcePath != null
                          ? '${s.scope == 'project' ? 'проект' : 'глобальный'} SKILL.md$ver'
                          : 'встроенный'));
          final files = s.resources.isNotEmpty
              ? ', ${s.resources.length} файлов'
              : '';
          final desc = s.description.isEmpty ? s.name : s.description;
          b.writeln('- `${s.id}` ($src$files) — $desc');
        }
        b.writeln(
          '\nАгент подгружает полные инструкции и `references/` по мере необходимости через `useSkill`.\n'
          'Команды: `/skills update` · `/skills install owner/repo`',
        );
        _appendInfoTurn(trimmed, b.toString().trimRight());
        return true;

      case '/help':
        _appendInfoTurn(
          trimmed,
          '**Команды встроенного агента Roxum**:\n'
          '- `/skills` — все скиллы (встроенные, проектные, GitHub и авто-подхваченные из CLI)\n'
          '- `/skills update` · `/skills install owner/repo`\n'
          '- `/mcp` — подключённые MCP-серверы IDE\n'
          '- `/mcp import` — импортировать MCP-серверы из Claude, Gemini, OpenCode и Codex прямо в Roxum\n'
          '- `/mcp serve start|stop|status` — раздать инструменты QuantumIDE другим CLI\n'
          '- `/plan <задача>` — режим архитектора и пошаговый план\n'
          '- `/spec <задача>` — спецификация с критериями приёмки (Agent Skills)\n'
          '- `/review` — код-ревью текущего `git diff`\n'
          '- `/verify` — прогон анализатора и тестов проекта\n'
          '- `/map [запрос | note <текст>]` — карта проекта `.quantum_ide/PROJECT_MAP.md` (кнопки, окна, вкладки, файлы)\n'
          '- `/router [reset]` — состояние OmniRoute fallback и cooldown провайдеров\n'
          '- `/mission [pause|clear]` — статус/управление долгоживущей миссией Omega\n'
          '- `/learn <правило>` · `/learn skill <id>: <текст>` — запомнить правило или создать SKILL.md\n'
          '- `/compact` — сжать историю диалога\n'
          '- `/undo` · `/checkpoints` — откат правок и просмотр чекпоинтов',
        );
        return true;

      case '/map':
        final mapWs = ref.read(workspaceProvider).currentPath ?? '';
        if (mapWs.isEmpty) {
          _appendInfoTurn(trimmed, 'Сначала откройте папку проекта.');
          return true;
        }
        final mapArg = arg.trim();
        if (mapArg.toLowerCase().startsWith('note ')) {
          final noteText = mapArg.substring(5).trim();
          await ProjectGraphIndex.instance.appendNote(mapWs, noteText);
          _appendInfoTurn(
            trimmed,
            'Записано в `.quantum_ide/PROJECT_MAP.md`:\n- $noteText',
          );
          return true;
        }
        final mapOut = await ProjectGraphIndex.instance.query(
          mapWs,
          search: mapArg.isEmpty ? null : mapArg,
        );
        _appendInfoTurn(trimmed, mapOut);
        return true;

      case '/router':
        if (arg.trim().toLowerCase() == 'reset') {
          ProviderCircuitBreaker.instance.resetAll();
          _appendInfoTurn(
            trimmed,
            'Все cooldown маршрутизатора провайдеров сброшены.',
          );
          return true;
        }
        final report = ProviderCircuitBreaker.instance.formatStatusReport(
          availableModels(ref.read(settingsProvider)),
        );
        _appendInfoTurn(trimmed, report);
        return true;

      case '/mission':
        final mWs = ref.read(workspaceProvider).currentPath ?? '';
        if (mWs.isEmpty) {
          _appendInfoTurn(trimmed, 'Сначала откройте папку проекта.');
          return true;
        }
        final mSub = arg.trim().toLowerCase();
        if (mSub == 'clear') {
          await MissionStore.instance.clear(mWs);
          _appendInfoTurn(trimmed, 'Чекпоинт миссии удалён.');
          return true;
        }
        if (mSub == 'pause') {
          final cur = await MissionStore.instance.loadActive(mWs);
          if (cur != null) {
            await MissionStore.instance.save(
              mWs,
              cur.copyWith(status: 'paused', updatedAt: DateTime.now()),
            );
          }
          _appendInfoTurn(
            trimmed,
            cur == null
                ? 'Активной миссии нет.'
                : 'Миссия поставлена на паузу.',
          );
          return true;
        }
        final curMission = await MissionStore.instance.loadActive(mWs);
        _appendInfoTurn(
          trimmed,
          curMission == null
              ? 'Активной миссии нет. Попросите агента запустить многошаговую задачу — он создаст чекпоинт через `missionControl`.'
              : curMission.formatMarkdown(),
        );
        return true;

      case '/spec':
        if (arg.isEmpty) {
          _appendInfoTurn(trimmed, 'Использование: `/spec <описание задачи>`');
          return true;
        }
        unawaited(
          sendPrompt(
            'Активируй скилл `engineering-workflow` и сначала вызови `getProjectMap`. '
            'Составь краткую спецификацию задачи (цель, критерии приёмки, точные файлы и границы правок), '
            'не внося лишних изменений: $arg',
          ),
        );
        return true;

      case '/review':
        unawaited(
          sendPrompt(
            'Активируй скилл `engineering-workflow`. Выполни `git diff` и проведи строгое ревью '
            '(баги, null-safety, безопасность, лишний код, отсутствующие тесты) с конкретными файлами и строками.',
          ),
        );
        return true;

      case '/verify':
        unawaited(
          sendPrompt(
            'Активируй скилл `engineering-workflow`. Запусти подходящую проверку/анализатор и тесты проекта '
            '(flutter analyze/test, npm test, pytest или cargo test) и выведи краткий реальный результат.',
          ),
        );
        return true;

      case '/mcp':
        final workspaceMcp = ref.read(workspaceProvider).currentPath ?? '';
        if (arg.toLowerCase().startsWith('import')) {
          final runtime = ref.read(runtimeServiceProvider);
          final discovered = CliMcpImporter.discoverAll(
            workspace: workspaceMcp,
            androidFilesDir: runtime.filesDir,
          );
          if (discovered.isEmpty) {
            _appendInfoTurn(
              trimmed,
              'В конфигах установленных CLI (`~/.claude.json`, `~/.gemini/settings.json`, `~/.config/opencode/opencode.json*`, `~/.codex/config.toml`, `.mcp.json`) MCP-серверы не найдены.',
            );
            return true;
          }
          final existing = ref.read(mcpServersProvider).value ?? const [];
          final existingNames = {
            for (final s in existing) s.name.trim().toLowerCase(),
          };
          final added = <String>[];
          final skipped = <String>[];
          final actions = ref.read(mcpActionsProvider);
          for (final srv in discovered) {
            if (existingNames.contains(srv.name.toLowerCase())) {
              skipped.add('${srv.name} (${srv.source})');
              continue;
            }
            try {
              await actions.saveServer(
                name: srv.name,
                url: srv.url,
                transport: srv.transport,
                headers: srv.headers.isEmpty ? null : srv.headers,
                connectNow: true,
              );
              existingNames.add(srv.name.toLowerCase());
              added.add(
                '**${srv.name}** (`${srv.transport}`, из `${srv.source}`)',
              );
            } catch (_) {
              skipped.add('${srv.name} (ошибка сохранения)');
            }
          }
          final b = StringBuffer('**Импорт MCP-серверов из CLI**:\n');
          if (added.isNotEmpty) {
            b.writeln('\nДобавлено (${added.length}):');
            for (final a in added) {
              b.writeln('- $a');
            }
          }
          if (skipped.isNotEmpty) {
            b.writeln('\nПропущено (${skipped.length}): ${skipped.join(', ')}');
          }
          _appendInfoTurn(trimmed, b.toString().trimRight());
          return true;
        }
        if (arg.toLowerCase().startsWith('serve')) {
          final sub = arg.substring('serve'.length).trim().toLowerCase();
          final action = sub.isEmpty ? 'start' : sub;
          final out = await RoxumNextGen.mcpServe(workspaceMcp, action: action);
          _appendInfoTurn(trimmed, out);
          return true;
        }
        final servers =
            ref.read(mcpServersProvider).value ??
            await ref.read(appDatabaseProvider).mcpServersDao.getEnabled();
        final connections = ref.read(mcpConnectionsProvider);
        if (servers.isEmpty) {
          _appendInfoTurn(
            trimmed,
            'MCP-серверы не настроены. Откройте «MCP» в верхней панели, чтобы подключить сервер.\n\n'
            'Совет: используйте `/mcp serve start` (или `stop` / `status`), чтобы раздать инструменты QuantumIDE другим агентам на устройстве.',
          );
          return true;
        }
        final b = StringBuffer('**MCP-серверы (${servers.length})**:\n');
        for (final s in servers) {
          final conn = connections[s.id];
          final status = conn?.status.name ?? (s.enabled ? 'idle' : 'disabled');
          final toolCount = conn?.tools.length ?? 0;
          final err = conn?.errorMessage;
          b.writeln(
            '- **${s.name}** (`${s.transport}`) — `$status`, инструментов: $toolCount'
            '${err != null && err.isNotEmpty ? ' · ошибка: $err' : ''}',
          );
        }
        b.writeln(
          '\nСовет: `/mcp serve start|stop|status` — локальный MCP-сервер IDE.',
        );
        _appendInfoTurn(trimmed, b.toString().trimRight());
        return true;

      case '/checkpoints':
        final cpWs = ref.read(workspaceProvider).currentPath ?? '';
        final out = await RoxumNextGen.stepCheckpoints(cpWs, action: 'list');
        _appendInfoTurn(trimmed, out);
        return true;

      case '/eval':
        await _runEvalSlashCommand(trimmed, arg);
        return true;

      case '/compact':
        final compacted = compactSession();
        if (compacted == 0) {
          _appendInfoTurn(
            trimmed,
            'Контекст уже компактный — в текущей сессии меньше двух ходов.',
          );
        }
        return true;

      case '/undo':
        final undoWs = ref.read(workspaceProvider).currentPath ?? '';
        final undoArg = arg.trim();
        if (undoArg.toLowerCase().startsWith('diff')) {
          final stepStr = undoArg.substring(4).trim();
          final stepNum = int.tryParse(stepStr);
          final out = await RoxumNextGen.stepCheckpoints(
            undoWs,
            action: 'diff',
            step: stepNum,
          );
          _appendInfoTurn(trimmed, out);
          return true;
        }
        final targetStep = int.tryParse(undoArg);
        if (targetStep != null && targetStep >= 0) {
          final msg = await _rollbackLatestStep(undoWs, targetStep);
          _appendInfoTurn(trimmed, msg);
          return true;
        }
        final turns = state.currentSession.turns;
        RoxumConversationTurn? lastEditable;
        for (var i = turns.length - 1; i >= 0; i--) {
          final t = turns[i];
          if (canUndoTurn(t)) {
            lastEditable = t;
            break;
          }
        }
        if (lastEditable != null) {
          final count = await undoTurnEdits(lastEditable);
          _appendInfoTurn(
            trimmed,
            count > 0
                ? 'Откачены изменения последнего хода (восстановлено файлов: $count).'
                : 'Нет доступных для отката правок в последнем ходе.',
          );
        } else if (state.pendingEdits.isNotEmpty) {
          final count = state.pendingEdits.length;
          await undoAllEdits();
          _appendInfoTurn(
            trimmed,
            'Откачены все ожидающие правки (файлов: $count).',
          );
        } else {
          _appendInfoTurn(trimmed, 'Нет правок для отката.');
        }
        return true;

      case '/plan':
        if (arg.isEmpty) {
          final turns = state.currentSession.turns;
          RoxumConversationTurn? latestWithPlan;
          for (var i = turns.length - 1; i >= 0; i--) {
            if (turns[i].planItems.isNotEmpty) {
              latestWithPlan = turns[i];
              break;
            }
          }
          if (latestWithPlan != null) {
            final b = StringBuffer('**Текущий план**:\n');
            for (var i = 0; i < latestWithPlan.planItems.length; i++) {
              final item = latestWithPlan.planItems[i];
              final mark = switch (item.status) {
                'completed' => '[x]',
                'in_progress' => '[/]',
                'blocked' => '[!]',
                _ => '[ ]',
              };
              b.writeln(
                '${i + 1}. `$mark` ${item.step}'
                '${item.note != null && item.note!.isNotEmpty ? ' — ${item.note}' : ''}',
              );
            }
            _appendInfoTurn(trimmed, b.toString().trimRight());
          } else {
            setChatMode(RoxumChatMode.plan);
            _appendInfoTurn(
              trimmed,
              'Включён режим **План (Архитектор)** — агент изучит проект только для чтения, составит пошаговый план через `updatePlan` и предложит кнопку «Утвердить и выполнить план».',
            );
          }
          return true;
        }
        setChatMode(RoxumChatMode.plan);
        unawaited(sendPrompt(arg));
        return true;

      default:
        return false;
    }
  }

  Future<bool> _handleCliSlashCommand(
    AgentKind kind,
    String cmd,
    String arg,
    String raw,
  ) async {
    final cfg = cliConfigFor(kind);
    switch (cmd) {
      case '/help':
        _appendInfoTurn(
          raw,
          '**Команды чата для ${kind.title} (`${kind.command}`)**:\n'
          '- `/models` — загрузить реальный список моделей из CLI и провайдера\n'
          '- `/model <id>` — выбрать модель (`/model default` — по умолчанию)\n'
          '- `/providers` — подключённые провайдеры IDE и статус входа CLI\n'
          '- `/providers bind <имя|none>` — привязать или отвязать провайдера\n'
          '- `/mcp` — MCP-серверы IDE и `${kind.command}`'
          '${kind == AgentKind.antigravity ? ' (`/mcp toggle <имя>`)' : ''}\n'
          '- `/skills` — скиллы IDE и скиллы/агенты `${kind.command}`\n'
          '- `/plugins` — плагины и расширения `${kind.command}`\n'
          '- `/auth` (`/login`, `/account`) — статус входа и команда авторизации\n'
          '- `/usage` (`/quota`) — квота `agy` или лимиты OpenRouter\n'
          '- `/mode <bypass|auto|accept-edits|plan|sandbox>` — режим разрешений\n'
          '- `/status` — версия, модель, провайдер, сессия\n'
          '- `/new` (`/reset`) — начать новую сессию CLI',
        );
        return true;

      case '/models':
        if (CliAgentCommandBuilder.supportsModelDiscovery(kind)) {
          await refreshCliModels(kind);
        }
        final models = cliModelsFor(kind);
        final err = state.cliModelsErrors[kind.stableId];
        final provider = cliProviderFor(kind);
        final b = StringBuffer('**Модели ${kind.title}**');
        if (provider != null) b.write(' (провайдер: **${provider.name}**)');
        b.writeln(':');
        if (models.isEmpty) {
          b.writeln(
            CliAgentCommandBuilder.supportsModelDiscovery(kind)
                ? (err != null && err.isNotEmpty
                      ? 'Не удалось загрузить из `${kind.command}`: `$err`'
                      : 'Список моделей пуст. Проверьте авторизацию или подключите провайдера (`/providers`).')
                : '`${kind.command}` не предоставляет команду списка моделей. Оставьте модель по умолчанию, подключите провайдера (`/providers`) или задайте вручную (`/model <id>`).',
          );
        } else {
          for (final m in models.take(60)) {
            final active = cfg.model == m.id ? ' ✓' : '';
            b.writeln('- `${m.id}` — ${m.label}$active');
          }
          if (models.length > 60) {
            b.writeln(
              '…и ещё ${models.length - 60} (откройте селектор модели вверху).',
            );
          }
        }
        b.writeln('\nВыбрать модель: `/model <id>` или `/model default`.');
        _appendInfoTurn(raw, b.toString().trimRight());
        return true;

      case '/model':
        final target = arg.trim();
        if (target.isEmpty) {
          _appendInfoTurn(
            raw,
            'Текущая модель `${kind.command}`: ${cfg.model.isEmpty ? '**по умолчанию**' : '`${cfg.model}`'}.\n'
            'Используйте `/model <id>`, `/model default` или `/models`.',
          );
          return true;
        }
        final next = (target.toLowerCase() == 'default' || target == '-')
            ? ''
            : target;
        await updateCliAgentConfig(kind, cfg.copyWith(model: next));
        _appendInfoTurn(
          raw,
          next.isEmpty
              ? 'Модель `${kind.command}` сброшена на **по умолчанию**.'
              : 'Модель `${kind.command}` изменена на **`$next`**.',
        );
        return true;

      case '/mode':
        final mArg = arg.trim().toLowerCase();
        if (mArg.isEmpty) {
          _appendInfoTurn(
            raw,
            'Текущий режим `${kind.command}`: **${cfg.permissionMode.title}**.\n'
            'Доступно: `bypass`, `auto`, `accept-edits`, `plan`, `sandbox`.',
          );
          return true;
        }
        final nextMode = CliPermissionMode.fromId(mArg, cfg.permissionMode);
        await updateCliAgentConfig(
          kind,
          cfg.copyWith(permissionMode: nextMode),
        );
        _appendInfoTurn(
          raw,
          'Режим `${kind.command}`: **${nextMode.title}** (`${nextMode.id}`).',
        );
        return true;

      case '/new':
      case '/reset':
        resetCliSession(kind);
        _appendInfoTurn(
          raw,
          'Сессия `${kind.command}` сброшена. Следующее сообщение начнёт новую.',
        );
        return true;

      case '/providers':
        final allConns = AiConnection.allFromSettings(
          ref.read(settingsProvider),
        );
        final sub = arg.trim();
        if (sub.toLowerCase().startsWith('bind ')) {
          final target = sub.substring(5).trim();
          if (target.toLowerCase() == 'none' || target == '-') {
            await updateCliAgentConfig(
              kind,
              cfg.copyWith(providerConnectionId: ''),
            );
            if (CliAgentCommandBuilder.supportsModelDiscovery(kind)) {
              unawaited(refreshCliModels(kind));
            }
            _appendInfoTurn(
              raw,
              'Провайдер отвязан от `${kind.command}` (используется свой вход CLI).',
            );
            return true;
          }
          AiConnection? matched;
          for (final c in allConns) {
            if (c.id == target ||
                c.name.toLowerCase() == target.toLowerCase()) {
              matched = c;
              break;
            }
          }
          if (matched == null) {
            _appendInfoTurn(
              raw,
              'Провайдер `$target` не найден. Проверьте список через `/providers`.',
            );
            return true;
          }
          final firstRaw = matched.models.isNotEmpty
              ? matched.models.first.trim()
              : '';
          final nextModel = cfg.model.isEmpty && firstRaw.isNotEmpty
              ? (kind == AgentKind.opencode
                    ? CliAgentCommandBuilder.qualifyOpencodeModel(
                        firstRaw,
                        matched,
                      )
                    : firstRaw)
              : cfg.model;
          await updateCliAgentConfig(
            kind,
            cfg.copyWith(providerConnectionId: matched.id, model: nextModel),
          );
          if (CliAgentCommandBuilder.supportsModelDiscovery(kind)) {
            unawaited(refreshCliModels(kind));
          }
          _appendInfoTurn(
            raw,
            'К `${kind.command}` привязан провайдер **${matched.name}** (${matched.kindLabel}).',
          );
          return true;
        }
        final bound = cliProviderFor(kind);
        final tools = await loadCliTools(kind);
        final b = StringBuffer('**Провайдеры для ${kind.title}**:\n');
        b.writeln(
          '- Активный: ${bound != null ? '**${bound.name}** (${bound.kindLabel})' : 'собственный вход CLI'}',
        );
        if (tools.authSummary.isNotEmpty) {
          b.writeln(
            '- Статус входа CLI: `${tools.authSummary.replaceAll('\n', ' · ')}`',
          );
        }
        if (allConns.isEmpty) {
          b.writeln('\nВ QuantumIDE пока нет подключённых API-провайдеров.');
        } else {
          b.writeln('\n**Подключённые в QuantumIDE (${allConns.length})**:');
          for (final c in allConns) {
            final mark = bound?.id == c.id ? ' ✓' : '';
            b.writeln(
              '- **${c.name}** (`${c.kindLabel}`, ${c.models.length} мод.)$mark',
            );
          }
          b.writeln(
            '\nПривязать: `/providers bind <имя>` · отвязать: `/providers bind none`',
          );
        }
        _appendInfoTurn(raw, b.toString().trimRight());
        return true;

      case '/auth':
      case '/login':
      case '/account':
        final auth = CliAgentCommandBuilder.authCommandsFor(kind);
        if (kind == AgentKind.antigravity) {
          final acc = await refreshAgyAccount();
          final b = StringBuffer('**Аккаунт Antigravity CLI**:\n');
          b.writeln(
            acc?.signedIn == true
                ? '- Активный: **${acc!.email}** (${acc.method})'
                : '- Не выполнен вход (${acc?.rawStatus ?? 'выполните agy login'})',
          );
          b.writeln(
            '\nОткройте «Опции → Аккаунт Antigravity» для входа по ссылке/коду, или запустите `${auth.loginCmd}` в терминале.',
          );
          _appendInfoTurn(raw, b.toString().trimRight());
          return true;
        }
        final tools = await loadCliTools(kind);
        final b = StringBuffer('**Авторизация ${kind.title}**:\n');
        if (tools.authSummary.isNotEmpty) {
          b.writeln('- Статус: `${tools.authSummary.replaceAll('\n', ' · ')}`');
        }
        if (auth.note.isNotEmpty) b.writeln('- ${auth.note}');
        if (auth.loginCmd != null)
          b.writeln(
            '\nКоманда входа: `${auth.loginCmd}` (или кнопка «Войти» в «Опции»).',
          );
        _appendInfoTurn(raw, b.toString().trimRight());
        return true;

      case '/usage':
      case '/quota':
        if (kind == AgentKind.antigravity) {
          final q = await refreshAgyQuota(force: true);
          if (q == null || q.isEmpty) {
            _appendInfoTurn(
              raw,
              q?.error ?? 'Не удалось получить квоту (`agy usage`).',
            );
            return true;
          }
          final b = StringBuffer('**Квота Antigravity CLI**:\n');
          for (final g in q.groups) {
            b.writeln('\n**${g.name}**:');
            for (final bk in g.buckets) {
              final cd = bk.formatResetCountdown();
              b.writeln(
                '- ${bk.title}: **${bk.remainingPercent}%**${cd.isNotEmpty ? ' (сброс $cd)' : ''}',
              );
            }
          }
          _appendInfoTurn(raw, b.toString().trimRight());
          return true;
        }
        final bound = cliProviderFor(kind);
        if (bound != null &&
            CliAgentCommandBuilder.isOpenRouterConnection(bound)) {
          await refreshOpenRouterLimits();
          final lim = state.openRouterLimits;
          if (lim != null) {
            _appendInfoTurn(
              raw,
              '**OpenRouter (${bound.name})**:\n'
              '${lim.limitRemainingUsd != null ? '- Остаток: **\$${lim.limitRemainingUsd!.toStringAsFixed(2)}**\n' : ''}'
              '${lim.freeDailyRemaining != null && lim.freeDailyLimit != null ? '- Free: **${lim.freeDailyRemaining}/${lim.freeDailyLimit}** сегодня' : ''}',
            );
            return true;
          }
        }
        _appendInfoTurn(
          raw,
          'Для `${kind.command}` live-квота не предоставляется CLI (работает для `agy` и подключённого OpenRouter).',
        );
        return true;

      case '/plugins':
        final tools = await loadCliTools(kind);
        final b = StringBuffer('**Плагины и расширения ${kind.title}**:\n');
        if (tools.plugins.isEmpty) {
          b.writeln('Плагины/расширения не найдены.');
        } else {
          for (final p in tools.plugins) {
            b.writeln('- $p');
          }
        }
        _appendInfoTurn(raw, b.toString().trimRight());
        return true;

      case '/mcp':
        if (arg.toLowerCase().startsWith('serve') ||
            arg.toLowerCase().startsWith('import')) {
          return false; // Let IDE handle `/mcp serve` and `/mcp import`
        }
        if (kind == AgentKind.antigravity &&
            (arg.toLowerCase().startsWith('enable ') ||
                arg.toLowerCase().startsWith('disable '))) {
          final isEnable = arg.toLowerCase().startsWith('enable ');
          final name = arg.substring(isEnable ? 7 : 8).trim();
          final out = await toggleAgyMcpServer(name, isEnable);
          _appendInfoTurn(
            raw,
            out.isEmpty ? 'Готово: $name (${isEnable ? 'вкл' : 'выкл'}).' : out,
          );
          return true;
        }
        final tools = await loadCliTools(kind);
        final ideServers = ref.read(mcpServersProvider).value ?? const [];
        final b = StringBuffer('**MCP-серверы ${kind.title}**:\n');
        if (tools.mcpServers.isEmpty) {
          b.writeln('В `${kind.command}` MCP-серверы не настроены.');
        } else {
          for (final srv in tools.mcpServers) {
            b.writeln(
              '- **${srv.name}** (${srv.enabled ? 'вкл' : 'выкл'}) — `${srv.detail}`',
            );
          }
        }
        if (ideServers.isNotEmpty) {
          b.writeln('\n**MCP QuantumIDE (${ideServers.length})**:');
          for (final s in ideServers) {
            b.writeln('- **${s.name}** (`${s.transport}`)');
          }
        }
        _appendInfoTurn(raw, b.toString().trimRight());
        return true;

      case '/skills':
        if (arg.toLowerCase().startsWith('update') ||
            arg.toLowerCase().startsWith('check') ||
            arg.toLowerCase().startsWith('install ')) {
          return false; // Let IDE manage GitHub skills
        }
        final tools = await loadCliTools(kind);
        final ws = ref.read(workspaceProvider).currentPath ?? '';
        final ideSkills = RoxumSkillLoader.loadAllSkills(ws);
        final b = StringBuffer('**Скиллы и агенты ${kind.title}**:\n');
        if (tools.skills.isNotEmpty) {
          b.writeln('\n*Скиллы CLI*:');
          for (final s in tools.skills.take(40)) {
            b.writeln('- $s');
          }
        }
        if (tools.agents.isNotEmpty) {
          b.writeln('\n*Агенты CLI*:');
          for (final a in tools.agents.take(40)) {
            b.writeln('- $a');
          }
        }
        if (tools.skills.isEmpty && tools.agents.isEmpty) {
          b.writeln('В `${kind.command}` скиллы/агенты не обнаружены.');
        }
        if (ideSkills.isNotEmpty) {
          b.writeln('\n**Скиллы QuantumIDE (${ideSkills.length})**:');
          for (final s in ideSkills.take(20)) {
            b.writeln(
              '- `${s.id}` — ${s.description.isEmpty ? s.name : s.description}',
            );
          }
        }
        _appendInfoTurn(raw, b.toString().trimRight());
        return true;

      case '/status':
        final ver = await detectCliVersion(kind);
        final tools = await loadCliTools(kind);
        final bound = cliProviderFor(kind);
        final sid = state.currentSession.cliSessionIds[kind.stableId] ?? '';
        _appendInfoTurn(
          raw,
          '**Статус ${kind.title} (`${kind.command}`)**:\n'
          '- Версия: `${ver.isEmpty ? 'не определена' : ver}`\n'
          '- Модель: `${cfg.model.isEmpty ? 'по умолчанию' : cfg.model}`\n'
          '- Режим: **${cfg.permissionMode.title}**\n'
          '- Провайдер: ${bound != null ? '**${bound.name}** (${bound.kindLabel})' : 'собственный вход CLI'}\n'
          '${tools.authSummary.isNotEmpty ? '- Вход: `${tools.authSummary.replaceAll('\n', ' · ')}`\n' : ''}'
          '- Сессия: `${sid.isEmpty ? 'новая' : sid}`\n'
          '- MCP: ${tools.mcpServers.length} · Скиллы: ${tools.skills.length} · Агенты: ${tools.agents.length} · Плагины: ${tools.plugins.length}',
        );
        return true;

      default:
        return false;
    }
  }

  Future<String> _rollbackLatestStep(String workspace, int targetStep) async {
    if (workspace.trim().isEmpty) {
      return 'Откройте проект, чтобы откатить чекпоинт шага.';
    }
    final latestTurn = qa.StepCheckpointManager.latestTurnId(workspace);
    if (latestTurn == null || latestTurn.isEmpty) {
      return 'Пошаговые чекпоинты пока не найдены.';
    }
    final mgr = qa.StepCheckpointManager(workspace, latestTurn);
    final res = mgr.rollbackToStep(targetStep);
    for (final path in res.paths) {
      await ref.read(editorProvider.notifier).reloadFileFromDisk(path);
    }
    for (final open in ref.read(editorProvider).openFiles) {
      await ref.read(editorProvider.notifier).reloadFileFromDisk(open.path);
    }
    return 'Откат хода `$latestTurn` к шагу $targetStep: '
        'восстановлено файлов: ${res.restoredFiles}, удалено созданных: ${res.deletedFiles}.';
  }

  String _evalScoresPath() {
    final ws = ref.read(workspaceProvider).currentPath ?? '';
    if (ws.isNotEmpty) return p.join(ws, '.quantum', 'eval_scores.json');
    final home = Platform.environment['HOME'] ?? '/tmp';
    return p.join(home, '.quantum', 'eval_scores.json');
  }

  Future<void> _runEvalSlashCommand(String rawCommand, String arg) async {
    final sub = arg.trim().toLowerCase();
    final scoresFile = File(_evalScoresPath());

    if (sub == 'scores' || sub == 'list') {
      if (!await scoresFile.exists()) {
        _appendInfoTurn(
          rawCommand,
          'Сохранённых результатов eval пока нет. Запустите `/eval` (быстрые 3 задачи) или `/eval full` (все ${qa.builtInEvalTasks.length} задач).',
        );
        return;
      }
      try {
        final decoded = jsonDecode(await scoresFile.readAsString());
        if (decoded is! Map || decoded.isEmpty) {
          _appendInfoTurn(rawCommand, 'Файл результатов eval пуст.');
          return;
        }
        final rows = decoded.entries.where((e) => e.value is Map).map((e) {
          final v = Map<String, dynamic>.from(e.value as Map);
          return (
            model: e.key.toString(),
            passRate: (v['passRate'] as num?)?.toDouble() ?? 0.0,
            passed: (v['passed'] as num?)?.toInt() ?? 0,
            total: (v['total'] as num?)?.toInt() ?? 0,
            tokens: (v['tokens'] as num?)?.toInt() ?? 0,
          );
        }).toList()..sort((a, b) => b.passRate.compareTo(a.passRate));
        final b = StringBuffer('**Рейтинг моделей (Agent Eval)**\n\n')
          ..writeln('| Модель | Pass rate | Токены |')
          ..writeln('|---|---|---|');
        for (final r in rows) {
          b.writeln(
            '| `${r.model}` | ${r.passRate.toStringAsFixed(0)}% (${r.passed}/${r.total}) | ${r.tokens} |',
          );
        }
        _appendInfoTurn(rawCommand, b.toString().trimRight());
      } catch (e) {
        _appendInfoTurn(
          rawCommand,
          'Не удалось прочитать eval_scores.json: $e',
        );
      }
      return;
    }

    final models = availableModels(ref.read(settingsProvider));
    if (models.isEmpty) {
      _appendInfoTurn(
        rawCommand,
        'Нет настроенной модели для `/eval`. Нажмите «Подключить API» и добавьте модель.',
      );
      return;
    }
    final model = models.firstWhere(
      (m) => m.id == state.selectedModelId,
      orElse: () => models.first,
    );
    final isFull = sub == 'full' || sub == 'all';
    final tasks = isFull
        ? qa.builtInEvalTasks
        : qa.builtInEvalTasks.take(3).toList();

    final turnId = const Uuid().v4();
    final turn = RoxumConversationTurn(
      id: turnId,
      userRequest: rawCommand,
      aiResponse:
          'Запускаю **Agent Eval** (${tasks.length} задач, модель `${model.name}`)…',
      timestamp: DateTime.now(),
    );
    _updateCurrentSession(turns: [...state.currentSession.turns, turn]);
    _cancelled = false;
    final runToken = ++_activeRunToken;
    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;
    state = state.copyWith(isGenerating: true);

    try {
      final harness = qa.AgentEvalHarness(
        loopFor: (ws, tools) => qa.AgentLoop(
          provider: AppProviderAdapter(
            buildProviderForModel(model),
            GenerationParams(
              temperature: 0.1,
              maxTokens: 4096,
              reasoningEffort: effortForModel(model),
            ),
            cancelToken,
          ),
          model: model.model,
          tools: tools,
          permissions: qa.PermissionPolicy(mode: qa.PermissionMode.autonomous),
          budget: const qa.Budget(maxSteps: 12),
          reasoningEffort: effortForModel(model),
        ),
      );

      final done = <qa.EvalResult>[];
      final report = await harness.run(
        tasks,
        label: model.name,
        onResult: (r) {
          done.add(r);
          if (_cancelled) return;
          final live = StringBuffer(
            'Выполняю **Agent Eval** (`${model.name}`): ${done.length}/${tasks.length}\n',
          );
          for (final item in done) {
            live.writeln(
              '- ${item.passed ? '✅' : '❌'} ${item.task.title} '
              '(${item.steps} шагов, ${item.tokens} ток.)',
            );
          }
          _updateTurn(
            turnId,
            (t) => t.copyWith(aiResponse: live.toString().trimRight()),
          );
        },
      );

      // Persist latest benchmark score per model.
      try {
        await scoresFile.parent.create(recursive: true);
        final existing = await scoresFile.exists()
            ? Map<String, dynamic>.from(
                jsonDecode(await scoresFile.readAsString()) as Map,
              )
            : <String, dynamic>{};
        existing[model.name] = {
          'modelId': model.id,
          'passRate': report.passRate,
          'passed': report.passedCount,
          'total': report.results.length,
          'steps': report.totalSteps,
          'tokens': report.totalTokens,
          'mode': isFull ? 'full' : 'quick',
          'updatedAt': DateTime.now().toIso8601String(),
        };
        await scoresFile.writeAsString(
          const JsonEncoder.withIndent('  ').convert(existing),
        );
      } catch (_) {}

      final md =
          '${report.toMarkdown()}\n\nСохранено в `.quantum/eval_scores.json` · сравнить модели: `/eval scores`';
      _updateTurn(turnId, (t) => t.copyWith(aiResponse: md));
    } catch (e) {
      _updateTurn(
        turnId,
        (t) => t.copyWith(aiResponse: 'Ошибка `/eval`: $e', isError: true),
      );
    } finally {
      if (_activeRunToken == runToken) {
        _activeCancelToken = null;
        state = state.copyWith(isGenerating: false);
      }
      _persistSessions();
    }
  }

  List<RoxumModelOption> availableModels(SettingsState settings) {
    final base = RoxumModelOption.fromSettings(settings);
    final discoveredById = <String, RoxumModelOption>{
      for (final m in state.discoveredCustomModels) m.id: m,
    };
    final out = <RoxumModelOption>[];
    final seen = <String>{};
    for (final m in base) {
      final live = discoveredById[m.id];
      final merged = live != null
          ? live.enrichedWith(m.metadata)
          : m.enrichedWith(
              ModelMetadataCatalog.instance.lookup(
                m.model,
                provider: m.provider,
              ),
            );
      out.add(merged);
      seen.add(merged.id);
    }
    for (final m in state.discoveredCustomModels) {
      if (seen.add(m.id)) {
        out.add(m);
      }
    }
    try {
      final cluster = ref.read(localClusterProvider);
      final clusterUrl = cluster.activeClusterBaseUrl;
      if (clusterUrl != null && clusterUrl.isNotEmpty) {
        const clusterOptId = 'local-cluster:active';
        if (seen.add(clusterOptId)) {
          final modelLabel = cluster.masterModelName?.isNotEmpty == true
              ? cluster.masterModelName!
              : 'llama-server';
          final peersCount = cluster.activeRpcPeers.length;
          out.add(
            RoxumModelOption(
              id: clusterOptId,
              name: peersCount > 0
                  ? '$modelLabel (Кластер ${1 + peersCount} устр.)'
                  : '$modelLabel (Local Server)',
              provider: 'AI Cluster (LAN)',
              url: clusterUrl,
              apiKey: '',
              model: modelLabel,
              method: RoxumToolCallingMethod.openAiCompatible,
              isFree: true,
              metadata: RoxumModelMetadata(
                contextLength: cluster.contextSize,
                supportsTools: true,
                supportsVision: cluster.masterHasVision,
                supportsCoding: true,
                isFree: true,
                displayName: peersCount > 0
                    ? '$modelLabel (Кластер ${1 + peersCount} устр.)'
                    : '$modelLabel (Local Server)',
              ),
            ),
          );
        }
      }
    } catch (_) {}
    try {
      final localModels = ref.read(localModelStoreProvider).models;
      final liveLoadedId =
          LocalLlamaNativeService.instance.loadedModelId ??
          EdgeAiService.instance.loadedModelId;
      for (final lm in localModels) {
        final isActuallyLoaded =
            (liveLoadedId != null && liveLoadedId == lm.id) || lm.isLoadedInRam;
        // Chat dropdown intentionally shows ONLY models currently loaded in RAM
        // via «Локальные модели», never auto-loading unloaded files behind the user's back.
        if (lm.type == LocalModelType.imageModel ||
            lm.isEmbeddingModel ||
            !isActuallyLoaded) {
          continue;
        }
        final optId = 'local-gguf:${lm.id}';
        if (!seen.add(optId)) continue;
        out.add(
          RoxumModelOption(
            id: optId,
            name: '● ${lm.name} (${lm.engineBadge})',
            provider: lm.isBuiltInAi
                ? 'Gemini Nano / OS'
                : (lm.isLiteRtLm ? 'Google LiteRT-LM' : 'Local GGUF'),
            url: lm.effectiveFilePath,
            apiKey: '',
            model: lm.name,
            method: RoxumToolCallingMethod.localGguf,
            isFree: true,
            metadata: RoxumModelMetadata(
              contextLength: lm.contextSize,
              maxOutputTokens: lm.maxOutputTokens,
              supportsTools: true,
              supportsVision: lm.isVision,
              supportsCoding:
                  lm.name.toLowerCase().contains('coder') ||
                  lm.name.toLowerCase().contains('deepseek') ||
                  lm.name.toLowerCase().contains('qwen') ||
                  lm.name.toLowerCase().contains('gemma-4'),
              isFree: true,
              displayName: '● ${lm.name} (${lm.engineBadge})',
            ),
          ),
        );
      }
    } catch (_) {}
    return out;
  }

  Future<void> refreshAllModels() async {
    final settings = ref.read(settingsProvider);
    state = state.copyWith(isRefreshingModels: true);
    try {
      final discovered = await RoxumAiClient.fetchAllProviderModels(settings);
      final latestSettings = ref.read(settingsProvider);
      final base = RoxumModelOption.fromSettings(latestSettings);
      final currentId = state.selectedModelId;
      final isLocalOrCluster =
          currentId != null &&
          (currentId.startsWith('local-gguf:') ||
              currentId.startsWith('local-cluster:'));
      final allLocal = availableModels(latestSettings);
      final currentValid =
          currentId != null &&
          (isLocalOrCluster ||
              discovered.any((m) => m.id == currentId) ||
              base.any((m) => m.id == currentId) ||
              allLocal.any((m) => m.id == currentId));
      state = state.copyWith(
        discoveredCustomModels: discovered,
        isRefreshingModels: false,
        selectedModelId: currentValid
            ? currentId
            : (discovered.isNotEmpty
                  ? discovered.first.id
                  : (base.isNotEmpty
                        ? base.first.id
                        : (allLocal.isNotEmpty ? allLocal.first.id : null))),
      );
    } catch (e) {
      TalkerService.warning('[RoxumChat] Failed to fetch provider models: $e');
      state = state.copyWith(isRefreshingModels: false);
    }
  }

  Future<void> refreshCustomModels() => refreshAllModels();

  Future<void> refreshOpenRouterLimits() async {
    final key = AiConnection.findOpenRouterApiKey(ref.read(settingsProvider));
    if (key.isEmpty) return;
    try {
      final limits = await RoxumAiClient.fetchOpenRouterKeyLimits(key);
      state = state.copyWith(openRouterLimits: limits);
    } catch (e) {
      TalkerService.warning(
        '[RoxumChat] Failed to fetch OpenRouter limits: $e',
      );
    }
  }

  /// Removes pseudo tool-execution lines that weak models copy as plain text
  /// (e.g. `[Executed tools in this turn: ...]`) instead of making real calls.
  String _stripFakeToolMarkers(String text) {
    final cleaned = InlineToolCalls.strip(text).replaceAll(
      RegExp(
        r'^\s*\[Executed tools in this turn:[^\]]*\]\s*$',
        multiLine: true,
      ),
      '',
    );
    return cleaned.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  String _buildTurnHistorySummary(
    RoxumConversationTurn turn,
    String workspace,
  ) {
    final cleanText = _stripFakeToolMarkers(turn.aiResponse);
    // Always carry the tool log (not only for cut-off/errored turns): a
    // follow-up must know what was already done/failed in previous turns,
    // otherwise the model re-runs the same exploration and failing commands.
    final toolLog = turn.toolCalls.isNotEmpty ? _toolLogSummary(turn) : '';
    if (turn.fileEdits.isEmpty) return '$cleanText$toolLog';
    final wsPrefix = workspace.isNotEmpty
        ? '${workspace.replaceAll('\\', '/')}/'
        : '';
    final files = turn.fileEdits
        .map((fe) {
          final norm = fe.filePath.replaceAll('\\', '/');
          final rel = wsPrefix.isNotEmpty && norm.startsWith(wsPrefix)
              ? norm.substring(wsPrefix.length)
              : norm;
          return '$rel (+${fe.addedLines}/-${fe.removedLines})';
        })
        .join(', ');
    if (cleanText.isEmpty) {
      return 'Updated files: $files.$toolLog';
    }
    return '$cleanText\n\n(Modified files: $files)$toolLog';
  }

  /// Compact "what was already done" list for an interrupted turn.
  static String _toolLogSummary(RoxumConversationTurn turn) {
    const maxEntries = 40;
    const maxOutputChars = 160;
    final calls = turn.toolCalls;
    if (calls.isEmpty) return '';
    final omitted = calls.length > maxEntries ? calls.length - maxEntries : 0;
    final visible = omitted > 0
        ? calls.sublist(calls.length - maxEntries)
        : calls;
    final b = StringBuffer(
      '\n\n[Tool calls already performed in that turn, oldest first'
      '${omitted > 0 ? '; $omitted earlier calls omitted' : ''}. '
      'Do NOT repeat them: continue after the last entry.]',
    );
    for (final call in visible) {
      final arg = _toolArgSummary(call.arguments);
      final output = call.output.replaceAll(RegExp(r'\s+'), ' ').trim();
      final shown = output.length > maxOutputChars
          ? '${output.substring(0, maxOutputChars)}…'
          : output;
      b.writeln(
        '\n- ${call.name}${arg.isEmpty ? '' : ' $arg'} → '
        '${call.success ? 'OK' : 'ERROR'}: $shown',
      );
    }
    return b.toString();
  }

  /// Short identifier of a call target (file, command or query).
  static String _toolArgSummary(Map<String, dynamic> args) {
    const keys = [
      'filePath',
      'path',
      'command',
      'pattern',
      'query',
      'filePaths',
    ];
    for (final key in keys) {
      final value = args[key]?.toString().trim();
      if (value != null && value.isNotEmpty) {
        return value.length > 80 ? '"${value.substring(0, 80)}…"' : '"$value"';
      }
    }
    return '';
  }

  /// Static project rules (`.quantumrules`, `AGENTS.md`, global rules) that
  /// belong in the frozen `messages[0]` system prompt so KV-cache stays warm.
  String _loadStaticProjectRules(String workspace) {
    final buf = StringBuffer();
    final home = Platform.environment['HOME'] ?? '';
    final globalQuantumDir = home.trim().isEmpty
        ? null
        : '$home${Platform.pathSeparator}.quantum';
    final rules = qa.PromptBuilder.loadRules(
      workspace: workspace,
      globalRulesDir: globalQuantumDir,
    );
    for (final rule in rules) {
      buf.writeln('\n[PROJECT RULES (${rule.label})]:\n${rule.content}');
    }
    return buf.toString();
  }

  /// Dynamic project memory (`.quantum_memory.json`, `.quantum/agent_memory.md`)
  /// injected into per-turn `<turn_context>` when changed so editing memory at
  /// the end of Turn 1 never busts `messages[0]` prompt cache on Turn 2.
  String _loadDynamicProjectMemory(String workspace) {
    if (workspace.isEmpty) return '';
    final buf = StringBuffer();
    try {
      final memFile = File('$workspace/.quantum_memory.json');
      if (memFile.existsSync()) {
        final memText = memFile.readAsStringSync().trim();
        if (memText.isNotEmpty && memText != '{}') {
          final clipped = memText.length > 3000
              ? '${memText.substring(0, 3000)}\n...'
              : memText;
          buf.writeln(
            '[PERSISTENT PROJECT MEMORY (.quantum_memory.json)]:\n$clipped',
          );
        }
      }
    } catch (_) {}
    try {
      final memFile = File('$workspace/.quantum/agent_memory.md');
      if (memFile.existsSync()) {
        final memText = memFile.readAsStringSync().trim();
        if (memText.isNotEmpty) {
          final clipped = memText.length > 4000
              ? '${memText.substring(0, 4000)}\n...'
              : memText;
          buf.writeln('[PROJECT MEMORY (.quantum/agent_memory.md)]:\n$clipped');
        }
      }
    } catch (_) {}
    return buf.toString().trim();
  }

  Future<void> _runExternalCli({
    required String turnId,
    required String prompt,
    required String workspace,
    required int runToken,
    List<RoxumAttachment> attachments = const [],
  }) async {
    final kind = AgentKind.fromStored(state.cliAgentId);
    final config = cliConfigFor(kind);
    final chatSessionId = state.currentSessionId;
    final savedCliSessionId = config.continueSession
        ? state.currentSession.cliSessionIds[kind.stableId]
        : null;
    final runtime = ref.read(runtimeServiceProvider);
    final guest = workspace.isEmpty ? '/root' : runtime.toProotPath(workspace);

    final fullPrompt = await CliAgentCommandBuilder.appendAttachmentsToPrompt(
      prompt: prompt,
      attachments: attachments,
      workspace: workspace,
      toGuestPath: (hostPath) => runtime.toProotPath(hostPath),
    );

    Future<({int code, CliStreamParser parser})> runOnce({
      required bool minimalFallback,
    }) async {
      final parser = CliStreamParser(
        kind,
        expectJson: !minimalFallback && config.useStreamJson,
      );
      final boundProvider = cliProviderFor(kind);
      final providerEnv = CliAgentCommandBuilder.buildProviderEnvExports(
        kind: kind,
        connection: boundProvider,
      );
      if (boundProvider != null &&
          CliAgentCommandBuilder.isOpenRouterConnection(boundProvider)) {
        unawaited(refreshOpenRouterLimits());
      }
      final command = CliAgentCommandBuilder.buildCommand(
        kind: kind,
        config: config,
        prompt: fullPrompt,
        guestWorkspace: guest,
        sessionId: savedCliSessionId,
        providerEnvExport: providerEnv,
        minimalFallback: minimalFallback,
      );
      var lastFlush = DateTime.fromMillisecondsSinceEpoch(0);
      void flush({bool error = false}) {
        _updateTurn(
          turnId,
          (t) => t.copyWith(
            aiResponse: parser.displayText,
            reasoningText: parser.reasoningText,
            toolCalls: parser.toolCalls,
            timeline: parser.timeline,
            usage: parser.usage.totalTokens > 0 ? parser.usage : t.usage,
            cliAgentId: kind.stableId,
            isError: error,
          ),
        );
      }

      final modeTag = config.permissionMode.shortLabel;
      final modelTag = config.model.isNotEmpty ? ' · ${config.model}' : '';
      state = state.copyWith(
        statusLine: '${kind.command}$modelTag ($modeTag)…',
      );
      final handle = runtime.runCommandStream(
        command,
        workingDirectory: guest,
        onLine: (line, {bool isError = false, bool replace = false}) {
          if (runToken != _activeRunToken) return;
          final changed = parser.ingestLine(
            line,
            isError: isError,
            replace: replace,
          );
          if (!changed) return;
          if (parser.sessionId != null && parser.sessionId!.isNotEmpty) {
            _saveCliSessionId(chatSessionId, kind, parser.sessionId!);
          }
          if (parser.statusHint != null && parser.statusHint!.isNotEmpty) {
            state = state.copyWith(statusLine: parser.statusHint);
          }
          if (DateTime.now().difference(lastFlush).inMilliseconds >= 120) {
            lastFlush = DateTime.now();
            flush();
          }
        },
      );
      _activeCli = handle;
      final code = await handle.exitCode;
      if (identical(_activeCli, handle)) _activeCli = null;
      parser.finalize(code == 0);
      if (parser.sessionId != null && parser.sessionId!.isNotEmpty) {
        _saveCliSessionId(chatSessionId, kind, parser.sessionId!);
      }
      return (code: code, parser: parser);
    }

    var outcome = await runOnce(minimalFallback: false);
    if (runToken != _activeRunToken) return;

    // Clear stale session ID and retry once if CLI rejects it.
    if (kind != AgentKind.native &&
        savedCliSessionId != null &&
        savedCliSessionId.isNotEmpty &&
        outcome.code != 0 &&
        outcome.code != 130 &&
        CliAgentCommandBuilder.isStaleSessionOutput(
          outcome.parser.rawPlainText,
        )) {
      resetCliSession(kind);
      state = state.copyWith(
        statusLine: '${kind.command}: сессия устарела, начинаю заново…',
      );
      outcome = await runOnce(minimalFallback: true);
      if (runToken != _activeRunToken) return;
    }

    // Older CLI builds may reject newer flags (--effort, --output-format, --json,
    // --mode); automatically retry with compatible minimal flags.
    if (kind != AgentKind.native &&
        outcome.code != 0 &&
        outcome.code != 130 &&
        !outcome.parser.sawJson &&
        CliAgentCommandBuilder.isUnsupportedFlagOutput(
          outcome.parser.rawPlainText,
        )) {
      state = state.copyWith(
        statusLine: '${kind.command}: повтор в совместимом режиме…',
      );
      outcome = await runOnce(minimalFallback: true);
      if (runToken != _activeRunToken) return;
    }

    final parser = outcome.parser;
    final code = outcome.code;
    final rawText = parser.displayText;
    final humanized = _humanizeCliOutput(rawText);
    final isErr = (code != 0 && code != 130) || parser.resultIsError;
    final rawPlain = parser.rawPlainText.trim();
    final finalText = humanized.isEmpty
        ? (code == 0
              ? (rawPlain.isNotEmpty
                    ? rawPlain
                    : '${kind.title} завершился без текстового ответа.')
              : '${kind.title} завершился с кодом $code.')
        : humanized;

    final finalTimeline = List<RoxumTimelineItem>.from(parser.timeline);
    if (finalTimeline.isEmpty && finalText.isNotEmpty) {
      finalTimeline.add(
        RoxumTimelineItem(
          id: 'cli_text_final',
          kind: RoxumTimelineKind.text,
          text: finalText,
        ),
      );
    } else if (finalTimeline.isNotEmpty &&
        finalTimeline.last.kind == RoxumTimelineKind.text) {
      finalTimeline[finalTimeline.length - 1] = RoxumTimelineItem(
        id: finalTimeline.last.id,
        kind: RoxumTimelineKind.text,
        text: finalText,
      );
    } else if (finalText.isNotEmpty) {
      finalTimeline.add(
        RoxumTimelineItem(
          id: 'cli_text_final',
          kind: RoxumTimelineKind.text,
          text: finalText,
        ),
      );
    }

    _updateTurn(
      turnId,
      (t) => t.copyWith(
        aiResponse: finalText,
        reasoningText: parser.reasoningText,
        toolCalls: parser.toolCalls,
        timeline: finalTimeline,
        usage: parser.usage.totalTokens > 0 ? parser.usage : t.usage,
        cliAgentId: kind.stableId,
        isError: isErr,
      ),
    );
    state = state.copyWith(isGenerating: false, statusLine: null);
    if (kind == AgentKind.antigravity) {
      unawaited(refreshAgyQuota(force: true));
    } else if (cliProviderFor(kind) != null &&
        CliAgentCommandBuilder.isOpenRouterConnection(cliProviderFor(kind)!)) {
      unawaited(refreshOpenRouterLimits());
    }
  }

  static String _humanizeCliOutput(String text) {
    final lower = text.toLowerCase();
    if (text.contains('dsh: command not found')) {
      return 'DeepSeek Harness не установлен: команды dsh нет. '
          'Галочка в списке была ошибочной. Откройте Инструменты и поставьте пакет заново.';
    }
    if (lower.contains('please set an auth method') ||
        lower.contains('manual authorization is required')) {
      return '$text\n\n💡 Нажмите «Войти (gemini)» в меню «Опции» (запустится с NO_BROWSER=true --skip-trust для входа по ссылке/коду) или подключите Gemini API-ключ.';
    }
    if (lower.contains('not running in a trusted directory')) {
      return '$text\n\n💡 Gemini CLI требует доверия к папке. Повторите запрос — теперь передаётся флаг `--skip-trust`.';
    }
    if (lower.contains('missing_credential') ||
        lower.contains('no api key for provider')) {
      return '$text\n\n💡 Для dsh выберите подключённый API-провайдер в меню «Опции» или задайте `DEEPSEEK_API_KEY` в `~/.dsh/settings.yaml`.';
    }
    if (lower.contains('authentication required') ||
        lower.contains('authentication failed') ||
        lower.contains('not logged in') ||
        lower.contains('unauthenticated') ||
        lower.contains('please sign in') ||
        lower.contains('login required')) {
      return '$text\n\n💡 CLI не авторизован. Откройте «Опции» и нажмите кнопку входа (`agy login`, `claude login`, `NO_BROWSER=true gemini --skip-trust`, `opencode auth login` или `codex login`), затем повторите сообщение.';
    }
    if (text.contains('cannot be used with root')) {
      return 'Claude Code отказался работать от root. Повторите сообщение: запуск теперь идёт с IS_SANDBOX=1.';
    }
    if (text.contains('headless mode cannot prompt for') ||
        text.contains('auto-denied')) {
      return '$text\n\n💡 Включите режим «Bypass» в настройках CLI-агента над полем ввода (авто-одобрение инструментов для headless-режима).';
    }
    if (lower.contains('deepseek_api_key') ||
        lower.contains('missing api key')) {
      return '$text\n\n💡 Для dsh укажите ключ и провайдер в `~/.dsh/settings.yaml` (кнопка «Открыть settings.yaml» в меню «Опции»).';
    }
    if (CliAgentCommandBuilder.isUnsupportedFlagOutput(text)) {
      return '$text\n\n💡 Установленная версия CLI не поддерживает часть флагов. Нажмите «Обновить» для пакета в разделе Пакеты (или выполните `agy update` в терминале).';
    }
    return text;
  }

  static Future<List<String>> _persistTurnAttachments(
    String turnId,
    String workspace,
    List<RoxumAttachment> attachments,
  ) async {
    if (attachments.isEmpty) return const [];
    final dirPath = workspace.isNotEmpty
        ? p.join(workspace, '.quantum', 'chat_attachments')
        : p.join(Directory.systemTemp.path, 'quantum_chat_attachments');
    final savedPaths = <String>[];
    for (var i = 0; i < attachments.length; i++) {
      final att = attachments[i];
      final safeName = att.name.replaceAll(RegExp(r'[^A-Za-z0-9._\-]'), '_');
      if (att.isImage && att.base64Data != null && att.base64Data!.isNotEmpty) {
        try {
          await Directory(dirPath).create(recursive: true);
          final out = File(p.join(dirPath, '${turnId}_${i}_$safeName'));
          await out.writeAsBytes(base64Decode(att.base64Data!), flush: true);
          savedPaths.add(out.path);
          continue;
        } catch (_) {}
      } else if (att.textContent != null && att.textContent!.isNotEmpty) {
        try {
          await Directory(dirPath).create(recursive: true);
          final out = File(p.join(dirPath, '${turnId}_${i}_$safeName'));
          await out.writeAsString(att.textContent!, flush: true);
          savedPaths.add(out.path);
          continue;
        } catch (_) {}
      }
      savedPaths.add('');
    }
    return savedPaths;
  }

  Future<void> retryTurn(int index, RoxumConversationTurn turn) async {
    final restored = <RoxumAttachment>[];
    for (var i = 0; i < turn.attachmentNames.length; i++) {
      final name = turn.attachmentNames[i];
      final path = i < turn.attachmentPaths.length
          ? turn.attachmentPaths[i]
          : '';
      if (path.isEmpty) continue;
      final file = File(path);
      if (!file.existsSync()) continue;
      try {
        final ext = p.extension(name).toLowerCase();
        final isImg = const [
          '.png',
          '.jpg',
          '.jpeg',
          '.webp',
          '.gif',
        ].contains(ext);
        if (isImg) {
          final bytes = await file.readAsBytes();
          final mime = switch (ext) {
            '.png' => 'image/png',
            '.webp' => 'image/webp',
            '.gif' => 'image/gif',
            _ => 'image/jpeg',
          };
          restored.add(
            RoxumAttachment(
              name: name,
              mimeType: mime,
              base64Data: base64Encode(bytes),
              sizeBytes: bytes.length,
            ),
          );
        } else {
          final content = await file.readAsString();
          restored.add(
            RoxumAttachment(
              name: name,
              mimeType: 'text/plain',
              textContent: content,
              sizeBytes: content.length,
            ),
          );
        }
      } catch (_) {}
    }
    await sendPrompt(
      turn.userRequest,
      truncateFromIndex: index,
      attachments: restored,
    );
  }

  void _stripWireImages(String sessionId) {
    final existing = _sessionWireHistory[sessionId];
    if (existing == null || existing.isEmpty) return;
    _sessionWireHistory[sessionId] = [
      for (final m in existing)
        if (m.imageDataUrls.isNotEmpty)
          ChatMessage(
            id: m.id,
            role: m.role,
            content: m.content.isEmpty
                ? '[Изображение убрано из контекста после ошибки]'
                : m.content,
            toolCalls: m.toolCalls,
            toolCallId: m.toolCallId,
            toolName: m.toolName,
            reasoningContent: m.reasoningContent,
            createdAt: m.createdAt,
          )
        else
          m,
    ];
  }

  void _beginAgentForeground() {
    if (_agentInForeground) return;
    _agentInForeground = true;
    unawaited(
      ref
          .read(runtimeServiceProvider)
          .startForegroundSession(
            title: 'Quantum IDE',
            content: 'Агент отвечает',
          ),
    );
  }

  void _endAgentForeground() {
    if (!_agentInForeground) return;
    _agentInForeground = false;
    unawaited(ref.read(runtimeServiceProvider).stopForegroundSession());
  }

  Future<void> sendPrompt(
    String prompt, {
    int? truncateFromIndex,
    List<RoxumAttachment> attachments = const [],
  }) async {
    final trimmed = prompt.trim();
    if ((trimmed.isEmpty && attachments.isEmpty) || state.isGenerating) return;

    if (trimmed.startsWith('/') &&
        attachments.isEmpty &&
        truncateFromIndex == null) {
      if (await handleSlashCommand(trimmed)) return;
    }

    final settings = ref.read(settingsProvider);
    final models = availableModels(settings);

    if (models.isEmpty && state.cliAgentId == AgentKind.native.stableId) {
      _appendErrorTurn(
        trimmed,
        'Нет настроенных провайдеров. Нажмите «Подключить API» в шапке чата, чтобы добавить ключ или локальный сервер (например http://IP:8080/v1).',
      );
      return;
    }

    final selectedModel = models.isEmpty
        ? null
        : models.firstWhere(
            (m) => m.id == state.selectedModelId,
            orElse: () => models.first,
          );
    final currentSettings = ref.read(settingsProvider);
    final routeDecision = selectedModel == null
        ? null
        : SmartModelRouter.pickForPrimaryTurn(
            primary: selectedModel,
            available: models,
            prompt: trimmed,
            isAskMode: state.chatMode == RoxumChatMode.ask,
            attachmentsCount: attachments.length,
            enabled: currentSettings.agentAutoModelRouting,
          );
    final model = routeDecision?.model ?? selectedModel;

    // Auto-/learn detector: if this follow-up looks like a reusable user
    // correction, surface a 1-tap "Запомнить правило?" chip above the composer.
    if (state.currentSession.turns.isNotEmpty) {
      final suggestion = detectCorrectionSuggestion(trimmed);
      if (suggestion != null) {
        state = state.copyWith(pendingLearnSuggestion: suggestion);
      }
    }

    final workspaceNow = ref.read(workspaceProvider).currentPath ?? '';
    if (state.chatMode == RoxumChatMode.agent && workspaceNow.isEmpty) {
      _appendErrorTurn(
        trimmed.isEmpty ? 'Вложение' : trimmed,
        'Агент правит файлы только внутри открытого проекта. Откройте проект и повторите запрос.',
      );
      return;
    }

    if (truncateFromIndex != null) {
      _clearSessionWireCache(state.currentSessionId);
    }

    final baseTurns = truncateFromIndex != null
        ? state.currentSession.turns.take(truncateFromIndex).toList()
        : List<RoxumConversationTurn>.from(state.currentSession.turns);

    final effectiveDisplay = trimmed.isNotEmpty
        ? trimmed
        : 'Вложения (${attachments.map((a) => a.name).join(', ')})';
    final turnId = const Uuid().v4();
    final savedAttachmentPaths = await _persistTurnAttachments(
      turnId,
      workspaceNow,
      attachments,
    );
    final newTurn = RoxumConversationTurn(
      id: turnId,
      userRequest: effectiveDisplay,
      attachmentNames: attachments.map((a) => a.name).toList(),
      attachmentPaths: savedAttachmentPaths,
      timestamp: DateTime.now(),
    );

    final updatedTitle = baseTurns.isEmpty
        ? (effectiveDisplay.length > 42
              ? '${effectiveDisplay.substring(0, 42)}...'
              : effectiveDisplay)
        : state.currentSession.title;

    _updateCurrentSession(title: updatedTitle, turns: [...baseTurns, newTurn]);

    _cancelled = false;
    _budgetWasExhausted = false;
    final runToken = ++_activeRunToken;
    state = state.copyWith(
      isGenerating: true,
      selectedModelId: model?.id ?? state.selectedModelId,
    );
    _beginAgentForeground();

    if (state.chatMode == RoxumChatMode.agent &&
        state.cliAgentId != AgentKind.native.stableId) {
      await _runExternalCli(
        turnId: turnId,
        prompt: trimmed.isEmpty ? effectiveDisplay : trimmed,
        workspace: workspaceNow,
        runToken: runToken,
        attachments: attachments,
      );
      _endAgentForeground();
      return;
    }

    if (model == null) {
      state = state.copyWith(isGenerating: false);
      _updateTurn(
        turnId,
        (t) => t.copyWith(
          aiResponse: 'Нет настроенных провайдеров.',
          isError: true,
        ),
      );
      _endAgentForeground();
      return;
    }

    final workspace = ref.read(workspaceProvider).currentPath ?? '';
    final runtime = ref.read(runtimeServiceProvider);
    final guestWorkspace = runtime.toProotPath(workspace);
    final activeFilePath = ref.read(editorProvider).activeFilePath;

    final startedAt = DateTime.now();
    DateTime? stepReasoningStartedAt;
    var lastCmdStatusAt = DateTime.fromMillisecondsSinceEpoch(0);
    var currentStep = 0;
    final stepReasonings = <int, String>{};
    final stepReasoningDurations = <int, int>{};
    final turnEditedPaths = <String>{};
    final stepCheckpoints = workspace.isNotEmpty
        ? qa.StepCheckpointManager(workspace, turnId)
        : null;
    final pendingCopy = Map<String, RoxumPendingEdit>.from(state.pendingEdits);
    final lastSeenContent = <String, String>{
      for (final e in pendingCopy.entries) e.key: e.value.updatedContent,
    };

    List<RoxumTimelineItem> upsertTimeline(
      List<RoxumTimelineItem> current,
      RoxumTimelineItem item,
    ) {
      final list = List<RoxumTimelineItem>.from(current);
      final idx = list.indexWhere((e) => e.id == item.id);
      if (idx >= 0) {
        list[idx] = item;
      } else {
        list.add(item);
      }
      return list;
    }

    void handlePendingEditsChanged(Map<String, RoxumPendingEdit> updated) {
      state = state.copyWith(pendingEdits: updated);
      final changedKeys = <String>[];
      for (final k in updated.keys) {
        final edit = updated[k]!;
        final nextContent = edit.updatedContent;
        final prevContent = lastSeenContent[k];
        if (prevContent != nextContent || !turnEditedPaths.contains(k)) {
          try {
            stepCheckpoints?.recordEdit(
              step: currentStep > 0 ? currentStep : 1,
              relPath: edit.filePath,
              existedBefore: prevContent != null || edit.existedBefore,
              beforeContent: prevContent ?? edit.originalContent,
              afterContent: nextContent,
            );
          } catch (_) {}
          lastSeenContent[k] = nextContent;
          if (turnEditedPaths.add(k)) {
            // Save pre-turn baseline to disk checkpoint so turn undo works
            // even after app restart.
            final baseline = prevContent != null
                ? RoxumPendingEdit(
                    filePath: edit.filePath,
                    originalContent: prevContent,
                    updatedContent: nextContent,
                    existedBefore: true,
                    addedLines: edit.addedLines,
                    removedLines: edit.removedLines,
                  )
                : edit;
            _saveTurnFileCheckpoint(workspace, turnId, baseline);
          }
          changedKeys.add(k);
        }
      }
      final editsForTurn = turnEditedPaths
          .map((path) => updated[path])
          .whereType<RoxumPendingEdit>()
          .toList();
      _updateTurn(turnId, (t) {
        var tl = t.timeline;
        for (final k in changedKeys) {
          final edit = updated[k];
          if (edit != null) {
            // One consolidated cumulative diff card per file per turn
            // (eliminates noisy duplicate 1-line edit cards for the same file).
            tl = upsertTimeline(
              tl,
              RoxumTimelineItem(
                id: 'edit_$k',
                kind: RoxumTimelineKind.fileEdit,
                fileEdit: edit,
              ),
            );
          }
        }
        return t.copyWith(fileEdits: editsForTurn, timeline: tl);
      });
    }

    void handleToolEvent(RoxumToolCallRecord record) {
      _updateTurn(turnId, (turn) {
        final list = List<RoxumToolCallRecord>.from(turn.toolCalls);
        final idx = list.indexWhere((c) => c.id == record.id);
        if (idx >= 0) {
          final existing = list[idx];
          if (!existing.isRunning &&
              existing.success &&
              !record.success &&
              record.output.contains('Duplicate identical tool call')) {
            return turn;
          }
          list[idx] = record;
        } else {
          list.add(record);
        }
        final tl = upsertTimeline(
          turn.timeline,
          RoxumTimelineItem(
            id: 'tool_${record.id}',
            kind: RoxumTimelineKind.toolCall,
            toolCall: record,
          ),
        );
        return turn.copyWith(toolCalls: list, timeline: tl);
      });
    }

    void handleAssistantText(String text) {
      final visible = InlineToolCalls.strip(text);
      _updateTurn(turnId, (turn) {
        final tl = visible.trim().isEmpty
            ? turn.timeline
                  .where((e) => e.id != 'step_${currentStep}_text')
                  .toList()
            : upsertTimeline(
                turn.timeline,
                RoxumTimelineItem(
                  id: 'step_${currentStep}_text',
                  kind: RoxumTimelineKind.text,
                  text: visible,
                ),
              );
        return turn.copyWith(aiResponse: visible, timeline: tl);
      });
    }

    void handleReasoningText(String reasoning) {
      final now = DateTime.now();
      final stepElapsed = stepReasoningStartedAt == null
          ? 0
          : now.difference(stepReasoningStartedAt).inMilliseconds;
      if (reasoning.trim().isNotEmpty) {
        stepReasonings[currentStep] = reasoning.trim();
        stepReasoningDurations[currentStep] = stepElapsed;
      }
      final totalReasoningMs = stepReasoningDurations.values.fold<int>(
        0,
        (a, b) => a + b,
      );
      final combinedReasoning = (stepReasonings.keys.toList()..sort())
          .map((k) => stepReasonings[k]!)
          .join('\n\n');
      _updateTurn(turnId, (turn) {
        final tl = reasoning.trim().isEmpty
            ? turn.timeline
            : upsertTimeline(
                turn.timeline,
                RoxumTimelineItem(
                  id: 'step_${currentStep}_reasoning',
                  kind: RoxumTimelineKind.reasoning,
                  text: reasoning,
                  durationMs: stepElapsed,
                ),
              );
        return turn.copyWith(
          reasoningText: combinedReasoning,
          thinkingDurationMs: totalReasoningMs > 0
              ? totalReasoningMs
              : now.difference(startedAt).inMilliseconds,
          timeline: tl,
        );
      });
    }

    void handleUsage(RoxumUsageStats usage) {
      state = state.copyWith(sessionUsage: state.sessionUsage + usage);
      _updateTurn(turnId, (turn) => turn.copyWith(usage: turn.usage + usage));
    }

    try {
      if (model.method != RoxumToolCallingMethod.localGguf &&
          model.isLocalModel) {
        // Learn the server's real n_ctx so the context meter & history budget
        // use the loaded window instead of the catalog maximum.
        await LocalServerProbe.probe(model.url);
      }
      final isPlanMode = state.chatMode == RoxumChatMode.plan;
      final isAgentMode = state.chatMode == RoxumChatMode.agent;
      final isToolMode = isAgentMode || isPlanMode;

      if (isToolMode) {
        state = state.copyWith(statusLine: 'Подготавливаю инструменты…');
      }
      final String finalAnswer;

      /// Appends a live progress line to the currently-running subagent
      /// tool-call record of this turn (kept in toolCalls + timeline).
      void appendSubagentProgress(String toolName, String line) {
        _updateTurn(turnId, (turn) {
          final records = List<RoxumToolCallRecord>.from(turn.toolCalls);
          final idx = records.indexWhere(
            (r) => r.name == toolName && r.isRunning,
          );
          if (idx < 0) return turn;
          final rec = records[idx];
          final merged = rec.output.isEmpty ? line : '${rec.output}\n$line';
          final updated = rec.copyWith(
            output: merged.length > 6000
                ? merged.substring(merged.length - 6000)
                : merged,
          );
          records[idx] = updated;
          final tl = [
            for (final e in turn.timeline)
              if (e.id == 'tool_${rec.id}')
                RoxumTimelineItem(
                  id: e.id,
                  kind: e.kind,
                  text: e.text,
                  durationMs: e.durationMs,
                  toolCall: updated,
                  fileEdit: e.fileEdit,
                )
              else
                e,
          ];
          return turn.copyWith(toolCalls: records, timeline: tl);
        });
      }

      final agentTools = isToolMode
          ? await _buildPocketStrikeTools(
              workspace: workspace,
              model: model,
              pendingCopy: pendingCopy,
              onPendingEditsChanged: handlePendingEditsChanged,
              readOnlyOnly: isPlanMode,
              onCommandLine: (line) {
                final trimmed = line.trim();
                if (trimmed.isEmpty) return;
                final now = DateTime.now();
                if (now.difference(lastCmdStatusAt).inMilliseconds < 300) {
                  return;
                }
                lastCmdStatusAt = now;
                final text = trimmed.length > 120
                    ? trimmed.substring(0, 120)
                    : trimmed;
                if (state.statusLine != text) {
                  state = state.copyWith(statusLine: text);
                }
              },
              isCancelled: () => _cancelled,
              onSubagentProgress: appendSubagentProgress,
            )
          : const <ps.AgentTool>[];

      final mcpToolsInTurn = agentTools
          .where((t) => t.mcpServerId != null)
          .toList();
      // Always defer non-pinned MCP tools AND niche built-in tools behind
      // `searchTools` (or direct invocation by exact name). Sending 65+ JSON
      // schemas on every step burned 8k-14k prompt tokens per turn even on
      // simple coding tasks. Core ~25 coding/LSP/git/test/UI tools stay active.
      final pinnedMcpServers = ref
          .read(mcpConnectionsProvider.notifier)
          .alwaysLoadServerIds;
      final deferredMcpTools = mcpToolsInTurn
          .where((t) => !pinnedMcpServers.contains(t.mcpServerId))
          .toList();
      const qaToolNames = <String>{
        'captureWebPreview',
        'webInteract',
        'webAuditAllScreens',
        'captureUiPreview',
        'captureDeviceScreen',
        'androidUiTree',
        'tapElement',
        'deviceTap',
        'deviceSwipe',
        'deviceText',
        'deviceKeyEvent',
        'installAndLaunchApk',
        'deviceAppControl',
        'deviceRunFlow',
        'pixelDiff',
        'inspectAppLogs',
        'crashAnalyze',
      };
      final wantsQaTools = RegExp(
        r'\b(adb|logcat|apk|ui\s*tree|uiautomator|screencap|pixeldiff|'
        r'screenshotdiff|tap\s*element|device\s*run\s*flow|maestro)\b|'
        r'скриншот|тапн|свайп|маэстро|редми|redmi',
        caseSensitive: false,
      ).hasMatch(effectiveDisplay);
      final deferredBuiltInTools = [
        for (final t in agentTools)
          if (t.mcpServerId == null &&
              isAgenticToolDeferredByDefault(t.name) &&
              !(wantsQaTools && qaToolNames.contains(t.name)))
            t,
      ];
      final deferredToolsForLoop = <ps.AgentTool>[
        ...deferredMcpTools,
        ...deferredBuiltInTools,
      ];
      final activeAgentTools = [
        for (final t in agentTools)
          if ((t.mcpServerId == null &&
                  (!isAgenticToolDeferredByDefault(t.name) ||
                      (wantsQaTools && qaToolNames.contains(t.name)))) ||
              pinnedMcpServers.contains(t.mcpServerId))
            t,
      ];

      final catalogBuf = StringBuffer();
      if (deferredBuiltInTools.isNotEmpty) {
        catalogBuf.writeln(
          '[DEFERRED BUILT-IN TOOLS (${deferredBuiltInTools.length} tools — call `searchTools(query)` or invoke by exact name): '
          'AST/LSP, multiEdit/applyPatch, git history/branch/commit, tests/verifyProject, '
          'webSearch/fetchWebPage/docsLookup, SQLite/HTTP/packages, Android/ADB/APK/WebView QA, '
          'DevSecOps/CI, plugins, GenUI, formatting, memory]',
        );
      }
      if (deferredMcpTools.isNotEmpty) {
        if (catalogBuf.isNotEmpty) catalogBuf.writeln();
        final byServer = <String, List<String>>{};
        for (final t in deferredMcpTools) {
          final parts = t.name.split('__');
          final serverLabel = parts.length >= 2 && parts[0] == 'mcp'
              ? parts[1]
              : (t.mcpServerId ?? 'mcp');
          byServer.putIfAbsent(serverLabel, () => []).add(t.name);
        }
        final sortedServers = byServer.keys.toList()..sort();
        catalogBuf.writeln(
          '[CONNECTED MCP SERVERS (${deferredMcpTools.length} tools loaded on demand — '
          'their schemas are NOT sent upfront. Call `searchTools` with a keyword '
          '(server name or capability, e.g. "analyze") to activate the exact tools '
          'you need, or call a known tool by its exact `mcp__<server>__<tool>` name)]:',
        );
        for (final srv in sortedServers) {
          // Server name + count only. Listing every tool name here cost
          // hundreds of tokens per turn and is exactly what searchTools is for.
          catalogBuf.writeln('- $srv (${byServer[srv]!.length} tools)');
        }
      }
      final deferredMcpCatalog = catalogBuf.toString().trimRight();

      // Keep messages[0] byte-identical across turns (including Plan -> Agent
      // transitions) to maximize provider KV prompt caching (85-95% cache hit).
      final sessionId = state.currentSessionId;
      // On-device GGUF *and* local/LAN OpenAI-compatible servers (llama-server,
      // LM Studio, Ollama) are slow at prompt prefill, so they get the compact
      // prompt + core tools instead of the cloud-sized 20K-token agent prompt.
      final isLocalOnDevice =
          model.method == RoxumToolCallingMethod.localGguf ||
          model.isLocalModel;
      final isLocalServer =
          model.method != RoxumToolCallingMethod.localGguf &&
          model.isLocalModel;
      final promptKind = isToolMode
          ? (isLocalOnDevice ? 'local_tool' : 'tool')
          : (isLocalOnDevice ? 'local_ask' : 'ask');
      final activePersonaId = state.activePersonaId;
      CustomAiBotPersona? activePersona;
      if (activePersonaId != null && activePersonaId.isNotEmpty) {
        for (final bot
            in ref.read(quantumPluginServiceProvider).activeCustomBots) {
          if (bot.id == activePersonaId) {
            activePersona = bot;
            break;
          }
        }
      }
      final personaKey = activePersona == null
          ? ''
          : '${activePersona.id}:${activePersona.systemPrompt.hashCode}';
      final skillsRev = ref.read(remoteSkillRegistryProvider).revision;
      final promptCacheKey =
          '$sessionId::$promptKind::$workspace::$personaKey::$skillsRev::${deferredMcpCatalog.hashCode}';
      var systemPrompt = _sessionFrozenSystemPrompt[promptCacheKey];
      if (systemPrompt == null) {
        if (isLocalOnDevice) {
          // Compact ~180-token prompt tailored for 4K–8K on-device models so
          // cloud-sized `agent_system.md` + repo map never cause ContextLimitException.
          final wsLine = workspace.isNotEmpty ? 'Workspace: $workspace.' : '';
          final actLine = (activeFilePath != null && activeFilePath.isNotEmpty)
              ? 'Active file: $activeFilePath.'
              : '';
          var localMapBlock = '';
          if (isLocalServer && isToolMode && workspace.isNotEmpty) {
            try {
              final pm = await ProjectGraphIndex.instance.buildPromptSummary(
                workspace,
                maxChars: 1800,
              );
              if (pm.trim().isNotEmpty) {
                localMapBlock =
                    '\n[PROJECT MAP (.quantum_ide/PROJECT_MAP.md) — use it to find files/buttons/tabs; call getProjectMap for details instead of scanning the project]:\n$pm';
              }
            } catch (_) {}
          }
          systemPrompt =
              [
                'You are QuantumIDE offline coding assistant.',
                wsLine,
                actLine,
                isToolMode
                    ? 'Use concise tool calls (readFile, writeFile, editFile, listFiles, grepInFiles, runCommand, getProjectMap) when modifying files. Answer briefly and directly.'
                    : 'Answer concisely and directly with clean code.',
              ].where((s) => s.isNotEmpty).join(' ') +
              localMapBlock;
          _sessionFrozenSystemPrompt[promptCacheKey] = systemPrompt;
        } else {
          final staticRules = _loadStaticProjectRules(workspace);
          final learnedRules = RoxumLearnedRules.loadGlobalRulesBlock();
          String repoMapBlock = '';
          String missionBlock = '';
          if (isToolMode && workspace.isNotEmpty) {
            try {
              final pm = await ProjectGraphIndex.instance.buildPromptSummary(
                workspace,
              );
              if (pm.trim().isNotEmpty) {
                repoMapBlock =
                    '[PERSISTENT PROJECT MAP (.quantum_ide/PROJECT_MAP.md — read first to avoid rescanning; update via updateProjectMapNote)]:\n$pm';
              } else {
                final map = await CodeSymbolIndex.instance.buildRepoMap(
                  workspace,
                );
                if (map.trim().isNotEmpty) {
                  repoMapBlock =
                      '[WORKSPACE REPO MAP (key files, symbols & architecture)]:\n$map';
                }
              }
            } catch (_) {}
            try {
              missionBlock = await MissionStore.instance
                  .buildResumeContextBlock(workspace);
            } catch (_) {}
          }
          const ponytailRule =
              '[EFFICIENCY & MEMORY RULE (Ponytail + Persistent Map)]:\n'
              '1) Before searching across folders, call `getProjectMap` with a button/tab/screen/symbol query or inspect the map above.\n'
              '2) Reuse stdlib, existing helpers, and installed packages — prefer the smallest clean diff.\n'
              '3) When you discover where a key UI element, button, window, tab, or service lives, save a one-line note via `updateProjectMapNote` so future chats jump straight there.\n'
              '4) For large multi-step tasks, checkpoint progress with `missionControl` (planner -> coder via `delegateWorktreeAgent` -> reviewer).';
          final combinedProjectBlocks = [
            if (staticRules.trim().isNotEmpty) staticRules.trim(),
            if (learnedRules.trim().isNotEmpty) learnedRules.trim(),
            if (isToolMode) ponytailRule,
            if (repoMapBlock.isNotEmpty) repoMapBlock,
            if (missionBlock.isNotEmpty) missionBlock,
          ].join('\n\n');
          final skillsCatalogBlock = isToolMode
              ? RoxumSkillLoader.buildSkillsCatalogBlock(workspace)
              : '';
          final baseSystemPrompt = await _buildSystemPrompt(
            isAgent: isToolMode,
            workspace: workspace,
            guestWorkspace: guestWorkspace,
            projectBlocks: combinedProjectBlocks,
            skillsBlock: skillsCatalogBlock,
          );
          final buf = StringBuffer(baseSystemPrompt);
          if (activePersona != null &&
              activePersona.systemPrompt.trim().isNotEmpty) {
            buf.writeln();
            buf.writeln();
            buf.writeln(
              '# Active Custom Persona: ${activePersona.name} (${activePersona.role})',
            );
            buf.writeln(activePersona.systemPrompt.trim());
          }
          if (deferredMcpCatalog.isNotEmpty) {
            buf.writeln();
            buf.writeln();
            buf.write(deferredMcpCatalog);
          }
          systemPrompt = buf.toString();
          _sessionFrozenSystemPrompt[promptCacheKey] = systemPrompt;
        }
      }

      // Dynamic per-turn context goes into `<turn_context>` inside the current
      // user message rather than mutating `messages[0]`.
      final turnContextParts = <String>[];
      if (activeFilePath != null && activeFilePath.isNotEmpty) {
        turnContextParts.add('Active editor file: $activeFilePath');
      }
      final matchedSkillsBlock =
          (isToolMode &&
              !(isLocalOnDevice && model.contextWindowTokens <= 4096))
          ? RoxumSkillLoader.buildMatchedSkillsBlock(
              workspace: workspace,
              userPrompt: trimmed,
              activeFilePath: activeFilePath,
            ).trim()
          : '';
      if (matchedSkillsBlock.isNotEmpty) {
        turnContextParts.add(matchedSkillsBlock);
      }
      final dynamicMemoryBlock = isToolMode
          ? _loadDynamicProjectMemory(workspace)
          : '';
      if (dynamicMemoryBlock.isNotEmpty &&
          _sessionLastMemoryBlock[sessionId] != dynamicMemoryBlock) {
        _sessionLastMemoryBlock[sessionId] = dynamicMemoryBlock;
        turnContextParts.add(dynamicMemoryBlock);
      }
      // Episodic Memory 2.0 (Hindsight lessons with decay & file-hash freshness).
      if (isToolMode && workspace.isNotEmpty && trimmed.length >= 4) {
        try {
          final epStore = qa.EpisodicMemoryStore(workspace);
          final recalled = epStore.retrieve(
            trimmed,
            activeFiles: [?activeFilePath],
            limit: 4,
          );
          final epBlock = qa.EpisodicMemoryStore.formatForPrompt(recalled);
          if (epBlock.isNotEmpty) {
            turnContextParts.add(epBlock);
          }
        } catch (_) {}
      }
      final isBugfixTurn =
          isAgentMode &&
          currentSettings.agentRedGreenBugfix &&
          qa.AgentPhaseMachine.looksLikeBugfixPrompt(trimmed);
      if (isBugfixTurn) {
        turnContextParts.add(qa.AgentPhaseMachine.redGreenPromptDirective);
      }
      if (isPlanMode) {
        turnContextParts.add(
          '[ARCHITECT / PLAN MODE — READ-ONLY]\n'
          'You are in Plan (Architect) mode. Write/edit tools and shell mutations are disabled.\n'
          '1. Explore the codebase with read-only tools (`findSymbol`, `findReferences`, `readFile`, `grepInFiles`, `listFiles`).\n'
          '2. Call `updatePlan` with a crisp, actionable step-by-step plan (steps set to `pending`).\n'
          '3. Present the proposed architecture, files to modify, edge cases, and verification plan.\n'
          '4. Do NOT claim files were edited — the user will click "Утвердить и выполнить план" to execute in Agent mode.',
        );
      }

      final textBuffer = StringBuffer();
      if (turnContextParts.isNotEmpty) {
        textBuffer.writeln('<turn_context>');
        textBuffer.writeln(turnContextParts.join('\n\n'));
        textBuffer.writeln('</turn_context>\n');
      }
      // Virtual 1M+ token Infinite Context RAG (redb + HNSW + Trigram + mmap .qbg)
      // Injected on the current user turn so the system prompt prefix / KV cache stays frozen!
      if (isToolMode && workspace.isNotEmpty && trimmed.length >= 4) {
        try {
          final ictxPack = await InfiniteContextService.instance
              .buildContextPack(
                workspace: workspace,
                query: trimmed,
                maxTokens: isLocalOnDevice ? 450 : 900,
              );
          if (ictxPack.isNotEmpty) {
            textBuffer.write(
              '<infinite_context_pack>\n$ictxPack\n</infinite_context_pack>\n\n',
            );
          }
          if (trimmed.length >= 16) {
            unawaited(
              InfiniteContextService.instance.remember(
                workspace: workspace,
                kind: 'chat',
                text: trimmed,
              ),
            );
          }
        } catch (_) {}
      }
      textBuffer.write(trimmed);
      final imageDataUrls = <String>[];
      for (final att in attachments) {
        if (att.isImage) {
          imageDataUrls.add('data:${att.mimeType};base64,${att.base64Data}');
        } else if (att.textContent != null && att.textContent!.isNotEmpty) {
          textBuffer.write(
            '\n\n<attached_file name="${att.name}">\n${att.textContent}\n</attached_file>',
          );
        } else {
          textBuffer.write(
            '\n\n[Прикреплён файл: ${att.name} (${att.sizeBytes} байт)]',
          );
        }
      }

      final newUserMessage = ChatMessage(
        id: 'u_$turnId',
        role: MessageRole.user,
        content: textBuffer.toString(),
        imageDataUrls: imageDataUrls,
      );

      final callRecordIds = <String, String>{};
      final cachedWire = _sessionWireHistory[sessionId];
      final List<ChatMessage> turnMessages;
      if (cachedWire != null && cachedWire.isNotEmpty && baseTurns.isNotEmpty) {
        // Reuse live wire history from previous turns (preserves full context
        // AND keeps prompt prefix identical for high KV-cache hit rate!).
        final hasSystem = cachedWire.first.role == MessageRole.system;
        turnMessages = <ChatMessage>[
          if (hasSystem && cachedWire.first.content == systemPrompt)
            ...cachedWire
          else ...[
            ChatMessage(
              id: 'system',
              role: MessageRole.system,
              content: systemPrompt,
            ),
            ...(hasSystem ? cachedWire.sublist(1) : cachedWire),
          ],
          newUserMessage,
        ];
      } else {
        turnMessages = <ChatMessage>[
          ChatMessage(
            id: 'system',
            role: MessageRole.system,
            content: systemPrompt,
          ),
          for (final t in baseTurns) ...[
            ChatMessage(
              id: 'u_${t.id}',
              role: MessageRole.user,
              content: t.userRequest,
            ),
            if (t.aiResponse.isNotEmpty || t.fileEdits.isNotEmpty)
              ChatMessage(
                id: 'a_${t.id}',
                role: MessageRole.assistant,
                // No reasoningContent: past chain-of-thought only burns the
                // context budget; facts belong in the history summary above.
                content: _buildTurnHistorySummary(t, workspace),
              ),
          ],
          newUserMessage,
        ];
      }

      final provider = _buildPocketStrikeProvider(model);
      final cancelToken = CancelToken();
      _activeCancelToken = cancelToken;

      // Automatic model fallback chain (OmniRoute circuit breaker: skips
      // cooling-down 429/5xx/401 providers first, switches mid-run cleanly).
      final rawFallbacks = FallbackChainBuilder.build(
        primary: model,
        available: availableModels(ref.read(settingsProvider)),
        maxFallbacks: 4,
      );
      final orderedFallbacks = ProviderCircuitBreaker.instance.prioritize(
        rawFallbacks,
      );
      final fallbackModels = <FallbackModel>[
        for (final m in orderedFallbacks)
          FallbackModel(
            provider: buildProviderForModel(m),
            model: m.model,
            label: m.name,
          ),
      ];

      // Verified facts for the programmatic final summary.
      final editedPaths = <String>{};
      final failedToolNotes = <String>[];
      final callArgs = <String, Map<String, dynamic>>{};
      String? lastDiagnostics;
      var dirtySinceLastDiag = false;
      var adversarialReviewed = false;
      var executedToolCount = 0;
      var estimatedChangedLines = 0;
      const editToolNames = {
        'writeFile',
        'createFile',
        'write',
        'write_file',
        'editFile',
        'edit',
        'edit_file',
        'multiEditFile',
        'multiEdit',
        'multiedit',
        'applyPatch',
        'formatCode',
        'insertAtLine',
        'replaceAllInFile',
      };

      int countDiagErrors(String diagText) {
        final m = RegExp(r'(\d+)\s+error\(s\)').firstMatch(diagText);
        if (m != null) return int.tryParse(m.group(1) ?? '') ?? 0;
        return RegExp(
          r'^\s*error\b',
          multiLine: true,
        ).allMatches(diagText).length;
      }

      if (isAgentMode && workspace.isNotEmpty) {
        await _captureTurnGitSnapshot(workspace, guestWorkspace, turnId);
      }

      final stepTextBuffer = StringBuffer();
      final reasoningBuffer = StringBuffer();
      var lastStreamFlush = DateTime.fromMillisecondsSinceEpoch(0);
      var textDirty = false;
      var reasoningDirty = false;
      void flushStream() {
        if (!textDirty && !reasoningDirty) return;
        lastStreamFlush = DateTime.now();
        if (reasoningDirty) {
          reasoningDirty = false;
          handleReasoningText(reasoningBuffer.toString());
        }
        if (textDirty) {
          textDirty = false;
          handleAssistantText(stepTextBuffer.toString());
        }
      }

      void setStatus(String? status) {
        if (state.statusLine != status) {
          state = state.copyWith(statusLine: status);
        }
      }

      // Text of the last step that produced any: that is the final answer;
      // earlier steps are narration shown on the timeline only.
      var lastNonEmptyStepText = '';
      var turnHadError = false;
      var turnHadImageError = false;
      List<ChatMessage> finishedWireMessages = const [];

      final extraCoreTools = <qa.Tool>[];
      final extraDeferredTools = <qa.Tool>[];
      if (isToolMode) {
        final skillRegistry = qa.SkillRegistry(
          builtins: [
            for (final s in RoxumSkillLoader.loadAllSkills(workspace))
              qa.Skill(
                id: s.id,
                name: s.name,
                description: s.description,
                instructions: s.instructions,
                sourcePath: s.sourcePath,
                baseDir: s.baseDir,
                version: s.version,
                keywords: s.keywords,
                resources: s.resources,
              ),
          ],
        );
        final planStore = qa.PlanStore(
          onChanged: (items) {
            final uiItems = [
              for (final item in items)
                RoxumPlanItem(
                  step: item.step,
                  status: switch (item.status) {
                    qa.PlanItemStatus.inProgress => 'in_progress',
                    qa.PlanItemStatus.completed => 'completed',
                    qa.PlanItemStatus.blocked => 'blocked',
                    qa.PlanItemStatus.pending => 'pending',
                  },
                  note: item.note,
                ),
            ];
            _updateTurn(turnId, (t) => t.copyWith(planItems: uiItems));
            final active = items
                .where((i) => i.status == qa.PlanItemStatus.inProgress)
                .firstOrNull;
            if (active != null) {
              setStatus('План: ${active.step}');
            }
          },
        );
        extraCoreTools.addAll([
          qa.UseSkillTool(
            skillRegistry,
            resolveShellPath: (hostPath) => runtime.toProotPath(hostPath),
          ),
          qa.UpdatePlanTool(planStore),
        ]);
        if (workspace.isNotEmpty) {
          extraDeferredTools.addAll([
            GetProjectMapTool(workspaceHostPath: workspace),
            UpdateProjectMapNoteTool(workspaceHostPath: workspace),
            MissionControlTool(workspaceHostPath: workspace),
          ]);
        }
        if (isAgentMode && workspace.isNotEmpty) {
          final wtParams = GenerationParams(
            systemPrompt: '',
            temperature: 0.2,
            maxTokens: () {
              const desired = 8192;
              final cap = model.maxOutputTokens;
              return (cap > 0 && cap < desired) ? cap : desired;
            }(),
            reasoningEffort: effortForModel(model),
          );
          extraDeferredTools.add(
            WorktreeSubagentTool(
              onProgress: (line) =>
                  appendSubagentProgress('delegateWorktreeAgent', line),
              provider: AppProviderAdapter(provider, wtParams, cancelToken),
              model: model.model,
              workspaceHostPath: workspace,
              maxContextChars: _contextBudgetChars(model),
              maxToolOutputChars: _toolOutputCapChars(model),
              reasoningEffort: effortForModel(model),
              runShellInDir: (hostDir, cmd) async {
                final res = await runtime.runCommandDetailed(
                  cmd,
                  workingDirectory: hostDir,
                  timeout: const Duration(seconds: 180),
                );
                return (exitCode: res.exitCode, output: res.combined);
              },
            ),
          );
        }
      }

      // Configurable guardrails & post-edit hooks (`.quantum/hooks.json`).
      final qa.AgentHooks? projectHooks = isAgentMode && workspace.isNotEmpty
          ? RoxumProjectHooks(
              workspace: workspace,
              config: RoxumHooksConfig.loadForWorkspace(workspace),
              runShellCommand: (cmd) async {
                final res = await runtime.runCommandDetailed(
                  cmd,
                  workingDirectory: workspace,
                  timeout: const Duration(seconds: 60),
                );
                return (exitCode: res.exitCode, output: res.combined);
              },
            )
          : null;

      // Runs diagnostics scoped to the files edited in this turn (capped to 5)
      // instead of scanning the entire workspace and tripping over unrelated
      // pre-existing errors.
      Future<String?> runEditedFilesDiagnostics() async {
        final diagTool = agentTools
            .where(
              (t) => t.name == 'getLspDiagnostics' || t.name == 'diagnostics',
            )
            .firstOrNull;
        if (diagTool == null) return null;
        if (editedPaths.isEmpty) return await diagTool.run(const {});
        final targets = editedPaths.take(5).toList();
        final chunks = <String>[];
        for (final path in targets) {
          final out = await diagTool.run({'filePath': path});
          if (out.trim().isNotEmpty) chunks.add(out.trim());
        }
        return chunks.join('\n\n');
      }

      // Programmatic Zero-Error Loop: before accepting a final answer after
      // code edits, verify diagnostics for edited files and feed any errors
      // back into the loop so the agent fixes them automatically.
      Future<String?> runZeroErrorGate() async {
        if (!isAgentMode || editedPaths.isEmpty) return null;
        if (dirtySinceLastDiag || lastDiagnostics == null) {
          setStatus('Zero-Error Loop: проверяю изменённые файлы…');
          try {
            final res = await runEditedFilesDiagnostics();
            if (res == null) return null;
            lastDiagnostics = res;
            dirtySinceLastDiag = false;
          } catch (_) {
            return null;
          }
        }
        final diag = lastDiagnostics ?? '';
        final errCount = countDiagErrors(diag);
        if (errCount > 0) {
          final excerpt = diag.length > 2200
              ? '${diag.substring(0, 2200)}\n…'
              : diag;
          return '[Zero-Error Loop — automatic IDE diagnostics for edited files]\n'
              'Static analysis found $errCount error(s) in your edited file(s):\n'
              '$excerpt\n\n'
              'Fix every error now and re-verify before giving your final answer.';
        }

        // Automatic Adversarial Reviewer pass on substantial edits once
        // diagnostics are clean: catches dispose leaks, wrong APIs, races,
        // or security bugs before showing the final answer to the user.
        if (shouldTriggerAdversarialReview(
          enabled: currentSettings.agentAdversarialReview,
          isAgentMode: isAgentMode,
          alreadyReviewed: adversarialReviewed,
          editedFileCount: editedPaths.length,
          totalChangedLines: estimatedChangedLines,
        )) {
          adversarialReviewed = true;
          setStatus('Адверсариал-ревью изменений…');
          try {
            final snippets = <String>[];
            for (final rel in editedPaths.take(4)) {
              final abs = p.isAbsolute(rel) ? rel : p.join(workspace, rel);
              final f = File(abs);
              if (!f.existsSync()) continue;
              final raw = await f.readAsString();
              final clipped = raw.length > 3500
                  ? '${raw.substring(0, 3500)}\n… [truncated]'
                  : raw;
              snippets.add('--- $rel ---\n$clipped');
            }
            if (snippets.isNotEmpty) {
              final reviewModel = SmartModelRouter.pickForSubagent(
                primary: model,
                available: models,
                role: 'audit',
                enabled: true,
                preferredModelId: state.subagentModelId,
              );
              final reviewProvider = buildProviderForModel(reviewModel);
              final reviewBuf = StringBuffer();
              await for (final ev in reviewProvider.streamMessage(
                ChatRequest(
                  messages: [
                    const ChatMessage(
                      id: 'rev_sys',
                      role: MessageRole.system,
                      content:
                          'You are a strict adversarial code reviewer. Inspect the edited files '
                          'ONLY for genuine bugs: missing dispose()/cancel() leaks, nonexistent SDK APIs, '
                          'null/bounds crashes, race conditions, or hardcoded secrets. '
                          'If everything looks safe, reply exactly "LGTM". '
                          'Otherwise list ONLY real bugs, one per line starting with "CRITICAL: ".',
                    ),
                    ChatMessage(
                      id: 'rev_u',
                      role: MessageRole.user,
                      content: snippets.join('\n\n'),
                    ),
                  ],
                  model: reviewModel.model,
                  params: const GenerationParams(
                    temperature: 0.1,
                    maxTokens: 700,
                    reasoningEffort: 'low',
                  ),
                  cancelToken: cancelToken,
                ),
              )) {
                if (ev is TextDeltaEvent) reviewBuf.write(ev.text);
              }
              final critical = extractCriticalReviewFindings(
                reviewBuf.toString(),
              );
              if (critical != null) {
                return '[Adversarial Review — critical issues detected before finishing]\n'
                    '$critical\n\n'
                    'Inspect and fix these critical issues now, then re-verify.';
              }
            }
          } catch (_) {}
        }
        return null;
      }

      // Optional per-tool confirmation gate: when the user enabled it in
      // settings, destructive/write tools (and destructive-risk MCP tools)
      // are force-confirmed via the panel's ConfirmActionSheet instead of
      // the default autonomous allow-all. "allowAlways" approves the tool
      // for the rest of the session.
      final confirmDestructive = ref
          .read(settingsProvider)
          .agentConfirmDestructive;
      final forceConfirmTools = confirmDestructive
          ? {
              for (final t in activeAgentTools)
                if (t.risk == ps.ToolRisk.destructive ||
                    isAgenticWriteTool(t.name))
                  t.name,
              for (final t in deferredToolsForLoop)
                if (t.risk == ps.ToolRisk.destructive ||
                    isAgenticWriteTool(t.name))
                  t.name,
            }
          : const <String>{};

      // Estimated prompt breakdown (~4 chars/token) shown in the turn
      // footer so users can see system vs tools vs history cost.
      {
        var toolsChars = 0;
        for (final t in activeAgentTools) {
          toolsChars += jsonEncode({
            'name': t.name,
            'description': t.description,
            'parameters': t.inputSchema,
          }).length;
        }
        for (final t in extraCoreTools) {
          toolsChars +=
              (t.spec.name.length +
              t.spec.description.length +
              jsonEncode(t.spec.parameters).length);
        }
        final sysLen = systemPrompt.length;
        final historyChars =
            turnMessages.fold<int>(0, (sum, m) => sum + m.content.length) -
            sysLen;
        _updateTurn(
          turnId,
          (turn) => turn.copyWith(
            usage:
                turn.usage +
                RoxumUsageStats(
                  estimatedSystemTokens: sysLen ~/ 4,
                  estimatedToolsTokens: toolsChars ~/ 4,
                  estimatedHistoryTokens:
                      (historyChars < 0 ? 0 : historyChars) ~/ 4,
                ),
          ),
        );
      }

      if (routeDecision != null && routeDecision.switched) {
        setStatus('⚡ Auto-роутер: быстрая модель ${model.name}');
      }

      // Bounded steps (`maxSteps: 30`) prevent runaway loops on stuck turns;
      // up to +6 finish-budget steps are granted ONLY when edits are still
      // unverified/dirty right at the cap so multi-file refactors can finish.
      await for (final event
          in AgentEngine(
            maxSteps: 30,
            finishBudgetSteps: 6,
            maxContextChars: _contextBudgetChars(model),
            maxToolOutputChars: _toolOutputCapChars(model),
            hooks: projectHooks,
            preserveCacheUntilBudget: true,
          ).run(
            provider: provider,
            history: turnMessages,
            model: model.model,
            params: GenerationParams(
              systemPrompt: systemPrompt,
              temperature: isToolMode ? 0.2 : 0.5,
              maxTokens: () {
                final desired = isToolMode ? 16384 : 8192;
                final cap = model.maxOutputTokens;
                return (cap > 0 && cap < desired) ? cap : desired;
              }(),
              reasoningEffort: effortForModel(model),
            ),
            tools: activeAgentTools,
            deferredTools: deferredToolsForLoop,
            enableToolSearch: isToolMode,
            supportsVision: model.supportsVision,
            beforeFinish: isAgentMode ? runZeroErrorGate : null,
            hasPendingFixes: () =>
                isAgentMode && editedPaths.isNotEmpty && dirtySinceLastDiag,
            enablePhaseFsm: isToolMode,
            bugfixMode: isBugfixTurn,
            extraCoreTools: extraCoreTools,
            extraDeferredTools: extraDeferredTools,
            fallbackModels: fallbackModels,
            onModelSwitch: (from, to, reason) {
              ProviderCircuitBreaker.instance.recordFailure(
                model.provider,
                from,
                reason,
              );
              setStatus('↪ $from недоступна ($reason) — переключил на $to');
            },
            policy: ps.ConfirmationPolicy.autonomous,
            sessionApproved: _sessionApprovedTools,
            forceConfirm: forceConfirmTools,
            cancelToken: cancelToken,
            requestConfirmation: (tool, call) async {
              final handler = confirmHandler;
              if (handler == null) return ConfirmResult.deny;
              final result = await handler(tool, call);
              if (result == ConfirmResult.allowAlways) {
                _sessionApprovedTools.add(tool.name);
              }
              return result;
            },
          )) {
        // Any non-streaming event first flushes pending text so the timeline
        // keeps its order.
        if (event is! AgentTextDeltaEvent &&
            event is! AgentReasoningDeltaEvent) {
          flushStream();
        }
        switch (event) {
          case AgentRunStartedEvent():
            break;
          case AgentStepStartedEvent(:final step):
            if (stepTextBuffer.toString().trim().isNotEmpty) {
              lastNonEmptyStepText = stepTextBuffer.toString();
            }
            if (step > 0) currentStep = step;
            stepTextBuffer.clear();
            reasoningBuffer.clear();
            stepReasoningStartedAt = null;
          case AgentStatusEvent(:final status):
            setStatus(status);
          case AgentReasoningDeltaEvent(:final text):
            stepReasoningStartedAt ??= DateTime.now();
            reasoningBuffer.write(text);
            reasoningDirty = true;
            if (DateTime.now().difference(lastStreamFlush).inMilliseconds >=
                80) {
              flushStream();
            }
          case AgentTextDeltaEvent(:final text):
            stepTextBuffer.write(text);
            textDirty = true;
            setStatus(null);
            // ~12 UI updates/s: per-token rebuilds of the markdown tree lag.
            if (DateTime.now().difference(lastStreamFlush).inMilliseconds >=
                80) {
              flushStream();
            }
          case AgentToolCallStartedEvent(:final call):
            final parsedArgs = _tryDecodeArgs(call.argumentsJson);
            if (parsedArgs != null) callArgs[call.id] = parsedArgs;
            final recordId = callRecordIds.putIfAbsent(
              call.id,
              () => DateTime.now().microsecondsSinceEpoch.toString(),
            );
            setStatus(_toolStatusLabel(call.name, parsedArgs));
            handleToolEvent(
              RoxumToolCallRecord(
                id: recordId,
                name: call.name,
                arguments: parsedArgs ?? const {},
              ),
            );
          case AgentToolCallCompletedEvent(
            :final call,
            :final result,
            :final isError,
          ):
            executedToolCount++;
            if (isError && failedToolNotes.length < 6) {
              final firstErr = result
                  .split('\n')
                  .map((l) => l.trim())
                  .firstWhere((l) => l.isNotEmpty, orElse: () => 'failed');
              failedToolNotes.add('${call.name}: $firstErr');
            }
            if (!isError && editToolNames.contains(call.name)) {
              final a = callArgs[call.id];
              final p = (a?['filePath'] ?? a?['path'])?.toString();
              if (p != null && p.isNotEmpty) editedPaths.add(p);
              final contentArg =
                  (a?['content'] ?? a?['newText'] ?? a?['replacement'] ?? '')
                      .toString();
              if (contentArg.isNotEmpty) {
                estimatedChangedLines += '\n'.allMatches(contentArg).length + 1;
              }
              dirtySinceLastDiag = true;
            }
            if (call.name == 'getLspDiagnostics' ||
                call.name == 'diagnostics' ||
                call.name == 'verifyProject') {
              lastDiagnostics = result;
              dirtySinceLastDiag = false;
            }
            final recordId = callRecordIds.putIfAbsent(
              call.id,
              () => DateTime.now().microsecondsSinceEpoch.toString(),
            );
            handleToolEvent(
              RoxumToolCallRecord(
                id: recordId,
                name: call.name,
                arguments: callArgs[call.id] ?? const {},
                isRunning: false,
                success: !isError,
                output: result,
              ),
            );
          case AgentToolCallDeniedEvent(:final call):
            final recordId = callRecordIds.putIfAbsent(
              call.id,
              () => DateTime.now().microsecondsSinceEpoch.toString(),
            );
            handleToolEvent(
              RoxumToolCallRecord(
                id: recordId,
                name: call.name,
                arguments: callArgs[call.id] ?? const {},
                isRunning: false,
                success: false,
                output: 'Отклонено политикой безопасности',
              ),
            );
          case AgentUsageEvent(:final usage):
            final total = usage.total;
            if (total > 0) {
              final stepPrompt = usage.promptTokens ?? 0;
              final stepCompletion = usage.completionTokens ?? 0;
              final stepCached = usage.cachedTokens ?? 0;
              var stepCost = usage.costUsd ?? 0.0;
              if (stepCost == 0.0 && !model.effectiveIsFree) {
                final pRate = model.promptPricePerMillion;
                final cRate = model.completionPricePerMillion;
                if (pRate != null || cRate != null) {
                  final uncached = (stepPrompt - stepCached).clamp(
                    0,
                    stepPrompt,
                  );
                  stepCost =
                      (uncached * (pRate ?? 0.0) +
                          stepCached * (pRate ?? 0.0) * 0.1 +
                          stepCompletion * (cRate ?? 0.0)) /
                      1000000.0;
                }
              }
              handleUsage(
                RoxumUsageStats(
                  promptTokens: stepPrompt,
                  completionTokens: stepCompletion,
                  reasoningTokens: usage.reasoningTokens ?? 0,
                  cachedTokens: stepCached,
                  totalTokens: total,
                  costUsd: stepCost,
                  lastContextTokens: stepPrompt + stepCompletion,
                ),
              );
            }
          case AgentRunErrorEvent(:final message):
            turnHadError = true;
            final lowerErr = message.toLowerCase();
            if (lowerErr.contains('support image input') ||
                lowerErr.contains('does not support image') ||
                lowerErr.contains('no endpoints found that support image') ||
                lowerErr.contains('image_url') ||
                lowerErr.contains('multimodal')) {
              turnHadImageError = true;
              _stripWireImages(sessionId);
              ModelMetadataCatalog.instance.markNoVision(
                model.model,
                provider: model.provider,
              );
            }
            final errText = '❌ ${_humanizeAgentError(message)}';
            stepTextBuffer
              ..clear()
              ..write(errText);
            handleAssistantText(errText);
            _updateTurn(turnId, (turn) => turn.copyWith(isError: true));
          case AgentAssistantMessageEvent(:final message):
            // The final answer normally arrives as deltas; this only covers
            // providers that return the message without streaming it.
            if (stepTextBuffer.isEmpty && message.content.trim().isNotEmpty) {
              stepTextBuffer.write(message.content);
              handleAssistantText(message.content);
            }
          case AgentRunFinishedEvent(:final finalMessages):
            if (finalMessages.isNotEmpty) {
              finishedWireMessages = finalMessages;
            }
          case AgentBudgetExhaustedEvent(:final maxSteps):
            stepTextBuffer
              ..clear()
              ..write(
                '\n⚠️ Достигнут лимит шагов ($maxSteps). Задача может быть не завершена.\n',
              );
            _budgetWasExhausted = true;
            break;
        }
      }
      flushStream();
      setStatus(null);
      _activeCancelToken = null;
      finalAnswer = stepTextBuffer.toString().trim().isNotEmpty
          ? stepTextBuffer.toString()
          : lastNonEmptyStepText;

      if (model.provider == 'OpenRouter') {
        refreshOpenRouterLimits();
      }

      if (!_cancelled) {
        // Persist live wire history ONLY on successful turns so a failed
        // turn (e.g. 404 image input unsupported) never poisons future text messages.
        if (turnHadImageError) {
          _stripWireImages(sessionId);
        } else if (!turnHadError && finishedWireMessages.isNotEmpty) {
          _sessionWireHistory[sessionId] = [
            for (final m in finishedWireMessages)
              if (m.role == MessageRole.user &&
                  m.imageDataUrls.isNotEmpty &&
                  m.content.startsWith('[Visual self-check'))
                ChatMessage(
                  id: m.id,
                  role: MessageRole.user,
                  content: '[Visual self-check UI preview inspected earlier.]',
                  createdAt: m.createdAt,
                )
              else if (m.role == MessageRole.assistant &&
                  m.reasoningContent.length > 260)
                // Strip bulky past reasoning blobs so future turns stay compact.
                ChatMessage(
                  id: m.id,
                  role: m.role,
                  content: m.content,
                  toolCalls: m.toolCalls,
                  toolCallId: m.toolCallId,
                  toolName: m.toolName,
                  createdAt: m.createdAt,
                )
              else
                m,
          ];
        }

        // Enforcement: if the model edited files but never ran diagnostics,
        // run them programmatically now instead of trusting its claim.
        if (editedPaths.isNotEmpty && lastDiagnostics == null) {
          try {
            lastDiagnostics = await runEditedFilesDiagnostics();
          } catch (_) {}
        }
        final cleanedAnswer = _stripFakeToolMarkers(finalAnswer).trim();
        final cleanedStepText = _stripFakeToolMarkers(stepTextBuffer.toString())
            .trim();
        final verifiedFooter = _buildVerifiedSummary(
          editedPaths,
          lastDiagnostics,
        );
        final baseAnswer = cleanedAnswer.isNotEmpty
            ? cleanedAnswer
            : (editedPaths.isNotEmpty || lastDiagnostics != null
                  ? 'Готово. Ниже — проверенные изменения и диагностика.'
                  : (executedToolCount > 0
                        ? 'Остановлено после $executedToolCount шагов инструментов без итогового текста. '
                            'Проверьте результаты вызовов выше или нажмите «Продолжить» / выберите более быструю модель.'
                        : 'Модель вернула пустой ответ. Попробуйте повторить запрос или сменить модель.'));
        final effectiveAnswer = baseAnswer + verifiedFooter;
        _updateTurn(turnId, (turn) {
          var nextTimeline = turn.timeline;
          if (cleanedStepText.isNotEmpty) {
            nextTimeline = upsertTimeline(
              nextTimeline,
              RoxumTimelineItem(
                id: 'step_${currentStep}_text',
                kind: RoxumTimelineKind.text,
                text: cleanedStepText + verifiedFooter,
              ),
            );
          } else if (cleanedAnswer.isNotEmpty) {
            if (verifiedFooter.trim().isNotEmpty) {
              nextTimeline = upsertTimeline(
                nextTimeline,
                RoxumTimelineItem(
                  id: 'verified_summary',
                  kind: RoxumTimelineKind.text,
                  text: verifiedFooter.trimLeft(),
                ),
              );
            }
          } else {
            nextTimeline = upsertTimeline(
              nextTimeline,
              RoxumTimelineItem(
                id: 'step_${currentStep}_text',
                kind: RoxumTimelineKind.text,
                text: effectiveAnswer,
              ),
            );
          }
          return turn.copyWith(
            aiResponse: effectiveAnswer,
            timeline: nextTimeline,
            budgetExhausted: _budgetWasExhausted,
          );
        });

        // Episodic Memory 2.0: distill structured lesson (Goal -> Tried ->
        // Cause -> Fix) with file-hash snapshot and OWASP ASI06 poisoning gate.
        if (isToolMode &&
            workspace.isNotEmpty &&
            !turnHadError &&
            (editedPaths.isNotEmpty || failedToolNotes.isNotEmpty)) {
          try {
            final epStore = qa.EpisodicMemoryStore(workspace);
            final diagClean =
                lastDiagnostics != null && countDiagErrors(lastDiagnostics!) == 0;
            final episode = epStore.distillFromTurn(
              goal: trimmed,
              failedSteps: failedToolNotes,
              finalSummary: cleanedAnswer,
              editedFiles: editedPaths.toList(),
              diagnosticsClean: diagClean,
            );
            if (episode != null) {
              epStore.saveEpisode(episode);
              epStore.pruneStale();
            }
          } catch (_) {}
        }

        // Notify user via Android status bar when a long or background run finishes.
        bool isAppBackgrounded = false;
        try {
          isAppBackgrounded =
              WidgetsBinding.instance.lifecycleState !=
              AppLifecycleState.resumed;
        } catch (_) {}
        if (DateTime.now().difference(startedAt).inSeconds >= 10 ||
            (isAppBackgrounded && executedToolCount >= 3)) {
          final notifTitle = isPlanMode
              ? 'Quantum IDE · План готов'
              : 'Quantum IDE · Задача выполнена';
          final notifBody = editedPaths.isNotEmpty
              ? 'Изменено файлов: ${editedPaths.length}. Нажмите «Открыть diff» для просмотра.'
              : (cleanedAnswer.length > 110
                    ? '${cleanedAnswer.substring(0, 110)}…'
                    : cleanedAnswer);
          unawaited(
            ref
                .read(runtimeServiceProvider)
                .showAgentNotification(
                  title: notifTitle,
                  content: notifBody.isEmpty
                      ? 'Агент завершил работу'
                      : notifBody,
                  hasDiff: editedPaths.isNotEmpty,
                ),
          );
        }
      }
    } catch (e) {
      if (!_cancelled) {
        _updateTurn(
          turnId,
          (turn) => turn.copyWith(
            aiResponse: 'Ошибка запроса: ${_humanizeAgentError(e.toString())}',
            isError: true,
          ),
        );
      }
    } finally {
      if (_activeRunToken == runToken) {
        RoxumQueuedPrompt? next;
        if (!_cancelled && state.queue.isNotEmpty) {
          next = state.queue.first;
          state = state.copyWith(
            isGenerating: false,
            queue: state.queue.sublist(1),
          );
        } else {
          state = state.copyWith(isGenerating: false);
        }
        _persistSessions();
        _endAgentForeground();
        if (next != null) {
          unawaited(sendPrompt(next.text, attachments: next.attachments));
        }
      } else {
        _persistSessions();
        _endAgentForeground();
      }
    }
  }

  static final Map<String, String> _loadedPrompts = {};

  Future<String> _loadPromptAsset(String name) async {
    final cached = _loadedPrompts[name];
    if (cached != null) return cached;
    final text = await rootBundle.loadString('assets/prompts/$name');
    _loadedPrompts[name] = text;
    return text;
  }

  Future<String> _buildSystemPrompt({
    required bool isAgent,
    required String workspace,
    required String guestWorkspace,
    required String projectBlocks,
    required String skillsBlock,
  }) async {
    final template = await _loadPromptAsset(
      isAgent ? 'agent_system.md' : 'ask_system.md',
    );
    final shellNote = guestWorkspace != workspace && guestWorkspace.isNotEmpty
        ? ' (inside the shell: `$guestWorkspace`)'
        : '';
    final env = qa.EnvironmentSnapshot.current(
      workspace: workspace,
      shellWorkspace: guestWorkspace,
    );
    final envLines = <String>[
      '- Host runtime: ${env.os} (${env.arch}), date: ${env.date ?? ''}',
      if (env.os == 'android')
        '- Android note: `runCommand` runs in PRoot (not real root); for real '
            'device logs/screenshots/root use `inspectAppLogs`, '
            '`captureDeviceScreen`, or `runRootCommand` via `searchTools`.',
      '- Focus on real `error`/`warning` diagnostics; ignore cosmetic `info` lints.',
    ].join('\n');
    String block(String text) =>
        text.trim().isEmpty ? '' : '\n${text.trim()}\n';
    return template
        .replaceAll(
          '{{workspace}}',
          workspace.isEmpty ? '(none open)' : workspace,
        )
        .replaceAll('{{shell_note}}', shellNote)
        .replaceAll('{{active_file}}', '(provided per-turn in <turn_context>)')
        .replaceAll('{{env_info}}', envLines)
        .replaceAll('{{project_context}}', block(projectBlocks))
        .replaceAll('{{skills}}', block(skillsBlock))
        .trim();
  }

  /// Characters of context we are willing to send per request, scaled from the
  /// model's actual context window (~3.2 chars/token with safety headroom for
  /// system prompt, tool schemas, and output tokens).
  int _contextBudgetChars(RoxumModelOption model) {
    final window = model.contextWindowTokens;
    if (model.isLocalModel) {
      // ~10K tokens max: local prefill is ~200 tok/s, so a 24K-token history
      // meant 100+ s before the first reply. The project map + searchable
      // tools replace raw history.
      return (window * 1.9).round().clamp(3000, 32000);
    }
    return (window * 2.4).round().clamp(16000, 160000);
  }

  /// Max tool output characters passed to the model and matched by `_readFile`
  /// / `_readFilesBatch` so unseen file content is never silently marked read.
  int _toolOutputCapChars(RoxumModelOption model) {
    if (model.isLocalModel) {
      return (model.contextWindowTokens * 0.5).round().clamp(4000, 12000);
    }
    return model.contextWindowTokens >= 64000 ? 10000 : 8000;
  }

  static Map<String, dynamic>? _tryDecodeArgs(String json) {
    if (json.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(json);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  static String _toolStatusLabel(String name, Map<String, dynamic>? args) {
    if (name == 'listMcpTools') {
      return 'Смотрю доступные MCP-инструменты';
    }
    if (name.startsWith('mcp__')) {
      final parts = name.split('__');
      final tool = parts.length >= 3 ? parts.sublist(2).join('__') : name;
      final rawServer = parts.length >= 2 ? parts[1] : 'mcp';
      final server = switch (rawServer) {
        'preset_dart_flutter_mcp' => 'Dart/Flutter',
        'preset_context7' => 'Context7',
        'preset_gitmcp_flutter' => 'Flutter Docs',
        'preset_gitmcp_dart' => 'Dart Docs',
        'preset_gitmcp_packages' => 'Packages',
        'preset_gitmcp_riverpod' => 'Riverpod',
        _ => rawServer,
      };
      return 'MCP · $server → $tool';
    }
    if (name == 'webSearch' || name == 'web_search') {
      final q = args?['query']?.toString().trim() ?? '';
      return q.isEmpty ? 'Ищу в интернете…' : 'Ищу в интернете: "$q"';
    }
    if (name == 'fetchWebPage') {
      final rawUrl = args?['url']?.toString().trim() ?? '';
      final uri = Uri.tryParse(rawUrl);
      final host = (uri != null && uri.host.isNotEmpty) ? uri.host : rawUrl;
      return host.isEmpty ? 'Загружаю веб-страницу…' : 'Читаю страницу: $host';
    }
    if (name == 'findSymbol') {
      final sym = (args?['query'] ?? args?['symbol'])?.toString().trim() ?? '';
      return sym.isEmpty ? 'Ищу символ…' : 'Ищу символ $sym';
    }
    if (name == 'findReferences') {
      final sym = (args?['symbol'] ?? args?['query'])?.toString().trim() ?? '';
      return sym.isEmpty ? 'Ищу ссылки…' : 'Ищу ссылки на $sym';
    }
    if (name == 'captureUiPreview') {
      final widget =
          (args?['name'] ?? args?['widgetName'] ?? args?['widgetExpression'])
              ?.toString()
              .trim() ??
          '';
      return widget.isEmpty ? 'Рендерю превью UI…' : 'Рендерю превью $widget…';
    }
    final path = (args?['filePath'] ?? args?['path'] ?? args?['pattern'])
        ?.toString();
    final target = path == null || path.isEmpty ? '' : ' $path';
    return switch (name) {
      'readFile' || 'readFilesBatch' => 'Читаю$target',
      'readOutput' => 'Дочитываю полный вывод',
      'writeFile' || 'editFile' || 'multiEditFile' => 'Правлю$target',
      'applyPatch' => 'Применяю патч…',
      'projectOverview' => 'Собираю паспорт проекта…',
      'importGraph' => 'Анализирую зависимости$target',
      'formatCode' => 'Форматирую код$target',
      'inspectPackage' =>
        'Изучаю пакет ${args?['packageName']?.toString() ?? ''}…'.trim(),
      'inspectImage' => 'Просматриваю изображение$target',
      'saveMemory' => 'Сохраняю правило в память…',
      'recallMemory' => 'Читаю память проекта…',
      'lspCodeActions' =>
        args?['applyIndex'] != null
            ? 'Применяю LSP Quick Fix$target'
            : 'Ищу LSP Quick Fix$target',
      'grepInFiles' || 'globSearchFiles' => 'Ищу$target',
      'listFiles' => 'Смотрю структуру$target',
      'runCommand' => 'Выполняю команду',
      'getLspDiagnostics' || 'verifyProject' => 'Проверяю диагностику',
      'checkEnvironment' => 'Проверяю окружение и SDK',
      'useSkill' => 'Загружаю скилл',
      'updatePlan' => 'Обновляю план',
      'searchTools' => 'Ищу инструменты',
      'delegateSubagent' =>
        'Подагент (${args?['role']?.toString() ?? 'research'})',
      'delegateWorktreeAgent' =>
        'Worktree-агент (${args?['name']?.toString() ?? 'worker'})…',
      'inspectAppLogs' => 'Читаю логи приложения (logcat)…',
      'captureDeviceScreen' => 'Снимаю скриншот экрана устройства…',
      'captureWebPreview' => 'Снимаю веб-превью…',
      'webInteract' => 'Провожу интерактивный Web QA…',
      'androidUiTree' => 'Читаю дерево Android UI…',
      'apkInspect' => 'Анализирую APK-сборку…',
      'generateAppIcons' => 'Генерирую иконки приложения…',
      'backupWorkspace' => 'Создаю ZIP-бэкап проекта…',
      'syncWebToAndroid' => 'Синхронизирую Web -> Android…',
      'semanticSearch' => 'Семантический поиск по коду…',
      'lspCallHierarchy' => 'Строю иерархию вызовов (LSP)…',
      'securityAudit' => 'Провожу DevSecOps-аудит…',
      'dependencyAudit' => 'Проверяю зависимости и SDK…',
      'sizeDiff' => 'Анализирую вес и ассеты…',
      'githubCi' => 'Запрашиваю GitHub CI (${args?['action'] ?? 'runs'})…',
      'backgroundProcess' =>
        'Фоновый процесс${args?['action'] != null ? ' (${args!['action']})' : ''}…',
      'hotReloadApp' =>
        args?['restart'] == true
            ? 'Выполняю Hot Restart…'
            : 'Выполняю Hot Reload…',
      _ => 'Выполняю $name',
    };
  }

  /// Programmatic, verified footer: real edited files + counts from the last
  /// diagnostics call (never taken from the model's own claims).
  String _buildVerifiedSummary(Set<String> edited, String? diagnostics) {
    if (edited.isEmpty && diagnostics == null) return '';
    final b = StringBuffer('\n\n---\n**Проверено IDE**');
    if (edited.isNotEmpty) {
      b.write('\n- Изменено файлов: ${edited.length} — ');
      b.write(edited.take(8).map((e) => '`$e`').join(', '));
      if (edited.length > 8) b.write(', …');
    }
    if (diagnostics != null) {
      int count(RegExp re) =>
          int.tryParse(re.firstMatch(diagnostics)?.group(1) ?? '') ?? -1;
      var errors = count(RegExp(r'(\d+)\s+error\(s\)'));
      var warnings = count(RegExp(r'(\d+)\s+warning\(s\)'));
      final totalIssues = count(RegExp(r'(\d+)\s+issues?\s+found'));
      if (errors < 0) {
        errors = RegExp(
          r'^\s*error\b',
          multiLine: true,
        ).allMatches(diagnostics).length;
      }
      if (warnings < 0) {
        warnings = RegExp(
          r'^\s*warning\b',
          multiLine: true,
        ).allMatches(diagnostics).length;
      }
      final infoIssues = totalIssues > (errors + warnings)
          ? totalIssues - errors - warnings
          : 0;
      if (infoIssues > 0) {
        b.write(
          '\n- Последняя диагностика: $errors ошибок, $warnings предупреждений, $infoIssues info/замечаний',
        );
      } else {
        b.write(
          '\n- Последняя диагностика: $errors ошибок, $warnings предупреждений',
        );
      }
    } else if (edited.isNotEmpty) {
      b.write('\n- Диагностика после правок не запускалась');
    }
    return b.toString();
  }

  /// Turns provider/socket failures into something the user can act on.
  static String _humanizeAgentError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('could not connect to host') ||
        lower.contains('connection refused') ||
        lower.contains('failed host lookup') ||
        lower.contains('socketexception') ||
        lower.contains('network is unreachable') ||
        lower.contains('connection reset')) {
      return '$message\n\nСервер модели недоступен. Проверьте Base URL '
          '(например http://127.0.0.1:11434/v1), что Ollama/сервер запущен, '
          'или выберите другую модель в шапке чата.';
    }
    if (lower.contains('401') ||
        lower.contains('unauthorized') ||
        lower.contains('invalid api key') ||
        lower.contains('incorrect api key')) {
      return '$message\n\nПохоже, API-ключ неверный или истёк. Откройте '
          '«Подключить API» и обновите ключ.';
    }
    if (lower.contains('support image input') ||
        lower.contains('does not support image') ||
        lower.contains('no endpoints found that support image') ||
        (lower.contains('404') && lower.contains('image'))) {
      return '$message\n\nВыбранная модель/маршрут не поддерживает отправку изображений '
          '(image input). Выберите модель с реальной поддержкой Vision '
          '(например, Gemini 2.5 Flash, Claude 3.5 Sonnet или локальную Vision GGUF / Gemma 4 E2B). '
          'Изображение автоматически убрано из кеша контекста — следующие текстовые сообщения будут работать.';
    }
    if (lower.contains('404') ||
        lower.contains('model not found') ||
        lower.contains('no such model')) {
      return '$message\n\nСервер не нашёл выбранную модель. Проверьте имя '
          'модели или выберите другую в шапке чата.';
    }
    if (lower.contains('safety screening') ||
        lower.contains('content safety')) {
      return '$message\n\nСервис проверки изображений/контента у провайдера '
          'временно недоступен (503). Скриншот уже сохранён в чате; для '
          'визуального анализа попробуйте повторить чуть позже или выбрать '
          'другую модель.';
    }
    if (lower.contains('sent nothing for')) {
      return '$message\n\nМодель слишком долго молчала во время генерации/размышления. '
          'Нажмите «Повторить» или выберите более быструю модель без длинного reasoning.';
    }
    if (lower.contains('api_key_invalid') ||
        lower.contains('api key not valid')) {
      return '$message\n\nНеверный API-ключ Google Gemini. Проверьте ключ в '
          '«Провайдеры» (AI Studio → Get API key) без лишних пробелов.';
    }
    if (lower.contains('user location is not supported') ||
        lower.contains('failed_precondition')) {
      return '$message\n\nGoogle Gemini ограничил доступ для текущего региона/IP. '
          'Включите VPN на поддерживаемый регион (ЕС/США) или выберите модель '
          'через OpenRouter.';
    }
    if (lower.contains('invalid_argument')) {
      return '$message\n\nGemini отклонил параметры запроса (HTTP 400). '
          'Повторите запрос (агент автоматически сбрасывает несовместимые поля) '
          'или проверьте доступность модели в окне «Лимиты Gemini».';
    }
    if (lower.contains('contextlimitexception') ||
        lower.contains('exceeding the maximum number of tokens')) {
      return '$message\n\nПревышен лимит контекста локальной модели. '
          'Нажмите «Сжать», создайте новый чат или переключитесь на режим Ask / более короткий промпт.';
    }
    if (!lower.contains('litert-lm') &&
        !lower.contains('contextlimitexception') &&
        (lower.contains('resource_exhausted') ||
            lower.contains('quota exceeded'))) {
      return '$message\n\nИсчерпана квота Gemini (429 RESOURCE_EXHAUSTED). '
          'Нажмите на чип «RPM» / «429» в панели контекста, чтобы увидеть '
          'таймер сброса и переключиться на другую доступную модель.';
    }
    if (lower.contains('429') ||
        lower.contains('rate limit') ||
        lower.contains('rate-limited') ||
        lower.contains('provider returned error')) {
      return '$message\n\nМодель временно перегружена или лимит исчерпан. '
          'Выберите другую модель в шапке чата (лучше не free) или добавьте '
          'свой ключ провайдера.';
    }
    if (lower.contains('param incorrect') ||
        lower.contains('reasoning_content')) {
      return '$message\n\nMiMo в режиме мышления требует вернуть прошлые '
          'размышления вместе с вызовами инструментов. Повторите сообщение: '
          'клиент теперь отправляет их сам. Если ошибка останется, поставьте '
          'мышление «Выкл».';
    }
    return message;
  }

  void _appendErrorTurn(String request, String errorText) {
    final turn = RoxumConversationTurn(
      id: const Uuid().v4(),
      userRequest: request,
      aiResponse: errorText,
      isError: true,
      timestamp: DateTime.now(),
    );
    _updateCurrentSession(turns: [...state.currentSession.turns, turn]);
  }

  void _updateTurn(
    String turnId,
    RoxumConversationTurn Function(RoxumConversationTurn) transform, {
    bool immediatePersist = false,
  }) {
    final current = state.currentSession;
    final nextTurns = current.turns
        .map((t) => t.id == turnId ? transform(t) : t)
        .toList();
    _updateCurrentSession(turns: nextTurns, immediatePersist: immediatePersist);
  }

  void _updateCurrentSession({
    String? title,
    List<RoxumConversationTurn>? turns,
    bool immediatePersist = true,
  }) {
    final nextSessions = state.sessions.map((s) {
      if (s.id != state.currentSessionId) return s;
      return s.copyWith(
        title: title ?? s.title,
        turns: turns ?? s.turns,
        updatedAt: DateTime.now(),
      );
    }).toList();
    state = state.copyWith(sessions: nextSessions);
    _markSessionDirty(state.currentSessionId);
    if (immediatePersist) {
      unawaited(_persistSessions());
    } else {
      _schedulePersistSessions();
    }
  }

  AIProvider _buildPocketStrikeProvider(RoxumModelOption model) {
    if (model.method == RoxumToolCallingMethod.localGguf) {
      final rawId = model.id.startsWith('local-gguf:')
          ? model.id.substring('local-gguf:'.length)
          : model.id;
      final saved = ref
          .read(localModelStoreProvider)
          .models
          .where((m) => m.id == rawId || m.effectiveFilePath == model.url)
          .firstOrNull;
      if (saved != null) {
        return LocalAIProvider(activeModel: saved);
      }
    }
    return buildProviderForModel(model);
  }

  Future<List<ps.AgentTool>> _buildPocketStrikeTools({
    required String workspace,
    required RoxumModelOption model,
    required Map<String, RoxumPendingEdit> pendingCopy,
    required void Function(Map<String, RoxumPendingEdit>) onPendingEditsChanged,
    bool readOnlyOnly = false,
    void Function(String line)? onCommandLine,
    bool Function()? isCancelled,

    /// Live progress lines from subagents (delegateSubagent /
    /// delegateWorktreeAgent): tool calls the subagent is making right now,
    /// forwarded to the running tool-call record so the user can watch what
    /// the subagent does instead of staring at a frozen "launched" row.
    void Function(String toolName, String line)? onSubagentProgress,
  }) async {
    final agenticRunner = RoxumAgenticTools(
      ref,
      pendingEdits: pendingCopy,
      onPendingEditsChanged: onPendingEditsChanged,
      onCommandLine: onCommandLine,
      isCancelled: isCancelled,
      maxReadOutputChars: _toolOutputCapChars(model),
    );
    final openAiSpecs = RoxumAgenticTools.buildOpenAiTools(
      state.toolSelections,
    );
    final tools = <ps.AgentTool>[];
    final seenNames = <String>{};
    const planBlockedTools = {
      'runCommand',
      'verifyProject',
      'captureUiPreview',
    };

    final isLocalModel =
        model.method == RoxumToolCallingMethod.localGguf || model.isLocalModel;
    const localCoreTools = {
      'readFile',
      'writeFile',
      'editFile',
      'listFiles',
      'grepInFiles',
      'runCommand',
    };
    for (final spec in openAiSpecs) {
      final fn = spec['function'];
      if (fn is! Map) continue;
      final name = fn['name']?.toString() ?? '';
      if (name.isEmpty) continue;
      if (isLocalModel && !localCoreTools.contains(name)) continue;
      final isDestructive = isAgenticWriteTool(name) || name == 'runCommand';
      if (readOnlyOnly && (isDestructive || planBlockedTools.contains(name))) {
        continue;
      }
      if (!seenNames.add(name)) continue;
      final description = fn['description']?.toString() ?? '';
      final rawParams = fn['parameters'];
      final schema = rawParams is Map
          ? Map<String, dynamic>.from(rawParams)
          : const <String, dynamic>{
              'type': 'object',
              'properties': <String, dynamic>{},
            };
      tools.add(
        ps.AgentTool(
          name: name,
          description: description,
          inputSchema: schema,
          risk: isDestructive ? ps.ToolRisk.destructive : ps.ToolRisk.safe,
          run: (args) async {
            final res = await agenticRunner.execute(name, args);
            if (!res.success && !res.output.trimLeft().startsWith('Error')) {
              return 'Error: ${res.output}';
            }
            return res.output;
          },
        ),
      );
    }

    // Isolated subagent tool (research / reviewer / tester) so large codebase
    // exploration or test audits do not pollute the main agent's context.
    // Supports parallel invocations in one step (since risk is safe) and
    // routes helper tasks via SmartModelRouter (auto or user-chosen model).
    if (seenNames.add('delegateSubagent')) {
      const readOnlyNames = {
        'readFile',
        'readFilesBatch',
        'listFiles',
        'globSearchFiles',
        'grepInFiles',
        'codeOutline',
        'findSymbol',
        'findReferences',
        'getLspDiagnostics',
        'checkEnvironment',
        'gitStatus',
        'gitDiff',
        'gitLog',
      };
      final readOnlyTools = tools
          .where((t) => readOnlyNames.contains(t.name))
          .toList(growable: false);
      final testerTools = tools
          .where(
            (t) => readOnlyNames.contains(t.name) || t.name == 'verifyProject',
          )
          .toList(growable: false);
      const qaAuditExtraNames = {
        'webInteract',
        'captureWebPreview',
        'captureDeviceScreen',
        'androidUiTree',
        'apkInspect',
        'securityAudit',
        'dependencyAudit',
        'sizeDiff',
        'semanticSearch',
        'githubCi',
        'verifyProject',
      };
      final qaAuditTools = [
        for (final t in tools)
          if (readOnlyNames.contains(t.name) ||
              qaAuditExtraNames.contains(t.name))
            t,
      ];
      tools.add(
        ps.AgentTool(
          name: 'delegateSubagent',
          description:
              'Runs an isolated subagent ("research", "reviewer", "tester", "qa", or "audit") '
              'in a separate context window to explore files, search symbols, '
              'audit code/diffs/security/APK, or run interactive Web/test verification '
              'and return a concise structured report. Fast/economical models are '
              'automatically routed for research/tester/qa/audit roles.',
          inputSchema: const {
            'type': 'object',
            'properties': {
              'role': {
                'type': 'string',
                'enum': ['research', 'reviewer', 'tester', 'qa', 'audit'],
                'description': 'Subagent role: "research" (exploration), "reviewer" (code/diff review), "tester" (analyze/tests), "qa" (webInteract/UI/APK verification), or "audit" (securityAudit/dependencyAudit/sizeDiff).',
              },
              'task': {
                'type': 'string',
                'description': 'Specific task and what exact findings/file paths/lines to return.',
              },
            },
            'required': ['task'],
          },
          risk: ps.ToolRisk.safe,
          run: (args) async {
            final role = args['role']?.toString().trim().isNotEmpty == true
                ? args['role'].toString().trim()
                : 'research';
            final task = args['task']?.toString().trim() ?? '';
            if (task.isEmpty) {
              return 'Error: delegateSubagent requires a non-empty `task`.';
            }
            final allAvailable = availableModels(ref.read(settingsProvider));
            final subModel = SmartModelRouter.pickForSubagent(
              primary: model,
              available: allAvailable,
              role: role,
              preferredModelId: state.subagentModelId,
            );
            final subPrompt = switch (role) {
              'reviewer' =>
                'You are a focused read-only Code Reviewer subagent inside '
                    'QuantumIDE (workspace: $workspace). Inspect diffs, code, '
                    'and diagnostics using read-only tools. Report concrete '
                    'bugs, edge cases, and exact file:line references concisely.',
              'tester' =>
                'You are a focused QA & Testing subagent inside QuantumIDE '
                    '(workspace: $workspace). Run `verifyProject` / `getLspDiagnostics`, '
                    'inspect existing tests and target code, and return exact '
                    'failure traces, missing edge cases, and ready-to-add test specs.',
              'qa' =>
                'You are an interactive Web & Mobile QA subagent inside QuantumIDE '
                    '(workspace: $workspace). Use `webInteract`, `captureWebPreview`, '
                    '`androidUiTree`, `apkInspect`, and `verifyProject` to test flows, '
                    'check DOM/console errors, and report concrete visual/runtime bugs.',
              'audit' =>
                'You are a DevSecOps & Performance Audit subagent inside QuantumIDE '
                    '(workspace: $workspace). Use `securityAudit`, `dependencyAudit`, '
                    '`sizeDiff`, and `apkInspect` to report critical security, signing, '
                    'outdated SDK, and bloat findings with exact file:line citations.',
              _ =>
                'You are a focused read-only Codebase Research subagent '
                    'inside QuantumIDE (workspace: $workspace). Use parallel '
                    'read-only tools (`findSymbol`, `findReferences`, `readFilesBatch`, '
                    '`grepInFiles`) to explore files and symbols, then return '
                    'a concise structured report with exact file paths and line numbers.',
            };
            final subTools = switch (role) {
              'tester' => testerTools,
              'qa' || 'audit' => qaAuditTools,
              _ => readOnlyTools,
            };
            final subProvider = _buildPocketStrikeProvider(subModel);
            final subBuffer = StringBuffer();
            final subLog = StringBuffer();
            void logSubagent(String line) {
              if (subLog.length < 6000) subLog.writeln(line);
              onSubagentProgress?.call('delegateSubagent', line);
            }

            String? subError;
            await for (final ev
                in AgentEngine(
                  maxSteps: 30,
                  maxContextChars: _contextBudgetChars(subModel),
                  maxToolOutputChars: _toolOutputCapChars(subModel),
                  preserveCacheUntilBudget: true,
                ).run(
                  provider: subProvider,
                  history: [
                    ChatMessage(
                      id: 'sub_sys',
                      role: MessageRole.system,
                      content: subPrompt,
                    ),
                    ChatMessage(
                      id: 'sub_usr',
                      role: MessageRole.user,
                      content: task,
                    ),
                  ],
                  model: subModel.model,
                  params: GenerationParams(
                    systemPrompt: subPrompt,
                    reasoningEffort: effortForModel(subModel),
                  ),
                  tools: subTools,
                  supportsVision: subModel.supportsVision,
                  policy: ps.ConfirmationPolicy.autonomous,
                  cancelToken: _activeCancelToken,
                  requestConfirmation: (tool, call) async =>
                      ConfirmResult.allow,
                )) {
              if (ev is AgentAssistantMessageEvent &&
                  ev.message.content.trim().isNotEmpty) {
                subBuffer
                  ..clear()
                  ..write(ev.message.content.trim());
              } else if (ev is AgentToolCallStartedEvent) {
                logSubagent('→ ${ev.call.name}');
              } else if (ev is AgentToolCallCompletedEvent) {
                logSubagent(
                  '${ev.isError ? '✗' : '✓'} ${ev.call.name}${ev.isError ? ' (ошибка)' : ''}',
                );
              } else if (ev is AgentStatusEvent && ev.status.isNotEmpty) {
                logSubagent(ev.status);
              } else if (ev is AgentRunErrorEvent) {
                subError = ev.message;
              }
            }
            if (subBuffer.isNotEmpty) {
              final modelTag = subModel.id == model.id
                  ? ''
                  : ' · ${subModel.name}';
              final logTail = subLog.toString().trim();
              return '[Subagent:$role$modelTag report]\n$subBuffer'
                  '${logTail.isEmpty ? '' : '\n\n--- Ход субагента ---\n$logTail'}';
            }
            if (subError != null) {
              return 'Error: subagent "$role" failed: $subError';
            }
            return '[Subagent:$role] Completed with no output.';
          },
        ),
      );
    }

    // Live internet access tools (enabled by default; toggleable via the
    // composer globe button or the tools sheet).
    final appSettings = ref.read(settingsProvider);
    final searchApiCfg = SearchApiConfig(
      provider: appSettings.webSearchProvider,
      apiKey: appSettings.webSearchApiKey,
    );
    if ((state.toolSelections['webSearch'] ?? true) &&
        seenNames.add('webSearch')) {
      tools.add(WebAgentTools.webSearch(searchApi: searchApiCfg));
    }
    if ((state.toolSelections['fetchWebPage'] ?? true) &&
        seenNames.add('fetchWebPage')) {
      tools.add(WebAgentTools.fetchWebPage());
    }
    if ((state.toolSelections['fetchLlmsDocs'] ?? true) &&
        seenNames.add('fetchLlmsDocs')) {
      tools.add(WebAgentTools.fetchLlmsDocs());
    }

    // Keep only non-overlapping safe utilities; file/search/terminal tools
    // are already provided by RoxumAgenticTools with diff & LSP integration.
    for (final builtIn in [
      BuiltInTools.currentTime(),
      BuiltInTools.calculator(),
    ]) {
      if (seenNames.add(builtIn.name)) {
        tools.add(builtIn);
      }
    }

    // Long-term memory (Hermes) + scheduled tasks: previously only wired
    // into the legacy chat path, so the main Roxum agent could not remember
    // facts or schedule work. They do not overlap RoxumAgenticTools.
    for (final extra in [
      ...ref.read(hermesMemoryProvider.notifier).buildTools(),
      ...ref.read(cronTaskProvider.notifier).buildTools(),
    ]) {
      if (seenNames.add(extra.name)) {
        tools.add(extra);
      }
    }

    final mcpNotifier = ref.read(mcpConnectionsProvider.notifier);
    final enabledServers =
        ref.read(mcpServersProvider).value ??
        await ref.read(appDatabaseProvider).mcpServersDao.getEnabled();
    final enabledIds = enabledServers
        .where((server) => server.enabled)
        .map((server) => server.id)
        .toSet();
    if (enabledIds.isNotEmpty) {
      final currentConns = ref.read(mcpConnectionsProvider);
      final serversToConnect = enabledServers.where((server) {
        final conn = currentConns[server.id];
        return conn?.status != McpStatus.connected;
      });
      await Future.wait([
        for (final server in serversToConnect)
          mcpNotifier.manager.ensureConnected(server),
      ]);
    }
    final attachedMcpTools = mcpNotifier.manager.toolsForServers(enabledIds);
    tools.addAll(attachedMcpTools);
    if (enabledIds.isNotEmpty) {
      final attachedServers = attachedMcpTools
          .map((t) => t.mcpServerId)
          .whereType<String>()
          .toSet();
      TalkerService.info(
        '[Roxum] MCP attached: ${attachedServers.length}/${enabledIds.length} '
        'servers connected, ${attachedMcpTools.length} tools available',
      );
    }

    // Do not make the model guess MCP tool names or JSON schemas. This
    // read-only inventory tool is built from the live connection manager and
    // gives the model an authoritative answer for questions such as
    // "show available MCP tools".
    if (seenNames.add('listMcpTools')) {
      tools.add(
        ps.AgentTool(
          name: 'listMcpTools',
          description:
              'Lists configured MCP servers, their live connection status, '
              'and every tool discovered from each server. Always call this '
              'for questions about available MCP tools; never guess tool names.',
          inputSchema: const {
            'type': 'object',
            'properties': <String, dynamic>{},
          },
          risk: ps.ToolRisk.safe,
          run: (_) async {
            final connections = mcpNotifier.manager.connections;
            if (enabledServers.isEmpty) {
              return 'No MCP servers are configured in QuantumIDE.';
            }

            final lines = <String>[
              'MCP inventory (live QuantumIDE connection state):',
            ];
            for (final server in enabledServers) {
              final connection = connections[server.id];
              final status = connection?.status.name ?? 'not_connected';
              lines.add('- ${server.name} [${server.id}] — $status');
              final error = connection?.errorMessage;
              if (error != null && error.trim().isNotEmpty) {
                lines.add('  error: $error');
              }
              final List<ps.AgentTool> serverTools =
                  connection?.tools ?? const <ps.AgentTool>[];
              if (serverTools.isEmpty) {
                lines.add('  tools: (none discovered)');
              } else {
                lines.add('  tools (${serverTools.length}):');
                for (final tool in serverTools) {
                  lines.add('    - ${tool.name}: ${tool.description}');
                }
              }
            }
            return lines.join('\n');
          },
        ),
      );
    }
    return tools;
  }
}

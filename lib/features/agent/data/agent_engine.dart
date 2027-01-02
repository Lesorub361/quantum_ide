import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart' show CancelToken;
import 'package:quantum_agent/quantum_agent.dart' as qa;
import 'package:uuid/uuid.dart';

import '../../../core/models/chat_models.dart';
import '../../../shared/widgets/confirm_action_sheet.dart';
import '../../providers/domain/ai_provider.dart';
import '../../providers/domain/provider_types.dart';
import '../domain/agent_event.dart';
import '../domain/agent_tool.dart';
import 'inline_tool_calls.dart';

/// A backup model the engine may switch to when the primary is rate-limited,
/// overloaded, filtered or otherwise unavailable (see [qa.FallbackLlmProvider]).
class FallbackModel {
  const FallbackModel({
    required this.provider,
    required this.model,
    this.label,
  });

  final AIProvider provider;
  final String model;
  final String? label;
}

/// ReAct agent engine backed by the pure-Dart `quantum_agent` core.
///
/// Provides stagnation-aware loop guards, repeated-error detection,
/// token/time/step budgets, large-output paging (`readOutput`), lifecycle
/// hooks, multimodal visual self-check injection, and factual context
/// compaction while streaming UI-friendly [AgentEvent]s.
class AgentEngine {
  AgentEngine({
    this.maxSteps = 30,
    this.finishBudgetSteps = 0,
    this.maxContextChars = 100000,
    this.maxToolOutputChars = 8000,
    this.maxTokens,
    this.maxDuration,
    this.hooks,
    this.preserveCacheUntilBudget = false,
    this.inactivityTimeout = const Duration(seconds: 90),
  });

  /// Optional safety net on model round-trips (`null` or `<= 0` = unlimited).
  /// Stagnation guardrails and user cancellation always remain active.
  final int? maxSteps;

  /// Extra steps granted only when [hasPendingFixes] returns true at [maxSteps].
  final int finishBudgetSteps;
  final int maxContextChars;
  final int maxToolOutputChars;
  final Duration inactivityTimeout;

  /// Cumulative prompt+completion tokens allowed for one run (null = no cap).
  final int? maxTokens;
  final Duration? maxDuration;

  /// Optional lifecycle hooks (PreToolUse / PostToolUse / OnStop).
  final qa.AgentHooks? hooks;

  /// Keep message prefixes untouched until history exceeds 65% of
  /// [maxContextChars], preserving provider KV prompt caching.
  final bool preserveCacheUntilBudget;

  static const _uuid = Uuid();
  static final _uiPreviewRe = RegExp(r'\[UI_PREVIEW_FILE:([^\]]+)\]');

  Stream<AgentEvent> run({
    required AIProvider provider,
    required List<ChatMessage> history,
    required String model,
    required GenerationParams params,
    required List<AgentTool> tools,
    List<AgentTool> deferredTools = const [],
    bool enableToolSearch = false,
    bool supportsVision = false,
    Future<String?> Function()? beforeFinish,
    bool Function()? hasPendingFixes,
    bool enablePhaseFsm = true,
    bool bugfixMode = false,
    required ConfirmationPolicy policy,
    required Future<ConfirmResult> Function(AgentTool tool, ToolCallInfo call)
    requestConfirmation,
    Set<String> sessionApproved = const {},
    Set<String> forceConfirm = const {},
    List<qa.Tool> extraCoreTools = const [],
    List<qa.Tool> extraDeferredTools = const [],
    List<FallbackModel> fallbackModels = const [],
    void Function(String from, String to, String reason)? onModelSwitch,
    CancelToken? cancelToken,
  }) async* {
    final coreCancel = qa.CancelToken();
    if (cancelToken?.isCancelled ?? false) coreCancel.cancel();
    unawaited(cancelToken?.whenCancel.then((_) => coreCancel.cancel()));

    final permissions = qa.PermissionPolicy(
      mode: policy == ConfirmationPolicy.autonomous
          ? qa.PermissionMode.autonomous
          : qa.PermissionMode.ask,
      alwaysConfirm: forceConfirm,
    );
    for (final name in sessionApproved) {
      permissions.approveForSession(name);
    }

    final hasAnyTools =
        tools.isNotEmpty ||
        deferredTools.isNotEmpty ||
        extraCoreTools.isNotEmpty ||
        extraDeferredTools.isNotEmpty;
    final qa.LlmProvider coreProvider = fallbackModels.isEmpty
        ? AppProviderAdapter(provider, params, cancelToken)
        : qa.FallbackLlmProvider(
            [
              qa.FallbackTarget(
                model: model,
                provider: AppProviderAdapter(provider, params, cancelToken),
              ),
              for (final f in fallbackModels)
                qa.FallbackTarget(
                  model: f.model,
                  label: f.label,
                  provider: AppProviderAdapter(f.provider, params, cancelToken),
                ),
            ],
            onSwitch: onModelSwitch == null
                ? null
                : (from, to, reason) =>
                      onModelSwitch(from.displayName, to.displayName, reason),
          );
    final loop = qa.AgentLoop(
      provider: coreProvider,
      model: model,
      tools: [
        for (final t in tools) AppToolAdapter(t),
        ...extraCoreTools,
        if (hasAnyTools) const qa.ReadOutputTool(),
      ],
      deferredTools: [
        for (final t in deferredTools) AppToolAdapter(t),
        ...extraDeferredTools,
      ],
      permissions: permissions,
      context: qa.ContextManager(
        maxChars: maxContextChars,
        preserveCacheUntilBudget: preserveCacheUntilBudget,
      ),
      budget: qa.Budget(
        maxSteps: maxSteps,
        maxTokens: maxTokens,
        maxDuration: maxDuration,
        finishBudgetSteps: finishBudgetSteps,
      ),
      outputStore: qa.InMemoryOutputStore(),
      maxToolOutputChars: maxToolOutputChars,
      inactivityTimeout: inactivityTimeout,
      hooks: hooks,
      followUpMessages: supportsVision
          ? (call, outcome) => _buildVisualFollowUps(call, outcome)
          : null,
      stripVisualFollowUps: supportsVision
          ? stripSyntheticVisualFollowUps
          : null,
      beforeFinish: beforeFinish,
      hasPendingFixes: hasPendingFixes,
      enablePhaseFsm: enablePhaseFsm,
      bugfixMode: bugfixMode,
      reasoningEffort: params.reasoningEffort,
      confirm: (tool, call) async {
        final app = tool is AppToolAdapter
            ? tool.tool
            : AgentTool(
                name: tool.spec.name,
                description: tool.spec.description,
                inputSchema: Map<String, dynamic>.from(tool.spec.parameters),
                risk: switch (tool.risk) {
                  qa.ToolRisk.read => ToolRisk.safe,
                  qa.ToolRisk.network => ToolRisk.external,
                  qa.ToolRisk.write || qa.ToolRisk.exec => ToolRisk.destructive,
                },
                run: (_) async => '',
              );
        final result = await requestConfirmation(app, _toInfo(call));
        return switch (result) {
          ConfirmResult.allow => qa.Decision.allow,
          ConfirmResult.allowAlways => qa.Decision.allowAlways,
          ConfirmResult.deny => qa.Decision.deny,
        };
      },
    );
    if (enableToolSearch ||
        deferredTools.isNotEmpty ||
        extraDeferredTools.isNotEmpty) {
      loop.registerTool(
        qa.ToolSearchTool(
          () => loop.allToolSpecs,
          onActivated: loop.activateDeferredTools,
        ),
      );
    }

    yield AgentRunStartedEvent(maxSteps ?? 0);

    final infos = <String, ToolCallInfo>{};
    ToolCallInfo infoFor(qa.ToolCall c) =>
        infos.putIfAbsent(c.id, () => _toInfo(c));
    var lastStep = 0;
    var cancelled = false;
    List<ChatMessage> finalMessages = const [];

    await for (final ev in loop.run([
      for (final m in history) _toCore(m),
    ], cancel: coreCancel)) {
      switch (ev) {
        case qa.StepStarted(:final step):
          lastStep = step;
          yield AgentStepStartedEvent(step);
        case qa.StatusEvent(:final text):
          yield AgentStatusEvent(text);
        case qa.SynthesisStarted(:final reason):
          if (reason == qa.FinishReason.budgetExhausted) {
            yield AgentBudgetExhaustedEvent(maxSteps ?? 0);
          } else {
            yield AgentStepStartedEvent(lastStep + 1);
            yield const AgentStatusEvent(
              'Агент зациклился — подвожу итог без инструментов…',
            );
          }
        case qa.TextChunk(:final text):
          yield AgentTextDeltaEvent(text);
        case qa.ReasoningChunk(:final text):
          yield AgentReasoningDeltaEvent(text);
        case qa.UsageUpdated(:final usage):
          yield AgentUsageEvent(
            UsageInfo(
              promptTokens: usage.promptTokens,
              completionTokens: usage.completionTokens,
              reasoningTokens: usage.reasoningTokens > 0
                  ? usage.reasoningTokens
                  : null,
              cachedTokens: usage.cachedTokens > 0 ? usage.cachedTokens : null,
              costUsd: usage.costUsd > 0 ? usage.costUsd : null,
            ),
          );
        case qa.MessageAdded(:final message):
          if (message.role == qa.Role.assistant &&
              message.toolCalls.isEmpty &&
              message.content.trim().isNotEmpty) {
            yield AgentAssistantMessageEvent(_toApp(message));
          }
        case qa.ToolStarted(:final call):
          yield AgentToolCallStartedEvent(infoFor(call));
        case qa.ToolCompleted(:final call, :final outcome):
          final hint = outcome.hint;
          yield AgentToolCallCompletedEvent(
            infoFor(call),
            hint == null ? outcome.output : '${outcome.output}\n[hint] $hint',
            outcome.isError,
          );
        case qa.ToolDenied(:final call):
          yield AgentToolCallDeniedEvent(infoFor(call));
        case qa.GuardNotice(:final kind):
          yield AgentStatusEvent(switch (kind) {
            'nudge' => 'Поиск не даёт результата — предлагаю сменить подход…',
            'block' => 'Повторный вызов заблокирован — меняю подход…',
            _ => 'Агент застрял — подвожу итог…',
          });
        case qa.AgentFinished(:final reason, :final error, :final messages):
          if (reason == qa.FinishReason.error) {
            yield AgentRunErrorEvent(error ?? 'Unknown agent error');
          }
          cancelled = reason == qa.FinishReason.cancelled;
          if (messages.isNotEmpty) {
            finalMessages = [for (final m in messages) _toApp(m)];
          }
      }
    }
    yield AgentRunFinishedEvent(cancelled, finalMessages: finalMessages);
  }

  /// Injects a multimodal visual self-check user message when a tool (such as
  /// `captureUiPreview`) rendered a UI screenshot to disk and the active model
  /// supports vision.
  static List<qa.Message> _buildVisualFollowUps(
    qa.ToolCall call,
    qa.ToolOutcome outcome,
  ) {
    if (outcome.isError) return const [];
    final match = _uiPreviewRe.firstMatch(outcome.output);
    if (match == null) return const [];
    final path = match.group(1)?.trim();
    if (path == null || path.isEmpty) return const [];
    try {
      final file = File(path);
      if (!file.existsSync()) return const [];
      final bytes = file.readAsBytesSync();
      if (bytes.isEmpty || bytes.length > 4 * 1024 * 1024) return const [];
      final ext = path.toLowerCase();
      final mime = ext.endsWith('.jpg') || ext.endsWith('.jpeg')
          ? 'image/jpeg'
          : ext.endsWith('.webp')
          ? 'image/webp'
          : 'image/png';
      final dataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
      final hasDomAudit = outcome.output.contains('[DOM Layout Audit');
      final prompt =
          '[Visual self-check — rendered UI preview]\n'
          'Inspect this rendered screenshot critically as a strict QA designer:\n'
          '1. Is the primary hero / main heading (`<h1>`, value proposition, CTA/UI) actually visible in the top screen, or is it pushed off-screen or hidden?\n'
          '2. Are there giant unstyled decorative/icon images, duplicate logos, broken CSS blocks, text overlaps, clipping, or horizontal overflow?\n'
          '3. NEVER rationalize broken or giant unstyled elements as "intentional decorative design" — treat them as CRITICAL BUGS and inspect/fix the HTML & CSS immediately.${hasDomAudit ? '\n4. Cross-check EVERY issue listed in `[DOM Layout Audit]` above against the image and fix every reported CSS/DOM/console bug right now.' : ''}';
      final appMsg = ChatMessage(
        id: _uuid.v4(),
        role: MessageRole.user,
        content: prompt,
        imageDataUrls: [dataUrl],
        createdAt: DateTime.now(),
      );
      return [qa.Message.user(prompt, meta: appMsg)];
    } catch (_) {
      return const [];
    }
  }

  /// Strips base64 image payloads from synthetic `[Visual self-check ...]`
  /// follow-up messages while preserving genuine user-uploaded images.
  /// Returns `true` if at least one synthetic visual message was downgraded
  /// to text-only so the loop can retry without vision screening.
  static bool stripSyntheticVisualFollowUps(List<qa.Message> messages) {
    var stripped = false;
    const fallbackText =
        '[Visual self-check image omitted: provider vision/safety screening '
        'is temporarily unavailable. The screenshot was still saved and shown '
        'to the user — rely on the tool output and [DOM Layout Audit] above '
        'to report results cleanly without failing.]';
    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      if (m.role != qa.Role.user) continue;
      final meta = m.meta;
      if (meta is ChatMessage &&
          meta.imageDataUrls.isNotEmpty &&
          meta.content.startsWith('[Visual self-check')) {
        final textOnly = ChatMessage(
          id: meta.id,
          role: MessageRole.user,
          content: fallbackText,
          createdAt: meta.createdAt,
        );
        messages[i] = qa.Message.user(fallbackText, meta: textOnly);
        stripped = true;
      }
    }
    return stripped;
  }

  // ---- conversions ---------------------------------------------------

  static ToolCallInfo _toInfo(qa.ToolCall c) => ToolCallInfo(
    id: c.id,
    name: c.name,
    argumentsJson: jsonEncode(c.arguments),
    thoughtSignature: c.thoughtSignature,
  );

  static qa.ToolCall _toCoreCall(ToolCallInfo c) {
    final raw = c.argumentsJson.trim();
    if (raw.isEmpty) {
      return qa.ToolCall(
        id: c.id,
        name: c.name,
        thoughtSignature: c.thoughtSignature,
      );
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return qa.ToolCall(
          id: c.id,
          name: c.name,
          arguments: decoded.map((k, v) => MapEntry(k.toString(), v)),
          thoughtSignature: c.thoughtSignature,
        );
      }
      return qa.ToolCall(
        id: c.id,
        name: c.name,
        parseError: 'arguments must be a JSON object',
        thoughtSignature: c.thoughtSignature,
      );
    } catch (e) {
      return qa.ToolCall(
        id: c.id,
        name: c.name,
        parseError: '$e',
        thoughtSignature: c.thoughtSignature,
      );
    }
  }

  static qa.Message _toCore(ChatMessage m) => switch (m.role) {
    MessageRole.system => qa.Message.system(m.content),
    // Keep the original: it carries attached images.
    MessageRole.user => qa.Message.user(m.content, meta: m),
    MessageRole.assistant => qa.Message.assistant(
      m.content,
      toolCalls: [for (final c in m.toolCalls) _toCoreCall(c)],
      reasoning: m.reasoningContent,
    ),
    MessageRole.tool => qa.Message.tool(
      toolCallId: m.toolCallId ?? '',
      toolName: m.toolName ?? 'tool',
      content: m.content,
    ),
  };

  static ChatMessage _toApp(qa.Message m) {
    final meta = m.meta;
    if (m.role == qa.Role.user && meta is ChatMessage) return meta;
    return ChatMessage(
      id: _uuid.v4(),
      role: switch (m.role) {
        qa.Role.system => MessageRole.system,
        qa.Role.user => MessageRole.user,
        qa.Role.assistant => MessageRole.assistant,
        qa.Role.tool => MessageRole.tool,
      },
      content: m.content,
      toolCalls: [for (final c in m.toolCalls) _toInfo(c)],
      toolCallId: m.toolCallId,
      toolName: m.toolName,
      reasoningContent: m.reasoning,
      createdAt: DateTime.now(),
    );
  }
}

/// Exposes an app [AIProvider] to the core loop.
class AppProviderAdapter implements qa.LlmProvider {
  AppProviderAdapter(this.provider, this.params, this.cancelToken);

  final AIProvider provider;
  final GenerationParams params;
  final CancelToken? cancelToken;

  @override
  Stream<qa.StreamEvent> stream(
    qa.ChatRequest request, {
    qa.CancelToken? cancel,
  }) async* {
    final raw = StringBuffer();
    final native = <ToolCallInfo>[];
    String? finishReason;

    final stream = provider.streamMessage(
      ChatRequest(
        messages: [
          for (final m in request.messages) AgentEngine._toApp(m),
        ],
        model: request.model,
        params: params.copyWith(reasoningEffort: request.reasoningEffort),
        tools: [
          for (final t in request.tools)
            ProviderToolSpec(
              name: t.name,
              description: t.description,
              parameters: Map<String, dynamic>.from(t.parameters),
            ),
        ],
        cancelToken: cancelToken,
      ),
    );

    await for (final ev in stream) {
      switch (ev) {
        case TextDeltaEvent(:final text):
          raw.write(text);
          yield qa.TextDelta(text);
        case ReasoningDeltaEvent(:final text):
          yield qa.ReasoningDelta(text);
        case SpeedMetricsEvent():
          break;
        case ToolCallsEvent(:final calls):
          native.addAll(calls);
        case UsageEvent(:final usage):
          yield qa.UsageEvent(
            qa.Usage(
              promptTokens: usage.promptTokens ?? 0,
              completionTokens: usage.completionTokens ?? 0,
              reasoningTokens: usage.reasoningTokens ?? 0,
              cachedTokens: usage.cachedTokens ?? 0,
              costUsd: usage.costUsd ?? 0.0,
            ),
          );
        case StreamDoneEvent(finishReason: final reason):
          finishReason = reason;
        case StreamErrorEvent(:final message):
          yield qa.StreamError(message);
          return;
      }
    }

    // Weak models write tool calls into the answer text; recover them and
    // strip the markup from the stored message.
    final calls = [...native];
    if (request.tools.isNotEmpty) {
      final inline = InlineToolCalls.parse(raw.toString());
      if (inline.calls.isNotEmpty) {
        final seen = calls.map(InlineToolCalls.signature).toSet();
        for (final c in inline.calls) {
          if (seen.add(InlineToolCalls.signature(c))) calls.add(c);
        }
        yield qa.TextReplace(inline.visibleText);
      }
    }
    if (calls.isNotEmpty) {
      yield qa.ToolCallsEvent([
        for (final c in calls) AgentEngine._toCoreCall(c),
      ]);
    }
    yield qa.StreamDone(finishReason: finishReason);
  }
}

/// Exposes an app [AgentTool] to the core loop.
class AppToolAdapter extends qa.Tool {
  const AppToolAdapter(this.tool);

  final AgentTool tool;

  static final _explore = RegExp(
    r'^(read|grep|search|glob|list(?!Mcp)|find|ls|cat|tree|outline|get_?file|'
    r'web_?search|fetch_?web_?page|fetch_?llms_?docs|docs_?lookup)',
    caseSensitive: false,
  );
  static final _commandTool = RegExp(
    r'^(runCommand|run_command|bash|shell|execute)',
    caseSensitive: false,
  );

  @override
  qa.ToolSpec get spec => qa.ToolSpec(
    name: tool.name,
    description: tool.description,
    parameters: Map<String, Object?>.from(tool.inputSchema),
  );

  @override
  qa.ToolRisk get risk => switch (tool.risk) {
    ToolRisk.safe => qa.ToolRisk.read,
    ToolRisk.external => qa.ToolRisk.network,
    ToolRisk.destructive => qa.ToolRisk.exec,
  };

  /// App tools enforce their own timeouts (a Flutter build runs for many
  /// minutes); the core's limit is only a last-resort backstop.
  @override
  Duration get timeout => const Duration(minutes: 45);

  @override
  bool isExploratory(Map<String, Object?> args) {
    if (_commandTool.hasMatch(tool.name)) {
      return qa.ShellTool.isExploratoryShellCommand(
        args['command']?.toString() ?? '',
      );
    }
    return tool.risk == ToolRisk.safe && _explore.hasMatch(tool.name);
  }

  @override
  String describeCall(Map<String, Object?> args) {
    final v = args['command'] ?? args['filePath'] ?? args['path'];
    if (v != null) return v.toString();
    return args.isEmpty ? tool.name : args.values.first.toString();
  }

  @override
  Future<qa.ToolOutcome> run(
    Map<String, Object?> args,
    qa.ToolContext context,
  ) async {
    if (context.cancel?.isCancelled ?? false) {
      return const qa.ToolOutcome.error('Cancelled by the user.');
    }
    try {
      final out = await tool.run(Map<String, dynamic>.from(args));
      if (context.cancel?.isCancelled ?? false) {
        return const qa.ToolOutcome.error('Cancelled by the user.');
      }
      final trimmed = out.trimLeft();
      if (trimmed.startsWith('Error:')) {
        return qa.ToolOutcome.error(trimmed.substring(6).trim());
      }
      if (trimmed.startsWith('Error ')) {
        return qa.ToolOutcome.error(trimmed);
      }
      if (trimmed.startsWith('[FAILURE') || trimmed.contains('\n[FAILURE]')) {
        return qa.ToolOutcome.error(out);
      }
      return qa.ToolOutcome.ok(out);
    } catch (e) {
      return qa.ToolOutcome.error('Error running ${tool.name}: $e');
    }
  }
}

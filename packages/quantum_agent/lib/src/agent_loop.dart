/// The agent loop: think → act → observe → repeat, with budgets, guardrails,
/// permissions and context management around the model.
library;

import 'dart:async';
import 'dart:math' as math;

import 'context_manager.dart';
import 'events.dart';
import 'guardrails.dart';
import 'hooks.dart';
import 'messages.dart';
import 'next/fallback_provider.dart';
import 'next/injection_guard.dart';
import 'next/phase_fsm.dart';
import 'next/task_scratchpad.dart';
import 'output_store.dart';
import 'permissions.dart';
import 'provider.dart';
import 'tool.dart';

/// Hard limits for one run. Pass `maxSteps: null` (or `<= 0`) for unlimited
/// steps (relying on stagnation guardrails and user stop). When any limit is
/// hit the agent is asked to summarise instead of being cut off silently.
class Budget {
  const Budget({
    this.maxSteps = 40,
    this.maxTokens,
    this.maxDuration,
    this.finishBudgetSteps = 0,
  });

  /// Optional maximum model round-trips (`null` or `<= 0` = unlimited).
  final int? maxSteps;

  /// Optional extra steps granted only when [AgentLoop.hasPendingFixes]
  /// reports unfinished edits/compile errors right as [maxSteps] is reached.
  final int finishBudgetSteps;

  /// Cumulative prompt+completion tokens of the run.
  final int? maxTokens;
  final Duration? maxDuration;
}

typedef ConfirmCallback = Future<Decision> Function(Tool tool, ToolCall call);

class AgentLoop {
  AgentLoop({
    required this.provider,
    required this.model,
    required List<Tool> tools,
    List<Tool> deferredTools = const [],
    this.systemPrompt,
    PermissionPolicy? permissions,
    Guardrails Function()? guardrailsFactory,
    ContextManager? context,
    this.budget = const Budget(),
    this.outputStore,
    this.confirm,
    this.hooks,
    this.followUpMessages,
    this.stripVisualFollowUps,
    this.guardUntrustedContent = true,
    this.beforeFinish,
    this.hasPendingFixes,
    this.enablePhaseFsm = true,
    this.bugfixMode = false,
    this.maxZeroErrorRetries = 2,
    this.reasoningEffort = 'medium',
    this.maxToolOutputChars = 8000,
    this.inactivityTimeout = const Duration(seconds: 90),
    this.maxActivatedDeferredTools = 8,
  }) : _tools = {for (final t in tools) t.spec.name: t},
        _baseToolNames = {for (final t in tools) t.spec.name},
       _deferredTools = {for (final t in deferredTools) t.spec.name: t},
       permissions = permissions ?? PermissionPolicy(),
       _guardrailsFactory = guardrailsFactory ?? Guardrails.new,
       context = context ?? ContextManager();

  final LlmProvider provider;
  final String model;
  final String? systemPrompt;
  final PermissionPolicy permissions;
  final ContextManager context;
  final Budget budget;
  final OutputStore? outputStore;
  final ConfirmCallback? confirm;
  final AgentHooks? hooks;

  /// Optional callback invoked after a tool succeeds to append synthetic
  /// follow-up messages (e.g. a multimodal user message carrying a rendered
  /// UI preview screenshot for visual self-inspection).
  final List<Message> Function(ToolCall call, ToolOutcome outcome)?
  followUpMessages;

  /// Optional callback invoked when a provider rejects an attached synthetic
  /// visual preview (e.g. `503 content safety screening is temporarily
  /// unavailable` or a vision-unsupported error). Should strip synthetic
  /// visual image attachments from [messages] in place (preserving user-uploaded
  /// images) and return `true` if at least one message was stripped.
  final bool Function(List<Message> messages)? stripVisualFollowUps;

  /// Scan outputs of untrusted-content tools (web, MCP, remote docs) for
  /// prompt-injection payloads. A positive hit wraps the output in a data-only
  /// envelope and "taints" the run: every later non-read tool call then
  /// requires explicit confirmation, even in autonomous mode.
  final bool guardUntrustedContent;
  bool _tainted = false;

  /// True once a tool returned suspicious third-party content in this run.
  bool get tainted => _tainted;

  /// Optional programmatic Zero-Error Loop gate invoked right before the agent
  /// completes. Returning a non-empty issue report feeds those errors back into
  /// the loop so the agent fixes them automatically (up to [maxZeroErrorRetries]).
  final Future<String?> Function()? beforeFinish;

  /// Optional predicate checked right when [Budget.maxSteps] is reached;
  /// returning `true` allows up to [Budget.finishBudgetSteps] extra steps so
  /// an active multi-file edit / compile fix can finish cleanly.
  final bool Function()? hasPendingFixes;

  /// Enables lightweight deterministic phase tracking (`explore -> plan ->
  /// edit -> verify -> review -> done`) and structured task scratchpad capture.
  final bool enablePhaseFsm;

  /// Enables Red -> Green bugfix gate (nudges when code was edited for a bugfix
  /// without running a check after the edit).
  final bool bugfixMode;
  final int maxZeroErrorRetries;
  final String reasoningEffort;
  final int maxToolOutputChars;
  final Duration inactivityTimeout;

  /// Cap on deferred (e.g. MCP) tools promoted into the active schema set.
  /// Activated schemas are re-sent on every subsequent step, so promoting
  /// dozens of them reintroduces the token blowup deferral exists to avoid.
  /// Oldest activations are evicted (LRU) once the cap is exceeded; an
  /// evicted tool can be re-activated by calling it / searching again.
  final int maxActivatedDeferredTools;

  final Map<String, Tool> _tools;
  final Set<String> _baseToolNames;
  final List<String> _activatedDeferred = [];
  final Map<String, Tool> _deferredTools;
  final Guardrails Function() _guardrailsFactory;

  /// Registers an additional active tool before [run] starts (e.g. a
  /// `ToolSearchTool` bound to [allToolSpecs] and [activateDeferredTools]).
  void registerTool(Tool tool) {
    _tools[tool.spec.name] = tool;
  }

  /// Promotes deferred tools (e.g. MCP tools discovered via `searchTools`)
  /// into the active tool list so their JSON schemas are sent on subsequent steps.
  void activateDeferredTools(Iterable<String> names) {
    for (final name in names) {
      final deferred = _deferredTools[name];
      if (deferred == null) continue;
      final key = deferred.spec.name;
      _tools[key] = deferred;
      _activatedDeferred.remove(key);
      _activatedDeferred.add(key);
    }
    while (_activatedDeferred.length > maxActivatedDeferredTools) {
      final evicted = _activatedDeferred.removeAt(0);
      if (!_baseToolNames.contains(evicted)) {
        _tools.remove(evicted);
      }
    }
  }

  /// All registered tool specs (active + deferred) for `searchTools` discovery.
  List<ToolSpec> get allToolSpecs => [
    for (final t in _tools.values) t.spec,
    for (final t in _deferredTools.values)
      if (!_tools.containsKey(t.spec.name)) t.spec,
  ];

  static final _overflow = RegExp(
    r'context.{0,20}(length|window|exceed)|too (long|many tokens)|'
    r'maximum.{0,20}(context|tokens)|prompt is too long',
    caseSensitive: false,
  );

  static String _lowerEffort(String effort) => switch (effort) {
    'high' => 'medium',
    'medium' => 'low',
    _ => 'off',
  };

  static String _formatDurationHuman(Duration d) {
    final totalSecs = d.inSeconds;
    if (totalSecs < 60) return '$totalSecs s';
    final mins = totalSecs ~/ 60;
    final rem = totalSecs % 60;
    if (rem == 0) return '$mins min';
    return '$mins min $rem s';
  }

  /// Detects runaway repetitive thinking loops (same sentence/paragraph
  /// repeated 4+ times inside the recent reasoning buffer).
  static bool looksLikeReasoningLoop(String reasoning) {
    if (reasoning.length < 900) return false;
    final tail = reasoning.length > 4000
        ? reasoning.substring(reasoning.length - 4000)
        : reasoning;
    final segments = tail
        .split(RegExp(r'\n\s*\n+|(?<=[.!?])\s+'))
        .map((s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((s) => s.length >= 45)
        .toList();
    if (segments.length < 6) return false;
    final counts = <String, int>{};
    for (final seg in segments) {
      final key = seg.length > 100 ? seg.substring(0, 100) : seg;
      final c = counts[key] = (counts[key] ?? 0) + 1;
      if (c >= 4) return true;
    }
    return false;
  }

  static final _nonRetryableHttp = RegExp(
    r'\b(400|401|403|404|422)\b|invalid_api_key|authentication_error|permission_error|invalid_request_error',
    caseSensitive: false,
  );

  static final _visionOrSafetyError = RegExp(
    r'content safety screening|safety screening|'
    r'does not support (?:image|images|vision|multimodal)|'
    r'(?:image|vision|multimodal|input_image).{0,32}(?:unavailable|not supported|unsupported|rejected|disabled|invalid)',
    caseSensitive: false,
  );

  static final _http503Re = RegExp(r'\b503\b');

  static final _retryAfterRe = RegExp(
    r'retry[- ]after[:\s=]+(\d+(?:\.\d+)?)',
    caseSensitive: false,
  );

  static bool _isRetryableError(String error) {
    if (_nonRetryableHttp.hasMatch(error)) return false;
    return true;
  }

  static Duration _retryDelay(int attempt, String error) {
    final m = _retryAfterRe.firstMatch(error);
    if (m != null) {
      final secs = double.tryParse(m.group(1) ?? '');
      if (secs != null && secs > 0) {
        return Duration(milliseconds: (secs * 1000).round().clamp(500, 15000));
      }
    }
    final baseMs = 600 * (1 << (attempt - 1));
    final jitterMs = math.Random().nextInt(350);
    return Duration(milliseconds: (baseMs + jitterMs).clamp(500, 10000));
  }

  static final _deferredProse = RegExp(
    r"\bI will\b|\bI'll\b|\bI need to\b|\bnext step\b|\blet me\b|\blet's\b|"
    r'сейчас (измен|прав|добав|удал|созда|я )|'
    r'я (измен|правл|добав|удал|создам|должен|буду)|'
    r'давайте (измен|сдела)|'
    r'нужно (измен|прав|добав|созда|исправ)',
    caseSensitive: false,
  );

  static bool _looksDeferredProse(String prose, List<Message> messages) {
    final trimmed = prose.trim();
    if (trimmed.isEmpty || !_deferredProse.hasMatch(trimmed)) return false;
    // Do not nudge on long complete answers/explanations that merely include
    // a phrase or code example.
    if (trimmed.length > 900) return false;
    final lastUser = messages
        .lastWhere((m) => m.role == Role.user, orElse: () => messages.last)
        .content
        .trim();
    if (lastUser.endsWith('?') || lastUser.endsWith('？')) return false;
    return true;
  }

  Tool? _resolve(String name) {
    final direct = _tools[name];
    if (direct != null) return direct;
    for (final entry in _tools.entries) {
      if (entry.key.endsWith('__$name')) return entry.value;
    }
    // Also resolve deferred tools seamlessly (and promote them for follow-ups).
    final deferred = _deferredTools[name];
    if (deferred != null) {
      activateDeferredTools([deferred.spec.name]);
      return deferred;
    }
    for (final entry in _deferredTools.entries) {
      if (entry.key.endsWith('__$name')) {
        activateDeferredTools([entry.key]);
        return entry.value;
      }
    }
    return null;
  }

  ChatRequest _request(
    List<Message> messages,
    int level,
    String effort, {
    bool withTools = true,
    String? scratchpadSnapshot,
  }) => ChatRequest(
    model: model,
    messages: [
      if (systemPrompt != null) Message.system(systemPrompt!),
      ...context.prepare(
        messages,
        level: level,
        reservedSystemChars: systemPrompt?.length ?? 0,
        scratchpadSnapshot: scratchpadSnapshot,
      ),
    ],
    tools: withTools ? [for (final t in _tools.values) t.spec] : const [],
    reasoningEffort: effort,
  );

  /// Runs the agent on [history] (which should end with the user message).
  /// Every message the loop adds is announced via [MessageAdded] so callers
  /// can persist it.
  Stream<AgentEvent> run(List<Message> history, {CancelToken? cancel}) async* {
    _tainted = false;
    final messages = List<Message>.of(history);
    final guard = _guardrailsFactory();
    final scratchpad = TaskScratchpad();
    for (final m in messages.reversed) {
      if (m.role == Role.user && m.content.trim().isNotEmpty) {
        scratchpad.setGoal(m.content);
        break;
      }
    }
    final phaseFsm = AgentPhaseMachine(bugfixMode: bugfixMode);
    final watch = Stopwatch()..start();
    var totalTokens = 0;
    var step = 0;
    var level = 0;
    var effort = reasoningEffort;
    var transportRetries = 0;
    var timeoutRetries = 0;
    var reasoningLoopRetries = 0;
    var lengthRetries = 0;
    var emptyRetries = 0;
    var proseNudges = 0;
    var zeroErrorAttempts = 0;
    var finishBudgetAnnounced = false;
    var executedTools = false;

    while (true) {
      if (cancel?.isCancelled ?? false) {
        yield* _finish(FinishReason.cancelled, messages);
        return;
      }

      final stepCap = budget.maxSteps;
      final hardStepCap = stepCap != null && stepCap > 0
          ? stepCap + budget.finishBudgetSteps
          : null;
      var stepExhausted = false;
      if (stepCap != null && stepCap > 0 && step >= stepCap) {
        final canExtend =
            budget.finishBudgetSteps > 0 &&
            step < hardStepCap! &&
            (hasPendingFixes?.call() ?? false);
        if (canExtend) {
          if (!finishBudgetAnnounced) {
            finishBudgetAnnounced = true;
            yield StatusEvent(
              'Продлеваю бюджет (+${budget.finishBudgetSteps} шагов) для завершения правок и проверки…',
            );
          }
        } else {
          stepExhausted = true;
        }
      }
      final exhausted =
          stepExhausted ||
          (budget.maxTokens != null && totalTokens >= budget.maxTokens!) ||
          (budget.maxDuration != null && watch.elapsed >= budget.maxDuration!);
      if (exhausted) {
        yield* _synthesize(
          FinishReason.budgetExhausted,
          messages,
          'The work budget for this run is exhausted. Do not call tools. '
          'Summarise what was done, what remains undone and the exact next '
          'step the user should take.',
          cancel,
          level,
          effort,
          totalTokensSoFar: totalTokens,
        );
        yield* _finish(FinishReason.budgetExhausted, messages);
        return;
      }

      yield StepStarted(step);
      final out = _StepResult();
      yield* _streamModel(
        _request(
          messages,
          level,
          effort,
          scratchpadSnapshot: enablePhaseFsm
              ? scratchpad.renderSnapshot()
              : null,
        ),
        cancel,
        out,
      );

      if (out.tokens > 0) {
        totalTokens += out.tokens;
        yield UsageUpdated(
          Usage(
            promptTokens: out.promptTokens,
            completionTokens: out.completionTokens,
            reasoningTokens: out.reasoningTokens,
            cachedTokens: out.cachedTokens,
            costUsd: out.costUsd,
          ),
          totalTokens,
        );
      }
      if (out.cancelled) {
        yield* _finish(FinishReason.cancelled, messages);
        return;
      }

      final error = out.error;
      if (error != null) {
        if (out.reasoningLoop) {
          if (reasoningLoopRetries < 1) {
            reasoningLoopRetries++;
            effort = _lowerEffort(effort);
            const nudge = Message.user(
              '[Agent loop notice] Your reasoning repeated itself multiple times. '
              'Stop re-analyzing the same point. Immediately call a different tool '
              'or give the user a concise answer based on what you already have.',
            );
            messages.add(nudge);
            yield const StatusEvent(
              'Обнаружено зацикливание в размышлениях — понижаю reasoning и продолжаю…',
            );
            continue;
          }
          yield* _synthesize(
            FinishReason.stalled,
            messages,
            'Your reasoning got stuck in a loop. Do not call tools. Briefly '
            'summarize what you found so far and the best next step.',
            cancel,
            level,
            _lowerEffort(effort),
            totalTokensSoFar: totalTokens,
          );
          yield* _finish(FinishReason.stalled, messages);
          return;
        }
        if (out.timedOut) {
          if (timeoutRetries < 1) {
            timeoutRetries++;
            effort = _lowerEffort(effort);
            yield StatusEvent(
              'Модель не отвечала ${_formatDurationHuman(inactivityTimeout)} — повторяю с пониженным reasoning…',
            );
            continue;
          }
          final p = provider;
          if (p is FallbackLlmProvider && p.advanceToNextTarget(error)) {
            timeoutRetries = 0;
            effort = reasoningEffort;
            yield StatusEvent(
              '↪ Предыдущая модель зависла — переключаюсь на ${p.active.displayName}…',
            );
            continue;
          }
          yield* _finish(FinishReason.error, messages, error: error);
          return;
        }
        if (!out.timedOut) {
          if (_overflow.hasMatch(error) && level < 3) {
            level++;
            yield const StatusEvent(
              'Context window exceeded — compacting history and retrying…',
            );
            continue;
          }
          if (stripVisualFollowUps != null &&
              (_visionOrSafetyError.hasMatch(error) ||
                  (_http503Re.hasMatch(error) && transportRetries >= 1)) &&
              stripVisualFollowUps!(messages)) {
            transportRetries = 0;
            yield const StatusEvent(
              'Фильтр изображений провайдера недоступен — продолжаю по текстовому DOM-аудиту…',
            );
            continue;
          }
          if (_isRetryableError(error) && transportRetries < 3) {
            transportRetries++;
            final delay = _retryDelay(transportRetries, error);
            yield StatusEvent(
              'Transient API error — retrying ($transportRetries/3 in ${delay.inMilliseconds}ms)…',
            );
            await Future<void>.delayed(delay);
            continue;
          }
        }
        yield* _finish(FinishReason.error, messages, error: error);
        return;
      }
      transportRetries = 0;
      timeoutRetries = 0;

      final finish = out.finishReason;
      if ((finish == 'length' || finish == 'max_tokens') &&
          out.calls.isEmpty &&
          lengthRetries < 2) {
        lengthRetries++;
        effort = _lowerEffort(effort);
        yield const StatusEvent(
          'Response was cut off by the token limit — retrying with less '
          'reasoning…',
        );
        continue;
      }

      step++;
      final text = out.text.toString();

      if (out.calls.isEmpty) {
        if (text.trim().isEmpty && executedTools && emptyRetries < 2) {
          emptyRetries++;
          const nudge = Message.user(
            '[Agent loop notice] You stopped with an empty reply right after '
            'using tools. Continue the task, or give the final answer concisely.',
          );
          messages.add(nudge);
          yield const MessageAdded(nudge);
          continue;
        }
        if (_tools.isNotEmpty && proseNudges < 2 && _looksDeferredProse(text, messages)) {
          proseNudges++;
          final narrated = Message.assistant(text, reasoning: out.reasoning.toString());
          messages.add(narrated);
          const nudge = Message.user(
            '[Agent loop notice] Do not describe the change or paste a patch. '
            'Call the tools now (readFile, editFile, writeFile, or runCommand) '
            'to apply it. If nothing needs to change, reply with the concise '
            'final answer only.',
          );
          messages.add(nudge);
          yield const StatusEvent('Waiting for tool execution…');
          continue;
        }
        if ((beforeFinish != null || (enablePhaseFsm && bugfixMode)) &&
            zeroErrorAttempts < maxZeroErrorRetries &&
            !(cancel?.isCancelled ?? false)) {
          String? issueReport;
          if (beforeFinish != null) {
            try {
              issueReport = await beforeFinish!();
            } catch (_) {}
          }
          if ((issueReport == null || issueReport.trim().isEmpty) &&
              enablePhaseFsm &&
              bugfixMode) {
            issueReport = phaseFsm.checkBeforeFinish();
          }
          if (issueReport != null && issueReport.trim().isNotEmpty) {
            zeroErrorAttempts++;
            if (text.trim().isNotEmpty) {
              messages.add(
                Message.assistant(text, reasoning: out.reasoning.toString()),
              );
            }
            final feedback = Message.user(issueReport.trim());
            messages.add(feedback);
            yield MessageAdded(feedback);
            yield const StatusEvent(
              'Zero-Error Loop: исправляю найденные ошибки…',
            );
            continue;
          }
        }
        if (text.trim().isNotEmpty) {
          final m = Message.assistant(text, reasoning: out.reasoning.toString());
          messages.add(m);
          yield MessageAdded(m);
        }
        yield* _finish(FinishReason.completed, messages);
        return;
      }

      final assistant = Message.assistant(
        text,
        toolCalls: out.calls,
        reasoning: out.reasoning.toString(),
      );
      messages.add(assistant);
      yield MessageAdded(assistant);
      executedTools = true;
      emptyRetries = 0;
      proseNudges = 0;

      // 1) Prepare: resolve, validate, intra-batch dedup, guard, permissions, pre-hooks.
      final prepared = <_Prepared>[];
      final batchSignatures = <String>{};
      for (final call in out.calls) {
        yield ToolStarted(call);
        final p = await _prepare(call, guard, batchSignatures);
        prepared.add(p);
        for (final e in p.events) {
          yield e;
        }
      }

      // 2) Execute: run contiguous batches of parallelizable tools
      //    (read-only tools AND isolated worktree subagents) concurrently
      //    even in mixed read+write turns, while preserving sequential order
      //    for workspace-mutating tools.
      var idx = 0;
      while (idx < prepared.length) {
        final cur = prepared[idx];
        if (cur.immediate != null) {
          idx++;
          continue;
        }
        if (cur.tool!.supportsParallelExecution) {
          final parallelBatch = <_Prepared>[cur];
          var j = idx + 1;
          while (j < prepared.length) {
            final next = prepared[j];
            if (next.immediate != null) {
              j++;
              continue;
            }
            if (!next.tool!.supportsParallelExecution) break;
            parallelBatch.add(next);
            j++;
          }
          if (parallelBatch.length > 1) {
            final results = await Future.wait([
              for (final item in parallelBatch)
                (cancel?.isCancelled ?? false)
                    ? Future.value(
                        const ToolOutcome.error('Cancelled by the user.'),
                      )
                    : _run(item.tool!, item.effectiveCall, cancel),
            ]);
            for (var k = 0; k < parallelBatch.length; k++) {
              parallelBatch[k].ran = results[k];
            }
          } else {
            cur.ran = (cancel?.isCancelled ?? false)
                ? const ToolOutcome.error('Cancelled by the user.')
                : await _run(cur.tool!, cur.effectiveCall, cancel);
          }
          idx = j;
        } else {
          cur.ran = (cancel?.isCancelled ?? false)
              ? const ToolOutcome.error('Cancelled by the user.')
              : await _run(cur.tool!, cur.effectiveCall, cancel);
          idx++;
        }
      }

      // 3) Report in the original order.
      String? escalation;
      final pendingFollowUps = <Message>[];
      for (final p in prepared) {
        if (p.immediate == null && p.ran == null) {
          p.ran = (cancel?.isCancelled ?? false)
              ? const ToolOutcome.error('Cancelled by the user.')
              : await _run(p.tool!, p.effectiveCall, cancel);
        }
        var raw = p.immediate ?? p.ran!;
        if (guardUntrustedContent &&
            p.immediate == null &&
            !raw.isError &&
            p.tool != null &&
            (p.tool!.returnsUntrustedContent ||
                UntrustedContentGuard.isUntrustedToolName(p.tool!.spec.name))) {
          final scan = UntrustedContentGuard.scan(raw.output);
          if (scan.suspicious) {
            raw = ToolOutcome.ok(
              UntrustedContentGuard.wrap(p.tool!.spec.name, raw.output, scan),
            );
            _tainted = true;
            yield StatusEvent(
              '⚠ Подозрительные инструкции во внешнем контенте '
              '(${p.tool!.spec.name}: ${scan.findings.join(', ')}) — '
              'дальнейшие действия потребуют подтверждения.',
            );
          }
        }
        var content = _render(
          _cap(raw, toolName: p.tool?.spec.name ?? p.call.name),
        );
        var reported = raw;

        if (p.immediate == null) {
          if (enablePhaseFsm) {
            scratchpad.recordToolCall(
              toolName: p.tool!.spec.name,
              args: p.effectiveCall.arguments,
              output: raw.output,
              isError: raw.isError,
            );
            final phaseNote = phaseFsm.onToolCompleted(
              toolName: p.tool!.spec.name,
              args: p.effectiveCall.arguments,
              output: raw.output,
              isError: raw.isError,
            );
            if (phaseNote != null) {
              content += '\n$phaseNote';
            }
          }
          final verdict = guard.afterCall(
            p.tool!.spec.name,
            p.effectiveCall.arguments,
            exploratory: p.exploratory,
            output: raw.output,
            isEmptyResult: raw.isEmptyResult,
            isError: raw.isError,
          );
          if (verdict is GuardNudge) {
            content += '\n${verdict.message}';
            reported = raw.isError
                ? ToolOutcome.error('${raw.output}\n${verdict.message}', hint: raw.hint)
                : ToolOutcome.ok('${raw.output}\n${verdict.message}');
            yield GuardNotice('nudge', verdict.message);
          }
        }
        escalation ??= p.escalation;

        final msg = Message.tool(
          toolCallId: p.call.id,
          toolName: p.call.name,
          content: content,
          isError: raw.isError,
        );
        messages.add(msg);
        yield ToolCompleted(p.call, reported);
        yield MessageAdded(msg);
        if (!raw.isError && followUpMessages != null) {
          pendingFollowUps.addAll(followUpMessages!(p.call, raw));
        }
      }

      for (final extra in pendingFollowUps) {
        messages.add(extra);
        yield MessageAdded(extra);
      }

      if (escalation != null) {
        yield* _synthesize(
          FinishReason.stalled,
          messages,
          'You are stuck in an unproductive loop ($escalation). Do not call '
          'tools. Briefly state what you tried, what you learned, what is '
          'blocking you, and ask the user for the one piece of information or '
          'decision that would unblock you.',
          cancel,
          level,
          effort,
          totalTokensSoFar: totalTokens,
        );
        yield* _finish(FinishReason.stalled, messages);
        return;
      }
    }
  }

  Stream<AgentEvent> _finish(
    FinishReason reason,
    List<Message> messages, {
    String? error,
  }) async* {
    try {
      await hooks?.onStop(reason, List.unmodifiable(messages));
    } catch (_) {
      // Stop hooks must never prevent the run from terminating cleanly.
    }
    yield AgentFinished(
      reason,
      error: error,
      messages: List.unmodifiable(messages),
    );
  }

  Stream<AgentEvent> _streamModel(
    ChatRequest request,
    CancelToken? cancel,
    _StepResult out,
  ) async* {
    var abortStream = false;
    try {
      await for (final ev in provider
          .stream(request, cancel: cancel)
          .timeout(inactivityTimeout)) {
        switch (ev) {
          case TextDelta(:final text):
            out.text.write(text);
            yield TextChunk(text);
          case TextReplace(:final text):
            out.text
              ..clear()
              ..write(text);
          case ReasoningDelta(:final text):
            out.reasoning.write(text);
            yield ReasoningChunk(text);
            if (out.text.isEmpty &&
                out.calls.isEmpty &&
                out.reasoning.length >= 900 &&
                out.reasoning.length % 400 < text.length &&
                looksLikeReasoningLoop(out.reasoning.toString())) {
              out.reasoningLoop = true;
              out.error = 'Reasoning loop detected.';
              abortStream = true;
            }
          case ToolCallsEvent(:final calls):
            final seenIds = {
              for (final existing in out.calls)
                if (existing.id.isNotEmpty) existing.id,
            };
            for (final c in calls) {
              if (c.id.isNotEmpty && !seenIds.add(c.id)) continue;
              out.calls.add(c);
            }
          case UsageEvent(:final usage):
            // The last non-zero usage fields of a step are authoritative.
            if (usage.promptTokens > 0) out.promptTokens = usage.promptTokens;
            if (usage.completionTokens > 0) {
              out.completionTokens = usage.completionTokens;
            }
            if (usage.reasoningTokens > 0) {
              out.reasoningTokens = usage.reasoningTokens;
            }
            if (usage.cachedTokens > 0) out.cachedTokens = usage.cachedTokens;
            if (usage.costUsd > 0) out.costUsd = usage.costUsd;
          case StreamDone(:final finishReason):
            out.finishReason = finishReason;
          case StreamError(:final message):
            out.error = message;
        }
        if (abortStream) break;
        if (cancel?.isCancelled ?? false) {
          out.cancelled = true;
          break;
        }
      }
    } on TimeoutException {
      out.timedOut = true;
      out.error =
          'The model sent nothing for ${_formatDurationHuman(inactivityTimeout)}. '
          'Try a faster model or a local server.';
    } catch (e) {
      out.error = 'Connection interrupted: $e';
    }
  }

  Stream<AgentEvent> _synthesize(
    FinishReason reason,
    List<Message> messages,
    String instruction,
    CancelToken? cancel,
    int level,
    String effort, {
    int totalTokensSoFar = 0,
  }) async* {
    yield SynthesisStarted(reason);
    final note = Message.user('[Agent loop synthesis instruction] $instruction');
    messages.add(note);
    yield MessageAdded(note);
    yield const StatusEvent('Summarising…');
    final out = _StepResult();
    yield* _streamModel(
      _request(messages, level, effort, withTools: false),
      cancel,
      out,
    );
    if (out.tokens > 0) {
      yield UsageUpdated(
        Usage(
          promptTokens: out.promptTokens,
          completionTokens: out.completionTokens,
          reasoningTokens: out.reasoningTokens,
          cachedTokens: out.cachedTokens,
          costUsd: out.costUsd,
        ),
        totalTokensSoFar + out.tokens,
      );
    }
    final text = out.text.toString().trim();
    if (out.error == null && text.isNotEmpty) {
      final m = Message.assistant(text);
      messages.add(m);
      yield MessageAdded(m);
    }
  }

  Future<_Prepared> _prepare(
    ToolCall call,
    Guardrails guard,
    Set<String> batchSignatures,
  ) async {
    final p = _Prepared(call);
    final tool = _resolve(call.name);
    if (tool == null) {
      p.immediate = ToolOutcome.error(
        'Unknown tool "${call.name}".',
        hint: 'Available tools: ${_tools.keys.join(', ')}.',
      );
      return p;
    }
    p.tool = tool;
    if (call.parseError != null) {
      p.immediate = ToolOutcome.error(
        'Invalid JSON arguments for "${call.name}": ${call.parseError}',
        hint: 'Resend the call with valid JSON that matches the schema.',
      );
      return p;
    }
    p.exploratory = tool.isExploratory(call.arguments);

    final sig = Guardrails.signature(tool.spec.name, call.arguments);
    if (!batchSignatures.add(sig)) {
      p.immediate = const ToolOutcome.error(
        'Duplicate identical tool call within the same batch — skipped.',
        hint: 'Use the result from the first identical call in this step.',
      );
      return p;
    }

    final verdict = guard.beforeCall(
      tool.spec.name,
      call.arguments,
      exploratory: p.exploratory,
    );
    switch (verdict) {
      case GuardBlock(:final message):
        p.immediate = ToolOutcome.error(message);
        p.events.add(GuardNotice('block', message));
        return p;
      case GuardEscalate(:final message):
        p.immediate = const ToolOutcome.error(
          'Blocked: repeating unproductive calls.',
        );
        p.escalation = message;
        p.events.add(GuardNotice('escalate', message));
        return p;
      case GuardProceed() || GuardNudge():
        break;
    }

    var check = permissions.check(tool, call.arguments);
    if (_tainted &&
        check is PermissionAllowed &&
        tool.risk != ToolRisk.read) {
      check = const PermissionNeedsConfirmation();
    }
    switch (check) {
      case PermissionDenied(:final reason):
        p.immediate = ToolOutcome.error(
          reason,
          hint: 'Do not retry. Use an allowed alternative or explain the '
              'limitation to the user.',
        );
        p.events.add(ToolDenied(call, reason));
        return p;
      case PermissionNeedsConfirmation():
        final decision = confirm == null
            ? Decision.deny
            : await confirm!(tool, call);
        if (decision == Decision.deny) {
          const reason = 'The user denied permission for this call.';
          p.immediate = const ToolOutcome.error(
            reason,
            hint: 'Do not retry. Propose an alternative or explain the '
                'limitation.',
          );
          p.events.add(ToolDenied(call, reason));
          return p;
        } else if (decision == Decision.allowAlways) {
          permissions.approveForSession(tool.spec.name);
        }
      case PermissionAllowed():
        break;
    }

    if (hooks != null) {
      final decision = await hooks!.beforeTool(call, tool);
      switch (decision) {
        case HookProceed():
          break;
        case HookModifyArgs(:final arguments):
          p.effectiveCall = ToolCall(
            id: call.id,
            name: call.name,
            arguments: arguments,
          );
          p.exploratory = tool.isExploratory(arguments);
        case HookBlock(:final reason, :final hint):
          p.immediate = ToolOutcome.error(reason, hint: hint);
          p.events.add(ToolDenied(call, reason));
      }
    }
    return p;
  }

  Future<ToolOutcome> _run(Tool tool, ToolCall call, CancelToken? cancel) async {
    ToolOutcome outcome;
    try {
      outcome = await tool
          .run(
            call.arguments,
            ToolContext(cancel: cancel, outputStore: outputStore),
          )
          .timeout(tool.timeout);
    } on TimeoutException {
      outcome = ToolOutcome.error(
        'Timed out after ${tool.timeout.inSeconds}s.',
        hint: 'Split the work into smaller pieces or narrow the scope.',
      );
    } catch (e) {
      outcome = ToolOutcome.error('Tool crashed: $e');
    }
    if (hooks != null) {
      try {
        outcome = await hooks!.afterTool(call, tool, outcome);
      } catch (_) {
        // Post-hooks must not discard the tool's actual result.
      }
    }
    return outcome;
  }

  /// Saves oversized output and shows head+tail (build errors live at the
  /// end), so nothing is silently lost.
  ///
  /// `readOutput` is exempt: it already returns a bounded page from
  /// [outputStore], so re-capping it would create recursive `out2`/`out3`
  /// handles and send the model paging in circles.
  ToolOutcome _cap(ToolOutcome o, {String? toolName}) {
    if (toolName == 'readOutput' || o.output.length <= maxToolOutputChars) {
      return o;
    }
    final id = outputStore?.save(o.output);
    final pageHint = toolName == 'readFile'
        ? 'use readFile(startLine, endLine) for specific lines or readOutput(id: "$id") to page through it'
        : 'use readOutput to page through it';
    final note = id == null
        ? ''
        : '\n[full output saved as "$id" (${o.output.length} chars); $pageHint]';
    final cap = maxToolOutputChars.clamp(1000, 120000);
    final head = (cap * 0.25).round().clamp(400, cap - 400);
    final tail = (cap - head).clamp(400, cap);
    final shown = truncateHeadTail(o.output, head: head, tail: tail) + note;
    return o.isError
        ? ToolOutcome.error(shown, hint: o.hint)
        : ToolOutcome.ok(shown);
  }

  String _render(ToolOutcome o) {
    final b = StringBuffer();
    if (o.isError) b.write('Error: ');
    b.write(o.output.trim().isEmpty && !o.isError ? '(no output)' : o.output);
    if (o.hint != null) b.write('\n[hint] ${o.hint}');
    return b.toString();
  }
}

class _StepResult {
  final text = StringBuffer();
  final reasoning = StringBuffer();
  final calls = <ToolCall>[];
  String? finishReason;
  String? error;
  var timedOut = false;
  var reasoningLoop = false;
  var cancelled = false;
  var promptTokens = 0;
  var completionTokens = 0;
  var reasoningTokens = 0;
  var cachedTokens = 0;
  var costUsd = 0.0;

  int get tokens => promptTokens + completionTokens;
}

class _Prepared {
  _Prepared(this.call) : effectiveCall = call;

  final ToolCall call;
  ToolCall effectiveCall;
  Tool? tool;
  var exploratory = false;
  ToolOutcome? immediate;
  ToolOutcome? ran;
  String? escalation;
  final events = <AgentEvent>[];
}

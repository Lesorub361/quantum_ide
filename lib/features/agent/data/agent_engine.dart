import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart' show CancelToken;
import 'package:uuid/uuid.dart';

import '../../../core/models/chat_models.dart';
import '../../../shared/widgets/confirm_action_sheet.dart';
import '../../providers/domain/ai_provider.dart';
import '../domain/agent_event.dart';
import '../domain/agent_tool.dart';
import 'inline_tool_calls.dart';

/// ReAct-style agent loop: think → act → observe → repeat.
///
/// The engine is UI-agnostic: confirmations are requested through the
/// [requestConfirmation] callback and surfaced by the chat layer.
class AgentEngine {
  AgentEngine({this.maxSteps = 30, this.maxContextChars = 100000});

  static const _uuid = Uuid();

  /// Safety bound so a runaway model can't loop forever.
  final int maxSteps;

  /// Soft cap for the characters sent to the model per request (~4 chars/token).
  /// Older tool output is shrunk first, then middle history is dropped.
  final int maxContextChars;

  /// Canonical identity of a tool call for loop detection. Read-like tools are
  /// identified by file path only, so different line windows still count as a
  /// repetition.
  static String _loopSignature(String name, String argsJson) {
    if (name == 'readFile' || name == 'read_file' || name == 'readFilesBatch') {
      try {
        final args = jsonDecode(argsJson) as Map;
        final path = (args['filePath'] ?? args['path'])?.toString().trim();
        if (path != null && path.isNotEmpty) return '$name::$path';
      } catch (_) {}
    }
    if (name == 'runCommand' || name == 'bash' || name == 'run_command') {
      try {
        final args = jsonDecode(argsJson) as Map;
        final cmd = (args['command'] as String?)?.trim();
        if (cmd != null && cmd.isNotEmpty) {
          // Normalize so cosmetic differences (extra spaces, trailing
          // "2>&1", timeout prefixes) still count as the same command.
          var normalized = cmd
              .replaceAll(RegExp(r'\s+'), ' ')
              .replaceAll(RegExp(r'\s*2>&1\s*$'), '')
              .replaceAll(RegExp(r'^timeout\s+\d+\s+'), '');
          if (normalized.length > 140) {
            normalized = normalized.substring(0, 140);
          }
          return '$name::$normalized';
        }
      } catch (_) {}
    }
    return '$name::${argsJson.trim()}';
  }

  static String _lowerEffort(String effort) => switch (effort) {
    'high' => 'medium',
    'medium' => 'low',
    _ => 'off',
  };

  /// Signature of a *failed* tool result for loop detection across
  /// non-consecutive calls: exit code + first significant error line with
  /// numbers normalised away, so `gradle-9.5-all.zip` 404 and
  /// `gradle-9.5.0-all.zip` 404 count as the same repeating failure even
  /// when the model varies the command between attempts.
  static String _errorSignature(String observation) {
    final exit =
        RegExp(
          r'exit(?:\s*code)?[:=\s]*(\d+)',
          caseSensitive: false,
        ).firstMatch(observation)?.group(1) ??
        '';
    final lines = observation
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    var line = '';
    String? headerCandidate;
    for (final l in lines) {
      final low = l.toLowerCase();
      final isHeader =
          low.startsWith('[exit code') || low.startsWith('error: [exit code');
      if (low.contains('error') ||
          low.contains('exception') ||
          low.contains('fail') ||
          low.contains('404') ||
          low.contains('not found') ||
          low.contains('no such file')) {
        if (isHeader) {
          headerCandidate ??= l;
          continue;
        }
        line = l;
        break;
      }
    }
    if (line.isEmpty) line = headerCandidate ?? '';
    if (line.isEmpty && lines.isNotEmpty) line = lines.first;
    var norm = line
        .toLowerCase()
        .replaceAll(RegExp(r'\d+(\.\d+)*'), '#')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (norm.length > 140) norm = norm.substring(0, 140);
    return '$exit::$norm';
  }

  Stream<AgentEvent> run({
    required AIProvider provider,
    required List<ChatMessage> history,
    required String model,
    required GenerationParams params,
    required List<AgentTool> tools,
    required ConfirmationPolicy policy,
    required Future<ConfirmResult> Function(AgentTool tool, ToolCallInfo call)
    requestConfirmation,

    /// Tool names the user permanently approved ("Always") this session,
    /// plus per-MCP-tool forced confirmations applied by the caller.
    Set<String> sessionApproved = const {},
    Set<String> forceConfirm = const {},
    CancelToken? cancelToken,
  }) async* {
    final messages = List<ChatMessage>.from(history);
    final approved = Set<String>.from(sessionApproved);
    final recentSignatures = <String>[];

    var cancelled = false;
    var hadFatalError = false;
    var emergencyCompactionLevel = 0;
    var stepRetriedOverflow = false;
    var lastStepHadToolError = false;
    var emptyAfterErrorRetries = 0;
    var proseNudges = 0;
    var successfulToolCalls = 0;
    var lengthRetries = 0;
    var effectiveParams = params;
    final errorSignatures = <String, int>{};

    for (var step = 0; step < maxSteps; step++) {
      if (cancelToken?.isCancelled ?? false) {
        cancelled = true;
        break;
      }

      yield AgentStepStartedEvent(step);
      yield AgentStatusEvent(
        step == 0 ? 'Thinking…' : 'Thinking (step ${step + 1})…',
      );

      final textBuffer = StringBuffer();
      final reasoningBuffer = StringBuffer();
      final toolCalls = <ToolCallInfo>[];
      String? streamError;
      String? stepFinishReason;

      Stream<ChatStreamEvent>? stream;
      try {
        stream = provider.streamMessage(
          ChatRequest(
            messages: _compactMessagesForModel(
              messages,
              level: emergencyCompactionLevel,
              maxTotalChars: maxContextChars,
            ),
            model: model,
            params: effectiveParams,
            tools: tools.map((t) => t.toSpec()).toList(),
            cancelToken: cancelToken,
          ),
        );
      } catch (e) {
        streamError = '$e';
      }

      if (streamError == null && stream != null) {
        try {
          // Inactivity guard only. Slow reasoning models legitimately think
          // for 10+ minutes while streaming, so there is no hard per-step cap;
          // a stream that stays silent past this limit is treated as stuck.
          await for (final event in stream.timeout(
            const Duration(minutes: 5),
          )) {
            switch (event) {
              case TextDeltaEvent(:final text):
                textBuffer.write(text);
                yield AgentTextDeltaEvent(text);
              case ReasoningDeltaEvent(:final text):
                reasoningBuffer.write(text);
                yield AgentReasoningDeltaEvent(text);
              case SpeedMetricsEvent():
                break;
              case ToolCallsEvent(:final calls):
                toolCalls.addAll(calls);
              case UsageEvent(:final usage):
                yield AgentUsageEvent(usage);
              case StreamDoneEvent(:final finishReason):
                stepFinishReason = finishReason;
                break;
              case StreamErrorEvent(:final message):
                streamError = message;
            }
            if (cancelToken?.isCancelled ?? false) {
              cancelled = true;
              break;
            }
          }
        } on TimeoutException {
          streamError =
              'Модель не отвечала 5 минут (не было получено ни одного символа). '
              'Попробуйте более быструю модель (coder/flash) или локальный сервер.';
        } catch (e) {
          streamError = 'Соединение прервано: $e';
        }
      }

      if (cancelled) break;

      if (streamError != null) {
        // Do not retry a timed-out generation automatically. A retry here can
        // make the chat look frozen for 15+ minutes and may duplicate a
        // provider-side request.
        if (streamError.startsWith('Модель не отвечала')) {
          yield AgentRunErrorEvent(streamError);
          hadFatalError = true;
          break;
        }
        // Single-shot context overflow recovery (halves window & truncates old tool output).
        if (!stepRetriedOverflow &&
            emergencyCompactionLevel < 2 &&
            _isRecoverableRequestError(streamError)) {
          emergencyCompactionLevel++;
          stepRetriedOverflow = true;
          yield const AgentStatusEvent(
            'Контекст переполнен — сжимаю историю и повторяю шаг…',
          );
          step--;
          continue;
        }
        // Single retry for transient transport errors (socket reset, DNS hiccup).
        if (!stepRetriedOverflow) {
          stepRetriedOverflow = true;
          yield const AgentStatusEvent(
            'Соединение прервано — повторная попытка…',
          );
          step--;
          continue;
        }
        yield AgentRunErrorEvent(streamError);
        hadFatalError = true;
        break;
      }
      stepRetriedOverflow = false;

      // Truncated generation (reasoning ate the whole budget, stream cut
      // mid-word, no tool call emitted): retry the same step with lowered
      // reasoning effort instead of presenting the fragment as the final
      // answer. The truncated assistant message is discarded.
      if ((stepFinishReason == 'length' || stepFinishReason == 'max_tokens') &&
          toolCalls.isEmpty &&
          tools.isNotEmpty &&
          lengthRetries < 2) {
        lengthRetries++;
        effectiveParams = effectiveParams.copyWith(
          reasoningEffort: _lowerEffort(effectiveParams.reasoningEffort),
        );
        yield const AgentStatusEvent(
          'Ответ оборвался по лимиту токенов — повторяю с меньшим reasoning…',
        );
        step--;
        continue;
      }

      final rawText = textBuffer.toString();
      final inline = InlineToolCalls.parse(rawText);
      if (tools.isNotEmpty && inline.calls.isNotEmpty) {
        final seen = toolCalls.map(InlineToolCalls.signature).toSet();
        for (final call in inline.calls) {
          if (seen.add(InlineToolCalls.signature(call))) {
            toolCalls.add(call);
          }
        }
      }

      final assistantMessage = ChatMessage(
        id: _uuid.v4(),
        role: MessageRole.assistant,
        content: rawText.toLowerCase().contains('<tool_call')
            ? inline.visibleText
            : rawText,
        toolCalls: toolCalls,
        reasoningContent: reasoningBuffer.toString(),
        createdAt: DateTime.now(),
      );
      messages.add(assistantMessage);

      // No tool calls → final answer, unless the model stopped silently right
      // after executing tools (common with free/open models).
      if (toolCalls.isEmpty) {
        final hasExecutedTool = messages.any((m) => m.role == MessageRole.tool);
        if (textBuffer.toString().trim().isEmpty &&
            (lastStepHadToolError || hasExecutedTool) &&
            emptyAfterErrorRetries < 2) {
          emptyAfterErrorRetries++;
          final hadError = lastStepHadToolError;
          lastStepHadToolError = false;
          messages.add(
            ChatMessage(
              id: _uuid.v4(),
              role: MessageRole.system,
              content: hadError
                  ? 'The previous tool call returned an error and you stopped without '
                        'replying. Continue the task using valid workspace-relative paths, '
                        'apply the required fixes, or explain the result concisely.'
                  : 'You stopped with an empty response right after inspecting tool '
                        'outputs. Complete the user\'s request now (apply fixes if needed) '
                        'and reply concisely.',
              createdAt: DateTime.now(),
            ),
          );
          yield AgentStatusEvent(
            hadError
                ? 'Продолжаю после ошибки инструмента…'
                : 'Продолжаю выполнение задачи…',
          );
          continue;
        }
        // Weak models often narrate a patch ("I'll edit the file") and never
        // emit a tool call. Nudge so the agent actually acts.
        final prose = textBuffer.toString();
        final looksDeferred = RegExp(
          r"```|I will |I'll |I need to|next step|let me|let's|сейчас (измен|прав|добав|удал|созда|я )|я (измен|правл|добав|удал|создам|должен|буду)|вот (исправлен|обновл)|давайте (измен|сдела)|нужно (измен|прав|добав|созда|исправ)|следующ|готово|make the|apply the|update the|fix the|change the",
          caseSensitive: false,
        ).hasMatch(prose);
        // Never nudge a pure question ("what can you add?"): the user asked
        // for an answer, not for unrequested changes. Nudges are system
        // messages, so the model cannot mistake them for user demands.
        final lastUserContent = messages
            .lastWhere(
              (m) => m.role == MessageRole.user,
              orElse: () => messages.last,
            )
            .content
            .trim();
        final userAskedQuestion =
            lastUserContent.endsWith('?') || lastUserContent.endsWith('？');
        if (!userAskedQuestion &&
            tools.isNotEmpty &&
            proseNudges < 3 &&
            looksDeferred) {
          proseNudges++;
          messages.add(
            ChatMessage(
              id: _uuid.v4(),
              role: MessageRole.system,
              content:
                  'Do not describe the change or paste a patch. Call the tools '
                  'now (readFile, editFile, writeFile or runCommand) and apply it. '
                  'If nothing needs to change, reply with the final answer only.',
              createdAt: DateTime.now(),
            ),
          );
          yield const AgentStatusEvent('Жду реальный вызов инструмента…');
          continue;
        }
        yield AgentAssistantMessageEvent(assistantMessage);
        break;
      }
      lastStepHadToolError = false;
      // Reset nudge budgets when tools actually ran successfully.
      if (successfulToolCalls > 0) {
        proseNudges = 0;
        emptyAfterErrorRetries = 0;
        lengthRetries = 0;
      }

      // Fast path: execute batched read-only (safe) tool calls in parallel when
      // none require confirmation and none are looping.
      final resolvedTools = <AgentTool?>[
        for (final call in toolCalls)
          tools
              .where(
                (t) =>
                    t.name == call.name ||
                    t.name.endsWith('__${call.name}') ||
                    call.name.endsWith('__${t.name}'),
              )
              .firstOrNull,
      ];

      bool needsConfirmationFor(AgentTool tool) {
        if (approved.contains(tool.name)) return false;
        if (forceConfirm.contains(tool.name)) return true;
        return switch (policy) {
          ConfirmationPolicy.alwaysAsk => true,
          ConfirmationPolicy.destructiveOnly => tool.risk != ToolRisk.safe,
          ConfirmationPolicy.autonomous => false,
        };
      }

      final canRunParallel =
          toolCalls.length > 1 &&
          resolvedTools.every(
            (t) =>
                t != null &&
                t.risk == ToolRisk.safe &&
                !needsConfirmationFor(t),
          );

      if (canRunParallel) {
        yield AgentStatusEvent(
          'Executing ${toolCalls.length} read-only tool calls in parallel…',
        );
        for (final call in toolCalls) {
          yield AgentToolCallStartedEvent(call);
        }
        // Loop guard for the parallel path too: normalise read-like calls and
        // flag any call that would be the 3rd consecutive identical target.
        final batchSignatures = <String>[
          for (final call in toolCalls)
            _loopSignature(call.name, call.argumentsJson),
        ];
        final batchLooping = <bool>[];
        final probe = List<String>.from(recentSignatures);
        for (final sig in batchSignatures) {
          probe.add(sig);
          if (probe.length > 3) probe.removeAt(0);
          batchLooping.add(probe.length == 3 && probe.every((s) => s == sig));
        }
        final results = await Future.wait(
          List.generate(toolCalls.length, (i) async {
            final call = toolCalls[i];
            final tool = resolvedTools[i]!;
            if (batchLooping[i]) {
              return (
                observation:
                    'Loop detected: "${tool.name}" was called 3 times in a row '
                    'for the same target. Use the content already in the '
                    'conversation instead of re-reading it.',
                isError: true,
              );
            }
            final decoded = _decodeArgsStrict(call.argumentsJson);
            if (decoded.error != null) {
              return (
                observation:
                    'Error: invalid JSON arguments for "${tool.name}": '
                    '${decoded.error}',
                isError: true,
              );
            }
            try {
              final output = await tool.run(decoded.args);
              return (observation: output, isError: false);
            } catch (e) {
              return (
                observation: 'Error running ${tool.name}: $e',
                isError: true,
              );
            }
          }),
        );
        for (var i = 0; i < toolCalls.length; i++) {
          final call = toolCalls[i];
          final res = results[i];
          recentSignatures.add(batchSignatures[i]);
          if (recentSignatures.length > 3) {
            recentSignatures.removeAt(0);
          }
          if (res.isError || res.observation.trimLeft().startsWith('Error:')) {
            lastStepHadToolError = true;
          } else {
            successfulToolCalls++;
          }
          yield AgentToolCallCompletedEvent(
            call,
            res.observation,
            res.isError || res.observation.trimLeft().startsWith('Error:'),
          );
          messages.add(
            ChatMessage(
              id: _uuid.v4(),
              role: MessageRole.tool,
              content: res.observation,
              toolCallId: call.id,
              toolName: call.name,
              createdAt: DateTime.now(),
            ),
          );
        }
        if (cancelToken?.isCancelled ?? false) {
          cancelled = true;
          break;
        }
        continue;
      }

      yield AgentStatusEvent(
        'Executing ${toolCalls.length} tool '
        'call${toolCalls.length > 1 ? 's' : ''}…',
      );

      for (var i = 0; i < toolCalls.length; i++) {
        final call = toolCalls[i];
        if (cancelToken?.isCancelled ?? false) {
          cancelled = true;
          break;
        }

        yield AgentToolCallStartedEvent(call);
        final tool = resolvedTools[i];

        String observation;
        var isError = false;

        if (tool == null) {
          observation = 'Error: unknown tool "${call.name}".';
          isError = true;
        } else {
          // --- Confirmation gate ---
          if (needsConfirmationFor(tool)) {
            final decision = await requestConfirmation(tool, call);
            switch (decision) {
              case ConfirmResult.allowAlways:
                approved.add(tool.name);
              case ConfirmResult.allow:
                break;
              case ConfirmResult.deny:
                observation =
                    'The user denied permission to run "${tool.name}". '
                    'Do not retry; explain the limitation instead.';
                isError = true;
                yield AgentToolCallDeniedEvent(call);
                messages.add(
                  ChatMessage(
                    id: _uuid.v4(),
                    role: MessageRole.tool,
                    content: observation,
                    toolCallId: call.id,
                    toolName: call.name,
                    createdAt: DateTime.now(),
                  ),
                );
                continue;
            }
          }

          // --- Loop guard (3 consecutive calls to the same target) ---
          // Normalise read-like calls by file path: `readFile(path, L1-60)`,
          // `readFile(path, L100-200)` and `readFile(path)` are the SAME
          // operation for loop-detection purposes. Weak models otherwise
          // re-read one file a dozen times with slightly different ranges.
          final signature = _loopSignature(call.name, call.argumentsJson);
          recentSignatures.add(signature);
          if (recentSignatures.length > 3) {
            recentSignatures.removeAt(0);
          }
          final isLooping =
              recentSignatures.length == 3 &&
              recentSignatures.every((s) => s == signature);

          if (isLooping) {
            observation =
                'Loop detected: "${tool.name}" was called 3 times in a row '
                'with the same target. DO NOT repeat it — change approach '
                '(different command or tool), read the last error carefully, '
                'check what was already tried above, or explain the blocker '
                'and stop.';
            isError = true;
          } else {
            // Repeated full reads are shortened inside the tool itself
            // (ALREADY READ + outline). Blocking them here made weak models
            // stop instead of editing.
            // --- Execute ---
            final decoded = _decodeArgsStrict(call.argumentsJson);
            if (decoded.error != null) {
              observation =
                  'Error: invalid JSON arguments for "${tool.name}": '
                  '${decoded.error}';
              isError = true;
            } else {
              try {
                observation = await tool.run(decoded.args);
              } catch (e) {
                observation = 'Error running ${tool.name}: $e';
                isError = true;
              }
            }
          }
        }

        final rawShowAsError =
            isError ||
            observation.trimLeft().startsWith('Error:') ||
            observation.trimLeft().startsWith('[FAILURE');
        if (rawShowAsError) {
          lastStepHadToolError = true;
          // Repeated-error loop guard: the same failure (exit code + error
          // line) surfacing 3 times — consecutive or interleaved with other
          // calls — means the current approach is stuck. Warn once, loudly.
          final sig = _errorSignature(observation);
          final count = errorSignatures[sig] = (errorSignatures[sig] ?? 0) + 1;
          if (count == 3) {
            observation =
                '$observation\n[Loop guard: this same error has now occurred '
                '3 times. Stop re-running variants of the same approach: '
                'read the full error, verify paths/URLs/versions directly '
                '(ls, grep the config, check the exact string), fix the '
                'root cause, or explain the blocker and stop.]';
          }
        }
        final showAsError = rawShowAsError;
        yield AgentToolCallCompletedEvent(call, observation, showAsError);
        messages.add(
          ChatMessage(
            id: _uuid.v4(),
            role: MessageRole.tool,
            content: observation,
            toolCallId: call.id,
            toolName: call.name,
            createdAt: DateTime.now(),
          ),
        );
      }

      if (cancelled) break;
    }

    // If loop finished and the last message was a tool result (i.e. model hasn't synthesized a conclusion),
    // request a final synthesis step without tools so the agent never finishes silently!
    // Skip this if a fatal error already ended the run.
    if (!cancelled && hadFatalError) {
      yield AgentRunFinishedEvent(cancelled);
      return;
    }
    if (!cancelled &&
        messages.isNotEmpty &&
        messages.last.role == MessageRole.tool) {
      yield AgentRunStartedEvent(maxSteps + 1);
      yield AgentBudgetExhaustedEvent(maxSteps);
      yield const AgentStatusEvent('Summarizing actions…');
      final finalBuffer = StringBuffer();
      try {
        await for (final event
            in provider
                .streamMessage(
                  ChatRequest(
                    messages: _compactMessagesForModel(
                      messages,
                      level: emergencyCompactionLevel,
                      maxTotalChars: maxContextChars,
                    ),
                    model: model,
                    params: params,
                    tools: const [],
                    cancelToken: cancelToken,
                  ),
                )
                .timeout(const Duration(minutes: 5))) {
          if (event is TextDeltaEvent) {
            finalBuffer.write(event.text);
            yield AgentTextDeltaEvent(event.text);
          } else if (event is UsageEvent) {
            yield AgentUsageEvent(event.usage);
          }
        }
        if (finalBuffer.isNotEmpty) {
          final summaryMessage = ChatMessage(
            id: _uuid.v4(),
            role: MessageRole.assistant,
            content: finalBuffer.toString(),
            createdAt: DateTime.now(),
          );
          yield AgentAssistantMessageEvent(summaryMessage);
        }
      } catch (e) {
        yield AgentRunErrorEvent('Не удалось подвести итог: $e');
        hadFatalError = true;
      }
    }

    yield AgentRunFinishedEvent(cancelled);
  }

  static bool _isRecoverableRequestError(String error) {
    final lower = error.toLowerCase();
    return _isContextOverflowError(error) ||
        lower.contains('invalid request parameter') ||
        lower.contains('param incorrect') ||
        lower.contains('messages with role') ||
        lower.contains('must be a response to a preceding message') ||
        lower.contains('tool_call_id');
  }

  /// Detects provider context-window / token-limit overflow errors across
  /// OpenAI, OpenRouter, Anthropic, Gemini, and local servers.
  static bool _isContextOverflowError(String error) {
    final lower = error.toLowerCase();
    return lower.contains('context_length_exceeded') ||
        lower.contains('maximum context length') ||
        lower.contains('context window') ||
        lower.contains('too many tokens') ||
        lower.contains('prompt is too long') ||
        lower.contains('input is too long') ||
        lower.contains('token limit') ||
        lower.contains('exceeds the model') ||
        lower.contains('request too large') ||
        lower.contains('http 413') ||
        lower.contains('status code 413');
  }

  /// Compacts older long tool observations and trims middle history if total
  /// context grows too large, while keeping system/user anchor and valid
  /// assistant(tool_calls)->tool pairing intact.
  ///
  /// [level] controls emergency aggressiveness: 0 = normal, 1 = half window,
  /// 2 = minimal window for context-overflow recovery.
  static List<ChatMessage> _compactMessagesForModel(
    List<ChatMessage> messages, {
    int level = 0,
    int maxTotalChars = 100000,
  }) {
    final keepRecent = switch (level) {
      >= 2 => 4,
      1 => 6,
      _ => 10,
    };
    final maxOldToolChars = switch (level) {
      >= 2 => 400,
      1 => 900,
      _ => 2400,
    };
    final keepHead = switch (level) {
      >= 2 => 220,
      1 => 500,
      _ => 1400,
    };
    final keepTail = switch (level) {
      >= 2 => 120,
      1 => 300,
      _ => 700,
    };
    final totalCap = switch (level) {
      >= 2 => maxTotalChars ~/ 5,
      1 => maxTotalChars ~/ 2,
      _ => maxTotalChars,
    };

    if (messages.length <= keepRecent) return messages;
    final cutoff = messages.length - keepRecent;

    final compacted = <ChatMessage>[
      for (var i = 0; i < messages.length; i++)
        if (i < cutoff &&
            messages[i].role == MessageRole.tool &&
            messages[i].content.length > maxOldToolChars)
          ChatMessage(
            id: messages[i].id,
            role: messages[i].role,
            content:
                '${messages[i].content.substring(0, keepHead)}\n'
                '...[compacted ${messages[i].content.length - keepHead - keepTail} chars to preserve context]...\n'
                '${messages[i].content.substring(messages[i].content.length - keepTail)}',
            toolCallId: messages[i].toolCallId,
            toolName: messages[i].toolName,
            createdAt: messages[i].createdAt,
          )
        else
          messages[i],
    ];

    var totalChars = 0;
    for (final m in compacted) {
      totalChars += m.content.length;
    }
    if (totalChars <= totalCap || compacted.length <= keepRecent + 2) {
      return compacted;
    }

    // Preserve system prompt (if any) + earliest user message, and recent messages.
    var startTrim = 0;
    while (startTrim < compacted.length &&
        (compacted[startTrim].role == MessageRole.system ||
            (startTrim <= 1 &&
                compacted[startTrim].role == MessageRole.user))) {
      startTrim++;
    }
    final keepTailStart = compacted.length - keepRecent;
    var dropEnd = startTrim;
    while (totalChars > totalCap && dropEnd < keepTailStart) {
      // Never orphan a tool message from its preceding assistant tool_calls message.
      totalChars -= compacted[dropEnd].content.length;
      dropEnd++;
      while (dropEnd < keepTailStart &&
          compacted[dropEnd].role == MessageRole.tool) {
        totalChars -= compacted[dropEnd].content.length;
        dropEnd++;
      }
    }
    if (dropEnd <= startTrim) return compacted;

    // Never start the tail with an orphaned tool result.
    while (dropEnd < compacted.length &&
        compacted[dropEnd].role == MessageRole.tool) {
      dropEnd++;
    }
    // And never end the head with an assistant that still has pending tool calls.
    while (dropEnd > startTrim &&
        compacted[dropEnd - 1].role == MessageRole.assistant &&
        compacted[dropEnd - 1].toolCalls.isNotEmpty) {
      dropEnd--;
    }

    if (dropEnd <= startTrim) return compacted;

    return [
      ...compacted.sublist(0, startTrim),
      ChatMessage(
        id: 'compacted_summary',
        role: MessageRole.system,
        content: _factualMiddleSummary(compacted.sublist(startTrim, dropEnd)),
        createdAt: DateTime.now(),
      ),
      ...compacted.sublist(dropEnd),
    ];
  }

  static String _oneLine(String s, int max) {
    final t = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return t.length > max ? '${t.substring(0, max)}…' : t;
  }

  /// Factual one-line-per-action digest of dropped middle messages, so the
  /// model keeps knowing what was already done/failed instead of starting
  /// over. Bounded to ~1800 chars; identical calls are listed once.
  static String _factualMiddleSummary(List<ChatMessage> dropped) {
    final buf = StringBuffer(
      '[Earlier ${dropped.length} intermediate messages were compacted. '
      'Facts preserved from them (do NOT repeat completed calls; continue '
      'from the last state):',
    );
    final seenCalls = <String>{};
    for (final m in dropped) {
      switch (m.role) {
        case MessageRole.user:
          buf.writeln('\n- USER: ${_oneLine(m.content, 160)}');
        case MessageRole.tool:
          final firstLine =
              m.content
                  .split('\n')
                  .where((l) => l.trim().isNotEmpty)
                  .firstOrNull ??
              '';
          buf.writeln(
            '\n- ${m.toolName ?? 'tool'} -> ${_oneLine(firstLine, 160)}',
          );
        case MessageRole.assistant:
          for (final tc in m.toolCalls) {
            if (seenCalls.add('${tc.name}:${tc.argumentsJson}')) {
              buf.writeln(
                '\n- CALLED ${tc.name} ${_oneLine(tc.argumentsJson, 120)}',
              );
            }
          }
          if (m.content.trim().isNotEmpty) {
            buf.writeln('\n- ASSISTANT: ${_oneLine(m.content, 160)}');
          }
        case MessageRole.system:
          break;
      }
      if (buf.length > 1800) break;
    }
    buf.write('\n]');
    return buf.toString();
  }

  static ({Map<String, dynamic> args, String? error}) _decodeArgsStrict(
    String json,
  ) {
    final trimmed = json.trim();
    if (trimmed.isEmpty) return (args: const {}, error: null);
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) {
        return (args: decoded, error: null);
      }
      if (decoded is Map) {
        return (args: Map<String, dynamic>.from(decoded), error: null);
      }
      return (
        args: const {},
        error: 'Expected a JSON object, got ${decoded.runtimeType}.',
      );
    } on FormatException catch (e) {
      return (args: const {}, error: e.message);
    }
  }
}

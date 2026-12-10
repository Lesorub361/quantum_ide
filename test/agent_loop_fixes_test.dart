import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/features/agent/data/agent_engine.dart';
import 'package:quantum_ide/features/agent/domain/agent_event.dart';
import 'package:quantum_ide/features/agent/domain/agent_tool.dart';
import 'package:quantum_ide/features/providers/domain/ai_provider.dart';
import 'package:quantum_ide/shared/widgets/confirm_action_sheet.dart';

class _FakeProvider implements AIProvider {
  _FakeProvider(this.onRequest);

  final List<ChatStreamEvent> Function(int callIndex) onRequest;
  final List<ChatRequest> requests = [];
  int _callCount = 0;

  @override
  String get configId => 'fake';

  @override
  String get displayName => 'Fake';

  @override
  bool get supportsTools => true;

  @override
  bool get supportsVision => false;

  @override
  Future<List<String>> listModels() async => const ['fake-model'];

  @override
  Stream<ChatStreamEvent> streamMessage(ChatRequest request) async* {
    requests.add(request);
    final events = onRequest(_callCount++);
    for (final e in events) {
      yield e;
    }
  }
}

AgentTool _tool(
  String name,
  Future<String> Function(Map<String, dynamic>) run,
) => AgentTool(
  name: name,
  description: name,
  inputSchema: const {'type': 'object', 'properties': {}},
  risk: name == 'runCommand' ? ToolRisk.destructive : ToolRisk.safe,
  run: run,
);

Future<List<AgentEvent>> _run(
  AIProvider provider, {
  required List<AgentTool> tools,
  List<ChatMessage> history = const [],
  int maxSteps = 10,
  int? maxContextChars,
}) {
  return AgentEngine(
        maxSteps: maxSteps,
        maxContextChars: maxContextChars ?? 100000,
      )
      .run(
        provider: provider,
        history: [
          const ChatMessage(id: 'u0', role: MessageRole.user, content: 'task'),
          ...history,
        ],
        model: 'fake-model',
        params: const GenerationParams(),
        tools: tools,
        policy: ConfirmationPolicy.autonomous,
        requestConfirmation: (_, _) async => ConfirmResult.allow,
      )
      .toList();
}

void main() {
  test('finish_reason=length retries the step with lowered reasoning instead '
      'of finishing with the truncated fragment', () async {
    var toolRuns = 0;
    final provider = _FakeProvider((idx) {
      if (idx == 0) {
        // Reasoning cut mid-word, budget exhausted, no tool call.
        return const [
          ReasoningDeltaEvent(
            'Let me check the current directory and try running it from the android',
          ),
          StreamDoneEvent('length'),
        ];
      }
      if (idx == 1) {
        return const [
          ToolCallsEvent([
            ToolCallInfo(
              id: 'c1',
              name: 'readFile',
              argumentsJson: '{"filePath":"test.dart"}',
            ),
          ]),
          StreamDoneEvent('tool_calls'),
        ];
      }
      return const [TextDeltaEvent('Done'), StreamDoneEvent('stop')];
    });

    final events = await _run(
      provider,
      tools: [
        _tool('readFile', (args) async {
          toolRuns++;
          return 'file content';
        }),
      ],
    );

    expect(toolRuns, 1);
    // Retry must have lowered the reasoning effort.
    expect(provider.requests[1].params.reasoningEffort, 'off');
    final finals = events.whereType<AgentAssistantMessageEvent>().toList();
    expect(finals, isNotEmpty);
    expect(finals.last.message.content, 'Done');
  });

  test(
    'repeated same error across different commands triggers loop guard',
    () async {
      final provider = _FakeProvider((idx) {
        if (idx < 4) {
          return [
            ToolCallsEvent([
              ToolCallInfo(
                id: 'c$idx',
                name: 'runCommand',
                argumentsJson: '{"command":"./gradlew assembleRelease v$idx"}',
              ),
            ]),
            const StreamDoneEvent('tool_calls'),
          ];
        }
        return const [TextDeltaEvent('Stopped'), StreamDoneEvent('stop')];
      });

      final events = await _run(
        provider,
        tools: [
          _tool(
            'runCommand',
            (args) async =>
                'Error: [Exit code: 1]\n'
                'java.io.FileNotFoundException: https://downloads.gradle.org/distributions/gradle-9.5.0-all.zip (404)',
          ),
        ],
      );

      final results = events
          .whereType<AgentToolCallCompletedEvent>()
          .map((e) => e.result)
          .toList();
      expect(results.length, 4);
      expect(results[0], isNot(contains('Loop guard')));
      expect(results[2], contains('Loop guard'));
      expect(results[2], contains('same error has now occurred 3 times'));
    },
  );

  test(
    'context compaction keeps a factual summary of dropped messages',
    () async {
      final history = <ChatMessage>[
        const ChatMessage(id: 's0', role: MessageRole.system, content: 'sys'),
        for (var i = 0; i < 8; i++) ...[
          ChatMessage(
            id: 'a$i',
            role: MessageRole.assistant,
            content: 'step $i',
            toolCalls: [
              ToolCallInfo(
                id: 'tc$i',
                name: i == 0 ? 'writeFile' : 'readFile',
                argumentsJson: '{"filePath":"lib/f$i.dart"}',
              ),
            ],
          ),
          ChatMessage(
            id: 't$i',
            role: MessageRole.tool,
            content: 'result $i ${'x' * 400}',
            toolCallId: 'tc$i',
            toolName: i == 0 ? 'writeFile' : 'readFile',
          ),
        ],
      ];
      final provider = _FakeProvider((idx) {
        return const [TextDeltaEvent('ok'), StreamDoneEvent('stop')];
      });

      await _run(
        provider,
        tools: const [],
        history: history,
        maxSteps: 3,
        maxContextChars: 600,
      );

      final sent = provider.requests.first.messages
          .map((m) => m.content)
          .join('\n---\n');
      expect(sent, contains('CALLED writeFile'));
      expect(sent, contains('lib/f0.dart'));
      expect(sent, isNot(contains('omitted to save tokens')));
    },
  );
}

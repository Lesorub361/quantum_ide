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
    final events = onRequest(_callCount++);
    for (final e in events) {
      yield e;
    }
  }
}

void main() {
  test('AgentEngine default maxSteps is 30', () {
    final engine = AgentEngine();
    expect(engine.maxSteps, 30);
  });

  test('AgentEngine respects custom maxSteps', () {
    final engine = AgentEngine(maxSteps: 50);
    expect(engine.maxSteps, 50);
  });

  test(
    'AgentEngine stops after maxSteps and emits budget exhausted event',
    () async {
      // Provider that always returns a tool call, forcing the loop to hit maxSteps
      final provider = _FakeProvider((idx) {
        if (idx < 5) {
          return const [
            ToolCallsEvent([
              ToolCallInfo(
                id: 'c1',
                name: 'readFile',
                argumentsJson: '{"filePath":"test.dart"}',
              ),
            ]),
            StreamDoneEvent(),
          ];
        }
        return const [TextDeltaEvent('Done'), StreamDoneEvent()];
      });

      final tool = AgentTool(
        name: 'readFile',
        description: 'Read a file',
        inputSchema: const {'type': 'object', 'properties': {}},
        risk: ToolRisk.safe,
        run: (args) async => 'file content',
      );

      final events = await AgentEngine(maxSteps: 3)
          .run(
            provider: provider,
            history: [
              ChatMessage(
                id: 'u1',
                role: MessageRole.user,
                content: 'Read files',
              ),
            ],
            model: 'fake-model',
            params: const GenerationParams(),
            tools: [tool],
            policy: ConfirmationPolicy.autonomous,
            requestConfirmation: (_, __) async => ConfirmResult.allow,
          )
          .toList();

      final budgetEvents = events.whereType<AgentBudgetExhaustedEvent>();
      expect(budgetEvents, isNotEmpty);
      expect(budgetEvents.first.maxSteps, 3);
    },
  );

  test(
    'Agent continues from interrupted turn when history includes tool results',
    () async {
      // Simulates "Continue" after budget exhaustion:
      // Previous turn ended with tool calls, now we resume
      var callCount = 0;
      final provider = _FakeProvider((idx) {
        callCount++;
        if (callCount == 1) {
          return const [TextDeltaEvent('Continuing...'), StreamDoneEvent()];
        }
        return const [TextDeltaEvent('Finished!'), StreamDoneEvent()];
      });

      final tool = AgentTool(
        name: 'readFile',
        description: 'Read a file',
        inputSchema: const {'type': 'object', 'properties': {}},
        risk: ToolRisk.safe,
        run: (args) async => 'file content',
      );

      final events = await AgentEngine(maxSteps: 10)
          .run(
            provider: provider,
            history: [
              ChatMessage(
                id: 'u1',
                role: MessageRole.user,
                content: 'Read files',
              ),
              ChatMessage(
                id: 'a1',
                role: MessageRole.assistant,
                content: 'Reading...',
                toolCalls: [
                  const ToolCallInfo(
                    id: 'tc1',
                    name: 'readFile',
                    argumentsJson: '{"filePath":"test.dart"}',
                  ),
                ],
              ),
              ChatMessage(
                id: 't1',
                role: MessageRole.tool,
                content: 'file content from previous turn',
                toolCallId: 'tc1',
                toolName: 'readFile',
              ),
              ChatMessage(
                id: 'u2',
                role: MessageRole.user,
                content: 'Continue',
              ),
            ],
            model: 'fake-model',
            params: const GenerationParams(),
            tools: [tool],
            policy: ConfirmationPolicy.autonomous,
            requestConfirmation: (_, __) async => ConfirmResult.allow,
          )
          .toList();

      final finalMsg = events
          .whereType<AgentAssistantMessageEvent>()
          .lastOrNull;
      expect(finalMsg, isNotNull);
      expect(finalMsg!.message.content, contains('Continuing'));
    },
  );
}

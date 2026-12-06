import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/features/agent/data/agent_engine.dart';
import 'package:quantum_ide/features/agent/data/inline_tool_calls.dart';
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
    for (final event in onRequest(_callCount++)) {
      yield event;
    }
  }
}

void main() {
  const sample = '''
Смотрю манифест.
<tool_call><function=runCommand><parameter=command>cd /root/projects/Quantum && aapt dump xmltree</parameter></function></tool_call>
<tool_call><function=runCommand><parameter=command>unzip -l app.apk</parameter></function></tool_call>
Готово.
''';

  test('MiMo XML tool calls are parsed and hidden from the answer', () {
    final parsed = InlineToolCalls.parse(sample);
    expect(parsed.calls, hasLength(2));
    expect(parsed.calls.first.name, 'runCommand');
    expect(parsed.calls.first.argumentsJson, contains('aapt dump xmltree'));
    expect(parsed.calls.last.argumentsJson, contains('unzip -l app.apk'));
    expect(parsed.visibleText, isNot(contains('tool_call')));
    expect(parsed.visibleText, contains('Смотрю манифест.'));
    expect(parsed.visibleText, contains('Готово.'));
  });

  test('an unclosed tool call is still parsed and not shown', () {
    const raw =
        '<tool_call><function=runCommand><parameter=command>ls -la';
    final parsed = InlineToolCalls.parse(raw);
    expect(parsed.calls, hasLength(1));
    expect(parsed.calls.single.argumentsJson, contains('ls -la'));
    expect(parsed.visibleText, isEmpty);
  });

  test('JSON tool_call blocks are parsed', () {
    const raw =
        '<tool_call>{"name":"readFile","arguments":{"filePath":"lib/main.dart"}}</tool_call>';
    final parsed = InlineToolCalls.parse(raw);
    expect(parsed.calls.single.name, 'readFile');
    expect(parsed.calls.single.argumentsJson, contains('lib/main.dart'));
  });

  test('AgentEngine runs a text tool call instead of showing it', () async {
    final commands = <String>[];
    final provider = _FakeProvider((idx) {
      if (idx == 0) {
        return const [
          TextDeltaEvent(
            '<tool_call><function=runCommand><parameter=command>echo hi</parameter></function></tool_call>',
          ),
          StreamDoneEvent(),
        ];
      }
      return const [
        TextDeltaEvent('Команда выполнена.'),
        StreamDoneEvent(),
      ];
    });
    final tool = AgentTool(
      name: 'runCommand',
      description: 'Run',
      inputSchema: const {'type': 'object'},
      risk: ToolRisk.safe,
      run: (args) async {
        commands.add(args['command'].toString());
        return 'hi';
      },
    );

    final events = await AgentEngine().run(
      provider: provider,
      history: [
        ChatMessage(id: 'u', role: MessageRole.user, content: 'проверь'),
      ],
      model: 'mimo',
      params: const GenerationParams(),
      tools: [tool],
      policy: ConfirmationPolicy.autonomous,
      requestConfirmation: (_, __) async => ConfirmResult.allow,
    ).toList();

    expect(commands, ['echo hi']);
    final started = events.whereType<AgentToolCallStartedEvent>().toList();
    expect(started, hasLength(1));
    expect(started.single.call.name, 'runCommand');
    final answer = events.whereType<AgentAssistantMessageEvent>().single;
    expect(answer.message.content, 'Команда выполнена.');
    expect(answer.message.content, isNot(contains('tool_call')));
  });
}

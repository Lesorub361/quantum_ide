import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_agent/quantum_agent.dart' as qa;
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/features/agent/data/agent_engine.dart';
import 'package:quantum_ide/features/agent/domain/agent_event.dart';
import 'package:quantum_ide/features/agent/domain/agent_tool.dart';
import 'package:quantum_ide/features/providers/domain/ai_provider.dart';
import 'package:quantum_ide/shared/widgets/confirm_action_sheet.dart';

class _FakeProvider implements AIProvider {
  _FakeProvider(this.onRequest);

  final List<ChatStreamEvent> Function(int index, ChatRequest req) onRequest;
  final requests = <ChatRequest>[];
  var _i = 0;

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
    for (final e in onRequest(_i++, request)) {
      yield e;
    }
  }
}

ChatMessage _user(String text) =>
    ChatMessage(id: 'u', role: MessageRole.user, content: text);

Stream<AgentEvent> _run(
  _FakeProvider provider,
  List<AgentTool> tools, {
  ConfirmationPolicy policy = ConfirmationPolicy.autonomous,
  Future<ConfirmResult> Function(AgentTool, ToolCallInfo)? confirm,
  int maxSteps = 40,
}) => AgentEngine(maxSteps: maxSteps).run(
  provider: provider,
  history: [_user('go')],
  model: 'fake-model',
  params: const GenerationParams(),
  tools: tools,
  policy: policy,
  requestConfirmation: confirm ?? (tool, call) async => ConfirmResult.allow,
);

AgentTool _tool(
  String name,
  Future<String> Function(Map<String, dynamic>) run, {
  ToolRisk risk = ToolRisk.safe,
}) => AgentTool(
  name: name,
  description: name,
  inputSchema: const {'type': 'object', 'properties': {}},
  risk: risk,
  run: run,
);

ToolCallsEvent _call(String id, String name, [String args = '{}']) =>
    ToolCallsEvent([ToolCallInfo(id: id, name: name, argumentsJson: args)]);

void main() {
  test('runs a tool, streams usage and returns the final answer', () async {
    final provider = _FakeProvider((i, req) {
      if (i == 0) return [_call('c1', 'echo', '{"x":1}'), const StreamDoneEvent()];
      return const [
        TextDeltaEvent('All done'),
        UsageEvent(UsageInfo(promptTokens: 10, completionTokens: 5)),
        StreamDoneEvent(),
      ];
    });
    final tool = _tool('echo', (a) async => 'pong ${a['x']}');
    final events = await _run(provider, [tool]).toList();

    expect(events.whereType<AgentToolCallCompletedEvent>().single.result,
        'pong 1');
    expect(events.whereType<AgentAssistantMessageEvent>().single.message.content,
        'All done');
    expect(events.whereType<AgentUsageEvent>(), isNotEmpty);
    expect(events.last, isA<AgentRunFinishedEvent>());
    expect((events.last as AgentRunFinishedEvent).cancelled, isFalse);
  });

  test('"Error:" results are flagged and not double-prefixed', () async {
    final provider = _FakeProvider((i, req) {
      if (i == 0) return [_call('c1', 'boom'), const StreamDoneEvent()];
      return const [TextDeltaEvent('ok'), StreamDoneEvent()];
    });
    final events = await _run(provider, [
      _tool('boom', (a) async => 'Error: it broke'),
    ]).toList();
    expect(events.whereType<AgentToolCallCompletedEvent>().single.isError,
        isTrue);
    final toolMsg = provider.requests.last.messages
        .lastWhere((m) => m.role == MessageRole.tool);
    expect(toolMsg.content, 'Error: it broke');
  });

  test('varied empty searches are stopped instead of looping', () async {
    var executed = 0;
    final provider = _FakeProvider((i, req) {
      if (req.tools.isEmpty) {
        return const [TextDeltaEvent('Stuck, need input'), StreamDoneEvent()];
      }
      return [_call('c$i', 'grep', '{"pattern":"p$i"}'), const StreamDoneEvent()];
    });
    final events = await _run(provider, [
      _tool('grep', (a) async {
        executed++;
        return 'No matches.';
      }),
    ]).toList();

    expect(executed, lessThan(10));
    expect(events.whereType<AgentStatusEvent>().map((e) => e.status),
        contains(contains('Агент застрял')));
    expect(events.whereType<AgentAssistantMessageEvent>().last.message.content,
        'Stuck, need input');
    expect(events.last, isA<AgentRunFinishedEvent>());
  });

  test('tool calls written into the text are recovered and stripped', () async {
    final provider = _FakeProvider((i, req) {
      if (i == 0) {
        return const [
          TextDeltaEvent(
            'Checking. <tool_call><function=echo><parameter=x>7'
            '</parameter></function></tool_call>',
          ),
          StreamDoneEvent(),
        ];
      }
      return const [TextDeltaEvent('done'), StreamDoneEvent()];
    });
    final events = await _run(provider, [
      _tool('echo', (a) async => 'got ${a['x']}'),
    ]).toList();
    expect(events.whereType<AgentToolCallCompletedEvent>().single.result,
        'got 7');
    final assistant = provider.requests.last.messages
        .firstWhere((m) => m.role == MessageRole.assistant);
    expect(assistant.content, 'Checking.');
  });

  test('risky tools ask for confirmation and respect a denial', () async {
    var ran = 0;
    final provider = _FakeProvider((i, req) {
      if (i == 0) return [_call('c1', 'wipe'), const StreamDoneEvent()];
      return const [TextDeltaEvent('ok'), StreamDoneEvent()];
    });
    var asked = 0;
    final events = await _run(
      provider,
      [
        _tool('wipe', (a) async {
          ran++;
          return 'wiped';
        }, risk: ToolRisk.destructive),
      ],
      policy: ConfirmationPolicy.destructiveOnly,
      confirm: (tool, call) async {
        asked++;
        return ConfirmResult.deny;
      },
    ).toList();
    expect(asked, 1);
    expect(ran, 0);
    expect(events.whereType<AgentToolCallDeniedEvent>(), hasLength(1));
  });

  test('step budget ends with a summary and the exhausted event', () async {
    final provider = _FakeProvider((i, req) {
      if (req.tools.isEmpty) {
        return const [TextDeltaEvent('summary'), StreamDoneEvent()];
      }
      return [_call('c$i', 'tick', '{"n":$i}'), const StreamDoneEvent()];
    });
    var n = 0;
    final events = await _run(
      provider,
      [_tool('tick', (a) async => 'v${n++}', risk: ToolRisk.destructive)],
      maxSteps: 3,
    ).toList();
    expect(events.whereType<AgentBudgetExhaustedEvent>(), hasLength(1));
    expect(events.whereType<AgentAssistantMessageEvent>().last.message.content,
        'summary');
  });

  test('Ask mode (no tools) sends zero tools including no readOutput', () async {
    final provider = _FakeProvider(
      (i, req) => const [TextDeltaEvent('Plain answer'), StreamDoneEvent()],
    );
    await _run(provider, const []).toList();
    expect(provider.requests.single.tools, isEmpty);
  });

  test('[Exit code: 1]\\n[FAILURE] build output is flagged as error', () async {
    final provider = _FakeProvider((i, req) {
      if (i == 0) {
        return [_call('c1', 'runCommand', '{"command":"flutter build apk"}'), const StreamDoneEvent()];
      }
      return const [TextDeltaEvent('handled'), StreamDoneEvent()];
    });
    final events = await _run(provider, [
      _tool(
        'runCommand',
        (a) async => '[Exit code: 1]\n[FAILURE]\nTarget android_aot_release_android-arm failed',
        risk: ToolRisk.destructive,
      ),
    ]).toList();
    expect(events.whereType<AgentToolCallCompletedEvent>().single.isError, isTrue);
  });

  test('empty shell grep loop behind cd prefix triggers stagnation escalation', () async {
    var runs = 0;
    final provider = _FakeProvider((i, req) {
      if (req.tools.isEmpty) {
        return const [TextDeltaEvent('Need user help'), StreamDoneEvent()];
      }
      return [
        _call(
          'c$i',
          'runCommand',
          '{"command":"cd /root/flutter && grep -rln \\"flag_$i\\" packages/"}',
        ),
        const StreamDoneEvent(),
      ];
    });
    final events = await _run(provider, [
      _tool(
        'runCommand',
        (a) async {
          runs++;
          return '[Exit code: 1]\n(command completed with exit code 1 and no output)';
        },
        risk: ToolRisk.destructive,
      ),
    ]).toList();
    expect(runs, 6);
    expect(
      events.whereType<AgentStatusEvent>().map((e) => e.status),
      contains(contains('Агент застрял')),
    );
    expect(
      events.whereType<AgentAssistantMessageEvent>().last.message.content,
      'Need user help',
    );
  });

  test('extraCoreTools (useSkill + updatePlan + searchTools) work end-to-end', () async {
    final registry = qa.SkillRegistry(
      builtins: const [
        qa.Skill(
          id: 'apk-fix',
          name: 'APK Fix',
          description: 'Fix APK builds',
          instructions: 'Run flutter build apk --release -v first.',
        ),
      ],
    );
    final planStore = qa.PlanStore();
    final provider = _FakeProvider((i, req) {
      if (i == 0) {
        return [
          _call('c1', 'useSkill', '{"name":"apk-fix"}'),
          const StreamDoneEvent(),
        ];
      }
      if (i == 1) {
        return [
          _call(
            'c2',
            'updatePlan',
            '{"items":[{"step":"Run verbose build","status":"in_progress"}]}',
          ),
          const StreamDoneEvent(),
        ];
      }
      return const [TextDeltaEvent('Ready'), StreamDoneEvent()];
    });

    final events = await AgentEngine().run(
      provider: provider,
      history: [_user('build apk')],
      model: 'fake-model',
      params: const GenerationParams(),
      tools: const [],
      extraCoreTools: [
        qa.UseSkillTool(registry),
        qa.UpdatePlanTool(planStore),
      ],
      policy: ConfirmationPolicy.autonomous,
      requestConfirmation: (tool, call) async => ConfirmResult.allow,
    ).toList();

    final completed = events.whereType<AgentToolCallCompletedEvent>().toList();
    expect(completed, hasLength(2));
    expect(completed[0].result, contains('flutter build apk --release -v'));
    expect(planStore.items.single.step, 'Run verbose build');
    expect(planStore.items.single.status, qa.PlanItemStatus.inProgress);
  });
}

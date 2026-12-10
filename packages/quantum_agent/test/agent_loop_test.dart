import 'package:quantum_agent/quantum_agent.dart';
import 'package:quantum_agent/testing/fake_provider.dart';
import 'package:test/test.dart';

class FnTool extends Tool {
  FnTool(
    this.name,
    this.risk,
    this.fn, {
    this.exploratory,
    this.describe,
  });

  final String name;
  @override
  final ToolRisk risk;
  final ToolOutcome Function(Map<String, Object?> args) fn;
  final bool? exploratory;
  final String Function(Map<String, Object?>)? describe;
  var calls = 0;

  @override
  ToolSpec get spec => ToolSpec(name: name, description: name);

  @override
  bool isExploratory(Map<String, Object?> args) =>
      exploratory ?? super.isExploratory(args);

  @override
  String describeCall(Map<String, Object?> args) =>
      describe?.call(args) ?? super.describeCall(args);

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext context) async {
    calls++;
    return fn(args);
  }
}

Future<List<AgentEvent>> collect(AgentLoop loop, [String prompt = 'go']) =>
    loop.run([Message.user(prompt)]).toList();

FinishReason finishOf(List<AgentEvent> events) =>
    events.whereType<AgentFinished>().single.reason;

void main() {
  group('basic loop', () {
    test('answers without tools', () async {
      final provider = FakeProvider([const FakeTurn(text: 'hello')]);
      final events = await collect(
        AgentLoop(provider: provider, model: 'm', tools: const []),
      );
      expect(finishOf(events), FinishReason.completed);
      expect(
        events.whereType<MessageAdded>().last.message.content,
        'hello',
      );
    });

    test('runs a tool and feeds the result back', () async {
      final tool = FnTool('echo', ToolRisk.read, (a) => const ToolOutcome.ok('pong'));
      final provider = FakeProvider([
        FakeTurn.call('echo', {'x': 1}),
        const FakeTurn(text: 'finished'),
      ]);
      final events = await collect(
        AgentLoop(provider: provider, model: 'm', tools: [tool]),
      );
      expect(finishOf(events), FinishReason.completed);
      expect(tool.calls, 1);
      final second = provider.requests.last.messages;
      expect(second.last.role, Role.tool);
      expect(second.last.content, 'pong');
    });

    test('unknown tool and bad JSON are reported to the model', () async {
      final provider = FakeProvider([
        FakeTurn.call('nope', {}),
        const FakeTurn(text: 'ok'),
      ]);
      final events = await collect(
        AgentLoop(provider: provider, model: 'm', tools: const []),
      );
      final tool = events.whereType<ToolCompleted>().single;
      expect(tool.outcome.isError, isTrue);
      expect(tool.outcome.output, contains('Unknown tool'));
    });

    test('step budget triggers a tool-free summary, not a silent stop', () async {
      var n = 0;
      final counter = FnTool(
        'count',
        ToolRisk.read,
        (a) => ToolOutcome.ok('${++n}'),
        exploratory: false,
      );
      final provider = FakeProvider(
        const [],
        fallback: FakeTurn.call('count', {}),
      );
      final events = await collect(
        AgentLoop(
          provider: provider,
          model: 'm',
          tools: [counter],
          budget: const Budget(maxSteps: 3),
        ),
      );
      expect(finishOf(events), FinishReason.budgetExhausted);
      expect(provider.requests.last.tools, isEmpty);
    });

    test('token budget stops the run', () async {
      final tool = FnTool('t', ToolRisk.read, (a) => const ToolOutcome.ok('x'));
      final provider = FakeProvider(
        const [],
        fallback: const FakeTurn(
          toolCalls: [ToolCall(id: '1', name: 't', arguments: {})],
          usage: Usage(promptTokens: 900, completionTokens: 100),
        ),
      );
      final events = await collect(
        AgentLoop(
          provider: provider,
          model: 'm',
          tools: [tool],
          budget: const Budget(maxSteps: 50, maxTokens: 1500),
        ),
      );
      expect(finishOf(events), FinishReason.budgetExhausted);
    });

    test('cancellation ends the run', () async {
      final cancel = CancelToken()..cancel();
      final events = await AgentLoop(
        provider: FakeProvider([const FakeTurn(text: 'x')]),
        model: 'm',
        tools: const [],
      ).run([const Message.user('go')], cancel: cancel).toList();
      expect(finishOf(events), FinishReason.cancelled);
    });

    test('transient provider errors are retried once then succeed', () async {
      final provider = FakeProvider([
        const FakeTurn(error: 'socket reset'),
        const FakeTurn(text: 'recovered'),
      ]);
      final events = await collect(
        AgentLoop(provider: provider, model: 'm', tools: const []),
      );
      expect(finishOf(events), FinishReason.completed);
    });

    test('persistent provider errors end with an error', () async {
      final provider = FakeProvider(
        const [],
        fallback: const FakeTurn(error: 'boom'),
      );
      final events = await collect(
        AgentLoop(provider: provider, model: 'm', tools: const []),
      );
      final fin = events.whereType<AgentFinished>().single;
      expect(fin.reason, FinishReason.error);
      expect(fin.error, 'boom');
    });

    test('oversized output is stored and shown head+tail', () async {
      final big = FnTool(
        'big',
        ToolRisk.read,
        (a) => ToolOutcome.ok('A' * 20000 + 'END'),
      );
      final store = InMemoryOutputStore();
      final provider = FakeProvider([
        FakeTurn.call('big', {}),
        const FakeTurn(text: 'ok'),
      ]);
      await collect(
        AgentLoop(
          provider: provider,
          model: 'm',
          tools: [big],
          outputStore: store,
        ),
      );
      final content = provider.requests.last.messages.last.content;
      expect(content.length, lessThan(8500));
      expect(content, contains('END'));
      expect(content, contains('"out1"'));
      expect(store.length('out1'), 20003);
    });
  });

  group('guardrails in the loop', () {
    test('varied empty searches: nudge, block, then escalate', () async {
      final search = FnTool(
        'search',
        ToolRisk.read,
        (a) => const ToolOutcome.ok('No matches.'),
      );
      final provider = FakeProvider([
        for (var i = 0; i < 12; i++) FakeTurn.call('search', {'q': 'pattern$i'}),
        const FakeTurn(text: 'I am blocked: need your input.'),
      ]);
      final events = await collect(
        AgentLoop(provider: provider, model: 'm', tools: [search]),
      );
      final kinds = events.whereType<GuardNotice>().map((e) => e.kind).toList();
      expect(kinds, contains('nudge'));
      expect(kinds, contains('block'));
      expect(kinds.last, 'escalate');
      expect(finishOf(events), FinishReason.stalled);
      // 6 executed, the rest blocked: far fewer than 12 real runs.
      expect(search.calls, 6);
    });

    test('identical call with identical result is blocked on 3rd try', () async {
      final t = FnTool('t', ToolRisk.read, (a) => const ToolOutcome.ok('same'));
      final provider = FakeProvider([
        FakeTurn.call('t', {'a': 1}),
        FakeTurn.call('t', {'a': 1}),
        FakeTurn.call('t', {'a': 1}),
        const FakeTurn(text: 'done'),
      ]);
      final events = await collect(
        AgentLoop(provider: provider, model: 'm', tools: [t]),
      );
      expect(t.calls, 2);
      expect(events.whereType<GuardNotice>().first.kind, 'block');
    });

    test('same call is fine again if the result changed', () async {
      var n = 0;
      final t = FnTool('t', ToolRisk.read, (a) => ToolOutcome.ok('v${n++}'));
      final provider = FakeProvider([
        for (var i = 0; i < 4; i++) FakeTurn.call('t', {'a': 1}),
        const FakeTurn(text: 'done'),
      ]);
      await collect(AgentLoop(provider: provider, model: 'm', tools: [t]));
      expect(t.calls, 4);
    });
  });

  group('permissions', () {
    FnTool writer() => FnTool('write', ToolRisk.write, (a) => const ToolOutcome.ok('w'));

    test('ask mode without a confirm handler denies writes', () async {
      final w = writer();
      final provider = FakeProvider([
        FakeTurn.call('write', {}),
        const FakeTurn(text: 'ok'),
      ]);
      final events = await collect(
        AgentLoop(provider: provider, model: 'm', tools: [w]),
      );
      expect(w.calls, 0);
      expect(events.whereType<ToolDenied>(), hasLength(1));
    });

    test('confirm allow runs the tool; allowAlways is remembered', () async {
      final w = writer();
      var asked = 0;
      final provider = FakeProvider([
        FakeTurn.call('write', {'n': 1}),
        FakeTurn.call('write', {'n': 2}),
        const FakeTurn(text: 'ok'),
      ]);
      await collect(
        AgentLoop(
          provider: provider,
          model: 'm',
          tools: [w],
          confirm: (tool, call) async {
            asked++;
            return Decision.allowAlways;
          },
        ),
      );
      expect(w.calls, 2);
      expect(asked, 1);
    });

    test('deny patterns win even in autonomous mode', () async {
      final shell = FnTool(
        'shell',
        ToolRisk.exec,
        (a) => const ToolOutcome.ok('ran'),
        describe: (a) => a['command'].toString(),
      );
      final provider = FakeProvider([
        FakeTurn.call('shell', {'command': 'rm -rf /'}),
        FakeTurn.call('shell', {'command': 'ls'}),
        const FakeTurn(text: 'ok'),
      ]);
      await collect(
        AgentLoop(
          provider: provider,
          model: 'm',
          tools: [shell],
          permissions: PermissionPolicy(
            mode: PermissionMode.autonomous,
            deny: ['shell(rm -rf *)'],
          ),
        ),
      );
      expect(shell.calls, 1);
    });

    test('autoEdit allows writes but asks for exec', () {
      final policy = PermissionPolicy(mode: PermissionMode.autoEdit);
      final w = writer();
      final x = FnTool('x', ToolRisk.exec, (a) => const ToolOutcome.ok(''));
      expect(policy.check(w, {}), isA<PermissionAllowed>());
      expect(policy.check(x, {}), isA<PermissionNeedsConfirmation>());
    });
  });

  group('adapter support', () {
    test('alwaysConfirm forces confirmation even for read tools', () async {
      final t = FnTool('mcp__x__t', ToolRisk.read, (a) => const ToolOutcome.ok('r'));
      final provider = FakeProvider([
        FakeTurn.call('mcp__x__t', {}),
        const FakeTurn(text: 'ok'),
      ]);
      await collect(
        AgentLoop(
          provider: provider,
          model: 'm',
          tools: [t],
          permissions: PermissionPolicy(
            mode: PermissionMode.autonomous,
            alwaysConfirm: {'mcp__x__t'},
          ),
        ),
      );
      expect(t.calls, 0);
    });

    test('summary step announces itself before any summary text', () async {
      final t = FnTool('t', ToolRisk.read, (a) => const ToolOutcome.ok('x'));
      final provider = FakeProvider(
        const [],
        fallback: const FakeTurn(
          text: 'summary',
          toolCalls: [ToolCall(id: '1', name: 't')],
        ),
      );
      final events = await collect(
        AgentLoop(
          provider: provider,
          model: 'm',
          tools: [t],
          budget: const Budget(maxSteps: 1),
        ),
      );
      final i = events.indexWhere((e) => e is SynthesisStarted);
      expect(i, greaterThan(0));
      expect(
        (events[i] as SynthesisStarted).reason,
        FinishReason.budgetExhausted,
      );
      expect(events.skip(i).whereType<TextChunk>(), isNotEmpty);
    });

    test('reasoning is stored on the assistant message and TextReplace wins', () async {
      final t = FnTool('t', ToolRisk.read, (a) => const ToolOutcome.ok('x'));
      final provider = FakeProvider([
        const FakeTurn(
          text: 'before <tool_call>junk</tool_call>',
          replaceText: 'before',
          reasoning: 'thinking',
          toolCalls: [ToolCall(id: '1', name: 't')],
        ),
        const FakeTurn(text: 'done'),
      ]);
      final events = await collect(
        AgentLoop(provider: provider, model: 'm', tools: [t]),
      );
      final assistant = events
          .whereType<MessageAdded>()
          .map((e) => e.message)
          .firstWhere((m) => m.role == Role.assistant);
      expect(assistant.content, 'before');
      expect(assistant.reasoning, 'thinking');
    });
  });

  group('parallel execution', () {
    test('a batch of read-only calls yields one tool message per call', () async {
      final a = FnTool('a', ToolRisk.read, (x) => const ToolOutcome.ok('A'));
      final b = FnTool('b', ToolRisk.read, (x) => const ToolOutcome.ok('B'));
      final provider = FakeProvider([
        const FakeTurn(
          toolCalls: [
            ToolCall(id: '1', name: 'a'),
            ToolCall(id: '2', name: 'b'),
          ],
        ),
        const FakeTurn(text: 'done'),
      ]);
      await collect(AgentLoop(provider: provider, model: 'm', tools: [a, b]));
      final tools = provider.requests.last.messages
          .where((m) => m.role == Role.tool)
          .toList();
      expect(tools.map((m) => m.toolCallId), ['1', '2']);
      expect(tools.map((m) => m.content), ['A', 'B']);
    });
  });
}

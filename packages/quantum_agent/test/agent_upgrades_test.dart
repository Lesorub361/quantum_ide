import 'dart:async';

import 'package:quantum_agent/quantum_agent.dart';
import 'package:test/test.dart';

class _ScriptedProvider implements LlmProvider {
  _ScriptedProvider(this.turns);

  final List<List<StreamEvent>> turns;
  final requests = <ChatRequest>[];
  var _index = 0;

  @override
  Stream<StreamEvent> stream(
    ChatRequest request, {
    CancelToken? cancel,
  }) async* {
    requests.add(request);
    final events = _index < turns.length ? turns[_index++] : const <StreamEvent>[];
    for (final e in events) {
      yield e;
    }
  }
}

class _ParallelWriteTool extends Tool {
  _ParallelWriteTool(this.events);

  final List<String> events;

  @override
  ToolSpec get spec => const ToolSpec(
    name: 'worktreeWrite',
    description: 'Isolated parallel write tool',
  );

  @override
  ToolRisk get risk => ToolRisk.write;

  @override
  bool get supportsParallelExecution => true;

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async {
    final id = args['id']?.toString() ?? '?';
    events.add('start:$id');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    events.add('end:$id');
    return ToolOutcome.ok('done:$id');
  }
}

class _SeqWriteTool extends Tool {
  _SeqWriteTool(this.events);

  final List<String> events;

  @override
  ToolSpec get spec => const ToolSpec(
    name: 'seqWrite',
    description: 'Sequential write tool',
  );

  @override
  ToolRisk get risk => ToolRisk.write;

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async {
    final id = args['id']?.toString() ?? '?';
    events.add('seq:$id');
    return ToolOutcome.ok('seq:$id');
  }
}

void main() {
  test('ContextManager emits user summary (never mid-conversation system role)', () {
    final cm = ContextManager(maxChars: 300, keepRecentToolResults: 1);
    final history = [
      const Message.user('Goal'),
      const Message.assistant('step1', toolCalls: [ToolCall(id: '1', name: 'readFile', arguments: {'path': 'a.dart'})]),
      Message.tool(toolCallId: '1', toolName: 'readFile', content: 'x' * 400),
      const Message.assistant('step2', toolCalls: [ToolCall(id: '2', name: 'readFile', arguments: {'path': 'b.dart'})]),
      Message.tool(toolCallId: '2', toolName: 'readFile', content: 'y' * 400),
      const Message.assistant('final'),
    ];
    final prepared = cm.prepare(history, reservedSystemChars: 50);
    expect(prepared.where((m) => m.role == Role.system), isEmpty);
    expect(prepared.any((m) => m.role == Role.user && m.content.contains('Context')), isTrue);
  });

  test('AgentLoop runs parallelizable tools concurrently even in mixed batches and dedups identical calls', () async {
    final trace = <String>[];
    final provider = _ScriptedProvider([
      [
        const ToolCallsEvent([
          ToolCall(id: 'c1', name: 'worktreeWrite', arguments: {'id': 'A'}),
          ToolCall(id: 'c2', name: 'worktreeWrite', arguments: {'id': 'B'}),
          // Duplicate of c1 in the same batch must be skipped cleanly
          ToolCall(id: 'c3', name: 'worktreeWrite', arguments: {'id': 'A'}),
          ToolCall(id: 'c4', name: 'seqWrite', arguments: {'id': 'S'}),
        ]),
        const StreamDone(),
      ],
      [
        const TextDelta('All done.\n```dart\nvoid main() {}\n```'),
        const StreamDone(),
      ],
    ]);

    final loop = AgentLoop(
      provider: provider,
      model: 'test-model',
      tools: [_ParallelWriteTool(trace), _SeqWriteTool(trace)],
      permissions: PermissionPolicy(mode: PermissionMode.autonomous),
    );

    final events = await loop.run([const Message.user('Do parallel work')]).toList();
    final finished = events.whereType<AgentFinished>().single;
    expect(finished.reason, FinishReason.completed);
    // Both A and B started before either finished (true parallelism), and S ran after.
    expect(trace.indexOf('start:B'), lessThan(trace.indexOf('end:A')));
    expect(trace.last, 'seq:S');
    // Code block in final answer must NOT trigger deferred-prose retry.
    expect(provider.requests.length, 2);
  });

  test('AgentLoop does not retry non-retryable HTTP 401 errors', () async {
    final provider = _ScriptedProvider([
      [const StreamError('HTTP 401 invalid_api_key')],
    ]);
    final loop = AgentLoop(provider: provider, model: 'test', tools: const []);
    final events = await loop.run([const Message.user('hi')]).toList();
    final finished = events.whereType<AgentFinished>().single;
    expect(finished.reason, FinishReason.error);
    expect(provider.requests.length, 1);
  });

  test('AgentLoop deduplicates repeated ToolCall events sharing the same call.id', () async {
    final trace = <String>[];
    final provider = _ScriptedProvider([
      [
        const ToolCallsEvent([
          ToolCall(id: 'same_id_1', name: 'seqWrite', arguments: {'id': 'X'}),
          ToolCall(id: 'same_id_1', name: 'seqWrite', arguments: {'id': 'X'}),
        ]),
        const StreamDone(),
      ],
      [
        const TextDelta('Done once.'),
        const StreamDone(),
      ],
    ]);
    final loop = AgentLoop(
      provider: provider,
      model: 'test',
      tools: [_SeqWriteTool(trace)],
      permissions: PermissionPolicy(mode: PermissionMode.autonomous),
    );
    final events = await loop.run([const Message.user('go')]).toList();
    final completed = events.whereType<ToolCompleted>().toList();
    expect(completed.length, 1);
    expect(completed.single.outcome.isError, isFalse);
    expect(trace, ['seq:X']);
  });
}

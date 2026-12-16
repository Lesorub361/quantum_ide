import 'dart:io';

import 'package:quantum_agent/quantum_agent.dart';
import 'package:test/test.dart';

void main() {
  group('ContextManager', () {
    List<Message> history(int groups, int size) => [
      const Message.user('goal'),
      for (var i = 0; i < groups; i++) ...[
        Message.assistant('', toolCalls: [ToolCall(id: '$i', name: 't')]),
        Message.tool(toolCallId: '$i', toolName: 't', content: 'x' * size),
      ],
    ];

    test('shrinks old tool results but keeps recent ones intact', () {
      final out = ContextManager(
        maxChars: 1000000,
        keepRecentToolResults: 2,
      ).prepare(history(6, 2000));
      final tools = out.where((m) => m.role == Role.tool).toList();
      expect(tools.last.content.length, 2000);
      expect(tools[tools.length - 2].content.length, 2000);
      expect(tools.first.content.length, lessThan(600));
    });

    test('drops the middle without orphaning tool results', () {
      final src = history(10, 1000);
      final out = ContextManager(
        maxChars: 3000,
        keepRecentToolResults: 2,
      ).prepare(src);
      expect(out.first.content, 'goal');
      expect(out.any((m) => m.content.contains('omitted')), isTrue);
      expect(out.last.content, src.last.content);
      final ids = <String>{};
      for (final m in out) {
        for (final c in m.toolCalls) {
          ids.add(c.id);
        }
        if (m.role == Role.tool) expect(ids, contains(m.toolCallId));
      }
    });

    test('empty old results collapse to a marker', () {
      final h = [
        const Message.user('goal'),
        for (var i = 0; i < 5; i++) ...[
          Message.assistant('', toolCalls: [ToolCall(id: '$i', name: 't')]),
          Message.tool(toolCallId: '$i', toolName: 't', content: ''),
        ],
      ];
      final out = ContextManager(keepRecentToolResults: 1).prepare(h);
      expect(
        out.where((m) => m.content == '[empty result]'),
        hasLength(4),
      );
    });

    test('emergency level halves the budget', () {
      final src = history(10, 1000);
      final cm = ContextManager(maxChars: 12000, keepRecentToolResults: 2);
      final normal = cm.prepare(src);
      final tight = cm.prepare(src, level: 2);
      int size(List<Message> l) => l.fold(0, (s, m) => s + m.content.length);
      expect(size(tight), lessThan(size(normal)));
    });
  });

  group('truncateHeadTail', () {
    test('keeps the tail where build errors are', () {
      final t = truncateHeadTail('H' * 5000 + 'M' * 5000 + 'ERROR-AT-END');
      expect(t, endsWith('ERROR-AT-END'));
      expect(t, contains('omitted'));
    });
  });

  group('Guardrails', () {
    test('signature ignores key order and whitespace', () {
      expect(
        Guardrails.signature('t', {'a': 'x  y', 'b': 1}),
        Guardrails.signature('t', {'b': 1, 'a': 'x y'}),
      );
    });
  });

  group('file tools', () {
    late Directory dir;
    late Workspace ws;
    final ctx = ToolContext(outputStore: InMemoryOutputStore());

    setUp(() {
      dir = Directory.systemTemp.createTempSync('qa_test');
      ws = Workspace(dir.path);
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('write, read with window, edit', () async {
      await WriteFileTool(ws).run({'path': 'a/b.txt', 'content': 'l1\nl2\nl3'}, ctx);
      final read = await ReadFileTool(ws).run(
        {'path': 'a/b.txt', 'startLine': 2, 'endLine': 3},
        ctx,
      );
      expect(read.output, contains('2: l2'));
      expect(read.output, isNot(contains('1: l1')));

      final edit = await EditFileTool(ws).run(
        {'path': 'a/b.txt', 'oldString': 'l2', 'newString': 'L2'},
        ctx,
      );
      expect(edit.isError, isFalse);
      expect(File('${dir.path}/a/b.txt').readAsStringSync(), 'l1\nL2\nl3');
    });

    test('edit errors carry hints', () async {
      File('${dir.path}/f.txt').writeAsStringSync('x\nx\n');
      final multi = await EditFileTool(ws).run(
        {'path': 'f.txt', 'oldString': 'x', 'newString': 'y'},
        ctx,
      );
      expect(multi.isError, isTrue);
      expect(multi.hint, contains('unique'));
      final missing = await EditFileTool(ws).run(
        {'path': 'f.txt', 'oldString': 'zzz', 'newString': 'y'},
        ctx,
      );
      expect(missing.hint, contains('Re-read'));
    });

    test('paths outside the workspace are rejected', () async {
      final r = await ReadFileTool(ws).run({'path': '../../etc/passwd'}, ctx);
      expect(r.isError, isTrue);
      expect(r.output, contains('outside the workspace'));
    });

    test('grep and glob skip build dirs and report no matches clearly', () async {
      File('${dir.path}/lib/m.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync('void main() {}\n');
      File('${dir.path}/build/gen.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync('void main() {}\n');
      final g = await GrepTool(ws).run({'pattern': r'void\s+main'}, ctx);
      expect(g.output, contains('lib/m.dart:1'));
      expect(g.output, isNot(contains('build/')));
      final none = await GrepTool(ws).run({'pattern': 'nothing_here'}, ctx);
      expect(none.isEmptyResult, isTrue);
      final glob = await GlobTool(ws).run({'pattern': '**/*.dart'}, ctx);
      expect(glob.output, 'lib/m.dart');
    });

    test('rollback restores edited and removes created files', () async {
      File('${dir.path}/keep.txt').writeAsStringSync('orig');
      await EditFileTool(ws).run(
        {'path': 'keep.txt', 'oldString': 'orig', 'newString': 'changed'},
        ctx,
      );
      await WriteFileTool(ws).run({'path': 'new.txt', 'content': 'n'}, ctx);
      expect(ws.rollback(), 2);
      expect(File('${dir.path}/keep.txt').readAsStringSync(), 'orig');
      expect(File('${dir.path}/new.txt').existsSync(), isFalse);
    });

    test('readOutput pages saved output', () async {
      final store = InMemoryOutputStore();
      final id = store.save('0123456789');
      final r = await const ReadOutputTool().run(
        {'id': id, 'offset': 2, 'limit': 3},
        ToolContext(outputStore: store),
      );
      expect(r.output, startsWith('234'));
      expect(r.output, contains('next offset 5'));
    });

    test('shell: success, failure with hint, exploratory classification', () async {
      final tool = ShellTool(ws, processShellRunner(shell: 'sh'));
      final ok = await tool.run({'command': 'echo hi'}, ctx);
      expect(ok.output.trim(), 'hi');
      final bad = await tool.run({'command': 'echo oops; exit 3'}, ctx);
      expect(bad.isError, isTrue);
      expect(bad.output, contains('[exit code 3]'));
      expect(bad.hint, isNotNull);
      expect(tool.isExploratory({'command': 'grep -rn foo /x'}), isTrue);
      expect(tool.isExploratory({'command': 'flutter build apk'}), isFalse);
    });
  });

  group('Prompt cache & deferred tools', () {
    test('preserveCacheUntilBudget keeps prefix intact under 65% budget', () {
      final h = [
        const Message.user('goal'),
        for (var i = 0; i < 6; i++) ...[
          Message.assistant('', toolCalls: [ToolCall(id: '$i', name: 't')]),
          Message.tool(toolCallId: '$i', toolName: 't', content: 'x' * 2000),
        ],
      ];
      final preserved = ContextManager(
        maxChars: 100000,
        keepRecentToolResults: 2,
        preserveCacheUntilBudget: true,
      ).prepare(h);
      final firstTool = preserved.firstWhere((m) => m.role == Role.tool);
      expect(firstTool.content.length, 2000);

      // Once emergency level > 0 or over 65% of budget, compaction kicks in.
      final tight = ContextManager(
        maxChars: 15000,
        keepRecentToolResults: 2,
        preserveCacheUntilBudget: true,
      ).prepare(h);
      final shrunkFirst = tight.firstWhere((m) => m.role == Role.tool);
      expect(shrunkFirst.content.length, lessThan(600));
    });

    test('deferredTools are omitted initially, activated by searchTools, and preserve extended Usage', () async {
      final seenToolLists = <List<String>>[];
      var step = 0;
      final provider = _ScriptedUsageProvider((req) async* {
        seenToolLists.add([for (final t in req.tools) t.name]);
        step++;
        if (step == 1) {
          yield const UsageEvent(
            Usage(
              promptTokens: 3200,
              completionTokens: 120,
              reasoningTokens: 80,
              cachedTokens: 0,
              costUsd: 0.0012,
            ),
          );
          yield const ToolCallsEvent([
            ToolCall(
              id: 'c1',
              name: 'searchTools',
              arguments: {'query': 'github'},
            ),
          ]);
          yield const StreamDone();
        } else if (step == 2) {
          yield const UsageEvent(
            Usage(
              promptTokens: 3600,
              completionTokens: 90,
              reasoningTokens: 40,
              cachedTokens: 2800,
              costUsd: 0.0005,
            ),
          );
          yield const ToolCallsEvent([
            ToolCall(
              id: 'c2',
              name: 'mcp__github__list_issues',
              arguments: {'repo': 'quantum_ide'},
            ),
          ]);
          yield const StreamDone();
        } else {
          yield const UsageEvent(
            Usage(
              promptTokens: 3900,
              completionTokens: 50,
              reasoningTokens: 10,
              cachedTokens: 3400,
              costUsd: 0.0003,
            ),
          );
          yield const TextDelta('Done.');
          yield const StreamDone();
        }
      });

      final deferredMcp = _EchoTool(
        name: 'mcp__github__list_issues',
        description: 'Lists GitHub issues for a repository.',
      );
      final unusedDeferred = _EchoTool(
        name: 'mcp__playwright__click',
        description: 'Clicks a DOM element in browser.',
      );

      final loop = AgentLoop(
        provider: provider,
        model: 'test-model',
        tools: const [],
        deferredTools: [deferredMcp, unusedDeferred],
        permissions: PermissionPolicy(mode: PermissionMode.autonomous),
      );
      loop.registerTool(
        ToolSearchTool(
          () => loop.allToolSpecs,
          onActivated: loop.activateDeferredTools,
        ),
      );

      final usages = <Usage>[];
      final completedTools = <String>[];
      await for (final ev in loop.run(const [Message.user('check github issues')])) {
        if (ev is UsageUpdated) usages.add(ev.usage);
        if (ev is ToolCompleted) completedTools.add(ev.call.name);
      }

      // Step 1: ONLY searchTools is sent (0 deferred MCP schemas sent!).
      expect(seenToolLists[0], ['searchTools']);
      // Step 2: github tool was activated, playwright stays deferred!
      expect(seenToolLists[1], contains('mcp__github__list_issues'));
      expect(seenToolLists[1], isNot(contains('mcp__playwright__click')));
      expect(completedTools, ['searchTools', 'mcp__github__list_issues']);

      // Extended Usage fields forwarded accurately on every step.
      expect(usages, hasLength(3));
      expect(usages[0].reasoningTokens, 80);
      expect(usages[0].costUsd, closeTo(0.0012, 1e-6));
      expect(usages[1].cachedTokens, 2800);
      expect(usages[2].cachedTokens, 3400);
    });

    test(
        'searchTools omits schemas by default and activation cap evicts oldest',
        () async {
      final seenToolLists = <List<String>>[];
      var step = 0;
      final provider = _ScriptedUsageProvider((req) async* {
        seenToolLists.add([for (final t in req.tools) t.name]);
        step++;
        if (step == 1) {
          yield const ToolCallsEvent([
            ToolCall(
              id: 'c1',
              name: 'searchTools',
              arguments: {'query': 'mcp__srv'},
            ),
          ]);
          yield const StreamDone();
        } else {
          yield const TextDelta('Done.');
          yield const StreamDone();
        }
      });

      Tool echo(String n) => _EchoTool(name: n, description: 'desc');
      final loop = AgentLoop(
        provider: provider,
        model: 'test-model',
        tools: const [],
        deferredTools: [
          echo('mcp__srv__a'),
          echo('mcp__srv__b'),
          echo('mcp__srv__c'),
          echo('mcp__srv__d'),
        ],
        permissions: PermissionPolicy(mode: PermissionMode.autonomous),
        maxActivatedDeferredTools: 2,
      );
      loop.registerTool(
        ToolSearchTool(
          () => loop.allToolSpecs,
          onActivated: loop.activateDeferredTools,
        ),
      );

      String? searchOutput;
      await for (final ev in loop.run(const [Message.user('find srv tools')])) {
        if (ev is ToolCompleted && ev.call.name == 'searchTools') {
          searchOutput = ev.outcome.output;
        }
      }

      // Default search result is compact: names/descriptions, no schema JSON.
      expect(searchOutput, isNotNull);
      expect(searchOutput, contains('mcp__srv__a'));
      expect(searchOutput, isNot(contains('parameters')));
      expect(searchOutput, isNot(contains('"type":"object"')));
      // Cap of 2 activated tools: only the last two matched stay active.
      expect(seenToolLists[1], contains('mcp__srv__c'));
      expect(seenToolLists[1], contains('mcp__srv__d'));
      expect(seenToolLists[1], isNot(contains('mcp__srv__a')));
      expect(seenToolLists[1], isNot(contains('mcp__srv__b')));
    });

    test(
        'deferred tool can also be called directly by name or suffix without prior searchTools',
        () async {
      var step = 0;
      final provider = _ScriptedUsageProvider((req) async* {
        step++;
        if (step == 1) {
          yield const ToolCallsEvent([
            ToolCall(
              id: 'c1',
              name: 'analyze_files',
              arguments: {'repo': 'direct'},
            ),
          ]);
          yield const StreamDone();
        } else {
          yield const TextDelta('Analyzed.');
          yield const StreamDone();
        }
      });

      final deferredDart = _EchoTool(
        name: 'mcp__dart__analyze_files',
        description: 'Analyzes Dart project files.',
      );
      final loop = AgentLoop(
        provider: provider,
        model: 'test-model',
        tools: const [],
        deferredTools: [deferredDart],
        permissions: PermissionPolicy(mode: PermissionMode.autonomous),
      );

      final outputs = <String>[];
      await for (final ev in loop.run(const [Message.user('analyze')])) {
        if (ev is ToolCompleted) outputs.add(ev.outcome.output);
      }
      expect(outputs, ['ok:direct']);
    });

    test('Budget(maxSteps: null) runs unlimited steps and returns full AgentFinished.messages', () async {
      var step = 0;
      final provider = _ScriptedUsageProvider((req) async* {
        step++;
        if (step <= 45) {
          yield ToolCallsEvent([
            ToolCall(id: 'c$step', name: 'echo', arguments: {'repo': 'r$step'}),
          ]);
          yield const StreamDone();
        } else {
          yield const TextDelta('All 45 steps completed!');
          yield const StreamDone();
        }
      });

      final loop = AgentLoop(
        provider: provider,
        model: 'test-model',
        tools: [_EchoTool(name: 'echo', description: 'echo')],
        budget: const Budget(maxSteps: null),
        permissions: PermissionPolicy(mode: PermissionMode.autonomous),
      );

      AgentFinished? finished;
      await for (final ev in loop.run(const [Message.user('run 45 tasks')])) {
        if (ev is AgentFinished) finished = ev;
      }

      expect(finished, isNotNull);
      expect(finished!.reason, FinishReason.completed);
      expect(step, 46);
      expect(finished.messages.last.content, 'All 45 steps completed!');
      expect(finished.messages.length, greaterThan(45));
    });

    test('followUpMessages appends synthetic visual message right after tool results', () async {
      var step = 0;
      List<Message>? secondStepMessages;
      final provider = _ScriptedUsageProvider((req) async* {
        step++;
        if (step == 1) {
          yield const ToolCallsEvent([
            ToolCall(id: 'p1', name: 'preview', arguments: {'repo': 'home'}),
          ]);
          yield const StreamDone();
        } else {
          secondStepMessages = req.messages;
          yield const TextDelta('Looks clean!');
          yield const StreamDone();
        }
      });

      final loop = AgentLoop(
        provider: provider,
        model: 'test-model',
        tools: [_EchoTool(name: 'preview', description: 'render preview')],
        permissions: PermissionPolicy(mode: PermissionMode.autonomous),
        followUpMessages: (call, outcome) => call.name == 'preview'
            ? const [Message.user('[Visual preview attached]')]
            : const [],
      );

      await for (final _ in loop.run(const [Message.user('check UI')])) {}
      expect(secondStepMessages, isNotNull);
      expect(secondStepMessages!.last.role, Role.user);
      expect(secondStepMessages!.last.content, '[Visual preview attached]');
      expect(secondStepMessages![secondStepMessages!.length - 2].role, Role.tool);
    });

    test('beforeFinish Zero-Error Loop bounces agent back until diagnostics pass', () async {
      var step = 0;
      var gateChecks = 0;
      final provider = _ScriptedUsageProvider((req) async* {
        step++;
        if (step == 1) {
          yield const TextDelta('Done with broken syntax.');
          yield const StreamDone();
        } else {
          yield const TextDelta('Fixed all analyzer errors!');
          yield const StreamDone();
        }
      });

      final loop = AgentLoop(
        provider: provider,
        model: 'test-model',
        tools: const [],
        permissions: PermissionPolicy(mode: PermissionMode.autonomous),
        beforeFinish: () async {
          gateChecks++;
          if (gateChecks == 1) {
            return 'Analyzer found 1 error in main.dart: missing semicolon.';
          }
          return null;
        },
      );

      AgentFinished? finished;
      await for (final ev in loop.run(const [Message.user('fix app')])) {
        if (ev is AgentFinished) finished = ev;
      }
      expect(finished, isNotNull);
      expect(finished!.reason, FinishReason.completed);
      expect(step, 2);
      expect(gateChecks, 2);
      expect(finished.messages.last.content, 'Fixed all analyzer errors!');
    });
  });
}

class _ScriptedUsageProvider implements LlmProvider {
  _ScriptedUsageProvider(this._handler);
  final Stream<StreamEvent> Function(ChatRequest request) _handler;

  @override
  Stream<StreamEvent> stream(ChatRequest request, {CancelToken? cancel}) =>
      _handler(request);
}

class _EchoTool extends Tool {
  _EchoTool({required String name, required String description})
    : spec = ToolSpec(
        name: name,
        description: description,
        parameters: const {
          'type': 'object',
          'properties': {'repo': {'type': 'string'}},
        },
      );

  @override
  final ToolSpec spec;

  @override
  ToolRisk get risk => ToolRisk.read;

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async =>
      ToolOutcome.ok('ok:${args['repo'] ?? ''}');
}

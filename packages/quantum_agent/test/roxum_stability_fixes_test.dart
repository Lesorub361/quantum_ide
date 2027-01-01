import 'dart:async';

import 'package:quantum_agent/quantum_agent.dart';
import 'package:test/test.dart';

class _FnProvider implements LlmProvider {
  _FnProvider(this._fn);
  final Stream<StreamEvent> Function(ChatRequest req, int call) _fn;
  var calls = 0;
  final List<ChatRequest> requests = [];

  @override
  Stream<StreamEvent> stream(ChatRequest request, {CancelToken? cancel}) {
    requests.add(request);
    return _fn(request, calls++);
  }
}

class _DummyTool extends Tool {
  const _DummyTool(this.name, {this.risk = ToolRisk.read});
  final String name;
  @override
  final ToolRisk risk;

  @override
  ToolSpec get spec => ToolSpec(name: name, description: 'dummy');

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async =>
      const ToolOutcome.ok('ok');
}

void main() {
  group('Guardrails webSearch URL novelty', () {
    test('nudges at 3 and blocks at 5 repeated-URL searches even when queries differ', () {
      final g = Guardrails();
      const repeatedMedical =
          'Web search results for "q" (2 results):\n'
          '1. [Blood - Wikipedia](https://en.wikipedia.org/wiki/Blood)\n'
          '2. [ASH](https://ashpublications.org/blood)';

      // Call 1 introduces new URLs -> proceed.
      expect(
        g.afterCall(
          'webSearch',
          {'query': 'blood query 1'},
          exploratory: true,
          output: repeatedMedical,
          isEmptyResult: false,
          isError: false,
        ),
        isA<GuardProceed>(),
      );

      // Calls 2-4 return the exact same URLs under different query headers.
      GuardVerdict last = const GuardProceed();
      for (var i = 2; i <= 4; i++) {
        final output = repeatedMedical.replaceFirst('"q"', '"q$i"');
        last = g.afterCall(
          'webSearch',
          {'query': 'blood query $i'},
          exploratory: true,
          output: output,
          isEmptyResult: false,
          isError: false,
        );
      }
      expect(last, isA<GuardNudge>());
      expect((last as GuardNudge).message, contains('fetchWebPage'));

      // Two more non-novel calls -> streak hits 5 -> beforeCall blocks.
      for (var i = 5; i <= 6; i++) {
        g.afterCall(
          'webSearch',
          {'query': 'blood query $i'},
          exploratory: true,
          output: repeatedMedical.replaceFirst('"q"', '"q$i"'),
          isEmptyResult: false,
          isError: false,
        );
      }
      final blocked = g.beforeCall(
        'webSearch',
        {'query': 'blood query 7'},
        exploratory: true,
      );
      expect(blocked, isA<GuardBlock>());
      expect((blocked as GuardBlock).message, contains('fetchWebPage'));
    });

    test('low-relevance warning counts as no novelty even with fresh URLs', () {
      final g = Guardrails(searchNoNoveltyNudgeAt: 2, searchNoNoveltyBlockAt: 3);
      for (var i = 1; i <= 2; i++) {
        final v = g.afterCall(
          'webSearch',
          {'query': 'q$i'},
          exploratory: true,
          output:
              'Web search results for "q$i" (1 results, source: bing-rss-fallback):\n'
              '[Warning: low-relevance search results — missing query terms (anomalyco).]\n'
              '1. [Site](https://example.com/$i)',
          isEmptyResult: false,
          isError: false,
        );
        if (i == 2) expect(v, isA<GuardNudge>());
      }
    });
  });

  group('ToolSearchTool companion discovery', () {
    test('query "web search" surfaces and activates both webSearch and fetchWebPage', () async {
      final activated = <String>[];
      final tool = ToolSearchTool(
        () => const [
          ToolSpec(
            name: 'webSearch',
            description: 'Searches the live internet for docs and facts.',
          ),
          ToolSpec(
            name: 'fetchWebPage',
            description: 'Fetches a public URL over HTTP/HTTPS and extracts text.',
          ),
          ToolSpec(
            name: 'gitLog',
            description: 'Shows recent git commits.',
          ),
        ],
        onActivated: activated.addAll,
      );

      final res = await tool.run(
        {'query': 'web search'},
        const ToolContext(),
      );
      expect(res.output, contains('webSearch'));
      expect(res.output, contains('fetchWebPage'));
      expect(activated, containsAll(['webSearch', 'fetchWebPage']));
    });
  });

  group('AgentLoop timeout, fallback, reasoning loop & finish budget', () {
    test('retries once on inactivityTimeout and formats duration accurately', () async {
      final provider = _FnProvider((req, call) {
        if (call == 0) {
          // Hang past inactivityTimeout.
          return Stream.fromFuture(
            Future<StreamEvent>.delayed(
              const Duration(milliseconds: 250),
              () => const StreamDone(),
            ),
          );
        }
        return Stream.fromIterable(const [
          TextDelta('Recovered!'),
          StreamDone(),
        ]);
      });

      final loop = AgentLoop(
        provider: provider,
        model: 'slow-model',
        tools: const [],
        reasoningEffort: 'medium',
        inactivityTimeout: const Duration(milliseconds: 60),
      );

      final events = await loop.run(const [Message.user('hi')]).toList();
      final finished = events.whereType<AgentFinished>().single;
      expect(finished.reason, FinishReason.completed);
      expect(provider.calls, 2);
      expect(provider.requests[1].reasoningEffort, 'low');
    });

    test('advances FallbackLlmProvider after repeated inactivityTimeout', () async {
      final primary = _FnProvider(
        (req, call) => Stream.fromFuture(
          Future<StreamEvent>.delayed(
            const Duration(milliseconds: 250),
            () => const StreamDone(),
          ),
        ),
      );
      final backup = _FnProvider(
        (req, call) => Stream.fromIterable(const [
          TextDelta('Backup answered'),
          StreamDone(),
        ]),
      );
      final fallback = FallbackLlmProvider([
        FallbackTarget(model: 'primary', provider: primary),
        FallbackTarget(model: 'backup', provider: backup),
      ]);

      final loop = AgentLoop(
        provider: fallback,
        model: 'primary',
        tools: const [],
        inactivityTimeout: const Duration(milliseconds: 50),
      );

      final events = await loop.run(const [Message.user('hi')]).toList();
      final finished = events.whereType<AgentFinished>().single;
      expect(finished.reason, FinishReason.completed);
      expect(backup.calls, 1);
    });

    test('detects repeated reasoning loops', () {
      const sentence =
          'The search results are returning medical content instead of the programming language. ';
      expect(AgentLoop.looksLikeReasoningLoop(sentence * 12), isTrue);
      expect(
        AgentLoop.looksLikeReasoningLoop('Step one check files. Step two edit code.'),
        isFalse,
      );
    });

    test('grants finishBudgetSteps only while hasPendingFixes is true', () async {
      var fixed = false;
      final provider = _FnProvider((req, call) {
        if (call < 3) {
          return Stream.fromIterable([
            ToolCallsEvent([ToolCall(id: 'c$call', name: 'editFile')]),
            const StreamDone(),
          ]);
        }
        fixed = true;
        return Stream.fromIterable(const [
          TextDelta('Verified cleanly'),
          StreamDone(),
        ]);
      });

      final loop = AgentLoop(
        provider: provider,
        model: 'm',
        tools: const [_DummyTool('editFile', risk: ToolRisk.write)],
        budget: const Budget(maxSteps: 2, finishBudgetSteps: 3),
        hasPendingFixes: () => !fixed,
      );

      final events = await loop.run(const [Message.user('refactor')]).toList();
      final finished = events.whereType<AgentFinished>().single;
      expect(finished.reason, FinishReason.completed);
      expect(fixed, isTrue);
    });
  });

  group('ContextManager duplicate tool output deduplication', () {
    test('replaces 3rd+ identical webSearch outputs even with different headers', () {
      const body =
          '1. [Blood - Wikipedia](https://en.wikipedia.org/wiki/Blood)\n'
          '   Jawed vertebrates have an adaptive immune system based largely on white blood cells.\n'
          '2. [ASH](https://ashpublications.org/blood)\n'
          '   Hematology journal covering blood disorders and clinical trials worldwide.';
      final history = <Message>[
        const Message.user('find blood language'),
        for (var i = 0; i < 4; i++) ...[
          Message.assistant(
            '',
            toolCalls: [ToolCall(id: 'tc$i', name: 'webSearch')],
          ),
          Message.tool(
            toolCallId: 'tc$i',
            toolName: 'webSearch',
            content: 'Web search results for "query $i" (2 results):\n\n$body',
          ),
        ],
      ];

      final cm = ContextManager(
        maxChars: 100000,
        preserveCacheUntilBudget: true,
      );
      final prepared = cm.prepare(history);
      final toolMsgs = prepared.where((m) => m.role == Role.tool).toList();
      expect(toolMsgs[0].content, contains('Wikipedia'));
      expect(toolMsgs[1].content, contains('Wikipedia'));
      expect(toolMsgs[2].content, contains('Duplicate webSearch output (#3)'));
      expect(toolMsgs[3].content, contains('Duplicate webSearch output (#4)'));
    });
  });
}

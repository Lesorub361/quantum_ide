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
}

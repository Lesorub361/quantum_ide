import 'dart:io';

import 'package:quantum_agent/quantum_agent.dart';
import 'package:quantum_agent/testing/fake_provider.dart';
import 'package:test/test.dart';

class _FnTool extends Tool {
  _FnTool(this.name, this.risk, this.fn);

  final String name;
  @override
  final ToolRisk risk;
  final ToolOutcome Function(Map<String, Object?>) fn;
  var calls = 0;

  @override
  ToolSpec get spec => ToolSpec(name: name, description: 'Tool $name');

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async {
    calls++;
    return fn(args);
  }
}

class _RecordingHooks extends AgentHooks {
  final log = <String>[];
  FinishReason? stoppedWith;

  @override
  HookDecision beforeTool(ToolCall call, Tool tool) {
    log.add('before:${call.name}:${call.arguments}');
    if (call.arguments['block'] == true) {
      return const HookBlock('Blocked by policy hook', hint: 'Try safe mode');
    }
    if (call.arguments['rewrite'] == true) {
      return const HookModifyArgs({'x': 42});
    }
    return const HookProceed();
  }

  @override
  ToolOutcome afterTool(ToolCall call, Tool tool, ToolOutcome outcome) {
    log.add('after:${call.name}:${outcome.output}');
    return ToolOutcome.ok('${outcome.output} [hooked]');
  }

  @override
  void onStop(FinishReason reason, List<Message> messages) {
    stoppedWith = reason;
    log.add('stop:${reason.name}');
  }
}

void main() {
  group('AgentHooks', () {
    test('modifies args, enriches output, blocks calls and fires onStop', () async {
      final t = _FnTool(
        'echo',
        ToolRisk.read,
        (a) => ToolOutcome.ok('x=${a['x']}'),
      );
      final hooks = _RecordingHooks();
      final provider = FakeProvider([
        FakeTurn.call('echo', {'rewrite': true}, id: 'c1'),
        FakeTurn.call('echo', {'block': true}, id: 'c2'),
        const FakeTurn(text: 'done'),
      ]);

      final events = await AgentLoop(
        provider: provider,
        model: 'm',
        tools: [t],
        hooks: CompositeHooks([hooks]),
      ).run([const Message.user('go')]).toList();

      expect(t.calls, 1);
      final completed = events.whereType<ToolCompleted>().toList();
      expect(completed[0].outcome.output, 'x=42 [hooked]');
      expect(completed[1].outcome.isError, isTrue);
      expect(completed[1].outcome.output, contains('Blocked by policy hook'));
      expect(hooks.stoppedWith, FinishReason.completed);
      expect(hooks.log.last, 'stop:completed');
    });
  });

  group('SkillRegistry and UseSkillTool', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('qa_skills'));
    tearDown(() => tmp.deleteSync(recursive: true));

    test('discovers global + workspace skills with workspace override and resources', () async {
      final globalSkill = Directory('${tmp.path}/global/deploy')
        ..createSync(recursive: true);
      File('${globalSkill.path}/SKILL.md').writeAsStringSync('''
---
name: Global Deploy
description: Global version
---
Global instructions.
''');
      final wsSkill = Directory('${tmp.path}/ws/deploy')
        ..createSync(recursive: true);
      File('${wsSkill.path}/SKILL.md').writeAsStringSync('''
---
name: Project Deploy
description: Project-specific deployment workflow
keywords: [deploy, release]
---
Run release checklist first.
''');
      File('${wsSkill.path}/scripts/check.sh')
        ..createSync(recursive: true)
        ..writeAsStringSync('echo ok');

      final registry = SkillRegistry()
        ..discoverFromDirectories(['${tmp.path}/global', '${tmp.path}/ws']);

      expect(registry.all, hasLength(1));
      expect(registry.all.single.name, 'Project Deploy');
      expect(registry.all.single.resources, ['scripts/check.sh']);

      final catalog = registry.formatCatalog();
      expect(catalog, contains('`deploy`'));
      expect(catalog, contains('Project-specific deployment workflow'));
      expect(catalog, isNot(contains('Run release checklist first')));

      final tool = UseSkillTool(registry);
      final loaded = await tool.run({'name': 'deploy'}, const ToolContext());
      expect(loaded.isError, isFalse);
      expect(loaded.output, contains('Run release checklist first.'));
      expect(loaded.output, contains('scripts/check.sh'));

      final missing = await tool.run({'name': 'nope'}, const ToolContext());
      expect(missing.isError, isTrue);
      expect(missing.hint, contains('deploy'));
    });
  });

  group('PromptBuilder', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('qa_prompt'));
    tearDown(() => tmp.deleteSync(recursive: true));

    test('loads AGENTS.md, adds ARM64 note, skills catalog and MCP summary', () {
      File('${tmp.path}/AGENTS.md').writeAsStringSync('Always run flutter test.');
      final rules = PromptBuilder.loadRules(workspace: tmp.path);
      final registry = SkillRegistry(
        builtins: const [
          Skill(
            id: 'apk-debug',
            name: 'APK Debug',
            description: 'Diagnose Android APK build failures',
            instructions: 'Use -v first.',
          ),
        ],
      );
      final prompt = PromptBuilder.build(
        env: EnvironmentSnapshot(
          os: 'android',
          arch: 'aarch64',
          workspace: tmp.path,
          activeFile: 'lib/main.dart',
          date: '2026-12-10',
        ),
        rules: rules,
        skills: registry,
        mcpSummaryLines: const ['dart-mcp (connected, 5 tools)'],
      );

      expect(prompt, contains('ARM64 runtime note'));
      expect(prompt, contains('--target-platform android-arm64'));
      expect(prompt, contains('FIRST rerun with `-v`'));
      expect(prompt, contains('`apk-debug`'));
      expect(prompt, contains('dart-mcp (connected, 5 tools)'));
      expect(prompt, contains('Always run flutter test.'));
    });
  });

  group('UpdatePlanTool', () {
    test('updates plan store and notifies listener', () async {
      List<PlanItem> latest = const [];
      final store = PlanStore(onChanged: (items) => latest = items);
      final tool = UpdatePlanTool(store);

      final res = await tool.run({
        'items': [
          {'step': 'Reproduce with -v', 'status': 'completed'},
          {'step': 'Fix gen_snapshot wrapper', 'status': 'in_progress', 'note': 'arm64'},
          {'step': 'Build APK', 'status': 'pending'},
        ],
      }, const ToolContext());

      expect(res.isError, isFalse);
      expect(latest, hasLength(3));
      expect(latest[0].status, PlanItemStatus.completed);
      expect(latest[1].status, PlanItemStatus.inProgress);
      expect(res.output, contains('1. [x] Reproduce with -v'));
      expect(res.output, contains('2. [/] Fix gen_snapshot wrapper — arm64'));
    });
  });

  group('SubagentTool', () {
    test('runs isolated read-only loop and excludes destructive tools', () async {
      final readTool = _FnTool('read', ToolRisk.read, (a) => const ToolOutcome.ok('content'));
      final writeTool = _FnTool('write', ToolRisk.write, (a) => const ToolOutcome.ok('wrote'));
      final subProvider = FakeProvider([
        FakeTurn.call('read', {}),
        const FakeTurn(text: 'Found main.dart:12'),
      ]);

      final sub = SubagentTool(
        provider: subProvider,
        model: 'm',
        readOnlyTools: [readTool, writeTool],
        workspaceLabel: '/ws',
      );
      final res = await sub
          .run({'role': 'explore', 'task': 'find main'}, const ToolContext());

      expect(res.isError, isFalse);
      expect(res.output, contains('[Subagent:explore]'));
      expect(res.output, contains('Found main.dart:12'));
      expect(readTool.calls, 1);
      expect(writeTool.calls, 0);
      final sentNames =
          subProvider.requests.first.tools.map((t) => t.name).toList();
      expect(sentNames, contains('read'));
      expect(sentNames, isNot(contains('write')));
    });
  });

  group('ToolSearchTool', () {
    test('filters MCP tools by keyword; schema only when requested', () async {
      final search = ToolSearchTool(() => const [
        ToolSpec(
          name: 'mcp__dart__analyze_files',
          description: 'Analyze Dart files in workspace',
          parameters: {'type': 'object', 'properties': {}},
        ),
        ToolSpec(
          name: 'mcp__github__list_issues',
          description: 'List repository issues',
              parameters: {
                'type': 'object',
                'properties': {
                  'repo': {'type': 'string'}
                }
              },
        ),
      ]);

      final hit =
          await search.run({'query': 'github issues'}, const ToolContext());
      expect(hit.output, contains('mcp__github__list_issues'));
      expect(hit.output, isNot(contains('analyze_files')));
      // Default is compact (no schema JSON): activated tools get their
      // schema in the tool list on the next step anyway.
      expect(hit.output, isNot(contains('"repo"')));

      final withSchema = await search.run(
        {'query': 'github issues', 'includeSchema': true},
        const ToolContext(),
      );
      expect(withSchema.output, contains('"repo"'));
    });
  });

  group('Empty shell results and prefixed exploratory commands', () {
    test('recognizes roxum empty shell completion as empty result', () {
      const outcome = ToolOutcome.ok(
        '[Exit code: 1]\n(command completed with exit code 1 and no output)',
      );
      expect(outcome.isEmptyResult, isTrue);
    });

    test('classifies cd + grep and env + find as exploratory', () {
      expect(
        ShellTool.isExploratoryShellCommand('cd /root/flutter && grep -rln foo .'),
        isTrue,
      );
      expect(
        ShellTool.isExploratoryShellCommand('LC_ALL=C find /root/flutter -name gen_snapshot'),
        isTrue,
      );
      expect(
        ShellTool.isExploratoryShellCommand('cd android && ./gradlew assembleRelease'),
        isFalse,
      );
    });
  });
}

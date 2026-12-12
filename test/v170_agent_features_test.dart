import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_agent/quantum_agent.dart' as qa;
import 'package:quantum_ide/features/ai_assistant/roxum/code_symbol_index.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/diff_hunk_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_learned_rules.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_project_hooks.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_tool_catalog.dart';

class _DummyTool extends qa.Tool {
  const _DummyTool(this._name);
  final String _name;

  @override
  qa.ToolSpec get spec => qa.ToolSpec(
        name: _name,
        description: 'dummy',
        parameters: const {'type': 'object', 'properties': {}},
      );

  @override
  qa.ToolRisk get risk => qa.ToolRisk.write;

  @override
  Future<qa.ToolOutcome> run(Map<String, Object?> args, qa.ToolContext ctx) async =>
      const qa.ToolOutcome.ok('ok');
}

void main() {
  group('DiffHunkService', () {
    test('computes discrete hunks and reverts ONLY the selected hunk', () {
      final original = [
        'line 1',
        'line 2',
        'line 3',
        'line 4',
        'line 5',
        'line 6',
        'line 7',
        'line 8',
        'line 9',
        'line 10',
        'line 11',
        'line 12',
      ].join('\n');

      final updated = [
        'line 1',
        'line 2 EDITED_A',
        'line 3',
        'line 4',
        'line 5',
        'line 6',
        'line 7',
        'line 8',
        'line 9',
        'line 10',
        'line 11 EDITED_B',
        'line 12',
      ].join('\n');

      final hunks = DiffHunkService.computeHunks(original, updated);
      expect(hunks.length, 2);
      expect(hunks[0].addedCount, 1);
      expect(hunks[0].removedCount, 1);
      expect(hunks[1].addedCount, 1);
      expect(hunks[1].removedCount, 1);

      // Revert only the first hunk; second hunk must remain edited.
      final afterFirstRevert = DiffHunkService.revertSingleHunk(
        original: original,
        updated: updated,
        hunk: hunks.first,
      );
      expect(afterFirstRevert, contains('line 2\n'));
      expect(afterFirstRevert, isNot(contains('EDITED_A')));
      expect(afterFirstRevert, contains('line 11 EDITED_B'));

      // Recompute and revert the remaining hunk -> restores exact original.
      final remaining = DiffHunkService.computeHunks(original, afterFirstRevert);
      expect(remaining.length, 1);
      final restored = DiffHunkService.revertSingleHunk(
        original: original,
        updated: afterFirstRevert,
        hunk: remaining.first,
      );
      expect(restored, original);
    });
  });

  group('RoxumProjectHooks & Guardrails', () {
    test('blocks dangerous shell commands and secret file edits', () async {
      final hooks = RoxumProjectHooks(
        workspace: '/tmp/fake_ws',
        config: RoxumHooksConfig.defaults,
      );

      final rmDecision = await hooks.beforeTool(
        const qa.ToolCall(
          id: '1',
          name: 'runCommand',
          arguments: {'command': 'rm -rf /'},
        ),
        const _DummyTool('runCommand'),
      );
      expect(rmDecision, isA<qa.HookBlock>());

      final forcePush = await hooks.beforeTool(
        const qa.ToolCall(
          id: '2',
          name: 'runCommand',
          arguments: {'command': 'git push origin main --force'},
        ),
        const _DummyTool('runCommand'),
      );
      expect(forcePush, isA<qa.HookBlock>());

      final safeCmd = await hooks.beforeTool(
        const qa.ToolCall(
          id: '3',
          name: 'runCommand',
          arguments: {'command': 'flutter test'},
        ),
        const _DummyTool('runCommand'),
      );
      expect(safeCmd, isA<qa.HookProceed>());

      final envEdit = await hooks.beforeTool(
        const qa.ToolCall(
          id: '4',
          name: 'writeFile',
          arguments: {'filePath': '.env.production', 'content': 'SECRET=1'},
        ),
        const _DummyTool('writeFile'),
      );
      expect(envEdit, isA<qa.HookBlock>());

      final normalEdit = await hooks.beforeTool(
        const qa.ToolCall(
          id: '5',
          name: 'editFile',
          arguments: {'filePath': 'lib/main.dart'},
        ),
        const _DummyTool('editFile'),
      );
      expect(normalEdit, isA<qa.HookProceed>());
    });

    test('triggers post-edit hook command for matching file globs', () async {
      final executed = <String>[];
      final hooks = RoxumProjectHooks(
        workspace: '/tmp/ws',
        config: const RoxumHooksConfig(
          autoFormatDart: true,
          postEditHooks: [
            PostEditHookRule(
              id: 'l10n',
              glob: '*.arb',
              command: 'flutter gen-l10n',
              enabled: true,
            ),
          ],
        ),
        runShellCommand: (cmd) async {
          executed.add(cmd);
          return (exitCode: 0, output: 'Formatted 1 file');
        },
      );

      final out = await hooks.afterTool(
        const qa.ToolCall(
          id: '6',
          name: 'editFile',
          arguments: {'filePath': 'lib/app.dart'},
        ),
        const _DummyTool('editFile'),
        const qa.ToolOutcome.ok('Edited lib/app.dart'),
      );

      expect(executed, hasLength(1));
      expect(executed.first, contains('dart format'));
      expect(out.output, contains('Hook:auto-dart-format'));
    });

    test('persists and reloads .quantum/hooks.json', () async {
      final tmp = await Directory.systemTemp.createTemp('qide_hooks_test_');
      try {
        final savedCfg = RoxumHooksConfig.defaults.copyWith(
          autoFormatDart: true,
          blockedCommandPatterns: [r'curl\s+.*\|\s*sh'],
        );
        await RoxumHooksConfig.saveForWorkspace(tmp.path, savedCfg);
        final reloaded = RoxumHooksConfig.loadForWorkspace(tmp.path);
        expect(reloaded.autoFormatDart, isTrue);
        expect(reloaded.blockedCommandPatterns, contains(r'curl\s+.*\|\s*sh'));
      } finally {
        await tmp.delete(recursive: true);
      }
    });
  });

  group('CodeSymbolIndex.buildRepoMap', () {
    test('ranks entrypoints and referenced classes into a compact map', () async {
      final tmp = await Directory.systemTemp.createTemp('qide_repomap_test_');
      try {
        await Directory('${tmp.path}/lib').create(recursive: true);
        await File('${tmp.path}/lib/main.dart').writeAsString(
          'import "service.dart";\nvoid main() { AuthService().login(); }\n',
        );
        await File('${tmp.path}/lib/service.dart').writeAsString(
          'class AuthService {\n  void login() {}\n}\n',
        );
        final repoMap = await CodeSymbolIndex.instance.buildRepoMap(tmp.path);
        expect(repoMap, contains('lib/main.dart'));
        expect(repoMap, contains('lib/service.dart'));
        expect(repoMap, contains('AuthService'));
      } finally {
        await tmp.delete(recursive: true);
      }
    });
  });

  group('RoxumLearnedRules & Live Device Tools Catalog', () {
    test('writes project rule and creates SKILL.md cleanly', () async {
      final tmp = await Directory.systemTemp.createTemp('qide_learn_test_');
      try {
        final rulePath = await RoxumLearnedRules.addRule(
          'Always build arm64 APK',
          global: false,
          workspace: tmp.path,
        );
        expect(await File(rulePath).readAsString(), contains('Always build arm64 APK'));

        final skillPath = await RoxumLearnedRules.createSkillFromRule(
          id: 'riverpod-style',
          title: 'Riverpod Style',
          description: 'Use Riverpod Notifier',
          body: 'Prefer Riverpod Notifier over ChangeNotifier.',
          workspace: tmp.path,
          global: false,
        );
        final skillText = await File(skillPath).readAsString();
        expect(skillText, contains('name: Riverpod Style'));
        expect(skillText, contains('Prefer Riverpod Notifier'));
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('registers live device debug tools in agenticToolSpecs', () {
      final names = agenticToolSpecs.map((s) => s.name).toSet();
      expect(names, containsAll(['inspectAppLogs', 'captureDeviceScreen', 'hotReloadApp']));
    });
  });
}

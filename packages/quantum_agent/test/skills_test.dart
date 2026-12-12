import 'dart:io';

import 'package:quantum_agent/quantum_agent.dart';
import 'package:test/test.dart';

void main() {
  group('SkillRegistry & UseSkillTool', () {
    late Directory tempRoot;

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync('qa_skills_test_');
    });

    tearDown(() {
      if (tempRoot.existsSync()) {
        tempRoot.deleteSync(recursive: true);
      }
    });

    test('parses metadata.version, templates/, references/, and scripts/', () {
      final skillDir = Directory('${tempRoot.path}/material-expressive-skill')
        ..createSync(recursive: true);
      File('${skillDir.path}/SKILL.md').writeAsStringSync('''
---
name: material-expressive-skill
description: Design and review Material 3 Expressive interfaces.
metadata:
  author: asimawdah
  version: "0.2.0"
---

# Material 3 Expressive
Follow semantic foundations.
''');
      Directory('${skillDir.path}/references').createSync();
      File('${skillDir.path}/references/flutter-recipes.md')
          .writeAsStringSync('# Flutter M3 Recipes\nUse ColorScheme.fromSeed.');
      Directory('${skillDir.path}/templates').createSync();
      File('${skillDir.path}/templates/design-brief.md')
          .writeAsStringSync('# Design Brief');
      Directory('${skillDir.path}/scripts').createSync();
      File('${skillDir.path}/scripts/analyze_project.py')
          .writeAsStringSync('print("ok")');

      final registry = SkillRegistry()..discoverFromDirectories([tempRoot.path]);
      final skill = registry.find('material-expressive-skill');
      expect(skill, isNotNull);
      expect(skill!.version, '0.2.0');
      expect(
        skill.resources,
        containsAll([
          'references/flutter-recipes.md',
          'scripts/analyze_project.py',
          'templates/design-brief.md',
        ]),
      );
      expect(registry.formatCatalog(), contains('v0.2.0'));
      expect(registry.formatCatalog(), contains('3 files'));
    });

    test('UseSkillTool loads SKILL.md, maps shell dir, and reads bundled files safely', () async {
      final skillDir = Directory('${tempRoot.path}/demo-skill')
        ..createSync(recursive: true);
      File('${skillDir.path}/SKILL.md').writeAsStringSync('''
---
name: demo-skill
description: Demo skill
version: "1.4.2"
---

Main instructions here.
''');
      Directory('${skillDir.path}/references').createSync();
      File('${skillDir.path}/references/guide.md')
          .writeAsStringSync('Detailed reference body');
      File('${tempRoot.path}/outside_secret.txt')
          .writeAsStringSync('TOP_SECRET');

      final registry = SkillRegistry()..discoverFromDirectories([tempRoot.path]);
      final tool = UseSkillTool(
        registry,
        resolveShellPath: (host) => '/root/projects/.quantum/skills/demo-skill',
      );

      // 1. Load main SKILL.md
      final mainRes = await tool.run(
        {'name': 'demo-skill'},
        const ToolContext(),
      );
      expect(mainRes.isError, isFalse);
      expect(mainRes.output, contains('v1.4.2'));
      expect(
        mainRes.output,
        contains('/root/projects/.quantum/skills/demo-skill'),
      );
      expect(mainRes.output, contains('references/guide.md'));

      // 2. Load bundled resource via `file`
      final refRes = await tool.run(
        {'name': 'demo-skill', 'file': 'references/guide.md'},
        const ToolContext(),
      );
      expect(refRes.isError, isFalse);
      expect(refRes.output, contains('Detailed reference body'));

      // 3. Reject path traversal attempts
      final traversal = await tool.run(
        {'name': 'demo-skill', 'file': '../outside_secret.txt'},
        const ToolContext(),
      );
      expect(traversal.isError, isTrue);
      expect(traversal.output, isNot(contains('TOP_SECRET')));

      // 4. Reject absolute paths
      final absRes = await tool.run(
        {'name': 'demo-skill', 'file': '/etc/passwd'},
        const ToolContext(),
      );
      expect(absRes.isError, isTrue);
    });
  });
}

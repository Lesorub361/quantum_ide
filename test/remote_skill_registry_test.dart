import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/services/remote_skill_registry_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_skill_loader.dart';

Uint8List _buildZip(Map<String, String> files) {
  final archive = Archive();
  files.forEach((name, content) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  });
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

void main() {
  group('RemoteSkillRegistryService helpers', () {
    test('normalizeGitHubRepo accepts slugs and URLs and rejects invalid input', () {
      expect(
        RemoteSkillRegistryService.normalizeGitHubRepo(
          'asimawdah/material-expressive-skill',
        ),
        'asimawdah/material-expressive-skill',
      );
      expect(
        RemoteSkillRegistryService.normalizeGitHubRepo(
          'https://github.com/asimawdah/material-expressive-skill/releases/tag/0.2.0',
        ),
        'asimawdah/material-expressive-skill',
      );
      expect(
        RemoteSkillRegistryService.normalizeGitHubRepo(
          'https://github.com/asimawdah/material-expressive-skill.git',
        ),
        'asimawdah/material-expressive-skill',
      );
      expect(
        RemoteSkillRegistryService.normalizeGitHubRepo('not-a-repo'),
        isNull,
      );
      expect(
        RemoteSkillRegistryService.normalizeGitHubRepo('../escape/repo'),
        isNull,
      );
    });

    test('compareSemver & isVersionNewer handle tags, prefixes, pre-releases, and SHAs', () {
      expect(RemoteSkillRegistryService.compareSemver('0.3.0', '0.2.0'), greaterThan(0));
      expect(RemoteSkillRegistryService.compareSemver('v0.2.0', '0.2.0'), 0);
      expect(RemoteSkillRegistryService.compareSemver('1.0.0', '1.0.0-rc.1'), greaterThan(0));
      expect(RemoteSkillRegistryService.isVersionNewer('0.2.0', '0.3.0'), isTrue);
      expect(RemoteSkillRegistryService.isVersionNewer('0.3.0', '0.2.0'), isFalse);
      expect(RemoteSkillRegistryService.isVersionNewer('0.2.0', 'v0.2.0'), isFalse);
      expect(RemoteSkillRegistryService.isVersionNewer('abc1234', 'def5678'), isTrue);
      expect(RemoteSkillRegistryService.isVersionNewer('abc1234', 'abc1234'), isFalse);
    });
  });

  group('RemoteSkillRegistryService archive extraction & RoxumSkillLoader', () {
    late Directory tempRoot;

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync('qide_remote_skills_');
    });

    tearDown(() {
      if (tempRoot.existsSync()) {
        tempRoot.deleteSync(recursive: true);
      }
    });

    test('extracts GitHub-wrapped zipball atomically, skips bloat, and loads via RoxumSkillLoader', () async {
      final zipBytes = _buildZip({
        'owner-my-skill-626f534/SKILL.md': '''
---
name: my-cool-skill
description: Builds crisp Flutter screens.
metadata:
  version: "0.2.0"
---

# My Cool Skill
Use semantic tokens.
''',
        'owner-my-skill-626f534/references/flutter.md': '# Flutter Guide',
        'owner-my-skill-626f534/templates/brief.md': '# Brief',
        'owner-my-skill-626f534/.github/workflows/ci.yml': 'should be skipped',
        'owner-my-skill-626f534/assets/readme/banner.png': 'should be skipped',
      });

      final extracted =
          await RemoteSkillRegistryService.extractSkillZipToDirectory(
        zipBytes: zipBytes,
        skillsRootDir: tempRoot.path,
      );

      expect(extracted.id, 'my-cool-skill');
      expect(extracted.frontmatterVersion, '0.2.0');
      expect(File(p.join(extracted.dirPath, 'SKILL.md')).existsSync(), isTrue);
      expect(
        File(p.join(extracted.dirPath, 'references', 'flutter.md')).existsSync(),
        isTrue,
      );
      expect(
        File(p.join(extracted.dirPath, '.github', 'workflows', 'ci.yml'))
            .existsSync(),
        isFalse,
      );

      await RemoteSkillRegistryService.writeMeta(
        extracted.dirPath,
        InstalledRemoteSkillMeta(
          id: extracted.id,
          repo: 'owner/my-skill',
          installedTag: '0.2.0',
          installedAt: DateTime.now(),
          extraKeywords: const ['редизайн', 'material'],
        ),
      );

      final loaded = RoxumSkillLoader.findSkill(
        '',
        'my-cool-skill',
        overrideManagedDir: tempRoot.path,
      );
      expect(loaded, isNotNull);
      expect(loaded!.version, '0.2.0');
      expect(loaded.repo, 'owner/my-skill');
      expect(loaded.scope, 'global');
      expect(
        loaded.resources,
        containsAll(['references/flutter.md', 'templates/brief.md']),
      );
      expect(loaded.keywords, contains('редизайн'));

      final matched = RoxumSkillLoader.buildMatchedSkillsBlock(
        workspace: '',
        userPrompt: 'Сделай красивый редизайн экрана',
        overrideManagedDir: tempRoot.path,
      );
      expect(matched, contains('my-cool-skill'));
      expect(matched, contains('useSkill(name: "my-cool-skill"'));
    });

    test('rejects Zip Slip path traversal and archives without SKILL.md', () async {
      final badTraversal = _buildZip({
        '../evil.txt': 'pwned',
        'SKILL.md': 'ok',
      });
      await expectLater(
        RemoteSkillRegistryService.extractSkillZipToDirectory(
          zipBytes: badTraversal,
          skillsRootDir: tempRoot.path,
        ),
        throwsFormatException,
      );

      final noSkill = _buildZip({
        'repo-main/README.md': '# Not a skill',
      });
      await expectLater(
        RemoteSkillRegistryService.extractSkillZipToDirectory(
          zipBytes: noSkill,
          skillsRootDir: tempRoot.path,
        ),
        throwsFormatException,
      );
    });

    test('bundled assets/skills/material-expressive-skill.zip extracts cleanly with all references & scripts', () async {
      final assetFile = File('assets/skills/material-expressive-skill.zip');
      expect(assetFile.existsSync(), isTrue);

      final extracted =
          await RemoteSkillRegistryService.extractSkillZipToDirectory(
        zipBytes: await assetFile.readAsBytes(),
        skillsRootDir: tempRoot.path,
        preferredId: 'material-expressive-skill',
      );
      expect(extracted.id, 'material-expressive-skill');
      expect(extracted.frontmatterVersion, '0.2.0');
      expect(extracted.fileCount, greaterThanOrEqualTo(25));

      final skill = RoxumSkillLoader.findSkill(
        '',
        'material-expressive-skill',
        overrideManagedDir: tempRoot.path,
      );
      expect(skill, isNotNull);
      expect(skill!.version, '0.2.0');
      expect(skill.resources, contains('references/flutter-recipes.md'));
      expect(skill.resources, contains('references/api-version-matrix.md'));
      expect(skill.resources, contains('scripts/analyze_project.py'));
      expect(skill.resources, contains('templates/design-brief.md'));
    });
  });
}

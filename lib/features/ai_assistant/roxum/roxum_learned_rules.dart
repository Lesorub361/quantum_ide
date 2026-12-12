import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/utils/platform_utils.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_skill_loader.dart';

/// Stores and loads user-taught rules (`/learn` & "Запомнить правило" UI button)
/// so Roxum permanently remembers corrections globally across projects or
/// locally inside `<workspace>/.quantum/agent_memory.md`.
class RoxumLearnedRules {
  static File? globalRulesFile() {
    final managedSkills = RoxumSkillLoader.managedSkillsDir;
    if (managedSkills != null && managedSkills.trim().isNotEmpty) {
      // managedSkillsDir is `.../.quantum/skills` -> parent is `.../.quantum`
      return File(p.join(p.dirname(managedSkills), 'learned_rules.md'));
    }
    final home = PlatformUtils.userHomeDir;
    if (home.trim().isNotEmpty && home != '/') {
      return File(p.join(home, '.quantum', 'learned_rules.md'));
    }
    return null;
  }

  /// Loads global learned user rules (capped cleanly for prompt budget).
  static String loadGlobalRulesBlock({int maxChars = 2200}) {
    try {
      final f = globalRulesFile();
      if (f == null || !f.existsSync()) return '';
      final text = f.readAsStringSync().trim();
      if (text.isEmpty) return '';
      final clipped =
          text.length > maxChars ? '${text.substring(0, maxChars)}\n...' : text;
      return '[USER LEARNED PREFERENCES & RULES (always obey)]:\n$clipped';
    } catch (_) {
      return '';
    }
  }

  /// Appends a single learned rule globally (`global: true`) or to the current
  /// project's `.quantum/agent_memory.md` (`global: false`).
  static Future<String> addRule(
    String rawRule, {
    required bool global,
    String workspace = '',
  }) async {
    final rule = rawRule.trim();
    if (rule.isEmpty) {
      throw const FormatException('Правило не может быть пустым.');
    }

    final File target;
    if (global || workspace.trim().isEmpty) {
      final gf = globalRulesFile();
      if (gf == null) {
        throw const FileSystemException(
          'Не удалось определить глобальную директорию QuantumIDE.',
        );
      }
      target = gf;
    } else {
      target = File(p.join(workspace, '.quantum', 'agent_memory.md'));
    }

    await target.parent.create(recursive: true);
    final date = DateTime.now().toIso8601String().substring(0, 10);
    final existing = target.existsSync() ? await target.readAsString() : '';
    final header = existing.trim().isEmpty
        ? (global
              ? '# QuantumIDE Global Learned Rules\n\n'
              : '# Agent Memory\n\n')
        : (existing.endsWith('\n') ? '' : '\n');
    await target.writeAsString(
      '$existing$header- [$date] $rule\n',
      flush: true,
    );
    return target.path;
  }

  /// Generates a reusable `SKILL.md` in the global managed skills directory (or
  /// project `.quantum/skills/`) directly from a `/learn skill` instruction.
  static Future<String> createSkillFromRule({
    required String id,
    required String title,
    required String description,
    required String body,
    String workspace = '',
    bool global = true,
  }) async {
    final safeId = id
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_-]+'), '-')
        .replaceAll(RegExp(r'-{2,}'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final folder = safeId.isEmpty ? 'learned-rule' : safeId;

    final String baseSkillsDir;
    if (global || workspace.trim().isEmpty) {
      final managed = RoxumSkillLoader.managedSkillsDir;
      if (managed != null && managed.trim().isNotEmpty) {
        baseSkillsDir = managed;
      } else {
        baseSkillsDir = p.join(PlatformUtils.userHomeDir, '.quantum', 'skills');
      }
    } else {
      baseSkillsDir = p.join(workspace, '.quantum', 'skills');
    }

    final skillFile = File(p.join(baseSkillsDir, folder, 'SKILL.md'));
    await skillFile.parent.create(recursive: true);
    final content = '''---
name: $title
description: $description
version: "1.0.0"
---

# $title

$body
''';
    await skillFile.writeAsString(content, flush: true);
    return skillFile.path;
  }
}

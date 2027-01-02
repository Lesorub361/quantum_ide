import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quantum_agent/quantum_agent.dart' show UntrustedContentGuard;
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
  ///
  /// Enforces OWASP ASI06 memory-poisoning protection: rejects suspicious
  /// prompt-injection payloads unless [userApproved] is `true`.
  static Future<String> addRule(
    String rawRule, {
    required bool global,
    String workspace = '',
    bool userApproved = true,
  }) async {
    final rule = rawRule.trim();
    if (rule.isEmpty) {
      throw const FormatException('Правило не может быть пустым.');
    }
    if (!userApproved && UntrustedContentGuard.scan(rule).suspicious) {
      throw const FormatException(
        'Blocked potential memory-poisoning payload (requires explicit user approval).',
      );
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

  /// Lists bullet-point rules from global (`global: true`) or project memory.
  static List<String> listRules({
    required bool global,
    String workspace = '',
  }) {
    try {
      final File? file = global
          ? globalRulesFile()
          : (workspace.trim().isEmpty
                ? null
                : File(p.join(workspace, '.quantum', 'agent_memory.md')));
      if (file == null || !file.existsSync()) return const [];
      return file
          .readAsLinesSync()
          .map((l) => l.trim())
          .where((l) => l.startsWith('- '))
          .map((l) => l.substring(2).trim())
          .where((l) => l.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Deletes the rule at [index] (matching [listRules] order) from global or
  /// project memory markdown file.
  static Future<bool> deleteRuleAt(
    int index, {
    required bool global,
    String workspace = '',
  }) async {
    final File? file = global
        ? globalRulesFile()
        : (workspace.trim().isEmpty
              ? null
              : File(p.join(workspace, '.quantum', 'agent_memory.md')));
    if (file == null || !file.existsSync()) return false;
    final lines = await file.readAsLines();
    var ruleIdx = -1;
    var removeLine = -1;
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].trim().startsWith('- ')) {
        ruleIdx++;
        if (ruleIdx == index) {
          removeLine = i;
          break;
        }
      }
    }
    if (removeLine < 0) return false;
    lines.removeAt(removeLine);
    await file.writeAsString('${lines.join('\n').trimRight()}\n', flush: true);
    return true;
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

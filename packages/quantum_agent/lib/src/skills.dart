/// Progressive-disclosure Agent Skills (`SKILL.md` directories).
///
/// Only a short index (`id` + `description`) is placed in the system prompt;
/// the model calls `useSkill` when a skill is actually relevant and receives
/// the full instructions plus a list of bundled scripts/references.
library;

import 'dart:io';

import 'tool.dart';

class Skill {
  const Skill({
    required this.id,
    required this.name,
    required this.description,
    required this.instructions,
    this.sourcePath,
    this.keywords = const [],
    this.resources = const [],
  });

  final String id;
  final String name;
  final String description;
  final String instructions;
  final String? sourcePath;
  final List<String> keywords;

  /// Relative paths of helper files inside the skill folder (`scripts/...`,
  /// `references/...`).
  final List<String> resources;
}

class SkillRegistry {
  SkillRegistry({Iterable<Skill> builtins = const []}) {
    for (final s in builtins) {
      register(s);
    }
  }

  final _skills = <String, Skill>{};

  List<Skill> get all => _skills.values.toList(growable: false);

  void register(Skill skill) {
    _skills[skill.id.toLowerCase()] = skill;
  }

  /// Discovers `<root>/<skill-folder>/SKILL.md` across [roots]. Later roots
  /// override earlier ones (pass global first, workspace second so project
  /// skills take precedence).
  void discoverFromDirectories(Iterable<String> roots) {
    for (final rootPath in roots) {
      if (rootPath.trim().isEmpty) continue;
      final root = Directory(rootPath);
      if (!root.existsSync()) continue;
      List<FileSystemEntity> entries;
      try {
        entries = root.listSync(followLinks: false);
      } catch (_) {
        continue;
      }
      entries.sort((a, b) => a.path.compareTo(b.path));
      for (final entity in entries) {
        if (entity is! Directory) continue;
        final file = File('${entity.path}${Platform.pathSeparator}SKILL.md');
        if (!file.existsSync()) continue;
        final parsed = parseSkillFile(file);
        if (parsed != null) register(parsed);
      }
    }
  }

  /// Looks up a skill by exact id, case-insensitive name, or substring match.
  Skill? find(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return null;
    final byId = _skills[q];
    if (byId != null) return byId;
    for (final s in _skills.values) {
      if (s.name.toLowerCase() == q) return s;
    }
    for (final s in _skills.values) {
      if (s.id.toLowerCase().contains(q) || s.name.toLowerCase().contains(q)) {
        return s;
      }
    }
    return null;
  }

  /// Compact catalog for the system prompt (progressive disclosure).
  String formatCatalog() {
    if (_skills.isEmpty) return '';
    final b = StringBuffer(
      'Available skills (call `useSkill` with the skill id to load full instructions):\n',
    );
    for (final s in _skills.values) {
      final desc = s.description.isEmpty ? s.name : s.description;
      b.writeln('- `${s.id}`: $desc');
    }
    return b.toString().trimRight();
  }

  /// Parses a `SKILL.md` file with optional YAML frontmatter (`name`,
  /// `description`, `keywords`).
  static Skill? parseSkillFile(File file) {
    final String raw;
    try {
      raw = file.readAsStringSync().trim();
    } catch (_) {
      return null;
    }
    if (raw.isEmpty) return null;

    final folder = file.parent.path.split(RegExp(r'[/\\]')).last;
    var name = folder;
    var description = '';
    var body = raw;
    final explicitKeywords = <String>[];

    if (raw.startsWith('---')) {
      final end = raw.indexOf('\n---', 3);
      if (end != -1) {
        final fm = raw.substring(3, end);
        body = raw.substring(end + 4).trim();
        final nameM = RegExp(r'^name:\s*(.+)$', multiLine: true).firstMatch(fm);
        final descM = RegExp(
          r'^description:\s*(.+)$',
          multiLine: true,
        ).firstMatch(fm);
        final kwM = RegExp(
          r'^keywords:\s*\[([^\]]*)\]',
          multiLine: true,
        ).firstMatch(fm);
        if (nameM != null) name = _unquote(nameM.group(1)!);
        if (descM != null) description = _unquote(descM.group(1)!);
        if (kwM != null) {
          explicitKeywords.addAll(
            kwM
                .group(1)!
                .split(',')
                .map(_unquote)
                .where((w) => w.isNotEmpty),
          );
        }
      }
    }

    final resources = _listResources(file.parent);
    return Skill(
      id: folder,
      name: name,
      description: description,
      instructions: body,
      sourcePath: file.path,
      keywords: explicitKeywords,
      resources: resources,
    );
  }

  static String _unquote(String s) =>
      s.trim().replaceAll(RegExp('^["\']|["\']\$'), '').trim();

  static List<String> _listResources(Directory dir) {
    final found = <String>[];
    for (final sub in const ['scripts', 'references', 'examples', 'resources']) {
      final d = Directory('${dir.path}${Platform.pathSeparator}$sub');
      if (!d.existsSync()) continue;
      try {
        for (final e in d.listSync(recursive: true, followLinks: false)) {
          if (e is File) {
            final rel = e.path.substring(dir.path.length + 1);
            found.add(rel.replaceAll('\\', '/'));
            if (found.length >= 25) return found;
          }
        }
      } catch (_) {}
    }
    found.sort();
    return found;
  }
}

/// On-demand skill loader tool (`useSkill`).
class UseSkillTool extends Tool {
  const UseSkillTool(this.registry);

  final SkillRegistry registry;

  @override
  ToolSpec get spec => const ToolSpec(
    name: 'useSkill',
    description:
        'Load the full instructions (SKILL.md) of an available skill by id or '
        'name. Omit `name` to list all available skills.',
    parameters: {
      'type': 'object',
      'properties': {
        'name': {
          'type': 'string',
          'description': 'Skill id or name from the Available skills catalog.',
        },
      },
    },
  );

  @override
  ToolRisk get risk => ToolRisk.read;

  @override
  bool isExploratory(Map<String, Object?> args) => false;

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext context) async {
    final query = args['name']?.toString().trim() ?? '';
    if (query.isEmpty) {
      final catalog = registry.formatCatalog();
      return ToolOutcome.ok(
        catalog.isEmpty ? 'No skills are installed.' : catalog,
      );
    }
    final skill = registry.find(query);
    if (skill == null) {
      final ids = registry.all.map((s) => s.id).join(', ');
      return ToolOutcome.error(
        'Skill "$query" not found.',
        hint: ids.isEmpty
            ? 'No skills are installed.'
            : 'Available skill ids: $ids.',
      );
    }
    final b = StringBuffer()
      ..writeln('# Skill: ${skill.name} (`${skill.id}`)')
      ..writeln(skill.instructions);
    if (skill.resources.isNotEmpty) {
      b.writeln('\nBundled resources:');
      for (final r in skill.resources) {
        b.writeln('- $r');
      }
    }
    return ToolOutcome.ok(b.toString().trimRight());
  }
}

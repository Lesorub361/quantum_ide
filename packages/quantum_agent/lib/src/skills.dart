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
    this.baseDir,
    this.version,
    this.keywords = const [],
    this.resources = const [],
  });

  final String id;
  final String name;
  final String description;
  final String instructions;
  final String? sourcePath;
  final String? baseDir;
  final String? version;
  final List<String> keywords;

  /// Relative paths of helper files inside the skill folder (`scripts/...`,
  /// `references/...`, `templates/...`, `examples/...`).
  final List<String> resources;

  /// Effective root directory on disk containing `SKILL.md` and bundled files.
  String? get effectiveBaseDir {
    if (baseDir != null && baseDir!.trim().isNotEmpty) return baseDir;
    if (sourcePath != null && sourcePath!.trim().isNotEmpty) {
      return File(sourcePath!).parent.path;
    }
    return null;
  }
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
      'Available skills (call `useSkill` with the skill id to load full instructions, or pass `file` to read a bundled reference/template):\n',
    );
    for (final s in _skills.values) {
      final desc = s.description.isEmpty ? s.name : s.description;
      final metaParts = <String>[
        if (s.version != null && s.version!.isNotEmpty) 'v${s.version}',
        if (s.resources.isNotEmpty) '${s.resources.length} files',
      ];
      final meta = metaParts.isEmpty ? '' : ' (${metaParts.join(', ')})';
      b.writeln('- `${s.id}`$meta: $desc');
    }
    return b.toString().trimRight();
  }

  /// Parses a `SKILL.md` file with optional YAML frontmatter (`name`,
  /// `description`, `keywords`, `version` / `metadata.version`).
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
    String? version;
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
        final verM = RegExp(
          r'^\s*version:\s*(.+)$',
          multiLine: true,
        ).firstMatch(fm);
        if (nameM != null) name = _unquote(nameM.group(1)!);
        if (descM != null) description = _unquote(descM.group(1)!);
        if (verM != null) {
          final parsedVer = _unquote(verM.group(1)!);
          if (parsedVer.isNotEmpty) version = parsedVer;
        }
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

    final resources = listResources(file.parent);
    return Skill(
      id: folder,
      name: name,
      description: description,
      instructions: body,
      sourcePath: file.path,
      baseDir: file.parent.path,
      version: version,
      keywords: explicitKeywords,
      resources: resources,
    );
  }

  static String _unquote(String s) =>
      s.trim().replaceAll(RegExp('^["\']|["\']\$'), '').trim();

  static List<String> listResources(Directory dir, {int maxCount = 80}) {
    final found = <String>[];
    for (final sub in const [
      'scripts',
      'references',
      'templates',
      'examples',
      'resources',
    ]) {
      final d = Directory('${dir.path}${Platform.pathSeparator}$sub');
      if (!d.existsSync()) continue;
      try {
        for (final e in d.listSync(recursive: true, followLinks: false)) {
          if (e is File) {
            final rel = e.path.substring(dir.path.length + 1);
            found.add(rel.replaceAll('\\', '/'));
            if (found.length >= maxCount) break;
          }
        }
      } catch (_) {}
      if (found.length >= maxCount) break;
    }
    found.sort();
    return found;
  }
}

/// On-demand skill loader tool (`useSkill`).
class UseSkillTool extends Tool {
  const UseSkillTool(this.registry, {this.resolveShellPath});

  final SkillRegistry registry;

  /// Optional mapper converting host skill directory paths to the shell/PRoot
  /// path visible to `runCommand` (e.g. `/root/projects/.quantum/skills/...`).
  final String Function(String hostPath)? resolveShellPath;

  static const int _maxResourceChars = 24000;

  @override
  ToolSpec get spec => const ToolSpec(
    name: 'useSkill',
    description:
        'Load the full instructions (SKILL.md) of an available skill by id or '
        'name, or read a specific bundled reference/template/script inside '
        'that skill by passing `file` (e.g. "references/flutter-recipes.md"). '
        'Omit `name` to list all available skills.',
    parameters: {
      'type': 'object',
      'properties': {
        'name': {
          'type': 'string',
          'description': 'Skill id or name from the Available skills catalog.',
        },
        'file': {
          'type': 'string',
          'description':
              'Optional relative path inside the skill folder (e.g. '
              '"references/flutter-recipes.md", "templates/design-brief.md") '
              'to read on demand.',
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
    final requestedFile = args['file']?.toString().trim() ?? '';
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

    if (requestedFile.isNotEmpty) {
      return _readSkillResource(skill, requestedFile);
    }

    final verLabel =
        (skill.version != null && skill.version!.isNotEmpty)
            ? ' v${skill.version}'
            : '';
    final b = StringBuffer()
      ..writeln('# Skill: ${skill.name} (`${skill.id}`$verLabel)');
    final hostDir = skill.effectiveBaseDir;
    if (hostDir != null && hostDir.isNotEmpty) {
      final shellDir = resolveShellPath != null
          ? resolveShellPath!(hostDir)
          : hostDir;
      b.writeln('Skill directory (for scripts): `$shellDir`');
      b.writeln();
    }
    b.writeln(skill.instructions);
    if (skill.resources.isNotEmpty) {
      b.writeln('\nBundled resources (${skill.resources.length} files):');
      for (final r in skill.resources) {
        b.writeln('- `$r`');
      }
      b.writeln(
        '\nTo read any resource above on demand, call '
        '`useSkill(name: "${skill.id}", file: "<relative-path>")`.',
      );
    }
    return ToolOutcome.ok(b.toString().trimRight());
  }

  ToolOutcome _readSkillResource(Skill skill, String rawRelPath) {
    final baseDirPath = skill.effectiveBaseDir;
    if (baseDirPath == null || baseDirPath.isEmpty) {
      return ToolOutcome.error(
        'Skill "${skill.id}" is built-in and has no bundled files on disk.',
      );
    }

    var rel = rawRelPath.replaceAll('\\', '/').trim();
    while (rel.startsWith('./')) {
      rel = rel.substring(2);
    }
    if (rel.isEmpty ||
        rel.startsWith('/') ||
        RegExp(r'^[a-zA-Z]:').hasMatch(rel)) {
      return ToolOutcome.error(
        'Invalid relative skill file path: "$rawRelPath".',
        hint: 'Pass a relative path such as "references/flutter-recipes.md".',
      );
    }
    final segments = rel.split('/');
    if (segments.any((s) => s == '..' || s.isEmpty)) {
      return ToolOutcome.error(
        'Path traversal is not allowed in skill resource path: "$rawRelPath".',
      );
    }

    final baseDir = Directory(baseDirPath);
    if (!baseDir.existsSync()) {
      return ToolOutcome.error(
        'Skill directory does not exist on disk: "$baseDirPath".',
      );
    }

    final target = File(
      '$baseDirPath${Platform.pathSeparator}${segments.join(Platform.pathSeparator)}',
    );
    if (!target.existsSync()) {
      final sample = skill.resources.take(12).join(', ');
      return ToolOutcome.error(
        'Resource "$rel" not found in skill "${skill.id}".',
        hint: sample.isEmpty
            ? 'This skill has no bundled resource files.'
            : 'Available resources: $sample${skill.resources.length > 12 ? ', ...' : ''}',
      );
    }

    try {
      final canonicalBase = baseDir.resolveSymbolicLinksSync();
      final canonicalTarget = target.resolveSymbolicLinksSync();
      final prefix = canonicalBase.endsWith(Platform.pathSeparator)
          ? canonicalBase
          : '$canonicalBase${Platform.pathSeparator}';
      if (!canonicalTarget.startsWith(prefix)) {
        return ToolOutcome.error(
          'Resolved resource path escapes skill directory: "$rawRelPath".',
        );
      }

      var text = target.readAsStringSync();
      if (text.length > _maxResourceChars) {
        text =
            '${text.substring(0, _maxResourceChars)}\n\n... [truncated after $_maxResourceChars chars]';
      }
      return ToolOutcome.ok(
        '# Skill resource: `${skill.id}/$rel`\n\n$text',
      );
    } catch (e) {
      return ToolOutcome.error(
        'Failed to read skill resource "$rel": $e',
      );
    }
  }
}

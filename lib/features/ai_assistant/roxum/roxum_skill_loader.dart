import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/utils/platform_utils.dart';

/// Represents a modular Agent Skill (`SKILL.md` or built-in best-practice recipe)
/// loaded dynamically into Roxum's system prompt only when relevant to the turn.
class RoxumSkill {
  final String id;
  final String name;
  final String description;
  final List<String> keywords;
  final String instructions;
  final String? sourcePath;

  /// Optional semantic version parsed from `SKILL.md` frontmatter or `.skill_meta.json`.
  final String? version;

  /// Optional GitHub `owner/repo` slug if installed/managed by `RemoteSkillRegistryService`.
  final String? repo;

  /// Origin scope: `'builtin'`, `'global'`, or `'project'`.
  final String scope;

  /// Relative paths of bundled helper files (`references/...`, `scripts/...`,
  /// `templates/...`, `examples/...`).
  final List<String> resources;

  const RoxumSkill({
    required this.id,
    required this.name,
    required this.description,
    required this.keywords,
    required this.instructions,
    this.sourcePath,
    this.version,
    this.repo,
    this.scope = 'builtin',
    this.resources = const [],
  });

  String? get baseDir =>
      sourcePath == null ? null : File(sourcePath!).parent.path;

  bool get isRemoteManaged => repo != null && repo!.trim().isNotEmpty;
}

/// Discovers global (`managedSkillsDir`, `~/.quantum/skills/*/SKILL.md`) and
/// project-level (`.agents/skills/*/SKILL.md`, `.quantum/skills/*/SKILL.md`)
/// Agent Skills and combines them with compact built-in Flutter/Dart recipes.
/// Only matching skills (max 2) are injected per turn to keep context compact.
class RoxumSkillLoader {
  /// Managed global skills root directory set by `RemoteSkillRegistryService`
  /// at startup (on Android: `<filesDir>/projects/.quantum/skills`, visible in
  /// PRoot as `/root/projects/.quantum/skills`; on Desktop: `~/.quantum/skills`).
  static String? managedSkillsDir;

  static const List<RoxumSkill> builtinSkills = [
    RoxumSkill(
      id: 'flutter-widget-previews',
      name: 'Flutter Widget Previews (@Preview)',
      description:
          'Creates standalone @Preview widgets (Flutter 3.47+) using package:flutter/widget_previews.dart.',
      keywords: [
        'preview',
        '@preview',
        'widget_previews',
        'widget preview',
        'превью',
        'предпросмотр',
      ],
      instructions:
          '- Import `package:flutter/widget_previews.dart` and annotate a top-level function or static method returning `Widget` with `@Preview(name: \'...\')`.\n'
          '- Preview functions must take NO required arguments and wrap widgets cleanly in a `MaterialApp` / `Theme` if needed.\n'
          '- Because Widget Previews run on Flutter Web, avoid direct `dart:io` or `dart:ffi` calls inside previewed widgets (guard with `kIsWeb` or inject mock data).\n'
          '- Launch via `flutter widget-preview start --no-web-browser --web-port=5175` or the editor `@Preview` button.',
    ),
    RoxumSkill(
      id: 'flutter-ui-layout',
      name: 'Flutter Material 3 & Responsive Layout',
      description:
          'Prevents RenderFlex overflows, ensures mounted safety, and follows Material 3 best practices.',
      keywords: [
        'widget',
        'layout',
        'overflow',
        'ui',
        'экран',
        'кнопк',
        'верстк',
        'дизайн',
        'flutter',
        'material',
        'theme',
        'responsive',
      ],
      instructions:
          '- Always wrap flexible children inside `Row`/`Column` with `Expanded` or `Flexible` and add `overflow: TextOverflow.ellipsis` on dynamic `Text` to avoid RenderFlex overflow.\n'
          '- Use `LayoutBuilder` or `MediaQuery.sizeOf(context)` for responsive phone/tablet layouts.\n'
          '- Check `if (!mounted) return;` / `if (!context.mounted) return;` after every `await` before touching `context` or `setState`.\n'
          '- Prefer `const` constructors, `Color.withValues(alpha: ...)` (avoid deprecated `withOpacity`), and single-file targeted `editFile` patches.',
    ),
    RoxumSkill(
      id: 'flutter-testing-verification',
      name: 'Flutter & Dart Testing + Package Management',
      description:
          'Writes unit/widget tests and safely manages dependencies with flutter pub add.',
      keywords: [
        'test',
        'тест',
        'pubspec',
        'package',
        'пакет',
        'dependenc',
        'analyze',
        'ошибк',
        'fix',
        'исправ',
      ],
      instructions:
          '- Always add packages via `flutter pub add <pkg>` (or `dart pub add <pkg>`) instead of manually editing `pubspec.yaml`.\n'
          '- After editing Dart files, check errors with `getLspDiagnostics` and fix them with `editFile` (or verify with `runCommand` running `flutter analyze`).\n'
          '- Write fast, deterministic tests using `flutter_test` (`WidgetTester`) or `package:test` and verify with `runCommand` running `flutter test`.',
    ),
    RoxumSkill(
      id: 'genkit-dart-ai-flows',
      name: 'Genkit Dart & AI Agent Flows',
      description:
          'Builds type-safe AI flows, structured outputs, and MCP integrations in Dart/Flutter.',
      keywords: [
        'genkit',
        'ai flow',
        'genui',
        'structured output',
        'mcp',
        'mcp-server',
        'агент',
        'gemini',
        'llm',
      ],
      instructions:
          '- For Dart/Flutter AI workflows, prefer strongly-typed request/response schemas and streaming responses.\n'
          '- When `dart mcp-server` is enabled in MCP settings, prefer its native Dart Analysis Server / DTD tools for `pub.dev` search, `pubspec.yaml` edits, hot reload, and runtime error inspection.\n'
          '- Keep prompts modular: store project-specific workflows in `.agents/skills/<skill-name>/SKILL.md` with YAML frontmatter (`name`, `description`).',
    ),
    RoxumSkill(
      id: 'flutter-apk-diagnostics',
      name: 'Flutter Android APK & ARM64 Build Diagnostics',
      description:
          'Diagnoses Flutter APK/Gradle build failures with -v logs and handles ARM64 gen_snapshot issues.',
      keywords: [
        'apk',
        'gradle',
        'gradlew',
        'gen_snapshot',
        'aot',
        'android-arm',
        'сборк',
        'build apk',
        'use_integer_division',
      ],
      instructions:
          '- When `flutter build apk` fails, FIRST re-run with `-v` (`flutter build apk --release -v`) or read the saved output via `readOutput` to inspect the exact failing subprocess command.\n'
          '- NEVER grep recursively through `/root/flutter/` when a build fails.\n'
          '- Call `checkEnvironment` to verify `uname -m`, `qemu-x86_64`, and `gen_snapshot` artifacts under `bin/cache/artifacts/engine/android-*-release/`.\n'
          '- If 32-bit `android-arm` (`armeabi-v7a`) fails on ARM64 due to a mismatched `gen_snapshot` (e.g. `use_integer_division` unknown flag), either fix the `android-arm-release/linux-arm64/gen_snapshot` artifact/wrapper or build 64-bit only: `flutter build apk --release --target-platform android-arm64`.',
    ),
    RoxumSkill(
      id: 'quantum-plugin-author',
      name: 'QuantumIDE Plugins, Extensions & UI Customization',
      description:
          'Creates, upgrades, and debugs QuantumIDE JSON plugins (.quantum/plugins/*.json) and live UI/Conduit layouts.',
      keywords: [
        'plugin',
        'plugins',
        'extension',
        'плагин',
        'расширен',
        'кнопк',
        'иконк',
        'сниппет',
        'snippet',
        'персон',
        'persona',
        'чат-бот',
        'ui_layout',
        'клавиш',
      ],
      instructions:
          '- Always call `listPlugins` first to see installed plugins and parse errors, and call `getPluginSchema` if you need valid icon names, button actions, or sidebar/panel IDs.\n'
          '- Use `upsertPlugin` to create or update plugins cleanly — it validates the JSON, saves to `.quantum/plugins/<id>.json`, and hot-reloads the IDE immediately (Explorer icons, Editor top bar buttons, Command Palette, Conduit terminal commands & virtual keys, Roxum AI personas, and CodeForge snippets).\n'
          '- Use `id: "ui_layout_custom"` when editing the user\'s Conduit terminal keypad, panel tabs, or Activity Bar layout so it takes precedence.\n'
          '- Supported `customButtons` actions: `"command"` (runs in terminal), `"ai_prompt"` (opens Roxum & runs prompt), `"open_tab"` (`explorer`, `search`, `structure`, `disk`, `problems`, `git`, `preview`, `packages`, `liveShare`, `plugins`, `appLogs`), and `"snippet"` (inserts into active editor).\n'
          '- Use `togglePlugin` or `deletePlugin` when asked to disable or remove plugins.',
    ),
  ];

  /// Loads global (`managedSkillsDir`, `~/.quantum/skills`) and project-local
  /// (`.agents/skills/*/SKILL.md`, `.quantum/skills/*/SKILL.md`) skills.
  /// Project skills override global skills with the same id.
  static List<RoxumSkill> loadWorkspaceSkills(
    String workspace, {
    String? overrideManagedDir,
  }) {
    final byId = <String, RoxumSkill>{};
    final roots = <({Directory dir, String scope})>[];
    final seenPaths = <String>{};

    void addRoot(String? dirPath, String scope) {
      if (dirPath == null || dirPath.trim().isEmpty) return;
      final normalized = p.normalize(dirPath);
      if (seenPaths.add(normalized)) {
        roots.add((dir: Directory(normalized), scope: scope));
      }
    }

    addRoot(overrideManagedDir ?? managedSkillsDir, 'global');

    final home = PlatformUtils.userHomeDir;
    if (home.trim().isNotEmpty && home != '/') {
      addRoot(p.join(home, '.quantum', 'skills'), 'global');
    }

    if (workspace.trim().isNotEmpty) {
      addRoot(p.join(workspace, '.agents', 'skills'), 'project');
      addRoot(p.join(workspace, '.quantum', 'skills'), 'project');
    }

    for (final root in roots) {
      if (!root.dir.existsSync()) continue;
      try {
        final entries = root.dir.listSync()
          ..sort((a, b) => a.path.compareTo(b.path));
        for (final entity in entries) {
          if (entity is! Directory) continue;
          final base = p.basename(entity.path);
          if (base.startsWith('.')) continue;
          final skillFile = File(p.join(entity.path, 'SKILL.md'));
          if (!skillFile.existsSync()) continue;
          final parsed = _parseSkillMarkdown(
            skillFile,
            scope: root.scope,
            maxBodyChars: 16000,
          );
          if (parsed != null) {
            byId[parsed.id.toLowerCase()] = parsed;
          }
        }
      } catch (_) {}
    }
    return byId.values.toList(growable: false);
  }

  /// Returns all available skills (workspace > global > built-in).
  static List<RoxumSkill> loadAllSkills(
    String workspace, {
    String? overrideManagedDir,
  }) {
    final byId = <String, RoxumSkill>{
      for (final s in builtinSkills) s.id.toLowerCase(): s,
    };
    for (final s in loadWorkspaceSkills(
      workspace,
      overrideManagedDir: overrideManagedDir,
    )) {
      byId[s.id.toLowerCase()] = s;
    }
    return byId.values.toList(growable: false);
  }

  /// Finds a skill by id or name for on-demand loading via `useSkill`.
  static RoxumSkill? findSkill(
    String workspace,
    String query, {
    String? overrideManagedDir,
  }) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return null;
    final all = loadAllSkills(
      workspace,
      overrideManagedDir: overrideManagedDir,
    );
    for (final s in all) {
      if (s.id.toLowerCase() == q || s.name.toLowerCase() == q) return s;
    }
    for (final s in all) {
      if (s.id.toLowerCase().contains(q) || s.name.toLowerCase().contains(q)) {
        return s;
      }
    }
    return null;
  }

  /// Compact progressive-disclosure catalog listing every available skill's
  /// id, version, resource count, and short description so the agent can load
  /// any skill or bundled reference via `useSkill`.
  static String buildSkillsCatalogBlock(
    String workspace, {
    String? overrideManagedDir,
  }) {
    final all = loadAllSkills(
      workspace,
      overrideManagedDir: overrideManagedDir,
    );
    if (all.isEmpty) return '';
    final buf = StringBuffer(
      '\n[AVAILABLE SKILLS — call `useSkill(name: "<id>")` for full instructions, or `useSkill(name: "<id>", file: "<path>")` to read bundled references/templates]:\n',
    );
    for (final s in all) {
      final tags = <String>[
        if (s.version != null && s.version!.isNotEmpty) 'v${s.version}',
        if (s.resources.isNotEmpty) '${s.resources.length} files',
        if (s.sourcePath != null) 'SKILL.md',
      ];
      final tagStr = tags.isEmpty ? '' : ' (${tags.join(', ')})';
      buf.writeln(
        '- `${s.id}`$tagStr: ${s.description.isEmpty ? s.name : s.description}',
      );
    }
    return buf.toString().trimRight();
  }

  static RoxumSkill? _parseSkillMarkdown(
    File file, {
    required String scope,
    int maxBodyChars = 16000,
  }) {
    try {
      final raw = file.readAsStringSync().trim();
      if (raw.isEmpty) return null;
      final folderName = p.basename(file.parent.path);
      var name = folderName;
      var description = '';
      String? version;
      var body = raw;
      final explicitKeywords = <String>[];

      if (raw.startsWith('---')) {
        final endIdx = raw.indexOf('\n---', 3);
        if (endIdx != -1) {
          final fm = raw.substring(3, endIdx);
          body = raw.substring(endIdx + 4).trim();
          final nameMatch =
              RegExp(r'^name:\s*(.+)$', multiLine: true).firstMatch(fm);
          final descMatch =
              RegExp(r'^description:\s*(.+)$', multiLine: true).firstMatch(fm);
          final verMatch =
              RegExp(r'^\s*version:\s*(.+)$', multiLine: true).firstMatch(fm);
          final kwMatch = RegExp(
            r'^keywords:\s*\[([^\]]*)\]',
            multiLine: true,
          ).firstMatch(fm);
          if (nameMatch != null) {
            name = _unquote(nameMatch.group(1)!);
          }
          if (descMatch != null) {
            description = _unquote(descMatch.group(1)!);
          }
          if (verMatch != null) {
            final parsedVer = _unquote(verMatch.group(1)!);
            if (parsedVer.isNotEmpty) version = parsedVer;
          }
          if (kwMatch != null) {
            explicitKeywords.addAll(
              kwMatch
                  .group(1)!
                  .split(',')
                  .map(_unquote)
                  .where((w) => w.isNotEmpty),
            );
          }
        }
      }

      // Read optional `.skill_meta.json` sidecar written by RemoteSkillRegistryService.
      String? repo;
      final metaKeywords = <String>[];
      try {
        final metaFile = File(p.join(file.parent.path, '.skill_meta.json'));
        if (metaFile.existsSync()) {
          final decoded = jsonDecode(metaFile.readAsStringSync());
          if (decoded is Map) {
            final rawRepo = decoded['repo']?.toString().trim();
            if (rawRepo != null && rawRepo.isNotEmpty) repo = rawRepo;
            final rawTag = decoded['installedTag']?.toString().trim();
            if ((version == null || version.isEmpty) &&
                rawTag != null &&
                rawTag.isNotEmpty) {
              version = rawTag.replaceFirst(RegExp(r'^[vV]'), '');
            }
            final extra = decoded['extraKeywords'];
            if (extra is List) {
              for (final item in extra) {
                final kw = item.toString().trim().toLowerCase();
                if (kw.isNotEmpty) metaKeywords.add(kw);
              }
            }
          }
        }
      } catch (_) {}

      final keywords = <String>{
        ...explicitKeywords.map((e) => e.toLowerCase()),
        ...metaKeywords,
        ...name
            .toLowerCase()
            .split(RegExp(r'[^a-zа-яё0-9]+'))
            .where((w) => w.length >= 3),
        ...description
            .toLowerCase()
            .split(RegExp(r'[^a-zа-яё0-9]+'))
            .where((w) => w.length >= 4),
      }.take(36).toList(growable: false);

      final resources = _listSkillResources(file.parent);
      final clippedBody = body.length > maxBodyChars
          ? '${body.substring(0, maxBodyChars)}\n...'
          : body;

      return RoxumSkill(
        id: folderName,
        name: name,
        description: description,
        keywords: keywords,
        instructions: clippedBody,
        sourcePath: file.path,
        version: version,
        repo: repo,
        scope: scope,
        resources: resources,
      );
    } catch (_) {
      return null;
    }
  }

  static String _unquote(String s) =>
      s.trim().replaceAll(RegExp('^["\']|["\']\$'), '').trim();

  static List<String> _listSkillResources(Directory dir, {int maxCount = 80}) {
    final found = <String>[];
    for (final sub in const [
      'scripts',
      'references',
      'templates',
      'examples',
      'resources',
    ]) {
      final d = Directory(p.join(dir.path, sub));
      if (!d.existsSync()) continue;
      try {
        for (final e in d.listSync(recursive: true, followLinks: false)) {
          if (e is File) {
            final rel = p.relative(e.path, from: dir.path).replaceAll('\\', '/');
            found.add(rel);
            if (found.length >= maxCount) break;
          }
        }
      } catch (_) {}
      if (found.length >= maxCount) break;
    }
    found.sort();
    return found;
  }

  /// Selects up to [maxSkills] most relevant skills for the current user prompt
  /// and active editor file, formatting a compact prompt block.
  static String buildMatchedSkillsBlock({
    required String workspace,
    required String userPrompt,
    String? activeFilePath,
    int maxSkills = 2,
    String? overrideManagedDir,
  }) {
    final query =
        '${userPrompt.toLowerCase()} ${(activeFilePath ?? '').toLowerCase()}';
    if (query.trim().isEmpty) return '';

    final allSkills = loadAllSkills(
      workspace,
      overrideManagedDir: overrideManagedDir,
    );

    final scored = <({RoxumSkill skill, int score})>[];
    for (final skill in allSkills) {
      var score = 0;
      if (query.contains(skill.id.toLowerCase()) ||
          query.contains(skill.name.toLowerCase())) {
        score += 5;
      }
      for (final kw in skill.keywords) {
        if (kw.isNotEmpty && query.contains(kw.toLowerCase())) {
          score += skill.sourcePath != null ? 2 : 1;
        }
      }
      if (score > 0) {
        scored.add((skill: skill, score: score));
      }
    }

    if (scored.isEmpty) return '';
    scored.sort((a, b) => b.score.compareTo(a.score));

    final selected = scored.take(maxSkills).map((e) => e.skill).toList();
    final buf = StringBuffer('\n[ACTIVE AGENT SKILLS (loaded on demand)]:\n');
    for (final s in selected) {
      final badge = s.version != null && s.version!.isNotEmpty
          ? ' v${s.version}'
          : '';
      final origin = s.scope == 'project'
          ? ' (project SKILL.md)'
          : (s.sourcePath != null ? ' (installed SKILL.md)' : '');
      buf.writeln('### ${s.name}$badge$origin');
      final body = s.instructions.length > 1500
          ? '${s.instructions.substring(0, 1500)}\n... [call useSkill(name: "${s.id}") for full instructions]'
          : s.instructions;
      buf.writeln(body);
      if (s.resources.isNotEmpty) {
        buf.writeln(
          '[Bundled resources (${s.resources.length}): call `useSkill(name: "${s.id}")` for full routing table or `useSkill(name: "${s.id}", file: "<relative-path>")` to read references/templates]',
        );
      }
    }
    return buf.toString();
  }
}

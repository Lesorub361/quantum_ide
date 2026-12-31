import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quantum_agent/quantum_agent.dart' as qa;

/// Declarative post-edit automation hook configured in `.quantum/hooks.json`.
class PostEditHookRule {
  final String id;
  final String glob;
  final String command;
  final bool enabled;

  const PostEditHookRule({
    required this.id,
    required this.glob,
    required this.command,
    this.enabled = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'glob': glob,
        'command': command,
        'enabled': enabled,
      };

  factory PostEditHookRule.fromJson(Map<String, dynamic> json) {
    return PostEditHookRule(
      id: json['id']?.toString().trim().isNotEmpty == true
          ? json['id'].toString().trim()
          : 'hook',
      glob: json['glob']?.toString().trim() ?? '*',
      command: json['command']?.toString().trim() ?? '',
      enabled: json['enabled'] != false,
    );
  }
}

/// Workspace / global hooks configuration stored in `.quantum/hooks.json`.
class RoxumHooksConfig {
  final bool enableSafetyGuardrails;
  final bool protectSecretFiles;
  final bool autoFormatDart;
  final List<String> blockedCommandPatterns;
  final List<String> protectedFileGlobs;
  final List<PostEditHookRule> postEditHooks;

  const RoxumHooksConfig({
    this.enableSafetyGuardrails = true,
    this.protectSecretFiles = true,
    this.autoFormatDart = false,
    this.blockedCommandPatterns = const [],
    this.protectedFileGlobs = const [],
    this.postEditHooks = const [],
  });

  static const RoxumHooksConfig defaults = RoxumHooksConfig(
    enableSafetyGuardrails: true,
    protectSecretFiles: true,
    autoFormatDart: false,
    blockedCommandPatterns: [],
    protectedFileGlobs: [
      '.env',
      '.env.*',
      '*.jks',
      '*.keystore',
      'key.properties',
      'keystore.properties',
      'id_rsa',
      'id_ed25519',
    ],
    postEditHooks: [
      PostEditHookRule(
        id: 'dart-format',
        glob: '*.dart',
        command: 'dart format {{file}}',
        enabled: false,
      ),
      PostEditHookRule(
        id: 'flutter-l10n',
        glob: '*.arb',
        command: 'flutter gen-l10n',
        enabled: false,
      ),
    ],
  );

  RoxumHooksConfig copyWith({
    bool? enableSafetyGuardrails,
    bool? protectSecretFiles,
    bool? autoFormatDart,
    List<String>? blockedCommandPatterns,
    List<String>? protectedFileGlobs,
    List<PostEditHookRule>? postEditHooks,
  }) {
    return RoxumHooksConfig(
      enableSafetyGuardrails:
          enableSafetyGuardrails ?? this.enableSafetyGuardrails,
      protectSecretFiles: protectSecretFiles ?? this.protectSecretFiles,
      autoFormatDart: autoFormatDart ?? this.autoFormatDart,
      blockedCommandPatterns:
          blockedCommandPatterns ?? this.blockedCommandPatterns,
      protectedFileGlobs: protectedFileGlobs ?? this.protectedFileGlobs,
      postEditHooks: postEditHooks ?? this.postEditHooks,
    );
  }

  Map<String, dynamic> toJson() => {
        'enableSafetyGuardrails': enableSafetyGuardrails,
        'protectSecretFiles': protectSecretFiles,
        'autoFormatDart': autoFormatDart,
        'blockedCommandPatterns': blockedCommandPatterns,
        'protectedFileGlobs': protectedFileGlobs,
        'postEditHooks': postEditHooks.map((e) => e.toJson()).toList(),
      };

  factory RoxumHooksConfig.fromJson(Map<String, dynamic> json) {
    final rawPost = (json['postEditHooks'] as List?) ?? const [];
    return RoxumHooksConfig(
      enableSafetyGuardrails: json['enableSafetyGuardrails'] != false,
      protectSecretFiles: json['protectSecretFiles'] != false,
      autoFormatDart: json['autoFormatDart'] == true,
      blockedCommandPatterns: (json['blockedCommandPatterns'] as List?)
              ?.map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList(growable: false) ??
          const [],
      protectedFileGlobs: (json['protectedFileGlobs'] as List?)
              ?.map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList(growable: false) ??
          defaults.protectedFileGlobs,
      postEditHooks: rawPost
          .whereType<Map>()
          .map((e) => PostEditHookRule.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.command.isNotEmpty)
          .toList(growable: false),
    );
  }

  static File configFileForWorkspace(String workspace) =>
      File(p.join(workspace, '.quantum', 'hooks.json'));

  static RoxumHooksConfig loadForWorkspace(String workspace) {
    if (workspace.trim().isEmpty) return defaults;
    final file = configFileForWorkspace(workspace);
    if (!file.existsSync()) return defaults;
    try {
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is Map) {
        return RoxumHooksConfig.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return defaults;
  }

  static Future<File> saveForWorkspace(
    String workspace,
    RoxumHooksConfig config,
  ) async {
    final file = configFileForWorkspace(workspace);
    await file.parent.create(recursive: true);
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(config.toJson()),
      flush: true,
    );
    return file;
  }
}

/// Lifecycle hook implementation for QuantumIDE's Roxum agent:
/// - `beforeTool`: blocks destructive shell commands and edits to secret/signing
///   files unless explicitly permitted in `.quantum/hooks.json`.
/// - `afterTool`: triggers matching `postEditHooks` (e.g. `dart format`,
///   `flutter gen-l10n`, targeted unit test) and appends compact hook feedback.
class RoxumProjectHooks extends qa.AgentHooks {
  RoxumProjectHooks({
    required this.workspace,
    required this.config,
    this.runShellCommand,
  });

  final String workspace;
  final RoxumHooksConfig config;

  /// Optional shell runner returning `(exitCode, output)` for `postEditHooks`.
  final Future<({int exitCode, String output})> Function(String command)?
      runShellCommand;

  static const Set<String> _writeTools = {
    'writeFile',
    'editFile',
    'multiEditFile',
    'insertAtLine',
    'replaceAllInFile',
    'deleteFile',
    'renamePath',
  };

  static final List<({RegExp pattern, String reason})> _builtinDangerCommands = [
    (
      pattern: RegExp(r'\brm\s+-[a-zA-Z]*r[a-zA-Z]*f[a-zA-Z]*\s+(/|~|\$HOME)(\s|$)'),
      reason: 'Разрушительная команда удаления корневой/домашней директории заблокирована Guardrails.',
    ),
    (
      pattern: RegExp(r'\bgit\s+push\s+.*(--force|-f)\b'),
      reason: 'Принудительный `git push --force` заблокирован Guardrails.',
    ),
    (
      pattern: RegExp(r'\bgit\s+reset\s+--hard\b'),
      reason: '`git reset --hard` может уничтожить несохранённую работу и заблокирован Guardrails.',
    ),
    (
      pattern: RegExp(r'\b(mkfs|dd\s+if=|shutdown|reboot)\b'),
      reason: 'Системная разрушительная команда заблокирована Guardrails.',
    ),
  ];

  @override
  FutureOr<qa.HookDecision> beforeTool(qa.ToolCall call, qa.Tool tool) {
    // 1. Shell command guardrails
    if (config.enableSafetyGuardrails &&
        (call.name == 'runCommand' || call.name == 'shell')) {
      final cmd = call.arguments['command']?.toString() ?? '';
      for (final danger in _builtinDangerCommands) {
        if (danger.pattern.hasMatch(cmd)) {
          return qa.HookBlock(
            danger.reason,
            hint:
                'Используй безопасную альтернативу (например `createCheckpoint` или обычный `git push`) либо отключи правило в `.quantum/hooks.json`.',
          );
        }
      }
      for (final rawPat in config.blockedCommandPatterns) {
        try {
          if (RegExp(rawPat).hasMatch(cmd)) {
            return qa.HookBlock(
              'Команда заблокирована пользовательским правилом в `.quantum/hooks.json`: `$rawPat`.',
            );
          }
        } catch (_) {}
      }
    }

    // 2. Protected secret/signing files guardrail
    if (config.protectSecretFiles && _writeTools.contains(call.name)) {
      final targetPath = (call.arguments['filePath'] ??
              call.arguments['oldPath'] ??
              call.arguments['newPath'] ??
              '')
          .toString()
          .trim();
      if (targetPath.isNotEmpty && _isProtectedFile(targetPath)) {
        return qa.HookBlock(
          'Файл «$targetPath» защищён от автоматического изменения (секреты / ключи подписи).',
          hint:
              'Попроси пользователя отредактировать секреты вручную или отключи `protectSecretFiles` в `.quantum/hooks.json`.',
        );
      }
    }

    return const qa.HookProceed();
  }

  @override
  Future<qa.ToolOutcome> afterTool(
    qa.ToolCall call,
    qa.Tool tool,
    qa.ToolOutcome outcome,
  ) async {
    if (outcome.isError || runShellCommand == null) return outcome;
    if (!_writeTools.contains(call.name) || call.name == 'deleteFile') {
      return outcome;
    }

    final filePath =
        (call.arguments['filePath'] ?? call.arguments['newPath'] ?? '')
            .toString()
            .trim();
    if (filePath.isEmpty) return outcome;

    final relPath = _toRelative(filePath);
    final hooksToRun = <PostEditHookRule>[
      if (config.autoFormatDart && relPath.toLowerCase().endsWith('.dart'))
        const PostEditHookRule(
          id: 'auto-dart-format',
          glob: '*.dart',
          command: 'dart format {{file}}',
          enabled: true,
        ),
      for (final h in config.postEditHooks)
        if (h.enabled && _matchesGlob(relPath, h.glob)) h,
    ];

    if (hooksToRun.isEmpty) return outcome;

    // Deduplicate identical expanded commands.
    final seenCmds = <String>{};
    final hookNotes = <String>[];
    for (final hook in hooksToRun) {
      final quotedRel = "'${relPath.replaceAll("'", "'\\''")}'";
      final cmd = hook.command
          .replaceAll('{{file}}', quotedRel)
          .replaceAll('{{relPath}}', quotedRel);
      if (!seenCmds.add(cmd)) continue;
      try {
        final res = await runShellCommand!(cmd).timeout(
          const Duration(seconds: 20),
        );
        final cleaned = res.output
            .replaceAll(
              RegExp(
                r'\s*Woah! You appear to be trying to run flutter as root\.[\s\S]*?(?:without superuser privileges\.|📎)\s*',
              ),
              ' ',
            )
            .trim();
        final shortOut = cleaned.length > 240
            ? '${cleaned.substring(0, 240)}…'
            : cleaned;
        final changedNote =
            hook.id == 'auto-dart-format' && cleaned.contains('(1 changed)')
                ? ' (line numbers may have shifted)'
                : '';
        hookNotes.add(
          res.exitCode == 0
              ? '[Hook:${hook.id} OK]$changedNote${shortOut.isEmpty ? '' : ' $shortOut'}'
              : '[Hook:${hook.id} exit=${res.exitCode}] $shortOut',
        );
      } catch (e) {
        hookNotes.add('[Hook:${hook.id} error] $e');
      }
    }

    if (hookNotes.isEmpty) return outcome;
    return qa.ToolOutcome.ok('${outcome.output}\n${hookNotes.join('\n')}');
  }

  bool _isProtectedFile(String path) {
    final norm = _toRelative(path).toLowerCase();
    final base = p.basename(norm);
    for (final glob in config.protectedFileGlobs) {
      if (_matchesGlob(base, glob.toLowerCase()) ||
          _matchesGlob(norm, glob.toLowerCase())) {
        return true;
      }
    }
    return false;
  }

  String _toRelative(String rawPath) {
    final norm = rawPath.replaceAll('\\', '/');
    final ws = workspace.replaceAll('\\', '/');
    if (ws.isNotEmpty && norm.startsWith('$ws/')) {
      return norm.substring(ws.length + 1);
    }
    return norm;
  }

  static bool _matchesGlob(String path, String glob) {
    final g = glob.trim().replaceAll('\\', '/');
    if (g.isEmpty || g == '*' || g == '**') return true;
    final norm = path.replaceAll('\\', '/');
    final target = g.contains('/') ? norm : p.basename(norm);
    final escaped = RegExp.escape(g)
        .replaceAll(r'\*\*', '.*')
        .replaceAll(r'\*', '[^/]*')
        .replaceAll(r'\?', '.');
    return RegExp('^$escaped\$', caseSensitive: false).hasMatch(target);
  }
}

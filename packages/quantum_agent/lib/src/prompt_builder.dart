/// Structured system-prompt builder: environment facts, hierarchical project
/// rules (`AGENTS.md` / `CLAUDE.md` / `GEMINI.md` / `.quantumrules`),
/// diagnostic rules, skills catalog and MCP summary.
library;

import 'dart:io';

import 'skills.dart';

class EnvironmentSnapshot {
  const EnvironmentSnapshot({
    required this.os,
    required this.arch,
    required this.workspace,
    this.shellWorkspace,
    this.activeFile,
    this.date,
    this.extraNotes = const [],
  });

  final String os;
  final String arch;
  final String workspace;
  final String? shellWorkspace;
  final String? activeFile;
  final String? date;
  final List<String> extraNotes;

  bool get isArm64 {
    final a = arch.toLowerCase();
    return a.contains('arm64') || a.contains('aarch64');
  }

  /// Best-effort runtime snapshot using `dart:io` (safe on Android & Desktop).
  static EnvironmentSnapshot current({
    required String workspace,
    String? shellWorkspace,
    String? activeFile,
    List<String> extraNotes = const [],
  }) {
    final archMatch = RegExp(
      r'\b(arm64|aarch64|x64|x86_64|ia32|arm|riscv64)\b',
      caseSensitive: false,
    ).firstMatch(Platform.version);
    final now = DateTime.now().toIso8601String().split('T').first;
    return EnvironmentSnapshot(
      os: Platform.operatingSystem,
      arch: archMatch?.group(1) ?? 'unknown',
      workspace: workspace,
      shellWorkspace: shellWorkspace,
      activeFile: activeFile,
      date: now,
      extraNotes: extraNotes,
    );
  }
}

class ProjectRuleFile {
  const ProjectRuleFile(this.label, this.content);
  final String label;
  final String content;
}

class PromptBuilder {
  const PromptBuilder._();

  static const defaultRuleFilenames = [
    '.quantum/AGENTS.md',
    'AGENTS.md',
    '.quantumrules',
    'GEMINI.md',
    'CLAUDE.md',
    '.cursorrules',
  ];

  /// Loads hierarchical rule files: global (`<home>/.quantum/AGENTS.md`)
  /// followed by workspace rules, capped so weak models aren't drowned.
  static List<ProjectRuleFile> loadRules({
    required String workspace,
    String? globalRulesDir,
    int maxWorkspaceFiles = 2,
    int maxCharsPerFile = 3500,
  }) {
    final out = <ProjectRuleFile>[];
    void tryAdd(String path, String label) {
      try {
        final f = File(path);
        if (!f.existsSync()) return;
        final text = f.readAsStringSync().trim();
        if (text.isEmpty) return;
        final clipped = text.length > maxCharsPerFile
            ? '${text.substring(0, maxCharsPerFile)}\n… [truncated]'
            : text;
        out.add(ProjectRuleFile(label, clipped));
      } catch (_) {}
    }

    if (globalRulesDir != null && globalRulesDir.trim().isNotEmpty) {
      tryAdd(
        '$globalRulesDir${Platform.pathSeparator}AGENTS.md',
        'global/AGENTS.md',
      );
    }

    if (workspace.trim().isNotEmpty) {
      var taken = 0;
      for (final rel in defaultRuleFilenames) {
        if (taken >= maxWorkspaceFiles) break;
        final before = out.length;
        tryAdd('$workspace${Platform.pathSeparator}$rel', rel);
        if (out.length > before) taken++;
      }
    }
    return out;
  }

  /// Renders a concise environment section including ARM64 / mobile SDK hints
  /// when running on `arm64`/`aarch64`.
  static String formatEnvironment(EnvironmentSnapshot env) {
    final b = StringBuffer()
      ..writeln('- Host: ${env.os} (${env.arch})')
      ..writeln(
        '- Workspace root: ${env.workspace.isEmpty ? '(none open)' : env.workspace}'
        '${env.shellWorkspace != null && env.shellWorkspace != env.workspace && env.shellWorkspace!.isNotEmpty ? ' (shell path: `${env.shellWorkspace}`)' : ''}',
      );
    if (env.activeFile != null && env.activeFile!.isNotEmpty) {
      b.writeln('- Active file: ${env.activeFile}');
    }
    if (env.date != null && env.date!.isNotEmpty) {
      b.writeln('- Date: ${env.date}');
    }
    if (env.isArm64 || env.os == 'android') {
      b.writeln(
        '- ARM64 runtime note: Flutter SDK on Android/linux-arm64 often wraps '
        'engine binaries (`gen_snapshot`). If `flutter build apk --release` '
        'fails on 32-bit `android-arm` (`use_integer_division` / AOT '
        'snapshotter), inspect the toolchain via `checkEnvironment` or build '
        '64-bit only with `flutter build apk --release --target-platform android-arm64`.',
      );
    }
    for (final note in env.extraNotes) {
      if (note.trim().isNotEmpty) b.writeln('- ${note.trim()}');
    }
    return b.toString().trimRight();
  }

  /// Builds a complete system prompt for standalone or integrated agents.
  static String build({
    required EnvironmentSnapshot env,
    String? baseInstructions,
    List<ProjectRuleFile> rules = const [],
    SkillRegistry? skills,
    List<String> mcpSummaryLines = const [],
  }) {
    final b = StringBuffer();
    if (baseInstructions != null && baseInstructions.trim().isNotEmpty) {
      b.writeln(baseInstructions.trim());
      b.writeln();
    } else {
      b.writeln(
        'You are an autonomous software engineer. Solve the user\'s task '
        'end-to-end with tool calls, verify your changes, and answer concisely.',
      );
      b.writeln();
    }

    b.writeln('# Environment');
    b.writeln(formatEnvironment(env));
    b.writeln();

    b.writeln('# Diagnostics & Efficiency Protocol');
    b.writeln(
      '- Follow: reproduce -> identify root cause -> minimal fix -> verify.',
    );
    b.writeln(
      '- When a build fails, FIRST rerun with `-v` / `--verbose` (or read the '
      'saved log via `readOutput`) to see the exact failing command and error.',
    );
    b.writeln(
      '- NEVER run repeated recursive `grep`/`find` loops over SDK or system '
      'directories (e.g. `/root/flutter`). If a search yields nothing twice, '
      'switch strategy immediately.',
    );
    b.writeln(
      '- When a tool saves oversized output (`full output saved as "outN"`), '
      'use `readOutput` to inspect the omitted middle instead of re-running '
      'the command.',
    );

    if (skills != null && skills.all.isNotEmpty) {
      b.writeln();
      b.writeln('# Skills');
      b.writeln(skills.formatCatalog());
    }

    if (mcpSummaryLines.isNotEmpty) {
      b.writeln();
      b.writeln('# Connected MCP Servers');
      for (final line in mcpSummaryLines) {
        b.writeln('- $line');
      }
    }

    if (rules.isNotEmpty) {
      b.writeln();
      b.writeln('# Project Rules');
      for (final r in rules) {
        b.writeln('## ${r.label}');
        b.writeln(r.content);
        b.writeln();
      }
    }

    return b.toString().trim();
  }
}

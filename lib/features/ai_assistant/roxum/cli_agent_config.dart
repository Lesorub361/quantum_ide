import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/models/agent_activity_item.dart';
import 'package:quantum_ide/core/services/cli_installer_service.dart';
import 'package:quantum_ide/core/utils/shell_utils.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_connection.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart'
    show RoxumTimelineItem, RoxumTimelineKind;

/// Permission / execution mode passed to external CLI agents (`agy`, `claude`, `dsh`).
enum CliPermissionMode {
  bypass(
    'bypass',
    'Bypass',
    'Полный доступ (Bypass)',
    'Автоматически одобряет все команды и правки — рекомендуется для headless-чата',
    Color(0xFFF59E0B),
  ),
  auto(
    'auto',
    'Auto',
    'Авто (Auto)',
    'Агент сам решает, какие безопасные действия запускать (в старых версиях CLI может отклонять команды)',
    Color(0xFF38BDF8),
  ),
  acceptEdits(
    'accept-edits',
    'Edits',
    'Авто-правки (Accept edits)',
    'Автоматически применяет правки файлов и базовые операции',
    Color(0xFF22C55E),
  ),
  plan(
    'plan',
    'Plan',
    'План (только чтение)',
    'Анализ проекта и пошаговый план без внесения изменений',
    Color(0xFFA78BFA),
  ),
  sandbox(
    'sandbox',
    'Sandbox',
    'Песочница (Sandbox)',
    'Строгие ограничения на команды и доступ к системе',
    Color(0xFF10B981),
  );

  final String id;
  final String shortLabel;
  final String title;
  final String subtitle;
  final Color color;

  const CliPermissionMode(
    this.id,
    this.shortLabel,
    this.title,
    this.subtitle,
    this.color,
  );

  IconData get icon => switch (this) {
    CliPermissionMode.bypass => LucideIcons.shield_alert,
    CliPermissionMode.auto => LucideIcons.zap,
    CliPermissionMode.acceptEdits => LucideIcons.file_code,
    CliPermissionMode.plan => LucideIcons.compass,
    CliPermissionMode.sandbox => LucideIcons.shield_check,
  };

  static CliPermissionMode fromId(String? value, CliPermissionMode fallback) {
    return CliPermissionMode.values.firstWhere(
      (m) => m.id == value || m.name == value,
      orElse: () => fallback,
    );
  }

  String toAgyFlag() => switch (this) {
    CliPermissionMode.bypass => '--dangerously-skip-permissions',
    CliPermissionMode.auto => '--mode auto',
    CliPermissionMode.acceptEdits => '--mode accept-edits',
    CliPermissionMode.plan => '--mode plan',
    CliPermissionMode.sandbox => '--sandbox',
  };

  String toClaudePermissionMode() => switch (this) {
    CliPermissionMode.bypass => 'bypassPermissions',
    CliPermissionMode.auto => 'auto',
    CliPermissionMode.acceptEdits => 'acceptEdits',
    CliPermissionMode.plan => 'plan',
    CliPermissionMode.sandbox => 'dontAsk',
  };

  String toDshMode() => switch (this) {
    CliPermissionMode.bypass => 'danger-full-access',
    CliPermissionMode.auto => 'workspace-write',
    CliPermissionMode.acceptEdits => 'workspace-write',
    CliPermissionMode.plan => 'read-only',
    CliPermissionMode.sandbox => 'read-only',
  };

  List<String> toGeminiFlags() => switch (this) {
    CliPermissionMode.bypass => const ['--yolo'],
    CliPermissionMode.auto => const ['--approval-mode auto_edit'],
    CliPermissionMode.acceptEdits => const ['--approval-mode auto_edit'],
    CliPermissionMode.plan => const ['--approval-mode plan'],
    CliPermissionMode.sandbox => const ['--sandbox'],
  };

  List<String> toOpencodeFlags() => switch (this) {
    CliPermissionMode.bypass => const ['--auto'],
    CliPermissionMode.auto => const ['--auto'],
    CliPermissionMode.acceptEdits => const ['--auto'],
    CliPermissionMode.plan => const [],
    CliPermissionMode.sandbox => const [],
  };

  List<String> toCodexFlags() => switch (this) {
    CliPermissionMode.bypass => const [
      '--dangerously-bypass-approvals-and-sandbox',
    ],
    CliPermissionMode.auto => const ['-s workspace-write'],
    CliPermissionMode.acceptEdits => const ['-s workspace-write'],
    CliPermissionMode.plan => const ['-s read-only'],
    CliPermissionMode.sandbox => const ['-s read-only'],
  };
}

class CliAgentModelVariant {
  final CliAgentModelInfo model;
  final String mode;

  const CliAgentModelVariant({required this.model, required this.mode});
}

class CliAgentModelGroup {
  final String baseLabel;
  final List<CliAgentModelVariant> variants;

  const CliAgentModelGroup({required this.baseLabel, required this.variants});

  CliAgentModelInfo get primary => variants.first.model;
  bool get hasModes => variants.length > 1;
}

class CliAgentModelInfo {
  final String id;
  final String label;

  const CliAgentModelInfo({required this.id, required this.label});

  static final _modeSuffixRe = RegExp(r'^(.+?)\s*\(([^)]+)\)\s*$');

  static int _modeRank(String mode) {
    switch (mode.trim().toLowerCase()) {
      case 'low':
        return 0;
      case 'medium':
        return 1;
      case 'high':
        return 2;
      case 'xhigh':
        return 3;
      case 'max':
        return 4;
      case 'carbon':
        return 5;
      case 'neon':
        return 6;
      default:
        return 10;
    }
  }

  /// Groups variants sharing the same base model label (e.g.
  /// `Gemini Neon (Low/Medium/High/XHigh)`) into a single card with mode chips.
  static List<CliAgentModelGroup> groupModels(List<CliAgentModelInfo> models) {
    final buckets = <String, List<CliAgentModelVariant>>{};
    final labels = <String, String>{};
    for (final m in models) {
      final match = _modeSuffixRe.firstMatch(m.label.trim());
      if (match != null) {
        final base = match.group(1)!.trim();
        final mode = match.group(2)!.trim();
        final key = base.toLowerCase();
        labels.putIfAbsent(key, () => base);
        buckets
            .putIfAbsent(key, () => [])
            .add(CliAgentModelVariant(model: m, mode: mode));
      } else {
        final key = m.label.trim().toLowerCase();
        labels.putIfAbsent(key, () => m.label.trim());
        buckets
            .putIfAbsent(key, () => [])
            .add(CliAgentModelVariant(model: m, mode: ''));
      }
    }
    final groups = <CliAgentModelGroup>[];
    for (final entry in buckets.entries) {
      final list = entry.value;
      if (list.length > 1) {
        list.sort((a, b) => _modeRank(a.mode).compareTo(_modeRank(b.mode)));
      }
      groups.add(
        CliAgentModelGroup(
          baseLabel: labels[entry.key] ?? entry.key,
          variants: list,
        ),
      );
    }
    return groups;
  }

  /// Returns an empty list so models always come dynamically from the CLI
  /// (`agy models`, `opencode models`, `gemini --list-models`) or from a
  /// connected QuantumIDE [AiConnection] provider — never hardcoded lists.
  static List<CliAgentModelInfo> presetsFor(AgentKind kind) => const [];

  /// Parses `agy models` stdout (`<id>\t<label>` lines, ignoring Go init logs).
  static List<CliAgentModelInfo> parseAgyModelsOutput(String raw) {
    final cleaned = CliAgentCommandBuilder.stripAnsi(raw);
    final result = <CliAgentModelInfo>[];
    final seen = <String>{};
    for (final rawLine in const LineSplitter().convert(cleaned)) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('ERROR:') ||
          line.startsWith('INFO:') ||
          line.startsWith('WARN:') ||
          line.startsWith('Fetching ') ||
          line.startsWith('Usage:')) {
        continue;
      }
      final parts = line.split('\t');
      String id;
      String label;
      if (parts.length >= 2) {
        id = parts.first.trim();
        label = parts.sublist(1).join(' ').trim();
      } else {
        final ws = line.split(RegExp(r'\s{2,}'));
        if (ws.length >= 2) {
          id = ws.first.trim();
          label = ws.sublist(1).join(' ').trim();
        } else {
          final firstSpace = line.indexOf(' ');
          if (firstSpace > 0) {
            id = line.substring(0, firstSpace).trim();
            label = line.substring(firstSpace + 1).trim();
          } else {
            id = line;
            label = line;
          }
        }
      }
      if (id.isEmpty ||
          id.contains(':') ||
          !RegExp(r'^[A-Za-z0-9._/\-]+$').hasMatch(id)) {
        continue;
      }
      if (seen.add(id)) {
        result.add(
          CliAgentModelInfo(id: id, label: label.isEmpty ? id : label),
        );
      }
    }
    return result;
  }

  /// Parses `opencode models` stdout (`provider/model` lines).
  static List<CliAgentModelInfo> parseOpencodeModelsOutput(String raw) {
    final cleaned = CliAgentCommandBuilder.stripAnsi(raw);
    final result = <CliAgentModelInfo>[];
    final seen = <String>{};
    for (final rawLine in const LineSplitter().convert(cleaned)) {
      final line = rawLine.trim();
      if (line.isEmpty ||
          line.startsWith('ERROR:') ||
          line.startsWith('WARN:') ||
          line.startsWith('INFO:') ||
          line.contains(' ') ||
          !line.contains('/')) {
        continue;
      }
      if (!RegExp(r'^[A-Za-z0-9._~:\-]+/[A-Za-z0-9._~:/\-]+$').hasMatch(line)) {
        continue;
      }
      if (!seen.add(line)) continue;
      final slash = line.indexOf('/');
      final provider = line.substring(0, slash);
      final model = line.substring(slash + 1);
      final freeTag = model.endsWith('-free') || model == 'big-pickle'
          ? ' · бесплатно'
          : '';
      result.add(
        CliAgentModelInfo(id: line, label: '$model ($provider$freeTag)'),
      );
    }
    return result;
  }

  /// Parses `gemini --list-models` stdout (`<id> (<Label>)` header lines).
  static List<CliAgentModelInfo> parseGeminiModelsOutput(String raw) {
    final cleaned = CliAgentCommandBuilder.stripAnsi(raw);
    final result = <CliAgentModelInfo>[];
    final seen = <String>{};
    final entryRe = RegExp(r'^([A-Za-z0-9._\-]+)(?:\s+\(([^)]+)\))?$');
    for (final rawLine in const LineSplitter().convert(cleaned)) {
      if (rawLine.startsWith(' ') || rawLine.startsWith('\t')) continue;
      final line = rawLine.trim();
      if (line.isEmpty ||
          line.startsWith('Available ') ||
          line.startsWith('ERROR:') ||
          line.startsWith('WARN:') ||
          line.startsWith('Ripgrep ')) {
        continue;
      }
      final m = entryRe.firstMatch(line);
      if (m == null) continue;
      final id = m.group(1)!.trim();
      if (id.isEmpty || id.endsWith(':')) continue;
      final lbl = (m.group(2) ?? '').trim();
      if (seen.add(id)) {
        result.add(
          CliAgentModelInfo(
            id: id,
            label: lbl.isEmpty || lbl == id ? id : '$id ($lbl)',
          ),
        );
      }
    }
    return result;
  }
}

class CliAgentConfig {
  final String model;
  final String effort;
  final CliPermissionMode permissionMode;
  final bool continueSession;
  final bool useStreamJson;
  final List<String> allowedTools;
  final String extraArgs;

  /// Optional [AiConnection.id] from QuantumIDE's connected AI providers.
  /// When empty, the CLI uses its own OAuth/subscription login.
  final String providerConnectionId;

  const CliAgentConfig({
    this.model = '',
    this.effort = 'default',
    this.permissionMode = CliPermissionMode.bypass,
    this.continueSession = true,
    this.useStreamJson = true,
    this.allowedTools = const [],
    this.extraArgs = '',
    this.providerConnectionId = '',
  });

  static const List<String> effortOptions = [
    'default',
    'low',
    'medium',
    'high',
    'xhigh',
    'max',
  ];

  static const List<String> claudeDefaultTools = [
    'Read',
    'Edit',
    'Write',
    'Bash',
    'Glob',
    'Grep',
    'WebSearch',
    'WebFetch',
  ];

  static String effortLabel(String effort) => switch (effort) {
    'default' => 'Авто',
    'low' => 'Low',
    'medium' => 'Medium',
    'high' => 'High',
    'xhigh' => 'XHigh',
    'max' => 'Max',
    _ => effort,
  };

  factory CliAgentConfig.defaultsFor(AgentKind kind) => switch (kind) {
    AgentKind.antigravity => const CliAgentConfig(
      permissionMode: CliPermissionMode.bypass,
      continueSession: true,
      useStreamJson: true,
    ),
    AgentKind.claudeCode => const CliAgentConfig(
      permissionMode: CliPermissionMode.bypass,
      continueSession: true,
      useStreamJson: true,
    ),
    AgentKind.deepseekHarness => const CliAgentConfig(
      permissionMode: CliPermissionMode.auto,
      continueSession: true,
      useStreamJson: true,
    ),
    AgentKind.geminiCli => const CliAgentConfig(
      permissionMode: CliPermissionMode.bypass,
      continueSession: true,
      useStreamJson: true,
    ),
    AgentKind.opencode => const CliAgentConfig(
      permissionMode: CliPermissionMode.bypass,
      continueSession: true,
      useStreamJson: true,
    ),
    AgentKind.codex => const CliAgentConfig(
      permissionMode: CliPermissionMode.bypass,
      continueSession: true,
      useStreamJson: true,
    ),
    AgentKind.native => const CliAgentConfig(),
  };

  CliAgentConfig copyWith({
    String? model,
    String? effort,
    CliPermissionMode? permissionMode,
    bool? continueSession,
    bool? useStreamJson,
    List<String>? allowedTools,
    String? extraArgs,
    String? providerConnectionId,
  }) {
    return CliAgentConfig(
      model: model ?? this.model,
      effort: effort ?? this.effort,
      permissionMode: permissionMode ?? this.permissionMode,
      continueSession: continueSession ?? this.continueSession,
      useStreamJson: useStreamJson ?? this.useStreamJson,
      allowedTools: allowedTools ?? this.allowedTools,
      extraArgs: extraArgs ?? this.extraArgs,
      providerConnectionId: providerConnectionId ?? this.providerConnectionId,
    );
  }

  Map<String, dynamic> toJson() => {
    'model': model,
    'effort': effort,
    'permissionMode': permissionMode.id,
    'continueSession': continueSession,
    'useStreamJson': useStreamJson,
    'allowedTools': allowedTools,
    'extraArgs': extraArgs,
    'providerConnectionId': providerConnectionId,
  };

  factory CliAgentConfig.fromJson(Map<String, dynamic> json, AgentKind kind) {
    final def = CliAgentConfig.defaultsFor(kind);
    final rawTools = (json['allowedTools'] as List?) ?? const [];
    final eff = json['effort']?.toString() ?? def.effort;
    return CliAgentConfig(
      model: json['model']?.toString() ?? def.model,
      effort: effortOptions.contains(eff) ? eff : def.effort,
      permissionMode: CliPermissionMode.fromId(
        json['permissionMode']?.toString(),
        def.permissionMode,
      ),
      continueSession: json['continueSession'] is bool
          ? json['continueSession'] as bool
          : def.continueSession,
      useStreamJson: json['useStreamJson'] is bool
          ? json['useStreamJson'] as bool
          : def.useStreamJson,
      allowedTools: rawTools
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList(),
      extraArgs: json['extraArgs']?.toString() ?? def.extraArgs,
      providerConnectionId:
          json['providerConnectionId']?.toString() ?? def.providerConnectionId,
    );
  }

  static Map<String, CliAgentConfig> decodeMap(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      final out = <String, CliAgentConfig>{};
      for (final entry in decoded.entries) {
        final key = entry.key.toString();
        final kind = AgentKind.fromStored(key);
        if (entry.value is Map) {
          out[kind.stableId] = CliAgentConfig.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
            kind,
          );
        }
      }
      return out;
    } catch (_) {
      return const {};
    }
  }

  static String encodeMap(Map<String, CliAgentConfig> map) {
    final json = <String, dynamic>{
      for (final e in map.entries) e.key: e.value.toJson(),
    };
    return jsonEncode(json);
  }
}

class CliMcpServerEntry {
  final String name;
  final String detail;
  final bool enabled;

  const CliMcpServerEntry({
    required this.name,
    this.detail = '',
    this.enabled = true,
  });
}

class CliToolsSnapshot {
  final List<CliMcpServerEntry> mcpServers;
  final List<String> skills;
  final List<String> agents;
  final List<String> plugins;
  final String authSummary;
  final String rawSummary;
  final String? error;

  const CliToolsSnapshot({
    this.mcpServers = const [],
    this.skills = const [],
    this.agents = const [],
    this.plugins = const [],
    this.authSummary = '',
    this.rawSummary = '',
    this.error,
  });

  static List<CliMcpServerEntry> parseAgyMcpList(String raw) {
    final clean = CliAgentCommandBuilder.stripAnsi(raw);
    final entries = <CliMcpServerEntry>[];
    for (final rawLine in const LineSplitter().convert(clean)) {
      final line = rawLine.trim();
      final lower = line.toLowerCase();
      if (line.isEmpty ||
          line.startsWith('ERROR:') ||
          line.startsWith('INFO:') ||
          line.startsWith('WARN:') ||
          lower.startsWith('proot warning:') ||
          lower.startsWith('proot info:') ||
          lower.startsWith('cat:') ||
          line.startsWith('┌') ||
          line.startsWith('│') ||
          line.startsWith('└') ||
          line.startsWith('▲') ||
          lower.startsWith('no mcp') ||
          lower.startsWith('no servers') ||
          lower.startsWith('add servers with') ||
          lower.startsWith('try ') ||
          line.startsWith('NAME') ||
          line.startsWith('---')) {
        continue;
      }
      final disabled = lower.contains('disabled') || lower.contains('отключ');
      final parts = line.split(RegExp(r'\s+|\t+'));
      if (parts.isEmpty) continue;
      final name = parts.first.replaceAll(RegExp(r'[:;,\[\]]'), '').trim();
      if (name.isEmpty) continue;
      entries.add(
        CliMcpServerEntry(name: name, detail: line, enabled: !disabled),
      );
    }
    return entries;
  }

  static List<String> parseSimpleList(String raw) {
    final clean = CliAgentCommandBuilder.stripAnsi(raw);
    final out = <String>[];
    for (final rawLine in const LineSplitter().convert(clean)) {
      final line = rawLine.trim();
      final lower = line.toLowerCase();
      if (line.isEmpty ||
          line.startsWith('ERROR:') ||
          line.startsWith('INFO:') ||
          line.startsWith('WARN:') ||
          lower.startsWith('proot warning:') ||
          lower.startsWith('proot info:') ||
          line.startsWith('Ripgrep is not available') ||
          line.startsWith('Project hooks disabled') ||
          lower.startsWith('no plugins') ||
          lower.startsWith('no marketplace plugins') ||
          lower.startsWith('no agents') ||
          lower.startsWith('no skills') ||
          lower.startsWith('no extensions') ||
          lower.startsWith('no mcp') ||
          line.startsWith('---')) {
        continue;
      }
      out.add(line);
    }
    return out;
  }

  /// Parses `opencode debug skill` JSON array into clean `name — description` lines.
  static List<String> parseOpencodeSkills(String raw) {
    final clean = CliAgentCommandBuilder.stripAnsi(raw).trim();
    final start = clean.indexOf('[');
    final end = clean.lastIndexOf(']');
    if (start >= 0 && end > start) {
      try {
        final decoded = jsonDecode(clean.substring(start, end + 1));
        if (decoded is List) {
          final out = <String>[];
          for (final item in decoded) {
            if (item is! Map) continue;
            final name = item['name']?.toString().trim() ?? '';
            final desc = item['description']?.toString().trim() ?? '';
            if (name.isEmpty) continue;
            final shortDesc = desc.length > 100
                ? '${desc.substring(0, 100)}…'
                : desc;
            out.add(shortDesc.isEmpty ? name : '$name — $shortDesc');
          }
          return out;
        }
      } catch (_) {}
    }
    return parseSimpleList(raw);
  }

  /// Parses `opencode agent list` keeping only `<name> (<role>)` headers.
  static List<String> parseOpencodeAgents(String raw) {
    final clean = CliAgentCommandBuilder.stripAnsi(raw);
    final headerRe = RegExp(r'^([A-Za-z0-9._\-]+)\s+\(([^)]+)\)$');
    final out = <String>[];
    for (final rawLine in const LineSplitter().convert(clean)) {
      if (rawLine.startsWith(' ') || rawLine.startsWith('\t')) continue;
      final line = rawLine.trim();
      if (headerRe.hasMatch(line)) out.add(line);
    }
    return out;
  }

  /// Parses `claude auth status` JSON into a concise human-readable line.
  static String parseClaudeAuthStatus(String raw) {
    final clean = CliAgentCommandBuilder.stripAnsi(raw).trim();
    if (clean.isEmpty) return 'Статус неизвестен';
    try {
      final start = clean.indexOf('{');
      final end = clean.lastIndexOf('}');
      if (start >= 0 && end > start) {
        final decoded = jsonDecode(clean.substring(start, end + 1));
        if (decoded is Map) {
          final loggedIn = decoded['loggedIn'] == true;
          final method = decoded['authMethod']?.toString() ?? '';
          final email = decoded['email']?.toString() ?? '';
          if (loggedIn) {
            return [
              'Вход выполнен',
              if (email.isNotEmpty) email,
              if (method.isNotEmpty && method != 'none') method,
            ].join(' · ');
          }
          return 'Не выполнен вход (claude auth login)';
        }
      }
    } catch (_) {}
    return clean;
  }
}

/// Single quota bucket returned by `agy usage --json` (e.g. 5-hour or weekly window).
class AgyQuotaBucket {
  final String id;
  final String name;
  final String description;
  final String window;
  final double remainingFraction;
  final DateTime? resetTime;

  const AgyQuotaBucket({
    required this.id,
    required this.name,
    this.description = '',
    this.window = '',
    required this.remainingFraction,
    this.resetTime,
  });

  int get remainingPercent => (remainingFraction * 100).round().clamp(0, 100);

  bool get isWeekly =>
      window == 'weekly' ||
      id.contains('weekly') ||
      name.toLowerCase().contains('weekly');

  bool get isFiveHour =>
      window == '5h' ||
      id.contains('5h') ||
      name.toLowerCase().contains('five hour') ||
      name.toLowerCase().contains('5-hour');

  String get shortLabel => isWeekly
      ? 'Нед'
      : (isFiveHour ? '5ч' : (window.isNotEmpty ? window : name));

  String get title =>
      isWeekly ? 'Недельный лимит' : (isFiveHour ? 'Лимит за 5 часов' : name);

  Color get statusColor {
    if (remainingFraction < 0.20) return const Color(0xFFEF4444);
    if (remainingFraction < 0.45) return const Color(0xFFF59E0B);
    return const Color(0xFF22C55E);
  }

  String formatResetCountdown({DateTime? now}) {
    final rt = resetTime;
    if (rt == null) return '';
    final diff = rt.difference(now ?? DateTime.now());
    if (diff <= Duration.zero) return 'скоро сброс';
    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final minutes = diff.inMinutes % 60;
    if (days > 0) return 'через $days д $hours ч';
    if (hours > 0) return 'через $hours ч $minutes м';
    return 'через ${minutes < 1 ? 1 : minutes} м';
  }

  String formatResetCountdownShort({DateTime? now}) {
    final rt = resetTime;
    if (rt == null) return '';
    final diff = rt.difference(now ?? DateTime.now());
    if (diff <= Duration.zero) return 'сейчас';
    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final minutes = diff.inMinutes % 60;
    if (days > 0) return '${days}д ${hours}ч';
    if (hours > 0) return '${hours}ч ${minutes}м';
    return '${minutes < 1 ? 1 : minutes}м';
  }

  String formatResetLocal() {
    final rt = resetTime;
    if (rt == null) return '';
    final l = rt.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(l.day)}.${two(l.month)} ${two(l.hour)}:${two(l.minute)}';
  }
}

/// Model group in `agy usage --json` (e.g. `Gemini Models`, `Claude and GPT models`).
class AgyQuotaGroup {
  final String name;
  final String description;
  final List<AgyQuotaBucket> buckets;

  const AgyQuotaGroup({
    required this.name,
    this.description = '',
    this.buckets = const [],
  });

  String get shortName {
    final lower = name.toLowerCase();
    if (lower.contains('gemini')) return 'Gemini';
    if (lower.contains('claude') || lower.contains('gpt'))
      return 'Claude / GPT';
    return name;
  }

  bool matchesModel(String modelId) {
    final m = modelId.trim().toLowerCase();
    final lower = name.toLowerCase();
    final is3pModel =
        m.contains('claude') ||
        m.contains('gpt') ||
        m.contains('opus') ||
        m.contains('sonnet') ||
        m.startsWith('o1') ||
        m.startsWith('o3');
    if (is3pModel) {
      return lower.contains('claude') || lower.contains('gpt');
    }
    return lower.contains('gemini');
  }

  AgyQuotaBucket? get weeklyBucket {
    for (final b in buckets) {
      if (b.isWeekly) return b;
    }
    return null;
  }

  AgyQuotaBucket? get fiveHourBucket {
    for (final b in buckets) {
      if (b.isFiveHour) return b;
    }
    return null;
  }
}

/// Parsed account quota snapshot from `agy usage --json` (with text/TSV fallback).
class AgyQuotaSnapshot {
  final List<AgyQuotaGroup> groups;
  final String description;
  final DateTime fetchedAt;
  final String? error;

  const AgyQuotaSnapshot({
    this.groups = const [],
    this.description = '',
    required this.fetchedAt,
    this.error,
  });

  bool get isEmpty => groups.isEmpty;

  AgyQuotaGroup? groupForModel(String modelId) {
    if (groups.isEmpty) return null;
    for (final g in groups) {
      if (g.matchesModel(modelId)) return g;
    }
    return groups.first;
  }

  static final _tsvQuotaRe = RegExp(
    r'^(.+?)\t(.+?)\t(\d+(?:\.\d+)?)%(?:\t(.*))?$',
  );
  static final _tableQuotaRe = RegExp(
    r'^(.+?)\s{2,}(.+?)\s{2,}(\d+(?:\.\d+)?)%\s*(.*)$',
  );
  static final _localDateRe = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})\s+(\d{2}):(\d{2})(?::(\d{2}))?(?:\s*([+-]\d{2})(?::?(\d{2}))?)?$',
  );

  static DateTime? _parseResetTime(String? raw) {
    final s = (raw ?? '').trim();
    if (s.isEmpty) return null;
    final iso = DateTime.tryParse(s);
    if (iso != null) return iso;
    final m = _localDateRe.firstMatch(s);
    if (m == null) return null;
    final year = int.tryParse(m.group(1)!) ?? 0;
    final month = int.tryParse(m.group(2)!) ?? 1;
    final day = int.tryParse(m.group(3)!) ?? 1;
    final hour = int.tryParse(m.group(4)!) ?? 0;
    final minute = int.tryParse(m.group(5)!) ?? 0;
    final second = int.tryParse(m.group(6) ?? '0') ?? 0;
    final tzHStr = m.group(7);
    if (tzHStr != null) {
      final tzH = int.tryParse(tzHStr) ?? 0;
      final tzM = int.tryParse(m.group(8) ?? '0') ?? 0;
      final sign = tzH < 0 ? -1 : 1;
      final offset = Duration(hours: tzH.abs(), minutes: tzM) * sign;
      return DateTime.utc(
        year,
        month,
        day,
        hour,
        minute,
        second,
      ).subtract(offset);
    }
    return DateTime(year, month, day, hour, minute, second);
  }

  static List<AgyQuotaGroup> _parseTextLines(List<String> lines) {
    final byGroup = <String, List<AgyQuotaBucket>>{};
    for (final line in lines) {
      if (line.isEmpty ||
          line == 'Quota:' ||
          line.startsWith('ERROR:') ||
          line.startsWith('INFO:') ||
          line.startsWith('WARN:') ||
          line.contains('Fetching usage')) {
        continue;
      }
      final match =
          _tsvQuotaRe.firstMatch(line) ?? _tableQuotaRe.firstMatch(line);
      if (match == null) continue;
      final groupName = match.group(1)!.trim();
      final bucketName = match.group(2)!.trim();
      final pct = double.tryParse(match.group(3)!) ?? 0;
      final resetRaw = match.group(4)?.trim();
      final lowerBucket = bucketName.toLowerCase();
      final window = lowerBucket.contains('weekly')
          ? 'weekly'
          : (lowerBucket.contains('five hour') || lowerBucket.contains('5h')
                ? '5h'
                : '');
      byGroup
          .putIfAbsent(groupName, () => [])
          .add(
            AgyQuotaBucket(
              id: '${groupName.toLowerCase().replaceAll(' ', '_')}_${window.isEmpty ? bucketName : window}',
              name: bucketName,
              window: window,
              remainingFraction: (pct / 100.0).clamp(0.0, 1.0),
              resetTime: _parseResetTime(resetRaw),
            ),
          );
    }
    return [
      for (final e in byGroup.entries)
        AgyQuotaGroup(name: e.key, buckets: e.value),
    ];
  }

  static AgyQuotaSnapshot parse(String raw, {DateTime? now}) {
    final ts = now ?? DateTime.now();
    final stripped = CliAgentCommandBuilder.stripAnsi(raw);
    final lines = <String>[];
    for (final rawLine in stripped.split('\n')) {
      final nonEmpty = rawLine
          .split('\r')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      if (nonEmpty.isNotEmpty) lines.add(nonEmpty.last);
    }

    String description = '';
    String? responseText;
    for (final line in lines.reversed) {
      if (!line.startsWith('{') || !line.endsWith('}')) continue;
      try {
        final decoded = jsonDecode(line);
        if (decoded is! Map) continue;
        final map = Map<String, dynamic>.from(decoded);
        final cmd = map['command'] is Map
            ? Map<String, dynamic>.from(map['command'] as Map)
            : null;
        final data = cmd?['data'] is Map
            ? Map<String, dynamic>.from(cmd!['data'] as Map)
            : (map['data'] is Map
                  ? Map<String, dynamic>.from(map['data'] as Map)
                  : null);
        if (data != null) {
          description = data['description']?.toString() ?? '';
          final rawGroups = data['groups'];
          if (rawGroups is List) {
            final groups = <AgyQuotaGroup>[];
            for (final item in rawGroups) {
              if (item is! Map) continue;
              final gm = Map<String, dynamic>.from(item);
              final rawBuckets = gm['buckets'];
              final buckets = <AgyQuotaBucket>[];
              if (rawBuckets is List) {
                for (final bItem in rawBuckets) {
                  if (bItem is! Map) continue;
                  final bm = Map<String, dynamic>.from(bItem);
                  final frac = (bm['remaining_fraction'] as num?)?.toDouble();
                  if (frac == null) continue;
                  buckets.add(
                    AgyQuotaBucket(
                      id: bm['id']?.toString() ?? '',
                      name: bm['name']?.toString() ?? '',
                      description: bm['description']?.toString() ?? '',
                      window: bm['window']?.toString() ?? '',
                      remainingFraction: frac.clamp(0.0, 1.0),
                      resetTime: _parseResetTime(bm['reset_time']?.toString()),
                    ),
                  );
                }
              }
              if (buckets.isNotEmpty) {
                groups.add(
                  AgyQuotaGroup(
                    name: gm['name']?.toString() ?? 'Quota',
                    description: gm['description']?.toString() ?? '',
                    buckets: buckets,
                  ),
                );
              }
            }
            if (groups.isNotEmpty) {
              return AgyQuotaSnapshot(
                groups: groups,
                description: description,
                fetchedAt: ts,
              );
            }
          }
        }
        final resp = map['response']?.toString();
        if (resp != null && resp.trim().isNotEmpty) {
          responseText = resp;
        }
      } catch (_) {}
    }

    final fallbackLines = responseText != null
        ? responseText
              .split('\n')
              .map((l) => l.trim())
              .where((l) => l.isNotEmpty)
              .toList()
        : lines;
    final parsedText = _parseTextLines(fallbackLines);
    if (parsedText.isNotEmpty) {
      return AgyQuotaSnapshot(
        groups: parsedText,
        description: description,
        fetchedAt: ts,
      );
    }

    final joined = lines
        .where((l) => !l.startsWith('ERROR: logging before'))
        .join(' ')
        .trim();
    final lower = joined.toLowerCase();
    if (lower.contains('not logged in') ||
        lower.contains('authentication required') ||
        lower.contains('unauthenticated') ||
        lower.contains('please sign in') ||
        lower.contains('login required')) {
      return AgyQuotaSnapshot(
        fetchedAt: ts,
        error: 'CLI не авторизован. Выполните `agy login` в терминале.',
      );
    }
    return AgyQuotaSnapshot(
      fetchedAt: ts,
      error: joined.isEmpty
          ? 'Не удалось получить квоту (`agy usage`).'
          : (joined.length > 220 ? '${joined.substring(0, 220)}…' : joined),
    );
  }
}

/// Account authentication status parsed from `agy login --status`.
class AgyAccountInfo {
  final bool signedIn;
  final String email;
  final String method;
  final String rawStatus;
  final DateTime checkedAt;

  const AgyAccountInfo({
    required this.signedIn,
    this.email = '',
    this.method = '',
    this.rawStatus = '',
    required this.checkedAt,
  });

  static final _signedInRe = RegExp(
    r'signed in as\s+(\S+?)(?:\s+\(([^)]+)\))?\.?\s*$',
    caseSensitive: false,
  );
  static final _authUrlRe = RegExp(r"""https://[^\s<>"')]+""");

  /// Extracts the OAuth sign-in URL printed by `agy login --no-browser`.
  static String? extractAuthUrl(String raw) {
    final clean = CliAgentCommandBuilder.stripAnsi(raw);
    for (final m in _authUrlRe.allMatches(clean)) {
      final url = m.group(0)?.trim() ?? '';
      if (url.contains('accounts.google.com') ||
          url.contains('oauth') ||
          url.contains('auth')) {
        return url;
      }
    }
    return _authUrlRe.firstMatch(clean)?.group(0)?.trim();
  }

  static AgyAccountInfo parse(String raw, {DateTime? now}) {
    final ts = now ?? DateTime.now();
    final clean = CliAgentCommandBuilder.stripAnsi(raw);
    final lines = clean
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty && !l.startsWith('ERROR: logging before'))
        .toList();
    for (final line in lines) {
      final m = _signedInRe.firstMatch(line);
      if (m != null) {
        return AgyAccountInfo(
          signedIn: true,
          email: m.group(1)?.trim() ?? '',
          method: m.group(2)?.trim() ?? '',
          rawStatus: line,
          checkedAt: ts,
        );
      }
    }
    final joined = lines.join(' ').trim();
    final lower = joined.toLowerCase();
    if (lower.contains('not signed in') ||
        lower.contains('not logged in') ||
        lower.contains('signed out')) {
      return AgyAccountInfo(
        signedIn: false,
        rawStatus: 'Вход не выполнен',
        checkedAt: ts,
      );
    }
    return AgyAccountInfo(
      signedIn: false,
      rawStatus: joined.isEmpty ? 'Статус аккаунта неизвестен' : joined,
      checkedAt: ts,
    );
  }
}

class CliAgentCommandBuilder {
  static final _ansiRe = RegExp(r'\x1B\[[0-9;?]*[ -/]*[@-~]');

  static String stripAnsi(String input) => input.replaceAll(_ansiRe, '');

  static const String baseEnvExport =
      'export PATH="\$HOME/.local/bin:/root/.local/bin:/root/.agy/bin:/root/.antigravity/bin:/root/.gemini/antigravity/bin:/usr/local/bin:/usr/bin:/bin:\$PATH:\$(npm prefix -g 2>/dev/null)/bin:/usr/local/lib/nodejs/bin" '
      'IS_SANDBOX=1';

  /// Repairs `opencode` symlinks broken by PRoot `--link2symlink` hardlinks
  /// (where `opencode.exe` points to a host-only `/data/data/.../.l2s.*` path).
  static const String opencodeHealShell =
      'if ! command -v opencode >/dev/null 2>&1 || [ ! -e "\$(command -v opencode)" ] || [ ! -x "\$(command -v opencode)" ]; then '
      '_oc_real=\$(find /usr/lib/node_modules/opencode-ai/node_modules /usr/local/lib/node_modules/opencode-ai/node_modules "\$(npm prefix -g 2>/dev/null)/lib/node_modules/opencode-ai/node_modules" -maxdepth 3 -type f \\( -name opencode -o -name \'.l2s.opencode*\' \\) -size +10M 2>/dev/null | head -n 1); '
      'if [ -n "\$_oc_real" ]; then chmod +x "\$_oc_real" 2>/dev/null || true; ln -sfn "\$_oc_real" /usr/local/bin/opencode 2>/dev/null || true; hash -r; fi; '
      'fi';

  static bool supportsModelDiscovery(AgentKind kind) =>
      kind == AgentKind.antigravity ||
      kind == AgentKind.opencode ||
      kind == AgentKind.geminiCli;

  /// Qualifies a model ID with OpenCode's expected `<provider>/<model>` prefix
  /// when binding a QuantumIDE [AiConnection].
  static String qualifyOpencodeModel(String model, AiConnection? conn) {
    final trimmed = model.trim();
    if (trimmed.isEmpty || conn == null) return trimmed;
    final lowerBase = conn.baseUrl.toLowerCase();
    String? prefix;
    if (isOpenRouterConnection(conn)) {
      prefix = 'openrouter';
    } else if (lowerBase.contains('deepseek')) {
      prefix = 'deepseek';
    } else if (conn.kind == 'anthropic' || lowerBase.contains('anthropic')) {
      prefix = 'anthropic';
    } else if (conn.kind == 'gemini' || lowerBase.contains('googleapis.com')) {
      prefix = 'google';
    } else if (lowerBase.contains('api.openai.com') || conn.kind == 'openai') {
      prefix = 'openai';
    }
    if (prefix == null) return trimmed;
    if (trimmed.startsWith('$prefix/')) return trimmed;
    return '$prefix/$trimmed';
  }

  /// Materializes attachments to files under [workspace] (or temp dir) so
  /// external CLI agents can inspect attached text/images instead of dropping them.
  static Future<String> appendAttachmentsToPrompt({
    required String prompt,
    required List<RoxumAttachment> attachments,
    required String workspace,
    required String Function(String hostPath) toGuestPath,
  }) async {
    if (attachments.isEmpty) return prompt;
    final buf = StringBuffer(prompt.trim());
    final attachDir = workspace.isNotEmpty
        ? p.join(workspace, '.quantum', 'cli_attachments')
        : p.join(Directory.systemTemp.path, 'quantum_cli_attachments');
    final stamp = DateTime.now().millisecondsSinceEpoch;
    var wroteHeader = false;
    void header() {
      if (!wroteHeader) {
        buf.writeln();
        buf.writeln();
        buf.writeln('[Прикреплённые файлы:]');
        wroteHeader = true;
      }
    }

    for (var i = 0; i < attachments.length; i++) {
      final att = attachments[i];
      final safeName = att.name.replaceAll(RegExp(r'[^A-Za-z0-9._\-]'), '_');
      if (att.textContent != null && att.textContent!.isNotEmpty) {
        header();
        final text = att.textContent!;
        if (text.length <= 12000) {
          buf.writeln('--- ${att.name} ---');
          buf.writeln(text);
          buf.writeln('--- конец ${att.name} ---');
          continue;
        }
        try {
          await Directory(attachDir).create(recursive: true);
          final file = File(p.join(attachDir, '${stamp}_${i}_$safeName'));
          await file.writeAsString(text);
          buf.writeln('- ${att.name}: ${toGuestPath(file.path)}');
        } catch (_) {
          buf.writeln('--- ${att.name} (обрезано) ---');
          buf.writeln(text.substring(0, 12000));
        }
      } else if (att.base64Data != null && att.base64Data!.isNotEmpty) {
        header();
        try {
          await Directory(attachDir).create(recursive: true);
          final bytes = base64Decode(att.base64Data!);
          final file = File(p.join(attachDir, '${stamp}_${i}_$safeName'));
          await file.writeAsBytes(bytes);
          buf.writeln(
            '- ${att.name} (${att.mimeType}): ${toGuestPath(file.path)}',
          );
        } catch (_) {
          buf.writeln('- ${att.name} (${att.mimeType}, не удалось сохранить)');
        }
      } else {
        header();
        buf.writeln('- ${att.name}');
      }
    }
    return buf.toString().trim();
  }

  static bool isOpenRouterConnection(AiConnection conn) =>
      conn.id == 'legacy-openrouter' ||
      conn.baseUrl.toLowerCase().contains('openrouter.ai');

  /// Generates `export KEY='...'` statements bridging a connected QuantumIDE
  /// [AiConnection] into external CLI agents (keys stay in-memory per run).
  static String buildProviderEnvExports({
    required AgentKind kind,
    required AiConnection? connection,
  }) {
    if (connection == null ||
        kind == AgentKind.antigravity ||
        kind == AgentKind.native) {
      return '';
    }
    final key = connection.apiKey.trim();
    final rawBase = connection.baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final lowerBase = rawBase.toLowerCase();
    final exports = <String>[];

    void setEnv(String name, String value) {
      if (value.isNotEmpty) {
        exports.add('export $name=${shellQuote(value)}');
      }
    }

    switch (kind) {
      case AgentKind.claudeCode:
        setEnv('ANTHROPIC_API_KEY', key);
        setEnv('ANTHROPIC_AUTH_TOKEN', key);
        if (rawBase.isNotEmpty && !lowerBase.contains('api.anthropic.com')) {
          final anthropicBase = rawBase.endsWith('/v1')
              ? rawBase.substring(0, rawBase.length - 3)
              : rawBase;
          setEnv('ANTHROPIC_BASE_URL', anthropicBase);
        }
      case AgentKind.deepseekHarness:
        if (lowerBase.contains('deepseek')) {
          setEnv('DEEPSEEK_API_KEY', key);
          setEnv('DEEPSEEK_BASE_URL', rawBase);
        }
        setEnv('OPENAI_API_KEY', key);
        setEnv('OPENAI_BASE_URL', rawBase);
        if (isOpenRouterConnection(connection)) {
          setEnv('OPENROUTER_API_KEY', key);
        }
      case AgentKind.geminiCli:
        setEnv('GEMINI_API_KEY', key);
        if (rawBase.isNotEmpty &&
            !lowerBase.contains('generativelanguage.googleapis.com')) {
          setEnv('GOOGLE_GEMINI_BASE_URL', rawBase);
        }
      case AgentKind.opencode:
        if (isOpenRouterConnection(connection)) {
          setEnv('OPENROUTER_API_KEY', key);
        } else if (lowerBase.contains('deepseek')) {
          setEnv('DEEPSEEK_API_KEY', key);
        } else if (connection.kind == 'anthropic' ||
            lowerBase.contains('anthropic')) {
          setEnv('ANTHROPIC_API_KEY', key);
        } else if (connection.kind == 'gemini' ||
            lowerBase.contains('googleapis.com')) {
          setEnv('GEMINI_API_KEY', key);
        }
        setEnv('OPENAI_API_KEY', key);
        setEnv('OPENAI_BASE_URL', rawBase);
      case AgentKind.codex:
        setEnv('OPENAI_API_KEY', key);
        if (rawBase.isNotEmpty && !lowerBase.contains('api.openai.com')) {
          setEnv('OPENAI_BASE_URL', rawBase);
        }
      case AgentKind.antigravity:
      case AgentKind.native:
        break;
    }

    return exports.join(' && ');
  }

  /// Auth / subscription helper commands for each external CLI agent.
  static ({String? loginCmd, String? statusCmd, String? logoutCmd, String note})
  authCommandsFor(AgentKind kind) => switch (kind) {
    AgentKind.antigravity => (
      loginCmd: 'agy login --no-browser',
      statusCmd: 'agy login --status',
      logoutCmd: 'agy logout',
      note: 'Google-аккаунт Antigravity (5ч и недельный лимит).',
    ),
    AgentKind.claudeCode => (
      loginCmd: 'claude auth login',
      statusCmd: 'claude auth status',
      logoutCmd: 'claude auth logout',
      note: 'Подписка Claude Pro/Max через `claude auth login` или подключённый API-провайдер выше.',
    ),
    AgentKind.codex => (
      loginCmd: 'codex login --device-auth',
      statusCmd: 'codex login status',
      logoutCmd: 'codex logout',
      note: 'Подписка ChatGPT Plus/Pro по коду (`codex login --device-auth`) или подключённый OpenAI-совместимый провайдер.',
    ),
    AgentKind.geminiCli => (
      loginCmd: 'NO_BROWSER=true gemini --skip-trust',
      statusCmd: 'gemini --list-models',
      logoutCmd: null,
      note: 'Отдельный Google-вход с URL/кодом (NO_BROWSER=true, своя бесплатная квота) или подключённый Gemini API-ключ.',
    ),
    AgentKind.opencode => (
      loginCmd: '$opencodeHealShell; opencode auth login',
      statusCmd: '$opencodeHealShell; opencode auth list',
      logoutCmd: null,
      note: 'Бесплатные модели `opencode/*-free` работают без входа. Для своих ключей — `opencode auth login` или подключённый провайдер выше.',
    ),
    AgentKind.deepseekHarness => (
      loginCmd: null,
      statusCmd: 'ls -la ~/.dsh',
      logoutCmd: null,
      note: 'Работает через подключённый провайдер выше (API-ключ) или `~/.dsh/settings.yaml`.',
    ),
    AgentKind.native => (
      loginCmd: null,
      statusCmd: null,
      logoutCmd: null,
      note: '',
    ),
  };

  static String buildCommand({
    required AgentKind kind,
    required CliAgentConfig config,
    required String prompt,
    required String guestWorkspace,
    String? sessionId,
    String providerEnvExport = '',
    bool minimalFallback = false,
  }) {
    final cwd = shellQuote(guestWorkspace.isEmpty ? '/root' : guestWorkspace);
    final effectivePrompt =
        ((kind == AgentKind.deepseekHarness || kind == AgentKind.opencode) &&
            config.permissionMode == CliPermissionMode.plan)
        ? '[РЕЖИМ ПЛАНА: только анализируй код и предложи пошаговый план, не изменяй файлы]\n\n$prompt'
        : prompt;
    final quoted = shellQuote(effectivePrompt);
    final extra = config.extraArgs.trim();

    final bin = switch (kind) {
      AgentKind.claudeCode => _buildClaudeCommand(
        config: config,
        quotedPrompt: quoted,
        sessionId: sessionId,
        extra: extra,
        minimalFallback: minimalFallback,
      ),
      AgentKind.antigravity => _buildAgyCommand(
        config: config,
        quotedPrompt: quoted,
        sessionId: sessionId,
        extra: extra,
        minimalFallback: minimalFallback,
      ),
      AgentKind.deepseekHarness => _buildDshCommand(
        config: config,
        quotedPrompt: quoted,
        sessionId: sessionId,
        extra: extra,
        minimalFallback: minimalFallback,
      ),
      AgentKind.geminiCli => _buildGeminiCommand(
        config: config,
        quotedPrompt: quoted,
        sessionId: sessionId,
        extra: extra,
        minimalFallback: minimalFallback,
      ),
      AgentKind.opencode => _buildOpencodeCommand(
        config: config,
        quotedPrompt: quoted,
        sessionId: sessionId,
        extra: extra,
        minimalFallback: minimalFallback,
      ),
      AgentKind.codex => _buildCodexCommand(
        config: config,
        quotedPrompt: quoted,
        sessionId: sessionId,
        extra: extra,
        minimalFallback: minimalFallback,
      ),
      AgentKind.native => 'true',
    };

    final envPrefix = providerEnvExport.isNotEmpty
        ? '$baseEnvExport && $providerEnvExport'
        : baseEnvExport;
    return '$envPrefix && cd $cwd && $bin';
  }

  static String _buildAgyCommand({
    required CliAgentConfig config,
    required String quotedPrompt,
    String? sessionId,
    required String extra,
    required bool minimalFallback,
  }) {
    final args = <String>[];
    if (minimalFallback) {
      // Compatible with older agy builds (e.g. 1.1.27) that reject newer flags.
      if (config.permissionMode == CliPermissionMode.bypass) {
        args.add('--dangerously-skip-permissions');
      }
      args.add('-p');
      args.add(quotedPrompt);
    } else {
      if (config.useStreamJson) {
        args.add('--output-format stream-json');
      }
      if (config.model.trim().isNotEmpty) {
        args.add('--model ${shellQuote(config.model.trim())}');
      }
      if (config.effort != 'default' && config.effort.trim().isNotEmpty) {
        args.add('--effort ${shellQuote(config.effort.trim())}');
      }
      args.add(config.permissionMode.toAgyFlag());
      if (config.continueSession &&
          sessionId != null &&
          sessionId.trim().isNotEmpty) {
        args.add('--conversation ${shellQuote(sessionId.trim())}');
      }
      if (extra.isNotEmpty) args.add(extra);
      args.add('-p');
      args.add(quotedPrompt);
    }
    return 'if ! command -v agy >/dev/null 2>&1; then echo "Antigravity не найден. Установите его в Инструментах."; exit 1; fi; '
        'agy ${args.join(' ')} </dev/null';
  }

  static String _buildClaudeCommand({
    required CliAgentConfig config,
    required String quotedPrompt,
    String? sessionId,
    required String extra,
    required bool minimalFallback,
  }) {
    final args = <String>[
      '-p',
      '--permission-mode ${config.permissionMode.toClaudePermissionMode()}',
    ];
    if (!minimalFallback) {
      if (config.useStreamJson) {
        args.add('--output-format stream-json --verbose');
      }
      if (config.model.trim().isNotEmpty) {
        args.add('--model ${shellQuote(config.model.trim())}');
      }
      if (config.effort != 'default' && config.effort.trim().isNotEmpty) {
        args.add('--effort ${shellQuote(config.effort.trim())}');
      }
      if (config.continueSession &&
          sessionId != null &&
          sessionId.trim().isNotEmpty) {
        args.add('--resume ${shellQuote(sessionId.trim())}');
      }
      if (config.allowedTools.isNotEmpty) {
        args.add('--allowedTools ${shellQuote(config.allowedTools.join(','))}');
      }
      if (extra.isNotEmpty) args.add(extra);
    }
    args.add(quotedPrompt);
    return 'if ! command -v claude >/dev/null 2>&1; then echo "Claude Code не найден. Установите его в Инструментах."; exit 1; fi; '
        'claude ${args.join(' ')} </dev/null';
  }

  static String _buildDshCommand({
    required CliAgentConfig config,
    required String quotedPrompt,
    String? sessionId,
    required String extra,
    required bool minimalFallback,
  }) {
    // Launcher flags (--profile / --patch) must appear BEFORE inner app args.
    // Verified against @deepseek-ai/dsh@0.3.0-rc.5 --profile headless --help:
    // supports --json, --session-id, --permission-mode, --approval-policy, --add-dir
    // (no inline --model flag).
    final hasProfile = RegExp(r'(^|\s)--profile(\s|=)').hasMatch(extra);
    final args = <String>[
      if (!hasProfile) '--profile headless',
      if (extra.isNotEmpty) extra,
      if (!minimalFallback) ...[
        if (config.useStreamJson) '--json',
        '--permission-mode ${config.permissionMode.toDshMode()}',
        '--approval-policy never',
        if (config.continueSession &&
            sessionId != null &&
            sessionId.trim().isNotEmpty)
          '--session-id ${shellQuote(sessionId.trim())}',
      ],
      quotedPrompt,
    ];
    return 'if ! command -v dsh >/dev/null 2>&1; then '
        'echo "dsh не найден, проверяю Node 24 LTS и ставлю @deepseek-ai/dsh@latest"; '
        'ver=\$(node -v 2>/dev/null | tr -d v); major=\$(printf %s "\$ver" | cut -d. -f1); minor=\$(printf %s "\$ver" | cut -d. -f2); patch=\$(printf %s "\$ver" | cut -d. -f3); '
        'if [ "\$major" != 24 ] || [ "\${minor:-0}" -lt 22 ] || { [ "\${minor:-0}" -eq 22 ] && [ "\${patch:-0}" -lt 3 ]; }; then '
        '  if ! command -v n >/dev/null 2>&1; then npm install -g n || exit 1; fi; '
        '  N_PREFIX=/usr/local n 24 || exit 1; hash -r; '
        'fi; '
        'npm install -g --allow-scripts=@deepseek-ai/dsh-subprocess-local,koffi,node-pty,@google/genai,protobufjs @deepseek-ai/dsh@latest '
        '|| { echo "Не удалось установить dsh. Откройте Пакеты → AI Tools."; exit 1; }; '
        'ln -sfn "\$(npm prefix -g)/bin/dsh" /usr/local/bin/dsh 2>/dev/null || true; '
        'export PATH="\$(npm prefix -g)/bin:\$PATH"; '
        'fi; '
        'dsh ${args.join(' ')} </dev/null';
  }

  static String _buildGeminiCommand({
    required CliAgentConfig config,
    required String quotedPrompt,
    String? sessionId,
    required String extra,
    required bool minimalFallback,
  }) {
    final args = <String>['--skip-trust'];
    if (minimalFallback) {
      if (config.permissionMode == CliPermissionMode.bypass) {
        args.add('--yolo');
      }
      args.add('-p');
      args.add(quotedPrompt);
    } else {
      if (config.useStreamJson) {
        args.add('--output-format stream-json');
      }
      if (config.model.trim().isNotEmpty) {
        args.add('--model ${shellQuote(config.model.trim())}');
      }
      args.addAll(config.permissionMode.toGeminiFlags());
      if (config.continueSession &&
          sessionId != null &&
          sessionId.trim().isNotEmpty) {
        args.add('--resume ${shellQuote(sessionId.trim())}');
      }
      if (extra.isNotEmpty) args.add(extra);
      args.add('-p');
      args.add(quotedPrompt);
    }
    return 'if ! command -v gemini >/dev/null 2>&1; then echo "Gemini CLI не найден. Установите его в Пакеты → AI Tools."; exit 1; fi; '
        'gemini ${args.join(' ')} </dev/null';
  }

  static String _buildOpencodeCommand({
    required CliAgentConfig config,
    required String quotedPrompt,
    String? sessionId,
    required String extra,
    required bool minimalFallback,
  }) {
    final args = <String>['run'];
    if (!minimalFallback) {
      if (config.useStreamJson) {
        args.add('--format json --thinking');
      }
      args.addAll(config.permissionMode.toOpencodeFlags());
      if (config.model.trim().isNotEmpty) {
        args.add('--model ${shellQuote(config.model.trim())}');
      }
      if (config.continueSession &&
          sessionId != null &&
          sessionId.trim().isNotEmpty) {
        args.add('--session ${shellQuote(sessionId.trim())}');
      }
      if (extra.isNotEmpty) args.add(extra);
    }
    args.add(quotedPrompt);
    return '$opencodeHealShell; '
        'if ! command -v opencode >/dev/null 2>&1 || [ ! -x "\$(command -v opencode)" ]; then echo "OpenCode CLI не найден. Установите его в Пакеты → AI Tools."; exit 1; fi; '
        'opencode ${args.join(' ')} </dev/null';
  }

  static String _buildCodexCommand({
    required CliAgentConfig config,
    required String quotedPrompt,
    String? sessionId,
    required String extra,
    required bool minimalFallback,
  }) {
    final canResume =
        !minimalFallback &&
        config.continueSession &&
        sessionId != null &&
        sessionId.trim().isNotEmpty;
    final args = <String>['exec'];
    if (canResume) {
      args.add('resume');
      args.add(shellQuote(sessionId.trim()));
    }
    args.add('--skip-git-repo-check');
    if (!minimalFallback) {
      if (config.useStreamJson) {
        args.add('--json');
      }
      if (config.model.trim().isNotEmpty) {
        args.add('--model ${shellQuote(config.model.trim())}');
      }
      args.addAll(config.permissionMode.toCodexFlags());
      if (extra.isNotEmpty) args.add(extra);
    } else if (config.permissionMode == CliPermissionMode.bypass) {
      args.add('--dangerously-bypass-approvals-and-sandbox');
    }
    args.add(quotedPrompt);
    return 'if ! command -v codex >/dev/null 2>&1; then echo "Codex CLI не найден. Установите его в Пакеты → AI Tools."; exit 1; fi; '
        'codex ${args.join(' ')} </dev/null';
  }

  static bool isUnsupportedFlagOutput(String text) {
    final lower = text.toLowerCase();
    return lower.contains('flag provided but not defined') ||
        lower.contains('invalid flag') ||
        lower.contains('bad flag') ||
        lower.contains('invalid argument') ||
        lower.contains('unknown option') ||
        lower.contains('unknown flag') ||
        lower.contains('unrecognized option') ||
        lower.contains('unexpected argument') ||
        lower.contains('usage of agy') ||
        lower.contains('usage: gemini') ||
        lower.contains('usage: codex') ||
        lower.contains('usage: opencode');
  }

  static bool isStaleSessionOutput(String text) {
    final lower = text.toLowerCase();
    return lower.contains('conversation not found') ||
        lower.contains('session not found') ||
        lower.contains('no such conversation') ||
        lower.contains('failed to resume') ||
        lower.contains('invalid conversation') ||
        lower.contains('unknown session');
  }
}

/// Parses newline-delimited JSON (`--output-format stream-json`) from `agy` and
/// `claude` into native Roxum timeline items, tool call cards, reasoning, and
/// token telemetry, while falling back cleanly to plain text for non-JSON lines.
class CliStreamParser {
  final AgentKind kind;
  final bool expectJson;
  CliStreamParser(this.kind, {this.expectJson = false});

  String? sessionId;
  String? resolvedModel;
  String? statusHint;
  bool sawJson = false;
  bool _finalized = false;
  bool resultIsError = false;
  String? resultText;
  String? resultErrorText;
  RoxumUsageStats usage = const RoxumUsageStats();

  final StringBuffer _reasoning = StringBuffer();
  final StringBuffer _streamedText = StringBuffer();
  final StringBuffer _plainFallback = StringBuffer();
  final List<RoxumToolCallRecord> _toolCalls = [];
  final List<RoxumTimelineItem> _timeline = [];
  final Map<String, int> _toolIndexById = {};
  int _seq = 0;

  String get reasoningText => _reasoning.toString().trim();
  List<RoxumToolCallRecord> get toolCalls => List.unmodifiable(_toolCalls);
  List<RoxumTimelineItem> get timeline => _buildSnapshotTimeline();

  String get displayText {
    if (sawJson) {
      final finalRes = (resultText ?? '').trim();
      if (finalRes.isNotEmpty) return finalRes;
      final streamed = _streamedText.toString().trim();
      if (streamed.isNotEmpty) return streamed;
      if (resultErrorText != null && resultErrorText!.trim().isNotEmpty) {
        return resultErrorText!.trim();
      }
      return '';
    }
    // Avoid flashing raw startup warnings or unhandled JSON lines in chat
    // while waiting for the first structured event.
    if (expectJson && !_finalized) return '';
    return _plainFallback.toString().trim();
  }

  String get rawPlainText => _plainFallback.toString();

  bool ingestLine(
    String rawLine, {
    bool isError = false,
    bool replace = false,
  }) {
    final line = CliAgentCommandBuilder.stripAnsi(rawLine).trim();
    if (line.isEmpty) return false;
    if (line.startsWith('ERROR: logging before google.Init:')) return false;

    if (line.startsWith('{') && line.endsWith('}')) {
      try {
        final decoded = jsonDecode(line);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          if (_handleJsonEvent(map)) {
            sawJson = true;
            return true;
          }
          // Ignore unrecognized JSON events rather than leaking raw JSON into chat.
          if (expectJson) {
            return false;
          }
        }
      } catch (_) {}
    }

    if (replace && _plainFallback.isNotEmpty) {
      final raw = _plainFallback.toString();
      final cut = raw.lastIndexOf('\n');
      _plainFallback
        ..clear()
        ..write(cut >= 0 ? raw.substring(0, cut + 1) : '');
    }
    _plainFallback.writeln(line);
    return true;
  }

  bool _handleJsonEvent(Map<String, dynamic> map) {
    if (kind == AgentKind.geminiCli) {
      final t = map['type']?.toString();
      if (t != null) return _handleGeminiEvent(t, map);
    }
    if (kind == AgentKind.opencode) {
      final t = map['type']?.toString();
      if (t != null) return _handleOpencodeEvent(t, map);
    }
    if (kind == AgentKind.codex) {
      final t = map['type']?.toString();
      if (t != null) return _handleCodexEvent(t, map);
    }
    if (kind == AgentKind.deepseekHarness) {
      final t = map['type']?.toString();
      if (t != null) return _handleDshEvent(t, map);
    }
    final agyEvent = map['event']?.toString();
    if (agyEvent != null) {
      return _handleAgyEvent(agyEvent, map);
    }
    final claudeType = map['type']?.toString();
    if (claudeType != null) {
      return _handleClaudeEvent(claudeType, map);
    }
    return false;
  }

  bool _handleGeminiEvent(String type, Map<String, dynamic> map) {
    switch (type) {
      case 'init':
        final sid = map['session_id']?.toString();
        if (sid != null && sid.isNotEmpty) sessionId = sid;
        final model = map['model']?.toString();
        if (model != null && model.isNotEmpty) resolvedModel = model;
        statusHint =
            'gemini${resolvedModel != null ? ' · $resolvedModel' : ''}…';
        return true;

      case 'message':
        final role = map['role']?.toString().toLowerCase() ?? '';
        if (role == 'user') return true;
        final content = map['content']?.toString() ?? '';
        if (content.isNotEmpty) {
          if (map['delta'] == true) {
            _streamedText.write(content);
          } else {
            if (_streamedText.isNotEmpty && !content.startsWith('\n')) {
              _streamedText.write('\n\n');
            }
            _streamedText.write(content);
          }
        }
        return true;

      case 'tool_use':
        final id = (map['tool_id'] ?? map['id'] ?? 'gemini_tool_${++_seq}')
            .toString();
        final name = (map['tool_name'] ?? map['name'] ?? 'tool').toString();
        final rawParams = map['parameters'] ?? map['args'] ?? map['input'];
        final args = rawParams is Map
            ? Map<String, dynamic>.from(rawParams)
            : <String, dynamic>{
                if (rawParams != null) 'input': rawParams.toString(),
              };
        _upsertToolCall(
          id: id,
          name: name,
          arguments: args,
          isRunning: true,
          success: true,
          output: '',
        );
        statusHint = 'gemini: $name…';
        return true;

      case 'tool_result':
        final id = (map['tool_id'] ?? map['id'] ?? '').toString();
        final st = (map['status'] ?? '').toString().toLowerCase();
        final ok =
            st.isEmpty || st == 'success' || st == 'ok' || st == 'completed';
        final out =
            map['output']?.toString() ?? map['result']?.toString() ?? '';
        if (id.isNotEmpty && _toolIndexById.containsKey(id)) {
          final idx = _toolIndexById[id]!;
          _toolCalls[idx] = _toolCalls[idx].copyWith(
            isRunning: false,
            success: ok,
            output: out,
          );
        }
        return true;

      case 'error':
        resultIsError = true;
        final err = _extractString(map, const ['message', 'error', 'detail']);
        if (err != null && err.isNotEmpty) resultErrorText = err;
        _finishAllRunningTools(false);
        return true;

      case 'result':
        final st = (map['status'] ?? '').toString().toLowerCase();
        resultIsError =
            st.isNotEmpty && st != 'success' && st != 'ok' && st != 'completed';
        final rawStats = map['stats'];
        if (rawStats is Map) {
          final s = Map<String, dynamic>.from(rawStats);
          final pTok = (s['input_tokens'] as num?)?.toInt() ?? 0;
          final cTok = (s['output_tokens'] as num?)?.toInt() ?? 0;
          final cost = (s['total_cost_usd'] as num?)?.toDouble() ?? 0.0;
          if (pTok > 0 || cTok > 0 || cost > 0) {
            usage = RoxumUsageStats(
              promptTokens: pTok,
              completionTokens: cTok,
              totalTokens: pTok + cTok,
              lastContextTokens: pTok + cTok,
              costUsd: cost,
            );
          }
        }
        final resp = _extractString(map, const ['response', 'result', 'text']);
        if (resp != null && resp.isNotEmpty) resultText = resp;
        _finishAllRunningTools(!resultIsError);
        return true;

      default:
        return false;
    }
  }

  bool _handleOpencodeEvent(String type, Map<String, dynamic> map) {
    final sid = map['sessionID']?.toString() ?? map['session_id']?.toString();
    if (sid != null && sid.isNotEmpty) sessionId = sid;
    final part = map['part'] is Map
        ? Map<String, dynamic>.from(map['part'] as Map)
        : const <String, dynamic>{};

    switch (type) {
      case 'step_start':
        statusHint = 'opencode…';
        return true;

      case 'text':
        final t = part['text']?.toString() ?? map['text']?.toString() ?? '';
        if (t.isNotEmpty) {
          if (_streamedText.isNotEmpty && !t.startsWith('\n')) {
            _streamedText.write('\n\n');
          }
          _streamedText.write(t);
        }
        return true;

      case 'reasoning':
        final r = part['text']?.toString() ?? map['text']?.toString() ?? '';
        if (r.isNotEmpty) {
          if (_reasoning.isNotEmpty) _reasoning.write('\n');
          _reasoning.write(r);
          statusHint = 'opencode думает…';
        }
        return true;

      case 'tool_use':
        final stateMap = part['state'] is Map
            ? Map<String, dynamic>.from(part['state'] as Map)
            : const <String, dynamic>{};
        final id = (part['callID'] ?? part['id'] ?? 'opencode_tool_${++_seq}')
            .toString();
        final name = (part['tool'] ?? part['name'] ?? 'tool').toString();
        final rawInput = stateMap['input'] ?? part['input'];
        final args = rawInput is Map
            ? Map<String, dynamic>.from(rawInput)
            : <String, dynamic>{
                if (rawInput != null) 'input': rawInput.toString(),
              };
        final st = (stateMap['status'] ?? '').toString().toLowerCase();
        final done =
            st == 'completed' || st == 'error' || st == 'failed' || st.isEmpty;
        final ok = st != 'error' && st != 'failed';
        final out =
            stateMap['output']?.toString() ??
            stateMap['error']?.toString() ??
            '';
        _upsertToolCall(
          id: id,
          name: name,
          arguments: args,
          isRunning: !done,
          success: ok,
          output: out,
        );
        statusHint = done ? 'opencode…' : 'opencode: $name…';
        return true;

      case 'step_finish':
        final rawTok = part['tokens'];
        if (rawTok is Map) {
          final t = Map<String, dynamic>.from(rawTok);
          final pTok = (t['input'] as num?)?.toInt() ?? 0;
          final cTok = (t['output'] as num?)?.toInt() ?? 0;
          final rTok = (t['reasoning'] as num?)?.toInt() ?? 0;
          final tot = (t['total'] as num?)?.toInt() ?? (pTok + cTok);
          final cache = t['cache'] is Map
              ? Map<String, dynamic>.from(t['cache'] as Map)
              : const <String, dynamic>{};
          final cacheRead = (cache['read'] as num?)?.toInt() ?? 0;
          final cost = (part['cost'] as num?)?.toDouble() ?? 0.0;
          if (tot > 0 || pTok > 0 || cTok > 0) {
            usage = RoxumUsageStats(
              promptTokens: pTok,
              completionTokens: cTok,
              totalTokens: tot,
              reasoningTokens: rTok,
              cachedTokens: cacheRead,
              lastContextTokens: pTok + cTok,
              costUsd: cost,
            );
          }
        }
        return true;

      case 'error':
        resultIsError = true;
        final err =
            _extractString(map, const ['error', 'message']) ??
            _extractString(part, const ['error', 'message', 'text']);
        if (err != null && err.isNotEmpty) resultErrorText = err;
        _finishAllRunningTools(false);
        return true;

      default:
        return false;
    }
  }

  bool _handleCodexEvent(String type, Map<String, dynamic> map) {
    switch (type) {
      case 'thread.started':
        final tid = map['thread_id']?.toString();
        if (tid != null && tid.isNotEmpty) sessionId = tid;
        statusHint = 'codex…';
        return true;

      case 'turn.started':
        statusHint = 'codex работает…';
        return true;

      case 'item.started':
      case 'item.updated':
      case 'item.completed':
        final item = map['item'] is Map
            ? Map<String, dynamic>.from(map['item'] as Map)
            : const <String, dynamic>{};
        final itemType = (item['type'] ?? '').toString().toLowerCase();
        final id = (item['id'] ?? 'codex_item_${++_seq}').toString();
        final done = type == 'item.completed';

        if (itemType == 'agent_message') {
          if (done) {
            final t = item['text']?.toString() ?? '';
            if (t.isNotEmpty) {
              if (_streamedText.isNotEmpty && !t.startsWith('\n')) {
                _streamedText.write('\n\n');
              }
              _streamedText.write(t);
            }
          }
          return true;
        }
        if (itemType == 'reasoning') {
          if (done) {
            final r = item['text']?.toString() ?? '';
            if (r.isNotEmpty) {
              if (_reasoning.isNotEmpty) _reasoning.write('\n');
              _reasoning.write(r);
              statusHint = 'codex думает…';
            }
          }
          return true;
        }
        if (itemType == 'command_execution') {
          final cmd = item['command']?.toString() ?? '';
          final exitCode = (item['exit_code'] as num?)?.toInt();
          final out = item['aggregated_output']?.toString() ?? '';
          _upsertToolCall(
            id: id,
            name: 'shell',
            arguments: {'command': cmd},
            isRunning: !done,
            success: !done || exitCode == null || exitCode == 0,
            output: out,
          );
          statusHint = done ? 'codex…' : 'codex: shell…';
          return true;
        }
        if (itemType == 'file_change') {
          final changes = item['changes'];
          _upsertToolCall(
            id: id,
            name: 'file_change',
            arguments: changes is List ? {'changes': changes} : const {},
            isRunning: !done,
            success:
                (item['status']?.toString().toLowerCase() ?? 'completed') !=
                'failed',
            output: changes?.toString() ?? '',
          );
          return true;
        }
        return true;

      case 'turn.completed':
        final rawUsage = map['usage'];
        if (rawUsage is Map) {
          final u = Map<String, dynamic>.from(rawUsage);
          final pTok = (u['input_tokens'] as num?)?.toInt() ?? 0;
          final cTok = (u['output_tokens'] as num?)?.toInt() ?? 0;
          final cacheTok = (u['cached_input_tokens'] as num?)?.toInt() ?? 0;
          if (pTok > 0 || cTok > 0) {
            usage = RoxumUsageStats(
              promptTokens: pTok,
              completionTokens: cTok,
              totalTokens: pTok + cTok,
              cachedTokens: cacheTok,
              lastContextTokens: pTok + cTok,
            );
          }
        }
        _finishAllRunningTools(true);
        return true;

      case 'turn.failed':
      case 'error':
        resultIsError = true;
        final errRaw = map['error'];
        final err = errRaw is Map
            ? _extractString(Map<String, dynamic>.from(errRaw), const [
                'message',
                'error',
              ])
            : _extractString(map, const ['message', 'error']);
        if (err != null && err.isNotEmpty) resultErrorText = err;
        _finishAllRunningTools(false);
        return true;

      default:
        return false;
    }
  }

  bool _handleDshEvent(String type, Map<String, dynamic> map) {
    switch (type) {
      case 'session':
        final sid =
            map['sessionId']?.toString() ??
            map['session_id']?.toString() ??
            map['id']?.toString();
        if (sid != null && sid.isNotEmpty) sessionId = sid;
        statusHint = 'dsh…';
        return true;

      case 'status':
        final s = _extractString(map, const [
          'phase',
          'status',
          'message',
          'text',
        ]);
        if (s != null && s.isNotEmpty) statusHint = 'dsh: $s';
        final reason = map['reason'];
        if (reason is Map) {
          final rMap = Map<String, dynamic>.from(reason);
          if (rMap['kind']?.toString().toLowerCase() == 'error') {
            resultIsError = true;
            final err = _extractString(rMap, const [
              'error',
              'message',
              'detail',
            ]);
            if (err != null && err.isNotEmpty) resultErrorText = err;
          }
        }
        return true;

      case 'thinking':
        final r = _extractString(map, const [
          'delta',
          'text',
          'content',
          'thinking',
        ]);
        if (r != null && r.isNotEmpty) {
          _reasoning.write(r);
          statusHint = 'dsh думает…';
        }
        return true;

      case 'text':
        final t = _extractString(map, const ['delta', 'text', 'content']);
        if (t != null && t.isNotEmpty) _streamedText.write(t);
        return true;

      case 'tool_call':
        final id = (map['id'] ?? map['call_id'] ?? 'dsh_tool_${++_seq}')
            .toString();
        final name = (map['name'] ?? map['tool'] ?? 'tool').toString();
        final rawArgs = map['arguments'] ?? map['args'] ?? map['input'];
        final args = rawArgs is Map
            ? Map<String, dynamic>.from(rawArgs)
            : <String, dynamic>{
                if (rawArgs != null) 'input': rawArgs.toString(),
              };
        _upsertToolCall(
          id: id,
          name: name,
          arguments: args,
          isRunning: true,
          success: true,
          output: '',
        );
        statusHint = 'dsh: $name…';
        return true;

      case 'tool_result':
        final id = (map['id'] ?? map['call_id'] ?? '').toString();
        final ok = map['is_error'] != true && map['error'] == null;
        final out =
            map['output']?.toString() ?? map['result']?.toString() ?? '';
        if (id.isNotEmpty && _toolIndexById.containsKey(id)) {
          final idx = _toolIndexById[id]!;
          _toolCalls[idx] = _toolCalls[idx].copyWith(
            isRunning: false,
            success: ok,
            output: out,
          );
        }
        return true;

      case 'final':
        final sid =
            map['sessionId']?.toString() ?? map['session_id']?.toString();
        if (sid != null && sid.isNotEmpty) sessionId = sid;
        final resp = _extractString(map, const [
          'text',
          'response',
          'result',
          'output',
        ]);
        if (resp != null && resp.isNotEmpty) resultText = resp;
        final reason = map['reason'];
        final reasonErr =
            reason is Map &&
            reason['kind']?.toString().toLowerCase() == 'error';
        if (map['ok'] == false || map['error'] != null || reasonErr) {
          resultIsError = true;
          final err =
              (reason is Map
                  ? _extractString(Map<String, dynamic>.from(reason), const [
                      'error',
                      'message',
                      'detail',
                    ])
                  : null) ??
              _extractString(map, const ['error', 'message', 'detail']);
          if (err != null && err.isNotEmpty) resultErrorText = err;
        }
        _finishAllRunningTools(!resultIsError);
        return true;

      case 'error':
        resultIsError = true;
        final err = _extractString(map, const ['error', 'message', 'detail']);
        if (err != null && err.isNotEmpty) resultErrorText = err;
        _finishAllRunningTools(false);
        return true;

      default:
        return false;
    }
  }

  bool _handleAgyEvent(String event, Map<String, dynamic> map) {
    switch (event) {
      case 'init':
        final initMap = map['init'] is Map
            ? Map<String, dynamic>.from(map['init'] as Map)
            : map;
        final sid =
            map['conversation_id']?.toString() ??
            map['session_id']?.toString() ??
            initMap['conversation_id']?.toString() ??
            initMap['session_id']?.toString();
        if (sid != null && sid.isNotEmpty) sessionId = sid;
        final model = initMap['model']?.toString() ?? map['model']?.toString();
        if (model != null && model.isNotEmpty) resolvedModel = model;
        statusHint = 'agy${resolvedModel != null ? ' · $resolvedModel' : ''}…';
        return true;

      case 'step_update':
        // agy 1.6.4 nests fields under `map['step_update']` (legacy builds were flat).
        final payload = map['step_update'] is Map
            ? Map<String, dynamic>.from(map['step_update'] as Map)
            : map;
        final sid =
            payload['conversation_id']?.toString() ??
            payload['session_id']?.toString() ??
            map['conversation_id']?.toString() ??
            map['session_id']?.toString();
        if (sid != null && sid.isNotEmpty) sessionId = sid;

        final stepType =
            (payload['step_type'] ??
                    payload['kind'] ??
                    map['step_type'] ??
                    map['kind'] ??
                    '')
                .toString()
                .toLowerCase();
        final status =
            (payload['state'] ??
                    payload['status'] ??
                    map['state'] ??
                    map['status'] ??
                    '')
                .toString()
                .toLowerCase();
        final details = payload['details'] is Map
            ? Map<String, dynamic>.from(payload['details'] as Map)
            : (map['details'] is Map
                  ? Map<String, dynamic>.from(map['details'] as Map)
                  : payload);

        final rawStepUsage = payload['usage'] ?? map['usage'];
        if (rawStepUsage is Map) {
          _applyAgyUsage(Map<String, dynamic>.from(rawStepUsage));
        }

        if (stepType == 'user_input') {
          return true;
        }

        if (stepType.contains('reason') || stepType.contains('think')) {
          final chunk =
              _extractString(payload, const [
                'text_delta',
                'thinking_delta',
                'delta',
                'text',
                'content',
                'thinking',
              ]) ??
              _extractString(details, const [
                'text_delta',
                'thinking_delta',
                'text',
                'delta',
                'content',
                'thinking',
              ]) ??
              _extractString(map, const [
                'text_delta',
                'text',
                'delta',
                'thinking',
              ]);
          if (chunk != null && chunk.isNotEmpty) {
            if (_reasoning.isNotEmpty && !chunk.startsWith('\n')) {
              _reasoning.write('\n');
            }
            _reasoning.write(chunk);
            statusHint = 'agy думает…';
          }
          return true;
        }

        if (stepType.contains('tool') ||
            details['tool_name'] != null ||
            details['tool'] != null) {
          final callId =
              (details['call_id'] ??
                      details['id'] ??
                      payload['step_index'] ??
                      payload['id'] ??
                      map['id'] ??
                      map['step_id'] ??
                      'agy_tool_${++_seq}')
                  .toString();
          final toolName =
              (details['tool'] ??
                      details['tool_name'] ??
                      details['name'] ??
                      payload['tool'] ??
                      map['tool'] ??
                      'tool')
                  .toString();
          final rawArgs =
              details['arguments'] ?? details['args'] ?? details['input'];
          final args = rawArgs is Map
              ? Map<String, dynamic>.from(rawArgs)
              : <String, dynamic>{
                  if (rawArgs != null) 'input': rawArgs.toString(),
                };
          final done =
              status == 'completed' ||
              status == 'done' ||
              status == 'success' ||
              status == 'failed' ||
              status == 'error' ||
              status == 'denied';
          final ok =
              status != 'failed' && status != 'error' && status != 'denied';
          final out =
              _extractString(details, const [
                'output',
                'result',
                'error',
                'message',
              ]) ??
              _extractString(payload, const [
                'output',
                'result',
                'error',
                'message',
              ]) ??
              _extractString(map, const ['output', 'result', 'error']);
          _upsertToolCall(
            id: callId,
            name: toolName,
            arguments: args,
            isRunning: !done,
            success: ok,
            output: out ?? '',
          );
          statusHint = done ? 'agy…' : 'agy: $toolName…';
          return true;
        }

        if (stepType.contains('text') ||
            stepType.contains('message') ||
            stepType.contains('response') ||
            stepType.contains('assistant') ||
            payload['text_delta'] is String) {
          final chunk =
              _extractString(payload, const [
                'text_delta',
                'delta',
                'text',
                'content',
                'response',
              ]) ??
              _extractString(details, const [
                'text_delta',
                'delta',
                'text',
                'content',
                'response',
              ]) ??
              _extractString(map, const [
                'text_delta',
                'delta',
                'text',
                'content',
                'response',
              ]);
          if (chunk != null && chunk.isNotEmpty) {
            _streamedText.write(chunk);
          }
          return true;
        }

        return true;

      case 'result':
        // agy 1.6.4 nests fields under `map['result']` (legacy builds were flat).
        final resMap = map['result'] is Map
            ? Map<String, dynamic>.from(map['result'] as Map)
            : map;
        final cid =
            resMap['conversation_id']?.toString() ??
            resMap['session_id']?.toString() ??
            map['conversation_id']?.toString() ??
            map['session_id']?.toString();
        if (cid != null && cid.isNotEmpty) sessionId = cid;
        final status = (resMap['status'] ?? map['status'] ?? '')
            .toString()
            .toUpperCase();
        resultIsError =
            status.isNotEmpty &&
            status != 'SUCCESS' &&
            status != 'OK' &&
            status != 'COMPLETED';
        final resp =
            _extractString(resMap, const [
              'response',
              'text',
              'output',
              'message',
            ]) ??
            _extractString(map, const ['response', 'text', 'output']);
        if (resp != null && resp.isNotEmpty) {
          resultText = resp;
        }
        final errRaw = resMap['error'] ?? map['error'];
        if (errRaw is Map) {
          final errMsg = _extractString(
            Map<String, dynamic>.from(errRaw),
            const ['message', 'error', 'detail'],
          );
          if (errMsg != null && errMsg.isNotEmpty) resultErrorText = errMsg;
        } else if (errRaw != null && errRaw.toString().trim().isNotEmpty) {
          resultErrorText = errRaw.toString();
        }
        final rawUsage = resMap['usage'] ?? map['usage'];
        if (rawUsage is Map) {
          _applyAgyUsage(Map<String, dynamic>.from(rawUsage));
        }
        _finishAllRunningTools(!resultIsError);
        return true;

      case 'error':
        resultIsError = true;
        final errRaw = map['error'];
        if (errRaw is Map) {
          final errMsg = _extractString(
            Map<String, dynamic>.from(errRaw),
            const ['message', 'error', 'detail'],
          );
          if (errMsg != null && errMsg.isNotEmpty) resultErrorText = errMsg;
        } else {
          final err = _extractString(map, const ['error', 'message', 'detail']);
          if (err != null && err.isNotEmpty) resultErrorText = err;
        }
        _finishAllRunningTools(false);
        return true;

      default:
        return false;
    }
  }

  void _applyAgyUsage(Map<String, dynamic> u) {
    final pTok = (u['input_tokens'] as num?)?.toInt() ?? 0;
    final cTok = (u['output_tokens'] as num?)?.toInt() ?? 0;
    final rTok = (u['thinking_tokens'] as num?)?.toInt() ?? 0;
    final cacheTok = (u['cache_read_tokens'] as num?)?.toInt() ?? 0;
    final tot = (u['total_tokens'] as num?)?.toInt() ?? (pTok + cTok);
    if (tot <= 0 && pTok <= 0 && cTok <= 0) return;
    usage = RoxumUsageStats(
      promptTokens: pTok,
      completionTokens: cTok,
      totalTokens: tot,
      reasoningTokens: rTok,
      cachedTokens: cacheTok,
      lastContextTokens: pTok + cTok,
    );
  }

  bool _handleClaudeEvent(String type, Map<String, dynamic> map) {
    switch (type) {
      case 'error':
        resultIsError = true;
        final err = _extractString(map, const ['error', 'message', 'detail']);
        if (err != null && err.isNotEmpty) {
          resultErrorText = err;
        }
        _finishAllRunningTools(false);
        return true;
      case 'system':
        final sid = map['session_id']?.toString();
        if (sid != null && sid.isNotEmpty) sessionId = sid;
        final model = map['model']?.toString();
        if (model != null && model.isNotEmpty) resolvedModel = model;
        statusHint =
            'Claude${resolvedModel != null ? ' · $resolvedModel' : ''}…';
        return true;

      case 'assistant':
        final sid = map['session_id']?.toString();
        if (sid != null && sid.isNotEmpty) sessionId = sid;
        final msg = map['message'];
        if (msg is Map) {
          final content = msg['content'];
          if (content is List) {
            for (final block in content) {
              if (block is! Map) continue;
              final b = Map<String, dynamic>.from(block);
              final bType = b['type']?.toString() ?? '';
              if (bType == 'thinking') {
                final t = b['thinking']?.toString() ?? '';
                if (t.isNotEmpty) {
                  if (_reasoning.isNotEmpty) _reasoning.write('\n\n');
                  _reasoning.write(t);
                  statusHint = 'Claude думает…';
                }
              } else if (bType == 'text') {
                final t = b['text']?.toString() ?? '';
                if (t.isNotEmpty) {
                  if (_streamedText.isNotEmpty) _streamedText.write('\n\n');
                  _streamedText.write(t);
                }
              } else if (bType == 'tool_use') {
                final id = (b['id'] ?? 'claude_tool_${++_seq}').toString();
                final name = (b['name'] ?? 'tool').toString();
                final input = b['input'] is Map
                    ? Map<String, dynamic>.from(b['input'] as Map)
                    : const <String, dynamic>{};
                _upsertToolCall(
                  id: id,
                  name: name,
                  arguments: input,
                  isRunning: true,
                  success: true,
                  output: '',
                );
                statusHint = 'Claude: $name…';
              }
            }
          }
        }
        return true;

      case 'user':
        final msg = map['message'];
        if (msg is Map) {
          final content = msg['content'];
          if (content is List) {
            for (final block in content) {
              if (block is! Map) continue;
              final b = Map<String, dynamic>.from(block);
              if (b['type']?.toString() != 'tool_result') continue;
              final id = b['tool_use_id']?.toString() ?? '';
              final isErr = b['is_error'] == true;
              final rawContent = b['content'];
              String out = '';
              if (rawContent is String) {
                out = rawContent;
              } else if (rawContent is List) {
                out = rawContent
                    .map(
                      (e) =>
                          e is Map ? (e['text'] ?? e.toString()) : e.toString(),
                    )
                    .join('\n');
              } else if (rawContent != null) {
                out = rawContent.toString();
              }
              if (id.isNotEmpty && _toolIndexById.containsKey(id)) {
                final idx = _toolIndexById[id]!;
                _toolCalls[idx] = _toolCalls[idx].copyWith(
                  isRunning: false,
                  success: !isErr,
                  output: out,
                );
              }
            }
          }
        }
        return true;

      case 'result':
        final sid = map['session_id']?.toString();
        if (sid != null && sid.isNotEmpty) sessionId = sid;
        resultIsError = map['is_error'] == true;
        final res = map['result']?.toString();
        if (res != null && res.isNotEmpty) {
          resultText = res;
          if (resultIsError) resultErrorText = res;
        }
        final rawUsage = map['usage'];
        if (rawUsage is Map) {
          final u = Map<String, dynamic>.from(rawUsage);
          final pTok = (u['input_tokens'] as num?)?.toInt() ?? 0;
          final cTok = (u['output_tokens'] as num?)?.toInt() ?? 0;
          final cacheTok = (u['cache_read_input_tokens'] as num?)?.toInt() ?? 0;
          final cost = (map['total_cost_usd'] as num?)?.toDouble() ?? 0.0;
          usage = RoxumUsageStats(
            promptTokens: pTok,
            completionTokens: cTok,
            totalTokens: pTok + cTok,
            cachedTokens: cacheTok,
            lastContextTokens: pTok + cTok,
            costUsd: cost,
          );
        }
        _finishAllRunningTools(!resultIsError);
        return true;

      default:
        return false;
    }
  }

  void _upsertToolCall({
    required String id,
    required String name,
    required Map<String, dynamic> arguments,
    required bool isRunning,
    required bool success,
    required String output,
  }) {
    final existingIdx = _toolIndexById[id];
    if (existingIdx != null) {
      final prev = _toolCalls[existingIdx];
      _toolCalls[existingIdx] = prev.copyWith(
        isRunning: isRunning,
        success: success,
        output: output.isNotEmpty ? output : prev.output,
      );
      return;
    }
    _toolIndexById[id] = _toolCalls.length;
    _toolCalls.add(
      RoxumToolCallRecord(
        id: id,
        name: name,
        arguments: arguments,
        isRunning: isRunning,
        success: success,
        output: output,
      ),
    );
  }

  void _finishAllRunningTools(bool success) {
    for (var i = 0; i < _toolCalls.length; i++) {
      if (_toolCalls[i].isRunning) {
        _toolCalls[i] = _toolCalls[i].copyWith(
          isRunning: false,
          success: success,
        );
      }
    }
  }

  void finalize(bool exitOk) {
    _finalized = true;
    _finishAllRunningTools(exitOk && !resultIsError);
  }

  List<RoxumTimelineItem> _buildSnapshotTimeline() {
    _timeline.clear();
    final reason = _reasoning.toString().trim();
    if (reason.isNotEmpty) {
      _timeline.add(
        RoxumTimelineItem(
          id: 'cli_reasoning',
          kind: RoxumTimelineKind.reasoning,
          text: reason,
        ),
      );
    }
    for (final tc in _toolCalls) {
      _timeline.add(
        RoxumTimelineItem(
          id: 'cli_tool_${tc.id}',
          kind: RoxumTimelineKind.toolCall,
          toolCall: tc,
        ),
      );
    }
    final answer = displayText;
    if (answer.isNotEmpty) {
      _timeline.add(
        RoxumTimelineItem(
          id: 'cli_text',
          kind: RoxumTimelineKind.text,
          text: answer,
        ),
      );
    }
    return List.of(_timeline);
  }

  static String? _extractString(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      final v = map[k];
      if (v is String && v.trim().isNotEmpty) return v;
      if (v is Map) {
        final nested = Map<String, dynamic>.from(v);
        final msg = _extractString(nested, const [
          'message',
          'error',
          'detail',
          'text',
          'data',
        ]);
        if (msg != null && msg.trim().isNotEmpty) {
          final name = nested['name']?.toString().trim();
          final code = nested['code']?.toString().trim();
          if (k == 'error' &&
              name != null &&
              name.isNotEmpty &&
              !msg.contains(name)) {
            return '$name: $msg';
          }
          if (k == 'error' &&
              code != null &&
              code.isNotEmpty &&
              !msg.contains(code)) {
            return '$code: $msg';
          }
          return msg;
        }
      }
    }
    return null;
  }
}

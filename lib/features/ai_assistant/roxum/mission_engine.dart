import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quantum_agent/quantum_agent.dart' as qa;

/// Single step in a persistent multi-role mission (inspired by Omega).
class MissionStep {
  final String id;
  final String title;
  final String role; // 'planner' | 'coder' | 'reviewer'
  final String status; // 'pending' | 'running' | 'done' | 'failed'
  final String summary;
  final String worktreeBranch;

  const MissionStep({
    required this.id,
    required this.title,
    this.role = 'coder',
    this.status = 'pending',
    this.summary = '',
    this.worktreeBranch = '',
  });

  MissionStep copyWith({
    String? title,
    String? role,
    String? status,
    String? summary,
    String? worktreeBranch,
  }) => MissionStep(
    id: id,
    title: title ?? this.title,
    role: role ?? this.role,
    status: status ?? this.status,
    summary: summary ?? this.summary,
    worktreeBranch: worktreeBranch ?? this.worktreeBranch,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'role': role,
    'status': status,
    'summary': summary,
    'worktreeBranch': worktreeBranch,
  };

  factory MissionStep.fromJson(Map<String, dynamic> j) => MissionStep(
    id: j['id']?.toString() ?? '',
    title: j['title']?.toString() ?? '',
    role: j['role']?.toString() ?? 'coder',
    status: j['status']?.toString() ?? 'pending',
    summary: j['summary']?.toString() ?? '',
    worktreeBranch: j['worktreeBranch']?.toString() ?? '',
  );
}

/// Persistent mission state surviving app restarts and crashes.
///
/// Tracks steps executed and token usage purely as telemetry — no hard budget
/// cap ever blocks autonomous execution.
class MissionState {
  final String id;
  final String goal;
  final String status; // 'active' | 'paused' | 'completed' | 'failed'
  final DateTime updatedAt;
  final List<MissionStep> steps;
  final List<String> sharedBoard;
  final int totalStepsExecuted;
  final int totalTokensUsed;
  final String retrospective;

  const MissionState({
    required this.id,
    required this.goal,
    required this.status,
    required this.updatedAt,
    required this.steps,
    this.sharedBoard = const [],
    this.totalStepsExecuted = 0,
    this.totalTokensUsed = 0,
    this.retrospective = '',
  });

  MissionState copyWith({
    String? goal,
    String? status,
    DateTime? updatedAt,
    List<MissionStep>? steps,
    List<String>? sharedBoard,
    int? totalStepsExecuted,
    int? totalTokensUsed,
    String? retrospective,
  }) => MissionState(
    id: id,
    goal: goal ?? this.goal,
    status: status ?? this.status,
    updatedAt: updatedAt ?? this.updatedAt,
    steps: steps ?? this.steps,
    sharedBoard: sharedBoard ?? this.sharedBoard,
    totalStepsExecuted: totalStepsExecuted ?? this.totalStepsExecuted,
    totalTokensUsed: totalTokensUsed ?? this.totalTokensUsed,
    retrospective: retrospective ?? this.retrospective,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'goal': goal,
    'status': status,
    'updatedAt': updatedAt.toIso8601String(),
    'steps': [for (final s in steps) s.toJson()],
    'sharedBoard': sharedBoard,
    'totalStepsExecuted': totalStepsExecuted,
    'totalTokensUsed': totalTokensUsed,
    'retrospective': retrospective,
  };

  factory MissionState.fromJson(Map<String, dynamic> j) => MissionState(
    id: j['id']?.toString() ?? '',
    goal: j['goal']?.toString() ?? '',
    status: j['status']?.toString() ?? 'active',
    updatedAt: DateTime.tryParse(j['updatedAt']?.toString() ?? '') ??
        DateTime.now(),
    steps: (j['steps'] as List?)
            ?.whereType<Map>()
            .map((e) => MissionStep.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        const [],
    sharedBoard: (j['sharedBoard'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        const [],
    totalStepsExecuted: (j['totalStepsExecuted'] as num?)?.toInt() ?? 0,
    totalTokensUsed: (j['totalTokensUsed'] as num?)?.toInt() ?? 0,
    retrospective: j['retrospective']?.toString() ?? '',
  );

  String formatMarkdown() {
    final buf = StringBuffer();
    final done = steps.where((s) => s.status == 'done').length;
    buf.writeln('**Миссия `$id`** — `$status` ($done/${steps.length} шагов)');
    buf.writeln('Цель: $goal');
    buf.writeln('Статистика: $totalStepsExecuted выполнений · $totalTokensUsed ток.');
    if (steps.isNotEmpty) {
      buf.writeln('\n**Шаги (Planner → Coder → Reviewer):**');
      for (final s in steps) {
        final icon = switch (s.status) {
          'done' => '✅',
          'running' => '🔄',
          'failed' => '❌',
          _ => '⏳',
        };
        final extra = [
          if (s.worktreeBranch.isNotEmpty) 'branch: `${s.worktreeBranch}`',
          if (s.summary.isNotEmpty) s.summary,
        ].join(' · ');
        buf.writeln(
          '- $icon `[${s.id}]` **(${s.role})** ${s.title}${extra.isEmpty ? '' : ' — $extra'}',
        );
      }
    }
    if (sharedBoard.isNotEmpty) {
      buf.writeln('\n**Общая доска (Shared Board):**');
      for (final note in sharedBoard.take(15)) {
        buf.writeln('- $note');
      }
    }
    if (retrospective.isNotEmpty) {
      buf.writeln('\n**Ретроспектива:** $retrospective');
    }
    return buf.toString().trimRight();
  }
}

/// Disk-backed mission checkpoint store (`.quantum_ide/mission_state.json`).
class MissionStore {
  MissionStore._();
  static final MissionStore instance = MissionStore._();

  File _fileFor(String workspace) =>
      File(p.join(workspace, '.quantum_ide', 'mission_state.json'));

  Future<MissionState?> loadActive(String workspace) async {
    if (workspace.trim().isEmpty) return null;
    final file = _fileFor(workspace);
    if (!file.existsSync()) return null;
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is Map) {
        return MissionState.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return null;
  }

  Future<void> save(String workspace, MissionState state) async {
    if (workspace.trim().isEmpty) return;
    final file = _fileFor(workspace);
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(const JsonEncoder.withIndent('  ').convert(state.toJson()));
    await tmp.rename(file.path);
  }

  Future<void> clear(String workspace) async {
    final file = _fileFor(workspace);
    if (file.existsSync()) {
      await file.delete();
    }
  }

  Future<void> recordUsage(String workspace, int addedTokens) async {
    final cur = await loadActive(workspace);
    if (cur == null || cur.status != 'active') return;
    await save(
      workspace,
      cur.copyWith(
        updatedAt: DateTime.now(),
        totalTokensUsed: cur.totalTokensUsed + addedTokens,
        totalStepsExecuted: cur.totalStepsExecuted + 1,
      ),
    );
  }

  Future<String> buildResumeContextBlock(String workspace) async {
    final m = await loadActive(workspace);
    if (m == null || (m.status != 'active' && m.status != 'paused')) return '';
    return '[ACTIVE MISSION CHECKPOINT — resume cleanly from the next pending step]:\n${m.formatMarkdown()}';
  }
}

/// Built-in Omega-style mission & team coordination tool for Roxum.
class MissionControlTool extends qa.Tool {
  const MissionControlTool({required this.workspaceHostPath});

  final String workspaceHostPath;

  @override
  qa.ToolSpec get spec => const qa.ToolSpec(
    name: 'missionControl',
    description:
        'Creates and checkpoints long-running autonomous missions with team '
        'roles (planner, coder, reviewer) and a shared facts board in '
        '`.quantum_ide/mission_state.json` so work survives restarts/crashes. '
        'No hard token/step cap is enforced.',
    parameters: {
      'type': 'object',
      'properties': {
        'action': {
          'type': 'string',
          'enum': ['create', 'status', 'updateStep', 'addNote', 'complete', 'pause', 'clear'],
        },
        'goal': {'type': 'string', 'description': 'Mission objective (for create).'},
        'steps': {
          'type': 'array',
          'items': {
            'type': 'object',
            'properties': {
              'id': {'type': 'string'},
              'title': {'type': 'string'},
              'role': {'type': 'string'},
            },
          },
          'description': 'Ordered mission steps with roles (planner/coder/reviewer).',
        },
        'stepId': {'type': 'string'},
        'stepStatus': {'type': 'string', 'description': 'pending | running | done | failed'},
        'summary': {'type': 'string'},
        'worktreeBranch': {'type': 'string'},
        'note': {'type': 'string', 'description': 'Shared board fact/decision for all roles.'},
        'retrospective': {'type': 'string', 'description': 'Short post-mission lesson (for complete).'},
      },
      'required': ['action'],
    },
  );

  @override
  qa.ToolRisk get risk => qa.ToolRisk.write;

  @override
  bool get supportsParallelExecution => false;

  @override
  bool isExploratory(Map<String, Object?> args) =>
      args['action']?.toString() == 'status';

  @override
  Duration get timeout => const Duration(seconds: 20);

  @override
  Future<qa.ToolOutcome> run(
    Map<String, Object?> args,
    qa.ToolContext ctx,
  ) async {
    if (workspaceHostPath.trim().isEmpty) {
      return const qa.ToolOutcome.error('No active workspace open.');
    }
    final action = args['action']?.toString() ?? 'status';
    try {
      switch (action) {
        case 'create':
          final goal = args['goal']?.toString().trim() ?? '';
          if (goal.isEmpty) {
            return const qa.ToolOutcome.error('Missing "goal" for create.');
          }
          final rawSteps = (args['steps'] as List?) ?? const [];
          final steps = <MissionStep>[];
          for (var i = 0; i < rawSteps.length; i++) {
            final item = rawSteps[i];
            if (item is Map) {
              steps.add(
                MissionStep(
                  id: item['id']?.toString() ?? 's${i + 1}',
                  title: item['title']?.toString() ?? 'Step ${i + 1}',
                  role: item['role']?.toString() ?? 'coder',
                ),
              );
            }
          }
          final state = MissionState(
            id: 'mission_${DateTime.now().millisecondsSinceEpoch % 100000}',
            goal: goal,
            status: 'active',
            updatedAt: DateTime.now(),
            steps: steps,
          );
          await MissionStore.instance.save(workspaceHostPath, state);
          return qa.ToolOutcome.ok(state.formatMarkdown());

        case 'status':
          final cur = await MissionStore.instance.loadActive(workspaceHostPath);
          return qa.ToolOutcome.ok(
            cur == null ? 'No active mission.' : cur.formatMarkdown(),
          );

        case 'updateStep':
          final cur = await MissionStore.instance.loadActive(workspaceHostPath);
          if (cur == null) {
            return const qa.ToolOutcome.error('No active mission to update.');
          }
          final stepId = args['stepId']?.toString() ?? '';
          final nextSteps = [
            for (final s in cur.steps)
              if (s.id == stepId)
                s.copyWith(
                  status: args['stepStatus']?.toString() ?? s.status,
                  summary: args['summary']?.toString() ?? s.summary,
                  worktreeBranch:
                      args['worktreeBranch']?.toString() ?? s.worktreeBranch,
                )
              else
                s,
          ];
          final next = cur.copyWith(
            steps: nextSteps,
            updatedAt: DateTime.now(),
            totalStepsExecuted: cur.totalStepsExecuted + 1,
          );
          await MissionStore.instance.save(workspaceHostPath, next);
          return qa.ToolOutcome.ok(next.formatMarkdown());

        case 'addNote':
          final cur = await MissionStore.instance.loadActive(workspaceHostPath);
          if (cur == null) {
            return const qa.ToolOutcome.error('No active mission.');
          }
          final note = args['note']?.toString().trim() ?? '';
          if (note.isEmpty) {
            return const qa.ToolOutcome.error('Note cannot be empty.');
          }
          final board = [...cur.sharedBoard, note];
          final next = cur.copyWith(
            sharedBoard: board.length > 30
                ? board.sublist(board.length - 30)
                : board,
            updatedAt: DateTime.now(),
          );
          await MissionStore.instance.save(workspaceHostPath, next);
          return qa.ToolOutcome.ok(next.formatMarkdown());

        case 'pause':
          final cur = await MissionStore.instance.loadActive(workspaceHostPath);
          if (cur == null) return const qa.ToolOutcome.ok('No active mission.');
          final next = cur.copyWith(status: 'paused', updatedAt: DateTime.now());
          await MissionStore.instance.save(workspaceHostPath, next);
          return qa.ToolOutcome.ok(next.formatMarkdown());

        case 'complete':
          final cur = await MissionStore.instance.loadActive(workspaceHostPath);
          if (cur == null) return const qa.ToolOutcome.ok('No active mission.');
          final next = cur.copyWith(
            status: 'completed',
            retrospective: args['retrospective']?.toString() ?? '',
            updatedAt: DateTime.now(),
          );
          await MissionStore.instance.save(workspaceHostPath, next);
          return qa.ToolOutcome.ok(next.formatMarkdown());

        case 'clear':
          await MissionStore.instance.clear(workspaceHostPath);
          return const qa.ToolOutcome.ok('Mission checkpoint cleared.');

        default:
          return qa.ToolOutcome.error('Unknown missionControl action: $action');
      }
    } catch (e) {
      return qa.ToolOutcome.error('missionControl failed: $e');
    }
  }
}

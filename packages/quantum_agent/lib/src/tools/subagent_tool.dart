/// Isolated read-only subagent tool (`delegateSubagent`) so broad codebase
/// exploration or code review runs in a separate context window and returns
/// only a concise structured report to the parent agent.
library;

import '../agent_loop.dart';
import '../events.dart';
import '../guardrails.dart';
import '../messages.dart';
import '../output_store.dart';
import '../permissions.dart';
import '../provider.dart';
import '../tool.dart';
import 'file_tools.dart';

class SubagentTool extends Tool {
  const SubagentTool({
    required this.provider,
    required this.model,
    required this.readOnlyTools,
    this.workspaceLabel = '',
    this.maxSteps = 15,
    this.maxContextChars = 80000,
    this.reasoningEffort = 'low',
  });

  final LlmProvider provider;
  final String model;
  final List<Tool> readOnlyTools;
  final String workspaceLabel;
  final int maxSteps;
  final int maxContextChars;
  final String reasoningEffort;

  @override
  ToolSpec get spec => const ToolSpec(
    name: 'delegateSubagent',
    description:
        'Run an isolated read-only subagent ("explore", "reviewer", or "plan") '
        'in its own context window so heavy searching does not clutter the '
        'main conversation. Returns only the final concise report.',
    parameters: {
      'type': 'object',
      'properties': {
        'role': {
          'type': 'string',
          'enum': ['explore', 'reviewer', 'plan'],
          'description': 'Subagent specialization.',
        },
        'task': {
          'type': 'string',
          'description':
              'Clear description of what to investigate and what exact '
              'file paths, symbols or findings to return.',
        },
      },
      'required': ['task'],
    },
  );

  @override
  ToolRisk get risk => ToolRisk.read;

  @override
  bool isExploratory(Map<String, Object?> args) => false;

  @override
  Duration get timeout => const Duration(minutes: 10);

  String _promptFor(String role) {
    final ws = workspaceLabel.isEmpty ? '' : ' (workspace: $workspaceLabel)';
    return switch (role) {
      'reviewer' =>
        'You are a read-only Code Reviewer subagent$ws. Inspect code and diffs '
            'with read-only tools. Report concrete bugs, edge cases and exact '
            'file:line references concisely.',
      'plan' =>
        'You are a read-only Architecture Planner subagent$ws. Inspect the '
            'relevant files and return a short, actionable step-by-step plan '
            'listing exact files and symbols to change.',
      _ =>
        'You are a read-only Codebase Explorer subagent$ws. Run independent '
            'reads/searches in parallel and return a concise structured report '
            'with exact file paths and line numbers.',
    };
  }

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async {
    final task = args['task']?.toString().trim() ?? '';
    if (task.isEmpty) {
      return const ToolOutcome.error(
        'Missing required argument "task".',
        hint: 'Specify what the subagent should investigate.',
      );
    }
    final role = (args['role']?.toString().trim() ?? '').isEmpty
        ? 'explore'
        : args['role']!.toString().trim();

    final safeTools = <Tool>[
      for (final t in readOnlyTools)
        if (t.risk == ToolRisk.read && t.spec.name != spec.name) t,
      const ReadOutputTool(),
    ];

    final loop = AgentLoop(
      provider: provider,
      model: model,
      systemPrompt: _promptFor(role),
      tools: safeTools,
      permissions: PermissionPolicy(mode: PermissionMode.autonomous),
      guardrailsFactory: () =>
          Guardrails(stagnationNudgeAt: 3, stagnationBlockAt: 5),
      budget: Budget(maxSteps: maxSteps),
      outputStore: InMemoryOutputStore(),
      reasoningEffort: reasoningEffort,
    );

    String? lastAnswer;
    String? error;
    await for (final ev in loop.run([Message.user(task)], cancel: ctx.cancel)) {
      if (ev is MessageAdded &&
          ev.message.role == Role.assistant &&
          ev.message.content.trim().isNotEmpty) {
        lastAnswer = ev.message.content.trim();
      } else if (ev is AgentFinished && ev.reason == FinishReason.error) {
        error = ev.error;
      }
    }

    if (lastAnswer != null) {
      return ToolOutcome.ok('[Subagent:$role]\n$lastAnswer');
    }
    if (error != null) {
      return ToolOutcome.error('Subagent "$role" failed: $error');
    }
    return ToolOutcome.ok('[Subagent:$role] Completed with no output.');
  }
}

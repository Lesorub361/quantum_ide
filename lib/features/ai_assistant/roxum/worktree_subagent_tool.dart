import 'dart:io';
import 'dart:math' as math;

import 'package:path/path.dart' as p;
import 'package:quantum_agent/quantum_agent.dart' as qa;
import 'package:quantum_ide/features/git/data/secret_scanner.dart';

/// Write-capable parallel subagent running inside its own isolated `git worktree`
/// branch (`delegateWorktreeAgent`).
///
/// Multiple `delegateWorktreeAgent` calls can execute concurrently in one turn
/// without colliding on files; each subagent commits its changes on its own
/// `qide-agent-<slug>-<ts>` branch and reports back the branch name & `git diff --stat`
/// so the parent agent can inspect and cleanly merge (`git merge --no-ff <branch>`).
class WorktreeSubagentTool extends qa.Tool {
  const WorktreeSubagentTool({
    required this.provider,
    required this.model,
    required this.workspaceHostPath,
    required this.runShellInDir,
    this.maxSteps = 22,
    this.maxContextChars = 100000,
    this.maxToolOutputChars = 8000,
    this.reasoningEffort = 'medium',
    this.onProgress,
  });

  final qa.LlmProvider provider;
  final String model;
  final String workspaceHostPath;

  /// Live progress lines (subagent tool calls) forwarded to the chat UI so
  /// the user can watch the worktree agent work instead of a frozen row.
  final void Function(String line)? onProgress;

  /// Runs a shell command inside [hostWorkingDir] and returns `(exitCode, output)`.
  final Future<({int exitCode, String output})> Function(
    String hostWorkingDir,
    String command,
  )
  runShellInDir;

  final int maxSteps;
  final int maxContextChars;
  final int maxToolOutputChars;
  final String reasoningEffort;

  @override
  qa.ToolSpec get spec => const qa.ToolSpec(
        name: 'delegateWorktreeAgent',
        description:
            'Launch an isolated write-capable subagent inside its own `git worktree` '
            'branch so multiple parallel agents can edit code/tests independently '
            'without conflicting on workspace files. Returns the branch name, commit '
            'summary, and `git diff --stat` so you can review and merge it cleanly.',
        parameters: {
          'type': 'object',
          'properties': {
            'name': {
              'type': 'string',
              'description':
                  'Short slug for this worker (e.g. "ui-redesign", "unit-tests", "api-fix").',
            },
            'task': {
              'type': 'string',
              'description':
                  'Complete, self-contained task specification including target files, '
                  'requirements, and verification commands to run inside the worktree.',
            },
            'keepWorktree': {
              'type': 'boolean',
              'description':
                  'If false (default), removes the temporary worktree directory after '
                  'committing the branch (branch stays in git for merging).',
            },
            'autoMerge': {
              'type': 'boolean',
              'description':
                  'If true, automatically merges the committed branch back into the '
                  'main workspace (`git merge --no-ff`) and aborts cleanly if conflicts occur.',
            },
          },
          'required': ['task'],
        },
      );

  @override
  qa.ToolRisk get risk => qa.ToolRisk.write;

  @override
  bool get supportsParallelExecution => true;

  @override
  bool isExploratory(Map<String, Object?> args) => false;

  @override
  Duration get timeout => const Duration(minutes: 15);

  @override
  Future<qa.ToolOutcome> run(
    Map<String, Object?> args,
    qa.ToolContext ctx,
  ) async {
    final task = args['task']?.toString().trim() ?? '';
    if (task.isEmpty) {
      return const qa.ToolOutcome.error(
        'Missing required argument "task".',
        hint: 'Provide a clear coding task for the isolated worktree agent.',
      );
    }

    if (workspaceHostPath.trim().isEmpty ||
        !Directory(p.join(workspaceHostPath, '.git')).existsSync()) {
      return const qa.ToolOutcome.error(
        'Worktree subagents require a Git repository (.git folder not found).',
        hint:
            'Run `git init && git add -A && git commit -m "init"` first or edit files directly.',
      );
    }

    final rawName = (args['name']?.toString().trim() ?? 'worker')
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_-]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final slug = rawName.isEmpty ? 'worker' : rawName;
    final stamp = DateTime.now().millisecondsSinceEpoch % 1000000;
    final randHex = math.Random()
        .nextInt(0x100000)
        .toRadixString(16)
        .padLeft(5, '0');
    final branchName = 'qide-agent-$slug-$stamp-$randHex';
    final wtRel = '.quantum/worktrees/$branchName';
    final wtHostPath = p.join(
      workspaceHostPath,
      '.quantum',
      'worktrees',
      branchName,
    );
    final keepWorktree = args['keepWorktree'] == true;
    final autoMerge = args['autoMerge'] == true;

    await Directory(p.dirname(wtHostPath)).create(recursive: true);

    final createRes = await runShellInDir(
      workspaceHostPath,
      'git worktree add -b "$branchName" "$wtRel" HEAD',
    );
    if (createRes.exitCode != 0) {
      return qa.ToolOutcome.error(
        'Failed to create git worktree "$branchName": ${createRes.output}',
        hint: 'Ensure the repository has at least one commit on HEAD.',
      );
    }

    try {
      final ws = qa.Workspace(wtHostPath);
      final workerTools = <qa.Tool>[
        qa.ReadFileTool(ws),
        qa.WriteFileTool(ws),
        qa.EditFileTool(ws),
        qa.ListDirTool(ws),
        qa.GlobTool(ws),
        qa.GrepTool(ws),
        const qa.ReadOutputTool(),
        _WorktreeShellTool(
          worktreeHostPath: wtHostPath,
          runShellInDir: runShellInDir,
        ),
      ];

      final systemPrompt =
          'You are an autonomous write-capable subagent ("$slug") working inside '
          'an isolated git worktree on branch `$branchName`.\n'
          'Complete the assigned task end-to-end using file & shell tools, verify '
          'your edits compile/pass tests where feasible, and finish with a concise '
          'report of what you changed and verified. Do NOT touch paths outside your worktree.';

      final loop = qa.AgentLoop(
        provider: provider,
        model: model,
        systemPrompt: systemPrompt,
        tools: workerTools,
        context: qa.ContextManager(
          maxChars: maxContextChars,
          preserveCacheUntilBudget: true,
        ),
        permissions: qa.PermissionPolicy(mode: qa.PermissionMode.autonomous),
        guardrailsFactory: () =>
            qa.Guardrails(stagnationNudgeAt: 4, stagnationBlockAt: 7),
        budget: qa.Budget(maxSteps: maxSteps),
        outputStore: qa.InMemoryOutputStore(),
        maxToolOutputChars: maxToolOutputChars,
        reasoningEffort: reasoningEffort,
      );

      String? lastAnswer;
      String? err;
      final progressLog = StringBuffer();
      void logProgress(String line) {
        if (progressLog.length < 6000) progressLog.writeln(line);
        onProgress?.call(line);
      }

      await for (final ev in loop.run([
        qa.Message.user(task),
      ], cancel: ctx.cancel)) {
        if (ev is qa.MessageAdded &&
            ev.message.role == qa.Role.assistant &&
            ev.message.content.trim().isNotEmpty) {
          lastAnswer = ev.message.content.trim();
        } else if (ev is qa.ToolStarted) {
          logProgress('→ ${ev.call.name}');
        } else if (ev is qa.ToolCompleted) {
          logProgress(
            '${ev.outcome.isError ? '✗' : '✓'} ${ev.call.name}${ev.outcome.isError ? ' (ошибка)' : ''}',
          );
        } else if (ev is qa.StatusEvent && ev.text.isNotEmpty) {
          logProgress(ev.text);
        } else if (ev is qa.AgentFinished &&
            ev.reason == qa.FinishReason.error) {
          err = ev.error;
        }
      }

      // Stage & commit changes on the isolated branch so parent can merge cleanly.
      final statusRes = await runShellInDir(
        wtHostPath,
        'git status --porcelain',
      );
      var commitSummary = '(no file changes)';
      var commitFailed = false;
      var hasChanges = false;
      if (statusRes.output.trim().isNotEmpty) {
        hasChanges = true;
        final secretFindings = SecretScanner.scanFiles(
          wtHostPath,
          SecretScanner.pathsFromGitStatus(statusRes.output),
        );
        if (secretFindings.isNotEmpty) {
          commitFailed = true;
          final report = secretFindings
              .map((f) => '• ${f.formatLine()}')
              .join('\n');
          commitSummary =
              'BLOCKED: pre-commit SecretScanner found ${secretFindings.length} possible secret(s) — worktree preserved at `$wtRel` (NOT committed):\n$report';
        } else {
          final safeMsg = 'agent($slug): automated worktree changes';
          final commitRes = await runShellInDir(
            wtHostPath,
            'git add -A && git -c user.name="QuantumIDE Agent" -c user.email="agent@quantum-ide.local" commit -m "$safeMsg"',
          );
          if (commitRes.exitCode != 0) {
            commitFailed = true;
            commitSummary =
                'WARNING: git commit failed (exit ${commitRes.exitCode}) — worktree preserved at `$wtRel` to avoid losing edits:\n${commitRes.output.trim()}';
          } else {
            final diffStat = await runShellInDir(
              wtHostPath,
              'git diff --stat HEAD~1..HEAD',
            );
            commitSummary = diffStat.output.trim().isEmpty
                ? 'Committed on branch `$branchName`'
                : diffStat.output.trim();
          }
        }
      }

      if (!keepWorktree && !commitFailed) {
        await runShellInDir(
          workspaceHostPath,
          'git worktree remove --force "$wtRel" 2>/dev/null || true',
        );
      }

      var mergeSummary = '';
      if (autoMerge && hasChanges && !commitFailed && err == null) {
        final mergeRes = await runShellInDir(
          workspaceHostPath,
          'git merge --no-ff "$branchName" -m "Merge worktree agent $slug ($branchName)"',
        );
        if (mergeRes.exitCode == 0) {
          mergeSummary = '\nAuto-merge into main workspace: OK (`$branchName`).';
        } else {
          await runShellInDir(
            workspaceHostPath,
            'git merge --abort 2>/dev/null || true',
          );
          mergeSummary =
              '\nAuto-merge had conflicts and was aborted safely (`$branchName` kept intact):\n${mergeRes.output.trim()}';
        }
      }

      if (err != null && lastAnswer == null) {
        return qa.ToolOutcome.error(
          'Worktree agent "$slug" failed on branch `$branchName`: $err\n$commitSummary',
        );
      }

      final logTail = progressLog.toString().trim();
      return qa.ToolOutcome.ok(
        '[WorktreeAgent:$slug | branch: `$branchName`]\n'
        'Changes:\n$commitSummary$mergeSummary\n\n'
        'Report:\n${lastAnswer ?? "Completed."}\n'
        '${logTail.isEmpty ? '' : '\n--- Ход субагента ---\n$logTail\n'}'
        '${mergeSummary.contains(': OK') ? '' : '\nTo integrate these changes into the main workspace, run `git merge --no-ff $branchName` (or inspect with `git diff HEAD..$branchName`).'}',
      );
    } catch (e) {
      if (!keepWorktree) {
        await runShellInDir(
          workspaceHostPath,
          'git worktree remove --force "$wtRel" 2>/dev/null || true',
        );
      }
      return qa.ToolOutcome.error('Worktree agent "$slug" crashed: $e');
    }
  }
}

class _WorktreeShellTool extends qa.Tool {
  const _WorktreeShellTool({
    required this.worktreeHostPath,
    required this.runShellInDir,
  });

  final String worktreeHostPath;
  final Future<({int exitCode, String output})> Function(
    String hostWorkingDir,
    String command,
  ) runShellInDir;

  @override
  qa.ToolSpec get spec => const qa.ToolSpec(
        name: 'runCommand',
        description:
            'Run a shell command inside this isolated git worktree directory.',
        parameters: {
          'type': 'object',
          'properties': {
            'command': {'type': 'string', 'description': 'Shell command to run.'},
          },
          'required': ['command'],
        },
      );

  @override
  qa.ToolRisk get risk => qa.ToolRisk.exec;

  @override
  Future<qa.ToolOutcome> run(
    Map<String, Object?> args,
    qa.ToolContext ctx,
  ) async {
    final cmd = args['command']?.toString().trim() ?? '';
    if (cmd.isEmpty) {
      return const qa.ToolOutcome.error('Empty command.');
    }
    final res = await runShellInDir(worktreeHostPath, cmd);
    final out = res.output.trim();
    String truncateHeadTailLocal(String s) {
      if (s.length <= 4000) return s;
      const head = 1500;
      const tail = 2400;
      final omitted = s.length - head - tail;
      final savedId = ctx.outputStore?.save(s);
      final note = savedId == null
          ? ''
          : '\n[full output saved as "$savedId" (${s.length} chars); use readOutput(id: "$savedId") to page through it]';
      return '${s.substring(0, head)}\n... [$omitted chars omitted] ...\n${s.substring(s.length - tail)}$note';
    }

    if (res.exitCode != 0) {
      return qa.ToolOutcome.error(
        'Exit code ${res.exitCode}:\n${truncateHeadTailLocal(out)}',
      );
    }
    return qa.ToolOutcome.ok(
      out.isEmpty ? '(completed with exit code 0)' : truncateHeadTailLocal(out),
    );
  }
}

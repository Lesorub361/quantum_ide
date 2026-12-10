/// Shell tool. The actual process execution is injected so the app can use
/// its own PTY/runtime (Android) while tests use `dart:io`.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../tool.dart';
import 'workspace.dart';

class ShellResult {
  const ShellResult(this.exitCode, this.output, {this.timedOut = false});

  final int exitCode;
  final String output;
  final bool timedOut;
}

typedef ShellRunner =
    Future<ShellResult> Function(
      String command, {
      required String workingDirectory,
      required Duration timeout,
    });

/// Default runner: `<shell> -c <command>`, stdout+stderr merged, killed on
/// timeout.
ShellRunner processShellRunner({String shell = 'bash'}) {
  return (command, {required workingDirectory, required timeout}) async {
    final process = await Process.start(
      shell,
      ['-c', command],
      workingDirectory: workingDirectory,
    );
    final buffer = StringBuffer();
    const decoder = Utf8Decoder(allowMalformed: true);
    // Keep the futures: the pipes can still hold data after the process exits.
    final drains = [
      process.stdout.transform(decoder).forEach(buffer.write),
      process.stderr.transform(decoder).forEach(buffer.write),
    ];
    var timedOut = false;
    final code = await process.exitCode.timeout(
      timeout,
      onTimeout: () {
        timedOut = true;
        process.kill(ProcessSignal.sigkill);
        return -1;
      },
    );
    // A background grandchild may keep the pipes open; don't wait forever.
    await Future.wait(drains).timeout(
      const Duration(seconds: 2),
      onTimeout: () => <void>[],
    );
    return ShellResult(code, buffer.toString(), timedOut: timedOut);
  };
}

class ShellTool extends Tool {
  const ShellTool(this.ws, this.runner, {this.commandTimeout});
  final Workspace ws;
  final ShellRunner runner;
  final Duration? commandTimeout;

  static final _exploratoryCommand = RegExp(
    r'^\s*(grep|rg|find|ls|cat|head|tail|tree|which|file|stat|wc|du|locate)\b',
  );
  static final _shellPrefix = RegExp(
    r'^(?:\s*(?:cd\s+[^&;]+?\s*(?:&&|;)\s*|[A-Za-z_][A-Za-z0-9_]*=\S+\s+))+',
  );

  /// Strips leading `cd dir &&` and `KEY=val` prefixes before classifying.
  static bool isExploratoryShellCommand(String command) {
    final cleaned = command.replaceFirst(_shellPrefix, '');
    return _exploratoryCommand.hasMatch(cleaned);
  }

  @override
  ToolSpec get spec => const ToolSpec(
    name: 'shell',
    description:
        'Run a shell command in the workspace (stdout and stderr merged). '
        'For failing builds, rerun with verbose flags to see the exact error.',
    parameters: {
      'type': 'object',
      'properties': {
        'command': {'type': 'string'},
        'timeoutSeconds': {'type': 'integer'},
      },
      'required': ['command'],
    },
  );

  @override
  ToolRisk get risk => ToolRisk.exec;

  @override
  Duration get timeout => (commandTimeout ?? const Duration(minutes: 10)) +
      const Duration(seconds: 5);

  /// `grep`/`find`/`ls`/`cat` through the shell count as exploration for the
  /// stagnation detector; builds and tests do not.
  @override
  bool isExploratory(Map<String, Object?> args) =>
      isExploratoryShellCommand(args['command']?.toString() ?? '');

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async {
    final command = args['command']?.toString();
    if (command == null || command.trim().isEmpty) {
      return const ToolOutcome.error(
        'Missing required argument "command".',
        hint: 'Call shell again and pass "command".',
      );
    }
    final seconds = int.tryParse(args['timeoutSeconds']?.toString() ?? '');
    final limit =
        Duration(seconds: seconds ?? (commandTimeout?.inSeconds ?? 600));
    final res = await runner(
      command,
      workingDirectory: ws.root,
      timeout: limit,
    );
    if (res.timedOut) {
      return ToolOutcome.error(
        'Command timed out after ${limit.inSeconds}s.\n${res.output}',
        hint: 'Run a narrower command or raise timeoutSeconds.',
      );
    }
    if (res.exitCode != 0) {
      return ToolOutcome.error(
        '[exit code ${res.exitCode}]\n${res.output}',
        hint: _hintFor(res.output),
      );
    }
    return ToolOutcome.ok(res.output);
  }

  String? _hintFor(String output) {
    final low = output.toLowerCase();
    if (low.contains('command not found')) {
      return 'The binary is not on PATH. Check the environment (which, '
          'ls of the SDK directory) instead of guessing.';
    }
    if (RegExp(r'(\./|/)[^\s:]+\s*:\s*no such file').hasMatch(low)) {
      return 'That path does not exist from the current directory. Check '
          'where the file really is before retrying.';
    }
    return 'Read the error above carefully; if the cause is not visible, rerun '
        'with verbose output (e.g. -v / --verbose / --stacktrace).';
  }
}

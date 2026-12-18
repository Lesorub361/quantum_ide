/// Tool contract: schema, risk class, timeout and structured outcome.
library;

import 'messages.dart';
import 'output_store.dart';

enum ToolRisk {
  /// Reads only (files, search). Never needs confirmation.
  read,

  /// Modifies files inside the workspace.
  write,

  /// Runs arbitrary commands.
  exec,

  /// Talks to the network.
  network,
}

class ToolSpec {
  const ToolSpec({
    required this.name,
    required this.description,
    this.parameters = const {'type': 'object', 'properties': {}},
  });

  final String name;
  final String description;

  /// JSON schema of the arguments.
  final Map<String, Object?> parameters;
}

class ToolContext {
  const ToolContext({this.cancel, this.outputStore});

  final CancelToken? cancel;
  final OutputStore? outputStore;
}

/// Structured result. [hint] always tells the model what to try next.
class ToolOutcome {
  const ToolOutcome._(this.output, this.isError, this.hint);

  const ToolOutcome.ok(String output) : this._(output, false, null);

  const ToolOutcome.error(String output, {String? hint})
    : this._(output, true, hint);

  final String output;
  final bool isError;
  final String? hint;

  static final _noMatches = RegExp(
    r'no (matches|results|files|output)|0 (matches|files)|nothing found|'
    r'empty output|^\(empty\)$|and no output\)',
    caseSensitive: false,
  );

  /// True when the result carries no new information for the model.
  bool get isEmptyResult {
    final text = output.trim();
    if (text.isEmpty) return true;
    return text.length < 160 && _noMatches.hasMatch(text);
  }
}

abstract class Tool {
  const Tool();

  ToolSpec get spec;

  ToolRisk get risk;

  Duration get timeout => const Duration(minutes: 2);

  /// Whether multiple calls to this tool can execute concurrently in the same
  /// batch. Defaults to `true` for read-only tools; isolated write tools such
  /// as `delegateWorktreeAgent` can override this to `true`.
  bool get supportsParallelExecution => risk == ToolRisk.read;

  /// True when the output may contain third-party text (web pages, MCP
  /// servers, remote docs). Such output is scanned for prompt injection.
  bool get returnsUntrustedContent => false;

  /// Exploration tools (grep/find/ls/read) feed the stagnation detector.
  /// May depend on the arguments (e.g. a shell `grep` vs `flutter build`).
  bool isExploratory(Map<String, Object?> args) => risk == ToolRisk.read;

  /// Text matched by permission patterns and shown in confirmations.
  String describeCall(Map<String, Object?> args) {
    if (args.isEmpty) return spec.name;
    return args.values.first?.toString() ?? spec.name;
  }

  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext context);
}

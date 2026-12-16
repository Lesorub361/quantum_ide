/// Lazy tool discovery (`searchTools`) for environments with many MCP or
/// plugin tools so the model can find exact names & argument schemas without
/// guessing or loading dozens of schemas into every prompt.
library;

import 'dart:convert';

import '../tool.dart';

class ToolSearchTool extends Tool {
  const ToolSearchTool(this.catalogProvider, {this.onActivated});

  /// Returns the current list of available tools (built-in + deferred MCP).
  final List<ToolSpec> Function() catalogProvider;

  /// Optional callback invoked with matched tool names so [AgentLoop] can
  /// promote deferred tools into the active request schema for subsequent steps.
  final void Function(List<String> names)? onActivated;

  @override
  ToolSpec get spec => const ToolSpec(
    name: 'searchTools',
    description:
        'Search available tools (including deferred MCP tools) by keyword or '
        'server name, load their full JSON parameter schemas, and activate '
        'them for calling.',
    parameters: {
      'type': 'object',
      'properties': {
        'query': {
          'type': 'string',
          'description':
              'Keyword or server prefix (e.g. "mcp__", "git", "analyze"). '
              'Omit to list all tool names.',
        },
        'includeSchema': {
          'type': 'boolean',
              'description':
                  'Include JSON parameter schemas in the result text (default: false). '
                      'Activated tools receive their schemas in the tool list on the '
                      'next step automatically, so embedding them here as well would '
                      'pay for the same schema twice every remaining step.',
        },
      },
    },
  );

  @override
  ToolRisk get risk => ToolRisk.read;

  @override
  bool isExploratory(Map<String, Object?> args) => false;

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async {
    final query = args['query']?.toString().trim().toLowerCase() ?? '';
    final includeSchema = args['includeSchema'] == true;
    final catalog = catalogProvider();

    if (catalog.isEmpty) {
      return const ToolOutcome.ok('No tools available.');
    }

    final matches = query.isEmpty
        ? catalog
        : catalog.where((t) {
            final hay = '${t.name} ${t.description}'.toLowerCase();
            return query
                .split(RegExp(r'\s+'))
                .every((tok) => tok.isEmpty || hay.contains(tok));
          }).toList();

    if (matches.isEmpty) {
      return ToolOutcome.ok(
        'No tools matched "$query". Available: '
        '${catalog.map((t) => t.name).take(25).join(', ')}.',
      );
    }

    final top = matches.take(15).toList();
    if (query.isNotEmpty && onActivated != null) {
      // Activate only a working set; the loop also caps activations (LRU).
      // Activating all 15 matches would send 15 schemas on every next step.
      onActivated!([for (final t in top.take(8)) t.name]);
    }

    final b = StringBuffer();
    for (final t in top) {
      final desc = t.description.length > 160
          ? '${t.description.substring(0, 160)}…'
          : t.description;
      b.writeln('- `${t.name}`: $desc');
      if (includeSchema) {
        b.writeln('  params: ${jsonEncode(t.parameters)}');
      }
    }
    if (matches.length > top.length) {
      b.writeln('… (${matches.length - top.length} more tools; narrow query)');
    }
    if (query.isNotEmpty && onActivated != null) {
      b.writeln('\n[Matched tools activated and ready to call.]');
    }
    return ToolOutcome.ok(b.toString().trimRight());
  }
}

/// Lazy tool discovery (`searchTools`) for environments with many MCP or
/// plugin tools so the model can find exact names & argument schemas without
/// guessing or loading dozens of schemas into every prompt.
library;

import 'dart:convert';

import '../tool.dart';

class ToolSearchTool extends Tool {
  const ToolSearchTool(this.catalogProvider);

  /// Returns the current list of available tools (built-in + MCP).
  final List<ToolSpec> Function() catalogProvider;

  @override
  ToolSpec get spec => const ToolSpec(
    name: 'searchTools',
    description:
        'Search available tools (including MCP tools) by keyword or server '
        'name and return their exact names, descriptions, and JSON parameter '
        'schemas.',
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
          'description': 'Include JSON parameter schemas (default: true).',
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
    final includeSchema = args['includeSchema'] != false;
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

    final b = StringBuffer();
    for (final t in matches.take(20)) {
      b.writeln('- `${t.name}`: ${t.description}');
      if (includeSchema) {
        b.writeln('  params: ${jsonEncode(t.parameters)}');
      }
    }
    if (matches.length > 20) {
      b.writeln('… (${matches.length - 20} more tools; narrow query)');
    }
    return ToolOutcome.ok(b.toString().trimRight());
  }
}

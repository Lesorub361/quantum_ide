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

  static const _companionGroups = <List<String>>[
    ['web', 'search', 'internet', 'url', 'http', 'browse', 'fetch', 'page', 'site', 'google', 'llms', 'readme'],
    ['docs', 'doc', 'package', 'api', 'library', 'pub', 'npm', 'cargo', 'pypi', 'llms'],
    ['diag', 'diagnostics', 'lsp', 'error', 'analyze', 'lint', 'verify'],
  ];

  static const _companionTools = <int, Set<String>>{
    0: {'webSearch', 'web_search', 'fetchWebPage', 'fetch_web_page', 'fetchLlmsDocs'},
    1: {'docsLookup', 'fetchLlmsDocs', 'fetchWebPage', 'webSearch'},
    2: {'getLspDiagnostics', 'verifyProject', 'diagnostics'},
  };

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async {
    final query = args['query']?.toString().trim().toLowerCase() ?? '';
    final includeSchema = args['includeSchema'] == true;
    final catalog = catalogProvider();

    if (catalog.isEmpty) {
      return const ToolOutcome.ok('No tools available.');
    }

    final List<ToolSpec> matches;
    if (query.isEmpty) {
      matches = catalog;
    } else {
      final tokens = query
          .split(RegExp(r'\s+'))
          .where((t) => t.isNotEmpty)
          .toList();
      final boostedNames = <String>{};
      for (var i = 0; i < _companionGroups.length; i++) {
        if (tokens.any((tok) => _companionGroups[i].contains(tok))) {
          boostedNames.addAll(_companionTools[i] ?? const {});
        }
      }

      final scored = <({ToolSpec spec, int score})>[];
      for (final t in catalog) {
        final nameLow = t.name.toLowerCase();
        final hay = '$nameLow ${t.description.toLowerCase()}';
        var matchedCount = 0;
        var score = 0;
        for (final tok in tokens) {
          if (nameLow.contains(tok)) {
            matchedCount++;
            score += 4;
          } else if (hay.contains(tok)) {
            matchedCount++;
            score += 2;
          }
        }
        if (matchedCount == tokens.length && tokens.isNotEmpty) {
          score += 5;
        }
        if (boostedNames.contains(t.name)) {
          score += 3;
        }
        if (score > 0) {
          scored.add((spec: t, score: score));
        }
      }
      scored.sort((a, b) => b.score.compareTo(a.score));
      matches = [for (final s in scored) s.spec];
    }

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

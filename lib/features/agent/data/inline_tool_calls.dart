import 'dart:convert';

import '../../../core/models/chat_models.dart';

/// Tool calls that weak models (MiMo, Qwen, MiniMax) write into the answer
/// instead of the native `tool_calls` channel.
///
/// ```
/// <tool_call><function=runCommand><parameter=command>ls</parameter></function></tool_call>
/// ```
class InlineToolCalls {
  const InlineToolCalls._();

  static final _complete = RegExp(
    r'<tool_call>([\s\S]*?)</tool_call>',
    caseSensitive: false,
  );
  static final _openTail = RegExp(
    r'<tool_call>(?![\s\S]*</tool_call>)([\s\S]+)$',
    caseSensitive: false,
  );
  static final _function = RegExp(
    '<function(?:=|\\s+name\\s*=\\s*)["\']?([A-Za-z0-9_.:-]+)',
    caseSensitive: false,
  );
  static final _closedParam = RegExp(
    '<parameter(?:=|\\s+name\\s*=\\s*)["\']?([A-Za-z0-9_.:-]+)["\']?>([\\s\\S]*?)</parameter>',
    caseSensitive: false,
  );
  static final _openParam = RegExp(
    '<parameter(?:=|\\s+name\\s*=\\s*)["\']?([A-Za-z0-9_.:-]+)["\']?>([\\s\\S]*)\$',
    caseSensitive: false,
  );

  static final _fencedJsonCall = RegExp(
    r'```(?:json|tool_call)?\s*\n?(\{[\s\S]*?\})\s*```',
    caseSensitive: false,
  );

  static InlineToolParse parse(String raw) {
    final calls = <ToolCallInfo>[];
    var n = 0;
    for (final match in _complete.allMatches(raw)) {
      calls.addAll(_parseBlock(match.group(1) ?? '', n));
      n += 20;
    }
    final tail = _openTail.firstMatch(raw);
    if (tail != null) {
      calls.addAll(_parseBlock(tail.group(1) ?? '', n));
      n += 20;
    }
    var visible = strip(raw);
    // Fallback for local GGUF models that emit ```json {"name": "...", "arguments": {...}} ```
    if (calls.isEmpty) {
      final matchedSpans = <String>[];
      for (final m in _fencedJsonCall.allMatches(raw)) {
        final inner = (m.group(1) ?? '').trim();
        if (!inner.contains('"name"') && !inner.contains('"function"')) {
          continue;
        }
        if (!inner.contains('"arguments"') && !inner.contains('"parameters"')) {
          continue;
        }
        final parsed = _parseJson(inner, n);
        if (parsed.isNotEmpty) {
          calls.addAll(parsed);
          matchedSpans.add(m.group(0)!);
          n += 20;
        }
      }
      if (matchedSpans.isNotEmpty) {
        var cleaned = visible;
        for (final span in matchedSpans) {
          cleaned = cleaned.replaceFirst(span, '');
        }
        visible = cleaned.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
      }
    }
    return InlineToolParse(visibleText: visible, calls: calls);
  }

  /// Drops tool-call markup, including a block the model has not closed yet.
  static String strip(String raw) {
    var text = raw.replaceAll(
      RegExp(r'<tool_call>[\s\S]*?</tool_call>', caseSensitive: false),
      '',
    );
    text = text.replaceAll(
      RegExp(r'<tool_call[\s\S]*$', caseSensitive: false),
      '',
    );
    return text.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  static String signature(ToolCallInfo call) {
    try {
      final decoded = jsonDecode(call.argumentsJson);
      if (decoded is Map) {
        final keys = decoded.keys.map((k) => k.toString()).toList()..sort();
        return '${call.name}::${keys.map((k) => '$k=${decoded[k]}').join('\u0001')}';
      }
    } catch (_) {}
    return '${call.name}::${call.argumentsJson.trim()}';
  }

  static List<ToolCallInfo> _parseBlock(String inner, int idBase) {
    final trimmed = inner.trim();
    if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
      return _parseJson(trimmed, idBase);
    }
    final functions = _function.allMatches(inner).toList();
    if (functions.isEmpty) return const [];
    final calls = <ToolCallInfo>[];
    for (var i = 0; i < functions.length; i++) {
      final name = functions[i].group(1)!;
      final start = functions[i].end;
      final end = i + 1 < functions.length ? functions[i + 1].start : inner.length;
      final args = _parseParams(inner.substring(start, end));
      calls.add(
        ToolCallInfo(
          id: 'xml_${idBase + i}_$name',
          name: name,
          argumentsJson: args.isEmpty ? '{}' : jsonEncode(args),
        ),
      );
    }
    return calls;
  }

  static Map<String, String> _parseParams(String body) {
    final args = <String, String>{};
    for (final param in _closedParam.allMatches(body)) {
      args[param.group(1)!] = (param.group(2) ?? '').trim();
    }
    if (args.isNotEmpty) return args;
    final open = _openParam.firstMatch(body);
    if (open == null) return args;
    var value = open.group(2) ?? '';
    value = value.replaceAll(
      RegExp(r'</function>\s*$', caseSensitive: false),
      '',
    );
    value = value.replaceAll(
      RegExp(r'</tool_call>\s*$', caseSensitive: false),
      '',
    );
    final trimmed = value.trim();
    if (trimmed.isNotEmpty) args[open.group(1)!] = trimmed;
    return args;
  }

  static List<ToolCallInfo> _parseJson(String trimmed, int idBase) {
    dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } catch (_) {
      return const [];
    }
    final items = decoded is List ? decoded : [decoded];
    final calls = <ToolCallInfo>[];
    var n = 0;
    for (final item in items) {
      if (item is! Map) continue;
      final name = (item['name'] ?? item['function'])?.toString();
      if (name == null || name.isEmpty) continue;
      final rawArgs = item['arguments'] ?? item['parameters'] ?? const {};
      final argsJson = rawArgs is String ? rawArgs : jsonEncode(rawArgs);
      calls.add(
        ToolCallInfo(
          id: 'xml_${idBase + n}_$name',
          name: name,
          argumentsJson: argsJson,
        ),
      );
      n++;
    }
    return calls;
  }
}

class InlineToolParse {
  const InlineToolParse({required this.visibleText, required this.calls});

  final String visibleText;
  final List<ToolCallInfo> calls;
}

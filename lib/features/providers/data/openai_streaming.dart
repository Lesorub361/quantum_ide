/// Accumulates OpenAI-style streamed `tool_calls` fragments.
library;

import 'dart:convert';

import '../../../core/models/chat_models.dart';

class ToolCallFragmentBuilder {
  String? id;
  String? name;
  final StringBuffer arguments = StringBuffer();

  void absorb(Map<String, dynamic> fragment) {
    if (fragment['id'] is String) id = fragment['id'] as String;
    final fn = fragment['function'] as Map<String, dynamic>?;
    if (fn != null) {
      if (fn['name'] is String) name = fn['name'] as String;
      final args = fn['arguments'];
      // OpenAI streams a string. Ollama and some local servers send a Map,
      // which used to be dropped so the tool ran with `{}`.
      if (args is String) {
        arguments.write(args);
      } else if (args is Map || args is List) {
        arguments.write(jsonEncode(args));
      }
    }
  }

  ToolCallInfo? build(int index) {
    if (name == null) return null;
    return ToolCallInfo(
      id: id ?? 'call_$index',
      name: name!,
      argumentsJson: arguments.isEmpty ? '{}' : arguments.toString(),
    );
  }
}

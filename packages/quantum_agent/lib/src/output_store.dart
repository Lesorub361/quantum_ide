/// Storage for large tool outputs so the model sees head+tail and can page
/// through the rest with the `readOutput` tool.
library;

abstract class OutputStore {
  /// Saves [text] and returns its id.
  String save(String text);

  /// Returns a slice of the saved output, or null for an unknown id.
  String? read(String id, {int offset = 0, int limit = 6000});

  int? length(String id);
}

class InMemoryOutputStore implements OutputStore {
  final _items = <String, String>{};
  var _counter = 0;

  @override
  String save(String text) {
    final id = 'out${++_counter}';
    _items[id] = text;
    return id;
  }

  @override
  String? read(String id, {int offset = 0, int limit = 6000}) {
    final text = _items[id];
    if (text == null) return null;
    if (offset >= text.length) return '';
    final end = (offset + limit).clamp(0, text.length);
    return text.substring(offset.clamp(0, text.length), end);
  }

  @override
  int? length(String id) => _items[id]?.length;
}

/// Keeps the beginning and the end (errors and summaries live at the end of
/// build logs) and marks the elision.
String truncateHeadTail(String text, {int head = 2000, int tail = 6000}) {
  if (text.length <= head + tail) return text;
  final omitted = text.length - head - tail;
  return '${text.substring(0, head)}\n… [$omitted chars omitted] …\n'
      '${text.substring(text.length - tail)}';
}

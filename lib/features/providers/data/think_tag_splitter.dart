/// Splits a streamed text into answer text and `<think>…</think>` reasoning.
///
/// Tags may be cut across chunk boundaries, so a possible partial tag at the
/// end of a chunk is held back until the next chunk (or [flush]).
class ThinkTagSplitter {
  static const _open = '<think>';
  static const _close = '</think>';

  bool _inThink = false;
  String _carry = '';

  ({String text, String reasoning}) feed(String chunk) {
    final text = StringBuffer();
    final reasoning = StringBuffer();
    var data = _carry + chunk;
    _carry = '';

    while (data.isNotEmpty) {
      final tag = _inThink ? _close : _open;
      final idx = data.indexOf(tag);
      if (idx >= 0) {
        (_inThink ? reasoning : text).write(data.substring(0, idx));
        data = data.substring(idx + tag.length);
        _inThink = !_inThink;
        continue;
      }
      final keep = _partialTagSuffix(data, tag);
      (_inThink ? reasoning : text).write(data.substring(0, data.length - keep));
      _carry = data.substring(data.length - keep);
      break;
    }
    return (text: text.toString(), reasoning: reasoning.toString());
  }

  /// Emits whatever is still held back when the stream ends.
  ({String text, String reasoning}) flush() {
    final rest = _carry;
    _carry = '';
    return _inThink ? (text: '', reasoning: rest) : (text: rest, reasoning: '');
  }

  static int _partialTagSuffix(String data, String tag) {
    final max = tag.length - 1 < data.length ? tag.length - 1 : data.length;
    for (var len = max; len > 0; len--) {
      if (data.endsWith(tag.substring(0, len))) return len;
    }
    return 0;
  }
}

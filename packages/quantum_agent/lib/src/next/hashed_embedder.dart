/// Dependency-free, fully offline text embeddings for code search.
///
/// Uses signed feature hashing over identifier sub-words (camelCase /
/// snake_case split), word bigrams and character trigrams, with sub-linear
/// term weighting and L2 normalisation. It is a deterministic stand-in for a
/// neural embedding model: [EmbeddingBackend] lets an ONNX/GGUF model be
/// plugged in later without touching callers.
library;

import 'dart:math' as math;
import 'dart:typed_data';

/// Pluggable embedding model.
abstract class EmbeddingBackend {
  int get dimensions;

  /// Returns an L2-normalised vector of length [dimensions].
  Float32List embed(String text);
}

class HashedEmbedder implements EmbeddingBackend {
  HashedEmbedder({this.dimensions = 384});

  @override
  final int dimensions;

  static final _wordRe = RegExp(r'[A-Za-z\u0400-\u04FF][A-Za-z\u0400-\u04FF0-9]*');
  static final _camelSplit = RegExp(
    r'(?<=[a-z0-9\u0430-\u044F])(?=[A-Z\u0410-\u042F])|(?<=[A-Z])(?=[A-Z][a-z])',
  );

  /// Splits [text] into lowercase sub-word tokens (`parseHttpResponse` →
  /// `parse`, `http`, `response`; the full identifier is kept as well).
  static List<String> tokenize(String text) {
    final out = <String>[];
    for (final m in _wordRe.allMatches(text)) {
      final word = m.group(0)!;
      final lower = word.toLowerCase();
      final parts = word
          .split(_camelSplit)
          .map((s) => s.toLowerCase())
          .where((s) => s.length >= 2)
          .toList();
      if (parts.length > 1) {
        out.addAll(parts);
        if (lower.length <= 40) out.add(lower);
      } else if (lower.length >= 2) {
        out.add(lower);
      }
    }
    return out;
  }

  static int _fnv1a(String s) {
    var h = 0x811c9dc5;
    for (var i = 0; i < s.length; i++) {
      h ^= s.codeUnitAt(i);
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h;
  }

  @override
  Float32List embed(String text) {
    final tf = <String, int>{};
    void bump(String feature) => tf[feature] = (tf[feature] ?? 0) + 1;

    final tokens = tokenize(text);
    for (var i = 0; i < tokens.length; i++) {
      final t = tokens[i];
      bump('w:$t');
      if (i + 1 < tokens.length) bump('b:$t ${tokens[i + 1]}');
      if (t.length >= 5) {
        final padded = '#$t#';
        for (var j = 0; j + 3 <= padded.length; j++) {
          bump('c:${padded.substring(j, j + 3)}');
        }
      }
    }

    final v = Float32List(dimensions);
    tf.forEach((feature, count) {
      final h = _fnv1a(feature);
      final idx = h % dimensions;
      final sign = ((h >> 16) & 1) == 0 ? 1.0 : -1.0;
      // Char trigrams carry less meaning than whole words.
      final weight = feature.startsWith('c:')
          ? 0.35
          : feature.startsWith('b:')
          ? 0.7
          : 1.0;
      v[idx] += sign * weight * (1.0 + math.log(count));
    });

    var norm = 0.0;
    for (final x in v) {
      norm += x * x;
    }
    if (norm > 0) {
      final inv = 1.0 / math.sqrt(norm);
      for (var i = 0; i < v.length; i++) {
        v[i] *= inv;
      }
    }
    return v;
  }

  /// Cosine similarity of two L2-normalised vectors (plain dot product).
  static double cosine(Float32List a, Float32List b) {
    final n = math.min(a.length, b.length);
    var dot = 0.0;
    for (var i = 0; i < n; i++) {
      dot += a[i] * b[i];
    }
    return dot;
  }
}

/// Reciprocal-rank fusion of several ranked id lists (best first).
///
/// Returns ids ordered by fused score. Used to blend lexical (BM25) and
/// semantic (embedding) rankings without having to calibrate their scores.
List<MapEntry<String, double>> reciprocalRankFusion(
  List<List<String>> rankings, {
  int k = 60,
}) {
  final scores = <String, double>{};
  for (final ranking in rankings) {
    for (var i = 0; i < ranking.length; i++) {
      scores[ranking[i]] = (scores[ranking[i]] ?? 0) + 1.0 / (k + i + 1);
    }
  }
  final entries = scores.entries.toList()
    ..sort((a, b) {
      final c = b.value.compareTo(a.value);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  return entries;
}

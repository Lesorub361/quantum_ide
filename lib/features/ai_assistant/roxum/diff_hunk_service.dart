import 'package:quantum_core_ffi/quantum_core_ffi.dart';

/// Line-level unified diff hunk representation and partial hunk-revert engine.
///
/// Powers Hunk-by-Hunk Accept / Reject & Line Discussion inside Roxum diff cards.
class DiffHunkLine {
  /// `-1` = deleted, `0` = context, `1` = inserted.
  final int op;
  final String text;
  final int? oldLine;
  final int? newLine;

  const DiffHunkLine({
    required this.op,
    required this.text,
    this.oldLine,
    this.newLine,
  });
}

class DiffHunk {
  final int index;

  /// 0-based inclusive start & exclusive end in original lines.
  final int oldStart;
  final int oldEnd;

  /// 0-based inclusive start & exclusive end in updated lines.
  final int newStart;
  final int newEnd;

  final List<DiffHunkLine> lines;

  const DiffHunk({
    required this.index,
    required this.oldStart,
    required this.oldEnd,
    required this.newStart,
    required this.newEnd,
    required this.lines,
  });

  int get addedCount => lines.where((l) => l.op == 1).length;
  int get removedCount => lines.where((l) => l.op == -1).length;

  /// Human-readable 1-based line range header (e.g. `L42–L51`).
  String get rangeLabel {
    final start = (newStart + 1);
    final end = newEnd > newStart ? newEnd : start;
    return start == end ? 'L$start' : 'L$start–L$end';
  }
}

class DiffHunkService {
  /// Computes discrete hunks between [original] and [updated] using a fast
  /// line-level LCS diff (bounded cleanly for large files).
  static List<DiffHunk> computeHunks(
    String original,
    String updated, {
    int contextLines = 2,
  }) {
    if (original == updated) return const [];
    final rust = QuantumCoreBridge.instance.lineDiffSync(
      original: original,
      current: updated,
      compact: false,
    );
    final List<DiffHunkLine> ops;
    if (rust != null && rust.ok) {
      ops = [
        for (final l in rust.lines)
          DiffHunkLine(
            op: l.op,
            text: l.text,
            oldLine: l.oldLine,
            newLine: l.newLine,
          ),
      ];
    } else {
      final oldLines =
          original.isEmpty ? const <String>[] : original.split('\n');
      final newLines =
          updated.isEmpty ? const <String>[] : updated.split('\n');
      ops = _diffLines(oldLines, newLines);
    }
    // Group contiguous changed regions (separated by > contextLines * 2 equal lines).
    final rawHunks = <DiffHunk>[];
    var i = 0;
    while (i < ops.length) {
      if (ops[i].op == 0) {
        i++;
        continue;
      }
      final hunkStart = (i - contextLines).clamp(0, ops.length);
      var j = i;
      while (j < ops.length) {
        if (ops[j].op != 0) {
          j++;
          continue;
        }
        // Count run of equal lines.
        var eq = 0;
        while (j + eq < ops.length && ops[j + eq].op == 0) {
          eq++;
        }
        if (j + eq >= ops.length || eq > contextLines * 2) {
          j = (j + contextLines).clamp(0, ops.length);
          break;
        }
        j += eq;
      }
      final slice = ops.sublist(hunkStart, j);
      int? firstOld;
      int? lastOld;
      int? firstNew;
      int? lastNew;
      for (final item in slice) {
        if (item.oldLine != null) {
          firstOld ??= item.oldLine! - 1;
          lastOld = item.oldLine!;
        }
        if (item.newLine != null) {
          firstNew ??= item.newLine! - 1;
          lastNew = item.newLine!;
        }
      }
      rawHunks.add(
        DiffHunk(
          index: rawHunks.length,
          oldStart: firstOld ?? 0,
          oldEnd: lastOld ?? (firstOld ?? 0),
          newStart: firstNew ?? 0,
          newEnd: lastNew ?? (firstNew ?? 0),
          lines: slice,
        ),
      );
      i = j;
    }
    return rawHunks;
  }

  /// Reverts ONLY [hunk] inside [updated] back to its lines from [original],
  /// preserving all other hunks cleanly!
  static String revertSingleHunk({
    required String original,
    required String updated,
    required DiffHunk hunk,
  }) {
    final oldLines = original.isEmpty ? <String>[] : original.split('\n');
    final newLines = updated.isEmpty ? <String>[] : updated.split('\n');

    final safeOldStart = hunk.oldStart.clamp(0, oldLines.length);
    final safeOldEnd = hunk.oldEnd.clamp(safeOldStart, oldLines.length);
    final safeNewStart = hunk.newStart.clamp(0, newLines.length);
    final safeNewEnd = hunk.newEnd.clamp(safeNewStart, newLines.length);

    final replacement = oldLines.sublist(safeOldStart, safeOldEnd);
    final result = <String>[
      ...newLines.sublist(0, safeNewStart),
      ...replacement,
      ...newLines.sublist(safeNewEnd),
    ];
    return result.join('\n');
  }

  static List<DiffHunkLine> _diffLines(
    List<String> a,
    List<String> b,
  ) {
    // Strip common prefix/suffix first to keep DP tiny even on 3000-line files!
    var prefix = 0;
    while (prefix < a.length && prefix < b.length && a[prefix] == b[prefix]) {
      prefix++;
    }
    var aEnd = a.length;
    var bEnd = b.length;
    while (aEnd > prefix && bEnd > prefix && a[aEnd - 1] == b[bEnd - 1]) {
      aEnd--;
      bEnd--;
    }

    final out = <DiffHunkLine>[
      for (var i = 0; i < prefix; i++)
        DiffHunkLine(op: 0, text: a[i], oldLine: i + 1, newLine: i + 1),
    ];

    final midA = a.sublist(prefix, aEnd);
    final midB = b.sublist(prefix, bEnd);

    // Guard against huge quadratic DP on massive whole-file rewrites (>700 changed lines).
    if (midA.length * midB.length > 490000) {
      for (var i = 0; i < midA.length; i++) {
        out.add(DiffHunkLine(op: -1, text: midA[i], oldLine: prefix + i + 1));
      }
      for (var j = 0; j < midB.length; j++) {
        out.add(DiffHunkLine(op: 1, text: midB[j], newLine: prefix + j + 1));
      }
    } else {
      final n = midA.length;
      final m = midB.length;
      final dp = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
      for (var i = n - 1; i >= 0; i--) {
        for (var j = m - 1; j >= 0; j--) {
          if (midA[i] == midB[j]) {
            dp[i][j] = dp[i + 1][j + 1] + 1;
          } else {
            dp[i][j] = dp[i + 1][j] >= dp[i][j + 1]
                ? dp[i + 1][j]
                : dp[i][j + 1];
          }
        }
      }
      var i = 0;
      var j = 0;
      while (i < n || j < m) {
        if (i < n && j < m && midA[i] == midB[j]) {
          out.add(
            DiffHunkLine(
              op: 0,
              text: midA[i],
              oldLine: prefix + i + 1,
              newLine: prefix + j + 1,
            ),
          );
          i++;
          j++;
        } else if (i < n && (j == m || dp[i + 1][j] >= dp[i][j + 1])) {
          out.add(DiffHunkLine(op: -1, text: midA[i], oldLine: prefix + i + 1));
          i++;
        } else {
          out.add(DiffHunkLine(op: 1, text: midB[j], newLine: prefix + j + 1));
          j++;
        }
      }
    }

    final suffixCount = a.length - aEnd;
    for (var s = 0; s < suffixCount; s++) {
      out.add(
        DiffHunkLine(
          op: 0,
          text: a[aEnd + s],
          oldLine: aEnd + s + 1,
          newLine: bEnd + s + 1,
        ),
      );
    }
    return out;
  }
}

import 'package:flutter/foundation.dart';
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/diff_hunk_service.dart'
    as hunk_svc;

enum DiffType { added, removed, modified }

class DiffMarker {
  final int line;
  final DiffType type;

  DiffMarker({required this.line, required this.type});
}

class DiffHunk {
  final int index; // Index of the diff block in the diffs list
  final DiffType type;
  final String text;
  final int startLine; // 0-indexed line in currentText
  final int endLine;   // 0-indexed line in currentText

  DiffHunk({
    required this.index,
    required this.type,
    required this.text,
    required this.startLine,
    required this.endLine,
  });
}

class DiffService {
  Future<List<DiffMarker>> calculateDiff(String original, String current) async {
    if (original == current) return [];

    if (QuantumCoreBridge.instance.isAvailable) {
      final rust = await QuantumCoreBridge.instance.diff(
        original: original,
        current: current,
      );
      if (rust != null && rust.ok) {
        return [
          for (final m in rust.markers)
            DiffMarker(
              line: m.line,
              type: switch (m.kind) {
                'added' => DiffType.added,
                'removed' => DiffType.removed,
                _ => DiffType.modified,
              },
            ),
        ];
      }
    }

    // Large files should be processed in an isolate to keep UI smooth
    if (original.length > 10000 || current.length > 10000) {
      return compute(_calculateDiffStatic, _DiffInput(original, current));
    }
    return _calculateDiffStatic(_DiffInput(original, current));
  }

  static List<DiffMarker> _calculateDiffStatic(_DiffInput input) {
    final rust = QuantumCoreBridge.instance.lineDiffSync(
      original: input.original,
      current: input.current,
    );
    final markers = <DiffMarker>[];
    if (rust != null && rust.ok) {
      int currentLine = 0;
      for (final d in rust.lines) {
        if (d.op == 0) {
          currentLine++;
        } else if (d.op == 1) {
          markers.add(DiffMarker(line: currentLine, type: DiffType.added));
          currentLine++;
        } else if (d.op == -1) {
          markers.add(DiffMarker(line: currentLine, type: DiffType.removed));
        }
      }
    } else {
      final hunks = hunk_svc.DiffHunkService.computeHunks(
        input.original,
        input.current,
        contextLines: 0,
      );
      for (final h in hunks) {
        final hasAdd = h.addedCount > 0;
        final hasDel = h.removedCount > 0;
        if (hasAdd && hasDel) {
          for (var ln = h.newStart; ln < h.newEnd; ln++) {
            markers.add(DiffMarker(line: ln, type: DiffType.modified));
          }
        } else if (hasAdd) {
          for (var ln = h.newStart; ln < h.newEnd; ln++) {
            markers.add(DiffMarker(line: ln, type: DiffType.added));
          }
        } else if (hasDel) {
          markers.add(DiffMarker(line: h.newStart, type: DiffType.removed));
        }
      }
    }

    final Map<int, DiffMarker> uniqueMarkers = {};
    for (final marker in markers) {
      if (!uniqueMarkers.containsKey(marker.line) ||
          (marker.type == DiffType.added &&
              uniqueMarkers[marker.line]!.type != DiffType.added)) {
        uniqueMarkers[marker.line] = marker;
      }
    }

    return uniqueMarkers.values.toList();
  }

  static Future<List<DiffHunk>> calculateHunksAsync(
    String original,
    String current,
  ) async {
    if (original == current) return const [];
    if (QuantumCoreBridge.instance.isAvailable) {
      final rust = await QuantumCoreBridge.instance.diff(
        original: original,
        current: current,
      );
      if (rust != null && rust.ok) {
        return [
          for (final h in rust.hunks)
            DiffHunk(
              index: h.index,
              type: switch (h.kind) {
                'added' => DiffType.added,
                'removed' => DiffType.removed,
                _ => DiffType.modified,
              },
              text: h.text,
              startLine: h.startLine,
              endLine: h.endLine,
            ),
        ];
      }
    }
    if (original.length > 10000 || current.length > 10000) {
      return compute(_calculateHunksStatic, _DiffInput(original, current));
    }
    return calculateHunks(original, current);
  }

  static List<DiffHunk> _calculateHunksStatic(_DiffInput input) =>
      calculateHunks(input.original, input.current);

  static List<DiffHunk> calculateHunks(String original, String current) {
    if (original == current) return [];
    final computed = hunk_svc.DiffHunkService.computeHunks(
      original,
      current,
      contextLines: 0,
    );
    return [
      for (final h in computed)
        DiffHunk(
          index: h.index,
          type: h.addedCount > 0 && h.removedCount > 0
              ? DiffType.modified
              : (h.addedCount > 0 ? DiffType.added : DiffType.removed),
          text: h.lines
              .where((l) => h.addedCount > 0 ? l.op == 1 : l.op == -1)
              .map((l) => l.text)
              .join('\n'),
          startLine: h.newStart,
          endLine: h.newEnd > h.newStart ? h.newEnd - 1 : h.newStart,
        ),
    ];
  }
}

class _DiffInput {
  final String original;
  final String current;
  _DiffInput(this.original, this.current);
}


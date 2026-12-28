import 'dart:convert';
import 'dart:typed_data';

import 'package:quantum_core_ffi/quantum_core_ffi.dart';

/// Packed dirty-row snapshot exported by the native Rust `VtGrid` (`vt_grid.rs`).
class RustDirtyGridFrame {
  const RustDirtyGridFrame({
    required this.cursorRow,
    required this.cursorCol,
    required this.dirtyRowCount,
    required this.rawWords,
  });

  final int cursorRow;
  final int cursorCol;
  final int dirtyRowCount;

  /// Layout:
  /// `[cursor_row, cursor_col, dirty_count, (row_idx, cols, ch, fg, bg, flags, ...)*]`
  final Uint32List rawWords;

  /// Iterates modified rows directly over [rawWords] with zero per-cell Dart allocations.
  void forEachDirtyRow(
    void Function(int rowIdx, int cols, int cellOffsetWords) visit,
  ) {
    final total = rawWords.length;
    var i = 3;
    for (var r = 0; r < dirtyRowCount && i + 2 <= total; r++) {
      final rowIdx = rawWords[i++];
      final cols = rawWords[i++];
      final next = i + cols * 4;
      if (next > total) return;
      visit(rowIdx, cols, i);
      i = next;
    }
  }
}

/// Optional Rust-backed terminal screen grid adapter for `conduit_vt`.
///
/// Always call [dispose] when closing the terminal tab to release the native grid.
class RustTerminalGrid {
  RustTerminalGrid._(this._gridId);

  int? _gridId;

  bool get isDisposed => _gridId == null;

  /// Returns `null` if the native `libquantum_core` library is unavailable.
  static RustTerminalGrid? tryCreate({int rows = 24, int cols = 80}) {
    if (!QuantumCoreBridge.instance.isAvailable) return null;
    final id = QuantumCoreBridge.instance.vtGridCreate(rows: rows, cols: cols);
    return id != null ? RustTerminalGrid._(id) : null;
  }

  void writeString(String text) {
    final id = _gridId;
    if (id == null || text.isEmpty) return;
    QuantumCoreBridge.instance.vtGridWrite(
      id,
      Uint8List.fromList(utf8.encode(text)),
    );
  }

  void writeBytes(Uint8List bytes) {
    final id = _gridId;
    if (id == null || bytes.isEmpty) return;
    QuantumCoreBridge.instance.vtGridWrite(id, bytes);
  }

  void resize({required int rows, required int cols}) {
    final id = _gridId;
    if (id == null) return;
    QuantumCoreBridge.instance.vtGridResize(id, rows: rows, cols: cols);
  }

  RustDirtyGridFrame? takeDirtyFrame() {
    final id = _gridId;
    if (id == null) return null;
    final words = QuantumCoreBridge.instance.vtGridTakeDirtyPacked(id);
    if (words == null || words.length < 3) return null;
    return RustDirtyGridFrame(
      cursorRow: words[0],
      cursorCol: words[1],
      dirtyRowCount: words[2],
      rawWords: words,
    );
  }

  String snapshotText() {
    final id = _gridId;
    if (id == null) return '';
    return QuantumCoreBridge.instance.vtGridSnapshotText(id) ?? '';
  }

  int get scrollbackLen {
    final id = _gridId;
    if (id == null) return 0;
    return QuantumCoreBridge.instance.vtGridScrollbackLen(id);
  }

  bool get isAltScreen {
    final id = _gridId;
    if (id == null) return false;
    return QuantumCoreBridge.instance.vtGridIsAltScreen(id);
  }

  void dispose() {
    final id = _gridId;
    if (id == null) return;
    _gridId = null;
    QuantumCoreBridge.instance.vtGridFree(id);
  }
}

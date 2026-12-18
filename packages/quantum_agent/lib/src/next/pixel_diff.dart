/// Pixel-level before/after screenshot comparison. Lets the agent verify that
/// a UI change actually changed what it was meant to (and nothing else)
/// without relying on a vision model or its safety filters.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

class PixelDiffResult {
  const PixelDiffResult({
    required this.width,
    required this.height,
    required this.changedPixels,
    required this.sizeMismatch,
    required this.gridPercent,
    required this.diffPng,
    this.bbox,
    this.originalSize,
  });

  final int width;
  final int height;
  final int changedPixels;
  final bool sizeMismatch;
  final String? originalSize;

  /// `[x0, y0, x1, y1]` of all changed pixels, or null when identical.
  final List<int>? bbox;

  /// Changed-pixel percentage per cell of a 3×3 grid, row-major.
  final List<double> gridPercent;

  /// PNG of the "before" image dimmed with changes highlighted in red.
  final Uint8List diffPng;

  int get totalPixels => width * height;

  double get changedPercent =>
      totalPixels == 0 ? 0 : changedPixels * 100 / totalPixels;

  bool get identical => changedPixels == 0;

  String report({String beforeLabel = 'before', String afterLabel = 'after'}) {
    final b = StringBuffer()
      ..writeln('Pixel diff: $beforeLabel → $afterLabel (${width}x$height)');
    if (sizeMismatch) {
      b.writeln('⚠ Image sizes differed ($originalSize) — "after" was resized to match.');
    }
    if (identical) {
      b.writeln('Result: IDENTICAL — 0 pixels changed.');
      return b.toString().trimRight();
    }
    b.writeln('Changed: $changedPixels px (${changedPercent.toStringAsFixed(2)}%)');
    if (bbox != null) {
      b.writeln('Changed region bbox: x ${bbox![0]}..${bbox![2]}, y ${bbox![1]}..${bbox![3]}');
    }
    const names = [
      'top-left', 'top-center', 'top-right',
      'middle-left', 'center', 'middle-right',
      'bottom-left', 'bottom-center', 'bottom-right',
    ];
    b.writeln('Change by area:');
    for (var i = 0; i < 9; i++) {
      if (gridPercent[i] >= 0.05) {
        b.writeln('- ${names[i]}: ${gridPercent[i].toStringAsFixed(1)}%');
      }
    }
    final verdict = changedPercent < 0.5
        ? 'minor change'
        : changedPercent < 10
        ? 'localised change'
        : changedPercent < 40
        ? 'large change'
        : 'near-total redesign / possible layout break';
    b.writeln('Verdict: $verdict');
    return b.toString().trimRight();
  }
}

class PixelDiff {
  const PixelDiff._();

  /// Compares two encoded images (PNG/JPEG/WebP-decodable by `package:image`).
  /// [threshold] is the per-channel tolerance (0–255) below which a pixel is
  /// considered unchanged (absorbs anti-aliasing / compression noise).
  static PixelDiffResult compare(
    Uint8List before,
    Uint8List after, {
    int threshold = 24,
  }) {
    final a = img.decodeImage(before);
    var b = img.decodeImage(after);
    if (a == null) throw const FormatException('"before" is not a decodable image.');
    if (b == null) throw const FormatException('"after" is not a decodable image.');

    var mismatch = false;
    String? original;
    if (b.width != a.width || b.height != a.height) {
      mismatch = true;
      original = '${a.width}x${a.height} vs ${b.width}x${b.height}';
      b = img.copyResize(b, width: a.width, height: a.height);
    }

    final w = a.width;
    final h = a.height;
    final out = img.Image(width: w, height: h);
    final cells = List<int>.filled(9, 0);
    final cellTotals = List<int>.filled(9, 0);
    var changed = 0;
    var minX = w, minY = h, maxX = -1, maxY = -1;

    for (var y = 0; y < h; y++) {
      final gy = math.min(2, y * 3 ~/ h);
      for (var x = 0; x < w; x++) {
        final gx = math.min(2, x * 3 ~/ w);
        final cell = gy * 3 + gx;
        cellTotals[cell]++;
        final pa = a.getPixel(x, y);
        final pb = b.getPixel(x, y);
        final d = math.max(
          (pa.r - pb.r).abs(),
          math.max((pa.g - pb.g).abs(), (pa.b - pb.b).abs()),
        );
        if (d > threshold) {
          changed++;
          cells[cell]++;
          if (x < minX) minX = x;
          if (y < minY) minY = y;
          if (x > maxX) maxX = x;
          if (y > maxY) maxY = y;
          out.setPixelRgba(x, y, 255, 40, 40, 255);
        } else {
          out.setPixelRgba(
            x,
            y,
            (pa.r * 0.35).round(),
            (pa.g * 0.35).round(),
            (pa.b * 0.35).round(),
            255,
          );
        }
      }
    }

    return PixelDiffResult(
      width: w,
      height: h,
      changedPixels: changed,
      sizeMismatch: mismatch,
      originalSize: original,
      bbox: changed == 0 ? null : [minX, minY, maxX, maxY],
      gridPercent: [
        for (var i = 0; i < 9; i++)
          cellTotals[i] == 0 ? 0.0 : cells[i] * 100 / cellTotals[i],
      ],
      diffPng: Uint8List.fromList(img.encodePng(out)),
    );
  }
}

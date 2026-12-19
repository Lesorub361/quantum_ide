import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

class GeneratedAssetItem {
  const GeneratedAssetItem({
    required this.relativePath,
    required this.width,
    required this.height,
    required this.bytes,
  });

  final String relativePath;
  final int width;
  final int height;
  final int bytes;
}

class IconGenerationResult {
  const IconGenerationResult({
    required this.generated,
    required this.summary,
  });

  final List<GeneratedAssetItem> generated;
  final String summary;
}

class ImageOptimizeItem {
  const ImageOptimizeItem({
    required this.relativePath,
    required this.beforeBytes,
    required this.afterBytes,
    required this.resized,
  });

  final String relativePath;
  final int beforeBytes;
  final int afterBytes;
  final bool resized;

  int get savedBytes => beforeBytes - afterBytes;
}

class ImageOptimizeResult {
  const ImageOptimizeResult({
    required this.items,
    required this.totalBeforeBytes,
    required this.totalAfterBytes,
    required this.dryRun,
  });

  final List<ImageOptimizeItem> items;
  final int totalBeforeBytes;
  final int totalAfterBytes;
  final bool dryRun;

  int get totalSavedBytes => totalBeforeBytes - totalAfterBytes;
}

class PaletteSwatch {
  const PaletteSwatch({
    required this.hex,
    required this.r,
    required this.g,
    required this.b,
    required this.ratio,
  });

  final String hex;
  final int r;
  final int g;
  final int b;
  final double ratio;

  String get flutterLiteral => 'Color(0xFF${hex.replaceFirst('#', '').toUpperCase()})';
  String cssVar(int index) => '--color-$index: $hex;';
}

/// Offline image studio powered purely by `package:image` (zero external tools).
class AssetStudioService {
  static const _skipDirs = <String>{
    '.git',
    'build',
    '.gradle',
    'node_modules',
    '.dart_tool',
    '.quantum',
    'target',
    '__pycache__',
  };

  static img.Image _cropSquare(img.Image src) {
    if (src.width == src.height) return src;
    final side = math.min(src.width, src.height);
    final x = (src.width - side) ~/ 2;
    final y = (src.height - side) ~/ 2;
    return img.copyCrop(src, x: x, y: y, width: side, height: side);
  }

  static Future<IconGenerationResult> generateAppIcons({
    required String sourceImagePath,
    required String workspacePath,
    bool androidMipmaps = true,
    bool webFavicons = true,
  }) async {
    final sourceFile = File(sourceImagePath);
    if (!await sourceFile.exists()) {
      throw FileSystemException('Source image not found', sourceImagePath);
    }
    final rawBytes = await sourceFile.readAsBytes();
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) {
      throw FormatException('Unsupported or corrupted image: $sourceImagePath');
    }
    final square = _cropSquare(decoded);
    final generated = <GeneratedAssetItem>[];

    Future<void> writePng(String relPath, img.Image image) async {
      final fullPath = p.join(workspacePath, relPath);
      final outFile = File(fullPath);
      await outFile.parent.create(recursive: true);
      final encoded = img.encodePng(image, level: 6);
      await outFile.writeAsBytes(encoded);
      generated.add(
        GeneratedAssetItem(
          relativePath: relPath.replaceAll('\\', '/'),
          width: image.width,
          height: image.height,
          bytes: encoded.length,
        ),
      );
    }

    if (androidMipmaps) {
      String resRel = p.join('assets', 'generated_icons', 'android', 'res');
      if (await Directory(p.join(workspacePath, 'android', 'app', 'src', 'main', 'res')).exists()) {
        resRel = p.join('android', 'app', 'src', 'main', 'res');
      } else if (await Directory(p.join(workspacePath, '.quantum_android_apk', 'app', 'src', 'main', 'res')).exists()) {
        resRel = p.join('.quantum_android_apk', 'app', 'src', 'main', 'res');
      }

      const mipmaps = <({String dir, int size})>[
        (dir: 'mipmap-mdpi', size: 48),
        (dir: 'mipmap-hdpi', size: 72),
        (dir: 'mipmap-xhdpi', size: 96),
        (dir: 'mipmap-xxhdpi', size: 144),
        (dir: 'mipmap-xxxhdpi', size: 192),
      ];
      for (final m in mipmaps) {
        final resized = img.copyResize(
          square,
          width: m.size,
          height: m.size,
          interpolation: img.Interpolation.average,
        );
        await writePng(p.join(resRel, m.dir, 'ic_launcher.png'), resized);
      }
      final fg = img.copyResize(
        square,
        width: 432,
        height: 432,
        interpolation: img.Interpolation.average,
      );
      await writePng(
        p.join(resRel, 'mipmap-xxxhdpi', 'ic_launcher_foreground.png'),
        fg,
      );
      final store = img.copyResize(
        square,
        width: 512,
        height: 512,
        interpolation: img.Interpolation.average,
      );
      await writePng(p.join('assets', 'generated_icons', 'playstore-512.png'), store);
    }

    if (webFavicons) {
      final webRel = p.join('assets', 'generated_icons', 'web');
      for (final entry in const <({String name, int size})>[
        (name: 'favicon-32.png', size: 32),
        (name: 'favicon-192.png', size: 192),
        (name: 'apple-touch-icon.png', size: 180),
      ]) {
        final resized = img.copyResize(
          square,
          width: entry.size,
          height: entry.size,
          interpolation: img.Interpolation.average,
        );
        await writePng(p.join(webRel, entry.name), resized);
      }

      final og = img.Image(width: 1200, height: 630);
      img.fill(og, color: img.ColorRgba8(15, 23, 42, 255));
      final centered = img.copyResize(
        square,
        width: 420,
        height: 420,
        interpolation: img.Interpolation.average,
      );
      img.compositeImage(
        og,
        centered,
        dstX: (1200 - 420) ~/ 2,
        dstY: (630 - 420) ~/ 2,
      );
      await writePng(p.join(webRel, 'og-image.png'), og);
    }

    final totalKb =
        (generated.fold<int>(0, (s, e) => s + e.bytes) / 1024).toStringAsFixed(1);
    return IconGenerationResult(
      generated: generated,
      summary: 'Сгенерировано ${generated.length} файлов ($totalKb КБ)',
    );
  }

  static Future<ImageOptimizeResult> optimizeWorkspaceImages({
    required String workspacePath,
    int jpegQuality = 82,
    int maxDimension = 1920,
    bool dryRun = false,
  }) async {
    final root = Directory(workspacePath);
    if (!await root.exists()) {
      return ImageOptimizeResult(
        items: const [],
        totalBeforeBytes: 0,
        totalAfterBytes: 0,
        dryRun: dryRun,
      );
    }
    final items = <ImageOptimizeItem>[];
    var totalBefore = 0;
    var totalAfter = 0;

    Future<void> walk(Directory dir) async {
      await for (final entity in dir.list(followLinks: false)) {
        final base = p.basename(entity.path);
        if (entity is Directory) {
          if (_skipDirs.contains(base)) continue;
          await walk(entity);
        } else if (entity is File) {
          final ext = p.extension(base).toLowerCase();
          if (ext != '.png' && ext != '.jpg' && ext != '.jpeg') continue;
          try {
            final origBytes = await entity.readAsBytes();
            if (origBytes.length < 4096) continue;
            final decoded = img.decodeImage(origBytes);
            if (decoded == null) continue;
            var working = decoded;
            var resized = false;
            if (working.width > maxDimension || working.height > maxDimension) {
              resized = true;
              if (working.width >= working.height) {
                working = img.copyResize(
                  working,
                  width: maxDimension,
                  interpolation: img.Interpolation.average,
                );
              } else {
                working = img.copyResize(
                  working,
                  height: maxDimension,
                  interpolation: img.Interpolation.average,
                );
              }
            }
            final newBytes = ext == '.png'
                ? img.encodePng(working, level: 6)
                : img.encodeJpg(working, quality: jpegQuality.clamp(40, 98));
            if (newBytes.length < origBytes.length) {
              if (!dryRun) {
                await entity.writeAsBytes(newBytes);
              }
              final rel = p.relative(entity.path, from: workspacePath).replaceAll('\\', '/');
              items.add(
                ImageOptimizeItem(
                  relativePath: rel,
                  beforeBytes: origBytes.length,
                  afterBytes: newBytes.length,
                  resized: resized,
                ),
              );
              totalBefore += origBytes.length;
              totalAfter += newBytes.length;
            }
          } catch (_) {}
        }
      }
    }

    await walk(root);
    items.sort((a, b) => b.savedBytes.compareTo(a.savedBytes));
    return ImageOptimizeResult(
      items: items,
      totalBeforeBytes: totalBefore,
      totalAfterBytes: totalAfter,
      dryRun: dryRun,
    );
  }

  static Future<List<PaletteSwatch>> extractColorPalette({
    required String imagePath,
    int maxColors = 6,
  }) async {
    final file = File(imagePath);
    if (!await file.exists()) {
      throw FileSystemException('Image not found', imagePath);
    }
    final bytes = await file.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw FormatException('Cannot decode image: $imagePath');
    }
    final thumb = img.copyResize(
      decoded,
      width: 48,
      height: 48,
      interpolation: img.Interpolation.average,
    );
    final counts = <int, int>{};
    var totalPixels = 0;
    for (var y = 0; y < thumb.height; y++) {
      for (var x = 0; x < thumb.width; x++) {
        final px = thumb.getPixel(x, y);
        if (px.a.toInt() < 128) continue;
        final r = px.r.toInt() & 0xF8;
        final g = px.g.toInt() & 0xF8;
        final b = px.b.toInt() & 0xF8;
        final key = (r << 16) | (g << 8) | b;
        counts[key] = (counts[key] ?? 0) + 1;
        totalPixels++;
      }
    }
    if (totalPixels == 0) return const [];

    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final swatches = <PaletteSwatch>[];
    for (final entry in sorted) {
      final r = (entry.key >> 16) & 0xFF;
      final g = (entry.key >> 8) & 0xFF;
      final b = entry.key & 0xFF;
      var tooClose = false;
      for (final existing in swatches) {
        final dr = r - existing.r;
        final dg = g - existing.g;
        final db = b - existing.b;
        if (math.sqrt(dr * dr + dg * dg + db * db) < 36) {
          tooClose = true;
          break;
        }
      }
      if (tooClose) continue;
      final hex =
          '#${r.toRadixString(16).padLeft(2, '0')}${g.toRadixString(16).padLeft(2, '0')}${b.toRadixString(16).padLeft(2, '0')}'
              .toUpperCase();
      swatches.add(
        PaletteSwatch(
          hex: hex,
          r: r,
          g: g,
          b: b,
          ratio: entry.value / totalPixels,
        ),
      );
      if (swatches.length >= maxColors) break;
    }
    return swatches;
  }
}

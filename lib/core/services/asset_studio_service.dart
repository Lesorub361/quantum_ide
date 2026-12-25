import 'dart:io';

import 'package:quantum_core_ffi/quantum_core_ffi.dart';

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

  String get flutterLiteral =>
      'Color(0xFF${hex.replaceFirst('#', '').toUpperCase()})';
  String cssVar(int index) => '--color-$index: $hex;';
}

/// Offline image studio powered by native Rust `quantum_core` (`image` crate).
class AssetStudioService {
  static Future<IconGenerationResult> generateAppIcons({
    required String sourceImagePath,
    required String workspacePath,
    bool androidMipmaps = true,
    bool webFavicons = true,
  }) async {
    if (!await File(sourceImagePath).exists()) {
      throw FileSystemException('Source image not found', sourceImagePath);
    }
    final res = await QuantumCoreBridge.instance.imageGenerateIcons(
      sourceImagePath: sourceImagePath,
      workspacePath: workspacePath,
      androidMipmaps: androidMipmaps,
      webFavicons: webFavicons,
    );
    if (res == null) {
      throw UnsupportedError('Native Rust image engine is unavailable on this platform');
    }
    if (!res.ok) {
      throw FormatException(res.error ?? 'Icon generation failed');
    }
    return IconGenerationResult(
      generated: [
        for (final g in res.generated)
          GeneratedAssetItem(
            relativePath: g.relativePath,
            width: g.width,
            height: g.height,
            bytes: g.bytes,
          ),
      ],
      summary: res.summary,
    );
  }

  static Future<ImageOptimizeResult> optimizeWorkspaceImages({
    required String workspacePath,
    int jpegQuality = 82,
    int maxDimension = 1920,
    bool dryRun = false,
  }) async {
    final res = await QuantumCoreBridge.instance.imageOptimizeDir(
      workspacePath: workspacePath,
      jpegQuality: jpegQuality,
      maxDimension: maxDimension,
      dryRun: dryRun,
    );
    if (res == null || !res.ok) {
      return ImageOptimizeResult(
        items: const [],
        totalBeforeBytes: 0,
        totalAfterBytes: 0,
        dryRun: dryRun,
      );
    }
    return ImageOptimizeResult(
      items: [
        for (final it in res.items)
          ImageOptimizeItem(
            relativePath: it.relativePath,
            beforeBytes: it.beforeBytes,
            afterBytes: it.afterBytes,
            resized: it.resized,
          ),
      ],
      totalBeforeBytes: res.totalBeforeBytes,
      totalAfterBytes: res.totalAfterBytes,
      dryRun: res.dryRun,
    );
  }

  static Future<List<PaletteSwatch>> extractColorPalette({
    required String imagePath,
    int maxColors = 6,
  }) async {
    if (!await File(imagePath).exists()) {
      throw FileSystemException('Image not found', imagePath);
    }
    final res = await QuantumCoreBridge.instance.imagePalette(
      imagePath: imagePath,
      maxColors: maxColors,
    );
    if (res == null) {
      throw UnsupportedError('Native Rust image engine is unavailable on this platform');
    }
    if (!res.ok) {
      throw FormatException(res.error ?? 'Cannot decode image: $imagePath');
    }
    return [
      for (final s in res.swatches)
        PaletteSwatch(hex: s.hex, r: s.r, g: s.g, b: s.b, ratio: s.ratio),
    ];
  }
}

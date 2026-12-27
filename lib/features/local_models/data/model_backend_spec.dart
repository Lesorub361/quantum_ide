import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;

/// Runtime backend that executes a local model inside Quantum IDE.
/// Modeled directly on Google AI Edge Gallery's `BackendSpec.kt`.
enum ModelRuntimeType {
  llamaCppGguf,
  liteRtLm,
  builtInSystemAi,
  liteRtEmbedding,
  imageDiffuser,
}

/// Hardware accelerator preference order.
enum ModelAccelerator {
  auto,
  gpu,
  cpu,
  npu;

  String get id => name;

  String get label => switch (this) {
        ModelAccelerator.auto => 'Auto (GPU → CPU)',
        ModelAccelerator.gpu => 'GPU (OpenCL/Vulkan)',
        ModelAccelerator.cpu => 'CPU',
        ModelAccelerator.npu => 'NPU',
      };

  static ModelAccelerator fromString(String? raw) {
    final norm = raw?.trim().toLowerCase() ?? 'auto';
    return ModelAccelerator.values.firstWhere(
      (e) => e.name == norm,
      orElse: () => ModelAccelerator.auto,
    );
  }
}

/// Feature flags advertised by a model entry (aligned with `1_0_25.json`).
enum ModelCapability {
  vision,
  audio,
  thinking,
  toolCalling,
  speculativeDecoding,
  embedding;

  String get label => switch (this) {
        ModelCapability.vision => 'Vision',
        ModelCapability.audio => 'Audio',
        ModelCapability.thinking => 'Thinking',
        ModelCapability.toolCalling => 'Tools',
        ModelCapability.speculativeDecoding => 'MTP',
        ModelCapability.embedding => 'RAG',
      };
}

/// Hardware compatibility verdict compared against the device's real RAM.
enum DeviceRamCompatibility {
  optimal,
  tight,
  insufficient,
}

/// Clean descriptor for an updatable model artifact on Hugging Face.
class ModelUpdateSpec {
  const ModelUpdateSpec({
    required this.commitHash,
    required this.downloadUrl,
    required this.fileSizeBytes,
    this.notes,
  });

  final String commitHash;
  final String downloadUrl;
  final int fileSizeBytes;
  final String? notes;
}

/// Unified runtime & hardware specification for a local model.
class ModelBackendSpec {
  const ModelBackendSpec({
    required this.engineType,
    this.accelerators = const [ModelAccelerator.cpu],
    this.visionAccelerator,
    this.audioAccelerator,
    this.minDeviceRamGb = 4,
    this.capabilities = const [],
    this.defaultTemperature = 0.7,
    this.defaultTopK = 40,
    this.defaultTopP = 0.95,
    this.defaultMaxContextLength = 4096,
    this.defaultMaxOutputTokens = 2048,
    this.commitHash,
    this.update,
  });

  final ModelRuntimeType engineType;
  final List<ModelAccelerator> accelerators;
  final ModelAccelerator? visionAccelerator;
  final ModelAccelerator? audioAccelerator;
  final int minDeviceRamGb;
  final List<ModelCapability> capabilities;
  final double defaultTemperature;
  final int defaultTopK;
  final double defaultTopP;
  final int defaultMaxContextLength;
  final int defaultMaxOutputTokens;
  final String? commitHash;
  final ModelUpdateSpec? update;

  ModelAccelerator get defaultAccelerator =>
      accelerators.isNotEmpty ? accelerators.first : ModelAccelerator.cpu;

  bool get supportsGpu =>
      accelerators.contains(ModelAccelerator.gpu) ||
      accelerators.contains(ModelAccelerator.auto);

  bool hasCapability(ModelCapability cap) => capabilities.contains(cap);
  bool get supportsThinking => hasCapability(ModelCapability.thinking);
  bool get supportsMtp => hasCapability(ModelCapability.speculativeDecoding);
  bool get supportsVision => hasCapability(ModelCapability.vision);
  bool get supportsAudio => hasCapability(ModelCapability.audio);
  bool get supportsTools => hasCapability(ModelCapability.toolCalling);
  bool get isEmbedding => hasCapability(ModelCapability.embedding);

  /// Evaluates RAM compatibility against actual device memory (e.g. 5.5 GB on begonia).
  DeviceRamCompatibility evaluateRam(double deviceRamGb) {
    if (deviceRamGb <= 0.5 || minDeviceRamGb <= 0) {
      return DeviceRamCompatibility.optimal;
    }
    // Allow small kernel-reserved margin (e.g. 5.5 GB physical reported on "6 GB" phones).
    final effectiveGb = deviceRamGb + 0.6;
    if (effectiveGb >= minDeviceRamGb) {
      return DeviceRamCompatibility.optimal;
    }
    if (effectiveGb >= minDeviceRamGb - 2.0) {
      return DeviceRamCompatibility.tight;
    }
    return DeviceRamCompatibility.insufficient;
  }

  /// Human-readable short RAM badge for cards.
  String compatibilityLabel(double deviceRamGb) {
    final verdict = evaluateRam(deviceRamGb);
    return switch (verdict) {
      DeviceRamCompatibility.optimal => 'Мин. $minDeviceRamGb ГБ',
      DeviceRamCompatibility.tight => 'Впритык ($minDeviceRamGb ГБ)',
      DeviceRamCompatibility.insufficient => 'Нужно $minDeviceRamGb+ ГБ',
    };
  }

  /// Checks whether an already-downloaded file differs from the newer [update] artifact.
  bool hasNewerArtifactOnDisk(String filePath) {
    final upd = update;
    if (kIsWeb || upd == null || upd.fileSizeBytes <= 0) return false;
    try {
      final f = File(filePath);
      if (!f.existsSync()) return false;
      final len = f.lengthSync();
      if (len <= 0) return false;
      final diffRatio = (len - upd.fileSizeBytes).abs() / upd.fileSizeBytes;
      return diffRatio > 0.01;
    } catch (_) {
      return false;
    }
  }
}

/// Safe Hugging Face URL builder/parser aligned with Edge Gallery's `HuggingFaceUrl.kt`.
class HuggingFaceUrl {
  const HuggingFaceUrl._();

  static String resolve({
    required String repoId,
    required String fileName,
    String revision = 'main',
  }) {
    final cleanRepo = repoId.trim().replaceAll(RegExp(r'^/+|/+$'), '');
    final cleanFile = fileName.trim().replaceFirst(RegExp(r'^/+'), '');
    final cleanRev = revision.trim().isEmpty ? 'main' : revision.trim();
    return 'https://huggingface.co/$cleanRepo/resolve/$cleanRev/$cleanFile';
  }

  /// Normalizes `blob/` URLs into direct download `resolve/` URLs.
  static String normalizeDirectUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.contains('huggingface.co/') && trimmed.contains('/blob/')) {
      return trimmed.replaceFirst('/blob/', '/resolve/');
    }
    if (trimmed.contains('github.com/') && trimmed.contains('/blob/')) {
      return trimmed
          .replaceFirst('https://github.com/', 'https://raw.githubusercontent.com/')
          .replaceFirst('/blob/', '/');
    }
    return trimmed;
  }

  /// Extracts `{repoId, revision, fileName}` when given a valid Hugging Face URL.
  static ({String repoId, String revision, String fileName})? parse(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.host.endsWith('huggingface.co')) return null;
    final segs = uri.pathSegments;
    if (segs.length < 5) return null;
    if (segs[2] != 'resolve' && segs[2] != 'blob') return null;
    return (
      repoId: '${segs[0]}/${segs[1]}',
      revision: segs[3],
      fileName: segs.sublist(4).join('/'),
    );
  }
}

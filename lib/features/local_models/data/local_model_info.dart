import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:quantum_ide/features/local_models/data/model_backend_spec.dart';

enum LocalModelType { chatGguf, uncensoredGguf, visionGguf, imageModel }

class LocalModelInfo {
  const LocalModelInfo({
    required this.id,
    required this.name,
    required this.filePath,
    required this.fileSizeBytes,
    required this.type,
    required this.quantization,
    this.downloadUrl,
    this.mmprojUrl,
    this.mmprojFileName,
    this.isClusterModel = false,
    this.description,
    this.isLoadedInRam = false,
    this.ramUsageMb = 0,
    this.contextSize = 4096,
    this.maxOutputTokens = 2048,
    this.threads = 4,
    this.gpuLayers = 0,
    this.kvCacheType = 'q8_0',
    this.useMmap = true,
    this.flashAttention = true,
    this.cpuMoe = false,
    this.preferredAccelerator = 'auto',
    this.visionAccelerator,
    this.audioAccelerator,
    this.temperature = 0.7,
    this.topK = 40,
    this.topP = 0.95,
    this.enableThinking = true,
    this.enableMtp = true,
    this.draftModelPath,
    this.draftTokens = 4,
    this.minDeviceRamGb = 0,
    this.capabilities = const [],
    this.commitHash,
    this.updateUrl,
    this.updateCommitHash,
    this.updateSizeBytes,
    this.updateInfo,
    this.steps = 20,
    this.cfgScale = 7.0,
    this.aspectRatio = '1:1',
    this.sampler = 'Euler A',
    this.negativePrompt = 'low quality, blurry, distorted, watermark',
    this.isDefault = false,
    required this.importedAt,
  });

  final String id;
  final String name;
  final String filePath;
  final int fileSizeBytes;
  final LocalModelType type;
  final String quantization;
  final String? downloadUrl;
  /// Optional multimodal vision projector GGUF (`--mmproj`) for Vision+Coding models.
  final String? mmprojUrl;
  final String? mmprojFileName;
  /// True for large 7B/14B/32B+ models best run on Linux or a multi-phone RPC cluster.
  final bool isClusterModel;
  final String? description;
  final bool isLoadedInRam;
  final double ramUsageMb;
  final int contextSize;
  final int maxOutputTokens;
  final int threads;
  final int gpuLayers;
  /// Quantized KV cache format: `'q8_0'` (2x RAM savings), `'q4_0'` (4x), or `'f16'`.
  final String kvCacheType;
  /// Hybrid RAM + Flash/SSD memory mapping (`mmap`) so large GGUFs stream without OOM.
  final bool useMmap;
  /// FlashAttention reduces memory usage for long 8K–32K contexts.
  final bool flashAttention;
  /// Offload sparse MoE expert tensors to CPU RAM/mmap (for 30B-A3B style models).
  final bool cpuMoe;

  // Edge Gallery-aligned backend & sampling specs
  /// `'auto'` (GPU -> CPU fallback), `'gpu'`, `'cpu'`, or `'npu'`.
  final String preferredAccelerator;
  final String? visionAccelerator;
  final String? audioAccelerator;
  final double temperature;
  final int topK;
  final double topP;
  final bool enableThinking;
  /// Multi-Token Prediction / speculative decoding hint for Gemma 4 MTP artifacts.
  final bool enableMtp;
  /// Optional local `.gguf` draft model path for Speculative Decoding in `llama.cpp`.
  final String? draftModelPath;
  /// Speculative draft lookahead tokens (`0` disables, `1..16` enables).
  final int draftTokens;
  /// Official minimum RAM requirement in GB (0 = unspecified).
  final int minDeviceRamGb;
  /// Capability tags (`vision`, `audio`, `thinking`, `toolCalling`, `speculativeDecoding`, `embedding`).
  final List<String> capabilities;
  final String? commitHash;
  final String? updateUrl;
  final String? updateCommitHash;
  final int? updateSizeBytes;
  final String? updateInfo;

  // Local Image Model parameters
  final int steps;
  final double cfgScale;
  final String aspectRatio;
  final String sampler;
  final String negativePrompt;

  final bool isDefault;
  final DateTime importedAt;

  bool get isLiteRtLm =>
      name.toLowerCase().endsWith('.litertlm') ||
      filePath.toLowerCase().endsWith('.litertlm');

  bool get isBuiltInAi =>
      id == 'preset_builtin_gemini_nano' || filePath.startsWith('builtin://');

  bool get isEmbeddingModel =>
      capabilities.contains('embedding') ||
      name.toLowerCase().contains('embeddinggemma');

  ModelBackendSpec get backendSpec {
    final runtime = isBuiltInAi
        ? ModelRuntimeType.builtInSystemAi
        : isEmbeddingModel
            ? ModelRuntimeType.liteRtEmbedding
            : isLiteRtLm
                ? ModelRuntimeType.liteRtLm
                : type == LocalModelType.imageModel
                    ? ModelRuntimeType.imageDiffuser
                    : ModelRuntimeType.llamaCppGguf;
    final parsedCaps = <ModelCapability>[
      for (final raw in capabilities)
        for (final c in ModelCapability.values)
          if (c.name == raw) c,
    ];
    final pref = ModelAccelerator.fromString(preferredAccelerator);
    final accels = switch (pref) {
      ModelAccelerator.cpu => const [ModelAccelerator.cpu],
      ModelAccelerator.gpu => const [ModelAccelerator.gpu, ModelAccelerator.cpu],
      ModelAccelerator.npu => const [ModelAccelerator.npu, ModelAccelerator.gpu, ModelAccelerator.cpu],
      ModelAccelerator.auto => const [ModelAccelerator.gpu, ModelAccelerator.cpu],
    };
    return ModelBackendSpec(
      engineType: runtime,
      accelerators: accels,
      visionAccelerator: visionAccelerator != null
          ? ModelAccelerator.fromString(visionAccelerator)
          : null,
      audioAccelerator: audioAccelerator != null
          ? ModelAccelerator.fromString(audioAccelerator)
          : null,
      minDeviceRamGb: minDeviceRamGb,
      capabilities: parsedCaps,
      defaultTemperature: temperature,
      defaultTopK: topK,
      defaultTopP: topP,
      defaultMaxContextLength: contextSize,
      defaultMaxOutputTokens: maxOutputTokens,
      commitHash: commitHash,
      update: (updateUrl != null && updateSizeBytes != null)
          ? ModelUpdateSpec(
              commitHash: updateCommitHash ?? 'main',
              downloadUrl: updateUrl!,
              fileSizeBytes: updateSizeBytes!,
              notes: updateInfo,
            )
          : null,
    );
  }

  bool get hasNewerArtifactAvailable =>
      !isBuiltInAi && isDownloaded && backendSpec.hasNewerArtifactOnDisk(effectiveFilePath);

  String get engineBadge => isBuiltInAi
      ? 'GEMINI NANO'
      : isEmbeddingModel
          ? 'LITERT RAG'
          : (isLiteRtLm ? 'LITERT-LM' : 'LLAMA.CPP');

  bool get supportsThinking =>
      capabilities.contains('thinking') ||
      (isLiteRtLm &&
          (name.toLowerCase().contains('gemma-4') ||
              name.toLowerCase().contains('deepseek') ||
              name.toLowerCase().contains('qwen3')));

  bool get supportsMtp => capabilities.contains('speculativeDecoding');

  bool get isVision =>
      type == LocalModelType.visionGguf ||
      (mmprojFileName != null && mmprojFileName!.isNotEmpty) ||
      name.toLowerCase().contains('-vl-') ||
      name.toLowerCase().contains('gemma-4');

  bool get isUncensored =>
      type == LocalModelType.uncensoredGguf ||
      name.toLowerCase().contains('heretic') ||
      name.toLowerCase().contains('abliterated') ||
      name.toLowerCase().contains('uncensored');

  static String defaultModelsDirectory() {
    if (kIsWeb) return '';
    if (Platform.isAndroid) return '/storage/emulated/0/Download';
    final home = Platform.environment['HOME'] ??
        Platform.environment['USERPROFILE'] ??
        '.';
    return '$home${Platform.pathSeparator}QuantumModels';
  }

  bool get isDownloaded {
    if (kIsWeb || isBuiltInAi) return false;
    try {
      final f = File(filePath);
      if (f.existsSync() && f.lengthSync() > 0) return true;
      final fallbackDir = defaultModelsDirectory();
      if (fallbackDir.isNotEmpty) {
        final dlFile = File('$fallbackDir${Platform.pathSeparator}$name');
        if (dlFile.existsSync() && dlFile.lengthSync() > 0) return true;
      }
    } catch (_) {}
    return false;
  }

  String get effectiveFilePath {
    if (kIsWeb) return filePath;
    try {
      final f = File(filePath);
      if (f.existsSync()) return filePath;
      final fallbackDir = defaultModelsDirectory();
      if (fallbackDir.isNotEmpty) {
        final dlFile = File('$fallbackDir${Platform.pathSeparator}$name');
        if (dlFile.existsSync()) return dlFile.path;
      }
    } catch (_) {}
    return filePath;
  }

  bool get hasMmproj =>
      mmprojUrl != null &&
      mmprojUrl!.isNotEmpty &&
      mmprojFileName != null &&
      mmprojFileName!.isNotEmpty;

  bool get isMmprojDownloaded => effectiveMmprojPath != null;

  bool get needsMmprojDownload => hasMmproj && !isMmprojDownloaded;

  /// Returns true when the main GGUF file at [overridePath] (or [effectiveFilePath])
  /// exists and matches at least 99% of [fileSizeBytes] (when known).
  bool isMainFileComplete([String? overridePath]) {
    if (kIsWeb) return false;
    try {
      final path = overridePath ?? effectiveFilePath;
      final f = File(path);
      if (!f.existsSync()) return false;
      final len = f.lengthSync();
      if (len <= 0) return false;
      if (fileSizeBytes > 0) {
        return len >= (fileSizeBytes * 0.99).floor();
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Resolves the paired multimodal vision projector `.gguf` on disk if downloaded.
  String? get effectiveMmprojPath {
    if (kIsWeb || mmprojFileName == null || mmprojFileName!.isEmpty) {
      return null;
    }
    try {
      final parent = File(effectiveFilePath).parent.path;
      final sibling = File('$parent${Platform.pathSeparator}$mmprojFileName');
      if (sibling.existsSync() && sibling.lengthSync() > 0) return sibling.path;
      final fallbackDir = defaultModelsDirectory();
      if (fallbackDir.isNotEmpty) {
        final dlFile =
            File('$fallbackDir${Platform.pathSeparator}$mmprojFileName');
        if (dlFile.existsSync() && dlFile.lengthSync() > 0) return dlFile.path;
      }
    } catch (_) {}
    return null;
  }

  String get formattedSize {
    if (fileSizeBytes >= 1024 * 1024 * 1024) {
      return '${(fileSizeBytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get formattedRamUsage {
    if (ramUsageMb >= 1024) {
      return '${(ramUsageMb / 1024).toStringAsFixed(2)} GB RAM';
    }
    return '${ramUsageMb.toStringAsFixed(0)} MB RAM';
  }

  LocalModelInfo copyWith({
    String? id,
    String? name,
    String? filePath,
    int? fileSizeBytes,
    LocalModelType? type,
    String? quantization,
    String? downloadUrl,
    String? mmprojUrl,
    String? mmprojFileName,
    bool? isClusterModel,
    String? description,
    bool? isLoadedInRam,
    double? ramUsageMb,
    int? contextSize,
    int? maxOutputTokens,
    int? threads,
    int? gpuLayers,
    String? kvCacheType,
    bool? useMmap,
    bool? flashAttention,
    bool? cpuMoe,
    String? preferredAccelerator,
    String? visionAccelerator,
    String? audioAccelerator,
    double? temperature,
    int? topK,
    double? topP,
    bool? enableThinking,
    bool? enableMtp,
    String? draftModelPath,
    bool clearDraftModel = false,
    int? draftTokens,
    int? minDeviceRamGb,
    List<String>? capabilities,
    String? commitHash,
    String? updateUrl,
    String? updateCommitHash,
    int? updateSizeBytes,
    String? updateInfo,
    int? steps,
    double? cfgScale,
    String? aspectRatio,
    String? sampler,
    String? negativePrompt,
    bool? isDefault,
    DateTime? importedAt,
  }) =>
      LocalModelInfo(
        id: id ?? this.id,
        name: name ?? this.name,
        filePath: filePath ?? this.filePath,
        fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
        type: type ?? this.type,
        quantization: quantization ?? this.quantization,
        downloadUrl: downloadUrl ?? this.downloadUrl,
        mmprojUrl: mmprojUrl ?? this.mmprojUrl,
        mmprojFileName: mmprojFileName ?? this.mmprojFileName,
        isClusterModel: isClusterModel ?? this.isClusterModel,
        description: description ?? this.description,
        isLoadedInRam: isLoadedInRam ?? this.isLoadedInRam,
        ramUsageMb: ramUsageMb ?? this.ramUsageMb,
        contextSize: contextSize ?? this.contextSize,
        maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,
        threads: threads ?? this.threads,
        gpuLayers: gpuLayers ?? this.gpuLayers,
        kvCacheType: kvCacheType ?? this.kvCacheType,
        useMmap: useMmap ?? this.useMmap,
        flashAttention: flashAttention ?? this.flashAttention,
        cpuMoe: cpuMoe ?? this.cpuMoe,
        preferredAccelerator: preferredAccelerator ?? this.preferredAccelerator,
        visionAccelerator: visionAccelerator ?? this.visionAccelerator,
        audioAccelerator: audioAccelerator ?? this.audioAccelerator,
        temperature: temperature ?? this.temperature,
        topK: topK ?? this.topK,
        topP: topP ?? this.topP,
        enableThinking: enableThinking ?? this.enableThinking,
        enableMtp: enableMtp ?? this.enableMtp,
        draftModelPath:
            clearDraftModel ? null : (draftModelPath ?? this.draftModelPath),
        draftTokens: draftTokens ?? this.draftTokens,
        minDeviceRamGb: minDeviceRamGb ?? this.minDeviceRamGb,
        capabilities: capabilities ?? this.capabilities,
        commitHash: commitHash ?? this.commitHash,
        updateUrl: updateUrl ?? this.updateUrl,
        updateCommitHash: updateCommitHash ?? this.updateCommitHash,
        updateSizeBytes: updateSizeBytes ?? this.updateSizeBytes,
        updateInfo: updateInfo ?? this.updateInfo,
        steps: steps ?? this.steps,
        cfgScale: cfgScale ?? this.cfgScale,
        aspectRatio: aspectRatio ?? this.aspectRatio,
        sampler: sampler ?? this.sampler,
        negativePrompt: negativePrompt ?? this.negativePrompt,
        isDefault: isDefault ?? this.isDefault,
        importedAt: importedAt ?? this.importedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'filePath': filePath,
        'fileSizeBytes': fileSizeBytes,
        'type': type.name,
        'quantization': quantization,
        'downloadUrl': downloadUrl,
        'mmprojUrl': mmprojUrl,
        'mmprojFileName': mmprojFileName,
        'isClusterModel': isClusterModel,
        'description': description,
        'isLoadedInRam': isLoadedInRam,
        'ramUsageMb': ramUsageMb,
        'contextSize': contextSize,
        'maxOutputTokens': maxOutputTokens,
        'threads': threads,
        'gpuLayers': gpuLayers,
        'kvCacheType': kvCacheType,
        'useMmap': useMmap,
        'flashAttention': flashAttention,
        'cpuMoe': cpuMoe,
        'preferredAccelerator': preferredAccelerator,
        'visionAccelerator': visionAccelerator,
        'audioAccelerator': audioAccelerator,
        'temperature': temperature,
        'topK': topK,
        'topP': topP,
        'enableThinking': enableThinking,
        'enableMtp': enableMtp,
        'draftModelPath': draftModelPath,
        'draftTokens': draftTokens,
        'minDeviceRamGb': minDeviceRamGb,
        'capabilities': capabilities,
        'commitHash': commitHash,
        'updateUrl': updateUrl,
        'updateCommitHash': updateCommitHash,
        'updateSizeBytes': updateSizeBytes,
        'updateInfo': updateInfo,
        'steps': steps,
        'cfgScale': cfgScale,
        'aspectRatio': aspectRatio,
        'sampler': sampler,
        'negativePrompt': negativePrompt,
        'isDefault': isDefault,
        'importedAt': importedAt.toIso8601String(),
      };

  factory LocalModelInfo.fromJson(Map<String, dynamic> json) => LocalModelInfo(
        id: json['id'] as String,
        name: json['name'] as String,
        filePath: json['filePath'] as String,
        fileSizeBytes: json['fileSizeBytes'] as int? ?? 0,
        type: LocalModelType.values.firstWhere(
          (e) => e.name == (json['type'] as String? ?? 'chatGguf'),
          orElse: () => LocalModelType.chatGguf,
        ),
        quantization: json['quantization'] as String? ?? 'Q4_K_M',
        downloadUrl: json['downloadUrl'] as String?,
        mmprojUrl: json['mmprojUrl'] as String?,
        mmprojFileName: json['mmprojFileName'] as String?,
        isClusterModel: json['isClusterModel'] as bool? ?? false,
        description: json['description'] as String?,
        isLoadedInRam: json['isLoadedInRam'] as bool? ?? false,
        ramUsageMb: (json['ramUsageMb'] as num?)?.toDouble() ?? 0.0,
        contextSize: json['contextSize'] as int? ?? 4096,
        maxOutputTokens: json['maxOutputTokens'] as int? ?? 2048,
        threads: json['threads'] as int? ?? 4,
        gpuLayers: json['gpuLayers'] as int? ?? 0,
        kvCacheType: json['kvCacheType'] as String? ?? 'q8_0',
        useMmap: json['useMmap'] as bool? ?? true,
        flashAttention: json['flashAttention'] as bool? ?? true,
        cpuMoe: json['cpuMoe'] as bool? ?? false,
        preferredAccelerator: json['preferredAccelerator'] as String? ?? 'auto',
        visionAccelerator: json['visionAccelerator'] as String?,
        audioAccelerator: json['audioAccelerator'] as String?,
        temperature: (json['temperature'] as num?)?.toDouble() ?? 0.7,
        topK: (json['topK'] as num?)?.toInt() ?? 40,
        topP: (json['topP'] as num?)?.toDouble() ?? 0.95,
        enableThinking: json['enableThinking'] as bool? ?? true,
        enableMtp: json['enableMtp'] as bool? ?? true,
        draftModelPath: json['draftModelPath'] as String?,
        draftTokens: (json['draftTokens'] as num?)?.toInt() ?? 4,
        minDeviceRamGb: (json['minDeviceRamGb'] as num?)?.toInt() ?? 0,
        capabilities: (json['capabilities'] as List?)
                ?.map((e) => e.toString())
                .toList(growable: false) ??
            const [],
        commitHash: json['commitHash'] as String?,
        updateUrl: json['updateUrl'] as String?,
        updateCommitHash: json['updateCommitHash'] as String?,
        updateSizeBytes: (json['updateSizeBytes'] as num?)?.toInt(),
        updateInfo: json['updateInfo'] as String?,
        steps: json['steps'] as int? ?? 20,
        cfgScale: (json['cfgScale'] as num?)?.toDouble() ?? 7.0,
        aspectRatio: json['aspectRatio'] as String? ?? '1:1',
        sampler: json['sampler'] as String? ?? 'Euler A',
        negativePrompt: json['negativePrompt'] as String? ??
            'low quality, blurry, distorted, watermark',
        isDefault: json['isDefault'] as bool? ?? false,
        importedAt: json['importedAt'] != null
            ? DateTime.tryParse(json['importedAt'] as String) ?? DateTime.now()
            : DateTime.now(),
      );
}

import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quantum_ide/core/services/notification_service.dart';
import 'package:quantum_ide/core/storage/prefs_provider.dart';
import 'package:quantum_ide/features/local_models/data/edge_ai_service.dart';
import 'package:quantum_ide/features/local_models/data/local_cluster_service.dart';
import 'package:quantum_ide/features/local_models/data/local_model_engine.dart';
import 'package:quantum_ide/features/local_models/data/local_model_info.dart';
import 'package:quantum_ide/features/local_models/data/model_backend_spec.dart';
import 'package:quantum_ide/features/local_models/data/parallel_downloader.dart';
import 'package:uuid/uuid.dart';

class LocalModelState {
  const LocalModelState({
    this.models = const [],
    this.activeModelId,
    this.isLoadingModel = false,
    this.loadingModelId,
    this.downloadProgress = const {},
    this.downloadingModelId,
    this.downloadStatus = const {},
    this.downloadThreads = 4,
    this.totalDeviceRamGb = 8.0,
    this.errorMessage,
  });

  final List<LocalModelInfo> models;
  final String? activeModelId;
  final bool isLoadingModel;
  final String? loadingModelId;
  final Map<String, double> downloadProgress;
  final String? downloadingModelId;
  final Map<String, String> downloadStatus;
  final int downloadThreads;
  final double totalDeviceRamGb;
  final String? errorMessage;

  bool isDownloading(String modelId) => downloadingModelId == modelId;
  double getProgress(String modelId) => downloadProgress[modelId] ?? 0.0;
  String? getStatus(String modelId) => downloadStatus[modelId];

  LocalModelInfo? get activeModel {
    if (activeModelId == null) {
      return models.where((m) => m.isLoadedInRam).firstOrNull ??
          models.where((m) => m.isDownloaded).firstOrNull ??
          models.firstOrNull;
    }
    return models.where((m) => m.id == activeModelId).firstOrNull;
  }

  double get totalAllocatedRamMb {
    var total = 0.0;
    for (final m in models) {
      if (m.isLoadedInRam) total += m.ramUsageMb;
    }
    return total;
  }

  LocalModelState copyWith({
    List<LocalModelInfo>? models,
    String? activeModelId,
    bool? isLoadingModel,
    String? loadingModelId,
    Map<String, double>? downloadProgress,
    String? downloadingModelId,
    Map<String, String>? downloadStatus,
    int? downloadThreads,
    double? totalDeviceRamGb,
    String? errorMessage,
    bool clearActiveModel = false,
    bool clearLoadingModelId = false,
    bool clearDownloadingId = false,
    bool clearError = false,
  }) =>
      LocalModelState(
        models: models ?? this.models,
        activeModelId: clearActiveModel
            ? null
            : (activeModelId ?? this.activeModelId),
        isLoadingModel: isLoadingModel ?? this.isLoadingModel,
        loadingModelId: clearLoadingModelId
            ? null
            : (loadingModelId ?? this.loadingModelId),
        downloadProgress: downloadProgress ?? this.downloadProgress,
        downloadingModelId: clearDownloadingId
            ? null
            : (downloadingModelId ?? this.downloadingModelId),
        downloadStatus: downloadStatus ?? this.downloadStatus,
        downloadThreads: downloadThreads ?? this.downloadThreads,
        totalDeviceRamGb: totalDeviceRamGb ?? this.totalDeviceRamGb,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

final localModelStoreProvider =
    NotifierProvider<LocalModelStoreNotifier, LocalModelState>(
        LocalModelStoreNotifier.new);

class LocalModelStoreNotifier extends Notifier<LocalModelState> {
  static const _kLocalModelsKey = 'pocketstrike_local_models_json';
  static const _kActiveLocalModelIdKey = 'pocketstrike_active_local_model_id';
  static const _kDownloadThreadsKey = 'pocketstrike_download_threads';
  static const _kHfTokenKey = 'quantum_hf_access_token_v1';
  static const _uuid = Uuid();
  final Map<String, CancelToken> _cancelTokens = {};

  String get hfAccessToken {
    try {
      return ref.read(sharedPreferencesProvider).getString(_kHfTokenKey)?.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> setHfAccessToken(String token) async {
    try {
      await ref.read(sharedPreferencesProvider).setString(_kHfTokenKey, token.trim());
    } catch (_) {}
  }

  static List<LocalModelInfo> get defaultPresetModels => [
        // ==================== ✨ GOOGLE AI EDGE (LITERT-LM & GEMINI NANO · allowlist 1.0.25) ====================
        LocalModelInfo(
          id: 'preset_builtin_gemini_nano',
          name: 'Gemini Nano (AICore · 0 MB)',
          filePath: 'builtin://gemini-nano',
          fileSizeBytes: 0,
          type: LocalModelType.chatGguf,
          quantization: 'OS AI',
          isLoadedInRam: false,
          ramUsageMb: 0,
          contextSize: 2048,
          maxOutputTokens: 1024,
          threads: 4,
          gpuLayers: 99,
          preferredAccelerator: 'npu',
          minDeviceRamGb: 8,
          capabilities: const ['toolCalling'],
          description:
              'Встроенная системная модель ОС без скачивания: Gemini Nano (Android AICore), Apple Intelligence (iOS/macOS), Phi Silica (Windows), Prompt API (Chrome).',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_litert_gemma4_e2b',
          name: 'gemma-4-E2B-it.litertlm',
          filePath: '/storage/emulated/0/Download/gemma-4-E2B-it.litertlm',
          downloadUrl:
              'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/resolve/7fa1d78473894f7e736a21d920c3aa80f950c0db/gemma-4-E2B-it.litertlm',
          fileSizeBytes: 2583085056, // ~2.41 GB (MTP commit 7fa1d784)
          type: LocalModelType.chatGguf,
          quantization: 'LiteRT INT4 · MTP',
          isLoadedInRam: false,
          ramUsageMb: 2800,
          contextSize: 4096,
          maxOutputTokens: 2048,
          threads: 4,
          gpuLayers: 99,
          preferredAccelerator: 'auto',
          visionAccelerator: 'gpu',
          temperature: 1.0,
          topK: 64,
          topP: 0.95,
          enableThinking: true,
          enableMtp: true,
          minDeviceRamGb: 8,
          capabilities: const [
            'vision',
            'audio',
            'thinking',
            'toolCalling',
            'speculativeDecoding',
          ],
          commitHash: '7fa1d78473894f7e736a21d920c3aa80f950c0db',
          updateUrl:
              'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/resolve/7fa1d78473894f7e736a21d920c3aa80f950c0db/gemma-4-E2B-it.litertlm',
          updateCommitHash: '7fa1d78473894f7e736a21d920c3aa80f950c0db',
          updateSizeBytes: 2583085056,
          updateInfo:
              'Обновление Gemma 4 E2B с Multi-Token Prediction (MTP) из Edge Gallery 1.0.25.',
          description:
              'Официальная Gemma 4 E2B (LiteRT-LM + MTP): текст, Vision, аудио, Thinking и tool calling. Пробует GPU (OpenCL), при отказе падает на CPU.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_litert_gemma4_e4b',
          name: 'gemma-4-E4B-it.litertlm',
          filePath: '/storage/emulated/0/Download/gemma-4-E4B-it.litertlm',
          downloadUrl:
              'https://huggingface.co/litert-community/gemma-4-E4B-it-litert-lm/resolve/9695417f248178c63a9f318c6e0c56cb917cb837/gemma-4-E4B-it.litertlm',
          fileSizeBytes: 3659530240, // ~3.41 GB (Edge Gallery 1.0.25 MTP)
          type: LocalModelType.chatGguf,
          quantization: 'LiteRT INT4 · MTP',
          isLoadedInRam: false,
          ramUsageMb: 4200,
          contextSize: 8192,
          maxOutputTokens: 4096,
          threads: 4,
          gpuLayers: 99,
          preferredAccelerator: 'auto',
          visionAccelerator: 'gpu',
          temperature: 1.0,
          topK: 64,
          topP: 0.95,
          enableThinking: true,
          enableMtp: true,
          minDeviceRamGb: 12,
          capabilities: const [
            'vision',
            'audio',
            'thinking',
            'toolCalling',
            'speculativeDecoding',
          ],
          commitHash: '9695417f248178c63a9f318c6e0c56cb917cb837',
          description:
              'Старшая Gemma 4 E4B (Edge Gallery 1.0.25, LiteRT-LM + MTP): заметно умнее E2B, до 32K контекста, Vision + аудио + Thinking (нужно 12+ ГБ ОЗУ).',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_litert_gemma3_1b',
          name: 'gemma3-1b-it-int4.litertlm',
          filePath: '/storage/emulated/0/Download/gemma3-1b-it-int4.litertlm',
          downloadUrl:
              'https://huggingface.co/litert-community/Gemma3-1B-IT/resolve/42d538a932e8d5b12e6b3b455f5572560bd60b2c/gemma3-1b-it-int4.litertlm',
          fileSizeBytes: 584417280, // ~557 MB (Edge Gallery 1.0.25)
          type: LocalModelType.chatGguf,
          quantization: 'LiteRT INT4',
          isLoadedInRam: false,
          ramUsageMb: 900,
          contextSize: 4096,
          maxOutputTokens: 1024,
          threads: 4,
          gpuLayers: 99,
          preferredAccelerator: 'auto',
          temperature: 1.0,
          topK: 64,
          topP: 0.95,
          enableThinking: false,
          minDeviceRamGb: 6,
          capabilities: const ['toolCalling'],
          commitHash: '42d538a932e8d5b12e6b3b455f5572560bd60b2c',
          description:
              'Компактная Google Gemma 3 1B INT4 (557 МБ) из Edge Gallery 1.0.25 — очень быстрый офлайн-чат и Prompt Lab на 6 ГБ ОЗУ.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_litert_gemma3n_e2b',
          name: 'gemma-3n-E2B-it-int4.litertlm',
          filePath: '/storage/emulated/0/Download/gemma-3n-E2B-it-int4.litertlm',
          downloadUrl:
              'https://huggingface.co/google/gemma-3n-E2B-it-litert-lm/resolve/ba9ca88da013b537b6ed38108be609b8db1c3a16/gemma-3n-E2B-it-int4.litertlm',
          fileSizeBytes: 3655827456, // ~3.40 GB (Edge Gallery 1.0.25)
          type: LocalModelType.chatGguf,
          quantization: 'LiteRT INT4',
          isLoadedInRam: false,
          ramUsageMb: 4100,
          contextSize: 4096,
          maxOutputTokens: 2048,
          threads: 4,
          gpuLayers: 99,
          preferredAccelerator: 'auto',
          temperature: 1.0,
          topK: 64,
          topP: 0.95,
          enableThinking: false,
          minDeviceRamGb: 8,
          capabilities: const ['vision', 'audio'],
          commitHash: 'ba9ca88da013b537b6ed38108be609b8db1c3a16',
          description:
              'Gemma 3n E2B (текст + Vision + аудио, 4K ctx). Gated-модель Hugging Face — может потребовать токен и принятие лицензии.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_litert_mobile_actions_270m',
          name: 'mobile_actions_q8_ekv1024.litertlm',
          filePath: '/storage/emulated/0/Download/mobile_actions_q8_ekv1024.litertlm',
          downloadUrl:
              'https://huggingface.co/litert-community/functiongemma-270m-ft-mobile-actions/resolve/38942192c9b723af836d489074823ff33d4a3e7a/mobile_actions_q8_ekv1024.litertlm',
          fileSizeBytes: 288964608, // ~276 MB (Edge Gallery 1.0.25)
          type: LocalModelType.chatGguf,
          quantization: 'LiteRT Q8',
          isLoadedInRam: false,
          ramUsageMb: 450,
          contextSize: 1024,
          maxOutputTokens: 512,
          threads: 4,
          gpuLayers: 0,
          preferredAccelerator: 'cpu',
          temperature: 0.0,
          topK: 64,
          topP: 0.95,
          enableThinking: false,
          minDeviceRamGb: 6,
          capabilities: const ['toolCalling'],
          commitHash: '38942192c9b723af836d489074823ff33d4a3e7a',
          description:
              'Сверхлёгкая FunctionGemma 270M (276 МБ) из Edge Gallery 1.0.25 — быстрый вызов инструментов (tool calling) на CPU.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_litert_embeddinggemma2',
          name: 'embeddinggemma-2-740m.litertlm',
          filePath: '/storage/emulated/0/Download/embeddinggemma-2-740m.litertlm',
          downloadUrl:
              'https://huggingface.co/litert-community/embeddinggemma-2-740m-litert-lm/resolve/86b903a293f96d042bb92e1b7af333d94114458f/embeddinggemma-2-740m.litertlm',
          fileSizeBytes: 484622336, // ~462 MB
          type: LocalModelType.chatGguf,
          quantization: 'LiteRT INT4',
          isLoadedInRam: false,
          ramUsageMb: 700,
          contextSize: 2048,
          maxOutputTokens: 256,
          threads: 4,
          gpuLayers: 99,
          preferredAccelerator: 'auto',
          minDeviceRamGb: 4,
          capabilities: const ['embedding', 'vision', 'audio'],
          commitHash: '86b903a293f96d042bb92e1b7af333d94114458f',
          description:
              'EmbeddingGemma-2 (740M, 462 МБ) — локальные мультимодальные эмбеддинги (текст/фото/аудио) для офлайн-RAG и семантического поиска.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_litert_qwen25_15b',
          name: 'Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm',
          filePath:
              '/storage/emulated/0/Download/Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm',
          downloadUrl:
              'https://huggingface.co/litert-community/Qwen2.5-1.5B-Instruct/resolve/main/Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm',
          fileSizeBytes: 1597922856, // ~1.49 GB
          type: LocalModelType.chatGguf,
          quantization: 'LiteRT Q8',
          isLoadedInRam: false,
          ramUsageMb: 1950,
          contextSize: 4096,
          maxOutputTokens: 2048,
          threads: 4,
          gpuLayers: 99,
          preferredAccelerator: 'auto',
          temperature: 0.4,
          topK: 40,
          topP: 0.95,
          enableThinking: false,
          minDeviceRamGb: 6,
          capabilities: const ['toolCalling'],
          description:
              'Qwen2.5 1.5B в формате Google LiteRT-LM (4K ctx, OpenCL GPU / CPU). Быстрый локальный чат и помощь с кодом.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_litert_qwen3_06b',
          name: 'Qwen3-0.6B.litertlm',
          filePath: '/storage/emulated/0/Download/Qwen3-0.6B.litertlm',
          downloadUrl:
              'https://huggingface.co/litert-community/Qwen3-0.6B/resolve/main/Qwen3-0.6B.litertlm',
          fileSizeBytes: 613722264, // ~585 MB
          type: LocalModelType.chatGguf,
          quantization: 'LiteRT INT4',
          isLoadedInRam: false,
          ramUsageMb: 850,
          contextSize: 4096,
          maxOutputTokens: 2048,
          threads: 4,
          gpuLayers: 99,
          preferredAccelerator: 'auto',
          temperature: 0.6,
          topK: 40,
          topP: 0.95,
          enableThinking: true,
          minDeviceRamGb: 4,
          capabilities: const ['thinking', 'toolCalling'],
          description:
              'Сверхлёгкая Qwen3 0.6B для движка LiteRT-LM (585 МБ) — быстрая с режимом thinking даже на 4–6 ГБ ОЗУ.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_litert_deepseek_r1_15b',
          name:
              'DeepSeek-R1-Distill-Qwen-1.5B_multi-prefill-seq_q8_ekv4096.litertlm',
          filePath:
              '/storage/emulated/0/Download/DeepSeek-R1-Distill-Qwen-1.5B_multi-prefill-seq_q8_ekv4096.litertlm',
          downloadUrl:
              'https://huggingface.co/litert-community/DeepSeek-R1-Distill-Qwen-1.5B/resolve/main/DeepSeek-R1-Distill-Qwen-1.5B_multi-prefill-seq_q8_ekv4096.litertlm',
          fileSizeBytes: 1833451520, // ~1.71 GB
          type: LocalModelType.chatGguf,
          quantization: 'LiteRT Q8',
          isLoadedInRam: false,
          ramUsageMb: 2150,
          contextSize: 4096,
          maxOutputTokens: 2048,
          threads: 4,
          gpuLayers: 99,
          preferredAccelerator: 'auto',
          temperature: 0.6,
          topK: 40,
          topP: 0.95,
          enableThinking: true,
          minDeviceRamGb: 6,
          capabilities: const ['thinking'],
          description:
              'DeepSeek-R1 1.5B (рассуждения + код) в контейнере Google LiteRT-LM (OpenCL GPU / CPU).',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        // ==================== 💻 CODING SLMS (OFFLINE IDE) ====================
        LocalModelInfo(
          id: 'preset_qwen25_coder_05b',
          name: 'qwen2.5-coder-0.5b-instruct-q4_k_m.gguf',
          filePath: '/storage/emulated/0/Download/qwen2.5-coder-0.5b-instruct-q4_k_m.gguf',
          downloadUrl: 'https://huggingface.co/Qwen/Qwen2.5-Coder-0.5B-Instruct-GGUF/resolve/main/qwen2.5-coder-0.5b-instruct-q4_k_m.gguf',
          fileSizeBytes: 491400064, // ~468 MB
          type: LocalModelType.chatGguf,
          quantization: 'Q4_K_M',
          isLoadedInRam: false,
          ramUsageMb: 600,
          contextSize: 2048,
          threads: 4,
          gpuLayers: 0,
          description: '💻 Qwen2.5-Coder 0.5B (468 MB) — ultra-fast offline coding assistant for 4–6 GB RAM phones.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_qwen25_coder_15b',
          name: 'qwen2.5-coder-1.5b-instruct-q4_k_m.gguf',
          filePath: '/storage/emulated/0/Download/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf',
          downloadUrl: 'https://huggingface.co/Qwen/Qwen2.5-Coder-1.5B-Instruct-GGUF/resolve/main/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf',
          fileSizeBytes: 1117320768, // ~1.04 GB
          type: LocalModelType.chatGguf,
          quantization: 'Q4_K_M',
          isLoadedInRam: false,
          ramUsageMb: 1380,
          contextSize: 4096,
          maxOutputTokens: 4096,
          threads: 4,
          gpuLayers: 0,
          description: '💻 Qwen2.5-Coder 1.5B (1.04 GB) — best balance of Dart/Flutter/Rust/Python code quality and speed on Android.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_qwen25_coder_3b',
          name: 'qwen2.5-coder-3b-instruct-q4_k_m.gguf',
          filePath: '/storage/emulated/0/Download/qwen2.5-coder-3b-instruct-q4_k_m.gguf',
          downloadUrl: 'https://huggingface.co/Qwen/Qwen2.5-Coder-3B-Instruct-GGUF/resolve/main/qwen2.5-coder-3b-instruct-q4_k_m.gguf',
          fileSizeBytes: 2104932800, // ~1.96 GB
          type: LocalModelType.chatGguf,
          quantization: 'Q4_K_M',
          isLoadedInRam: false,
          ramUsageMb: 2450,
          contextSize: 8192,
          maxOutputTokens: 4096,
          threads: 4,
          gpuLayers: 0,
          description: '💻 Qwen2.5-Coder 3B (1.96 GB) — strong offline coding model for refactoring, debugging, and architecture (6+ GB RAM).',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        // ==================== 🌐 BIG CODING & VISION (LINUX / MULTI-PHONE CLUSTER) ====================
        LocalModelInfo(
          id: 'preset_qwen25_coder_7b',
          name: 'qwen2.5-coder-7b-instruct-q4_k_m.gguf',
          filePath: '/storage/emulated/0/Download/qwen2.5-coder-7b-instruct-q4_k_m.gguf',
          downloadUrl: 'https://huggingface.co/Qwen/Qwen2.5-Coder-7B-Instruct-GGUF/resolve/main/qwen2.5-coder-7b-instruct-q4_k_m.gguf',
          fileSizeBytes: 4683073536, // ~4.36 GB
          type: LocalModelType.chatGguf,
          quantization: 'Q4_K_M',
          isClusterModel: true,
          isLoadedInRam: false,
          ramUsageMb: 5400,
          contextSize: 8192,
          maxOutputTokens: 4096,
          threads: 4,
          gpuLayers: 99,
          description: '🚀 Qwen2.5-Coder 7B (4.36 GB) — pro-grade coding model for Linux PC, 8+ GB phones, or 2-phone RPC cluster.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_qwen25_coder_14b',
          name: 'qwen2.5-coder-14b-instruct-q4_k_m.gguf',
          filePath: '/storage/emulated/0/Download/qwen2.5-coder-14b-instruct-q4_k_m.gguf',
          downloadUrl: 'https://huggingface.co/Qwen/Qwen2.5-Coder-14B-Instruct-GGUF/resolve/main/qwen2.5-coder-14b-instruct-q4_k_m.gguf',
          fileSizeBytes: 8988110272, // ~8.37 GB
          type: LocalModelType.chatGguf,
          quantization: 'Q4_K_M',
          isClusterModel: true,
          isLoadedInRam: false,
          ramUsageMb: 10200,
          contextSize: 8192,
          threads: 4,
          gpuLayers: 99,
          description: '🌐 Qwen2.5-Coder 14B (8.37 GB) — heavy architecture & debugging model. Splits weights across 2–3 phones via llama.cpp RPC or runs on 16 GB Linux.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_deepseek_r1_14b',
          name: 'DeepSeek-R1-Distill-Qwen-14B-Q4_K_M.gguf',
          filePath: '/storage/emulated/0/Download/DeepSeek-R1-Distill-Qwen-14B-Q4_K_M.gguf',
          downloadUrl: 'https://huggingface.co/bartowski/DeepSeek-R1-Distill-Qwen-14B-GGUF/resolve/main/DeepSeek-R1-Distill-Qwen-14B-Q4_K_M.gguf',
          fileSizeBytes: 8988110240, // ~8.37 GB
          type: LocalModelType.chatGguf,
          quantization: 'Q4_K_M',
          isClusterModel: true,
          isLoadedInRam: false,
          ramUsageMb: 10200,
          contextSize: 8192,
          threads: 4,
          gpuLayers: 99,
          description: '🧠 DeepSeek-R1 14B (8.37 GB) — deep step-by-step reasoning + coding across 2–3 clustered phones or Linux.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_qwen25_coder_32b',
          name: 'qwen2.5-coder-32b-instruct-q4_k_m.gguf',
          filePath: '/storage/emulated/0/Download/qwen2.5-coder-32b-instruct-q4_k_m.gguf',
          downloadUrl: 'https://huggingface.co/Qwen/Qwen2.5-Coder-32B-Instruct-GGUF/resolve/main/qwen2.5-coder-32b-instruct-q4_k_m.gguf',
          fileSizeBytes: 19851335872, // ~18.49 GB
          type: LocalModelType.chatGguf,
          quantization: 'Q4_K_M',
          isClusterModel: true,
          isLoadedInRam: false,
          ramUsageMb: 21500,
          contextSize: 8192,
          threads: 4,
          gpuLayers: 99,
          description: '🏆 Qwen2.5-Coder 32B (18.5 GB) — flagship GPT-4o-class coding model! Distributes weights across 4–6 phones over LAN RPC cluster or 24+ GB Linux.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_qwen25_vl_3b',
          name: 'Qwen2.5-VL-3B-Instruct-Q4_K_M.gguf',
          filePath: '/storage/emulated/0/Download/Qwen2.5-VL-3B-Instruct-Q4_K_M.gguf',
          downloadUrl: 'https://huggingface.co/ggml-org/Qwen2.5-VL-3B-Instruct-GGUF/resolve/main/Qwen2.5-VL-3B-Instruct-Q4_K_M.gguf',
          mmprojUrl: 'https://huggingface.co/ggml-org/Qwen2.5-VL-3B-Instruct-GGUF/resolve/main/mmproj-Qwen2.5-VL-3B-Instruct-f16.gguf',
          mmprojFileName: 'mmproj-Qwen2.5-VL-3B-Instruct-f16.gguf',
          fileSizeBytes: 1929901056, // ~1.80 GB (+ 1.25 GB mmproj)
          type: LocalModelType.visionGguf,
          quantization: 'Q4_K_M',
          isClusterModel: true,
          isLoadedInRam: false,
          ramUsageMb: 3600,
          contextSize: 4096,
          threads: 4,
          gpuLayers: 99,
          description: '👁️ Qwen2.5-VL 3B + Vision Projector — sees UI screenshots, diagrams, and writes code offline (auto-downloads mmproj).',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_qwen25_vl_7b',
          name: 'Qwen2.5-VL-7B-Instruct-Q4_K_M.gguf',
          filePath: '/storage/emulated/0/Download/Qwen2.5-VL-7B-Instruct-Q4_K_M.gguf',
          downloadUrl: 'https://huggingface.co/ggml-org/Qwen2.5-VL-7B-Instruct-GGUF/resolve/main/Qwen2.5-VL-7B-Instruct-Q4_K_M.gguf',
          mmprojUrl: 'https://huggingface.co/ggml-org/Qwen2.5-VL-7B-Instruct-GGUF/resolve/main/mmproj-Qwen2.5-VL-7B-Instruct-f16.gguf',
          mmprojFileName: 'mmproj-Qwen2.5-VL-7B-Instruct-f16.gguf',
          fileSizeBytes: 4683072032, // ~4.36 GB (+ 1.26 GB mmproj)
          type: LocalModelType.visionGguf,
          quantization: 'Q4_K_M',
          isClusterModel: true,
          isLoadedInRam: false,
          ramUsageMb: 6800,
          contextSize: 4096,
          threads: 4,
          gpuLayers: 99,
          description: '👁️ Qwen2.5-VL 7B + Vision Projector — high-accuracy multimodal Vision + Coding for 2-phone RPC cluster or Linux.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        // ==================== 🔥 UNCENSORED & ABLITERATED SLMS ====================
        LocalModelInfo(
          id: 'preset_smollm2_135m_uncensored',
          name: 'SmolLM2-135M-Instruct-heretic.Q4_K_M.gguf',
          filePath: '/storage/emulated/0/Download/SmolLM2-135M-Instruct-heretic.Q4_K_M.gguf',
          downloadUrl: 'https://huggingface.co/mradermacher/SmolLM2-135M-Instruct-heretic-GGUF/resolve/main/SmolLM2-135M-Instruct-heretic.Q4_K_M.gguf',
          fileSizeBytes: 105455104, // ~100 MB
          type: LocalModelType.uncensoredGguf,
          quantization: 'Q4_K_M',
          isLoadedInRam: false,
          ramUsageMb: 150,
          contextSize: 2048,
          threads: 4,
          gpuLayers: 0,
          description: '🔥 Uncensored & abliterated 135M SLM (100MB). Complete freedom with near-zero RAM footprint.',
          isDefault: true,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_smollm2_360m_uncensored',
          name: 'SmolLM2-360M-Instruct-Heretic.Q4_K_M.gguf',
          filePath: '/storage/emulated/0/Download/SmolLM2-360M-Instruct-Heretic.Q4_K_M.gguf',
          downloadUrl: 'https://huggingface.co/mradermacher/SmolLM2-360M-Instruct-Heretic-GGUF/resolve/main/SmolLM2-360M-Instruct-Heretic.Q4_K_M.gguf',
          fileSizeBytes: 270591936, // ~258 MB
          type: LocalModelType.uncensoredGguf,
          quantization: 'Q4_K_M',
          isLoadedInRam: false,
          ramUsageMb: 350,
          contextSize: 2048,
          threads: 4,
          gpuLayers: 0,
          description: '🔥 Uncensored 360M parameter powerhouse. Higher reasoning without guardrail refusals.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_llama_1b_uncensored',
          name: 'abliterated-llama-3.2-1b-instruct-q4_k_m.gguf',
          filePath: '/storage/emulated/0/Download/abliterated-llama-3.2-1b-instruct-q4_k_m.gguf',
          downloadUrl: 'https://huggingface.co/ElectricLMA/Abliterated-Llama-3.2-1B-Instruct-Q4_K_M-GGUF/resolve/main/abliterated-llama-3.2-1b-instruct-q4_k_m.gguf',
          fileSizeBytes: 807690720, // ~770 MB
          type: LocalModelType.uncensoredGguf,
          quantization: 'Q4_K_M',
          isLoadedInRam: false,
          ramUsageMb: 950,
          contextSize: 2048,
          threads: 4,
          gpuLayers: 0,
          description: '🔥 Abliterated Meta Llama 3.2 1B. Fully uncensored instruction-following and creative tasks.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        // ==================== ♾️ O(1) MEMORY HYBRID / RWKV (LONG CONTEXT) ====================
        LocalModelInfo(
          id: 'preset_granite4_micro_hybrid',
          name: 'granite-4.0-micro-Q4_K_M.gguf',
          filePath: '/storage/emulated/0/Download/granite-4.0-micro-Q4_K_M.gguf',
          downloadUrl:
              'https://huggingface.co/ibm-granite/granite-4.0-micro-GGUF/resolve/main/granite-4.0-micro-Q4_K_M.gguf',
          fileSizeBytes: 2099502528, // ~1.96 GB (verified HTTP 200)
          type: LocalModelType.chatGguf,
          quantization: 'Q4_K_M',
          isLoadedInRam: false,
          ramUsageMb: 2300,
          contextSize: 16384,
          maxOutputTokens: 2048,
          threads: 4,
          gpuLayers: 0,
          minDeviceRamGb: 6,
          capabilities: const ['toolCalling'],
          description:
              'IBM Granite 4.0 Micro (Hybrid Mamba-2 + Transformer): минимальный KV-кэш на длинном контексте 16K+.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_rwkv6_world_7b',
          name: 'rwkv-6-world-7b-Q4_K_M.gguf',
          filePath: '/storage/emulated/0/Download/rwkv-6-world-7b-Q4_K_M.gguf',
          downloadUrl:
              'https://huggingface.co/bartowski/rwkv-6-world-7b-GGUF/resolve/main/rwkv-6-world-7b-Q4_K_M.gguf',
          fileSizeBytes: 4776703712, // ~4.45 GB (verified HTTP 200)
          type: LocalModelType.chatGguf,
          quantization: 'Q4_K_M',
          isClusterModel: true,
          isLoadedInRam: false,
          ramUsageMb: 5100,
          contextSize: 32768,
          maxOutputTokens: 2048,
          threads: 4,
          gpuLayers: 0,
          minDeviceRamGb: 8,
          description:
              'RWKV-6 World 7B (O(1) память, линейное внимание): без растущего KV-кэша даже на сверхдлинном контексте.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        // ==================== 💬 STANDARD CHAT & REASONING SLMS ====================
        LocalModelInfo(
          id: 'preset_qwen25_05b',
          name: 'qwen2.5-0.5b-instruct-q4_k_m.gguf',
          filePath: '/storage/emulated/0/Download/qwen2.5-0.5b-instruct-q4_k_m.gguf',
          downloadUrl: 'https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf',
          fileSizeBytes: 491400032, // ~468 MB
          type: LocalModelType.chatGguf,
          quantization: 'Q4_K_M',
          isLoadedInRam: false,
          ramUsageMb: 450,
          contextSize: 2048,
          threads: 4,
          gpuLayers: 0,
          description: 'Compact 0.5B model with exceptional reasoning & multilingual abilities.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_llama_32_1b',
          name: 'Llama-3.2-1B-Instruct-Q4_K_M.gguf',
          filePath: '/storage/emulated/0/Download/Llama-3.2-1B-Instruct-Q4_K_M.gguf',
          downloadUrl: 'https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf',
          fileSizeBytes: 807694464, // ~770 MB
          type: LocalModelType.chatGguf,
          quantization: 'Q4_K_M',
          isLoadedInRam: false,
          ramUsageMb: 950,
          contextSize: 2048,
          threads: 4,
          gpuLayers: 0,
          description: 'Official Meta 1B model. High quality reasoning, coding, and formatting.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_deepseek_r1',
          name: 'DeepSeek-R1-Distill-Qwen-1.5B-Q4_K_M.gguf',
          filePath: '/storage/emulated/0/Download/DeepSeek-R1-Distill-Qwen-1.5B-Q4_K_M.gguf',
          downloadUrl: 'https://huggingface.co/bartowski/DeepSeek-R1-Distill-Qwen-1.5B-GGUF/resolve/main/DeepSeek-R1-Distill-Qwen-1.5B-Q4_K_M.gguf',
          fileSizeBytes: 1117320800, // ~1.06 GB
          type: LocalModelType.chatGguf,
          quantization: 'Q4_K_M',
          isLoadedInRam: false,
          ramUsageMb: 1420,
          contextSize: 2048,
          threads: 4,
          gpuLayers: 0,
          description: 'Open reasoning model distilled with deep chain-of-thought logic.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        LocalModelInfo(
          id: 'preset_llama_32',
          name: 'Llama-3.2-3B-Instruct-Q4_K_M.gguf',
          filePath: '/storage/emulated/0/Download/Llama-3.2-3B-Instruct-Q4_K_M.gguf',
          downloadUrl: 'https://huggingface.co/bartowski/Llama-3.2-3B-Instruct-GGUF/resolve/main/Llama-3.2-3B-Instruct-Q4_K_M.gguf',
          fileSizeBytes: 2013265920, // ~1.9 GB
          type: LocalModelType.chatGguf,
          quantization: 'Q4_K_M',
          isLoadedInRam: false,
          ramUsageMb: 2350,
          contextSize: 2048,
          threads: 4,
          gpuLayers: 0,
          description: 'Full 3B powerhouse for advanced reasoning, creative prose, and tool execution.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),

        // ==================== 🎨 IMAGE GENERATION MODEL ====================
        LocalModelInfo(
          id: 'preset_sd_turbo',
          name: 'SD-Turbo-Image-Gen.gguf',
          filePath: '/storage/emulated/0/Download/SD-Turbo-Image-Gen.gguf',
          fileSizeBytes: 1717986918,
          type: LocalModelType.imageModel,
          quantization: 'FP16',
          isLoadedInRam: false,
          ramUsageMb: 1800,
          contextSize: 512,
          threads: 4,
          gpuLayers: 0,
          description: 'Neural image generator for on-device and local procedural image synthesis.',
          isDefault: false,
          importedAt: DateTime.now(),
        ),
      ];

  @override
  LocalModelState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final rawJson = prefs.getString(_kLocalModelsKey);
    final activeId = prefs.getString(_kActiveLocalModelIdKey);

    List<LocalModelInfo> models = [];
    if (rawJson != null && rawJson.isNotEmpty) {
      try {
        final list = jsonDecode(rawJson) as List;
        models = list
            .map((item) => LocalModelInfo.fromJson(item as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    // Auto-update presets with working download URLs and reconcile live RAM state
    final loadedId = LocalLlamaNativeService.instance.loadedModelId ??
        EdgeAiService.instance.loadedModelId;
    final presetMap = {for (final p in defaultPresetModels) p.id: p};
    models = models.map((m) {
      final isActuallyLoaded = loadedId != null && loadedId == m.id;
      if (presetMap.containsKey(m.id)) {
        final preset = presetMap[m.id]!;
        return m.copyWith(
          name: preset.name,
          downloadUrl: preset.downloadUrl,
          mmprojUrl: preset.mmprojUrl,
          mmprojFileName: preset.mmprojFileName,
          isClusterModel: preset.isClusterModel,
          fileSizeBytes: preset.fileSizeBytes,
          quantization: preset.quantization,
          description: preset.description,
          type: preset.type,
          minDeviceRamGb: preset.minDeviceRamGb,
          capabilities: preset.capabilities,
          commitHash: preset.commitHash,
          updateUrl: preset.updateUrl,
          updateCommitHash: preset.updateCommitHash,
          updateSizeBytes: preset.updateSizeBytes,
          updateInfo: preset.updateInfo,
          visionAccelerator: preset.visionAccelerator,
          audioAccelerator: preset.audioAccelerator,
          isLoadedInRam: isActuallyLoaded,
        );
      }
      return m.copyWith(isLoadedInRam: isActuallyLoaded);
    }).toList();

    // Merge missing default presets
    final existingIds = models.map((m) => m.id).toSet();
    final missingPresets = defaultPresetModels
        .where((preset) => !existingIds.contains(preset.id))
        .toList();

    if (missingPresets.isNotEmpty || models.isEmpty) {
      models = [...missingPresets, ...models];
      _saveModels(models);
    }

    final savedThreads = (prefs.getInt(_kDownloadThreadsKey) ?? 4).clamp(1, 8);
    return LocalModelState(
      models: models,
      activeModelId: activeId ??
          models.where((m) => m.isLoadedInRam).firstOrNull?.id ??
          models.where((m) => m.isDownloaded).firstOrNull?.id ??
          models.firstOrNull?.id,
      downloadThreads: savedThreads,
      totalDeviceRamGb: 8.0,
    );
  }

  Future<void> setDownloadThreads(int threads) async {
    final safe = threads.clamp(1, 8);
    state = state.copyWith(downloadThreads: safe);
    await ref.read(sharedPreferencesProvider).setInt(_kDownloadThreadsKey, safe);
  }

  Future<void> _saveModels(List<LocalModelInfo> models) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final rawJson = jsonEncode(models.map((m) => m.toJson()).toList());
    await prefs.setString(_kLocalModelsKey, rawJson);
  }

  /// Imports a local GGUF / image model file from storage.
  Future<LocalModelInfo?> importModelFromFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.any,
      );

      if (files.isEmpty) return null;
      final file = files.first;
      final path = file.path;
      if (path == null) return null;

      final name = file.name;
      int size = 0;
      try {
        size = File(path).lengthSync();
      } catch (_) {}

      // Detect model type & quantization
      final lowerName = name.toLowerCase();
      final isImage = lowerName.endsWith('.safetensors') ||
          lowerName.endsWith('.ckpt') ||
          lowerName.endsWith('.pt') ||
          lowerName.endsWith('.bin') ||
          lowerName.contains('sd') ||
          lowerName.contains('diffusion') ||
          lowerName.contains('flux') ||
          lowerName.contains('realistic') ||
          lowerName.contains('cyber') ||
          lowerName.contains('vision') ||
          lowerName.contains('checkpoint') ||
          lowerName.contains('lora') ||
          lowerName.contains('image');
      final type = isImage ? LocalModelType.imageModel : LocalModelType.chatGguf;

      var quant = 'Q4_K_M';
      final nameUpper = name.toUpperCase();
      if (nameUpper.contains('Q4_K_M')) {
        quant = 'Q4_K_M';
      } else if (nameUpper.contains('Q4_0')) {
        quant = 'Q4_0';
      } else if (nameUpper.contains('Q5_K_M')) {
        quant = 'Q5_K_M';
      } else if (nameUpper.contains('Q8_0')) {
        quant = 'Q8_0';
      } else if (nameUpper.contains('FP16') || nameUpper.contains('F16')) {
        quant = 'FP16';
      } else if (nameUpper.contains('Q2_K')) {
        quant = 'Q2_K';
      }

      final model = LocalModelInfo(
        id: _uuid.v4(),
        name: name,
        filePath: path,
        fileSizeBytes: size,
        type: type,
        quantization: quant,
        isLoadedInRam: false,
        ramUsageMb: (size / (1024 * 1024) * 1.15),
        contextSize: 2048,
        threads: 4,
        gpuLayers: 16,
        isDefault: state.models.isEmpty,
        importedAt: DateTime.now(),
      );

      final updated = [...state.models, model];
      state = state.copyWith(models: updated);
      await _saveModels(updated);
      return model;
    } catch (e) {
      state = state.copyWith(errorMessage: 'Failed to import model: $e');
      return null;
    }
  }

  /// Downloads a GGUF model directly from HuggingFace to storage.
  Future<void> downloadModel(LocalModelInfo model) async {
    final url = model.downloadUrl;
    if (url == null || url.isEmpty) {
      state = state.copyWith(
        errorMessage: 'No direct download URL available for "${model.name}".',
      );
      return;
    }

    if (state.downloadingModelId == model.id) return;

    final cancelToken = CancelToken();
    _cancelTokens[model.id] = cancelToken;

    state = state.copyWith(
      downloadingModelId: model.id,
      downloadProgress: {...state.downloadProgress, model.id: 0.01},
      downloadStatus: {...state.downloadStatus, model.id: 'Connecting…'},
      clearError: true,
    );

    final notifService = ref.read(notificationServiceProvider);
    final notifId = model.name.hashCode.abs() % 100000;

    // Target storage directory (Android Downloads or ~/QuantumModels on Linux/Desktop)
    String targetDirPath = LocalModelInfo.defaultModelsDirectory();
    if (kIsWeb || targetDirPath.isEmpty) {
      state = state.copyWith(
        clearDownloadingId: true,
        errorMessage: 'Direct GGUF downloads are only supported on Android and Desktop.',
      );
      return;
    }
    bool canWriteTarget = false;
    try {
      final dir = Directory(targetDirPath);
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      final probe = File(
        '$targetDirPath${Platform.pathSeparator}.probe_${DateTime.now().millisecondsSinceEpoch}',
      );
      probe.writeAsStringSync('test');
      probe.deleteSync();
      canWriteTarget = true;
    } catch (_) {
      canWriteTarget = false;
    }

    if (!canWriteTarget) {
      final docDir = await getApplicationDocumentsDirectory();
      targetDirPath = docDir.path;
    }
    final targetPath = '$targetDirPath${Platform.pathSeparator}${model.name}';
    final activeTempPaths = <String>[];

    try {
      final dio = Dio(
        BaseOptions(
          followRedirects: true,
          maxRedirects: 10,
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(minutes: 60),
          headers: {
            'User-Agent':
                'Mozilla/5.0 (Linux; Android 15; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/128.0.0.0 Mobile Safari/537.36',
            'Accept': '*/*',
          },
        ),
      );
      int lastNotifUpdate = 0;
      final threads = state.downloadThreads.clamp(1, 8);

      final existingMainPath = model.isMainFileComplete(targetPath)
          ? targetPath
          : (model.isMainFileComplete() ? model.effectiveFilePath : null);

      final mmprojPath = model.hasMmproj
          ? '$targetDirPath${Platform.pathSeparator}${model.mmprojFileName}'
          : null;
      final needsMmproj = model.hasMmproj && !model.isMmprojDownloaded;

      // Fast exit when both main GGUF and paired mmproj (if any) are already complete.
      if (existingMainPath != null && !needsMmproj) {
        final finalSize = File(existingMainPath).lengthSync();
        final updated = state.models.map((m) {
          if (m.id == model.id) {
            return m.copyWith(
              filePath: existingMainPath,
              fileSizeBytes: finalSize > 0 ? finalSize : m.fileSizeBytes,
            );
          }
          return m;
        }).toList();
        state = state.copyWith(
          models: updated,
          clearDownloadingId: true,
          downloadProgress: {...state.downloadProgress, model.id: 1.0},
          downloadStatus: {...state.downloadStatus, model.id: 'Downloaded'},
        );
        await _saveModels(updated);
        return;
      }

      const mmprojEstBytes = 1350 * 1024 * 1024;
      final mainEstBytes =
          model.fileSizeBytes > 0 ? model.fileSizeBytes : 1800 * 1024 * 1024;
      final twoStepDownload = existingMainPath == null && needsMmproj;
      final step1Weight = twoStepDownload
          ? (mainEstBytes / (mainEstBytes + mmprojEstBytes)).clamp(0.35, 0.85)
          : 1.0;

      if (existingMainPath == null) {
        activeTempPaths.add(targetPath);
        await ParallelFileDownloader.download(
          dio: dio,
          url: url,
          targetPath: targetPath,
          threads: threads,
          cancelToken: cancelToken,
          fallbackTotalBytes: model.fileSizeBytes,
          authToken: hfAccessToken,
          onProgress: (prog) {
            final overallFraction = twoStepDownload
                ? (prog.fraction * step1Weight).clamp(0.0, 1.0)
                : prog.fraction;
            final statusStr = prog.formatStatus(
              prefix: twoStepDownload ? 'Шаг 1/2: Модель' : '',
            );
            state = state.copyWith(
              downloadProgress: {
                ...state.downloadProgress,
                model.id: overallFraction,
              },
              downloadStatus: {...state.downloadStatus, model.id: statusStr},
            );

            final now = DateTime.now().millisecondsSinceEpoch;
            if (now - lastNotifUpdate > 800 || prog.fraction >= 0.99) {
              lastNotifUpdate = now;
              notifService.showDownloadProgress(
                id: notifId,
                title: 'Quantum IDE: ${model.name}',
                body: statusStr,
                progress: (overallFraction * 100).toInt(),
                maxProgress: 100,
                ongoing: true,
              );
            }
          },
        );
      }

      // If this is a multimodal Vision model, also download its paired mmproj GGUF in parallel
      // without re-downloading the already completed main model!
      if (needsMmproj && mmprojPath != null) {
        activeTempPaths.add(mmprojPath);
        final mmprojStartFraction = twoStepDownload ? step1Weight : 0.0;
        final mmprojLead = existingMainPath != null
            ? 'Vision mmproj (модель готова)'
            : 'Шаг 2/2: Vision mmproj';
        state = state.copyWith(
          downloadProgress: {
            ...state.downloadProgress,
            model.id: mmprojStartFraction,
          },
          downloadStatus: {
            ...state.downloadStatus,
            model.id: '$mmprojLead (${threads}x)…',
          },
        );
        await ParallelFileDownloader.download(
          dio: dio,
          url: model.mmprojUrl!,
          targetPath: mmprojPath,
          threads: threads,
          cancelToken: cancelToken,
          fallbackTotalBytes: mmprojEstBytes,
          authToken: hfAccessToken,
          onProgress: (prog) {
            final overallFraction = twoStepDownload
                ? (step1Weight + prog.fraction * (1.0 - step1Weight))
                    .clamp(0.0, 1.0)
                : prog.fraction;
            final statusStr = prog.formatStatus(prefix: mmprojLead);
            state = state.copyWith(
              downloadProgress: {
                ...state.downloadProgress,
                model.id: overallFraction,
              },
              downloadStatus: {
                ...state.downloadStatus,
                model.id: statusStr,
              },
            );

            final now = DateTime.now().millisecondsSinceEpoch;
            if (now - lastNotifUpdate > 800 || prog.fraction >= 0.99) {
              lastNotifUpdate = now;
              notifService.showDownloadProgress(
                id: notifId,
                title: 'Quantum IDE: ${model.mmprojFileName}',
                body: statusStr,
                progress: (overallFraction * 100).toInt(),
                maxProgress: 100,
                ongoing: true,
              );
            }
          },
        );
      }

      final finalMainPath = existingMainPath ?? targetPath;

      // Success notification
      await notifService.showNotification(
        id: notifId,
        title: '✅ Model Download Complete',
        body: '${model.name} saved to Downloads folder! Tap to load into RAM.',
      );

      int fileSize = model.fileSizeBytes;
      try {
        final f = File(finalMainPath);
        if (f.existsSync()) fileSize = f.lengthSync();
      } catch (_) {}

      final updated = state.models.map((m) {
        if (m.id == model.id) {
          return m.copyWith(
            filePath: finalMainPath,
            fileSizeBytes: fileSize > 0 ? fileSize : m.fileSizeBytes,
          );
        }
        return m;
      }).toList();

      state = state.copyWith(
        models: updated,
        clearDownloadingId: true,
        downloadProgress: {...state.downloadProgress, model.id: 1.0},
        downloadStatus: {...state.downloadStatus, model.id: 'Downloaded'},
      );

      await _saveModels(updated);
    } catch (e) {
      if (cancelToken.isCancelled) {
        for (final p in activeTempPaths) {
          ParallelFileDownloader.cleanupParts(p);
        }
        state = state.copyWith(
          clearDownloadingId: true,
          downloadStatus: {...state.downloadStatus, model.id: 'Cancelled'},
        );
      } else if (e is DownloadException && e.authError != null) {
        state = state.copyWith(
          clearDownloadingId: true,
          errorMessage: e.message,
          downloadStatus: {
            ...state.downloadStatus,
            model.id: e.authError == DownloadAuthError.needsSignIn
                ? 'Нужен HF токен'
                : 'Нужно принять лицензию HF',
          },
        );
      } else {
        // Keep .part.* chunks so tapping Download again resumes seamlessly
        // without re-downloading an already completed main GGUF!
        state = state.copyWith(
          clearDownloadingId: true,
          errorMessage: 'Download failed (resume saved): $e',
          downloadStatus: {...state.downloadStatus, model.id: 'Paused (tap to resume)'},
        );
      }
      await notifService.cancelNotification(notifId);
    } finally {
      _cancelTokens.remove(model.id);
    }
  }

  /// Cancels an in-progress model download.
  void cancelDownload(String modelId) {
    final token = _cancelTokens[modelId];
    if (token != null && !token.isCancelled) {
      token.cancel();
    }
  }

  /// Loads the selected model into RAM memory.
  Future<void> loadModelIntoRam(String modelId) async {
    state = state.copyWith(
      isLoadingModel: true,
      loadingModelId: modelId,
      clearError: true,
    );

    final targetModel = state.models.where((m) => m.id == modelId).firstOrNull;
    if (targetModel == null) {
      state = state.copyWith(
        isLoadingModel: false,
        clearLoadingModelId: true,
        errorMessage: 'Model configuration not found.',
      );
      return;
    }

    try {
      final effectivePath = targetModel.effectiveFilePath;
      final isImageFile = targetModel.type == LocalModelType.imageModel ||
          effectivePath.toLowerCase().endsWith('.safetensors') ||
          effectivePath.toLowerCase().endsWith('.ckpt') ||
          effectivePath.toLowerCase().endsWith('.pt') ||
          effectivePath.toLowerCase().endsWith('.bin') ||
          effectivePath.toLowerCase().contains('realistic') ||
          effectivePath.toLowerCase().contains('diffusion');

      if (targetModel.isBuiltInAi) {
        await LocalLlamaNativeService.instance.unload();
        final success = await EdgeAiService.instance.loadBuiltInAi(targetModel);
        if (!success) {
          state = state.copyWith(
            isLoadingModel: false,
            clearLoadingModelId: true,
            errorMessage: EdgeAiService.instance.lastLoadError ??
                'Gemini Nano недоступен на этом устройстве.',
          );
          return;
        }
      } else if (targetModel.isLiteRtLm) {
        final file = File(effectivePath);
        if (!file.existsSync()) {
          state = state.copyWith(
            isLoadingModel: false,
            clearLoadingModelId: true,
            errorMessage:
                'Файл .litertlm не найден: "$effectivePath". Сначала скачайте модель.',
          );
          return;
        }
        await LocalLlamaNativeService.instance.unload();
        final preferGpu = targetModel.preferredAccelerator != 'cpu' &&
            (targetModel.preferredAccelerator == 'gpu' ||
                targetModel.preferredAccelerator == 'auto' ||
                targetModel.gpuLayers > 0);
        final success = await EdgeAiService.instance.loadLiteRtModel(
          targetModel.copyWith(filePath: effectivePath),
          preferGpu: preferGpu,
        );
        if (!success) {
          state = state.copyWith(
            isLoadingModel: false,
            clearLoadingModelId: true,
            errorMessage: EdgeAiService.instance.lastLoadError ??
                'Не удалось загрузить .litertlm через LiteRT-LM.',
          );
          return;
        }
      } else if (!isImageFile &&
          (targetModel.type == LocalModelType.chatGguf ||
              targetModel.type == LocalModelType.visionGguf ||
              targetModel.type == LocalModelType.uncensoredGguf)) {
        final file = File(effectivePath);
        if (!file.existsSync()) {
          state = state.copyWith(
            isLoadingModel: false,
            clearLoadingModelId: true,
            errorMessage:
                'GGUF file not found at "$effectivePath". Please download or import the model first.',
          );
          return;
        }

        final fileSizeNow = file.lengthSync();
        // Ensure LocalClusterNotifier hooks are registered even if the user
        // hasn't opened AI-Cluster screen yet during this session.
        final clusterState = ref.read(localClusterProvider);
        if (!kIsWeb &&
            Platform.isAndroid &&
            !targetModel.useMmap &&
            !clusterState.nativeClusterEnabled &&
            fileSizeNow > 3200 * 1024 * 1024) {
          state = state.copyWith(
            isLoadingModel: false,
            clearLoadingModelId: true,
            errorMessage:
                'Модель "${targetModel.name}" (${(fileSizeNow / (1024 * 1024 * 1024)).toStringAsFixed(1)} ГБ) слишком велика для одного устройства. '
                'Включите «AI-Кластер» (GGML RPC) для распределения по нескольким телефонам или выберите модель поменьше.',
          );
          return;
        }

        final success = await LocalLlamaNativeService.instance.loadModel(
          targetModel.copyWith(filePath: effectivePath),
        );
        if (!success) {
          final reason = LocalLlamaNativeService.instance.lastLoadError;
          state = state.copyWith(
            isLoadingModel: false,
            clearLoadingModelId: true,
            errorMessage: reason != null && reason.isNotEmpty
                ? 'Не удалось загрузить GGUF в RAM: $reason'
                : 'Failed to initialize GGUF model weights into RAM. Ensure file is a valid .gguf format.',
          );
          return;
        }
      } else {
        // Image diffusion model loading simulation
        await Future.delayed(const Duration(milliseconds: 600));
      }

      final updated = state.models.map((m) {
        if (m.id == modelId) {
          var realSize = m.fileSizeBytes;
          try {
            final f = File(effectivePath);
            if (f.existsSync()) realSize = f.lengthSync();
          } catch (_) {}
          final ramUsage = realSize > 0 ? (realSize / (1024 * 1024) * 1.15) : m.ramUsageMb;
          return m.copyWith(
            filePath: effectivePath,
            type: isImageFile ? LocalModelType.imageModel : m.type,
            isLoadedInRam: true,
            ramUsageMb: ramUsage > 0 ? ramUsage : m.ramUsageMb,
            fileSizeBytes: realSize > 0 ? realSize : m.fileSizeBytes,
          );
        }
        return m;
      }).toList();

      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString(_kActiveLocalModelIdKey, modelId);

      state = state.copyWith(
        models: updated,
        activeModelId: modelId,
        isLoadingModel: false,
        clearLoadingModelId: true,
      );
      await _saveModels(updated);
    } catch (e) {
      state = state.copyWith(
        isLoadingModel: false,
        clearLoadingModelId: true,
        errorMessage: 'Error loading model into RAM: $e',
      );
    }
  }

  /// Unloads the model from RAM memory.
  Future<void> unloadModelFromRam(String modelId) async {
    try {
      if (EdgeAiService.instance.loadedModelId == modelId) {
        await EdgeAiService.instance.unload();
      } else {
        await LocalLlamaNativeService.instance.unload();
      }
    } catch (_) {}

    final updated = state.models.map((m) {
      if (m.id == modelId) {
        return m.copyWith(isLoadedInRam: false);
      }
      return m;
    }).toList();

    state = state.copyWith(models: updated);
    await _saveModels(updated);
  }

  /// Deletes an imported model from the list.
  Future<void> deleteModel(String modelId) async {
    if (state.activeModelId == modelId) {
      try {
        await LocalLlamaNativeService.instance.unload();
      } catch (_) {}
    }

    final updated = state.models.where((m) => m.id != modelId).toList();
    final newActiveId = state.activeModelId == modelId
        ? (updated.firstOrNull?.id)
        : state.activeModelId;

    state = state.copyWith(
      models: updated,
      activeModelId: newActiveId,
      clearActiveModel: newActiveId == null,
    );
    await _saveModels(updated);
  }

  /// Replaces a downloaded `.litertlm` artifact with its newer updatable commit
  /// (for example Gemma 4 E2B MTP).
  Future<void> downloadModelUpdate(LocalModelInfo model) async {
    final updUrl = model.updateUrl;
    if (updUrl == null || updUrl.isEmpty) return;
    if (EdgeAiService.instance.loadedModelId == model.id) {
      await unloadModelFromRam(model.id);
    }
    try {
      final f = File(model.effectiveFilePath);
      if (f.existsSync()) {
        await f.delete();
      }
    } catch (_) {}
    await downloadModel(
      model.copyWith(
        downloadUrl: HuggingFaceUrl.normalizeDirectUrl(updUrl),
        fileSizeBytes: model.updateSizeBytes ?? model.fileSizeBytes,
      ),
    );
  }

  /// Updates parameters for a model (Context size, max output, KV cache, mmap, FlashAttention, CPU threads, GPU layers, LiteRT-LM accelerator/sampling/thinking/MTP).
  Future<void> updateModelConfig(
    String modelId, {
    int? contextSize,
    int? maxOutputTokens,
    int? threads,
    int? gpuLayers,
    String? kvCacheType,
    bool? useMmap,
    bool? flashAttention,
    bool? cpuMoe,
    String? preferredAccelerator,
    double? temperature,
    int? topK,
    double? topP,
    bool? enableThinking,
    bool? enableMtp,
    String? draftModelPath,
    bool clearDraftModel = false,
    int? draftTokens,
  }) async {
    final updated = state.models.map((m) {
      if (m.id == modelId) {
        return m.copyWith(
          contextSize: contextSize ?? m.contextSize,
          maxOutputTokens: maxOutputTokens ?? m.maxOutputTokens,
          threads: threads ?? m.threads,
          gpuLayers: gpuLayers ?? m.gpuLayers,
          kvCacheType: kvCacheType ?? m.kvCacheType,
          useMmap: useMmap ?? m.useMmap,
          flashAttention: flashAttention ?? m.flashAttention,
          cpuMoe: cpuMoe ?? m.cpuMoe,
          preferredAccelerator: preferredAccelerator ?? m.preferredAccelerator,
          temperature: temperature ?? m.temperature,
          topK: topK ?? m.topK,
          topP: topP ?? m.topP,
          enableThinking: enableThinking ?? m.enableThinking,
          enableMtp: enableMtp ?? m.enableMtp,
          draftModelPath: draftModelPath,
          clearDraftModel: clearDraftModel,
          draftTokens: draftTokens ?? m.draftTokens,
        );
      }
      return m;
    }).toList();

    state = state.copyWith(models: updated);
    await _saveModels(updated);
  }

  /// Sets model type (Chat LLM vs Local Image Model).
  Future<void> setModelType(String modelId, LocalModelType type) async {
    final updated = state.models.map((m) {
      if (m.id == modelId) {
        return m.copyWith(type: type);
      }
      return m;
    }).toList();

    state = state.copyWith(models: updated);
    await _saveModels(updated);
  }

  /// Switches to image generation mode.
  Future<void> switchToImageMode() async {
    final existingImageModel = state.models
        .where((m) => m.type == LocalModelType.imageModel)
        .firstOrNull;
    if (existingImageModel != null) {
      setActiveModel(existingImageModel.id);
    } else if (state.activeModel != null) {
      await setModelType(state.activeModel!.id, LocalModelType.imageModel);
    }
  }

  /// Switches to chat LLM mode.
  Future<void> switchToChatMode() async {
    final existingChatModel = state.models
        .where((m) => m.type == LocalModelType.chatGguf)
        .firstOrNull;
    if (existingChatModel != null) {
      setActiveModel(existingChatModel.id);
    } else if (state.activeModel != null) {
      await setModelType(state.activeModel!.id, LocalModelType.chatGguf);
    }
  }

  /// Updates image generation parameters for the active or preset model.
  Future<void> updateActiveOrPresetImageParams({
    int? steps,
    double? cfgScale,
    String? aspectRatio,
    String? sampler,
    String? negativePrompt,
  }) async {
    final active = state.activeModel;
    if (active != null) {
      await updateImageParams(
        active.id,
        steps: steps,
        cfgScale: cfgScale,
        aspectRatio: aspectRatio,
        sampler: sampler,
        negativePrompt: negativePrompt,
      );
    } else if (state.models.isNotEmpty) {
      await updateImageParams(
        state.models.first.id,
        steps: steps,
        cfgScale: cfgScale,
        aspectRatio: aspectRatio,
        sampler: sampler,
        negativePrompt: negativePrompt,
      );
    }
  }

  /// Updates image generation parameters for an image model.
  Future<void> updateImageParams(
    String modelId, {
    int? steps,
    double? cfgScale,
    String? aspectRatio,
    String? sampler,
    String? negativePrompt,
  }) async {
    final updated = state.models.map((m) {
      if (m.id == modelId) {
        return m.copyWith(
          steps: steps ?? m.steps,
          cfgScale: cfgScale ?? m.cfgScale,
          aspectRatio: aspectRatio ?? m.aspectRatio,
          sampler: sampler ?? m.sampler,
          negativePrompt: negativePrompt ?? m.negativePrompt,
        );
      }
      return m;
    }).toList();

    state = state.copyWith(models: updated);
    await _saveModels(updated);
  }

  void setActiveModel(String modelId) {
    state = state.copyWith(activeModelId: modelId);
    final prefs = ref.read(sharedPreferencesProvider);
    prefs.setString(_kActiveLocalModelIdKey, modelId);
  }
}

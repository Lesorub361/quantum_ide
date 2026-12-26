import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/storage/prefs_provider.dart';

/// Named task profiles for per-task system prompts & sampling configs.
/// Mirrors Edge Gallery's `SystemPromptRepository.kt` +
/// `AgentChatSamplingParamsManager.kt`.
enum AiTaskProfile {
  coding(
    id: 'coding',
    label: 'Кодинг',
    defaultSystemPrompt:
        'Ты — опытный инженер-разработчик Flutter/Dart/Rust/Python. '
        'Отвечай кратко и по делу, сразу давай готовый рабочий код без лишней воды.',
    defaultTemperature: 0.25,
    defaultTopK: 40,
    defaultTopP: 0.9,
    defaultMaxTokens: 2048,
    defaultEnableThinking: false,
  ),
  agent(
    id: 'agent',
    label: 'Агент / Tools',
    defaultSystemPrompt:
        'Ты — автономный агент разработки. Сначала читай код и проверяй факты, '
        'вызывай инструменты с точным JSON и делай минимальные точные правки.',
    defaultTemperature: 0.1,
    // Greedy decoding (TopK=1) matches Edge Gallery's AgentChatSamplingParamsManager
    // for dramatically more reliable tool calling on small local models.
    defaultTopK: 1,
    defaultTopP: 0.95,
    defaultMaxTokens: 2048,
    defaultEnableThinking: false,
  ),
  review(
    id: 'review',
    label: 'Код-ревью',
    defaultSystemPrompt:
        'Проверь код на реальные баги, гонки, утечки памяти, overflow в UI и дыры безопасности. '
        'Перечисли проблемы по приоритету с конкретными исправлениями.',
    defaultTemperature: 0.2,
    defaultTopK: 32,
    defaultTopP: 0.9,
    defaultMaxTokens: 2048,
    defaultEnableThinking: true,
  ),
  debug(
    id: 'debug',
    label: 'Отладка',
    defaultSystemPrompt:
        'Найди первопричину ошибки по логу или стек-трейсу. Не гадай: назови точную строку, '
        'почему она падает и как исправить минимальным патчем.',
    defaultTemperature: 0.15,
    defaultTopK: 20,
    defaultTopP: 0.9,
    defaultMaxTokens: 2048,
    defaultEnableThinking: true,
  ),
  promptLab(
    id: 'prompt_lab',
    label: 'Prompt Lab',
    defaultSystemPrompt: '',
    defaultTemperature: 0.7,
    defaultTopK: 40,
    defaultTopP: 0.95,
    defaultMaxTokens: 1024,
    defaultEnableThinking: false,
  );

  const AiTaskProfile({
    required this.id,
    required this.label,
    required this.defaultSystemPrompt,
    required this.defaultTemperature,
    required this.defaultTopK,
    required this.defaultTopP,
    required this.defaultMaxTokens,
    required this.defaultEnableThinking,
  });

  final String id;
  final String label;
  final String defaultSystemPrompt;
  final double defaultTemperature;
  final int defaultTopK;
  final double defaultTopP;
  final int defaultMaxTokens;
  final bool defaultEnableThinking;
}

class TaskPromptConfig {
  const TaskPromptConfig({
    required this.systemPrompt,
    required this.temperature,
    required this.topK,
    required this.topP,
    required this.maxTokens,
    required this.enableThinking,
    this.isCustomPrompt = false,
  });

  final String systemPrompt;
  final double temperature;
  final int topK;
  final double topP;
  final int maxTokens;
  final bool enableThinking;
  final bool isCustomPrompt;

  factory TaskPromptConfig.defaults(AiTaskProfile profile) => TaskPromptConfig(
        systemPrompt: profile.defaultSystemPrompt,
        temperature: profile.defaultTemperature,
        topK: profile.defaultTopK,
        topP: profile.defaultTopP,
        maxTokens: profile.defaultMaxTokens,
        enableThinking: profile.defaultEnableThinking,
        isCustomPrompt: false,
      );

  TaskPromptConfig copyWith({
    String? systemPrompt,
    double? temperature,
    int? topK,
    double? topP,
    int? maxTokens,
    bool? enableThinking,
    bool? isCustomPrompt,
  }) =>
      TaskPromptConfig(
        systemPrompt: systemPrompt ?? this.systemPrompt,
        temperature: temperature ?? this.temperature,
        topK: topK ?? this.topK,
        topP: topP ?? this.topP,
        maxTokens: maxTokens ?? this.maxTokens,
        enableThinking: enableThinking ?? this.enableThinking,
        isCustomPrompt: isCustomPrompt ?? this.isCustomPrompt,
      );

  Map<String, dynamic> toJson() => {
        'systemPrompt': systemPrompt,
        'temperature': temperature,
        'topK': topK,
        'topP': topP,
        'maxTokens': maxTokens,
        'enableThinking': enableThinking,
        'isCustomPrompt': isCustomPrompt,
      };

  factory TaskPromptConfig.fromJson(
    AiTaskProfile profile,
    Map<String, dynamic> json,
  ) =>
      TaskPromptConfig(
        systemPrompt:
            json['systemPrompt'] as String? ?? profile.defaultSystemPrompt,
        temperature: (json['temperature'] as num?)?.toDouble() ??
            profile.defaultTemperature,
        topK: (json['topK'] as num?)?.toInt() ?? profile.defaultTopK,
        topP: (json['topP'] as num?)?.toDouble() ?? profile.defaultTopP,
        maxTokens: (json['maxTokens'] as num?)?.toInt() ??
            profile.defaultMaxTokens,
        enableThinking: json['enableThinking'] as bool? ??
            profile.defaultEnableThinking,
        isCustomPrompt: json['isCustomPrompt'] as bool? ?? false,
      );
}

final systemPromptRepositoryProvider = NotifierProvider<
    SystemPromptRepositoryNotifier, Map<String, TaskPromptConfig>>(
  SystemPromptRepositoryNotifier.new,
);

/// Persisted repository for per-task system prompts and sampling parameters.
class SystemPromptRepositoryNotifier
    extends Notifier<Map<String, TaskPromptConfig>> {
  static const _prefsKey = 'quantum_edge_task_prompts_v1';

  @override
  Map<String, TaskPromptConfig> build() {
    final defaults = {
      for (final p in AiTaskProfile.values) p.id: TaskPromptConfig.defaults(p),
    };
    try {
      final raw = ref.watch(sharedPreferencesProvider).getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          for (final profile in AiTaskProfile.values) {
            final entry = decoded[profile.id];
            if (entry is Map) {
              defaults[profile.id] = TaskPromptConfig.fromJson(
                profile,
                entry.cast<String, dynamic>(),
              );
            }
          }
        }
      }
    } catch (_) {}
    return defaults;
  }

  TaskPromptConfig configFor(AiTaskProfile profile) =>
      state[profile.id] ?? TaskPromptConfig.defaults(profile);

  Future<void> saveConfig(AiTaskProfile profile, TaskPromptConfig config) async {
    final next = Map<String, TaskPromptConfig>.from(state)
      ..[profile.id] = config.copyWith(
        isCustomPrompt:
            config.systemPrompt.trim() != profile.defaultSystemPrompt.trim(),
      );
    state = next;
    await _persist(next);
  }

  Future<void> resetProfile(AiTaskProfile profile) async {
    final next = Map<String, TaskPromptConfig>.from(state)
      ..[profile.id] = TaskPromptConfig.defaults(profile);
    state = next;
    await _persist(next);
  }

  Future<void> _persist(Map<String, TaskPromptConfig> data) async {
    try {
      final payload = jsonEncode({
        for (final entry in data.entries) entry.key: entry.value.toJson(),
      });
      await ref.read(sharedPreferencesProvider).setString(_prefsKey, payload);
    } catch (_) {}
  }
}

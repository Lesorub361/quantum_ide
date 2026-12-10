import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/providers/data/anthropic_provider.dart';
import 'package:quantum_ide/features/providers/data/gemini_provider.dart';
import 'package:quantum_ide/features/providers/data/openai_compatible_provider.dart';
import 'package:quantum_ide/features/providers/domain/provider_types.dart';

void main() {
  group('Provider system prompt deduplication & prompt caching', () {
    test('AnthropicProvider.convertMessages does not duplicate identical system prompt', () {
      const sys = 'You are Roxum, a coding agent.';
      final (system, messages) = AnthropicProvider.convertMessages([
        ChatMessage(id: 's', role: MessageRole.system, content: sys),
        ChatMessage(id: 'u', role: MessageRole.user, content: 'hi'),
      ], sys);

      expect(system, sys);
      expect(messages, hasLength(1));
      expect(messages.single['role'], 'user');
    });

    test('AnthropicProvider.convertTools marks last tool ephemeral when enableCache is true', () {
      final tools = [
        const ProviderToolSpec(
          name: 'readFile',
          description: 'Read a file',
          parameters: {'type': 'object', 'properties': {}},
        ),
        const ProviderToolSpec(
          name: 'editFile',
          description: 'Edit a file',
          parameters: {'type': 'object', 'properties': {}},
        ),
      ];
      final cached = AnthropicProvider.convertTools(tools, enableCache: true);
      expect(cached.first.containsKey('cache_control'), isFalse);
      expect(cached.last['cache_control'], {'type': 'ephemeral'});

      final plain = AnthropicProvider.convertTools(tools);
      expect(plain.last.containsKey('cache_control'), isFalse);
    });

    test('GeminiProvider.convertMessages does not duplicate identical system prompt', () {
      const sys = 'You are Roxum, a coding agent.';
      final (system, contents) = GeminiProvider.convertMessages([
        ChatMessage(id: 's', role: MessageRole.system, content: sys),
        ChatMessage(id: 'u', role: MessageRole.user, content: 'hi'),
      ], sys);

      expect(system, sys);
      expect(contents, hasLength(1));
      expect(contents.single['role'], 'user');
    });

    test('OpenAiCompatibleProvider.convertMessages emits ephemeral cache_control when enabled', () {
      final msgs = OpenAiCompatibleProvider.convertMessages(
        [
          ChatMessage(id: 's', role: MessageRole.system, content: 'System'),
          ChatMessage(id: 'u', role: MessageRole.user, content: 'Hello'),
        ],
        cacheSystemPrompt: true,
      );
      expect(msgs.first['role'], 'system');
      expect(msgs.first['content'], [
        {
          'type': 'text',
          'text': 'System',
          'cache_control': {'type': 'ephemeral'},
        },
      ]);
      expect(msgs.last['content'], 'Hello');
    });
  });

  group('UsageInfo and RoxumUsageStats accounting', () {
    test('RoxumUsageStats sums cached, reasoning, and cost while tracking single-step context', () {
      var stats = const RoxumUsageStats();
      stats =
          stats +
          const RoxumUsageStats(
            promptTokens: 5000,
            completionTokens: 200,
            totalTokens: 5200,
            reasoningTokens: 120,
            cachedTokens: 0,
            costUsd: 0.002,
            lastContextTokens: 5200,
          );
      stats =
          stats +
          const RoxumUsageStats(
            promptTokens: 5600,
            completionTokens: 150,
            totalTokens: 5750,
            reasoningTokens: 80,
            cachedTokens: 4800,
            costUsd: 0.0005,
            lastContextTokens: 5750,
          );

      expect(stats.promptTokens, 10600);
      expect(stats.completionTokens, 350);
      expect(stats.totalTokens, 10950);
      expect(stats.reasoningTokens, 200);
      expect(stats.cachedTokens, 4800);
      expect(stats.costUsd, closeTo(0.0025, 1e-9));
      // Context window is the latest request (5750), NOT 10600.
      expect(stats.lastContextTokens, 5750);
    });
  });
}

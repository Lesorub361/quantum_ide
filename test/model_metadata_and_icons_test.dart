import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_brand_icon.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_connection.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';

void main() {
  group('RoxumModelMetadata & ModelMetadataCatalog', () {
    setUp(() {
      ModelMetadataCatalog.instance.clearForTesting();
    });

    test('parses OpenRouter meta/muse-ember-1.1:free with 1M context and all modalities', () {
      final meta = RoxumModelMetadata.parseProviderModelJson({
        'id': 'meta/muse-ember-1.1:free',
        'name': 'Meta: Muse Ember 1.1 (free)',
        'context_length': 1048576,
        'top_provider': {
          'context_length': 1048576,
          'max_completion_tokens': 943718,
        },
        'architecture': {
          'modality': 'text+image+file+audio+video->text',
          'input_modalities': ['text', 'image', 'video', 'file', 'audio'],
          'output_modalities': ['text'],
        },
        'supported_parameters': [
          'include_reasoning',
          'max_tokens',
          'reasoning',
          'reasoning_effort',
          'structured_outputs',
          'tool_choice',
          'tools',
        ],
        'pricing': {'prompt': '0', 'completion': '0'},
        'description':
            'Muse Ember is designed for complex reasoning and agentic coding workflows.',
      }, providerHint: 'OpenRouter');

      expect(meta.contextLength, 1048576);
      expect(meta.maxOutputTokens, 943718);
      expect(meta.supportsVision, isTrue);
      expect(meta.supportsAudio, isTrue);
      expect(meta.supportsVideo, isTrue);
      expect(meta.supportsFiles, isTrue);
      expect(meta.supportsReasoning, isTrue);
      expect(meta.supportsTools, isTrue);
      expect(meta.supportsCoding, isTrue);
      expect(meta.isFree, isTrue);
      expect(RoxumModelOption.formatTokenCount(meta.contextLength!), '1M');
    });

    test('parses Gemini, Groq, Mistral, and Anthropic model schemas', () {
      final gemini = RoxumModelMetadata.parseProviderModelJson({
        'name': 'models/gemini-2.5-pro',
        'displayName': 'Gemini 2.5 Pro',
        'inputTokenLimit': 1048576,
        'outputTokenLimit': 65536,
        'thinking': true,
        'supportedGenerationMethods': ['generateContent'],
      }, providerHint: 'Gemini');
      expect(gemini.contextLength, 1048576);
      expect(gemini.maxOutputTokens, 65536);
      expect(gemini.supportsReasoning, isTrue);
      expect(gemini.supportsVision, isTrue);
      expect(gemini.supportsTools, isTrue);

      final groq = RoxumModelMetadata.parseProviderModelJson({
        'id': 'llama-3.3-70b-versatile',
        'context_window': 131072,
        'max_completion_tokens': 32768,
      }, providerHint: 'Groq');
      expect(groq.contextLength, 131072);
      expect(groq.maxOutputTokens, 32768);

      final mistral = RoxumModelMetadata.parseProviderModelJson({
        'id': 'devstral-medium-2507',
        'max_context_length': 256000,
        'capabilities': {'vision': false, 'function_calling': true},
      }, providerHint: 'Mistral');
      expect(mistral.contextLength, 256000);
      expect(mistral.supportsVision, isFalse);
      expect(mistral.supportsTools, isTrue);
      expect(mistral.supportsCoding, isTrue);

      final anthropic = RoxumModelMetadata.parseProviderModelJson({
        'id': 'claude-sonnet-4-6',
        'display_name': 'Claude Sonnet 4.6',
        'max_input_tokens': 1000000,
        'max_tokens': 64000,
        'capabilities': {
          'image_input': {'supported': true},
          'thinking': {'supported': true},
        },
      }, providerHint: 'Anthropic');
      expect(anthropic.contextLength, 1000000);
      expect(anthropic.maxOutputTokens, 64000);
      expect(anthropic.supportsVision, isTrue);
      expect(anthropic.supportsReasoning, isTrue);
    });

    test('ModelMetadataCatalog fuzzy lookup enriches bare OpenAI/Anthropic/variant IDs', () {
      ModelMetadataCatalog.instance.ingestOpenRouterList([
        {
          'id': 'openai/gpt-4.1',
          'name': 'OpenAI: GPT-4.1',
          'context_length': 1047576,
          'architecture': {
            'input_modalities': ['text', 'image', 'file'],
            'output_modalities': ['text'],
          },
          'supported_parameters': ['tools'],
        },
        {
          'id': 'anthropic/claude-sonnet-4.6',
          'name': 'Anthropic: Claude Sonnet 4.6',
          'context_length': 1000000,
          'architecture': {
            'input_modalities': ['text', 'image', 'file'],
            'output_modalities': ['text'],
          },
          'supported_parameters': ['tools', 'reasoning'],
        },
        {
          'id': 'meta/muse-ember',
          'name': 'Meta: Muse Ember',
          'context_length': 1048576,
          'architecture': {
            'input_modalities': ['text', 'image', 'audio', 'video', 'file'],
            'output_modalities': ['text'],
          },
          'supported_parameters': ['tools', 'reasoning'],
        },
      ], persist: false);

      final gpt = ModelMetadataCatalog.instance.lookup(
        'gpt-4.1',
        provider: 'OpenAI',
      );
      expect(gpt?.contextLength, 1047576);
      expect(gpt?.supportsVision, isTrue);

      final claude = ModelMetadataCatalog.instance.lookup(
        'claude-sonnet-4-6-20260201',
        provider: 'Anthropic',
      );
      expect(claude?.contextLength, 1000000);
      expect(claude?.supportsReasoning, isTrue);

      final museFree = ModelMetadataCatalog.instance.lookup(
        'meta/muse-ember-1.1:free',
        provider: 'OpenRouter',
      );
      expect(museFree?.contextLength, 1048576);
      expect(museFree?.supportsAudio, isTrue);
    });

    test('AiConnection preserves per-model metadata across JSON round-trip', () {
      final conn = AiConnection(
        id: 'or-1',
        name: 'OpenRouter',
        kind: 'openai',
        baseUrl: 'https://openrouter.ai/api/v1',
        apiKey: 'test-key',
        models: const ['meta/muse-ember-1.1:free'],
        modelMetadata: const {
          'meta/muse-ember-1.1:free': RoxumModelMetadata(
            contextLength: 1048576,
            maxOutputTokens: 65536,
            supportsVision: true,
            supportsReasoning: true,
            supportsTools: true,
            supportsCoding: true,
            isFree: true,
          ),
        },
      );
      final decoded = AiConnection.decode(AiConnection.encode([conn])).single;
      final opt = RoxumModelOption.optionsForConnection(decoded).single;
      expect(opt.contextWindowTokens, 1048576);
      expect(opt.supportsVision, isTrue);
      expect(opt.supportsReasoning, isTrue);
      expect(opt.supportsCoding, isTrue);
    });

    test('RoxumUsageStats tracks last-step context separately from cumulative prompt sum', () {
      var turnUsage = const RoxumUsageStats();
      for (var step = 1; step <= 11; step++) {
        final stepPrompt = 10000 + step * 1000;
        const stepCompletion = 400;
        turnUsage =
            turnUsage +
            RoxumUsageStats(
              promptTokens: stepPrompt,
              completionTokens: stepCompletion,
              totalTokens: stepPrompt + stepCompletion,
              lastContextTokens: stepPrompt + stepCompletion,
            );
      }
      // Cumulative billed input across 11 steps is 176,000,
      // but actual context window occupancy on the last step is only 21,400!
      expect(turnUsage.promptTokens, 176000);
      expect(turnUsage.completionTokens, 4400);
      expect(turnUsage.lastContextTokens, 21400);
    });
  });

  group('AiBrandResolver', () {
    test('resolves official brand icons for models and providers without letter fallback', () {
      expect(
        AiBrandResolver.resolveModel(modelId: 'meta/muse-ember-1.1:free').lobeSlug,
        'meta-color',
      );
      expect(
        AiBrandResolver.resolveModel(modelId: 'anthropic/claude-sonnet-4.6').lobeSlug,
        'claude-color',
      );
      expect(
        AiBrandResolver.resolveModel(modelId: 'google/gemini-2.5-pro').lobeSlug,
        'gemini-color',
      );
      expect(
        AiBrandResolver.resolveModel(modelId: 'google/gemma-4-31b-it:free').lobeSlug,
        'gemma-color',
      );
      expect(
        AiBrandResolver.resolveModel(modelId: 'deepseek/deepseek-r1-0528').lobeSlug,
        'deepseek-color',
      );
      expect(
        AiBrandResolver.resolveModel(modelId: 'openai/gpt-4.1').lobeSlug,
        'openai',
      );
      expect(
        AiBrandResolver.resolveModel(modelId: 'x-ai/grok-4').lobeSlug,
        'grok',
      );
      expect(
        AiBrandResolver.resolveModel(modelId: 'moonshotai/kimi-k3').lobeSlug,
        'kimi-color',
      );
      expect(
        AiBrandResolver.resolveModel(modelId: 'z-ai/glm-5').lobeSlug,
        'chatglm-color',
      );
      expect(
        AiBrandResolver.resolveModel(modelId: '~anthropic/claude-opus-4.6').lobeSlug,
        'claude-color',
      );

      expect(
        AiBrandResolver.resolveProvider(
          provider: 'OpenRouter',
          url: 'https://openrouter.ai/api/v1/chat/completions',
        ).lobeSlug,
        'openrouter-color',
      );
      expect(
        AiBrandResolver.resolveProvider(
          provider: 'Groq',
          url: 'https://api.groq.com/openai/v1/chat/completions',
        ).lobeSlug,
        'groq',
      );
      expect(
        AiBrandResolver.resolveProvider(
          provider: 'Ollama',
          url: 'http://127.0.0.1:11434/v1/chat/completions',
        ).lobeSlug,
        'ollama',
      );
      expect(
        AiBrandResolver.resolveProvider(
          provider: 'NVIDIA NIM',
          url: 'https://integrate.api.nvidia.com/v1',
        ).lobeSlug,
        'nvidia-color',
      );
    });
  });
}

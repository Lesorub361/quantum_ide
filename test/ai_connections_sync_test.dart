import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_connection.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';

void main() {
  group('AiConnection unified legacy + explicit settings sync', () {
    test('fresh default settings do not emit a phantom local Ollama card', () {
      final fresh = SettingsState(
        customApiBaseUrl: 'http://127.0.0.1:11434/v1',
        customApiModel: 'qwen2.5-coder:7b',
      );
      expect(AiConnection.allFromSettings(fresh), isEmpty);
    });

    test('legacy OpenRouter key surfaces in Providers UI and preserves model IDs', () {
      final legacy = SettingsState(
        openrouterApiKey: 'sk-or-v1-1234567890abcdef',
      );

      final connections = AiConnection.allFromSettings(legacy);
      expect(connections, hasLength(1));
      final or = connections.first;
      expect(or.id, 'legacy-openrouter');
      expect(or.isLegacy, isTrue);
      expect(or.discoverAllModels, isTrue);
      expect(or.kindLabel, 'OpenAI Compatible');
      expect(or.maskedApiKey, 'sk-o•••cdef');
      expect(
        or.matchesModelId('openrouter:qwen/qwen-2.5-coder-32b-instruct'),
        isTrue,
      );

      final options = RoxumModelOption.fromSettings(legacy);
      expect(
        options.any((m) => m.id == 'openrouter:qwen/qwen-2.5-coder-32b-instruct'),
        isTrue,
      );
      expect(
        AiConnection.findForModelInSettings(
          'openrouter:qwen/qwen-2.5-coder-32b-instruct',
          legacy,
        )?.id,
        'legacy-openrouter',
      );
      expect(
        AiConnection.findOpenRouterApiKey(legacy),
        'sk-or-v1-1234567890abcdef',
      );
    });

    test('adding explicit Claude Compatible does not hide legacy OpenRouter key', () {
      final claude = AiConnection(
        id: 'claude-custom-1',
        name: 'Claude Proxy',
        kind: 'anthropic',
        baseUrl: 'https://proxy.example.com',
        apiKey: 'sk-ant-9999',
        models: const ['claude-sonnet-4-20250514'],
      );
      final mixed = SettingsState(
        openrouterApiKey: 'sk-or-v1-abcdef1234',
        aiConnectionsJson: AiConnection.encode([claude]),
      );

      final all = AiConnection.allFromSettings(mixed);
      expect(all.map((c) => c.id), containsAll(['claude-custom-1', 'legacy-openrouter']));

      final options = RoxumModelOption.fromSettings(mixed);
      expect(
        options.any((m) => m.id == 'anthropic:claude-custom-1:claude-sonnet-4-20250514'),
        isTrue,
      );
      expect(
        options.any((m) => m.id == 'openrouter:qwen/qwen-2.5-coder-32b-instruct'),
        isTrue,
      );
    });

    test('explicit connection with same endpoint + key deduplicates legacy slot', () {
      final explicitOr = AiConnection(
        id: 'user-openrouter',
        name: 'My OpenRouter',
        kind: 'openai',
        baseUrl: 'https://openrouter.ai/api/v1/',
        apiKey: 'sk-or-v1-samekey',
        models: const ['openrouter/free'],
        discoverAllModels: true,
      );
      final settings = SettingsState(
        openrouterApiKey: 'sk-or-v1-samekey',
        aiConnectionsJson: AiConnection.encode([explicitOr]),
      );

      final all = AiConnection.allFromSettings(settings);
      expect(all, hasLength(1));
      expect(all.first.id, 'user-openrouter');
      expect(all.first.discoverAllModels, isTrue);
    });

    test('discoverAllModels and OpenRouter key lookup work after migration', () {
      final migrated = AiConnection(
        id: 'legacy-openrouter',
        name: 'OpenRouter',
        kind: 'openai',
        baseUrl: 'https://openrouter.ai/api/v1',
        apiKey: 'sk-or-v1-migrated99',
        models: const ['openrouter/free'],
        discoverAllModels: true,
      );
      final encoded = AiConnection.encode([migrated]);
      final decoded = AiConnection.decode(encoded);
      expect(decoded, hasLength(1));
      expect(decoded.first.discoverAllModels, isTrue);

      final migratedSettings = SettingsState(
        openrouterApiKey: '',
        aiConnectionsJson: encoded,
      );
      expect(
        AiConnection.findOpenRouterApiKey(migratedSettings),
        'sk-or-v1-migrated99',
      );
    });

    test('explicitly customized local server URL appears in legacy connections', () {
      final customLan = SettingsState(
        customApiBaseUrl: 'http://192.168.1.42:11434/v1',
        customApiModel: 'qwen3-coder:32b',
      );
      final all = AiConnection.allFromSettings(customLan);
      expect(all, hasLength(1));
      expect(all.first.id, 'legacy-custom');
      expect(all.first.baseUrl, 'http://192.168.1.42:11434/v1');
    });
  });
}

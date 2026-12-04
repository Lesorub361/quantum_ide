import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/providers/data/anthropic_provider.dart';
import 'package:quantum_ide/features/providers/data/gemini_provider.dart';
import 'package:quantum_ide/features/providers/data/openai_compatible_provider.dart';
import 'package:quantum_ide/features/providers/domain/ai_provider.dart';
import 'package:quantum_ide/features/providers/domain/provider_types.dart';

/// Создаёт клиент провайдера под выбранную модель (общий для чата-агента и
/// инлайн-автодополнения).
AIProvider buildProviderForModel(RoxumModelOption model) {
  switch (model.method) {
    case RoxumToolCallingMethod.anthropicMessages:
      return AnthropicProvider(
        configId: model.id,
        baseUrl: 'https://api.anthropic.com',
        apiKey: model.apiKey,
      );
    case RoxumToolCallingMethod.geminiFunctionCalling:
      return GeminiProvider(
        configId: model.id,
        baseUrl: 'https://generativelanguage.googleapis.com',
        apiKey: model.apiKey,
      );
    case RoxumToolCallingMethod.openAiCompatible:
      final p = model.provider.toLowerCase();
      final ProviderType providerType;
      if (p.contains('openrouter') || model.url.contains('openrouter.ai')) {
        providerType = ProviderType.openrouter;
      } else if (p == 'openai') {
        providerType = ProviderType.openai;
      } else if (p == 'groq') {
        providerType = ProviderType.groq;
      } else if (p.contains('nvidia')) {
        providerType = ProviderType.nvidia;
      } else if (p.contains('ollama')) {
        providerType = ProviderType.ollama;
      } else {
        providerType = ProviderType.custom;
      }
      return OpenAiCompatibleProvider(
        configId: model.id,
        type: providerType,
        baseUrl: RoxumModelOption.normalizeOpenAiBaseUrl(model.url),
        apiKey: model.apiKey,
      );
  }
}

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';

/// Descriptor for a resolved AI brand (model lab or API provider).
class AiBrandSpec {
  final String key;

  /// Verified filename stem inside `@lobehub/icons-static-png@2.13.0/{dark|light}/{slug}.png`.
  /// Null when no official PNG exists (uses crisp vector fallback immediately).
  final String? lobeSlug;
  final Color accent;
  final IconData fallbackIcon;

  const AiBrandSpec({
    required this.key,
    required this.lobeSlug,
    required this.accent,
    required this.fallbackIcon,
  });
}

/// Resolves official brand icons for both AI models (by model ID / author) and
/// API providers (by provider name / URL / kind), with disk + memory caching
/// and crisp vector fallbacks (never 2-letter monograms).
class AiBrandResolver {
  static const _cdnVersion = '2.13.0';

  /// Verified slugs from `@lobehub/icons-static-png@2.13.0` (`-color` used
  /// where available; monochrome icons auto-adapt via `/dark/` vs `/light/`).
  static const Map<String, AiBrandSpec> specs = {
    // ── Model labs / families ──────────────────────────────────────────────
    'openai': AiBrandSpec(
      key: 'openai',
      lobeSlug: 'openai',
      accent: Color(0xFF10A37F),
      fallbackIcon: LucideIcons.aperture,
    ),
    'claude': AiBrandSpec(
      key: 'claude',
      lobeSlug: 'claude-color',
      accent: Color(0xFFD97757),
      fallbackIcon: LucideIcons.sun,
    ),
    'anthropic': AiBrandSpec(
      key: 'anthropic',
      lobeSlug: 'anthropic',
      accent: Color(0xFFD97757),
      fallbackIcon: LucideIcons.sun,
    ),
    'gemini': AiBrandSpec(
      key: 'gemini',
      lobeSlug: 'gemini-color',
      accent: Color(0xFF4285F4),
      fallbackIcon: LucideIcons.sparkles,
    ),
    'gemma': AiBrandSpec(
      key: 'gemma',
      lobeSlug: 'gemma-color',
      accent: Color(0xFF5B8DEF),
      fallbackIcon: LucideIcons.gem,
    ),
    'google': AiBrandSpec(
      key: 'google',
      lobeSlug: 'google-color',
      accent: Color(0xFF4285F4),
      fallbackIcon: LucideIcons.sparkles,
    ),
    'meta': AiBrandSpec(
      key: 'meta',
      lobeSlug: 'meta-color',
      accent: Color(0xFF0082FB),
      fallbackIcon: LucideIcons.infinity,
    ),
    'llama': AiBrandSpec(
      key: 'llama',
      lobeSlug: 'meta-color',
      accent: Color(0xFF0082FB),
      fallbackIcon: LucideIcons.infinity,
    ),
    'deepseek': AiBrandSpec(
      key: 'deepseek',
      lobeSlug: 'deepseek-color',
      accent: Color(0xFF4D6BFE),
      fallbackIcon: LucideIcons.waves,
    ),
    'mistral': AiBrandSpec(
      key: 'mistral',
      lobeSlug: 'mistral-color',
      accent: Color(0xFFFF7000),
      fallbackIcon: LucideIcons.wind,
    ),
    'qwen': AiBrandSpec(
      key: 'qwen',
      lobeSlug: 'qwen-color',
      accent: Color(0xFF6C4CF1),
      fallbackIcon: LucideIcons.orbit,
    ),
    'alibaba': AiBrandSpec(
      key: 'alibaba',
      lobeSlug: 'alibaba-color',
      accent: Color(0xFFFF6A00),
      fallbackIcon: LucideIcons.cloud,
    ),
    'grok': AiBrandSpec(
      key: 'grok',
      lobeSlug: 'grok',
      accent: Color(0xFFE2E8F0),
      fallbackIcon: LucideIcons.slash,
    ),
    'xai': AiBrandSpec(
      key: 'xai',
      lobeSlug: 'xai',
      accent: Color(0xFFE2E8F0),
      fallbackIcon: LucideIcons.slash,
    ),
    'nvidia': AiBrandSpec(
      key: 'nvidia',
      lobeSlug: 'nvidia-color',
      accent: Color(0xFF76B900),
      fallbackIcon: LucideIcons.cpu,
    ),
    'microsoft': AiBrandSpec(
      key: 'microsoft',
      lobeSlug: 'microsoft-color',
      accent: Color(0xFF00A4EF),
      fallbackIcon: LucideIcons.layout_grid,
    ),
    'phi': AiBrandSpec(
      key: 'phi',
      lobeSlug: 'microsoft-color',
      accent: Color(0xFF00BCF2),
      fallbackIcon: LucideIcons.layout_grid,
    ),
    'cohere': AiBrandSpec(
      key: 'cohere',
      lobeSlug: 'cohere-color',
      accent: Color(0xFF39594D),
      fallbackIcon: LucideIcons.layers,
    ),
    'perplexity': AiBrandSpec(
      key: 'perplexity',
      lobeSlug: 'perplexity-color',
      accent: Color(0xFF20808D),
      fallbackIcon: LucideIcons.compass,
    ),
    'kimi': AiBrandSpec(
      key: 'kimi',
      lobeSlug: 'kimi-color',
      accent: Color(0xFF2563EB),
      fallbackIcon: LucideIcons.moon,
    ),
    'moonshot': AiBrandSpec(
      key: 'moonshot',
      lobeSlug: 'moonshot',
      accent: Color(0xFF38BDF8),
      fallbackIcon: LucideIcons.moon,
    ),
    'zai': AiBrandSpec(
      key: 'zai',
      lobeSlug: 'zai',
      accent: Color(0xFF3B82F6),
      fallbackIcon: LucideIcons.zap,
    ),
    'zhipu': AiBrandSpec(
      key: 'zhipu',
      lobeSlug: 'zhipu-color',
      accent: Color(0xFF3B82F6),
      fallbackIcon: LucideIcons.zap,
    ),
    'chatglm': AiBrandSpec(
      key: 'chatglm',
      lobeSlug: 'chatglm-color',
      accent: Color(0xFF3B82F6),
      fallbackIcon: LucideIcons.zap,
    ),
    'minimax': AiBrandSpec(
      key: 'minimax',
      lobeSlug: 'minimax-color',
      accent: Color(0xFFF43F5E),
      fallbackIcon: LucideIcons.radio,
    ),
    'bytedance': AiBrandSpec(
      key: 'bytedance',
      lobeSlug: 'bytedance-color',
      accent: Color(0xFF3C8CFF),
      fallbackIcon: LucideIcons.activity,
    ),
    'doubao': AiBrandSpec(
      key: 'doubao',
      lobeSlug: 'doubao-color',
      accent: Color(0xFF3C8CFF),
      fallbackIcon: LucideIcons.message_circle,
    ),
    'baidu': AiBrandSpec(
      key: 'baidu',
      lobeSlug: 'baidu-color',
      accent: Color(0xFF2932E1),
      fallbackIcon: LucideIcons.paw_print,
    ),
    'stepfun': AiBrandSpec(
      key: 'stepfun',
      lobeSlug: 'stepfun-color',
      accent: Color(0xFF0EA5E9),
      fallbackIcon: LucideIcons.footprints,
    ),
    'tencent': AiBrandSpec(
      key: 'tencent',
      lobeSlug: 'tencent-color',
      accent: Color(0xFF0052D9),
      fallbackIcon: LucideIcons.cloud,
    ),
    'hunyuan': AiBrandSpec(
      key: 'hunyuan',
      lobeSlug: 'hunyuan-color',
      accent: Color(0xFF0052D9),
      fallbackIcon: LucideIcons.orbit,
    ),
    'xiaomi': AiBrandSpec(
      key: 'xiaomi',
      lobeSlug: 'xiaomimimo',
      accent: Color(0xFFFF6900),
      fallbackIcon: LucideIcons.cpu,
    ),
    'amazon': AiBrandSpec(
      key: 'amazon',
      lobeSlug: 'nova-color',
      accent: Color(0xFFFF9900),
      fallbackIcon: LucideIcons.sparkles,
    ),
    'nova': AiBrandSpec(
      key: 'nova',
      lobeSlug: 'nova-color',
      accent: Color(0xFFFF9900),
      fallbackIcon: LucideIcons.sparkles,
    ),
    'ibm': AiBrandSpec(
      key: 'ibm',
      lobeSlug: 'ibm',
      accent: Color(0xFF0F62FE),
      fallbackIcon: LucideIcons.blocks,
    ),
    'nous': AiBrandSpec(
      key: 'nous',
      lobeSlug: 'nousresearch',
      accent: Color(0xFFA855F7),
      fallbackIcon: LucideIcons.brain,
    ),
    'liquid': AiBrandSpec(
      key: 'liquid',
      lobeSlug: 'liquid',
      accent: Color(0xFF06B6D4),
      fallbackIcon: LucideIcons.droplet,
    ),
    'reka': AiBrandSpec(
      key: 'reka',
      lobeSlug: 'reka',
      accent: Color(0xFF6366F1),
      fallbackIcon: LucideIcons.diamond,
    ),
    'ai21': AiBrandSpec(
      key: 'ai21',
      lobeSlug: 'ai21',
      accent: Color(0xFFEC4899),
      fallbackIcon: LucideIcons.hexagon,
    ),
    'inflection': AiBrandSpec(
      key: 'inflection',
      lobeSlug: 'inflection',
      accent: Color(0xFF10B981),
      fallbackIcon: LucideIcons.circle_dot,
    ),
    'upstage': AiBrandSpec(
      key: 'upstage',
      lobeSlug: 'upstage-color',
      accent: Color(0xFF6366F1),
      fallbackIcon: LucideIcons.sun,
    ),
    'arcee': AiBrandSpec(
      key: 'arcee',
      lobeSlug: 'arcee-color',
      accent: Color(0xFF8B5CF6),
      fallbackIcon: LucideIcons.network,
    ),
    'inception': AiBrandSpec(
      key: 'inception',
      lobeSlug: 'inception',
      accent: Color(0xFF38BDF8),
      fallbackIcon: LucideIcons.atom,
    ),
    'morph': AiBrandSpec(
      key: 'morph',
      lobeSlug: 'morph-color',
      accent: Color(0xFF14B8A6),
      fallbackIcon: LucideIcons.shapes,
    ),
    'relace': AiBrandSpec(
      key: 'relace',
      lobeSlug: 'relace',
      accent: Color(0xFF6366F1),
      fallbackIcon: LucideIcons.code,
    ),
    'sakana': AiBrandSpec(
      key: 'sakana',
      lobeSlug: 'sakana-color',
      accent: Color(0xFFEF4444),
      fallbackIcon: LucideIcons.fish,
    ),
    'internlm': AiBrandSpec(
      key: 'internlm',
      lobeSlug: 'internlm-color',
      accent: Color(0xFF2563EB),
      fallbackIcon: LucideIcons.cpu,
    ),
    'yi': AiBrandSpec(
      key: 'yi',
      lobeSlug: 'yi-color',
      accent: Color(0xFF0EA5E9),
      fallbackIcon: LucideIcons.orbit,
    ),
    'flux': AiBrandSpec(
      key: 'flux',
      lobeSlug: 'flux',
      accent: Color(0xFFF472B6),
      fallbackIcon: LucideIcons.image,
    ),
    'stability': AiBrandSpec(
      key: 'stability',
      lobeSlug: 'stability-color',
      accent: Color(0xFFA855F7),
      fallbackIcon: LucideIcons.image,
    ),
    'midjourney': AiBrandSpec(
      key: 'midjourney',
      lobeSlug: 'midjourney',
      accent: Color(0xFF6366F1),
      fallbackIcon: LucideIcons.image,
    ),
    'ideogram': AiBrandSpec(
      key: 'ideogram',
      lobeSlug: 'ideogram',
      accent: Color(0xFFEC4899),
      fallbackIcon: LucideIcons.image,
    ),
    'recraft': AiBrandSpec(
      key: 'recraft',
      lobeSlug: 'recraft',
      accent: Color(0xFFF97316),
      fallbackIcon: LucideIcons.palette,
    ),
    'sora': AiBrandSpec(
      key: 'sora',
      lobeSlug: 'sora-color',
      accent: Color(0xFF38BDF8),
      fallbackIcon: LucideIcons.video,
    ),
    'luma': AiBrandSpec(
      key: 'luma',
      lobeSlug: 'luma-color',
      accent: Color(0xFF818CF8),
      fallbackIcon: LucideIcons.video,
    ),
    'runway': AiBrandSpec(
      key: 'runway',
      lobeSlug: 'runway',
      accent: Color(0xFF22C55E),
      fallbackIcon: LucideIcons.video,
    ),
    'kling': AiBrandSpec(
      key: 'kling',
      lobeSlug: 'kling-color',
      accent: Color(0xFF10B981),
      fallbackIcon: LucideIcons.video,
    ),
    'longcat': AiBrandSpec(
      key: 'longcat',
      lobeSlug: 'longcat-color',
      accent: Color(0xFFF59E0B),
      fallbackIcon: LucideIcons.cat,
    ),

    // ── Providers & Gateways ───────────────────────────────────────────────
    'openrouter': AiBrandSpec(
      key: 'openrouter',
      lobeSlug: 'openrouter-color',
      accent: Color(0xFF6467F2),
      fallbackIcon: LucideIcons.git_fork,
    ),
    'groq': AiBrandSpec(
      key: 'groq',
      lobeSlug: 'groq',
      accent: Color(0xFFF55036),
      fallbackIcon: LucideIcons.zap,
    ),
    'ollama': AiBrandSpec(
      key: 'ollama',
      lobeSlug: 'ollama',
      accent: Color(0xFF9CA3AF),
      fallbackIcon: LucideIcons.terminal,
    ),
    'together': AiBrandSpec(
      key: 'together',
      lobeSlug: 'together-color',
      accent: Color(0xFF0F6FFF),
      fallbackIcon: LucideIcons.network,
    ),
    'fireworks': AiBrandSpec(
      key: 'fireworks',
      lobeSlug: 'fireworks-color',
      accent: Color(0xFF7C3AED),
      fallbackIcon: LucideIcons.flame,
    ),
    'huggingface': AiBrandSpec(
      key: 'huggingface',
      lobeSlug: 'huggingface-color',
      accent: Color(0xFFFFD21E),
      fallbackIcon: LucideIcons.smile,
    ),
    'deepinfra': AiBrandSpec(
      key: 'deepinfra',
      lobeSlug: 'deepinfra-color',
      accent: Color(0xFF3B82F6),
      fallbackIcon: LucideIcons.server,
    ),
    'cerebras': AiBrandSpec(
      key: 'cerebras',
      lobeSlug: 'cerebras-color',
      accent: Color(0xFFFF6B35),
      fallbackIcon: LucideIcons.cpu,
    ),
    'sambanova': AiBrandSpec(
      key: 'sambanova',
      lobeSlug: 'sambanova-color',
      accent: Color(0xFFEC4899),
      fallbackIcon: LucideIcons.cpu,
    ),
    'siliconcloud': AiBrandSpec(
      key: 'siliconcloud',
      lobeSlug: 'siliconcloud-color',
      accent: Color(0xFF6366F1),
      fallbackIcon: LucideIcons.cloud,
    ),
    'hyperbolic': AiBrandSpec(
      key: 'hyperbolic',
      lobeSlug: 'hyperbolic-color',
      accent: Color(0xFF38BDF8),
      fallbackIcon: LucideIcons.orbit,
    ),
    'novita': AiBrandSpec(
      key: 'novita',
      lobeSlug: 'novita-color',
      accent: Color(0xFF22C55E),
      fallbackIcon: LucideIcons.sparkles,
    ),
    'chutes': AiBrandSpec(
      key: 'chutes',
      lobeSlug: 'chutes',
      accent: Color(0xFF38BDF8),
      fallbackIcon: LucideIcons.cloud,
    ),
    'venice': AiBrandSpec(
      key: 'venice',
      lobeSlug: 'venice-color',
      accent: Color(0xFFEF4444),
      fallbackIcon: LucideIcons.shield,
    ),
    'lmstudio': AiBrandSpec(
      key: 'lmstudio',
      lobeSlug: 'lmstudio',
      accent: Color(0xFF6366F1),
      fallbackIcon: LucideIcons.hard_drive,
    ),
    'vllm': AiBrandSpec(
      key: 'vllm',
      lobeSlug: 'vllm-color',
      accent: Color(0xFF38BDF8),
      fallbackIcon: LucideIcons.server,
    ),
    'opencode': AiBrandSpec(
      key: 'opencode',
      lobeSlug: 'opencode',
      accent: Color(0xFF10B981),
      fallbackIcon: LucideIcons.terminal,
    ),
    'bedrock': AiBrandSpec(
      key: 'bedrock',
      lobeSlug: 'bedrock-color',
      accent: Color(0xFFFF9900),
      fallbackIcon: LucideIcons.layers,
    ),
    'vertexai': AiBrandSpec(
      key: 'vertexai',
      lobeSlug: 'vertexai-color',
      accent: Color(0xFF4285F4),
      fallbackIcon: LucideIcons.sparkles,
    ),
    'azure': AiBrandSpec(
      key: 'azure',
      lobeSlug: 'azure-color',
      accent: Color(0xFF0078D4),
      fallbackIcon: LucideIcons.cloud,
    ),
    'github': AiBrandSpec(
      key: 'github',
      lobeSlug: 'github',
      accent: Color(0xFFE2E8F0),
      fallbackIcon: LucideIcons.git_branch,
    ),
    'cloudflare': AiBrandSpec(
      key: 'cloudflare',
      lobeSlug: 'cloudflare-color',
      accent: Color(0xFFF38020),
      fallbackIcon: LucideIcons.cloud,
    ),
    'vercel': AiBrandSpec(
      key: 'vercel',
      lobeSlug: 'vercel',
      accent: Color(0xFFE2E8F0),
      fallbackIcon: LucideIcons.triangle,
    ),
    'poe': AiBrandSpec(
      key: 'poe',
      lobeSlug: 'poe-color',
      accent: Color(0xFF7C3AED),
      fallbackIcon: LucideIcons.message_square,
    ),
    'local': AiBrandSpec(
      key: 'local',
      lobeSlug: 'ollama',
      accent: Color(0xFF94A3B8),
      fallbackIcon: LucideIcons.server,
    ),
    'custom': AiBrandSpec(
      key: 'custom',
      lobeSlug: null,
      accent: Color(0xFF6366F1),
      fallbackIcon: LucideIcons.sparkles,
    ),
  };

  static AiBrandSpec specForKey(String key) =>
      specs[key] ?? specs['custom']!;

  static String? iconUrl(AiBrandSpec spec, {required bool isDark}) {
    final slug = spec.lobeSlug;
    if (slug == null || slug.isEmpty) return null;
    final themeDir = isDark ? 'dark' : 'light';
    return 'https://cdn.jsdelivr.net/npm/@lobehub/icons-static-png@$_cdnVersion/$themeDir/$slug.png';
  }

  /// Resolves the model's own lab/family brand (e.g. `meta` for `meta/muse-ember-1.1:free`,
  /// `claude` for `anthropic/claude-sonnet-4.6`, `gemini` for `google/gemini-2.5-pro`).
  static AiBrandSpec resolveModel({
    required String modelId,
    String name = '',
    String provider = '',
    String url = '',
    bool isLocal = false,
  }) {
    return specForKey(
      resolveModelFamily(
        modelId: modelId,
        name: name,
        provider: provider,
        url: url,
        isLocal: isLocal,
      ),
    );
  }

  /// Resolves the hosting API provider's brand (e.g. `openrouter`, `openai`,
  /// `anthropic`, `gemini`, `deepseek`, `groq`, `ollama`, `nvidia`, ...).
  static AiBrandSpec resolveProvider({
    String provider = '',
    String url = '',
    String kind = '',
  }) {
    return specForKey(
      resolveProviderFamily(provider: provider, url: url, kind: kind),
    );
  }

  /// Maps any model ID (including OpenRouter `vendor/model` or `~vendor/model`)
  /// to a canonical brand key present in [specs].
  static String resolveModelFamily({
    required String modelId,
    String name = '',
    String provider = '',
    String url = '',
    bool isLocal = false,
  }) {
    final cleanId = modelId.trim().toLowerCase().replaceFirst(RegExp(r'^~+'), '');
    final slash = cleanId.indexOf('/');
    final prefix = slash > 0 ? cleanId.substring(0, slash) : '';
    final m = '$cleanId ${name.toLowerCase()}';

    // 1. Specific model families take precedence over author prefix
    //    (e.g. `google/gemma-4` -> `gemma`, `google/gemini-2.5` -> `gemini`,
    //    `anthropic/claude-4` -> `claude`, `openai/sora` -> `sora`).
    if (m.contains('claude')) return 'claude';
    if (m.contains('gemini')) return 'gemini';
    if (m.contains('gemma')) return 'gemma';
    if (m.contains('sora')) return 'sora';
    if (m.contains('gpt') ||
        m.contains('chatgpt') ||
        m.contains('codex') ||
        m.contains('dall-e') ||
        RegExp(r'(^|[/:\s_-])o[134]($|[-._:\s])').hasMatch(cleanId)) {
      return 'openai';
    }
    if (m.contains('deepseek')) return 'deepseek';
    if (m.contains('grok')) return 'grok';
    if (m.contains('qwen') || m.contains('qwq') || m.contains('wan2')) {
      return 'qwen';
    }
    if (m.contains('mistral') ||
        m.contains('codestral') ||
        m.contains('devstral') ||
        m.contains('magistral') ||
        m.contains('pixtral') ||
        m.contains('ministral') ||
        m.contains('mixtral')) {
      return 'mistral';
    }
    if (m.contains('llama') || m.contains('muse-') || m.contains('muse ')) {
      return 'meta';
    }
    if (m.contains('kimi') || m.contains('moonshot')) return 'kimi';
    if (m.contains('glm') || m.contains('chatglm')) return 'chatglm';
    if (m.contains('minimax')) return 'minimax';
    if (m.contains('nemotron')) return 'nvidia';
    if (m.contains('phi-') || m.contains('phi3') || m.contains('phi4')) {
      return 'phi';
    }
    if (m.contains('command-r') ||
        m.contains('command-a') ||
        m.contains('cohere')) {
      return 'cohere';
    }
    if (m.contains('sonar') || m.contains('perplexity')) return 'perplexity';
    if (m.contains('doubao') || m.contains('seed-')) return 'doubao';
    if (m.contains('ernie') || m.contains('wenxin')) return 'baidu';
    if (m.contains('hunyuan')) return 'hunyuan';
    if (m.contains('mimo')) return 'xiaomi';
    if (m.contains('granite')) return 'ibm';
    if (m.contains('nova-') || m.contains('amazon/nova')) return 'nova';
    if (m.contains('hermes')) return 'nous';
    if (m.contains('lfm')) return 'liquid';
    if (m.contains('jamba')) return 'ai21';
    if (m.contains('solar')) return 'upstage';
    if (m.contains('mercury')) return 'inception';
    if (m.contains('internlm') || m.contains('internvl')) return 'internlm';
    if (m.contains('flux')) return 'flux';
    if (m.contains('stable-diffusion') || m.contains('sdxl') || m.contains('sd3')) {
      return 'stability';
    }
    if (m.contains('midjourney')) return 'midjourney';
    if (m.contains('ideogram')) return 'ideogram';
    if (m.contains('recraft')) return 'recraft';
    if (m.contains('luma')) return 'luma';
    if (m.contains('runway')) return 'runway';
    if (m.contains('kling')) return 'kling';
    if (m.contains('longcat')) return 'longcat';

    // 2. Author prefix match (OpenRouter / NVIDIA NIM / Together `vendor/model`).
    switch (prefix) {
      case 'openai':
        return 'openai';
      case 'anthropic':
        return 'claude';
      case 'google':
        return 'google';
      case 'meta':
      case 'meta-llama':
        return 'meta';
      case 'deepseek':
      case 'deepseek-ai':
      case 'tngtech':
        return 'deepseek';
      case 'mistralai':
        return 'mistral';
      case 'qwen':
        return 'qwen';
      case 'alibaba':
        return 'alibaba';
      case 'x-ai':
        return 'xai';
      case 'nvidia':
        return 'nvidia';
      case 'microsoft':
        return 'microsoft';
      case 'cohere':
        return 'cohere';
      case 'perplexity':
        return 'perplexity';
      case 'moonshotai':
        return 'kimi';
      case 'z-ai':
      case 'thudm':
        return 'zai';
      case 'minimax':
        return 'minimax';
      case 'bytedance':
      case 'bytedance-seed':
        return 'bytedance';
      case 'baidu':
        return 'baidu';
      case 'stepfun':
        return 'stepfun';
      case 'tencent':
        return 'tencent';
      case 'xiaomi':
        return 'xiaomi';
      case 'amazon':
        return 'nova';
      case 'ibm':
      case 'ibm-granite':
        return 'ibm';
      case 'nousresearch':
        return 'nous';
      case 'liquid':
        return 'liquid';
      case 'rekaai':
        return 'reka';
      case 'ai21':
        return 'ai21';
      case 'inflection':
        return 'inflection';
      case 'upstage':
        return 'upstage';
      case 'arcee':
      case 'arcee-ai':
        return 'arcee';
      case 'inception':
        return 'inception';
      case 'morph':
        return 'morph';
      case 'relace':
        return 'relace';
      case 'sakana':
        return 'sakana';
      case '01-ai':
        return 'yi';
      case 'fireworks':
        return 'fireworks';
      case 'openrouter':
        return 'openrouter';
    }

    // 3. Fall back to hosting provider brand if the model is vendor-native.
    final prov = resolveProviderFamily(provider: provider, url: url);
    if (prov != 'openrouter' && prov != 'custom') return prov;
    if (isLocal) return 'local';
    if (prov == 'openrouter') return 'openrouter';
    return 'custom';
  }

  static String resolveProviderFamily({
    String provider = '',
    String url = '',
    String kind = '',
  }) {
    final p = provider.toLowerCase();
    final u = url.toLowerCase();
    final k = kind.toLowerCase();

    if (u.contains('openrouter.ai') || p.contains('openrouter')) {
      return 'openrouter';
    }
    if (u.contains('api.openai.com') || p.contains('openai') || k == 'responses') {
      return 'openai';
    }
    if (u.contains('anthropic.com') ||
        p.contains('anthropic') ||
        p.contains('claude') ||
        k == 'anthropic') {
      return 'anthropic';
    }
    if (u.contains('generativelanguage.googleapis.com') ||
        p.contains('gemini') ||
        k == 'gemini') {
      return 'gemini';
    }
    if (u.contains('vertexai') || p.contains('vertex')) return 'vertexai';
    if (u.contains('api.deepseek.com') || p.contains('deepseek')) {
      return 'deepseek';
    }
    if (u.contains('api.groq.com') || p.contains('groq')) return 'groq';
    if (u.contains('api.x.ai') || p.contains('xai') || p.contains('x.ai')) {
      return 'xai';
    }
    if (u.contains('mistral.ai') || p.contains('mistral')) return 'mistral';
    if (u.contains('nvidia.com') || p.contains('nvidia')) return 'nvidia';
    if (u.contains('together.xyz') || p.contains('together')) return 'together';
    if (u.contains('fireworks.ai') || p.contains('fireworks')) {
      return 'fireworks';
    }
    if (u.contains('deepinfra.com') || p.contains('deepinfra')) {
      return 'deepinfra';
    }
    if (u.contains('cerebras.ai') || p.contains('cerebras')) return 'cerebras';
    if (u.contains('sambanova.ai') || p.contains('sambanova')) {
      return 'sambanova';
    }
    if (u.contains('siliconflow') || p.contains('silicon')) {
      return 'siliconcloud';
    }
    if (u.contains('huggingface.co') || p.contains('hugging')) {
      return 'huggingface';
    }
    if (u.contains('hyperbolic') || p.contains('hyperbolic')) {
      return 'hyperbolic';
    }
    if (u.contains('novita.ai') || p.contains('novita')) return 'novita';
    if (u.contains('chutes.ai') || p.contains('chutes')) return 'chutes';
    if (u.contains('venice.ai') || p.contains('venice')) return 'venice';
    if (u.contains('opencode.ai') || p.contains('opencode')) return 'opencode';
    if (u.contains('moonshot') || p.contains('moonshot') || p.contains('kimi')) {
      return 'kimi';
    }
    if (u.contains('bigmodel.cn') ||
        u.contains('z.ai') ||
        p.contains('zhipu') ||
        p.contains('z.ai')) {
      return 'zhipu';
    }
    if (u.contains('dashscope') || p.contains('qwen') || p.contains('alibaba')) {
      return 'qwen';
    }
    if (u.contains('minimax') || p.contains('minimax')) return 'minimax';
    if (u.contains('perplexity.ai') || p.contains('perplexity')) {
      return 'perplexity';
    }
    if (u.contains('cohere') || p.contains('cohere')) return 'cohere';
    if (u.contains('azure.com') || p.contains('azure')) return 'azure';
    if (u.contains('bedrock') || p.contains('bedrock') || p.contains('aws')) {
      return 'bedrock';
    }
    if (u.contains('models.inference.ai.azure.com') ||
        u.contains('github') ||
        p.contains('github')) {
      return 'github';
    }
    if (u.contains('cloudflare') || p.contains('cloudflare')) {
      return 'cloudflare';
    }
    if (u.contains('vercel') || p.contains('vercel')) return 'vercel';
    if (u.contains(':1234') || p.contains('lm studio') || p.contains('lmstudio')) {
      return 'lmstudio';
    }
    if (p.contains('vllm')) return 'vllm';
    if (u.contains(':11434') || p.contains('ollama')) return 'ollama';
    if (p.contains('local') ||
        p.contains('локальн') ||
        u.contains('localhost') ||
        u.contains('127.0.0.1') ||
        u.contains('192.168.') ||
        u.contains(':8080')) {
      return 'local';
    }
    if (k == 'openai') return 'openai';
    return 'custom';
  }
}

/// Memory + disk PNG cache for AI brand logos so each icon downloads at most
/// once and renders offline instantaneously thereafter.
class _BrandIconCache {
  static final _BrandIconCache instance = _BrandIconCache._();
  _BrandIconCache._();

  final Map<String, Uint8List> _mem = {};
  final Set<String> _failed = {};
  final Map<String, Future<Uint8List?>> _inFlight = {};
  Directory? _cacheDir;
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 8),
      responseType: ResponseType.bytes,
    ),
  );

  Uint8List? peek(String cacheKey) => _mem[cacheKey];

  Future<Directory?> _ensureDir() async {
    if (_cacheDir != null) return _cacheDir;
    try {
      final tmp = await getTemporaryDirectory();
      final dir = Directory(p.join(tmp.path, 'ai_brand_icons_v1'));
      if (!dir.existsSync()) dir.createSync(recursive: true);
      _cacheDir = dir;
      return dir;
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List?> fetch(String cacheKey, String url) {
    final memHit = _mem[cacheKey];
    if (memHit != null) return Future.value(memHit);
    if (_failed.contains(cacheKey)) return Future.value(null);
    return _inFlight.putIfAbsent(cacheKey, () async {
      try {
        final dir = await _ensureDir();
        final file = dir == null ? null : File(p.join(dir.path, '$cacheKey.png'));
        if (file != null && await file.exists()) {
          final bytes = await file.readAsBytes();
          if (bytes.length > 64) {
            _mem[cacheKey] = bytes;
            return bytes;
          }
        }
        final res = await _dio.get<List<int>>(url);
        if ((res.statusCode ?? 0) >= 200 &&
            (res.statusCode ?? 0) < 300 &&
            res.data != null &&
            res.data!.length > 64) {
          final bytes = Uint8List.fromList(res.data!);
          _mem[cacheKey] = bytes;
          if (file != null) {
            unawaited(file.writeAsBytes(bytes, flush: false).catchError((_) => file));
          }
          return bytes;
        }
        _failed.add(cacheKey);
        return null;
      } catch (_) {
        // Don't permanently poison on transient offline error; allow retry later.
        return null;
      } finally {
        _inFlight.remove(cacheKey);
      }
    });
  }
}

/// Renders an official AI brand logo (PNG cached locally from LobeHub Icons)
/// with an immediate crisp vector fallback (never ugly 2-letter text monograms).
class AiBrandLogo extends StatefulWidget {
  final AiBrandSpec spec;
  final double size;
  final bool circularFrame;

  const AiBrandLogo({
    super.key,
    required this.spec,
    this.size = 24,
    this.circularFrame = true,
  });

  @override
  State<AiBrandLogo> createState() => _AiBrandLogoState();
}

class _AiBrandLogoState extends State<AiBrandLogo> {
  Uint8List? _bytes;
  String? _loadedKey;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadIfNeeded();
  }

  @override
  void didUpdateWidget(covariant AiBrandLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spec.lobeSlug != widget.spec.lobeSlug ||
        oldWidget.spec.key != widget.spec.key) {
      _loadIfNeeded();
    }
  }

  void _loadIfNeeded() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final url = AiBrandResolver.iconUrl(widget.spec, isDark: isDark);
    if (url == null) {
      _bytes = null;
      _loadedKey = null;
      return;
    }
    final cacheKey = '${isDark ? 'd' : 'l'}_${widget.spec.lobeSlug}';
    if (_loadedKey == cacheKey && _bytes != null) return;
    _loadedKey = cacheKey;

    final immediate = _BrandIconCache.instance.peek(cacheKey);
    if (immediate != null) {
      _bytes = immediate;
      return;
    }
    _bytes = null;
    _BrandIconCache.instance.fetch(cacheKey, url).then((data) {
      if (!mounted || _loadedKey != cacheKey || data == null) return;
      setState(() => _bytes = data);
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pad = widget.circularFrame ? size * 0.16 : 0.0;
    final innerSize = (size - pad * 2).clamp(8.0, size);

    Widget content;
    if (_bytes != null) {
      content = Image.memory(
        _bytes!,
        width: innerSize,
        height: innerSize,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _vectorFallback(innerSize, isDark),
      );
    } else {
      content = _vectorFallback(innerSize, isDark);
    }

    if (!widget.circularFrame) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(child: content),
      );
    }

    final bgAlpha = isDark ? 0.16 : 0.12;
    final borderAlpha = isDark ? 0.28 : 0.22;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: widget.spec.accent.withValues(alpha: bgAlpha),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: widget.spec.accent.withValues(alpha: borderAlpha),
          width: 0.8,
        ),
      ),
      alignment: Alignment.center,
      child: content,
    );
  }

  Widget _vectorFallback(double innerSize, bool isDark) {
    // Crisp custom geometric brand glyphs for top labs so even completely
    // offline on first boot every icon looks unmistakable — never letters.
    switch (widget.spec.key) {
      case 'gemini':
      case 'google':
      case 'vertexai':
        return CustomPaint(
          size: Size.square(innerSize),
          painter: _FourPointStarPainter(widget.spec.accent),
        );
      case 'claude':
      case 'anthropic':
        return CustomPaint(
          size: Size.square(innerSize),
          painter: _SunburstPainter(widget.spec.accent),
        );
      case 'meta':
      case 'llama':
        return CustomPaint(
          size: Size.square(innerSize),
          painter: _InfinityLoopPainter(widget.spec.accent),
        );
      case 'mistral':
        return CustomPaint(
          size: Size.square(innerSize),
          painter: _MistralBarsPainter(widget.spec.accent),
        );
      case 'openrouter':
        return CustomPaint(
          size: Size.square(innerSize),
          painter: _RouterBranchPainter(widget.spec.accent),
        );
      default:
        final color = widget.spec.key == 'grok' ||
                widget.spec.key == 'xai' ||
                widget.spec.key == 'github' ||
                widget.spec.key == 'vercel'
            ? (isDark ? Colors.white : const Color(0xFF1E293B))
            : widget.spec.accent;
        return Icon(widget.spec.fallbackIcon, size: innerSize * 0.86, color: color);
    }
  }
}

/// Displays a model's own brand icon, optionally badged with its hosting
/// provider's mini icon when routed via an aggregator (OpenRouter, Groq, etc.).
class AiModelIcon extends StatelessWidget {
  final RoxumModelOption model;
  final double size;
  final bool showProviderBadge;

  const AiModelIcon({
    super.key,
    required this.model,
    this.size = 24,
    this.showProviderBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final modelSpec = AiBrandResolver.resolveModel(
      modelId: model.model,
      name: model.name,
      provider: model.provider,
      url: model.url,
      isLocal: model.isLocalModel,
    );
    final mainIcon = AiBrandLogo(spec: modelSpec, size: size);
    if (!showProviderBadge) return mainIcon;

    final provSpec = AiBrandResolver.resolveProvider(
      provider: model.provider,
      url: model.url,
    );
    // Skip redundant badge when model brand and provider brand are the same
    // (e.g. OpenAI GPT on OpenAI, Claude on Anthropic, Gemini on Gemini).
    final sameBrand =
        provSpec.key == modelSpec.key ||
        (provSpec.key == 'anthropic' && modelSpec.key == 'claude') ||
        (provSpec.key == 'gemini' &&
            (modelSpec.key == 'gemini' || modelSpec.key == 'gemma')) ||
        (provSpec.key == 'xai' && modelSpec.key == 'grok') ||
        provSpec.key == 'custom';
    if (sameBrand) return mainIcon;

    final badgeSize = (size * 0.44).clamp(10.0, 15.0);
    final surface = Theme.of(context).colorScheme.surface;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          mainIcon,
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: badgeSize + 2,
              height: badgeSize + 2,
              decoration: BoxDecoration(
                color: surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: provSpec.accent.withValues(alpha: 0.45),
                  width: 0.7,
                ),
              ),
              alignment: Alignment.center,
              child: AiBrandLogo(
                spec: provSpec,
                size: badgeSize - 1,
                circularFrame: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Displays a provider/gateway's own brand icon (OpenRouter, OpenAI, Anthropic,
/// Google Gemini, DeepSeek, Groq, xAI, Mistral, Ollama, NVIDIA NIM, etc.).
class AiProviderIcon extends StatelessWidget {
  final String provider;
  final String url;
  final String kind;
  final double size;
  final bool circularFrame;

  const AiProviderIcon({
    super.key,
    this.provider = '',
    this.url = '',
    this.kind = '',
    this.size = 22,
    this.circularFrame = true,
  });

  @override
  Widget build(BuildContext context) {
    final spec = AiBrandResolver.resolveProvider(
      provider: provider,
      url: url,
      kind: kind,
    );
    return AiBrandLogo(spec: spec, size: size, circularFrame: circularFrame);
  }
}

// ── Crisp geometric vector fallback painters ───────────────────────────────

class _FourPointStarPainter extends CustomPainter {
  final Color color;
  const _FourPointStarPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.46;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color, const Color(0xFF9B72CB)],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _FourPointStarPainter old) => old.color != color;
}

class _SunburstPainter extends CustomPainter {
  final Color color;
  const _SunburstPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.44;
    final paint = Paint()
      ..color = color
      ..strokeWidth = (size.shortestSide * 0.11).clamp(1.2, 3.0)
      ..strokeCap = StrokeCap.round;
    const rays = 8;
    for (var i = 0; i < rays; i++) {
      final a = (i * math.pi * 2) / rays;
      canvas.drawLine(
        Offset(c.dx + math.cos(a) * r * 0.25, c.dy + math.sin(a) * r * 0.25),
        Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SunburstPainter old) => old.color != color;
}

class _InfinityLoopPainter extends CustomPainter {
  final Color color;
  const _InfinityLoopPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h * 0.52;
    final path = Path()
      ..moveTo(w * 0.5, cy)
      ..cubicTo(w * 0.34, h * 0.16, w * 0.08, h * 0.22, w * 0.10, cy)
      ..cubicTo(w * 0.12, h * 0.80, w * 0.36, h * 0.78, w * 0.5, cy)
      ..cubicTo(w * 0.64, h * 0.22, w * 0.88, h * 0.20, w * 0.90, cy)
      ..cubicTo(w * 0.92, h * 0.78, w * 0.66, h * 0.84, w * 0.5, cy);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size.shortestSide * 0.14).clamp(1.4, 3.2)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _InfinityLoopPainter old) => old.color != color;
}

class _MistralBarsPainter extends CustomPainter {
  final Color color;
  const _MistralBarsPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide / 5;
    final colors = [
      const Color(0xFFFFD800),
      const Color(0xFFFFAF00),
      const Color(0xFFFF8205),
      const Color(0xFFFA500F),
      const Color(0xFFE10500),
    ];
    final rects = <List<int>>[
      [0, 0], [4, 0],
      [0, 1], [1, 1], [3, 1], [4, 1],
      [0, 2], [1, 2], [2, 2], [3, 2], [4, 2],
      [0, 3], [2, 3], [4, 3],
      [0, 4], [4, 4],
    ];
    for (final cell in rects) {
      final paint = Paint()..color = colors[cell[1]];
      canvas.drawRect(
        Rect.fromLTWH(cell[0] * u, cell[1] * u, u * 0.96, u * 0.96),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MistralBarsPainter old) => old.color != color;
}

class _RouterBranchPainter extends CustomPainter {
  final Color color;
  const _RouterBranchPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size.shortestSide * 0.12).clamp(1.3, 2.6)
      ..strokeCap = StrokeCap.round;
    final p1 = Path()
      ..moveTo(w * 0.16, h * 0.5)
      ..cubicTo(w * 0.45, h * 0.5, w * 0.45, h * 0.25, w * 0.80, h * 0.25);
    final p2 = Path()
      ..moveTo(w * 0.16, h * 0.5)
      ..cubicTo(w * 0.45, h * 0.5, w * 0.45, h * 0.75, w * 0.80, h * 0.75);
    canvas.drawPath(p1, paint);
    canvas.drawPath(p2, paint);
    final dot = Paint()..color = color;
    final r = (size.shortestSide * 0.11).clamp(1.5, 3.0);
    canvas.drawCircle(Offset(w * 0.18, h * 0.5), r, dot);
    canvas.drawCircle(Offset(w * 0.80, h * 0.25), r, dot);
    canvas.drawCircle(Offset(w * 0.80, h * 0.75), r, dot);
  }

  @override
  bool shouldRepaint(covariant _RouterBranchPainter old) => old.color != color;
}

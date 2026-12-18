import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';

/// Selects the optimal model for lightweight subagent/helper roles
/// (`research`, `reviewer`, `tester`, `qa`, `audit`) when Smart Model Routing is enabled.
///
/// Main coding, architecture, and file edits always stay on the user's primary
/// selected flagship model; read-only subagents can automatically route to a
/// fast/economical tool-capable model from the user's configured providers to
/// cut latency and cost.
class SmartModelRouter {
  const SmartModelRouter._();

  static final _fastTier = RegExp(
    r'(flash|mini|haiku|small|lite|fast|nano|turbo|deepseek-chat|:free)',
    caseSensitive: false,
  );

  static final _heavyReasoning = RegExp(
    r'(opus|o1|o3|pro|r1|reasoner|thinking|ultra|405b|671b)',
    caseSensitive: false,
  );

  /// Picks a fast, tool-capable model from [available] for a subagent [role],
  /// honoring an explicit user [preferredModelId] (`null`/`'auto'` = automatic
  /// fast model routing, `'primary'` = always use [primary], or an explicit
  /// `RoxumModelOption.id`), or returns [primary] if routing is disabled or no
  /// faster/cheaper valid alternative is configured.
  static RoxumModelOption pickForSubagent({
    required RoxumModelOption primary,
    required List<RoxumModelOption> available,
    required String role,
    bool enabled = true,
    String? preferredModelId,
  }) {
    if (!enabled) return primary;
    final pref = preferredModelId?.trim();
    if (pref == 'primary') return primary;

    // Code review benefits from strong reasoning — keep primary unless user
    // explicitly pinned a custom model.
    if (role == 'reviewer' && (pref == null || pref.isEmpty || pref == 'auto')) {
      return primary;
    }
    // Lightweight QA/audit/research/tester subagents happily use fast/economical models.
    final _ = role == 'qa' || role == 'audit';

    if (pref != null && pref.isNotEmpty && pref != 'auto') {
      for (final candidate in available) {
        if (candidate.id == pref) return candidate;
      }
    }

    if (available.length <= 1) return primary;

    // If primary is already free/fast/local, keep it to maximize cache reuse.
    if (primary.effectiveIsFree ||
        primary.isLocalModel ||
        (_fastTier.hasMatch(primary.model) &&
            !_heavyReasoning.hasMatch(primary.model))) {
      return primary;
    }

    final primaryPrice = primary.promptPricePerMillion;

    RoxumModelOption? best;
    var bestScore = -1;
    for (final candidate in available) {
      if (candidate.id == primary.id) continue;
      if (!candidate.supportsTools) continue;
      if (candidate.supportsImageGen || candidate.supportsVideoGen) continue;

      final isFast = _fastTier.hasMatch(candidate.model) &&
          !_heavyReasoning.hasMatch(candidate.model);
      final isFree = candidate.effectiveIsFree;
      final candPrice = candidate.promptPricePerMillion;
      final muchCheaper = primaryPrice != null &&
          candPrice != null &&
          candPrice < primaryPrice * 0.4;

      if (!isFast && !isFree && !muchCheaper) continue;

      var score = 0;
      if (candidate.provider == primary.provider) score += 30;
      if (isFast) score += 40;
      if (candidate.supportsCoding) score += 20;
      if (isFree) score += 25;
      if (muchCheaper) score += 20;
      if (candidate.contextWindowTokens >= 128000) score += 10;

      if (score > bestScore) {
        bestScore = score;
        best = candidate;
      }
    }
    return best ?? primary;
  }
}

/// Builds the automatic fallback chain used when the selected model is
/// rate-limited, overloaded, safety-filtered or otherwise unavailable.
///
/// Rules (cost-safe by design):
///  * the primary model is never repeated;
///  * only tool-capable, text-generating models with a usable key (or a local
///    runtime when the primary is local) qualify;
///  * a free primary only falls back to free/local models — never silently to
///    a paid one;
///  * a different provider is preferred (outages and quotas are mostly
///    per-provider), then coding ability, context size and vision parity.
class FallbackChainBuilder {
  const FallbackChainBuilder._();

  static List<RoxumModelOption> build({
    required RoxumModelOption primary,
    required List<RoxumModelOption> available,
    int maxFallbacks = 2,
  }) {
    if (maxFallbacks <= 0) return const [];
    final scored = <({RoxumModelOption model, int score})>[];
    final seenModels = <String>{primary.model.toLowerCase()};

    for (final c in available) {
      if (c.id == primary.id) continue;
      if (c.model.toLowerCase() == primary.model.toLowerCase()) continue;
      if (!c.supportsTools) continue;
      if (c.supportsImageGen || c.supportsVideoGen) continue;
      if (c.isLocalModel && !primary.isLocalModel) continue;
      if (!c.isLocalModel && c.apiKey.trim().isEmpty) continue;
      if (primary.effectiveIsFree && !(c.effectiveIsFree || c.isLocalModel)) {
        continue;
      }
      if (c.contextWindowTokens < 32000) continue;

      var score = 0;
      if (c.provider != primary.provider) score += 30;
      if (c.supportsCoding) score += 20;
      if (c.effectiveIsFree == primary.effectiveIsFree) score += 15;
      if (c.contextWindowTokens >= primary.contextWindowTokens * 0.5) score += 10;
      if (c.supportsVision == primary.supportsVision) score += 8;
      if (c.supportsReasoning == primary.supportsReasoning) score += 4;
      scored.add((model: c, score: score));
    }

    scored.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      return cmp != 0 ? cmp : a.model.model.compareTo(b.model.model);
    });

    final out = <RoxumModelOption>[];
    for (final s in scored) {
      if (!seenModels.add(s.model.model.toLowerCase())) continue;
      out.add(s.model);
      if (out.length >= maxFallbacks) break;
    }
    return out;
  }
}

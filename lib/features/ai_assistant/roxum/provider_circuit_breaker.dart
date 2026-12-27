import 'dart:math' as math;

import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';

/// Health snapshot for a single `(provider, model)` route.
class ProviderRouteHealth {
  final String key;
  final String provider;
  final String model;
  final int consecutiveFailures;
  final DateTime? cooldownUntil;
  final bool authError;
  final String lastReason;

  const ProviderRouteHealth({
    required this.key,
    required this.provider,
    required this.model,
    this.consecutiveFailures = 0,
    this.cooldownUntil,
    this.authError = false,
    this.lastReason = '',
  });

  bool isCoolingDown(DateTime now) =>
      cooldownUntil != null && cooldownUntil!.isAfter(now);

  int remainingSeconds(DateTime now) {
    if (cooldownUntil == null || !cooldownUntil!.isAfter(now)) return 0;
    return math.max(1, cooldownUntil!.difference(now).inSeconds);
  }
}

/// OmniRoute-inspired circuit breaker for Quantum IDE's built-in Roxum agent.
///
/// Tracks `429` rate limits, quota exhaustion, `5xx` outages, timeouts, and
/// `401/403` auth errors per `(provider, model)` so the fallback chain skips
/// failing endpoints immediately with exponential cooldown instead of stalling.
class ProviderCircuitBreaker {
  ProviderCircuitBreaker._();
  static final ProviderCircuitBreaker instance = ProviderCircuitBreaker._();

  final Map<String, ProviderRouteHealth> _health = {};

  static String _keyFor(String provider, String model) =>
      '${provider.trim().toLowerCase()}::${model.trim().toLowerCase()}';

  void recordSuccess(String provider, String model) {
    _health.remove(_keyFor(provider, model));
  }

  /// Records a failure and computes an appropriate cooldown window.
  ProviderRouteHealth recordFailure(
    String provider,
    String model,
    String reason, {
    int? retryAfterSeconds,
  }) {
    final key = _keyFor(provider, model);
    final prev = _health[key];
    final failures = (prev?.consecutiveFailures ?? 0) + 1;
    final lower = reason.toLowerCase();
    final isAuth = lower.contains('401') ||
        lower.contains('403') ||
        lower.contains('invalid api key') ||
        lower.contains('unauthorized') ||
        lower.contains('authentication');
    final isRateLimit = lower.contains('429') ||
        lower.contains('rate limit') ||
        lower.contains('quota') ||
        lower.contains('too many requests') ||
        lower.contains('resource_exhausted');

    Duration cooldown;
    if (isAuth) {
      cooldown = const Duration(minutes: 10);
    } else if (retryAfterSeconds != null && retryAfterSeconds > 0) {
      cooldown = Duration(seconds: retryAfterSeconds.clamp(15, 900));
    } else if (isRateLimit) {
      // Exponential cooldown: 60s -> 5m -> 15m
      cooldown = switch (failures) {
        1 => const Duration(seconds: 60),
        2 => const Duration(minutes: 5),
        _ => const Duration(minutes: 15),
      };
    } else {
      cooldown = const Duration(seconds: 30);
    }

    final entry = ProviderRouteHealth(
      key: key,
      provider: provider,
      model: model,
      consecutiveFailures: failures,
      cooldownUntil: DateTime.now().add(cooldown),
      authError: isAuth,
      lastReason: reason.length > 120 ? '${reason.substring(0, 120)}…' : reason,
    );
    _health[key] = entry;
    return entry;
  }

  bool isAvailable(RoxumModelOption option) {
    final h = _health[_keyFor(option.provider, option.model)];
    if (h == null) return true;
    return !h.isCoolingDown(DateTime.now());
  }

  /// Reorders fallback candidates so healthy providers come first, followed by
  /// whichever cooling-down route recovers soonest.
  List<RoxumModelOption> prioritize(List<RoxumModelOption> candidates) {
    final now = DateTime.now();
    final healthy = <RoxumModelOption>[];
    final cooling = <({RoxumModelOption opt, int remain})>[];
    for (final c in candidates) {
      final h = _health[_keyFor(c.provider, c.model)];
      if (h == null || !h.isCoolingDown(now)) {
        healthy.add(c);
      } else {
        cooling.add((opt: c, remain: h.remainingSeconds(now)));
      }
    }
    cooling.sort((a, b) => a.remain.compareTo(b.remain));
    return [...healthy, for (final x in cooling) x.opt];
  }

  void resetAll() => _health.clear();

  List<ProviderRouteHealth> snapshot() =>
      _health.values.toList(growable: false);

  String formatStatusReport(List<RoxumModelOption> available) {
    final now = DateTime.now();
    final buf = StringBuffer('**Состояние маршрутизатора провайдеров (`/router`)**:\n');
    final activeIssues = _health.values
        .where((h) => h.isCoolingDown(now) || h.authError)
        .toList();
    if (activeIssues.isEmpty) {
      buf.writeln('- Все провайдеры здоровы (`healthy`), cooldown нет.');
    } else {
      buf.writeln('\n**На паузе (cooldown):**');
      for (final h in activeIssues) {
        final rem = h.remainingSeconds(now);
        final tag = h.authError ? 'нужен вход/ключ' : 'cooldown ${rem}с';
        buf.writeln('- `${h.provider} / ${h.model}` — **$tag** (${h.lastReason})');
      }
    }
    final uniqueProviders = <String>{
      for (final m in available)
        if (m.isLocalModel || m.apiKey.trim().isNotEmpty) m.provider,
    };
    buf.writeln('\nГотовые провайдеры: ${uniqueProviders.isEmpty ? 'нет' : uniqueProviders.join(', ')}');
    buf.writeln('Команда сброса: `/router reset`');
    return buf.toString();
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/runtime/resilient_http.dart';
import 'sse_parser.dart';

/// Reference Google AI Studio Free-tier rate limits for a Gemini model.
class GeminiModelTierLimit {
  const GeminiModelTierLimit({
    required this.rpm,
    required this.rpd,
    required this.tpm,
    required this.tierLabel,
  });

  final int rpm;
  final int rpd;
  final int tpm;
  final String tierLabel;

  static GeminiModelTierLimit forModel(String rawModelId) {
    final id = rawModelId.toLowerCase().replaceFirst('models/', '');
    if (id.contains('gemini-2.5-pro')) {
      return const GeminiModelTierLimit(
        rpm: 5,
        rpd: 100,
        tpm: 250000,
        tierLabel: 'Free tier',
      );
    }
    if (id.contains('gemini-2.5-flash-lite')) {
      return const GeminiModelTierLimit(
        rpm: 15,
        rpd: 1000,
        tpm: 250000,
        tierLabel: 'Free tier',
      );
    }
    if (id.contains('gemini-2.5-flash')) {
      return const GeminiModelTierLimit(
        rpm: 10,
        rpd: 250,
        tpm: 250000,
        tierLabel: 'Free tier',
      );
    }
    if (id.contains('gemini-3')) {
      return const GeminiModelTierLimit(
        rpm: 5,
        rpd: 100,
        tpm: 250000,
        tierLabel: 'Free tier',
      );
    }
    if (id.contains('gemini-2.0-flash-lite')) {
      return const GeminiModelTierLimit(
        rpm: 30,
        rpd: 1500,
        tpm: 1000000,
        tierLabel: 'Free tier',
      );
    }
    if (id.contains('gemini-2.0-flash')) {
      return const GeminiModelTierLimit(
        rpm: 15,
        rpd: 1500,
        tpm: 1000000,
        tierLabel: 'Free tier',
      );
    }
    if (id.contains('gemma-3')) {
      return const GeminiModelTierLimit(
        rpm: 30,
        rpd: 14400,
        tpm: 15000,
        tierLabel: 'Free tier',
      );
    }
    return const GeminiModelTierLimit(
      rpm: 10,
      rpd: 250,
      tpm: 250000,
      tierLabel: 'Free tier',
    );
  }
}

enum GeminiAvailabilityState { unknown, available, rateLimited, unavailable }

class GeminiModelAvailability {
  const GeminiModelAvailability({
    required this.modelId,
    required this.displayName,
    required this.inputTokenLimit,
    required this.outputTokenLimit,
    required this.supportsThinking,
    required this.tierLimit,
    this.state = GeminiAvailabilityState.unknown,
    this.latencyMs,
    this.statusMessage,
    this.retryUntil,
  });

  final String modelId;
  final String displayName;
  final int inputTokenLimit;
  final int outputTokenLimit;
  final bool supportsThinking;
  final GeminiModelTierLimit tierLimit;
  final GeminiAvailabilityState state;
  final int? latencyMs;
  final String? statusMessage;
  final DateTime? retryUntil;

  GeminiModelAvailability copyWith({
    GeminiAvailabilityState? state,
    int? latencyMs,
    String? statusMessage,
    DateTime? retryUntil,
  }) {
    return GeminiModelAvailability(
      modelId: modelId,
      displayName: displayName,
      inputTokenLimit: inputTokenLimit,
      outputTokenLimit: outputTokenLimit,
      supportsThinking: supportsThinking,
      tierLimit: tierLimit,
      state: state ?? this.state,
      latencyMs: latencyMs ?? this.latencyMs,
      statusMessage: statusMessage ?? this.statusMessage,
      retryUntil: retryUntil ?? this.retryUntil,
    );
  }
}

class GeminiModelUsageSnapshot {
  const GeminiModelUsageSnapshot({
    required this.modelId,
    required this.rpmUsed,
    required this.rpdUsed,
    required this.tpmUsed,
    required this.tierLimit,
    this.retryUntil,
    this.lastStatusCode,
    this.lastError,
  });

  final String modelId;
  final int rpmUsed;
  final int rpdUsed;
  final int tpmUsed;
  final GeminiModelTierLimit tierLimit;
  final DateTime? retryUntil;
  final int? lastStatusCode;
  final String? lastError;

  int get retrySecondsRemaining {
    if (retryUntil == null) return 0;
    final diff = retryUntil!.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  bool get isRateLimited => retrySecondsRemaining > 0;
}

class _ModelLedger {
  final List<DateTime> requestTimes = [];
  final List<({DateTime time, int tokens})> tokenEvents = [];
  int dailyCount = 0;
  String dayKey = '';
  DateTime? retryUntil;
  int? lastStatusCode;
  String? lastError;
  int? lastLatencyMs;

  void prune(DateTime now) {
    final cutoff = now.subtract(const Duration(seconds: 60));
    requestTimes.removeWhere((t) => t.isBefore(cutoff));
    tokenEvents.removeWhere((e) => e.time.isBefore(cutoff));
    final key = '${now.year}-${now.month}-${now.day}';
    if (dayKey != key) {
      dayKey = key;
      dailyCount = 0;
    }
    if (retryUntil != null && !retryUntil!.isAfter(now)) {
      retryUntil = null;
    }
  }
}

/// Tracks per-model Gemini request/token usage in the current app session
/// and probes Google AI Studio for which models are actually callable right now.
class GeminiQuotaTracker extends ChangeNotifier {
  GeminiQuotaTracker._();
  static final GeminiQuotaTracker instance = GeminiQuotaTracker._();

  final Map<String, _ModelLedger> _ledgers = {};
  List<GeminiModelAvailability> _lastProbeResults = const [];
  DateTime? _lastCheckedAt;
  bool _isProbing = false;

  List<GeminiModelAvailability> get lastProbeResults => _lastProbeResults;
  DateTime? get lastCheckedAt => _lastCheckedAt;
  bool get isProbing => _isProbing;

  static String _norm(String raw) =>
      raw.trim().replaceFirst(RegExp(r'^models/'), '');

  _ModelLedger _ledger(String rawId) {
    final id = _norm(rawId);
    final ledger = _ledgers.putIfAbsent(id, _ModelLedger.new);
    ledger.prune(DateTime.now());
    return ledger;
  }

  /// Extracts a retry wait duration (in seconds) from Google API error strings.
  static int? parseRetryDelaySeconds(String text) {
    if (text.isEmpty) return null;
    final retryDelayMatch = RegExp(
      r'retryDelay"?\s*[:=]?\s*"?(\d+(?:\.\d+)?)s',
      caseSensitive: false,
    ).firstMatch(text);
    if (retryDelayMatch != null) {
      final parsed = double.tryParse(retryDelayMatch.group(1)!);
      if (parsed != null && parsed > 0) return parsed.ceil();
    }
    final retryInMatch = RegExp(
      r'retry\s+in\s+(\d+(?:\.\d+)?)\s*s',
      caseSensitive: false,
    ).firstMatch(text);
    if (retryInMatch != null) {
      final parsed = double.tryParse(retryInMatch.group(1)!);
      if (parsed != null && parsed > 0) return parsed.ceil();
    }
    final secMatch = RegExp(
      r'(\d+)\s*(?:sec|seconds?)\b',
      caseSensitive: false,
    ).firstMatch(text);
    if (secMatch != null) {
      final parsed = int.tryParse(secMatch.group(1)!);
      if (parsed != null && parsed > 0 && parsed <= 3600) return parsed;
    }
    return null;
  }

  void recordRequest(String modelId) {
    final now = DateTime.now();
    final l = _ledger(modelId);
    l.requestTimes.add(now);
    l.dailyCount++;
    notifyListeners();
  }

  void recordUsage(String modelId, int totalTokens) {
    if (totalTokens <= 0) return;
    final l = _ledger(modelId);
    l.tokenEvents.add((time: DateTime.now(), tokens: totalTokens));
    notifyListeners();
  }

  void recordAvailable(String modelId, {int? latencyMs}) {
    final l = _ledger(modelId);
    l.lastStatusCode = 200;
    l.lastError = null;
    l.retryUntil = null;
    if (latencyMs != null) l.lastLatencyMs = latencyMs;
    notifyListeners();
  }

  void recordRateLimit(
    String modelId, {
    String? message,
    int? retryAfterSeconds,
  }) {
    final l = _ledger(modelId);
    l.lastStatusCode = 429;
    l.lastError = message;
    final secs =
        retryAfterSeconds ??
        (message != null ? parseRetryDelaySeconds(message) : null) ??
        60;
    l.retryUntil = DateTime.now().add(Duration(seconds: secs));
    notifyListeners();
  }

  void recordError(String modelId, {int? statusCode, String? message}) {
    final l = _ledger(modelId);
    l.lastStatusCode = statusCode;
    l.lastError = message;
    notifyListeners();
  }

  void resetAllForTesting() {
    _ledgers.clear();
    _lastProbeResults = const [];
    _lastCheckedAt = null;
    _isProbing = false;
  }

  GeminiModelUsageSnapshot snapshotFor(String modelId) {
    final id = _norm(modelId);
    final l = _ledger(id);
    final tpm = l.tokenEvents.fold<int>(0, (sum, e) => sum + e.tokens);
    return GeminiModelUsageSnapshot(
      modelId: id,
      rpmUsed: l.requestTimes.length,
      rpdUsed: l.dailyCount,
      tpmUsed: tpm,
      tierLimit: GeminiModelTierLimit.forModel(id),
      retryUntil: l.retryUntil,
      lastStatusCode: l.lastStatusCode,
      lastError: l.lastError,
    );
  }

  static int _codingPriority(String modelId) {
    final m = modelId.toLowerCase();
    if (m == 'gemini-2.5-flash') return 0;
    if (m == 'gemini-2.5-pro') return 1;
    if (m == 'gemini-2.5-flash-lite') return 2;
    if (m.contains('gemini-3')) return 3;
    if (m.contains('gemini-2.5-flash')) return 4;
    if (m.contains('gemini-2.5-pro')) return 5;
    if (m == 'gemini-2.0-flash') return 6;
    if (m.contains('gemini-2.0-flash-lite')) return 7;
    if (m.contains('gemini-2.0')) return 8;
    if (m.contains('gemma-3')) return 9;
    return 20;
  }

  static bool _isNonChatModel(String id) {
    final m = id.toLowerCase();
    const skip = [
      'embedding',
      'text-embedding',
      'aqa',
      'imagen',
      'veo',
      'tts',
      'robotics',
      'native-audio',
      'live',
      'whisper',
      'learnlm',
    ];
    return skip.any(m.contains);
  }

  Future<List<GeminiModelAvailability>> fetchAndProbeModels({
    required String baseUrl,
    required String apiKey,
    bool runLivePing = false,
    Dio? dio,
  }) async {
    _isProbing = true;
    notifyListeners();
    try {
      var cleanBase = baseUrl.trim();
      if (cleanBase.isEmpty) {
        cleanBase = 'https://generativelanguage.googleapis.com';
      }
      final modelsAt = cleanBase.indexOf('/models/');
      if (modelsAt > 0) cleanBase = cleanBase.substring(0, modelsAt);
      cleanBase = cleanBase
          .replaceAll(RegExp(r'/v1beta/?$'), '')
          .replaceAll(RegExp(r'/+$'), '');

      final client =
          dio ??
          createResilientDio(
            options: BaseOptions(
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 15),
            ),
          );
      final headers = <String, String>{
        if (apiKey.trim().isNotEmpty) 'x-goog-api-key': apiKey.trim(),
        'Content-Type': 'application/json',
      };

      final res = await client.get<dynamic>(
        '$cleanBase/v1beta/models?pageSize=100',
        options: Options(headers: headers),
      );
      final decoded = res.data is String
          ? jsonDecode(res.data as String)
          : res.data;
      final rawModels = decoded is Map ? decoded['models'] : null;
      final list = <GeminiModelAvailability>[];
      if (rawModels is List) {
        for (final entry in rawModels) {
          if (entry is! Map) continue;
          final rawName = (entry['name'] ?? '').toString().trim();
          final id = _norm(rawName);
          if (id.isEmpty || _isNonChatModel(id)) continue;
          final methods =
              (entry['supportedGenerationMethods'] as List?) ?? const [];
          if (methods.isNotEmpty && !methods.contains('generateContent')) {
            continue;
          }
          final snap = snapshotFor(id);
          final initialState = snap.isRateLimited
              ? GeminiAvailabilityState.rateLimited
              : (snap.lastStatusCode == 200
                    ? GeminiAvailabilityState.available
                    : (snap.lastStatusCode != null &&
                              snap.lastStatusCode! >= 400
                          ? GeminiAvailabilityState.unavailable
                          : GeminiAvailabilityState.unknown));
          list.add(
            GeminiModelAvailability(
              modelId: id,
              displayName:
                  (entry['displayName'] as String?)?.trim().isNotEmpty == true
                  ? (entry['displayName'] as String).trim()
                  : id,
              inputTokenLimit: (entry['inputTokenLimit'] as num?)?.toInt() ?? 0,
              outputTokenLimit:
                  (entry['outputTokenLimit'] as num?)?.toInt() ?? 0,
              supportsThinking:
                  entry['thinking'] == true ||
                  id.toLowerCase().contains('gemini-2.5') ||
                  id.toLowerCase().contains('gemini-3'),
              tierLimit: GeminiModelTierLimit.forModel(id),
              state: initialState,
              retryUntil: snap.retryUntil,
              statusMessage: snap.lastError,
            ),
          );
        }
      }

      list.sort((a, b) {
        final pa = _codingPriority(a.modelId);
        final pb = _codingPriority(b.modelId);
        if (pa != pb) return pa.compareTo(pb);
        return a.modelId.compareTo(b.modelId);
      });

      if (runLivePing && list.isNotEmpty) {
        final maxToProbe = list.length < 10 ? list.length : 10;
        const batchSize = 3;
        for (var i = 0; i < maxToProbe; i += batchSize) {
          final end = (i + batchSize < maxToProbe) ? i + batchSize : maxToProbe;
          final futures = <Future<void>>[];
          for (var j = i; j < end; j++) {
            final idx = j;
            futures.add(() async {
              final model = list[idx];
              final sw = Stopwatch()..start();
              try {
                final probePayload = jsonEncode({
                  'contents': [
                    {
                      'role': 'user',
                      'parts': [
                        {'text': 'hi'},
                      ],
                    },
                  ],
                  'generationConfig': {'maxOutputTokens': 1},
                });
                await client.post<dynamic>(
                  '$cleanBase/v1beta/models/${model.modelId}:generateContent',
                  data: probePayload,
                  options: Options(
                    headers: headers,
                    sendTimeout: const Duration(seconds: 8),
                    receiveTimeout: const Duration(seconds: 8),
                  ),
                );
                sw.stop();
                recordAvailable(
                  model.modelId,
                  latencyMs: sw.elapsedMilliseconds,
                );
                list[idx] = model.copyWith(
                  state: GeminiAvailabilityState.available,
                  latencyMs: sw.elapsedMilliseconds,
                  statusMessage: 'OK',
                );
              } on DioException catch (e) {
                sw.stop();
                final status = e.response?.statusCode;
                final msg = await readDioErrorMessage(e);
                if (status == 429) {
                  final secs = parseRetryDelaySeconds(msg) ?? 60;
                  recordRateLimit(
                    model.modelId,
                    message: msg,
                    retryAfterSeconds: secs,
                  );
                  list[idx] = model.copyWith(
                    state: GeminiAvailabilityState.rateLimited,
                    latencyMs: sw.elapsedMilliseconds,
                    statusMessage: msg,
                    retryUntil: DateTime.now().add(Duration(seconds: secs)),
                  );
                } else {
                  recordError(model.modelId, statusCode: status, message: msg);
                  list[idx] = model.copyWith(
                    state: GeminiAvailabilityState.unavailable,
                    latencyMs: sw.elapsedMilliseconds,
                    statusMessage: msg,
                  );
                }
              } catch (e) {
                sw.stop();
                list[idx] = model.copyWith(
                  state: GeminiAvailabilityState.unavailable,
                  latencyMs: sw.elapsedMilliseconds,
                  statusMessage: '$e',
                );
              }
            }());
          }
          await Future.wait(futures);
          _lastProbeResults = List<GeminiModelAvailability>.unmodifiable(list);
          notifyListeners();
        }
      }

      _lastProbeResults = List<GeminiModelAvailability>.unmodifiable(list);
      _lastCheckedAt = DateTime.now();
      return list;
    } finally {
      _isProbing = false;
      notifyListeners();
    }
  }
}

final geminiQuotaTrackerProvider = ChangeNotifierProvider<GeminiQuotaTracker>(
  (_) => GeminiQuotaTracker.instance,
);

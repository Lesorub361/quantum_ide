/// Episodic memory store with Hindsight-style distillation, provenance
/// tracking (OWASP ASI06 poisoning defense), time decay, and file-hash
/// invalidation.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'injection_guard.dart';

/// Origin / trust level of a persisted memory item.
enum MemoryProvenance {
  /// Explicitly saved or confirmed by the human user.
  userRule,

  /// Verified by a passing build, static analyzer, or test run.
  verifiedBuild,

  /// Inferred automatically by the agent during a clean (untainted) run.
  agentInference,

  /// Originated from untrusted web / external MCP content — NEVER auto-saved.
  untrustedWeb,
}

/// A distilled episodic record: Goal -> Tried -> Root Cause -> Resolution.
class EpisodicMemoryEntry {
  const EpisodicMemoryEntry({
    required this.id,
    required this.goal,
    required this.resolution,
    this.triedApproaches = const [],
    this.rootCause = '',
    this.files = const [],
    this.fileHashes = const {},
    this.tags = const [],
    this.provenance = MemoryProvenance.agentInference,
    this.confidence = 0.8,
    this.pinned = false,
    required this.createdAt,
    this.lastHitAt,
    this.hitCount = 0,
  });

  final String id;
  final String goal;
  final List<String> triedApproaches;
  final String rootCause;
  final String resolution;
  final List<String> files;
  final Map<String, String> fileHashes;
  final List<String> tags;
  final MemoryProvenance provenance;
  final double confidence;
  final bool pinned;
  final DateTime createdAt;
  final DateTime? lastHitAt;
  final int hitCount;

  EpisodicMemoryEntry copyWith({
    String? goal,
    List<String>? triedApproaches,
    String? rootCause,
    String? resolution,
    List<String>? files,
    Map<String, String>? fileHashes,
    List<String>? tags,
    MemoryProvenance? provenance,
    double? confidence,
    bool? pinned,
    DateTime? lastHitAt,
    int? hitCount,
  }) => EpisodicMemoryEntry(
    id: id,
    goal: goal ?? this.goal,
    triedApproaches: triedApproaches ?? this.triedApproaches,
    rootCause: rootCause ?? this.rootCause,
    resolution: resolution ?? this.resolution,
    files: files ?? this.files,
    fileHashes: fileHashes ?? this.fileHashes,
    tags: tags ?? this.tags,
    provenance: provenance ?? this.provenance,
    confidence: confidence ?? this.confidence,
    pinned: pinned ?? this.pinned,
    createdAt: createdAt,
    lastHitAt: lastHitAt ?? this.lastHitAt,
    hitCount: hitCount ?? this.hitCount,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'goal': goal,
    if (triedApproaches.isNotEmpty) 'triedApproaches': triedApproaches,
    if (rootCause.isNotEmpty) 'rootCause': rootCause,
    'resolution': resolution,
    if (files.isNotEmpty) 'files': files,
    if (fileHashes.isNotEmpty) 'fileHashes': fileHashes,
    if (tags.isNotEmpty) 'tags': tags,
    'provenance': provenance.name,
    'confidence': confidence,
    'pinned': pinned,
    'createdAt': createdAt.toIso8601String(),
    if (lastHitAt != null) 'lastHitAt': lastHitAt!.toIso8601String(),
    'hitCount': hitCount,
  };

  factory EpisodicMemoryEntry.fromJson(Map<String, dynamic> j) {
    final provName = j['provenance']?.toString() ?? 'agentInference';
    final prov = MemoryProvenance.values.firstWhere(
      (p) => p.name == provName,
      orElse: () => MemoryProvenance.agentInference,
    );
    final rawHashes = j['fileHashes'];
    final hashes = <String, String>{};
    if (rawHashes is Map) {
      for (final e in rawHashes.entries) {
        hashes[e.key.toString()] = e.value.toString();
      }
    }
    return EpisodicMemoryEntry(
      id: j['id']?.toString() ?? '',
      goal: j['goal']?.toString() ?? '',
      triedApproaches:
          (j['triedApproaches'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      rootCause: j['rootCause']?.toString() ?? '',
      resolution: j['resolution']?.toString() ?? '',
      files:
          (j['files'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      fileHashes: hashes,
      tags: (j['tags'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      provenance: prov,
      confidence: ((j['confidence'] as num?)?.toDouble() ?? 0.8).clamp(0.0, 1.0),
      pinned: j['pinned'] == true,
      createdAt:
          DateTime.tryParse(j['createdAt']?.toString() ?? '') ?? DateTime.now(),
      lastHitAt: DateTime.tryParse(j['lastHitAt']?.toString() ?? ''),
      hitCount: (j['hitCount'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Scored recall hit returned by [EpisodicMemoryStore.retrieve].
class ScoredEpisode {
  const ScoredEpisode({
    required this.entry,
    required this.score,
    required this.effectiveConfidence,
    required this.stale,
  });

  final EpisodicMemoryEntry entry;
  final double score;
  final double effectiveConfidence;
  final bool stale;
}

/// Persistent workspace-scoped episodic memory stored in
/// `<workspace>/.quantum/episodic_memory.json`.
class EpisodicMemoryStore {
  EpisodicMemoryStore(this.workspacePath, {this.maxEntries = 120});

  final String workspacePath;
  final int maxEntries;

  File get storeFile => File('$workspacePath/.quantum/episodic_memory.json');

  static const _stopWords = <String>{
    'the', 'and', 'for', 'with', 'that', 'this', 'from', 'into', 'have', 'was',
    'are', 'not', 'but', 'all', 'can', 'how', 'what', 'when', 'fix', 'error',
    'что', 'как', 'для', 'или', 'это', 'про', 'при', 'без', 'под', 'над',
  };

  /// OWASP ASI06 write gate: refuses automatic memory writes when content
  /// came from untrusted web/MCP sources, when the current run was tainted by
  /// prompt injection, or when the payload itself triggers injection detection.
  static bool canAutoPersist({
    required MemoryProvenance provenance,
    required String content,
    bool runTainted = false,
  }) {
    if (provenance == MemoryProvenance.userRule) return true;
    if (provenance == MemoryProvenance.untrustedWeb) return false;
    if (runTainted) return false;
    if (UntrustedContentGuard.scan(content).suspicious) return false;
    return true;
  }

  /// Fast deterministic fingerprint for a file (length + sampled FNV-1a) used
  /// to detect when underlying code changed in git and invalidate stale facts.
  static String fingerprintFile(File file) {
    if (!file.existsSync()) return 'MISSING';
    try {
      final bytes = file.readAsBytesSync();
      var hash = 0x811c9dc5;
      final step = bytes.length > 4096 ? bytes.length ~/ 4096 : 1;
      for (var i = 0; i < bytes.length; i += step) {
        hash ^= bytes[i];
        hash = (hash * 0x01000193) & 0xffffffff;
      }
      return '${bytes.length}:${hash.toRadixString(16)}';
    } catch (_) {
      return 'UNREADABLE';
    }
  }

  /// Computes hashes for a list of workspace-relative [files].
  Map<String, String> snapshotFileHashes(Iterable<String> files) {
    final out = <String, String>{};
    for (final rel in files) {
      final clean = rel.trim();
      if (clean.isEmpty) continue;
      final f = File(
        clean.startsWith('/') ? clean : '$workspacePath/$clean',
      );
      if (f.existsSync()) {
        out[clean] = fingerprintFile(f);
      }
    }
    return out;
  }

  /// Loads all stored episodes from disk.
  List<EpisodicMemoryEntry> loadAll() {
    try {
      if (!storeFile.existsSync()) return const [];
      final raw = storeFile.readAsStringSync().trim();
      if (raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map)
            EpisodicMemoryEntry.fromJson(Map<String, dynamic>.from(item)),
      ];
    } catch (_) {
      return const [];
    }
  }

  void _saveAll(List<EpisodicMemoryEntry> entries) {
    storeFile.parent.createSync(recursive: true);
    const encoder = JsonEncoder.withIndent('  ');
    storeFile.writeAsStringSync(
      encoder.convert([for (final e in entries) e.toJson()]),
      flush: true,
    );
  }

  /// Persists an episode after enforcing the provenance/poisoning gate.
  /// Returns `false` if rejected by [canAutoPersist].
  bool saveEpisode(
    EpisodicMemoryEntry entry, {
    bool runTainted = false,
  }) {
    final combined = '${entry.goal}\n${entry.rootCause}\n${entry.resolution}';
    if (!canAutoPersist(
      provenance: entry.provenance,
      content: combined,
      runTainted: runTainted,
    )) {
      return false;
    }
    final list = loadAll().toList();
    final idx = list.indexWhere((e) => e.id == entry.id);
    if (idx >= 0) {
      list[idx] = entry;
    } else {
      // Deduplicate near-identical goals + resolutions.
      final normKey = _norm(entry.goal) + '::' + _norm(entry.resolution);
      list.removeWhere(
        (e) => '${_norm(e.goal)}::${_norm(e.resolution)}' == normKey,
      );
      list.add(entry);
    }
    // Evict oldest unpinned low-confidence entries when over capacity.
    while (list.length > maxEntries) {
      final evictIdx = list.indexWhere((e) => !e.pinned);
      if (evictIdx < 0) break;
      list.removeAt(evictIdx);
    }
    _saveAll(list);
    return true;
  }

  /// Toggles pinned status for [id].
  bool setPinned(String id, bool pinned) {
    final list = loadAll().toList();
    final idx = list.indexWhere((e) => e.id == id);
    if (idx < 0) return false;
    list[idx] = list[idx].copyWith(pinned: pinned);
    _saveAll(list);
    return true;
  }

  /// Deletes an episode by [id].
  bool deleteById(String id) {
    final list = loadAll().toList();
    final before = list.length;
    list.removeWhere((e) => e.id == id);
    if (list.length == before) return false;
    _saveAll(list);
    return true;
  }

  /// Evaluates current effective confidence with exponential time decay and
  /// git/file-hash invalidation.
  ({double confidence, bool stale}) evaluateFreshness(
    EpisodicMemoryEntry entry, {
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    var conf = entry.confidence;
    var stale = false;

    if (!entry.pinned) {
      final refTime = entry.lastHitAt ?? entry.createdAt;
      final ageDays = math.max(0, clock.difference(refTime).inHours / 24.0);
      // Half-life ~45 days for unpinned entries.
      conf *= math.exp(-ageDays / 65.0);
    }

    if (entry.fileHashes.isNotEmpty) {
      var changed = 0;
      for (final fh in entry.fileHashes.entries) {
        final f = File(
          fh.key.startsWith('/') ? fh.key : '$workspacePath/${fh.key}',
        );
        final current = fingerprintFile(f);
        if (current != fh.value) changed++;
      }
      if (changed > 0) {
        final ratio = changed / entry.fileHashes.length;
        if (!entry.pinned) {
          conf *= (1.0 - 0.6 * ratio);
        }
        stale = ratio >= 0.5;
      }
    }

    return (confidence: conf.clamp(0.0, 1.0), stale: stale);
  }

  /// Removes unpinned episodes whose effective confidence dropped below
  /// [minConfidence]. Returns the number of pruned entries.
  int pruneStale({double minConfidence = 0.18, DateTime? now}) {
    final list = loadAll().toList();
    final kept = <EpisodicMemoryEntry>[];
    var pruned = 0;
    for (final e in list) {
      if (e.pinned) {
        kept.add(e);
        continue;
      }
      final f = evaluateFreshness(e, now: now);
      if (f.confidence < minConfidence) {
        pruned++;
      } else {
        kept.add(e);
      }
    }
    if (pruned > 0) _saveAll(kept);
    return pruned;
  }

  /// Retrieves the top [limit] episodes matching [query] and optional
  /// [activeFiles], applying time decay and file-hash freshness penalties.
  List<ScoredEpisode> retrieve(
    String query, {
    Iterable<String> activeFiles = const [],
    int limit = 4,
    DateTime? now,
  }) {
    final entries = loadAll();
    if (entries.isEmpty) return const [];
    final qTokens = _tokenize(query);
    final activeSet = {
      for (final f in activeFiles) f.trim().toLowerCase(),
    }..remove('');

    final scored = <ScoredEpisode>[];
    for (final entry in entries) {
      final fresh = evaluateFreshness(entry, now: now);
      if (!entry.pinned && fresh.confidence < 0.15) continue;

      final hayTokens = _tokenize(
        '${entry.goal} ${entry.rootCause} ${entry.resolution} '
        '${entry.tags.join(' ')} ${entry.files.join(' ')}',
      );
      var overlap = 0;
      for (final t in qTokens) {
        if (hayTokens.contains(t)) overlap++;
      }
      var fileBonus = 0.0;
      for (final f in entry.files) {
        if (activeSet.contains(f.trim().toLowerCase())) fileBonus += 0.6;
      }
      if (overlap == 0 && fileBonus == 0 && !entry.pinned) continue;

      final lexScore = qTokens.isEmpty ? 0.0 : overlap / qTokens.length;
      final provBonus = switch (entry.provenance) {
        MemoryProvenance.userRule => 0.35,
        MemoryProvenance.verifiedBuild => 0.25,
        MemoryProvenance.agentInference => 0.0,
        MemoryProvenance.untrustedWeb => -1.0,
      };
      final score =
          (lexScore * 2.0 + fileBonus + provBonus + (entry.pinned ? 0.3 : 0.0)) *
          (0.35 + 0.65 * fresh.confidence);
      if (score > 0.15) {
        scored.add(
          ScoredEpisode(
            entry: entry,
            score: score,
            effectiveConfidence: fresh.confidence,
            stale: fresh.stale,
          ),
        );
      }
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(limit).toList();
  }

  /// Formats recalled episodes into a compact prompt block.
  static String formatForPrompt(List<ScoredEpisode> items) {
    if (items.isEmpty) return '';
    final b = StringBuffer('[EPISODIC MEMORY — past lessons & verified fixes]:\n');
    for (final s in items) {
      final e = s.entry;
      final flags = <String>[
        e.provenance.name,
        if (e.pinned) 'pinned',
        if (s.stale) 'code-changed-verify',
      ].join(', ');
      b.writeln('- Goal: ${e.goal} ($flags)');
      if (e.triedApproaches.isNotEmpty) {
        b.writeln('  Failed/tried: ${e.triedApproaches.take(2).join('; ')}');
      }
      if (e.rootCause.isNotEmpty) {
        b.writeln('  Cause: ${e.rootCause}');
      }
      b.writeln('  Fix: ${e.resolution}');
    }
    return b.toString().trimRight();
  }

  /// Deterministic Hindsight-style episode distiller: builds a concise
  /// episodic lesson from a finished turn without making an extra LLM call.
  EpisodicMemoryEntry? distillFromTurn({
    required String goal,
    required List<String> failedSteps,
    required String finalSummary,
    required List<String> editedFiles,
    required bool diagnosticsClean,
    bool runTainted = false,
  }) {
    final cleanGoal = _clip(goal.replaceAll(RegExp(r'\s+'), ' ').trim(), 160);
    if (cleanGoal.length < 8) return null;
    if (failedSteps.isEmpty && editedFiles.isEmpty) return null;

    final cause = failedSteps.isNotEmpty
        ? _clip(failedSteps.first.replaceAll(RegExp(r'\s+'), ' ').trim(), 180)
        : '';
    final summaryClean = _clip(
      finalSummary
          .replaceAll(RegExp(r'```[\s\S]*?```'), '[code]')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim(),
      240,
    );
    final resolution = summaryClean.isNotEmpty
        ? summaryClean
        : (editedFiles.isNotEmpty
              ? 'Updated ${editedFiles.take(5).join(', ')}'
              : '');
    if (resolution.isEmpty) return null;

    final provenance = diagnosticsClean && editedFiles.isNotEmpty
        ? MemoryProvenance.verifiedBuild
        : MemoryProvenance.agentInference;
    final entry = EpisodicMemoryEntry(
      id: 'ep_${DateTime.now().microsecondsSinceEpoch}',
      goal: cleanGoal,
      triedApproaches: [
        for (final f in failedSteps.take(3))
          _clip(f.replaceAll(RegExp(r'\s+'), ' ').trim(), 120),
      ],
      rootCause: cause,
      resolution: resolution,
      files: editedFiles.take(8).toList(),
      fileHashes: snapshotFileHashes(editedFiles.take(8)),
      tags: _tokenize('$cleanGoal ${editedFiles.join(' ')}').take(8).toList(),
      provenance: provenance,
      confidence: provenance == MemoryProvenance.verifiedBuild ? 0.92 : 0.72,
      createdAt: DateTime.now(),
    );

    if (!canAutoPersist(
      provenance: entry.provenance,
      content: '$cleanGoal\n$cause\n$resolution',
      runTainted: runTainted,
    )) {
      return null;
    }
    return entry;
  }

  static Set<String> _tokenize(String text) {
    final out = <String>{};
    for (final raw in text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9а-яё_./-]+'), ' ')
        .split(RegExp(r'\s+'))) {
      final t = raw.trim();
      if (t.length < 3 || _stopWords.contains(t)) continue;
      out.add(t);
    }
    return out;
  }

  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _clip(String s, int max) =>
      s.length <= max ? s : '${s.substring(0, max)}…';
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:quantum_ide/core/constants/native_channels.dart';
import 'package:quantum_ide/core/services/log_service.dart';
import 'package:quantum_ide/core/services/runtime/resilient_http.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/services/talker_service.dart';
import 'package:quantum_ide/core/utils/platform_utils.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_skill_loader.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Curated GitHub Agent Skill (`agentskills.io`) pre-configured for QuantumIDE.
class FeaturedRemoteSkill {
  final String id;
  final String repo;
  final String title;
  final String summary;
  final String? bundledAssetPath;
  final String? bundledVersion;
  final List<String> extraKeywords;

  const FeaturedRemoteSkill({
    required this.id,
    required this.repo,
    required this.title,
    required this.summary,
    this.bundledAssetPath,
    this.bundledVersion,
    this.extraKeywords = const [],
  });
}

/// Persisted sidecar metadata stored inside `<skillDir>/.skill_meta.json`.
class InstalledRemoteSkillMeta {
  final String id;
  final String repo;
  final String installedTag;
  final String? latestKnownTag;
  final bool autoUpdate;
  final DateTime installedAt;
  final DateTime? lastCheckedAt;
  final String? releaseUrl;
  final String? releaseNotes;
  final List<String> extraKeywords;
  final bool seededFromBundle;

  const InstalledRemoteSkillMeta({
    required this.id,
    required this.repo,
    required this.installedTag,
    this.latestKnownTag,
    this.autoUpdate = true,
    required this.installedAt,
    this.lastCheckedAt,
    this.releaseUrl,
    this.releaseNotes,
    this.extraKeywords = const [],
    this.seededFromBundle = false,
  });

  bool get hasUpdateAvailable {
    final latest = latestKnownTag?.trim() ?? '';
    if (latest.isEmpty) return false;
    return RemoteSkillRegistryService.isVersionNewer(installedTag, latest);
  }

  String get displayVersion {
    final clean = installedTag.trim();
    if (clean.isEmpty) return 'local';
    if (RegExp(r'^\d').hasMatch(clean)) return 'v$clean';
    return clean;
  }

  InstalledRemoteSkillMeta copyWith({
    String? installedTag,
    Object? latestKnownTag = _sentinel,
    bool? autoUpdate,
    DateTime? installedAt,
    Object? lastCheckedAt = _sentinel,
    Object? releaseUrl = _sentinel,
    Object? releaseNotes = _sentinel,
    List<String>? extraKeywords,
    bool? seededFromBundle,
  }) {
    return InstalledRemoteSkillMeta(
      id: id,
      repo: repo,
      installedTag: installedTag ?? this.installedTag,
      latestKnownTag: identical(latestKnownTag, _sentinel)
          ? this.latestKnownTag
          : latestKnownTag as String?,
      autoUpdate: autoUpdate ?? this.autoUpdate,
      installedAt: installedAt ?? this.installedAt,
      lastCheckedAt: identical(lastCheckedAt, _sentinel)
          ? this.lastCheckedAt
          : lastCheckedAt as DateTime?,
      releaseUrl: identical(releaseUrl, _sentinel)
          ? this.releaseUrl
          : releaseUrl as String?,
      releaseNotes: identical(releaseNotes, _sentinel)
          ? this.releaseNotes
          : releaseNotes as String?,
      extraKeywords: extraKeywords ?? this.extraKeywords,
      seededFromBundle: seededFromBundle ?? this.seededFromBundle,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'repo': repo,
        'installedTag': installedTag,
        if (latestKnownTag != null) 'latestKnownTag': latestKnownTag,
        'autoUpdate': autoUpdate,
        'installedAt': installedAt.toIso8601String(),
        if (lastCheckedAt != null)
          'lastCheckedAt': lastCheckedAt!.toIso8601String(),
        if (releaseUrl != null) 'releaseUrl': releaseUrl,
        if (releaseNotes != null) 'releaseNotes': releaseNotes,
        if (extraKeywords.isNotEmpty) 'extraKeywords': extraKeywords,
        'seededFromBundle': seededFromBundle,
      };

  factory InstalledRemoteSkillMeta.fromJson(
    Map<String, dynamic> json, {
    required String fallbackId,
  }) {
    return InstalledRemoteSkillMeta(
      id: (json['id']?.toString().trim().isNotEmpty == true)
          ? json['id'].toString().trim()
          : fallbackId,
      repo: json['repo']?.toString().trim() ?? '',
      installedTag: json['installedTag']?.toString().trim() ?? '',
      latestKnownTag: json['latestKnownTag']?.toString().trim(),
      autoUpdate: json['autoUpdate'] != false,
      installedAt:
          DateTime.tryParse(json['installedAt']?.toString() ?? '') ??
              DateTime.now(),
      lastCheckedAt:
          DateTime.tryParse(json['lastCheckedAt']?.toString() ?? ''),
      releaseUrl: json['releaseUrl']?.toString().trim(),
      releaseNotes: json['releaseNotes']?.toString().trim(),
      extraKeywords: (json['extraKeywords'] as List?)
              ?.map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList(growable: false) ??
          const [],
      seededFromBundle: json['seededFromBundle'] == true,
    );
  }
}

const Object _sentinel = Object();

class ExtractedSkillResult {
  final String id;
  final String dirPath;
  final String? frontmatterVersion;
  final int fileCount;

  const ExtractedSkillResult({
    required this.id,
    required this.dirPath,
    this.frontmatterVersion,
    required this.fileCount,
  });
}

class RemoteSkillCheckSummary {
  final int checked;
  final int updated;
  final int upToDate;
  final int failed;
  final List<String> updatedLabels;
  final List<String> errors;

  const RemoteSkillCheckSummary({
    this.checked = 0,
    this.updated = 0,
    this.upToDate = 0,
    this.failed = 0,
    this.updatedLabels = const [],
    this.errors = const [],
  });
}

class RemoteSkillRegistryState {
  final String skillsDir;
  final List<InstalledRemoteSkillMeta> installed;
  final bool isChecking;
  final Set<String> busySkillIds;
  final String? statusMessage;
  final String? lastError;
  final DateTime? lastGlobalCheckAt;
  final int revision;

  const RemoteSkillRegistryState({
    this.skillsDir = '',
    this.installed = const [],
    this.isChecking = false,
    this.busySkillIds = const {},
    this.statusMessage,
    this.lastError,
    this.lastGlobalCheckAt,
    this.revision = 0,
  });

  InstalledRemoteSkillMeta? metaById(String id) {
    final target = id.trim().toLowerCase();
    for (final m in installed) {
      if (m.id.toLowerCase() == target) return m;
    }
    return null;
  }

  RemoteSkillRegistryState copyWith({
    String? skillsDir,
    List<InstalledRemoteSkillMeta>? installed,
    bool? isChecking,
    Set<String>? busySkillIds,
    Object? statusMessage = _sentinel,
    Object? lastError = _sentinel,
    Object? lastGlobalCheckAt = _sentinel,
    int? revision,
  }) {
    return RemoteSkillRegistryState(
      skillsDir: skillsDir ?? this.skillsDir,
      installed: installed ?? this.installed,
      isChecking: isChecking ?? this.isChecking,
      busySkillIds: busySkillIds ?? this.busySkillIds,
      statusMessage: identical(statusMessage, _sentinel)
          ? this.statusMessage
          : statusMessage as String?,
      lastError: identical(lastError, _sentinel)
          ? this.lastError
          : lastError as String?,
      lastGlobalCheckAt: identical(lastGlobalCheckAt, _sentinel)
          ? this.lastGlobalCheckAt
          : lastGlobalCheckAt as DateTime?,
      revision: revision ?? this.revision,
    );
  }
}

class _ResolvedGitHubRelease {
  final String tag;
  final List<String> archiveUrls;
  final String? releaseUrl;
  final String? releaseNotes;

  const _ResolvedGitHubRelease({
    required this.tag,
    required this.archiveUrls,
    this.releaseUrl,
    this.releaseNotes,
  });
}

/// Manages installation, offline seeding, and automatic GitHub Releases updates
/// of `agentskills.io`-compatible AI skills inside QuantumIDE without requiring
/// `npx`, `git`, or rebuilding the APK.
class RemoteSkillRegistryService {
  static const String metaFileName = '.skill_meta.json';
  static const String _lastCheckPrefsKey = 'remote_skills_last_check_ms_v1';
  static const String _dismissedBundledPrefsKey =
      'remote_skills_dismissed_bundled_v1';
  static const Duration autoCheckInterval = Duration(hours: 12);

  static const int _maxExtractedFiles = 250;
  static const int _maxExtractedBytes = 15 * 1024 * 1024; // 15 MB

  static const List<FeaturedRemoteSkill> featuredSkills = [
    FeaturedRemoteSkill(
      id: 'material-expressive-skill',
      repo: 'asimawdah/material-expressive-skill',
      title: 'Material 3 Expressive',
      summary:
          'Официальный AI-скилл для Material 3 & Expressive (Flutter, Compose, Web, Wear OS): 18 гайдов, матрица версий API и Python-скрипты анализа и оценки UI.',
      bundledAssetPath: 'assets/skills/material-expressive-skill.zip',
      bundledVersion: '0.2.0',
      extraKeywords: [
        'material',
        'expressive',
        'm3',
        'm3e',
        'дизайн',
        'редизайн',
        'интерфейс',
        'тема',
        'theme',
        'кнопк',
        'карточк',
        'экран',
        'ui',
        'ux',
        'adaptive',
        'accessibility',
        'motion',
        'анимац',
        'верстк',
        'стиль',
        'flutter',
        'compose',
      ],
    ),
  ];

  static const List<String> _mirrorPrefixes = [
    '',
    'https://ghfast.top/',
    'https://gh-proxy.com/',
  ];

  /// Normalizes user input (`owner/repo`, GitHub URL, release URL, `.git`)
  /// into canonical `owner/repo` format, or returns `null` if invalid.
  static String? normalizeGitHubRepo(String raw) {
    var input = raw.trim();
    if (input.isEmpty) return null;

    // Strip protocol and host if URL-like.
    input = input.replaceFirst(RegExp(r'^https?://', caseSensitive: false), '');
    input = input.replaceFirst(
      RegExp(r'^(www\.)?github\.com/', caseSensitive: false),
      '',
    );
    input = input.replaceFirst(RegExp(r'^/+'), '');

    final segments = input
        .split('/')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (segments.length < 2) return null;

    final owner = segments[0];
    var repo = segments[1];
    if (repo.toLowerCase().endsWith('.git')) {
      repo = repo.substring(0, repo.length - 4);
    }

    final validPart = RegExp(r'^[A-Za-z0-9_.-]+$');
    if (!validPart.hasMatch(owner) ||
        !validPart.hasMatch(repo) ||
        owner == '.' ||
        owner == '..' ||
        repo == '.' ||
        repo == '..') {
      return null;
    }
    return '$owner/$repo';
  }

  /// Compares two semantic version tags (ignoring leading `v`/`V` and `+build`).
  /// Returns negative if `a < b`, `0` if equal, positive if `a > b`, or `null`
  /// if either string is not a semantic version (e.g. a commit SHA).
  static int? compareSemver(String a, String b) {
    final pa = _parseSemver(a);
    final pb = _parseSemver(b);
    if (pa == null || pb == null) return null;

    final maxLen = pa.nums.length > pb.nums.length
        ? pa.nums.length
        : pb.nums.length;
    for (var i = 0; i < maxLen; i++) {
      final na = i < pa.nums.length ? pa.nums[i] : 0;
      final nb = i < pb.nums.length ? pb.nums[i] : 0;
      if (na != nb) return na.compareTo(nb);
    }

    // Stable release (no pre-release suffix) is newer than pre-release.
    if (pa.pre.isEmpty && pb.pre.isEmpty) return 0;
    if (pa.pre.isEmpty) return 1;
    if (pb.pre.isEmpty) return -1;

    final aParts = pa.pre.split('.');
    final bParts = pb.pre.split('.');
    final preLen =
        aParts.length > bParts.length ? aParts.length : bParts.length;
    for (var i = 0; i < preLen; i++) {
      if (i >= aParts.length) return -1;
      if (i >= bParts.length) return 1;
      final ia = int.tryParse(aParts[i]);
      final ib = int.tryParse(bParts[i]);
      if (ia != null && ib != null) {
        if (ia != ib) return ia.compareTo(ib);
      } else {
        final cmp = aParts[i].compareTo(bParts[i]);
        if (cmp != 0) return cmp;
      }
    }
    return 0;
  }

  static ({List<int> nums, String pre})? _parseSemver(String raw) {
    var clean = raw.trim();
    if (clean.isEmpty) return null;
    if (clean.startsWith('v') || clean.startsWith('V')) {
      clean = clean.substring(1);
    }
    final plusIdx = clean.indexOf('+');
    if (plusIdx != -1) {
      clean = clean.substring(0, plusIdx);
    }
    String pre = '';
    final dashIdx = clean.indexOf('-');
    if (dashIdx != -1) {
      pre = clean.substring(dashIdx + 1);
      clean = clean.substring(0, dashIdx);
    }
    final parts = clean.split('.');
    if (parts.isEmpty || parts.length > 4) return null;
    final nums = <int>[];
    for (final part in parts) {
      final n = int.tryParse(part);
      if (n == null || n < 0) return null;
      nums.add(n);
    }
    return (nums: nums, pre: pre);
  }

  /// Returns true when [candidate] should replace [installed].
  static bool isVersionNewer(String installed, String candidate) {
    final ins = installed.trim();
    final cand = candidate.trim();
    if (cand.isEmpty) return false;
    if (ins.isEmpty) return true;
    final cmp = compareSemver(cand, ins);
    if (cmp != null) return cmp > 0;
    return cand.toLowerCase() != ins.toLowerCase();
  }

  /// Atomically extracts a skill `.zip` archive (either flat or GitHub zipball
  /// with a top-level wrapper folder) into `<skillsRootDir>/<skillId>/`.
  ///
  /// Protects against Zip Slip path traversal, skips unnecessary repo bloat
  /// (`.git/`, `.github/`, `assets/readme/`, `tests/`, `node_modules/`), and
  /// validates that `SKILL.md` is present before swapping the target directory.
  static Future<ExtractedSkillResult> extractSkillZipToDirectory({
    required Uint8List zipBytes,
    required String skillsRootDir,
    String? preferredId,
  }) async {
    final rootDir = Directory(skillsRootDir);
    if (!await rootDir.exists()) {
      await rootDir.create(recursive: true);
    }

    final stamp = DateTime.now().microsecondsSinceEpoch;
    final tmpZip = File(p.join(skillsRootDir, '.skill_dl_$stamp.zip'));
    await tmpZip.writeAsBytes(zipBytes, flush: true);

    try {
      final listed = await QuantumCoreBridge.instance.zipList(tmpZip.path);
      if (listed == null || !listed.ok) {
        throw FormatException(
          'Не удалось открыть ZIP архив скилла: ${listed?.error ?? "native engine unavailable"}',
        );
      }

      final entries = <({String relPath, String rawName, int size})>[];
      final skillMdCandidates = <String>[];

      for (final file in listed.entries) {
        if (file.isDir) continue;
        final normalized = file.name.replaceAll('\\', '/').replaceFirst(
          RegExp(r'^/+'),
          '',
        );
        if (normalized.isEmpty) continue;
        final segs = normalized.split('/');
        if (segs.any((s) => s == '..' || s.isEmpty)) {
          throw FormatException('Небезопасный путь в архиве: ${file.name}');
        }
        entries.add((relPath: normalized, rawName: file.name, size: file.size));
        if (segs.last == 'SKILL.md') {
          skillMdCandidates.add(normalized);
        }
      }

      if (skillMdCandidates.isEmpty) {
        throw const FormatException(
          'В архиве не найден файл SKILL.md (репозиторий не соответствует формату Agent Skill).',
        );
      }

      skillMdCandidates.sort((a, b) {
        final depthCmp = a.split('/').length.compareTo(b.split('/').length);
        return depthCmp != 0 ? depthCmp : a.compareTo(b);
      });
      final chosenSkillMd = skillMdCandidates.first;
      final skillPrefix = chosenSkillMd == 'SKILL.md'
          ? ''
          : chosenSkillMd.substring(0, chosenSkillMd.length - 'SKILL.md'.length);

      final chosenRawName = entries
          .firstWhere((e) => e.relPath == chosenSkillMd)
          .rawName;
      final skillMdRead = await QuantumCoreBridge.instance.zipReadEntry(
        zipPath: tmpZip.path,
        entryName: chosenRawName,
      );
      if (skillMdRead == null || !skillMdRead.ok) {
        throw const FormatException('Не удалось прочитать SKILL.md из архива.');
      }
      final skillMdText = utf8.decode(
        base64Decode(skillMdRead.base64),
        allowMalformed: true,
      );
      if (skillMdText.trim().isEmpty) {
        throw const FormatException('Файл SKILL.md в архиве пуст.');
      }

      final frontmatter = _parseQuickFrontmatter(skillMdText);
      final rawId = (preferredId != null && preferredId.trim().isNotEmpty)
          ? preferredId.trim()
          : (frontmatter.name != null && frontmatter.name!.isNotEmpty
              ? frontmatter.name!
              : (skillPrefix.isNotEmpty
                  ? skillPrefix
                      .substring(0, skillPrefix.length - 1)
                      .split('/')
                      .last
                  : 'custom-skill'));
      final safeId = _sanitizeSkillId(rawId);

      final tmpDir = Directory(p.join(skillsRootDir, '.tmp_${safeId}_$stamp'));
      final targetDir = Directory(p.join(skillsRootDir, safeId));
      final backupDir = Directory(p.join(skillsRootDir, '.bak_${safeId}_$stamp'));

      await tmpDir.create(recursive: true);
      var fileCount = 0;
      var totalBytes = 0;

      try {
        for (final item in entries) {
          if (skillPrefix.isNotEmpty && !item.relPath.startsWith(skillPrefix)) {
            continue;
          }
          final rel = skillPrefix.isEmpty
              ? item.relPath
              : item.relPath.substring(skillPrefix.length);
          if (rel.isEmpty || _shouldSkipArchivePath(rel)) continue;

          fileCount++;
          totalBytes += item.size;
          if (fileCount > _maxExtractedFiles) {
            throw const FormatException(
              'Слишком много файлов в архиве скилла (лимит $_maxExtractedFiles).',
            );
          }
          if (totalBytes > _maxExtractedBytes) {
            throw const FormatException(
              'Архив скилла превышает безопасный лимит размера (15 МБ).',
            );
          }

          final readRes = await QuantumCoreBridge.instance.zipReadEntry(
            zipPath: tmpZip.path,
            entryName: item.rawName,
            maxBytes: _maxExtractedBytes,
          );
          if (readRes == null || !readRes.ok) continue;
          final outPath = p.joinAll([tmpDir.path, ...rel.split('/')]);
          final outFile = File(outPath);
          await outFile.parent.create(recursive: true);
          await outFile.writeAsBytes(base64Decode(readRes.base64), flush: false);
        }

        if (!await File(p.join(tmpDir.path, 'SKILL.md')).exists()) {
          throw const FormatException('После распаковки отсутствует SKILL.md.');
        }

        var movedOldToBackup = false;
        if (await targetDir.exists()) {
          await targetDir.rename(backupDir.path);
          movedOldToBackup = true;
        }
        try {
          await tmpDir.rename(targetDir.path);
        } catch (e) {
          if (movedOldToBackup && await backupDir.exists()) {
            try {
              await backupDir.rename(targetDir.path);
            } catch (_) {}
          }
          rethrow;
        }
        if (movedOldToBackup && await backupDir.exists()) {
          try {
            await backupDir.delete(recursive: true);
          } catch (_) {}
        }

        return ExtractedSkillResult(
          id: safeId,
          dirPath: targetDir.path,
          frontmatterVersion: frontmatter.version,
          fileCount: fileCount,
        );
      } catch (_) {
        if (await tmpDir.exists()) {
          try {
            await tmpDir.delete(recursive: true);
          } catch (_) {}
        }
        rethrow;
      }
    } finally {
      try {
        if (await tmpZip.exists()) await tmpZip.delete();
      } catch (_) {}
    }
  }

  static bool _shouldSkipArchivePath(String relPath) {
    final lower = relPath.toLowerCase();
    const skipPrefixes = [
      '.git/',
      '.github/',
      'node_modules/',
      '__pycache__/',
      '.venv/',
      'tests/',
      'assets/readme/',
    ];
    for (final prefix in skipPrefixes) {
      if (lower.startsWith(prefix)) return true;
    }
    final name = lower.split('/').last;
    if (name == '.ds_store' || name == 'thumbs.db' || name == '.gitignore') {
      return true;
    }
    if (lower.endsWith('.pyc') || lower.endsWith('.pyo')) return true;
    return false;
  }

  static String _sanitizeSkillId(String raw) {
    final cleaned = raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_-]+'), '-')
        .replaceAll(RegExp(r'-{2,}'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return cleaned.isEmpty ? 'custom-skill' : cleaned;
  }

  static ({String? name, String? version}) _parseQuickFrontmatter(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.startsWith('---')) return (name: null, version: null);
    final endIdx = trimmed.indexOf('\n---', 3);
    if (endIdx == -1) return (name: null, version: null);
    final fm = trimmed.substring(3, endIdx);
    String? clean(RegExpMatch? m) {
      if (m == null) return null;
      final v = m.group(1)!.trim().replaceAll(RegExp('^["\']|["\']\$'), '').trim();
      return v.isEmpty ? null : v;
    }

    return (
      name: clean(RegExp(r'^name:\s*(.+)$', multiLine: true).firstMatch(fm)),
      version:
          clean(RegExp(r'^\s*version:\s*(.+)$', multiLine: true).firstMatch(fm)),
    );
  }

  static Future<void> writeMeta(
    String skillDirPath,
    InstalledRemoteSkillMeta meta,
  ) async {
    final file = File(p.join(skillDirPath, metaFileName));
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(meta.toJson()),
      flush: true,
    );
  }

  static List<InstalledRemoteSkillMeta> scanInstalledMetas(
    String skillsRootDir,
  ) {
    if (skillsRootDir.trim().isEmpty) return const [];
    final root = Directory(skillsRootDir);
    if (!root.existsSync()) return const [];
    final out = <InstalledRemoteSkillMeta>[];
    try {
      final dirs = root.listSync().whereType<Directory>().toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      for (final d in dirs) {
        final folder = p.basename(d.path);
        if (folder.startsWith('.')) continue;
        final metaFile = File(p.join(d.path, metaFileName));
        if (!metaFile.existsSync()) continue;
        try {
          final decoded = jsonDecode(metaFile.readAsStringSync());
          if (decoded is Map) {
            out.add(
              InstalledRemoteSkillMeta.fromJson(
                Map<String, dynamic>.from(decoded),
                fallbackId: folder,
              ),
            );
          }
        } catch (_) {}
      }
    } catch (_) {}
    return out;
  }
}

class RemoteSkillRegistryNotifier extends Notifier<RemoteSkillRegistryState> {
  static const _nativeChannel = MethodChannel(NativeChannels.native);

  bool _initStarted = false;
  Dio? _dio;

  Dio get _http => _dio ??= createResilientDio(
        options: BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 45),
          followRedirects: true,
          maxRedirects: 8,
          headers: const {
            'User-Agent': 'QuantumIDE-SkillManager',
          },
        ),
      );

  @override
  RemoteSkillRegistryState build() {
    Future.microtask(initializeAndAutoUpdate);
    return const RemoteSkillRegistryState();
  }

  Future<String> _resolveManagedSkillsDir() async {
    if (!kIsWeb && Platform.isAndroid) {
      var filesDir = '';
      try {
        final runtimeDir = ref.read(runtimeServiceProvider).filesDir;
        if (runtimeDir.startsWith('/data')) {
          filesDir = runtimeDir;
        }
      } catch (_) {}

      if (filesDir.isEmpty) {
        try {
          final chDir =
              await _nativeChannel.invokeMethod<String>('getFilesDir');
          if (chDir != null && chDir.trim().isNotEmpty) {
            filesDir = chDir.trim();
          }
        } catch (_) {}
      }

      if (filesDir.isEmpty) {
        try {
          filesDir = (await getApplicationSupportDirectory()).path;
        } catch (_) {}
      }

      if (filesDir.isNotEmpty) {
        return p.join(filesDir, 'projects', '.quantum', 'skills');
      }
    }

    final home = PlatformUtils.userHomeDir;
    if (home.trim().isNotEmpty && home != '/') {
      return p.join(home, '.quantum', 'skills');
    }
    final support = await getApplicationSupportDirectory();
    return p.join(support.path, '.quantum', 'skills');
  }

  /// Resolves managed skills storage, seeds bundled offline skills (like
  /// `material-expressive-skill` v0.2.0), and checks GitHub Releases in the
  /// background if more than 12 hours have passed since the last check.
  Future<void> initializeAndAutoUpdate() async {
    if (_initStarted) return;
    _initStarted = true;

    try {
      final dir = await _resolveManagedSkillsDir();
      RoxumSkillLoader.managedSkillsDir = dir;
      await Directory(dir).create(recursive: true);

      final prefs = await SharedPreferences.getInstance();
      final lastCheckMs = prefs.getInt(
        RemoteSkillRegistryService._lastCheckPrefsKey,
      );
      final lastCheck = lastCheckMs != null
          ? DateTime.fromMillisecondsSinceEpoch(lastCheckMs)
          : null;

      await _ensureBundledSeedsInstalled(dir, prefs);
      final metas = RemoteSkillRegistryService.scanInstalledMetas(dir);

      state = state.copyWith(
        skillsDir: dir,
        installed: metas,
        lastGlobalCheckAt: lastCheck,
        revision: state.revision + 1,
      );

      final dueForCheck = lastCheck == null ||
          DateTime.now().difference(lastCheck) >=
              RemoteSkillRegistryService.autoCheckInterval;
      if (dueForCheck && metas.any((m) => m.autoUpdate && m.repo.isNotEmpty)) {
        unawaited(checkAndUpdateAll(silent: true));
      }
    } catch (e) {
      TalkerService.warning('[RemoteSkills] Init error: $e');
    }
  }

  Future<void> _ensureBundledSeedsInstalled(
    String skillsDir,
    SharedPreferences prefs,
  ) async {
    final dismissed = (prefs.getStringList(
              RemoteSkillRegistryService._dismissedBundledPrefsKey,
            ) ??
            const <String>[])
        .map((e) => e.toLowerCase())
        .toSet();

    final existingById = {
      for (final m in RemoteSkillRegistryService.scanInstalledMetas(skillsDir))
        m.id.toLowerCase(): m,
    };

    for (final featured in RemoteSkillRegistryService.featuredSkills) {
      final assetPath = featured.bundledAssetPath;
      final bundledVersion = featured.bundledVersion;
      if (assetPath == null || bundledVersion == null) continue;
      if (dismissed.contains(featured.id.toLowerCase())) continue;

      final existing = existingById[featured.id.toLowerCase()];
      final skillMdExists = File(
        p.join(skillsDir, featured.id, 'SKILL.md'),
      ).existsSync();

      final needsSeed = !skillMdExists ||
          existing == null ||
          RemoteSkillRegistryService.isVersionNewer(
            existing.installedTag,
            bundledVersion,
          );
      if (!needsSeed) continue;

      try {
        final data = await rootBundle.load(assetPath);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        final extracted =
            await RemoteSkillRegistryService.extractSkillZipToDirectory(
          zipBytes: bytes,
          skillsRootDir: skillsDir,
          preferredId: featured.id,
        );
        final meta = InstalledRemoteSkillMeta(
          id: extracted.id,
          repo: featured.repo,
          installedTag: extracted.frontmatterVersion ?? bundledVersion,
          autoUpdate: existing?.autoUpdate ?? true,
          installedAt: DateTime.now(),
          lastCheckedAt: existing?.lastCheckedAt,
          releaseUrl:
              'https://github.com/${featured.repo}/releases/tag/$bundledVersion',
          extraKeywords: featured.extraKeywords,
          seededFromBundle: true,
        );
        await RemoteSkillRegistryService.writeMeta(extracted.dirPath, meta);
        LogService.log(
          '[RemoteSkills] Seeded bundled ${featured.id} v${meta.installedTag} (${extracted.fileCount} files)',
        );
      } catch (e) {
        TalkerService.warning(
          '[RemoteSkills] Failed to seed ${featured.id}: $e',
        );
      }
    }
  }

  Future<String> _ensureDirReady() async {
    if (state.skillsDir.isNotEmpty) return state.skillsDir;
    final dir = await _resolveManagedSkillsDir();
    RoxumSkillLoader.managedSkillsDir = dir;
    await Directory(dir).create(recursive: true);
    state = state.copyWith(skillsDir: dir);
    return dir;
  }

  void refreshFromDisk() {
    if (state.skillsDir.isEmpty) return;
    final metas =
        RemoteSkillRegistryService.scanInstalledMetas(state.skillsDir);
    state = state.copyWith(
      installed: metas,
      revision: state.revision + 1,
    );
  }

  /// Installs or updates a skill from a GitHub repository (`owner/repo` or URL).
  Future<InstalledRemoteSkillMeta> installFromGitHub(
    String repoInput, {
    String? preferredId,
    bool autoUpdate = true,
    List<String> extraKeywords = const [],
  }) async {
    final repo = RemoteSkillRegistryService.normalizeGitHubRepo(repoInput);
    if (repo == null) {
      throw const FormatException(
        'Укажите репозиторий в формате owner/repo или ссылку GitHub.',
      );
    }

    final featuredMatch = RemoteSkillRegistryService.featuredSkills
        .where((f) => f.repo.toLowerCase() == repo.toLowerCase())
        .firstOrNull;
    final targetIdHint = preferredId ?? featuredMatch?.id;
    final busyKey = targetIdHint ?? repo;

    final dir = await _ensureDirReady();
    state = state.copyWith(
      busySkillIds: {...state.busySkillIds, busyKey},
      lastError: null,
      statusMessage: 'Загрузка $repo…',
    );

    try {
      final release = await _resolveLatestRelease(repo);
      final zipBytes = await _downloadArchiveBytes(release.archiveUrls);
      final extracted =
          await RemoteSkillRegistryService.extractSkillZipToDirectory(
        zipBytes: zipBytes,
        skillsRootDir: dir,
        preferredId: targetIdHint,
      );

      final mergedKeywords = <String>{
        ...extraKeywords,
        if (featuredMatch != null) ...featuredMatch.extraKeywords,
      }.toList(growable: false);

      final meta = InstalledRemoteSkillMeta(
        id: extracted.id,
        repo: repo,
        installedTag: release.tag,
        latestKnownTag: release.tag,
        autoUpdate: autoUpdate,
        installedAt: DateTime.now(),
        lastCheckedAt: DateTime.now(),
        releaseUrl: release.releaseUrl,
        releaseNotes: release.releaseNotes,
        extraKeywords: mergedKeywords,
        seededFromBundle: false,
      );
      await RemoteSkillRegistryService.writeMeta(extracted.dirPath, meta);
      await _undismissBundledSkill(extracted.id);

      final metas = RemoteSkillRegistryService.scanInstalledMetas(dir);
      final nextBusy = Set<String>.from(state.busySkillIds)..remove(busyKey);
      state = state.copyWith(
        installed: metas,
        busySkillIds: nextBusy,
        statusMessage: 'Установлен ${meta.id} (${meta.displayVersion})',
        lastError: null,
        revision: state.revision + 1,
      );
      LogService.log(
        '[RemoteSkills] Installed ${meta.id} from $repo (${meta.installedTag}, ${extracted.fileCount} files)',
      );
      return meta;
    } catch (e) {
      final nextBusy = Set<String>.from(state.busySkillIds)..remove(busyKey);
      state = state.copyWith(
        busySkillIds: nextBusy,
        statusMessage: null,
        lastError: '$e',
      );
      rethrow;
    }
  }

  /// Installs a curated featured skill: tries latest GitHub release first,
  /// and transparently falls back to the offline bundled zip if offline.
  Future<InstalledRemoteSkillMeta> installFeaturedSkill(
    FeaturedRemoteSkill featured,
  ) async {
    try {
      return await installFromGitHub(
        featured.repo,
        preferredId: featured.id,
        autoUpdate: true,
        extraKeywords: featured.extraKeywords,
      );
    } catch (networkErr) {
      final assetPath = featured.bundledAssetPath;
      final bundledVersion = featured.bundledVersion;
      if (assetPath == null || bundledVersion == null) rethrow;

      final dir = await _ensureDirReady();
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final extracted =
          await RemoteSkillRegistryService.extractSkillZipToDirectory(
        zipBytes: bytes,
        skillsRootDir: dir,
        preferredId: featured.id,
      );
      final meta = InstalledRemoteSkillMeta(
        id: extracted.id,
        repo: featured.repo,
        installedTag: extracted.frontmatterVersion ?? bundledVersion,
        autoUpdate: true,
        installedAt: DateTime.now(),
        releaseUrl:
            'https://github.com/${featured.repo}/releases/tag/$bundledVersion',
        extraKeywords: featured.extraKeywords,
        seededFromBundle: true,
      );
      await RemoteSkillRegistryService.writeMeta(extracted.dirPath, meta);
      await _undismissBundledSkill(extracted.id);

      final metas = RemoteSkillRegistryService.scanInstalledMetas(dir);
      state = state.copyWith(
        installed: metas,
        statusMessage:
            'Установлен офлайн ${meta.id} (${meta.displayVersion})',
        lastError: null,
        revision: state.revision + 1,
      );
      TalkerService.warning(
        '[RemoteSkills] GitHub unavailable ($networkErr); restored bundled ${featured.id} v$bundledVersion',
      );
      return meta;
    }
  }

  /// Checks all installed GitHub skills for new releases and auto-updates any
  /// skill with `autoUpdate == true` (or all skills when [forceDownload] is true).
  Future<RemoteSkillCheckSummary> checkAndUpdateAll({
    bool silent = false,
    bool forceDownload = false,
  }) async {
    if (state.isChecking) {
      return const RemoteSkillCheckSummary();
    }
    final dir = await _ensureDirReady();
    final metas = RemoteSkillRegistryService.scanInstalledMetas(dir)
        .where((m) => m.repo.isNotEmpty)
        .toList();
    if (metas.isEmpty) {
      return const RemoteSkillCheckSummary();
    }

    state = state.copyWith(
      isChecking: true,
      lastError: silent ? state.lastError : null,
      statusMessage: silent ? state.statusMessage : 'Проверка обновлений скиллов…',
    );

    var checked = 0;
    var updated = 0;
    var upToDate = 0;
    var failed = 0;
    final updatedLabels = <String>[];
    final errors = <String>[];

    try {
      for (final meta in metas) {
        checked++;
        try {
          final release = await _resolveLatestRelease(meta.repo);
          final isNewer = RemoteSkillRegistryService.isVersionNewer(
            meta.installedTag,
            release.tag,
          );
          final skillDir = p.join(dir, meta.id);

          if (isNewer && (meta.autoUpdate || forceDownload)) {
            state = state.copyWith(
              busySkillIds: {...state.busySkillIds, meta.id},
              statusMessage: silent
                  ? state.statusMessage
                  : 'Обновляю ${meta.id} → ${release.tag}…',
            );
            final zipBytes = await _downloadArchiveBytes(release.archiveUrls);
            final extracted =
                await RemoteSkillRegistryService.extractSkillZipToDirectory(
              zipBytes: zipBytes,
              skillsRootDir: dir,
              preferredId: meta.id,
            );
            final nextMeta = meta.copyWith(
              installedTag: release.tag,
              latestKnownTag: release.tag,
              installedAt: DateTime.now(),
              lastCheckedAt: DateTime.now(),
              releaseUrl: release.releaseUrl,
              releaseNotes: release.releaseNotes,
              seededFromBundle: false,
            );
            await RemoteSkillRegistryService.writeMeta(
              extracted.dirPath,
              nextMeta,
            );
            updated++;
            updatedLabels.add('${meta.id} (${meta.installedTag} → ${release.tag})');
            LogService.log(
              '[RemoteSkills] Auto-updated ${meta.id}: ${meta.installedTag} -> ${release.tag}',
            );
          } else {
            final refreshedMeta = meta.copyWith(
              latestKnownTag: release.tag,
              lastCheckedAt: DateTime.now(),
              releaseUrl: release.releaseUrl ?? meta.releaseUrl,
              releaseNotes: release.releaseNotes ?? meta.releaseNotes,
            );
            await RemoteSkillRegistryService.writeMeta(skillDir, refreshedMeta);
            upToDate++;
          }
        } catch (e) {
          failed++;
          errors.add('${meta.id}: $e');
          TalkerService.warning(
            '[RemoteSkills] Check failed for ${meta.repo}: $e',
          );
        } finally {
          if (state.busySkillIds.contains(meta.id)) {
            final nextBusy = Set<String>.from(state.busySkillIds)
              ..remove(meta.id);
            state = state.copyWith(busySkillIds: nextBusy);
          }
        }
      }

      final now = DateTime.now();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(
          RemoteSkillRegistryService._lastCheckPrefsKey,
          now.millisecondsSinceEpoch,
        );
      } catch (_) {}

      final refreshed = RemoteSkillRegistryService.scanInstalledMetas(dir);
      final summaryText = updated > 0
          ? 'Обновлено скиллов: $updated (${updatedLabels.join(', ')})'
          : (failed > 0 && upToDate == 0
              ? 'Не удалось проверить обновления'
              : 'Все скиллы актуальны');

      state = state.copyWith(
        installed: refreshed,
        isChecking: false,
        lastGlobalCheckAt: now,
        statusMessage: silent && updated == 0 ? null : summaryText,
        lastError: !silent && errors.isNotEmpty ? errors.first : null,
        revision: state.revision + 1,
      );

      return RemoteSkillCheckSummary(
        checked: checked,
        updated: updated,
        upToDate: upToDate,
        failed: failed,
        updatedLabels: updatedLabels,
        errors: errors,
      );
    } finally {
      if (state.isChecking) {
        state = state.copyWith(isChecking: false);
      }
    }
  }

  /// Checks and updates one specific installed skill immediately.
  Future<({bool updated, String message})> updateSingleSkill(String id) async {
    final dir = await _ensureDirReady();
    final meta = state.metaById(id);
    if (meta == null || meta.repo.isEmpty) {
      return (updated: false, message: 'Скилл «$id» не привязан к GitHub.');
    }

    state = state.copyWith(
      busySkillIds: {...state.busySkillIds, meta.id},
      lastError: null,
    );
    try {
      final release = await _resolveLatestRelease(meta.repo);
      final isNewer = RemoteSkillRegistryService.isVersionNewer(
        meta.installedTag,
        release.tag,
      );
      if (!isNewer) {
        final refreshed = meta.copyWith(
          latestKnownTag: release.tag,
          lastCheckedAt: DateTime.now(),
          releaseUrl: release.releaseUrl ?? meta.releaseUrl,
        );
        await RemoteSkillRegistryService.writeMeta(
          p.join(dir, meta.id),
          refreshed,
        );
        final metas = RemoteSkillRegistryService.scanInstalledMetas(dir);
        final nextBusy = Set<String>.from(state.busySkillIds)..remove(meta.id);
        state = state.copyWith(
          installed: metas,
          busySkillIds: nextBusy,
          statusMessage: '${meta.id} уже актуален (${meta.displayVersion})',
          revision: state.revision + 1,
        );
        return (
          updated: false,
          message: '${meta.id} уже актуален (${meta.displayVersion})',
        );
      }

      final zipBytes = await _downloadArchiveBytes(release.archiveUrls);
      final extracted =
          await RemoteSkillRegistryService.extractSkillZipToDirectory(
        zipBytes: zipBytes,
        skillsRootDir: dir,
        preferredId: meta.id,
      );
      final nextMeta = meta.copyWith(
        installedTag: release.tag,
        latestKnownTag: release.tag,
        installedAt: DateTime.now(),
        lastCheckedAt: DateTime.now(),
        releaseUrl: release.releaseUrl,
        releaseNotes: release.releaseNotes,
        seededFromBundle: false,
      );
      await RemoteSkillRegistryService.writeMeta(extracted.dirPath, nextMeta);

      final metas = RemoteSkillRegistryService.scanInstalledMetas(dir);
      final nextBusy = Set<String>.from(state.busySkillIds)..remove(meta.id);
      final msg =
          'Обновлён ${meta.id}: ${meta.installedTag} → ${release.tag}';
      state = state.copyWith(
        installed: metas,
        busySkillIds: nextBusy,
        statusMessage: msg,
        revision: state.revision + 1,
      );
      return (updated: true, message: msg);
    } catch (e) {
      final nextBusy = Set<String>.from(state.busySkillIds)..remove(meta.id);
      state = state.copyWith(
        busySkillIds: nextBusy,
        lastError: '$e',
      );
      return (updated: false, message: 'Ошибка обновления ${meta.id}: $e');
    }
  }

  Future<void> toggleAutoUpdate(String id, bool enabled) async {
    final dir = await _ensureDirReady();
    final meta = state.metaById(id);
    if (meta == null) return;
    final updated = meta.copyWith(autoUpdate: enabled);
    await RemoteSkillRegistryService.writeMeta(p.join(dir, meta.id), updated);
    refreshFromDisk();
  }

  Future<void> removeSkill(String id) async {
    final dir = await _ensureDirReady();
    final target = Directory(p.join(dir, id));
    if (await target.exists()) {
      await target.delete(recursive: true);
    }

    final isFeatured = RemoteSkillRegistryService.featuredSkills.any(
      (f) => f.id.toLowerCase() == id.toLowerCase(),
    );
    if (isFeatured) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final list = List<String>.from(
          prefs.getStringList(
                RemoteSkillRegistryService._dismissedBundledPrefsKey,
              ) ??
              const <String>[],
        );
        if (!list.any((e) => e.toLowerCase() == id.toLowerCase())) {
          list.add(id.toLowerCase());
          await prefs.setStringList(
            RemoteSkillRegistryService._dismissedBundledPrefsKey,
            list,
          );
        }
      } catch (_) {}
    }

    refreshFromDisk();
  }

  Future<void> _undismissBundledSkill(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = List<String>.from(
        prefs.getStringList(
              RemoteSkillRegistryService._dismissedBundledPrefsKey,
            ) ??
            const <String>[],
      );
      final before = list.length;
      list.removeWhere((e) => e.toLowerCase() == id.toLowerCase());
      if (list.length != before) {
        await prefs.setStringList(
          RemoteSkillRegistryService._dismissedBundledPrefsKey,
          list,
        );
      }
    } catch (_) {}
  }

  Future<_ResolvedGitHubRelease?> _resolveLatestReleaseViaWebRedirect(
    String repo,
  ) async {
    try {
      final res = await _http.get<dynamic>(
        'https://github.com/$repo/releases/latest',
        options: Options(
          followRedirects: false,
          validateStatus: (code) =>
              code != null && (code >= 200 && code < 400),
          headers: const {'Accept': 'text/html'},
        ),
      );
      String? targetUrl;
      final loc = res.headers.value('location');
      if (loc != null && loc.isNotEmpty) {
        targetUrl = loc;
      } else {
        targetUrl = res.realUri.toString();
      }
      final match = RegExp(
        r'/releases/tag/([^/?#]+)',
      ).firstMatch(targetUrl);
      if (match != null) {
        final tag = Uri.decodeComponent(match.group(1)!).trim();
        if (tag.isNotEmpty) {
          final directTagZip =
              'https://github.com/$repo/archive/refs/tags/$tag.zip';
          return _ResolvedGitHubRelease(
            tag: tag,
            archiveUrls: [
              for (final prefix in RemoteSkillRegistryService._mirrorPrefixes)
                prefix.isEmpty ? directTagZip : '$prefix$directTagZip',
            ],
            releaseUrl: 'https://github.com/$repo/releases/tag/$tag',
          );
        }
      }
    } catch (_) {}
    return null;
  }

  Future<_ResolvedGitHubRelease> _resolveLatestRelease(String repo) async {
    // 1. Try zero-rate-limit GitHub web redirect first (immune to shared mobile
    //    IP HTTP 403 rate limits on api.github.com).
    final webRelease = await _resolveLatestReleaseViaWebRedirect(repo);
    if (webRelease != null) {
      return webRelease;
    }

    // 2. Fallback to GitHub REST API `/releases/latest`.
    try {
      final res = await _http.get<dynamic>(
        'https://api.github.com/repos/$repo/releases/latest',
        options: Options(
          headers: const {'Accept': 'application/vnd.github+json'},
          validateStatus: (code) => code != null && code < 500,
        ),
      );
      if (res.statusCode == 200 && res.data is Map) {
        final data = Map<String, dynamic>.from(res.data as Map);
        final tag = data['tag_name']?.toString().trim() ?? '';
        final zipball = data['zipball_url']?.toString().trim() ?? '';
        if (tag.isNotEmpty) {
          final directTagZip =
              'https://github.com/$repo/archive/refs/tags/$tag.zip';
          final urls = <String>[
            if (zipball.isNotEmpty) zipball,
            for (final prefix in RemoteSkillRegistryService._mirrorPrefixes)
              prefix.isEmpty ? directTagZip : '$prefix$directTagZip',
          ];
          final rawBody = data['body']?.toString().trim();
          final shortNotes = rawBody != null && rawBody.length > 320
              ? '${rawBody.substring(0, 320)}…'
              : rawBody;
          return _ResolvedGitHubRelease(
            tag: tag,
            archiveUrls: urls,
            releaseUrl: data['html_url']?.toString().trim() ??
                'https://github.com/$repo/releases/tag/$tag',
            releaseNotes: shortNotes,
          );
        }
      }
      if (res.statusCode != 404 && res.statusCode != 403 && res.statusCode != 429) {
        throw HttpException(
          'GitHub API HTTP ${res.statusCode} для $repo',
        );
      }
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code != 404 && code != 403 && code != 429) {
        rethrow;
      }
    }

    // Fallback for skill repositories that don't publish formal GitHub Releases:
    // inspect default branch HEAD commit SHA and download its zipball.
    final repoRes = await _http.get<dynamic>(
      'https://api.github.com/repos/$repo',
      options: Options(
        headers: const {'Accept': 'application/vnd.github+json'},
      ),
    );
    if (repoRes.statusCode != 200 || repoRes.data is! Map) {
      throw HttpException('Репозиторий $repo не найден на GitHub.');
    }
    final repoMap = Map<String, dynamic>.from(repoRes.data as Map);
    final branch = repoMap['default_branch']?.toString().trim() ?? 'main';

    var tag = branch;
    try {
      final commitRes = await _http.get<dynamic>(
        'https://api.github.com/repos/$repo/commits/$branch',
        options: Options(
          headers: const {'Accept': 'application/vnd.github+json'},
        ),
      );
      if (commitRes.statusCode == 200 && commitRes.data is Map) {
        final commitMap = Map<String, dynamic>.from(commitRes.data as Map);
        final sha = commitMap['sha']?.toString().trim() ?? '';
        if (sha.length >= 7) {
          tag = sha.substring(0, 7);
        }
      }
    } catch (_) {}

    final directBranchZip =
        'https://github.com/$repo/archive/refs/heads/$branch.zip';
    final urls = <String>[
      'https://api.github.com/repos/$repo/zipball/$branch',
      for (final prefix in RemoteSkillRegistryService._mirrorPrefixes)
        prefix.isEmpty ? directBranchZip : '$prefix$directBranchZip',
    ];
    return _ResolvedGitHubRelease(
      tag: tag,
      archiveUrls: urls,
      releaseUrl: 'https://github.com/$repo',
    );
  }

  Future<Uint8List> _downloadArchiveBytes(List<String> urls) async {
    Object? lastErr;
    for (final url in urls) {
      try {
        final res = await _http.get<List<int>>(
          url,
          options: Options(responseType: ResponseType.bytes),
        );
        final data = res.data;
        if (res.statusCode == 200 && data != null && data.isNotEmpty) {
          return Uint8List.fromList(data);
        }
      } catch (e) {
        lastErr = e;
      }
    }
    throw Exception('Не удалось скачать архив скилла: $lastErr');
  }
}

final remoteSkillRegistryProvider =
    NotifierProvider<RemoteSkillRegistryNotifier, RemoteSkillRegistryState>(
  RemoteSkillRegistryNotifier.new,
);

/// Per-step file checkpoints inside `<workspace>/.quantum/checkpoints/<turnId>/steps/`
/// so users and the agent can inspect step-by-step diffs and roll back a turn
/// precisely to step `N` (or `0` to revert the entire turn).
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

class StepFileRecord {
  const StepFileRecord({
    required this.relPath,
    required this.existedBefore,
    this.beforeBackup,
    required this.afterBackup,
    required this.addedLines,
    required this.removedLines,
  });

  final String relPath;
  final bool existedBefore;
  final String? beforeBackup;
  final String afterBackup;
  final int addedLines;
  final int removedLines;

  Map<String, Object?> toJson() => {
    'relPath': relPath,
    'existedBefore': existedBefore,
    if (beforeBackup != null) 'beforeBackup': beforeBackup,
    'afterBackup': afterBackup,
    'addedLines': addedLines,
    'removedLines': removedLines,
  };

  factory StepFileRecord.fromJson(Map<String, dynamic> j) => StepFileRecord(
    relPath: j['relPath']?.toString() ?? '',
    existedBefore: j['existedBefore'] == true,
    beforeBackup: j['beforeBackup']?.toString(),
    afterBackup: j['afterBackup']?.toString() ?? '',
    addedLines: (j['addedLines'] as num?)?.toInt() ?? 0,
    removedLines: (j['removedLines'] as num?)?.toInt() ?? 0,
  );
}

class StepSnapshot {
  const StepSnapshot({
    required this.step,
    required this.label,
    required this.timestampIso,
    required this.files,
  });

  final int step;
  final String label;
  final String timestampIso;
  final Map<String, StepFileRecord> files;

  int get totalAdded =>
      files.values.fold<int>(0, (s, f) => s + f.addedLines);
  int get totalRemoved =>
      files.values.fold<int>(0, (s, f) => s + f.removedLines);
}

class RollbackResult {
  const RollbackResult({
    required this.targetStep,
    required this.restoredFiles,
    required this.deletedFiles,
    required this.paths,
  });

  final int targetStep;
  final int restoredFiles;
  final int deletedFiles;
  final List<String> paths;

  int get totalTouched => restoredFiles + deletedFiles;
}

class StepCheckpointManager {
  StepCheckpointManager(this.workspace, this.turnId);

  final String workspace;
  final String turnId;

  static const int _maxFileBytes = 2 * 1024 * 1024;

  static String safeTurnDirName(String turnId) =>
      turnId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

  String get stepsDirPath =>
      '$workspace/.quantum/checkpoints/${safeTurnDirName(turnId)}/steps';

  String get _manifestPath => '$stepsDirPath/steps_manifest.json';

  /// Finds the most recently updated `turnId` in `<workspace>/.quantum/checkpoints`
  /// that has step checkpoints recorded.
  static String? latestTurnId(String workspace) {
    if (workspace.trim().isEmpty) return null;
    final root = Directory('$workspace/.quantum/checkpoints');
    if (!root.existsSync()) return null;
    String? bestId;
    DateTime? bestTime;
    for (final entity in root.listSync()) {
      if (entity is! Directory) continue;
      final mf = File('${entity.path}/steps/steps_manifest.json');
      if (!mf.existsSync()) continue;
      try {
        final modified = mf.statSync().modified;
        if (bestTime == null || modified.isAfter(bestTime)) {
          bestTime = modified;
          final decoded = jsonDecode(mf.readAsStringSync());
          if (decoded is Map && decoded['turnId'] is String) {
            bestId = decoded['turnId'] as String;
          } else {
            final segs = entity.uri.pathSegments.where((s) => s.isNotEmpty).toList();
            bestId = segs.isEmpty ? null : segs.last;
          }
        }
      } catch (_) {}
    }
    return bestId;
  }

  static String _normalizeRel(String workspace, String rawPath) {
    final normWs = Directory(workspace).absolute.uri.normalizePath().toFilePath();
    final wsNoSlash =
        normWs.endsWith('/') ? normWs.substring(0, normWs.length - 1) : normWs;
    final candidate = rawPath.startsWith('/') ? rawPath : '$wsNoSlash/$rawPath';
    final normFull = File(candidate).absolute.uri.normalizePath().toFilePath();
    if (normFull != wsNoSlash && !normFull.startsWith('$wsNoSlash/')) {
      throw ArgumentError('Path "$rawPath" escapes workspace "$workspace"');
    }
    return normFull.substring(wsNoSlash.length + 1).replaceAll('\\', '/');
  }

  Map<String, dynamic> _readManifest() {
    final f = File(_manifestPath);
    if (!f.existsSync()) {
      return {
        'turnId': turnId,
        'baseline': <String, dynamic>{},
        'steps': <String, dynamic>{},
        'nextId': 0,
      };
    }
    try {
      final decoded = jsonDecode(f.readAsStringSync());
      if (decoded is Map) {
        return {
          'turnId': decoded['turnId']?.toString() ?? turnId,
          'baseline': decoded['baseline'] is Map
              ? Map<String, dynamic>.from(decoded['baseline'] as Map)
              : <String, dynamic>{},
          'steps': decoded['steps'] is Map
              ? Map<String, dynamic>.from(decoded['steps'] as Map)
              : <String, dynamic>{},
          'nextId': (decoded['nextId'] as num?)?.toInt() ?? 0,
        };
      }
    } catch (_) {}
    return {
      'turnId': turnId,
      'baseline': <String, dynamic>{},
      'steps': <String, dynamic>{},
      'nextId': 0,
    };
  }

  void _writeManifest(Map<String, dynamic> m) {
    final dir = Directory(stepsDirPath);
    if (!dir.existsSync()) dir.createSync(recursive: true);
    File(_manifestPath).writeAsStringSync(jsonEncode(m));
  }

  static ({int added, int removed}) _lineDelta(String before, String after) {
    if (before == after) return (added: 0, removed: 0);
    final a = before.isEmpty ? const <String>[] : before.split('\n');
    final b = after.isEmpty ? const <String>[] : after.split('\n');
    var prefix = 0;
    while (prefix < a.length && prefix < b.length && a[prefix] == b[prefix]) {
      prefix++;
    }
    var suffix = 0;
    while (suffix < a.length - prefix &&
        suffix < b.length - prefix &&
        a[a.length - 1 - suffix] == b[b.length - 1 - suffix]) {
      suffix++;
    }
    return (
      removed: a.length - prefix - suffix,
      added: b.length - prefix - suffix,
    );
  }

  String _writeBlob(String content) {
    final blobsDir = Directory('$stepsDirPath/blobs');
    if (!blobsDir.existsSync()) blobsDir.createSync(recursive: true);
    var h1 = 0x811c9dc5;
    var h2 = 0x9e3779b1;
    final bytes = utf8.encode(content);
    for (final b in bytes) {
      h1 ^= b;
      h1 = (h1 * 0x01000193) & 0xffffffff;
      h2 = ((h2 ^ b) * 0x85ebca6b) & 0xffffffff;
    }
    final relBlob =
        'blobs/${h1.toRadixString(16)}_${h2.toRadixString(16)}_${bytes.length}.bak';
    final f = File('$stepsDirPath/$relBlob');
    if (!f.existsSync()) {
      f.writeAsStringSync(content);
    }
    return relBlob;
  }

  /// Records a file modification executed during [step] (>= 1).
  /// Preserves the earliest pre-turn baseline (step 0) and per-step entry state,
  /// deduplicating identical file snapshots via content-addressed blobs.
  void recordEdit({
    required int step,
    required String relPath,
    required bool existedBefore,
    required String beforeContent,
    required String afterContent,
    String label = '',
  }) {
    if (workspace.trim().isEmpty || step < 1) return;
    if (beforeContent.length > _maxFileBytes ||
        afterContent.length > _maxFileBytes) {
      return;
    }
    final rel = _normalizeRel(workspace, relPath);
    final dir = Directory(stepsDirPath);
    if (!dir.existsSync()) dir.createSync(recursive: true);

    final m = _readManifest();
    final baseline = Map<String, dynamic>.from(m['baseline'] as Map);
    final steps = Map<String, dynamic>.from(m['steps'] as Map);
    final nextId = (m['nextId'] as num?)?.toInt() ?? 0;

    if (!baseline.containsKey(rel)) {
      String? baseBackup;
      if (existedBefore) {
        baseBackup = _writeBlob(beforeContent);
      }
      baseline[rel] = {
        'existedBefore': existedBefore,
        if (baseBackup != null) 'backup': baseBackup,
      };
    }

    final stepKey = '$step';
    final stepObj = steps[stepKey] is Map
        ? Map<String, dynamic>.from(steps[stepKey] as Map)
        : <String, dynamic>{
            'step': step,
            'label': label,
            'timestampIso': DateTime.now().toIso8601String(),
            'files': <String, dynamic>{},
          };
    if (label.isNotEmpty && (stepObj['label']?.toString() ?? '').isEmpty) {
      stepObj['label'] = label;
    }
    stepObj['timestampIso'] = DateTime.now().toIso8601String();
    final files = Map<String, dynamic>.from(stepObj['files'] as Map? ?? {});

    final existingRaw = files[rel];
    String? beforeBackup;
    bool stepExistedBefore;
    String entryContent;
    if (existingRaw is Map) {
      final prevRec = StepFileRecord.fromJson(
        Map<String, dynamic>.from(existingRaw),
      );
      stepExistedBefore = prevRec.existedBefore;
      beforeBackup = prevRec.beforeBackup;
      if (stepExistedBefore && beforeBackup != null) {
        final bf = File('$stepsDirPath/$beforeBackup');
        entryContent = bf.existsSync() ? bf.readAsStringSync() : beforeContent;
      } else {
        entryContent = '';
      }
      final afterBackup = _writeBlob(afterContent);
      final delta = _lineDelta(entryContent, afterContent);
      files[rel] = StepFileRecord(
        relPath: rel,
        existedBefore: stepExistedBefore,
        beforeBackup: beforeBackup,
        afterBackup: afterBackup,
        addedLines: delta.added,
        removedLines: delta.removed,
      ).toJson();
    } else {
      stepExistedBefore = existedBefore;
      if (existedBefore) {
        beforeBackup = _writeBlob(beforeContent);
        entryContent = beforeContent;
      } else {
        entryContent = '';
      }
      final afterBackup = _writeBlob(afterContent);
      final delta = _lineDelta(entryContent, afterContent);
      files[rel] = StepFileRecord(
        relPath: rel,
        existedBefore: existedBefore,
        beforeBackup: beforeBackup,
        afterBackup: afterBackup,
        addedLines: delta.added,
        removedLines: delta.removed,
      ).toJson();
    }

    stepObj['files'] = files;
    steps[stepKey] = stepObj;
    m['baseline'] = baseline;
    m['steps'] = steps;
    m['nextId'] = nextId;
    _writeManifest(m);
  }

  /// Lists all recorded step snapshots in ascending step order.
  List<StepSnapshot> listSteps() {
    final m = _readManifest();
    final rawSteps = m['steps'] as Map;
    final out = <StepSnapshot>[];
    for (final entry in rawSteps.entries) {
      final v = entry.value;
      if (v is! Map) continue;
      final sNum = (v['step'] as num?)?.toInt() ?? int.tryParse(entry.key) ?? 0;
      if (sNum <= 0) continue;
      final rawFiles = v['files'] is Map ? v['files'] as Map : const {};
      final files = <String, StepFileRecord>{
        for (final fe in rawFiles.entries)
          if (fe.value is Map)
            fe.key.toString(): StepFileRecord.fromJson(
              Map<String, dynamic>.from(fe.value as Map),
            ),
      };
      out.add(
        StepSnapshot(
          step: sNum,
          label: v['label']?.toString() ?? '',
          timestampIso: v['timestampIso']?.toString() ?? '',
          files: files,
        ),
      );
    }
    out.sort((a, b) => a.step.compareTo(b.step));
    return out;
  }

  String formatList() {
    final steps = listSteps();
    final m = _readManifest();
    final baseline = m['baseline'] as Map;
    if (steps.isEmpty) {
      return 'Нет сохранённых пошаговых чекпоинтов для хода `$turnId`.';
    }
    final b = StringBuffer()
      ..writeln('Чекпоинты хода `$turnId` (затронуто файлов: ${baseline.length}):')
      ..writeln('- **Шаг 0** — исходное состояние до запуска агента');
    for (final s in steps) {
      final names = s.files.keys.take(4).join(', ');
      final more = s.files.length > 4 ? ' (+${s.files.length - 4})' : '';
      final lbl = s.label.isNotEmpty ? ' · ${s.label}' : '';
      b.writeln(
        '- **Шаг ${s.step}**$lbl — ${s.files.length} файл(ов): `$names`$more '
        '(+${s.totalAdded} / -${s.totalRemoved})',
      );
    }
    b.writeln('\nКоманды: `/undo <шаг>` (откат к шагу N, `0` — весь ход) · `/undo diff <шаг>` (сравнить до/после).');
    return b.toString().trimRight();
  }

  /// Produces a concise before/after line diff for all files modified in [step].
  String diffStep(int step, {int maxChangedLinesPerFile = 50}) {
    StepSnapshot? snap;
    for (final s in listSteps()) {
      if (s.step == step) {
        snap = s;
        break;
      }
    }
    if (snap == null) {
      return 'Шаг $step не найден в чекпоинтах хода `$turnId`.';
    }
    final b = StringBuffer('Diff шага $step (${snap.files.length} файл(ов)):\n');
    for (final rec in snap.files.values) {
      var before = '';
      if (rec.existedBefore && rec.beforeBackup != null) {
        final bf = File('$stepsDirPath/${rec.beforeBackup}');
        if (bf.existsSync()) before = bf.readAsStringSync();
      }
      final af = File('$stepsDirPath/${rec.afterBackup}');
      final after = af.existsSync() ? af.readAsStringSync() : '';
      b.writeln('\n### `${rec.relPath}` (+${rec.addedLines} / -${rec.removedLines})');
      if (!rec.existedBefore) b.writeln('_(создан в этом шаге)_');
      final a = before.isEmpty ? const <String>[] : before.split('\n');
      final c = after.isEmpty ? const <String>[] : after.split('\n');
      var prefix = 0;
      while (prefix < a.length && prefix < c.length && a[prefix] == c[prefix]) {
        prefix++;
      }
      var suffix = 0;
      while (suffix < a.length - prefix &&
          suffix < c.length - prefix &&
          a[a.length - 1 - suffix] == c[c.length - 1 - suffix]) {
        suffix++;
      }
      final rem = a.sublist(prefix, a.length - suffix);
      final add = c.sublist(prefix, c.length - suffix);
      if (rem.isEmpty && add.isEmpty) {
        b.writeln('```diff\n (без текстовых изменений)\n```');
        continue;
      }
      b.writeln('```diff');
      var shown = 0;
      for (final line in rem) {
        if (shown >= maxChangedLinesPerFile) break;
        b.writeln('- $line');
        shown++;
      }
      for (final line in add) {
        if (shown >= maxChangedLinesPerFile) break;
        b.writeln('+ $line');
        shown++;
      }
      final omitted = math.max(0, (rem.length + add.length) - shown);
      if (omitted > 0) b.writeln('… ещё $omitted изменённых строк');
      b.writeln('```');
    }
    return b.toString().trimRight();
  }

  /// Restores the workspace to the exact state right after [targetStep].
  /// Passing `targetStep = 0` reverts the entire turn back to the pre-turn baseline.
  RollbackResult rollbackToStep(int targetStep) {
    final m = _readManifest();
    final baseline = Map<String, dynamic>.from(m['baseline'] as Map);
    final rawSteps = Map<String, dynamic>.from(m['steps'] as Map);
    final steps = listSteps();

    final filesToTouch = <String>{
      if (targetStep <= 0) ...baseline.keys,
      for (final s in steps)
        if (s.step > targetStep) ...s.files.keys,
    };

    var restored = 0;
    var deleted = 0;
    final touchedPaths = <String>[];

    for (final rel in filesToTouch) {
      // Find the latest recorded version at step <= targetStep.
      StepFileRecord? targetRecord;
      if (targetStep > 0) {
        for (final s in steps) {
          if (s.step <= targetStep && s.files.containsKey(rel)) {
            targetRecord = s.files[rel];
          }
        }
      }

      final fullPath = '$workspace/$rel';
      final file = File(fullPath);

      if (targetRecord != null) {
        final af = File('$stepsDirPath/${targetRecord.afterBackup}');
        if (af.existsSync()) {
          file.parent.createSync(recursive: true);
          file.writeAsStringSync(af.readAsStringSync());
          restored++;
          touchedPaths.add(fullPath);
        }
        continue;
      }

      // Not modified at or before targetStep -> restore pre-turn baseline.
      final baseRaw = baseline[rel];
      if (baseRaw is Map) {
        final existed = baseRaw['existedBefore'] == true;
        if (!existed) {
          if (file.existsSync()) {
            file.deleteSync();
            deleted++;
            touchedPaths.add(fullPath);
          }
        } else {
          final bName = baseRaw['backup']?.toString();
          if (bName != null) {
            final bf = File('$stepsDirPath/$bName');
            if (bf.existsSync()) {
              file.parent.createSync(recursive: true);
              file.writeAsStringSync(bf.readAsStringSync());
              restored++;
              touchedPaths.add(fullPath);
            }
          }
        }
      } else {
        // Fallback: use the first future step's `beforeBackup`.
        StepFileRecord? firstAfter;
        for (final s in steps) {
          if (s.step > targetStep && s.files.containsKey(rel)) {
            firstAfter = s.files[rel];
            break;
          }
        }
        if (firstAfter != null) {
          if (!firstAfter.existedBefore) {
            if (file.existsSync()) {
              file.deleteSync();
              deleted++;
              touchedPaths.add(fullPath);
            }
          } else if (firstAfter.beforeBackup != null) {
            final bf = File('$stepsDirPath/${firstAfter.beforeBackup}');
            if (bf.existsSync()) {
              file.parent.createSync(recursive: true);
              file.writeAsStringSync(bf.readAsStringSync());
              restored++;
              touchedPaths.add(fullPath);
            }
          }
        }
      }
    }

    // Prune steps > targetStep from manifest so subsequent listings stay true.
    rawSteps.removeWhere((k, v) {
      final n = (v is Map ? (v['step'] as num?)?.toInt() : null) ??
          int.tryParse(k) ??
          0;
      return n > targetStep;
    });
    m['steps'] = rawSteps;
    if (targetStep <= 0) {
      m['baseline'] = <String, dynamic>{};
    }
    _writeManifest(m);

    return RollbackResult(
      targetStep: targetStep,
      restoredFiles: restored,
      deletedFiles: deleted,
      paths: touchedPaths,
    );
  }
}

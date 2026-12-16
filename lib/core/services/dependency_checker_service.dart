import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/utils/path_mapper.dart';

enum DependencyStatus { upToDate, outdated, vulnerable }

class DependencyInfo {
  final String name;
  final String currentVersion;
  final String? latestVersion;
  final DependencyStatus status;
  final bool isDev;

  const DependencyInfo({
    required this.name,
    required this.currentVersion,
    this.latestVersion,
    required this.status,
    this.isDev = false,
  });
}

class DependencyCheckerState {
  final List<DependencyInfo> dependencies;
  final bool isLoading;
  final int outdatedCount;
  final String? sourceLabel;
  final String? error;

  const DependencyCheckerState({
    this.dependencies = const [],
    this.isLoading = false,
    this.outdatedCount = 0,
    this.sourceLabel,
    this.error,
  });

  DependencyCheckerState copyWith({
    List<DependencyInfo>? dependencies,
    bool? isLoading,
    int? outdatedCount,
    String? sourceLabel,
    String? error,
  }) {
    return DependencyCheckerState(
      dependencies: dependencies ?? this.dependencies,
      isLoading: isLoading ?? this.isLoading,
      outdatedCount: outdatedCount ?? this.outdatedCount,
      sourceLabel: sourceLabel ?? this.sourceLabel,
      error: error,
    );
  }
}

class DependencyCheckerNotifier extends StateNotifier<DependencyCheckerState> {
  final Ref _ref;

  DependencyCheckerNotifier(this._ref) : super(const DependencyCheckerState());

  Future<void> check() async {
    final workspacePath = _ref.read(workspaceProvider).currentPath;
    if (workspacePath == null || workspacePath.isEmpty) return;

    state = state.copyWith(isLoading: true, error: null);

    final pubspecFile = File(p.join(workspacePath, 'pubspec.yaml'));
    final packageJsonFile = File(p.join(workspacePath, 'package.json'));

    if (pubspecFile.existsSync()) {
      await _checkDartFlutter(workspacePath, pubspecFile);
      return;
    }

    if (packageJsonFile.existsSync()) {
      await _checkNode(packageJsonFile);
      return;
    }

    state = state.copyWith(
      isLoading: false,
      dependencies: const [],
      outdatedCount: 0,
      sourceLabel: null,
      error: 'pubspec.yaml / package.json not found',
    );
  }

  Future<void> _checkDartFlutter(String workspacePath, File pubspecFile) async {
    try {
      final content = await pubspecFile.readAsString();
      final isFlutter = content.contains('sdk: flutter');
      final parsed = _parsePubspecDependencies(content);

      // Show parsed dependencies immediately while querying pub outdated
      state = state.copyWith(
        dependencies: parsed,
        sourceLabel: 'pubspec.yaml',
      );

      final outdatedMap = await _fetchPubOutdated(
        workspacePath,
        isFlutter: isFlutter,
      );

      final merged = parsed.map((dep) {
        final live = outdatedMap[dep.name];
        if (live == null) return dep;
        final current = live.current ?? dep.currentVersion;
        final latest = live.latest;
        final isOutdated =
            latest != null &&
            latest.isNotEmpty &&
            current.isNotEmpty &&
            current != 'any' &&
            current != latest;
        return DependencyInfo(
          name: dep.name,
          currentVersion: current,
          latestVersion: latest,
          status: isOutdated
              ? DependencyStatus.outdated
              : DependencyStatus.upToDate,
          isDev: dep.isDev,
        );
      }).toList()
        ..sort((a, b) {
          if (a.status != b.status) {
            return a.status == DependencyStatus.outdated ? -1 : 1;
          }
          return a.name.compareTo(b.name);
        });

      final outdatedCount = merged
          .where((d) => d.status == DependencyStatus.outdated)
          .length;

      state = state.copyWith(
        dependencies: merged,
        isLoading: false,
        outdatedCount: outdatedCount,
        sourceLabel: outdatedMap.isNotEmpty
            ? '${isFlutter ? 'flutter' : 'dart'} pub outdated'
            : 'pubspec.yaml (offline)',
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  List<DependencyInfo> _parsePubspecDependencies(String content) {
    final deps = <DependencyInfo>[];
    String? section; // 'dependencies' | 'dev_dependencies'

    for (final rawLine in content.split('\n')) {
      final line = rawLine.replaceAll('\r', '');
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;

      final indent = line.length - line.trimLeft().length;

      // Top-level YAML key (indent == 0)
      if (indent == 0) {
        if (trimmed == 'dependencies:') {
          section = 'dependencies';
        } else if (trimmed == 'dev_dependencies:') {
          section = 'dev_dependencies';
        } else {
          section = null;
        }
        continue;
      }

      // Direct child package under dependencies / dev_dependencies (indent == 2)
      if (section != null && indent == 2 && trimmed.contains(':')) {
        final colonIdx = trimmed.indexOf(':');
        final name = trimmed.substring(0, colonIdx).trim();
        if (name.isEmpty ||
            name == 'flutter' ||
            name == 'flutter_test' ||
            name == 'flutter_localizations') {
          continue;
        }
        var version = trimmed.substring(colonIdx + 1).trim();
        final commentIdx = version.indexOf('#');
        if (commentIdx != -1) {
          version = version.substring(0, commentIdx).trim();
        }
        version = version.replaceAll('"', '').replaceAll("'", '');
        if (version.isEmpty) version = 'path/git';

        deps.add(
          DependencyInfo(
            name: name,
            currentVersion: version,
            status: DependencyStatus.upToDate,
            isDev: section == 'dev_dependencies',
          ),
        );
      }
    }
    return deps;
  }

  Future<Map<String, ({String? current, String? latest})>> _fetchPubOutdated(
    String workspacePath, {
    required bool isFlutter,
  }) async {
    try {
      final runtime = _ref.read(runtimeServiceProvider);
      final targetDir = Platform.isAndroid
          ? PathMapper.mapToGuest(workspacePath, runtime.appDirectory)
          : workspacePath;
      final cmd = isFlutter
          ? 'cd "$targetDir" && flutter pub outdated --json 2>/dev/null'
          : 'cd "$targetDir" && dart pub outdated --json 2>/dev/null';
      final output = await runtime.runCommand(cmd);
      final start = output.indexOf('{');
      final end = output.lastIndexOf('}');
      if (start == -1 || end <= start) return const {};

      final decoded = jsonDecode(output.substring(start, end + 1));
      if (decoded is! Map || decoded['packages'] is! List) return const {};

      final map = <String, ({String? current, String? latest})>{};
      for (final item in decoded['packages'] as List) {
        if (item is! Map) continue;
        final pkgName = item['package']?.toString();
        if (pkgName == null || pkgName.isEmpty) continue;
        final currentObj = item['current'];
        final latestObj = item['resolvable'] ?? item['latest'];
        final currentVer = currentObj is Map
            ? currentObj['version']?.toString()
            : null;
        final latestVer = latestObj is Map
            ? latestObj['version']?.toString()
            : null;
        map[pkgName] = (current: currentVer, latest: latestVer);
      }
      return map;
    } catch (_) {
      return const {};
    }
  }

  Future<void> _checkNode(File packageJsonFile) async {
    try {
      final decoded = jsonDecode(await packageJsonFile.readAsString());
      final deps = <DependencyInfo>[];
      if (decoded is Map) {
        void readMap(Object? raw, bool isDev) {
          if (raw is! Map) return;
          raw.forEach((k, v) {
            deps.add(
              DependencyInfo(
                name: k.toString(),
                currentVersion: v.toString(),
                status: DependencyStatus.upToDate,
                isDev: isDev,
              ),
            );
          });
        }

        readMap(decoded['dependencies'], false);
        readMap(decoded['devDependencies'], true);
      }
      state = state.copyWith(
        dependencies: deps,
        isLoading: false,
        outdatedCount: 0,
        sourceLabel: 'package.json',
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final dependencyCheckerProvider =
    StateNotifierProvider<DependencyCheckerNotifier, DependencyCheckerState>(
  (ref) => DependencyCheckerNotifier(ref),
);

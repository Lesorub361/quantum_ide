import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/utils/path_mapper.dart';

enum TestStatus { idle, running, passed, failed, error }

class TestResult {
  final String name;
  final TestStatus status;
  final String? error;
  final Duration? duration;

  const TestResult({
    required this.name,
    required this.status,
    this.error,
    this.duration,
  });
}

class TestRunnerState {
  final TestStatus status;
  final List<TestResult> results;
  final int passed;
  final int failed;
  final String? outputPath;
  final String? rawOutput;
  final bool isRunning;

  const TestRunnerState({
    this.status = TestStatus.idle,
    this.results = const [],
    this.passed = 0,
    this.failed = 0,
    this.outputPath,
    this.rawOutput,
    this.isRunning = false,
  });

  TestRunnerState copyWith({
    TestStatus? status,
    List<TestResult>? results,
    int? passed,
    int? failed,
    String? outputPath,
    String? rawOutput,
    bool? isRunning,
  }) {
    return TestRunnerState(
      status: status ?? this.status,
      results: results ?? this.results,
      passed: passed ?? this.passed,
      failed: failed ?? this.failed,
      outputPath: outputPath ?? this.outputPath,
      rawOutput: rawOutput ?? this.rawOutput,
      isRunning: isRunning ?? this.isRunning,
    );
  }
}

class TestRunnerNotifier extends StateNotifier<TestRunnerState> {
  final Ref _ref;

  TestRunnerNotifier(this._ref) : super(const TestRunnerState());

  Future<void> runAll() => _executeTests();

  Future<void> runFile(String filePath) => _executeTests(filePath: filePath);

  Future<void> _executeTests({String? filePath}) async {
    final workspacePath = _ref.read(workspaceProvider).currentPath;
    if (workspacePath == null || workspacePath.isEmpty) return;

    state = state.copyWith(
      status: TestStatus.running,
      isRunning: true,
      results: const [],
      passed: 0,
      failed: 0,
      rawOutput: null,
    );

    final runtime = _ref.read(runtimeServiceProvider);
    final guestDir = Platform.isAndroid
        ? PathMapper.mapToGuest(workspacePath, runtime.appDirectory)
        : workspacePath;
    final guestFile = filePath == null
        ? null
        : (Platform.isAndroid
            ? PathMapper.mapToGuest(filePath, runtime.appDirectory)
            : filePath);

    final pubspec = File(p.join(workspacePath, 'pubspec.yaml'));
    final pkgJson = File(p.join(workspacePath, 'package.json'));

    String command;
    bool useDartMachine = false;

    if (pubspec.existsSync()) {
      final pubContent = await pubspec.readAsString();
      final isFlutter = pubContent.contains('sdk: flutter');
      final target = guestFile != null ? '"$guestFile"' : '';
      command = isFlutter
          ? 'cd "$guestDir" && flutter test --machine $target 2>&1'
          : 'cd "$guestDir" && dart test --reporter json $target 2>&1';
      useDartMachine = true;
    } else if (pkgJson.existsSync()) {
      command = 'cd "$guestDir" && npm test 2>&1';
    } else {
      command = 'cd "$guestDir" && pytest 2>&1';
    }

    try {
      final output = await runtime.runCommand(command);
      if (useDartMachine) {
        _parseMachineJson(output);
      } else {
        _parsePlainOutput(output);
      }
    } catch (e) {
      state = state.copyWith(
        status: TestStatus.error,
        isRunning: false,
        rawOutput: e.toString(),
        results: [
          TestResult(
            name: 'Test execution error',
            status: TestStatus.error,
            error: e.toString(),
          ),
        ],
      );
    }
  }

  void _parseMachineJson(String output) {
    final testNames = <int, String>{};
    final testStartTimes = <int, int>{};
    final testErrors = <int, List<String>>{};
    final results = <TestResult>[];
    int passed = 0;
    int failed = 0;
    bool sawAnyJsonEvent = false;

    for (final rawLine in output.split('\n')) {
      final line = rawLine.trim();
      if (!line.startsWith('{') || !line.endsWith('}')) continue;

      try {
        final ev = jsonDecode(line);
        if (ev is! Map) continue;
        final type = ev['type']?.toString();
        if (type == null) continue;
        sawAnyJsonEvent = true;

        if (type == 'testStart' && ev['test'] is Map) {
          final test = ev['test'] as Map;
          final id = test['id'] as int?;
          final name = test['name']?.toString() ?? '';
          if (id != null &&
              name.isNotEmpty &&
              !name.startsWith('loading ') &&
              !name.startsWith('compiling ')) {
            testNames[id] = name;
            testStartTimes[id] = (ev['time'] as num?)?.toInt() ?? 0;
          }
        } else if (type == 'error') {
          final id = ev['testID'] as int?;
          if (id != null) {
            final msg = ev['error']?.toString() ?? '';
            final stack = ev['stackTrace']?.toString() ?? '';
            final combined = stack.isNotEmpty ? '$msg\n$stack' : msg;
            if (combined.trim().isNotEmpty) {
              testErrors.putIfAbsent(id, () => []).add(combined.trim());
            }
          }
        } else if (type == 'testDone') {
          final id = ev['testID'] as int?;
          final hidden = ev['hidden'] == true;
          final skipped = ev['skipped'] == true;
          if (id == null || hidden || skipped) continue;

          final name = testNames[id];
          if (name == null) continue;

          final resultStr = ev['result']?.toString() ?? '';
          final endTime = (ev['time'] as num?)?.toInt() ?? 0;
          final startTime = testStartTimes[id] ?? endTime;
          final duration = Duration(
            milliseconds: (endTime - startTime).clamp(0, 3600000),
          );

          if (resultStr == 'success') {
            passed++;
            results.add(
              TestResult(
                name: name,
                status: TestStatus.passed,
                duration: duration,
              ),
            );
          } else {
            failed++;
            final err = testErrors[id]?.join('\n\n');
            results.add(
              TestResult(
                name: name,
                status: TestStatus.failed,
                error: err,
                duration: duration,
              ),
            );
          }
        }
      } catch (_) {}
    }

    if (!sawAnyJsonEvent && results.isEmpty) {
      _parsePlainOutput(output);
      return;
    }

    if (results.isEmpty) {
      // Compilation failure or empty test suite
      final trimmed = output.trim();
      state = state.copyWith(
        status: TestStatus.error,
        results: [
          TestResult(
            name: 'No tests executed',
            status: TestStatus.error,
            error: trimmed.isNotEmpty
                ? (trimmed.length > 800
                    ? trimmed.substring(trimmed.length - 800)
                    : trimmed)
                : 'Check test/ directory or compilation errors.',
          ),
        ],
        passed: 0,
        failed: 0,
        rawOutput: output,
        isRunning: false,
      );
      return;
    }

    final status = failed > 0 ? TestStatus.failed : TestStatus.passed;
    state = state.copyWith(
      status: status,
      results: results,
      passed: passed,
      failed: failed,
      rawOutput: output,
      isRunning: false,
    );
  }

  void _parsePlainOutput(String output) {
    final results = <TestResult>[];
    int passed = 0;
    int failed = 0;

    for (final rawLine in output.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('✓') || line.startsWith('PASS ') || line.contains(' PASSED')) {
        passed++;
        results.add(
          TestResult(
            name: line.replaceFirst(RegExp(r'^[✓]\s*'), ''),
            status: TestStatus.passed,
          ),
        );
      } else if (line.startsWith('✗') ||
          line.startsWith('×') ||
          line.startsWith('FAIL ') ||
          line.contains(' FAILED')) {
        failed++;
        results.add(
          TestResult(
            name: line.replaceFirst(RegExp(r'^[✗×]\s*'), ''),
            status: TestStatus.failed,
          ),
        );
      }
    }

    if (results.isEmpty && output.trim().isNotEmpty) {
      final tail = output.trim();
      results.add(
        TestResult(
          name: 'Test output',
          status: TestStatus.error,
          error: tail.length > 800 ? tail.substring(tail.length - 800) : tail,
        ),
      );
    }

    final status = failed > 0
        ? TestStatus.failed
        : (passed > 0 ? TestStatus.passed : TestStatus.error);

    state = state.copyWith(
      status: status,
      results: results,
      passed: passed,
      failed: failed,
      rawOutput: output,
      isRunning: false,
    );
  }

  void clear() {
    state = const TestRunnerState();
  }
}

final testRunnerProvider =
    StateNotifierProvider<TestRunnerNotifier, TestRunnerState>(
  (ref) => TestRunnerNotifier(ref),
);

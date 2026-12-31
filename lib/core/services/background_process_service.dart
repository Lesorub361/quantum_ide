import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'runtime_service.dart';

enum BackgroundProcessStatus { running, exited, killed }

class BackgroundProcessEntry {
  BackgroundProcessEntry({
    required this.id,
    required this.command,
    required this.workingDirectory,
    required this.startedAt,
  });

  final String id;
  final String command;
  final String workingDirectory;
  final DateTime startedAt;

  BackgroundProcessStatus status = BackgroundProcessStatus.running;
  int? exitCode;
  StreamingCommand? handle;

  /// Rolling output tail (last lines), capped to keep memory bounded.
  final List<String> lines = [];

  bool get isRunning => status == BackgroundProcessStatus.running;

  void appendLine(String line, {bool replace = false}) {
    if (replace && lines.isNotEmpty) {
      lines[lines.length - 1] = line;
    } else {
      lines.add(line);
    }
    var total = 0;
    while (lines.length > 220) {
      total = lines.fold<int>(0, (sum, l) => sum + l.length + 1);
      if (total <= 60000) break;
      lines.removeAt(0);
    }
  }

  String tail(int count) {
    if (lines.isEmpty) return '(no output yet)';
    final n = count.clamp(1, lines.length);
    return lines.sublist(lines.length - n).join('\n');
  }

  String describe() {
    final age = DateTime.now().difference(startedAt).inSeconds;
    final state = switch (status) {
      BackgroundProcessStatus.running => 'running',
      BackgroundProcessStatus.exited => 'exited($exitCode)',
      BackgroundProcessStatus.killed => 'killed($exitCode)',
    };
    return '$id [$state, ${age}s] $command';
  }
}

/// Long-running processes (dev servers, watch builds) owned by the app
/// instead of a single agent turn: a process started by the agent outlives
/// the turn, its output tail stays readable, and it can be stopped later.
class BackgroundProcessService extends ChangeNotifier {
  final Map<String, BackgroundProcessEntry> _entries = {};
  static const _uuid = Uuid();

  List<BackgroundProcessEntry> get entries =>
      _entries.values.toList(growable: false)
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

  BackgroundProcessEntry? byId(String id) => _entries[id.trim()];

  String start(
    RuntimeService runtime, {
    required String command,
    required String workingDirectory,
  }) {
    final id = _uuid.v4().substring(0, 8);
    final entry = BackgroundProcessEntry(
      id: id,
      command: command,
      workingDirectory: workingDirectory,
      startedAt: DateTime.now(),
    );
    _entries[id] = entry;
    _pruneFinished();
    final handle = runtime.runCommandStream(
      command,
      workingDirectory: workingDirectory,
      onLine: (line, {bool isError = false, bool replace = false}) {
        entry.appendLine(line, replace: replace);
      },
    );
    entry.handle = handle;
    notifyListeners();
    unawaited(
      handle.exitCode.then((code) {
        entry.exitCode = code;
        entry.status = entry.handle?.isCancelled == true || code == 130
            ? BackgroundProcessStatus.killed
            : BackgroundProcessStatus.exited;
        notifyListeners();
      }),
    );
    return id;
  }

  Future<void> stop(String id) async {
    final entry = byId(id);
    if (entry == null || !entry.isRunning) return;
    await entry.handle?.kill();
    entry.status = BackgroundProcessStatus.killed;
    notifyListeners();
  }

  void _pruneFinished() {
    final finished = entries.where((e) => !e.isRunning).toList();
    // Keep at most 20 finished entries readable; drop the oldest.
    for (final old in finished.skip(20)) {
      _entries.remove(old.id);
    }
  }

  void clearFinished() {
    _entries.removeWhere((_, e) => !e.isRunning);
    notifyListeners();
  }
}

final backgroundProcessServiceProvider =
    ChangeNotifierProvider<BackgroundProcessService>(
      (ref) => BackgroundProcessService(),
    );

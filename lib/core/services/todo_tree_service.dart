import 'dart:io';
import 'dart:isolate';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';

class TodoItem {
  final String filePath; // workspace-relative path for display
  final String absolutePath; // full path for editorProvider.openFile
  final int line; // 1-indexed
  final String text;
  final String type;

  const TodoItem({
    required this.filePath,
    required this.absolutePath,
    required this.line,
    required this.text,
    required this.type,
  });
}

class TodoTreeState {
  final List<TodoItem> items;
  final bool isLoading;
  final String? filter;

  const TodoTreeState({
    this.items = const [],
    this.isLoading = false,
    this.filter,
  });

  TodoTreeState copyWith({
    List<TodoItem>? items,
    bool? isLoading,
    String? filter,
    bool clearFilter = false,
  }) {
    return TodoTreeState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      filter: clearFilter ? null : (filter ?? this.filter),
    );
  }

  List<TodoItem> get filtered {
    if (filter == null || filter!.isEmpty) return items;
    final lower = filter!.toLowerCase();
    return items
        .where(
          (i) =>
              i.text.toLowerCase().contains(lower) ||
              i.filePath.toLowerCase().contains(lower) ||
              i.type.toLowerCase().contains(lower),
        )
        .toList();
  }
}

class TodoTreeNotifier extends StateNotifier<TodoTreeState> {
  final Ref _ref;

  /// Requires comment syntax (`//`, `#`, `/*`, `*`, `<!--`) before the marker
  /// so identifiers like `TodoItem` or `BUG_REPORT` are never false positives.
  static final RegExp _commentTodoRe = RegExp(
    r'(?://|#|/\*|\*|<!--)\s*(TODO|FIXME|HACK|XXX|BUG)\b[:\s-]*(.*)$',
  );

  static const Set<String> _ignoredDirs = {
    'build',
    'dist',
    'out',
    'target',
    'node_modules',
    '.dart_tool',
    '.git',
    '.venv',
    '__pycache__',
    'Pods',
  };

  TodoTreeNotifier(this._ref) : super(const TodoTreeState());

  int _scanGeneration = 0;

  Future<void> scan() async {
    final workspacePath = _ref.read(workspaceProvider).currentPath;
    if (workspacePath == null || workspacePath.isEmpty) return;

    final gen = ++_scanGeneration;
    state = state.copyWith(isLoading: true);

    List<TodoItem>? items;
    if (QuantumCoreBridge.instance.isAvailable) {
      final rustItems = await QuantumCoreBridge.instance.scanTodos(
        workspacePath,
      );
      if (rustItems != null) {
        items = [
          for (final it in rustItems)
            TodoItem(
              filePath: it.filePath,
              absolutePath: it.absolutePath,
              line: it.line,
              text: it.text,
              type: it.kind,
            ),
        ];
      }
    }
    items ??= await Isolate.run(() => _scanWorkspaceInIsolate(workspacePath));
    if (!mounted || gen != _scanGeneration) return;

    state = state.copyWith(items: items, isLoading: false);
  }

  static List<TodoItem> _scanWorkspaceInIsolate(String rootPath) {
    final items = <TodoItem>[];
    final rootDir = Directory(rootPath);
    if (!rootDir.existsSync()) return items;

    final trailingCommentRe = RegExp(r'\s*(?:\*/|-->)\s*$');
    void walk(Directory dir) {
      List<FileSystemEntity> entries;
      try {
        entries = dir.listSync(followLinks: false);
      } catch (_) {
        return;
      }
      for (final entity in entries) {
        if (entity is File) {
          final ext = p.extension(entity.path).toLowerCase();
          if (!_isScannableStatic(ext)) continue;
          try {
            if (entity.lengthSync() > 512 * 1024) continue;
            final content = entity.readAsStringSync();
            final lines = content.split('\n');
            final relativePath = p.relative(entity.path, from: rootPath);

            for (int i = 0; i < lines.length; i++) {
              final match = _commentTodoRe.firstMatch(lines[i]);
              if (match == null) continue;
              final type = match.group(1)!;
              var body = (match.group(2) ?? '').trim();
              body = body.replaceAll(trailingCommentRe, '').trim();
              final text = body.isEmpty ? type : body;
              items.add(
                TodoItem(
                  filePath: relativePath,
                  absolutePath: entity.path,
                  line: i + 1,
                  text: text.length > 120
                      ? '${text.substring(0, 120)}...'
                      : text,
                  type: type,
                ),
              );
            }
          } catch (_) {}
        } else if (entity is Directory) {
          final name = p.basename(entity.path);
          if (!name.startsWith('.') && !_ignoredDirs.contains(name)) {
            walk(entity);
          }
        }
      }
    }

    walk(rootDir);

    const typeOrder = {'FIXME': 0, 'BUG': 1, 'TODO': 2, 'HACK': 3, 'XXX': 4};
    items.sort((a, b) {
      final cmp = (typeOrder[a.type] ?? 5).compareTo(typeOrder[b.type] ?? 5);
      if (cmp != 0) return cmp;
      final pathCmp = a.filePath.compareTo(b.filePath);
      if (pathCmp != 0) return pathCmp;
      return a.line.compareTo(b.line);
    });
    return items;
  }

  static bool _isScannableStatic(String ext) {
    return const {
      '.dart',
      '.ts',
      '.js',
      '.tsx',
      '.jsx',
      '.py',
      '.java',
      '.kt',
      '.swift',
      '.go',
      '.rs',
      '.c',
      '.cpp',
      '.h',
      '.hpp',
      '.sh',
      '.yaml',
      '.yml',
      '.html',
      '.css',
    }.contains(ext);
  }

  void setFilter(String? filter) {
    state = state.copyWith(
      filter: filter,
      clearFilter: filter == null || filter.isEmpty,
    );
  }
}

final todoTreeProvider = StateNotifierProvider<TodoTreeNotifier, TodoTreeState>(
  (ref) => TodoTreeNotifier(ref),
);

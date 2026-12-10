/// Workspace sandbox: path resolution confined to a root, plus checkpoints
/// so a whole turn of edits can be rolled back.
library;

import 'dart:io';

class WorkspaceException implements Exception {
  WorkspaceException(this.message);
  final String message;
  @override
  String toString() => message;
}

class Workspace {
  Workspace(String root) : root = Directory(root).absolute.path;

  final String root;

  /// path → original content (null = file did not exist before).
  final _checkpoint = <String, String?>{};

  /// Resolves [path] (absolute or relative to the root) and refuses anything
  /// outside the workspace.
  String resolve(String path) {
    final full = File(
      path.startsWith('/') ? path : '$root/$path',
    ).absolute.uri.normalizePath().toFilePath();
    final normRoot = Directory(root).uri.normalizePath().toFilePath();
    final rootNoSlash = normRoot.endsWith('/')
        ? normRoot.substring(0, normRoot.length - 1)
        : normRoot;
    if (full != rootNoSlash && !full.startsWith('$rootNoSlash/')) {
      throw WorkspaceException('Path "$path" is outside the workspace.');
    }
    return full;
  }

  String relative(String fullPath) => fullPath.startsWith('$root/')
      ? fullPath.substring(root.length + 1)
      : fullPath;

  /// Call before modifying [fullPath]; only the first call per file counts.
  void snapshot(String fullPath) {
    if (_checkpoint.containsKey(fullPath)) return;
    final f = File(fullPath);
    _checkpoint[fullPath] = f.existsSync() ? f.readAsStringSync() : null;
  }

  bool get hasChanges => _checkpoint.isNotEmpty;

  /// Restores every touched file; returns the number of files restored.
  int rollback() {
    var n = 0;
    _checkpoint.forEach((path, original) {
      final f = File(path);
      if (original == null) {
        if (f.existsSync()) f.deleteSync();
      } else {
        f.writeAsStringSync(original);
      }
      n++;
    });
    _checkpoint.clear();
    return n;
  }

  void clearCheckpoint() => _checkpoint.clear();
}

import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:quantum_ide/features/file_explorer/domain/file_node.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/file_tree_node.dart';
import 'package:path/path.dart' as p;
import 'package:archive/archive_io.dart';
import 'package:quantum_core_ffi/quantum_core_ffi.dart';

class FileExplorerState {
  final String currentPath;
  final AsyncValue<List<FileNode>> files;

  FileExplorerState({
    required this.currentPath,
    this.files = const AsyncValue.loading(),
  });

  FileExplorerState copyWith({
    String? currentPath,
    AsyncValue<List<FileNode>>? files,
  }) {
    return FileExplorerState(
      currentPath: currentPath ?? this.currentPath,
      files: files ?? this.files,
    );
  }
}

class FileExplorerNotifier extends StateNotifier<FileExplorerState> {
  final Ref _ref;
  FileExplorerNotifier(this._ref, String initialPath) : super(FileExplorerState(currentPath: initialPath)) {
    if (initialPath.isNotEmpty) {
      scanDirectory(initialPath);
    }
    
    // React to sort mode changes reactively
    _ref.listen<FileSortMode>(fileSortModeProvider, (previous, next) {
      if (state.currentPath.isNotEmpty) {
        scanDirectory(state.currentPath);
      }
    });

    // React to workspace changes — rescan when a different project is opened
    _ref.listen<WorkspaceState>(workspaceProvider, (previous, next) {
      final newPath = next.currentPath;
      if (newPath != null && newPath != state.currentPath) {
        scanDirectory(newPath);
      } else if (newPath == null && state.currentPath.isNotEmpty) {
        // Workspace closed — clear explorer
        state = state.copyWith(currentPath: '', files: const AsyncValue.data([]));
      }
    });
  }

  Future<void> scanDirectory(String path) async {
    if (path.isEmpty) {
      state = state.copyWith(files: const AsyncValue.data([]));
      return;
    }
    
    state = state.copyWith(files: const AsyncValue.loading(), currentPath: path);
    try {
      final sortMode = _ref.read(fileSortModeProvider);

      // Fast native Rust directory listing + stat + sort off the UI thread.
      if (QuantumCoreBridge.instance.isAvailable) {
        final sortStr = switch (sortMode) {
          FileSortMode.size => 'size',
          FileSortMode.date => 'date',
          FileSortMode.name => 'name',
        };
        final rust = await QuantumCoreBridge.instance.listDir(
          path: path,
          sortBy: sortStr,
          includeHidden: true,
        );
        if (rust != null && rust.ok) {
          final nodes = [
            for (final e in rust.entries)
              FileNode(
                name: e.name,
                path: e.path,
                isDirectory: e.isDir,
                size: e.size,
                modified: DateTime.fromMillisecondsSinceEpoch(e.modifiedMs),
              ),
          ];
          state = state.copyWith(files: AsyncValue.data(nodes));
          return;
        }
      }

      final dir = Directory(path);
      if (!await dir.exists()) {
        state = state.copyWith(files: AsyncValue.error('Directory does not exist: $path', StackTrace.current));
        return;
      }

      final List<FileSystemEntity> entities = [];
      await for (final entity in dir.list()) {
        entities.add(entity);
      }
      
      final nodes = entities.map((e) => FileNode.fromEntity(e)).toList();
      
      nodes.sort((a, b) {
        if (a.isDirectory != b.isDirectory) {
          return a.isDirectory ? -1 : 1;
        }
        switch (sortMode) {
          case FileSortMode.size:
            return b.size.compareTo(a.size);
          case FileSortMode.date:
            return b.modified.compareTo(a.modified);
          case FileSortMode.name:
            return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        }
      });

      state = state.copyWith(files: AsyncValue.data(nodes));
    } catch (e, stack) {
      state = state.copyWith(files: AsyncValue.error('Failed to list directory: $e', stack));
    }
  }

  void navigateTo(String path) {
    scanDirectory(path);
  }

  void goUp() {
    final parent = Directory(state.currentPath).parent.path;
    // Safety: never navigate above the workspace root
    final workspace = _ref.read(workspaceProvider).currentPath;
    if (workspace != null && state.currentPath == workspace) return;
    scanDirectory(parent);
  }

  Future<void> deleteEntity(String path) async {
    try {
      final isDir = await Directory(path).exists();
      final entity = isDir ? Directory(path) : File(path);
      await entity.delete(recursive: true);

      await scanDirectory(state.currentPath);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> renameEntity(String oldPath, String newName) async {
    try {
      final parentDir = Directory(oldPath).parent.path;
      final newPath = p.join(parentDir, newName);
      final isDir = await Directory(oldPath).exists();
      final entity = isDir ? Directory(oldPath) : File(oldPath);
      await entity.rename(newPath);

      await scanDirectory(state.currentPath);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> compressToZip(List<String> paths, String zipName) async {
    try {
      final zipFilePath = p.join(state.currentPath, zipName.endsWith('.zip') ? zipName : '$zipName.zip');
      if (QuantumCoreBridge.instance.isAvailable) {
        final res = await QuantumCoreBridge.instance.zipCreate(
          sources: paths,
          outputZip: zipFilePath,
          baseDir: state.currentPath,
        );
        if (res != null && res.ok) {
          await scanDirectory(state.currentPath);
          return;
        }
      }
      final encoder = ZipFileEncoder();
      encoder.create(zipFilePath);
      
      for (final path in paths) {
        final file = File(path);
        if (await file.exists()) {
          await encoder.addFile(file);
        } else {
          final dir = Directory(path);
          if (await dir.exists()) {
            await encoder.addDirectory(dir);
          }
        }
      }
      encoder.close();

      await scanDirectory(state.currentPath);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> extractZip(String zipPath) async {
    try {
      final currentFolder = p.basename(state.currentPath);
      final zipBase = p.basenameWithoutExtension(zipPath);
      if (QuantumCoreBridge.instance.isAvailable) {
        final res = await QuantumCoreBridge.instance.zipExtract(
          zipPath: zipPath,
          targetDir: state.currentPath,
          stripSingleRootIfMatches: [currentFolder, zipBase],
        );
        if (res != null && res.ok) {
          await scanDirectory(state.currentPath);
          return;
        }
      }

      final bytes = await File(zipPath).readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);
      
      // Detect if all archive entries share a single common root directory
      String? singleRootDir;
      for (final file in archive) {
        final cleanName = file.name.replaceAll('\\', '/').trim();
        final parts = cleanName.split('/').where((s) => s.isNotEmpty && s != '.').toList();
        if (parts.isEmpty) continue;
        final root = parts.first;
        if (singleRootDir == null) {
          singleRootDir = root;
        } else if (singleRootDir != root) {
          singleRootDir = null;
          break;
        }
      }

      final shouldStrip = singleRootDir != null && (currentFolder == singleRootDir || currentFolder == zipBase);

      for (final file in archive) {
        var filename = file.name.replaceAll('\\', '/');
        if (shouldStrip && filename.startsWith('$singleRootDir/')) {
          filename = filename.substring(singleRootDir.length + 1);
        }
        if (filename.isEmpty || filename == '.') continue;

        final destPath = p.join(state.currentPath, filename);
        if (file.isFile) {
          final data = file.content as List<int>;
          final outFile = File(destPath);
          await outFile.create(recursive: true);
          await outFile.writeAsBytes(data);
        } else {
          final outDir = Directory(destPath);
          await outDir.create(recursive: true);
        }
      }
      
      await scanDirectory(state.currentPath);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteMultipleEntities(List<String> paths) async {
    try {
      for (final path in paths) {
        final isDir = await Directory(path).exists();
        final entity = isDir ? Directory(path) : File(path);
        await entity.delete(recursive: true);
      }
      await scanDirectory(state.currentPath);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> moveEntity(String oldPath, String targetDir) async {
    try {
      final fileName = p.basename(oldPath);
      final newPath = p.join(targetDir, fileName);
      if (oldPath == newPath) return; // same path

      final isDir = FileSystemEntity.typeSync(oldPath) == FileSystemEntityType.directory;
      if (isDir) {
        await Directory(oldPath).rename(newPath);
      } else {
        await File(oldPath).rename(newPath);
      }

      await scanDirectory(state.currentPath);
    } catch (e) {
      rethrow;
    }
  }
}

final fileTreeRefreshProvider = StateProvider<int>((ref) => 0);

final fileExplorerProvider = StateNotifierProvider<FileExplorerNotifier, FileExplorerState>((ref) {
  final workspace = ref.watch(workspaceProvider);
  final initialPath = workspace.currentPath ?? '';
  return FileExplorerNotifier(ref, initialPath);
});

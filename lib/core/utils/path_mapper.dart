import 'package:path/path.dart' as p;
import 'dart:io';

class PathMapper {
  static const String externalBase = '/storage/emulated/0/QuantumIDE';
  static const String internalGuestBase = '/root/projects';
  static const String externalGuestBase = '/root/projects/external';

  static bool get _isMobile => Platform.isAndroid || Platform.isIOS;

  /// Normalizes a path for cross-service comparisons (handling Android's
  /// `/data/data/` vs `/data/user/0/` alias).
  static String normalizeForComparison(String path) {
    final norm = p.normalize(path);
    if (Platform.isAndroid) {
      return norm.replaceFirst('/data/data/', '/data/user/0/');
    }
    return norm;
  }

  /// Returns true when [path] is equal to or strictly inside [workspacePath].
  /// Returns false if either path is empty.
  static bool isInWorkspace(String path, String workspacePath) {
    if (path.isEmpty || workspacePath.isEmpty) return false;
    final normPath = normalizeForComparison(path);
    final normWorkspace = normalizeForComparison(workspacePath);
    if (normPath == normWorkspace) return true;
    final prefix = normWorkspace.endsWith(p.separator)
        ? normWorkspace
        : '$normWorkspace${p.separator}';
    return normPath.startsWith(prefix);
  }

  static String? _rebase(String path, String from, String to) =>
      path.startsWith(from) ? p.join(to, p.relative(path, from: from)) : null;

  /// Maps a host path (e.g. /data/user/0/.../files/projects/my_project)
  /// to its external mirror path (e.g. /sdcard/QuantumIDE/my_project).
  static String mapToExternal(String hostPath, String appFilesDir) {
    if (!_isMobile) return hostPath;
    return _rebase(hostPath, p.join(appFilesDir, 'projects'), externalBase) ??
        hostPath;
  }

  /// Maps an external path or internal host path to the GUEST path (Ubuntu path).
  /// This is critical for terminal commands and build tools.
  static String mapToGuest(String path, String appFilesDir) {
    if (!_isMobile) return path;

    // If it's already a guest path, leave it (mostly)
    if (path.startsWith('/root') ||
        path.startsWith('/tmp') ||
        path.startsWith('/bin') ||
        path.startsWith('/sdcard')) {
      return path;
    }

    return _rebase(path, externalBase, externalGuestBase) ??
        _rebase(path, p.join(appFilesDir, 'projects'), internalGuestBase) ??
        _rebase(path, '/storage/emulated/0', '/sdcard') ??
        path;
  }

  /// Maps a guest path (e.g. /root/projects/my_project) back to its host path.
  static String mapToHost(
    String guestPath,
    String appFilesDir, {
    String? activeWorkspacePath,
  }) {
    if (!_isMobile) return guestPath;

    final internalHostBase =
        activeWorkspacePath != null && activeWorkspacePath.startsWith(externalBase)
            ? externalBase
            : p.join(appFilesDir, 'projects');

    return _rebase(guestPath, externalGuestBase, externalBase) ??
        _rebase(guestPath, internalGuestBase, internalHostBase) ??
        _rebase(guestPath, '/root', p.join(appFilesDir, 'rootfs', 'ubuntu', 'root')) ??
        _rebase(guestPath, '/tmp', p.join(appFilesDir, 'tmp')) ??
        _rebase(guestPath, '/sdcard', '/storage/emulated/0') ??
        (guestPath.startsWith('/')
            ? p.join(appFilesDir, 'rootfs', 'ubuntu', guestPath.substring(1))
            : guestPath);
  }
}

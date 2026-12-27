import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:quantum_ide/core/services/android_app_installer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppUpdateInfo {
  final int versionCode;
  final String versionName;
  final String apkUrl;
  final String sha256;
  final int sizeBytes;
  final String notes;

  const AppUpdateInfo({
    required this.versionCode,
    required this.versionName,
    required this.apkUrl,
    required this.sha256,
    required this.sizeBytes,
    required this.notes,
  });

  factory AppUpdateInfo.fromJson(
    Map<String, dynamic> json, {
    String? preferredAbi,
  }) {
    final rootCode = json['versionCode'] is int
        ? json['versionCode'] as int
        : int.tryParse(json['versionCode']?.toString() ?? '0') ?? 0;
    final rootName = json['versionName']?.toString() ?? '$rootCode';
    final notes = json['notes']?.toString() ?? '';

    // Prefer ABI-specific split APK artifact (e.g. arm64-v8a / armeabi-v7a /
    // x86_64) before falling back to universal `online` / `default`.
    final artifacts = json['artifacts'] as Map<String, dynamic>?;
    final artifact =
        (artifacts != null
            ? ((preferredAbi != null ? artifacts[preferredAbi] : null) ??
                artifacts['online'] ??
                artifacts['default'] ??
                artifacts.values.firstOrNull)
            : null) ??
        json;

    final url = (artifact['url'] ?? artifact['apkUrl'])?.toString() ?? '';
    final sha256 = (artifact['sha256'] ?? '')?.toString().toLowerCase() ?? '';
    final size = artifact['sizeBytes'] is int
        ? artifact['sizeBytes'] as int
        : int.tryParse(artifact['sizeBytes']?.toString() ?? '0') ?? 0;

    return AppUpdateInfo(
      versionCode: rootCode,
      versionName: rootName,
      apkUrl: url,
      sha256: sha256,
      sizeBytes: size,
      notes: notes,
    );
  }
}

class AppUpdateState {
  final bool isChecking;
  final AppUpdateInfo? updateInfo;
  final bool isDownloading;
  final double downloadProgress;
  final int downloadedBytes;
  final int totalBytes;
  final int speedBytesPerSec;
  final String? errorMessage;
  final String? statusMessage;
  final String? downloadedApkPath;
  final String currentVersion;
  final String currentBuildNumber;

  const AppUpdateState({
    this.isChecking = false,
    this.updateInfo,
    this.isDownloading = false,
    this.downloadProgress = 0.0,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.speedBytesPerSec = 0,
    this.errorMessage,
    this.statusMessage,
    this.downloadedApkPath,
    this.currentVersion = '1.2.115',
    this.currentBuildNumber = '132',
  });

  bool get hasUpdate => updateInfo != null;

  AppUpdateState copyWith({
    bool? isChecking,
    AppUpdateInfo? updateInfo,
    bool clearUpdateInfo = false,
    bool? isDownloading,
    double? downloadProgress,
    int? downloadedBytes,
    int? totalBytes,
    int? speedBytesPerSec,
    String? errorMessage,
    bool clearError = false,
    String? statusMessage,
    String? downloadedApkPath,
    String? currentVersion,
    String? currentBuildNumber,
  }) {
    return AppUpdateState(
      isChecking: isChecking ?? this.isChecking,
      updateInfo: clearUpdateInfo ? null : (updateInfo ?? this.updateInfo),
      isDownloading: isDownloading ?? this.isDownloading,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      speedBytesPerSec: speedBytesPerSec ?? this.speedBytesPerSec,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      statusMessage: statusMessage ?? this.statusMessage,
      downloadedApkPath: downloadedApkPath ?? this.downloadedApkPath,
      currentVersion: currentVersion ?? this.currentVersion,
      currentBuildNumber: currentBuildNumber ?? this.currentBuildNumber,
    );
  }
}

class AppUpdateService extends StateNotifier<AppUpdateState> {
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
    headers: {
      'User-Agent': 'QuantumIDE-Updater',
    },
  ));

  static const String githubApiLatestRelease =
      'https://api.github.com/repos/Lesorub361/quantum_ide/releases/latest';

  static const String defaultManifestUrl =
      'https://raw.githubusercontent.com/Lesorub361/quantum_ide/main/quantum-ide-update.json';

  AppUpdateService() : super(const AppUpdateState()) {
    _initCurrentVersion();
  }

  Future<void> _initCurrentVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      state = state.copyWith(
        currentVersion: packageInfo.version,
        currentBuildNumber: packageInfo.buildNumber,
      );
    } catch (_) {}
  }

  static final _nonVersionRe = RegExp(r'[^0-9.]');
  static final _vPrefixRe = RegExp(r'^[vV]');

  static const MethodChannel _platform = MethodChannel('com.example.quantum_ide/native');

  /// The ABI-specific APK published in GitHub releases (arm64-v8a,
  /// armeabi-v7a, x86_64). Never offer an arm64 APK to a 32-bit/x86 device.
  String? _cachedLinuxArch;

  String _linuxArch() {
    if (_cachedLinuxArch != null) return _cachedLinuxArch!;
    try {
      final res = Process.runSync('uname', const ['-m']);
      final out = res.stdout.toString().trim().toLowerCase();
      if (out.contains('aarch64') || out.contains('arm64')) {
        _cachedLinuxArch = 'arm64';
      } else {
        _cachedLinuxArch = 'x64';
      }
    } catch (_) {
      _cachedLinuxArch = 'x64';
    }
    return _cachedLinuxArch!;
  }

  Future<String> _deviceAbi() async {
    if (Platform.isLinux) return 'linux-${_linuxArch()}';
    if (!Platform.isAndroid) return 'universal';
    try {
      final abi = await _platform.invokeMethod<String>('getAbi');
      if (abi != null && abi.isNotEmpty) return abi;
    } catch (_) {}
    return 'arm64-v8a';
  }

  bool _isSystemDebInstall() {
    if (!Platform.isLinux) return false;
    try {
      if (!Platform.resolvedExecutable.startsWith('/opt/quantum_ide/')) {
        return false;
      }
      if (!File('/var/lib/dpkg/info/quantum-ide.list').existsSync()) {
        return false;
      }
      final mounts = File('/proc/mounts').readAsStringSync();
      for (final line in mounts.split('\n')) {
        final parts = line.split(' ');
        if (parts.length >= 4 && (parts[1] == '/usr' || parts[1] == '/')) {
          final opts = parts[3].split(',');
          if (opts.contains('ro')) return false;
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String> _apkNameForAbi() async {
    if (Platform.isLinux) {
      final arch = _linuxArch();
      return _isSystemDebInstall()
          ? 'quantum_ide-linux-$arch.deb'
          : 'quantum_ide-linux-$arch.tar.gz';
    }
    final abi = await _deviceAbi();
    return abi == 'universal' ? 'app-release.apk' : 'app-$abi-release.apk';
  }

  bool _isFallbackAssetForPlatform(String name) {
    if (Platform.isLinux) {
      final arch = _linuxArch();
      return name == 'quantum_ide-linux-$arch.tar.gz' ||
          name == 'quantum_ide-linux-$arch.deb';
    }
    return name.endsWith('.apk');
  }

  /// Extracts a verified SHA-256 from the GitHub release asset `digest`
  /// field (`sha256:<hex>`). Returns an empty string when unavailable.
  String _digestFromAsset(Map<String, dynamic> asset) {
    final digest = asset['digest']?.toString() ?? '';
    if (digest.toLowerCase().startsWith('sha256:')) {
      return digest.substring(7).trim().toLowerCase();
    }
    return '';
  }

  static bool isNewerVersion(String latest, String current) {
    try {
      final cleanLatest = latest.replaceAll(_nonVersionRe, '');
      final cleanCurrent = current.replaceAll(_nonVersionRe, '');
      final v1 = cleanLatest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
      final v2 = cleanCurrent.split('.').map((e) => int.tryParse(e) ?? 0).toList();
      for (int i = 0; i < math.max(v1.length, v2.length); i++) {
        final num1 = i < v1.length ? v1[i] : 0;
        final num2 = i < v2.length ? v2[i] : 0;
        if (num1 > num2) return true;
        if (num1 < num2) return false;
      }
    } catch (_) {}
    return false;
  }

  Future<AppUpdateInfo?> checkForUpdates({String? customManifestUrl, bool silent = false}) async {
    state = state.copyWith(
      isChecking: true,
      clearError: true,
      statusMessage: silent ? null : 'Проверка обновлений QuantumIDE...',
    );

    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;
      final currentCode = int.tryParse(packageInfo.buildNumber) ?? 1;

      state = state.copyWith(
        currentVersion: currentVersion,
        currentBuildNumber: packageInfo.buildNumber,
      );

      // 1. Try GitHub Web Releases Redirect (NEVER rate-limited by GitHub API!)
      try {
        final redirectResponse = await _dio.get(
          'https://github.com/Lesorub361/quantum_ide/releases/latest',
          options: Options(
            followRedirects: false,
            validateStatus: (status) => status != null && status >= 200 && status < 400,
          ),
        );
        String? targetUrl;
        if (redirectResponse.statusCode == 302 || redirectResponse.statusCode == 301) {
          targetUrl = redirectResponse.headers.value('location');
        } else {
          targetUrl = redirectResponse.realUri.toString();
        }
        if (targetUrl != null && targetUrl.contains('/releases/tag/')) {
          final tag = targetUrl.split('/releases/tag/').last.trim();
          final cleanVersion = tag.replaceFirst(_vPrefixRe, '');
          if (isNewerVersion(cleanVersion, currentVersion)) {
            final apkName = await _apkNameForAbi();
            var apkUrl =
                'https://github.com/Lesorub361/quantum_ide/releases/download/$tag/$apkName';

            String detailedNotes = '';
            int sizeBytes = 30 * 1024 * 1024;
            String sha256 = '';
            int manifestCode = 0;

            // Raw manifest: only trust notes/checksum/versionCode if the
            // manifest version matches the resolved latest tag.
            try {
              final manifestRes = await _dio.get(defaultManifestUrl);
              if (manifestRes.statusCode == 200 && manifestRes.data != null) {
                final mData = manifestRes.data is Map<String, dynamic>
                    ? manifestRes.data as Map<String, dynamic>
                    : jsonDecode(manifestRes.data.toString()) as Map<String, dynamic>;
                final mVer = (mData['versionName'] ?? mData['version'] ?? '')
                    .toString()
                    .replaceFirst(_vPrefixRe, '')
                    .trim();
                if (mVer == cleanVersion) {
                  final mNotes = mData['notes']?.toString();
                  if (mNotes != null && mNotes.isNotEmpty) {
                    detailedNotes = mNotes;
                  }
                  final abiKey = await _deviceAbi();
                  final mArtifacts = mData['artifacts'] as Map<String, dynamic>?;
                  final mArt = (mArtifacts?[abiKey] ?? mArtifacts?['online'])
                      as Map<String, dynamic>?;
                  final mSize = mArt?['sizeBytes'];
                  if (mSize is int && mSize > 0) {
                    sizeBytes = mSize;
                  }
                  final mSha = mArt?['sha256']?.toString() ?? '';
                  if (mSha.length == 64) sha256 = mSha.toLowerCase();
                  final mCode = mData['versionCode'];
                  if (mCode is int) manifestCode = mCode;
                }
              }
            } catch (_) {}

            // GitHub API carries the authoritative release body, per-asset
            // digest (sha256:...) and exact sizes.
            try {
              final ghRes = await _dio.get(githubApiLatestRelease);
              if (ghRes.statusCode == 200 && ghRes.data is Map<String, dynamic>) {
                final data = ghRes.data as Map<String, dynamic>;
                final body = data['body']?.toString().trim() ?? '';
                if (body.isNotEmpty) detailedNotes = body;
                final assets = (data['assets'] as List<dynamic>?) ?? <dynamic>[];
                Map<String, dynamic>? matched;
                for (final a in assets) {
                  if (a is Map<String, dynamic> &&
                      a['name']?.toString() == apkName &&
                      a['state'] == 'uploaded') {
                    matched = a;
                    break;
                  }
                }
                matched ??= assets.whereType<Map<String, dynamic>>().firstWhere(
                      (a) => _isFallbackAssetForPlatform(a['name']?.toString() ?? ''),
                      orElse: () => <String, dynamic>{},
                    );
                if (matched.isNotEmpty) {
                  final url = matched['browser_download_url']?.toString();
                  if (url != null && url.isNotEmpty) apkUrl = url;
                  final digest = _digestFromAsset(matched);
                  if (digest.isNotEmpty) sha256 = digest;
                  final size = matched['size'];
                  if (size is int && size > 0) sizeBytes = size;
                }
              }
            } catch (_) {}

            final finalNotes = detailedNotes.isNotEmpty
                ? detailedNotes
                : 'Доступно обновление QuantumIDE v$cleanVersion.\n'
                    'Нажмите «Скачать и установить» для обновления в 1 клик.';

            final info = AppUpdateInfo(
              versionCode: manifestCode > 0 ? manifestCode : currentCode,
              versionName: cleanVersion,
              apkUrl: apkUrl,
              sha256: sha256,
              sizeBytes: sizeBytes,
              notes: finalNotes,
            );
            state = state.copyWith(
              isChecking: false,
              updateInfo: info,
              statusMessage: 'Доступна новая версия $cleanVersion!',
            );
            return info;
          }
        }
      } catch (redirectError) {
        debugPrint('[AppUpdateService] Web redirect check fallback: $redirectError');
      }

      // 2. Try GitHub Releases API (provides exact release notes & sizes when not rate-limited)
      try {
        final ghResponse = await _dio.get(githubApiLatestRelease);
        if (ghResponse.statusCode == 200 && ghResponse.data is Map<String, dynamic>) {
          final data = ghResponse.data as Map<String, dynamic>;
          final tagName = data['tag_name']?.toString() ?? '';
          final cleanVersion = tagName.replaceFirst(_vPrefixRe, '');
          final notes = data['body']?.toString() ?? '';
          final assets = (data['assets'] as List<dynamic>?) ?? [];

          // Select the APK matching THIS device's ABI (never force arm64).
          final wantedName = await _apkNameForAbi();
          String apkUrl = '';
          int sizeBytes = 0;
          String sha256 = '';
          Map<String, dynamic>? selected;
          for (final a in assets) {
            if (a is Map<String, dynamic> && a['name']?.toString() == wantedName) {
              selected = a;
              break;
            }
          }
          selected ??= assets.whereType<Map<String, dynamic>>().firstWhere(
                (a) => Platform.isLinux
                    ? _isFallbackAssetForPlatform(a['name']?.toString() ?? '')
                    : a['name']?.toString() == 'app-release.apk',
                orElse: () => <String, dynamic>{},
              );
          if (selected.isNotEmpty) {
            apkUrl = selected['browser_download_url']?.toString() ?? '';
            sizeBytes = (selected['size'] is int) ? selected['size'] as int : 0;
            sha256 = _digestFromAsset(selected);
          }

          if (isNewerVersion(cleanVersion, currentVersion) && apkUrl.isNotEmpty) {
            final info = AppUpdateInfo(
              versionCode: currentCode,
              versionName: cleanVersion,
              apkUrl: apkUrl,
              sha256: sha256,
              sizeBytes: sizeBytes,
              notes: notes,
            );
            state = state.copyWith(
              isChecking: false,
              updateInfo: info,
              statusMessage: 'Доступна новая версия $cleanVersion!',
            );
            return info;
          }
        }
      } catch (ghError) {
        debugPrint('[AppUpdateService] GitHub API rate-limited or unavailable, falling back to raw manifest');
      }

      // 2. Fallback to raw manifest if GitHub API failed or rate-limited
      final prefs = await SharedPreferences.getInstance();
      final manifestUrl = customManifestUrl ??
          prefs.getString('app_update_manifest_url') ??
          defaultManifestUrl;

      final response = await _dio.get(manifestUrl);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : jsonDecode(response.data.toString()) as Map<String, dynamic>;

        final info = AppUpdateInfo.fromJson(
          data,
          preferredAbi: await _deviceAbi(),
        );
        if ((info.versionCode > currentCode || isNewerVersion(info.versionName, currentVersion)) &&
            info.apkUrl.isNotEmpty) {
          state = state.copyWith(
            isChecking: false,
            updateInfo: info,
            statusMessage: 'Доступна новая версия ${info.versionName}!',
          );
          return info;
        } else {
          state = state.copyWith(
            isChecking: false,
            clearUpdateInfo: true,
            statusMessage: 'Установлена последняя версия ($currentVersion)',
          );
          return null;
        }
      } else {
        throw Exception('HTTP ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[AppUpdateService] Check update error: $e');
      state = state.copyWith(
        isChecking: false,
        errorMessage: silent ? null : 'Не удалось проверить обновления: $e',
        statusMessage: null,
      );
      return null;
    }
  }

  Future<void> downloadAndInstallUpdate(AppUpdateInfo info) async {
    state = state.copyWith(
      isDownloading: true,
      downloadProgress: 0.0,
      downloadedBytes: 0,
      totalBytes: info.sizeBytes,
      clearError: true,
      statusMessage: 'Загрузка обновления ${info.versionName}...',
    );

    try {
      final dir = await getApplicationDocumentsDirectory();
      final updatesDir = Directory(p.join(dir.path, 'updates'));
      if (!await updatesDir.exists()) {
        await updatesDir.create(recursive: true);
      }

      final lowerUrl = info.apkUrl.toLowerCase();
      final ext = Platform.isLinux
          ? (lowerUrl.endsWith('.tar.gz') ? '.tar.gz' : '.deb')
          : '.apk';
      final targetFile = File(p.join(updatesDir.path, 'quantum-ide-${info.versionName}$ext'));
      final partFile = File('${targetFile.path}.part');

      final alreadyDownloaded = await targetFile.exists() &&
          (info.sizeBytes <= 0 ? await targetFile.length() > 0 : await targetFile.length() == info.sizeBytes);

      if (!alreadyDownloaded) {
        if (await partFile.exists()) {
          await partFile.delete();
        }

        int lastSampleTime = DateTime.now().millisecondsSinceEpoch;
        int lastSampleBytes = 0;

        await _dio.download(
          info.apkUrl,
          partFile.path,
          onReceiveProgress: (received, total) {
            final effectiveTotal = total > 0 ? total : info.sizeBytes;
            final fraction = effectiveTotal > 0 ? (received / effectiveTotal).clamp(0.0, 1.0) : 0.0;
            final now = DateTime.now().millisecondsSinceEpoch;
            final elapsed = now - lastSampleTime;

            int speed = state.speedBytesPerSec;
            if (elapsed >= 500) {
              final bytesDelta = received - lastSampleBytes;
              speed = (bytesDelta * 1000 ~/ elapsed.clamp(1, 100000));
              lastSampleTime = now;
              lastSampleBytes = received;
            }

            state = state.copyWith(
              downloadProgress: fraction,
              downloadedBytes: received,
              totalBytes: effectiveTotal,
              speedBytesPerSec: speed,
              statusMessage: 'Загрузка: ${(fraction * 100).toStringAsFixed(1)}% (${(received / 1024 / 1024).toStringAsFixed(1)} MB)',
            );
          },
        );

        // Verify SHA256 via streaming Rust engine (zero RAM spike on 100MB+ APKs)
        if (info.sha256.isNotEmpty) {
          state = state.copyWith(statusMessage: 'Проверка целостности SHA-256...');
          final rustSha = await QuantumCoreBridge.instance.sha256File(partFile.path);
          if (rustSha != null && rustSha.ok && rustSha.sha256.isNotEmpty) {
            final actualSha = rustSha.sha256.toLowerCase();
            if (actualSha != info.sha256.toLowerCase()) {
              await partFile.delete();
              throw Exception('Ошибка проверки SHA-256 (ожидалось: ${info.sha256}, получено: $actualSha)');
            }
          }
        }

        if (await targetFile.exists()) {
          await targetFile.delete();
        }
        await partFile.rename(targetFile.path);
      }

      state = state.copyWith(
        isDownloading: false,
        downloadProgress: 1.0,
        downloadedApkPath: targetFile.path,
        statusMessage: 'Обновление загружено. Открытие установщика...',
      );

      // 1. First attempt native direct install on Android or .deb install on Linux
      if (Platform.isAndroid) {
        final installResult = await AndroidAppInstallerService().installApk(
          targetFile.path,
          launchAfterInstall: true,
        );
        if (!installResult.success) {
          if (installResult.message?.contains('Разрешите установку') == true) {
            state = state.copyWith(
              errorMessage: installResult.message,
              statusMessage: installResult.message,
            );
          } else {
            await OpenFilex.open(targetFile.path);
          }
        }
      } else if (Platform.isLinux && targetFile.path.endsWith('.deb')) {
        state = state.copyWith(
          statusMessage: 'Установка пакета ${p.basename(targetFile.path)}…',
        );
        final res = await Process.run(
          'pkexec',
          ['dpkg', '-i', targetFile.path],
        );
        if (res.exitCode == 0) {
          state = state.copyWith(
            statusMessage: 'Обновление установлено! Перезапуск Quantum IDE…',
          );
          final launcher = File('/usr/bin/quantum_ide');
          if (await launcher.exists()) {
            await Process.start(
              launcher.path,
              const [],
              mode: ProcessStartMode.detached,
            );
            await Future<void>.delayed(const Duration(milliseconds: 400));
            exit(0);
          }
        } else if (res.exitCode == 126 || res.exitCode == 127) {
          state = state.copyWith(
            errorMessage: 'Установка отменена пользователем или нет pkexec.',
            statusMessage: null,
          );
        } else {
          final stderrText = res.stderr.toString().trim();
          state = state.copyWith(
            errorMessage: stderrText.isNotEmpty
                ? 'Ошибка dpkg: $stderrText'
                : 'Открытие установщика пакета…',
          );
          await OpenFilex.open(targetFile.path);
        }
      } else if (Platform.isLinux && targetFile.path.endsWith('.tar.gz')) {
        state = state.copyWith(
          statusMessage: 'Установка обновления в ~/.local/share/quantum_ide…',
        );
        final home = Platform.environment['HOME'] ?? '';
        if (home.isEmpty) {
          throw Exception('HOME не задан — не удалось установить обновление.');
        }
        final installDir = p.join(home, '.local', 'share', 'quantum_ide');
        final newDir = '$installDir.new';
        final oldDir = '$installDir.old';
        final binDir = p.join(home, '.local', 'bin');
        final appsDir = p.join(home, '.local', 'share', 'applications');
        final launcherPath = p.join(installDir, 'quantum-ide-launch');

        final script = '''
set -e
rm -rf "$newDir" "$oldDir"
mkdir -p "$newDir" "$binDir" "$appsDir"
tar -xzf "${targetFile.path}" -C "$newDir"
cat > "$newDir/quantum-ide-launch" <<'LAUNCH'
#!/usr/bin/env bash
set -e
APP_DIR="\$HOME/.local/share/quantum_ide"
for d in "\$HOME/.local/bin" "\$HOME/flutter/bin" "/persistent/home/\$USER/flutter-3.50/bin"; do
  [ -d "\$d" ] && PATH="\$d:\$PATH"
done
if [ -d "\$HOME/.config/nvm/versions/node" ]; then
  LATEST_NODE="\$(ls -1d "\$HOME/.config/nvm/versions/node/"*/bin 2>/dev/null | sort -V | tail -n1 || true)"
  [ -n "\$LATEST_NODE" ] && PATH="\$LATEST_NODE:\$PATH"
fi
export PATH
if [ "\${QUANTUM_IDE_GPU:-auto}" != "intel" ] && [ -f /usr/share/vulkan/icd.d/nvidia_icd.json ]; then
  export __NV_PRIME_RENDER_OFFLOAD=1
  export __GLX_VENDOR_LIBRARY_NAME=nvidia
  export __VK_LAYER_NV_optimus=NVIDIA_only
  export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/nvidia_icd.json
  export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/nvidia_icd.json
elif [ "\${QUANTUM_IDE_GPU:-auto}" = "intel" ] && [ -f /usr/share/vulkan/icd.d/intel_icd.x86_64.json ]; then
  export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/intel_icd.x86_64.json
  export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/intel_icd.x86_64.json
fi
exec "\$APP_DIR/quantum_ide" "\$@"
LAUNCH
chmod 0755 "$newDir/quantum-ide-launch" "$newDir/quantum_ide"
[ -d "$installDir" ] && mv "$installDir" "$oldDir"
mv "$newDir" "$installDir"
rm -rf "$oldDir"
ln -sf "$launcherPath" "$binDir/quantum_ide"
ln -sf "$launcherPath" "$binDir/quantum-ide"
cat > "$appsDir/com.example.quantum_ide.desktop" <<DESKTOP
[Desktop Entry]
Version=1.0
Type=Application
Name=Quantum IDE
Comment=AI-powered IDE with local LLMs and CLI agents
Exec=$launcherPath %U
Icon=com.example.quantum_ide
Terminal=false
Categories=Development;IDE;
StartupNotify=true
StartupWMClass=com.example.quantum_ide
Actions=intel-gpu;

[Desktop Action intel-gpu]
Name=Запуск на встроенной GPU (Intel / большие модели)
Exec=env QUANTUM_IDE_GPU=intel $launcherPath %U
DESKTOP
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$appsDir" >/dev/null 2>&1 || true
fi
''';
        final res = await Process.run('bash', ['-c', script]);
        if (res.exitCode != 0) {
          throw Exception('Ошибка распаковки обновления: ${res.stderr}');
        }
        state = state.copyWith(
          statusMessage: 'Обновление установлено! Перезапуск Quantum IDE…',
        );
        await Process.start(
          launcherPath,
          const [],
          mode: ProcessStartMode.detached,
        );
        await Future<void>.delayed(const Duration(milliseconds: 400));
        exit(0);
      } else {
        await OpenFilex.open(targetFile.path);
      }
    } catch (e) {
      debugPrint('[AppUpdateService] Download update error: $e');
      state = state.copyWith(
        isDownloading: false,
        errorMessage: 'Ошибка загрузки обновления: $e',
        statusMessage: null,
      );
    }
  }
}

final appUpdateServiceProvider =
    StateNotifierProvider<AppUpdateService, AppUpdateState>((ref) {
  return AppUpdateService();
});

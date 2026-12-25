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
  Future<String> _deviceAbi() async {
    if (!Platform.isAndroid) return 'universal';
    try {
      final abi = await _platform.invokeMethod<String>('getAbi');
      if (abi != null && abi.isNotEmpty) return abi;
    } catch (_) {}
    return 'arm64-v8a';
  }

  Future<String> _apkNameForAbi() async {
    final abi = await _deviceAbi();
    return abi == 'universal' ? 'app-release.apk' : 'app-$abi-release.apk';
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
                      (a) => a['name']?.toString().endsWith('.apk') == true,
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
                (a) => a['name']?.toString() == 'app-release.apk',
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

      final targetFile = File(p.join(updatesDir.path, 'quantum-ide-${info.versionName}.apk'));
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

      // 1. First attempt native direct install on Android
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

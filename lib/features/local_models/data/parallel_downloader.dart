import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';

/// Progress snapshot emitted by [ParallelFileDownloader].
class ParallelDownloadProgress {
  const ParallelDownloadProgress({
    required this.receivedBytes,
    required this.totalBytes,
    required this.bytesPerSecond,
    required this.threadsUsed,
    required this.etaSeconds,
  });

  final int receivedBytes;
  final int totalBytes;
  final double bytesPerSecond;
  final int threadsUsed;
  final int? etaSeconds;

  double get fraction =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;

  String formatStatus({String prefix = ''}) {
    final pct = (fraction * 100).toStringAsFixed(0);
    final recMb = (receivedBytes / (1024 * 1024)).toStringAsFixed(1);
    final totMb = (totalBytes / (1024 * 1024)).toStringAsFixed(1);
    final speedMb = (bytesPerSecond / (1024 * 1024)).toStringAsFixed(1);
    final eta = etaSeconds != null && etaSeconds! >= 0 && etaSeconds! < 36000
        ? ' • ETA ${etaSeconds! ~/ 60}:${(etaSeconds! % 60).toString().padLeft(2, '0')}'
        : '';
    final th = threadsUsed > 1 ? ' • ${threadsUsed}x' : '';
    final lead = prefix.isNotEmpty ? '$prefix ' : '';
    return '$lead$pct% • $recMb/$totMb MB • $speedMb MB/s$th$eta';
  }
}

/// Hugging Face download authorization error classifier ported from Google AI
/// Edge Gallery's `DownloadAuthError.kt`.
enum DownloadAuthError {
  /// HTTP 401, or HTTP 403 without an access token: sign-in/token required.
  needsSignIn,

  /// HTTP 403 with an access token: user must accept the gated model license.
  needsLicenseAcceptance;

  static bool isHuggingFaceUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return false;
    final host = uri.host.toLowerCase();
    return host == 'huggingface.co' || host.endsWith('.huggingface.co');
  }

  static DownloadAuthError? fromResponse({
    required String url,
    required int statusCode,
    required bool sentAccessToken,
  }) {
    if (!isHuggingFaceUrl(url)) return null;
    return switch (statusCode) {
      HttpStatus.unauthorized => DownloadAuthError.needsSignIn,
      HttpStatus.forbidden => sentAccessToken
          ? DownloadAuthError.needsLicenseAcceptance
          : DownloadAuthError.needsSignIn,
      _ => null,
    };
  }

  String describeRussian() => switch (this) {
        DownloadAuthError.needsSignIn =>
          'Требуется токен Hugging Face (модель закрыта — добавьте HF Access Token в настройках).',
        DownloadAuthError.needsLicenseAcceptance =>
          'Примите лицензию модели на странице huggingface.co и повторите скачивание.',
      };
}

/// High-speed multi-threaded HTTP Range downloader with per-chunk resume,
/// retries, Hugging Face auth error classification, streaming low-RAM merge,
/// and automatic single-stream fallback.
class ParallelFileDownloader {
  const ParallelFileDownloader._();

  static const int _minParallelBytes = 8 * 1024 * 1024; // 8 MB
  static const int _maxRetriesPerChunk = 3;

  static Future<void> download({
    required Dio dio,
    required String url,
    required String targetPath,
    required int threads,
    required CancelToken cancelToken,
    int fallbackTotalBytes = 0,
    String? authToken,
    void Function(ParallelDownloadProgress progress)? onProgress,
  }) async {
    final safeThreads = threads.clamp(1, 16);
    final tempSinglePath = '$targetPath.part';
    final cleanToken = authToken?.trim() ?? '';
    final hasAuthToken =
        cleanToken.isNotEmpty && DownloadAuthError.isHuggingFaceUrl(url);
    final authHeaders = hasAuthToken
        ? <String, dynamic>{'Authorization': 'Bearer $cleanToken'}
        : const <String, dynamic>{};

    // Probe Range support & final content length with a 1-byte GET (works even
    // when CDNs like HuggingFace / Xet omit Accept-Ranges on HEAD).
    final probe = await _probeRange(
      dio,
      url,
      cancelToken,
      headers: authHeaders,
    );
    if (probe.authError != null) {
      throw DownloadException(
        probe.authError!.describeRussian(),
        authError: probe.authError,
      );
    }
    final totalBytes = probe.totalBytes > 0 ? probe.totalBytes : fallbackTotalBytes;
    final canParallel =
        probe.supportsRange && totalBytes >= _minParallelBytes && safeThreads > 1;

    if (!canParallel) {
      await _downloadSingleStream(
        dio: dio,
        url: url,
        tempPath: tempSinglePath,
        targetPath: targetPath,
        knownTotal: totalBytes,
        cancelToken: cancelToken,
        headers: authHeaders,
        onProgress: onProgress,
      );
      return;
    }

    // Divide file evenly across worker chunks.
    final chunkSize = (totalBytes / safeThreads).ceil();
    final chunkPaths = <String>[];
    final chunkProgress = List<int>.filled(safeThreads, 0);
    final ranges = <({int index, int start, int end, String path})>[];

    for (var i = 0; i < safeThreads; i++) {
      final start = i * chunkSize;
      if (start >= totalBytes) break;
      final end = math.min(totalBytes - 1, start + chunkSize - 1);
      final cp = '$targetPath.part.$i';
      chunkPaths.add(cp);
      final f = File(cp);
      if (f.existsSync()) {
        final len = f.lengthSync();
        final expected = end - start + 1;
        if (len > expected) {
          f.deleteSync();
        } else {
          chunkProgress[i] = len;
        }
      }
      ranges.add((index: i, start: start, end: end, path: cp));
    }

    final actualThreads = ranges.length;
    final startMs = DateTime.now().millisecondsSinceEpoch;
    final initialBytes = chunkProgress.fold<int>(0, (a, b) => a + b);
    var lastEmitMs = 0;

    void emitProgress({bool force = false}) {
      if (onProgress == null) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (!force && now - lastEmitMs < 250) return;
      lastEmitMs = now;
      final received = chunkProgress.fold<int>(0, (a, b) => a + b);
      final elapsedSec = math.max(0.05, (now - startMs) / 1000.0);
      final deltaBytes = math.max(0, received - initialBytes);
      final speed = deltaBytes / elapsedSec;
      final remaining = math.max(0, totalBytes - received);
      final eta = speed > 1024 ? (remaining / speed).round() : null;
      onProgress(
        ParallelDownloadProgress(
          receivedBytes: received,
          totalBytes: totalBytes,
          bytesPerSecond: speed,
          threadsUsed: actualThreads,
          etaSeconds: eta,
        ),
      );
    }

    emitProgress(force: true);

    await Future.wait(
      ranges.map(
        (r) => _downloadChunkWithRetry(
          dio: dio,
          url: probe.resolvedUrl.isNotEmpty ? probe.resolvedUrl : url,
          start: r.start,
          end: r.end,
          path: r.path,
          cancelToken: cancelToken,
          headers: authHeaders,
          onBytes: (totalForChunk) {
            chunkProgress[r.index] = totalForChunk;
            emitProgress();
          },
        ),
      ),
      eagerError: true,
    );

    emitProgress(force: true);

    // Stream-merge chunks sequentially into a single temp file (low RAM!).
    final mergedPath = '$targetPath.merging';
    final mergedFile = File(mergedPath);
    if (mergedFile.existsSync()) mergedFile.deleteSync();
    final sink = mergedFile.openWrite();
    try {
      for (final cp in chunkPaths) {
        final cf = File(cp);
        if (!cf.existsSync()) {
          throw FileSystemException('Missing downloaded chunk', cp);
        }
        await sink.addStream(cf.openRead());
      }
      await sink.flush();
    } finally {
      await sink.close();
    }

    final mergedSize = mergedFile.lengthSync();
    if (mergedSize != totalBytes) {
      try {
        mergedFile.deleteSync();
      } catch (_) {}
      throw DownloadException(
        'Merged file size mismatch: got $mergedSize bytes, expected $totalBytes bytes.',
      );
    }

    final finalFile = File(targetPath);
    if (finalFile.existsSync()) finalFile.deleteSync();
    mergedFile.renameSync(targetPath);

    // Clean up chunk parts after successful atomic finalize.
    for (final cp in chunkPaths) {
      try {
        final cf = File(cp);
        if (cf.existsSync()) cf.deleteSync();
      } catch (_) {}
    }
    try {
      final singleTmp = File(tempSinglePath);
      if (singleTmp.existsSync()) singleTmp.deleteSync();
    } catch (_) {}
  }

  /// Removes partial download files for [targetPath] (used on explicit cancel).
  static void cleanupParts(String targetPath) {
    final base = File(targetPath);
    final dir = base.parent;
    final prefix = '${base.uri.pathSegments.last}.part';
    try {
      if (dir.existsSync()) {
        for (final entity in dir.listSync(followLinks: false)) {
          final name = entity.uri.pathSegments.isNotEmpty
              ? entity.uri.pathSegments.last
              : '';
          if (entity is File &&
              (name == prefix ||
                  name.startsWith('$prefix.') ||
                  name == '${base.uri.pathSegments.last}.merging')) {
            try {
              entity.deleteSync();
            } catch (_) {}
          }
        }
      }
    } catch (_) {}
  }

  static Future<
      ({
        bool supportsRange,
        int totalBytes,
        String resolvedUrl,
        DownloadAuthError? authError,
      })> _probeRange(
    Dio dio,
    String url,
    CancelToken cancelToken, {
    Map<String, dynamic> headers = const {},
  }) async {
    final sentToken = headers.containsKey('Authorization');
    try {
      final res = await dio.get<ResponseBody>(
        url,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          headers: {
            ...headers,
            'Range': 'bytes=0-0',
          },
          validateStatus: (s) => s != null && s >= 200 && s < 400,
        ),
      );
      final resolvedUrl = res.realUri.toString();
      final contentRange = res.headers.value('content-range') ?? '';
      // Drain/close the tiny probe stream immediately.
      try {
        await res.data?.stream.drain<void>();
      } catch (_) {}

      if (res.statusCode == 206) {
        final m = RegExp(r'/(\d+)\s*$').firstMatch(contentRange);
        final total = m != null ? (int.tryParse(m.group(1) ?? '') ?? 0) : 0;
        if (total > 0) {
          return (
            supportsRange: true,
            totalBytes: total,
            resolvedUrl: resolvedUrl,
            authError: null,
          );
        }
      }
      final cl = int.tryParse(res.headers.value('content-length') ?? '') ?? 0;
      return (
        supportsRange: false,
        totalBytes: cl,
        resolvedUrl: resolvedUrl,
        authError: null,
      );
    } on DioException catch (e) {
      final code = e.response?.statusCode ?? 0;
      final authErr = DownloadAuthError.fromResponse(
        url: url,
        statusCode: code,
        sentAccessToken: sentToken,
      );
      return (
        supportsRange: false,
        totalBytes: 0,
        resolvedUrl: url,
        authError: authErr,
      );
    } catch (_) {
      return (
        supportsRange: false,
        totalBytes: 0,
        resolvedUrl: url,
        authError: null,
      );
    }
  }

  static Future<void> _downloadChunkWithRetry({
    required Dio dio,
    required String url,
    required int start,
    required int end,
    required String path,
    required CancelToken cancelToken,
    Map<String, dynamic> headers = const {},
    required void Function(int totalForChunk) onBytes,
  }) async {
    final expectedLen = end - start + 1;
    Object? lastError;

    for (var attempt = 1; attempt <= _maxRetriesPerChunk; attempt++) {
      if (cancelToken.isCancelled) {
        throw DioException.requestCancelled(
          requestOptions: RequestOptions(path: url),
          reason: 'Cancelled',
        );
      }
      final file = File(path);
      var existing = file.existsSync() ? file.lengthSync() : 0;
      if (existing >= expectedLen) {
        onBytes(expectedLen);
        return;
      }

      try {
        final reqStart = start + existing;
        final res = await dio.get<ResponseBody>(
          url,
          cancelToken: cancelToken,
          options: Options(
            responseType: ResponseType.stream,
            headers: {
              ...headers,
              'Range': 'bytes=$reqStart-$end',
            },
            validateStatus: (s) => s == 206,
          ),
        );
        final body = res.data;
        if (body == null) {
          throw const DownloadException('Empty response stream for chunk');
        }
        final raf = file.openWrite(
          mode: existing > 0 ? FileMode.append : FileMode.write,
        );
        try {
          await for (final data in body.stream) {
            if (cancelToken.isCancelled) {
              throw DioException.requestCancelled(
                requestOptions: RequestOptions(path: url),
                reason: 'Cancelled',
              );
            }
            raf.add(data);
            existing += data.length;
            onBytes(math.min(existing, expectedLen));
          }
          await raf.flush();
        } finally {
          await raf.close();
        }

        if (existing < expectedLen) {
          throw DownloadException(
            'Chunk ended early ($existing/$expectedLen bytes).',
          );
        }
        return;
      } catch (e) {
        if (cancelToken.isCancelled) rethrow;
        lastError = e;
        if (attempt < _maxRetriesPerChunk) {
          await Future<void>.delayed(Duration(milliseconds: 700 * attempt));
        }
      }
    }
    throw lastError ?? const DownloadException('Chunk download failed');
  }

  static Future<void> _downloadSingleStream({
    required Dio dio,
    required String url,
    required String tempPath,
    required String targetPath,
    required int knownTotal,
    required CancelToken cancelToken,
    Map<String, dynamic> headers = const {},
    void Function(ParallelDownloadProgress progress)? onProgress,
  }) async {
    final startMs = DateTime.now().millisecondsSinceEpoch;
    var lastEmitMs = 0;

    await dio.download(
      url,
      tempPath,
      cancelToken: cancelToken,
      options: headers.isEmpty ? null : Options(headers: headers),
      onReceiveProgress: (received, total) {
        if (onProgress == null) return;
        final now = DateTime.now().millisecondsSinceEpoch;
        final denom = total > 0 ? total : (knownTotal > 0 ? knownTotal : 150 * 1024 * 1024);
        if (now - lastEmitMs < 250 && received < denom) return;
        lastEmitMs = now;
        final elapsedSec = math.max(0.05, (now - startMs) / 1000.0);
        final speed = received / elapsedSec;
        final remaining = math.max(0, denom - received);
        final eta = speed > 1024 ? (remaining / speed).round() : null;
        onProgress(
          ParallelDownloadProgress(
            receivedBytes: received,
            totalBytes: denom,
            bytesPerSecond: speed,
            threadsUsed: 1,
            etaSeconds: eta,
          ),
        );
      },
    );

    final tempFile = File(tempPath);
    if (tempFile.existsSync()) {
      final finalFile = File(targetPath);
      if (finalFile.existsSync()) finalFile.deleteSync();
      tempFile.renameSync(targetPath);
    }
  }
}

class DownloadException implements Exception {
  const DownloadException(this.message, {this.authError});
  final String message;
  final DownloadAuthError? authError;

  @override
  String toString() => 'DownloadException: $message';
}

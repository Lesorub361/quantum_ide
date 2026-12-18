import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Strongly-typed facade over Android's `com.example.quantum_ide/native` and
/// `com.pocketstrike.app/gallery` channels (paired with `NativeCoreBridge.kt`
/// and `GalleryBridge.kt`, ready for JNIgen direct binding swaps).
class NativeBridge {
  NativeBridge._();

  static final NativeBridge instance = NativeBridge._();

  static const MethodChannel _nativeChannel = MethodChannel(
    'com.example.quantum_ide/native',
  );
  static const MethodChannel _galleryChannel = MethodChannel(
    'com.pocketstrike.app/gallery',
  );

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  Future<String> getArch() async {
    if (!_isAndroid) return 'host';
    return await _nativeChannel.invokeMethod<String>('getArch') ?? 'aarch64';
  }

  Future<String> getAbi() async {
    if (!_isAndroid) return 'universal';
    return await _nativeChannel.invokeMethod<String>('getAbi') ?? 'arm64-v8a';
  }

  Future<String> getDeviceModel() async {
    if (!_isAndroid) return Platform.operatingSystem;
    return await _nativeChannel.invokeMethod<String>('getDeviceModel') ?? '';
  }

  Future<String?> getFilesDir() async {
    if (!_isAndroid) return null;
    return _nativeChannel.invokeMethod<String>('getFilesDir');
  }

  Future<String?> getNativeLibDir() async {
    if (!_isAndroid) return null;
    return _nativeChannel.invokeMethod<String>('getNativeLibDir');
  }

  Future<bool> isBootstrapComplete() async {
    if (!_isAndroid) return true;
    return await _nativeChannel.invokeMethod<bool>('isBootstrapComplete') ??
        false;
  }

  Future<String?> saveImageToGallery({
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (!_isAndroid) return null;
    return _galleryChannel.invokeMethod<String>('saveImageToGallery', {
      'bytes': bytes,
      'fileName': fileName,
    });
  }

  Future<bool> scanFilePath(String filePath) async {
    if (!_isAndroid) return false;
    return await _galleryChannel.invokeMethod<bool>('scanFilePath', {
          'filePath': filePath,
        }) ??
        false;
  }

  Future<bool> shareImage({
    required String filePath,
    String? text,
  }) async {
    if (!_isAndroid) return false;
    return await _galleryChannel.invokeMethod<bool>('shareImage', {
          'filePath': filePath,
          'text': text,
        }) ??
        false;
  }
}

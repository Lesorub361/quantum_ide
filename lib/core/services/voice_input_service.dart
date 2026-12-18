import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:quantum_ide/core/constants/native_channels.dart';

/// Lightweight native voice dictation bridge for Android using OS
/// `RecognizerIntent.ACTION_RECOGNIZE_SPEECH` (zero external pub dependencies).
class VoiceInputService {
  VoiceInputService._();

  static const _channel = MethodChannel(NativeChannels.native);

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  /// Opens the native Android speech-to-text dialog and returns the recognized
  /// text, or `null` if the user cancelled.
  static Future<String?> listenOnce({
    String locale = 'ru-RU',
    String prompt = 'Продиктуйте задачу для Roxum…',
    bool preferOffline = false,
  }) async {
    if (!isSupported) return null;
    final result = await _channel.invokeMethod<String>('startVoiceInput', {
      'locale': locale,
      'prompt': prompt,
      'preferOffline': preferOffline,
    });
    final trimmed = result?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keystore/Keychain-backed secret storage with an in-memory cache.
///
/// Older builds mirrored every secret into SharedPreferences under `sec_<key>`
/// as a "durable fallback". That plaintext mirror is no longer written; any
/// value left over from an older install is migrated into secure storage once
/// and the plaintext copy is deleted.
class SecureStorageService {
  static final SecureStorageService _instance = SecureStorageService._internal();
  factory SecureStorageService() => _instance;
  SecureStorageService._internal();

  static const _legacyPrefix = 'sec_';

  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  final Map<String, String> _memoryCache = {};

  Future<void> store(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
      _memoryCache[key] = value;
    } catch (e) {
      _memoryCache.remove(key);
      throw Exception('Failed to store secret "$key" in secure storage: $e');
    }
  }

  Future<String?> retrieve(String key) async {
    if (_memoryCache.containsKey(key)) {
      return _memoryCache[key];
    }
    try {
      final val = await _storage.read(key: key);
      if (val != null && val.isNotEmpty) {
        _memoryCache[key] = val;
        return val;
      }
    } catch (e) {
      debugPrint('SecureStorageService read error: $e');
    }
    // One-time migration of the legacy plaintext mirror.
    final legacy = await _takeLegacyValue(key);
    if (legacy != null) {
      _memoryCache[key] = legacy;
      return legacy;
    }
    return null;
  }

  Future<void> delete(String key) async {
    _memoryCache.remove(key);
    try {
      await _storage.delete(key: key);
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_legacyPrefix$key');
    } catch (_) {}
  }

  Future<void> clear() async {
    _memoryCache.clear();
    try {
      await _storage.deleteAll();
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys().where((k) => k.startsWith(_legacyPrefix)).toList();
      for (final k in keys) {
        await prefs.remove(k);
      }
    } catch (_) {}
  }

  Future<Map<String, String>> retrieveAll() async {
    final result = Map<String, String>.from(_memoryCache);
    try {
      final secure = await _storage.readAll();
      result.addAll(secure);
    } catch (e) {
      debugPrint('SecureStorageService readAll error: $e');
    }
    // Migrate any leftover plaintext mirror, then drop it.
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacyKeys =
          prefs.getKeys().where((k) => k.startsWith(_legacyPrefix)).toList();
      for (final legacyKey in legacyKeys) {
        final cleanKey = legacyKey.substring(_legacyPrefix.length);
        final val = prefs.getString(legacyKey);
        if (val == null || val.isEmpty) {
          await prefs.remove(legacyKey);
          continue;
        }
        if (!result.containsKey(cleanKey)) {
          try {
            await _storage.write(key: cleanKey, value: val);
          } catch (e) {
            // Keep the plaintext entry so the next run can retry.
            debugPrint('SecureStorageService legacy migration error: $e');
            continue;
          }
          result[cleanKey] = val;
          _memoryCache[cleanKey] = val;
        }
        await prefs.remove(legacyKey);
      }
    } catch (e) {
      debugPrint('SecureStorageService legacy migration error: $e');
    }
    return result;
  }

  /// Returns the legacy `sec_<key>` value, moving it into secure storage and
  /// deleting the plaintext copy when the write succeeds.
  Future<String?> _takeLegacyValue(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacyKey = '$_legacyPrefix$key';
      final val = prefs.getString(legacyKey);
      if (val == null || val.isEmpty) return null;
      try {
        await _storage.write(key: key, value: val);
      } catch (e) {
        // Keep the plaintext entry so the next run can retry.
        debugPrint('SecureStorageService legacy migration error: $e');
        return val;
      }
      await prefs.remove(legacyKey);
      return val;
    } catch (e) {
      debugPrint('SecureStorageService legacy read error: $e');
      return null;
    }
  }

  Future<void> storeJson(String key, Map<String, dynamic> data) async {
    await store(key, jsonEncode(data));
  }

  Future<Map<String, dynamic>?> retrieveJson(String key) async {
    final data = await retrieve(key);
    if (data == null) return null;
    return jsonDecode(data) as Map<String, dynamic>;
  }
}

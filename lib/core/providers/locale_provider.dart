import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:quantum_ide/core/storage/prefs_provider.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier(this._prefs) : super(_initialLocale(_prefs));

  final SharedPreferences _prefs;
  static const _keyLocale = 'app_locale';

  /// Saved choice wins; otherwise follow the system locale when it is one of
  /// the supported languages, falling back to English.
  static Locale _initialLocale(SharedPreferences prefs) {
    final saved = prefs.getString(_keyLocale);
    if (saved != null) return Locale(saved);
    try {
      final deviceLocales =
          WidgetsBinding.instance.platformDispatcher.locales;
      const supported = {'en', 'ru', 'es', 'fr', 'zh'};
      for (final locale in deviceLocales) {
        if (supported.contains(locale.languageCode)) {
          return Locale(locale.languageCode);
        }
      }
    } catch (_) {
      // Binding not ready (e.g. tests) — fall through to English.
    }
    return const Locale('en');
  }

  Future<void> setLocale(Locale locale) async {
    state = locale;
    await _prefs.setString(_keyLocale, locale.languageCode);
  }

  Future<void> toggleLocale() =>
      setLocale(Locale(state.languageCode == 'en' ? 'ru' : 'en'));
}

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  return LocaleNotifier(ref.watch(sharedPreferencesProvider));
});

final localizationsProvider = Provider<AppLocalizations>((ref) {
  final locale = ref.watch(localeProvider);
  return lookupAppLocalizations(locale);
});

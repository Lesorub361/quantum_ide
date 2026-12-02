import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/storage/prefs_provider.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier(this._prefs)
    : super(Locale(_prefs.getString(_keyLocale) ?? 'en'));

  final SharedPreferences _prefs;
  static const _keyLocale = 'app_locale';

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

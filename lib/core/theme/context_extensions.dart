import 'package:flutter/material.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

/// Concise, zero-overhead `BuildContext` accessors using scoped `MediaQuery.*Of`
/// selectors so widgets only rebuild when the exact property they read changes.
extension QuantumContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Size get screenSize => MediaQuery.sizeOf(this);
  EdgeInsets get viewInsets => MediaQuery.viewInsetsOf(this);
  EdgeInsets get padding => MediaQuery.paddingOf(this);
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}

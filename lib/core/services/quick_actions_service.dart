import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:quick_actions/quick_actions.dart';
import 'package:quantum_ide/core/router/app_router.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

/// Service managing home screen quick actions (App Shortcuts) for mobile platforms.
class QuickActionsService {
  static final QuickActionsService instance = QuickActionsService._();
  QuickActionsService._();

  static const _routes = {
    'action_terminal': '/terminal',
    'action_editor': '/editor',
    'action_settings': '/settings',
  };

  final QuickActions _quickActions = const QuickActions();
  bool _initialized = false;

  void init([String languageCode = 'en']) {
    if (_initialized) return;
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return;

    _initialized = true;
    const supported = {'en', 'es', 'fr', 'ru', 'zh'};
    final l10n = lookupAppLocalizations(
      Locale(supported.contains(languageCode) ? languageCode : 'en'),
    );

    try {
      _quickActions.initialize((shortcutType) {
        final route = _routes[shortcutType];
        if (route != null) appRouter.go(route);
      });

      _quickActions.setShortcutItems(<ShortcutItem>[
        ShortcutItem(
          type: 'action_terminal',
          localizedTitle: l10n.terminal,
          icon: 'ic_launcher',
        ),
        ShortcutItem(
          type: 'action_editor',
          localizedTitle: l10n.codeEditor,
          icon: 'ic_launcher',
        ),
        ShortcutItem(
          type: 'action_settings',
          localizedTitle: l10n.settings,
          icon: 'ic_launcher',
        ),
      ]);
    } catch (e) {
      debugPrint('QuickActions init failed: $e');
    }
  }
}

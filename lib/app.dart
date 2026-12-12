import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

import 'package:quantum_ide/l10n/app_localizations.dart';
import 'core/providers/locale_provider.dart';
import 'core/services/remote_skill_registry_service.dart';
import 'core/services/settings_service.dart';

import 'features/terminal/conduit/conduit_appearance_sheet.dart';

class QuantumApp extends ConsumerWidget {
  const QuantumApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Seed bundled offline skills and schedule background GitHub release checks.
    ref.read(remoteSkillRegistryProvider);

    final locale = ref.watch(localeProvider);
    final settings = ref.watch(settingsProvider);

    final scheme = AppTheme.getScheme(settings.flexScheme);
    final customColor = settings.customPrimaryColor != null
        ? Color(settings.customPrimaryColor!)
        : null;
    final ThemeData effectiveDark;
    final ThemeData effectiveLight;
    if (settings.syncAppWithTerminalPalette) {
      final palette = resolveConduitPalette(settings.terminalTheme);
      effectiveDark = AppTheme.fromConduitPalette(palette, Brightness.dark);
      effectiveLight = AppTheme.fromConduitPalette(palette, Brightness.light);
    } else {
      effectiveDark = AppTheme.dark(scheme, customColor: customColor);
      effectiveLight = AppTheme.light(scheme, customColor: customColor);
    }

    return MaterialApp.router(
      title: 'QuantumIDE',
      debugShowCheckedModeBanner: false,
      theme: effectiveLight,
      darkTheme: effectiveDark,
      themeMode: settings.themeMode,
      routerConfig: appRouter,
      builder: (context, child) {
        final content = child ?? const SizedBox.shrink();
        // Small screens (phones / small tablets): tighter widgets so more
        // content fits and controls don't swallow the whole screen.
        final width = MediaQuery.sizeOf(context).width;
        final base = Theme.of(context);
        final compact = width < 700;
        return SafeArea(
          top: false,
          child: Theme(
          data: base.copyWith(
            visualDensity: compact
                ? const VisualDensity(horizontal: -1, vertical: -1)
                : base.visualDensity,
            materialTapTargetSize: compact
                ? MaterialTapTargetSize.shrinkWrap
                : base.materialTapTargetSize,
            listTileTheme: base.listTileTheme.copyWith(
              dense: compact ? true : base.listTileTheme.dense,
              minVerticalPadding:
                  compact ? 8 : base.listTileTheme.minVerticalPadding,
            ),
            appBarTheme: base.appBarTheme.copyWith(
              toolbarHeight: compact ? 48 : base.appBarTheme.toolbarHeight,
              titleSpacing: compact ? 8 : base.appBarTheme.titleSpacing,
              titleTextStyle: (base.appBarTheme.titleTextStyle ??
                      base.textTheme.titleLarge)
                  ?.copyWith(
                fontSize: compact ? 16 : null,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          child: content,
        ),
        );
      },
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}

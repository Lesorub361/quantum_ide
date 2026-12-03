import 'package:flutter/material.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../core/services/settings_service.dart';

/// Overridden by the host route so the embedded workstation can return to
/// QuantumIDE without knowing anything about the outer router.
final pocketStrikeExitProvider = Provider<VoidCallback>((ref) => () {});

/// Full-screen host for the embedded PocketStrike AI workstation.
///
/// It runs its own nested [GoRouter] (`pocketStrikeRouterProvider`) so
/// PocketStrike's `/chat`, `/settings`, `/gallery`, etc. do not collide with
/// QuantumIDE's own top-level routes.
class PocketStrikeHost extends ConsumerWidget {
  const PocketStrikeHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(pocketStrikeRouterProvider);
    final settings = ref.watch(settingsProvider);
    final exit = ref.watch(pocketStrikeExitProvider);

    return Stack(
      children: [
        MaterialApp.router(
          title: 'PocketStrike',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.themeMode,
          routerConfig: router,
        ),
        Positioned(
          top: 12,
          right: 12,
          child: SafeArea(
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                tooltip: 'AppLocalizations.of(context)!.scrBackToQuantumide799b18',
                onPressed: exit,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

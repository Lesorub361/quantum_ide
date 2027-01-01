import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:quantum_ide/core/services/sqlite/sqlite_facade.dart';
import 'package:quantum_ide/core/services/log_service.dart';
import 'package:quantum_ide/core/services/talker_service.dart';
import 'package:quantum_ide/core/services/quick_actions_service.dart';
import 'package:quantum_ide/core/services/keyboard_sound_service.dart';
import 'package:quantum_ide/core/services/network_inspector_service.dart';
import 'package:quantum_ide/core/services/live_telemetry_service.dart';
import 'package:quantum_ide/core/services/shizuku_bridge.dart';
import 'package:quantum_ide/core/storage/prefs_provider.dart';
import 'package:quantum_ide/features/telegram/background_relay_bridge.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      // All Google Fonts families are bundled in assets/fonts; never fetch
      // from the network so the UI is identical offline.
      GoogleFonts.config.allowRuntimeFetching = false;

      // One SharedPreferences instance for QuantumIDE and the embedded
      // PocketStrike workstation (both read it through sharedPreferencesProvider).
      SharedPreferences prefs;
      try {
        prefs = await SharedPreferences.getInstance();
      } catch (error, stack) {
        _recordError(error, stack, 'SharedPreferences init');
        // ignore: invalid_use_of_visible_for_testing_member
        SharedPreferences.setMockInitialValues(const {});
        prefs = await SharedPreferences.getInstance();
      }

      // Global error handlers
      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
        _recordError(details.exception, details.stack, 'Flutter Error');
      };

      PlatformDispatcher.instance.onError = (error, stack) {
        _recordError(error, stack, 'Platform Error');
        return true;
      };

      // Initialize LogService with temporary directory safely
      try {
        final tempDir = await getTemporaryDirectory();
        await LogService.init(tempDir.path);
      } catch (e) {
        debugPrint('LogService init error: $e');
      }

      final isAndroid = !kIsWeb && Platform.isAndroid;

      // Disable Android's Phantom Process Killer as early as possible.
      if (isAndroid) {
        unawaited(ShizukuBridge.instance.boostForBuild());
      }

      // Handle desktop-specific initialization
      if (!kIsWeb &&
          (Platform.isLinux || Platform.isWindows || Platform.isMacOS)) {
        _initializeDesktop();
      }

      // Mount and launch UI immediately to ensure the user never gets a black/frozen screen
      runApp(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const QuantumApp(),
        ),
      );

      // Defer secondary services and Android permissions until after first frame renders
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final enableTelegramRelay =
            (prefs.getBool('telegram_bridge_enabled') ?? false) &&
            (prefs.getBool('telegram_always_on') ?? true);
        unawaited(
          _initializeSecondaryServices(
            prefs.getString('app_locale') ?? 'en',
            enableTelegramRelay: enableTelegramRelay,
          ),
        );
        if (isAndroid) {
          unawaited(_initializeAndroid());
        }
      });
    },
    (error, stack) => _recordError(error, stack, 'Uncaught Async Error'),
  );
}

void _recordError(Object error, StackTrace? stack, String label) {
  LogService.log('[ERR] $label: $error\n$stack');
  TalkerService.handle(error, stack, label);
}

/// Initialize Android-specific settings non-blockingly
Future<void> _initializeAndroid() async {
  // Request notification permission for Android 13+ (POST_NOTIFICATIONS)
  // so background terminal and foreground session notifications are visible to the user
  try {
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
  } catch (e) {
    debugPrint('Notification permission error: $e');
  }

  // Request storage permissions for Android 11+
  try {
    if (await Permission.manageExternalStorage.isDenied) {
      await Permission.manageExternalStorage.request().timeout(
        const Duration(seconds: 15),
        onTimeout: () => PermissionStatus.denied,
      );
    }
  } catch (e) {
    debugPrint('Storage permission error: $e');
  }

  debugPrint('Android initialization complete');
}

/// Initialize Desktop-specific settings (Linux, Windows, macOS)
void _initializeDesktop() {
  try {
    initDesktopSqlite();
    debugPrint('Desktop initialization complete (SQLite FFI enabled)');
  } catch (e) {
    debugPrint('Desktop initialization error: $e');
  }
}

/// Initialize non-critical services after the first frame is rendered
/// so app launch stays fast and responsive.
Future<void> _initializeSecondaryServices(
  String languageCode, {
  bool enableTelegramRelay = false,
}) async {
  Future<void> safeInit(String name, FutureOr<void> Function() initFn) async {
    try {
      await initFn();
    } catch (e) {
      LogService.log('[ERR] $name init error: $e');
    }
  }

  await safeInit(
    'QuickActions',
    () => QuickActionsService.instance.init(languageCode),
  );
  await safeInit('KeyboardSoundService', KeyboardSoundService.init);
  await safeInit('NetworkInspectorService', NetworkInspectorService.init);
  await safeInit('LiveTelemetryService', LiveTelemetryService.instance.init);

  // Embedded PocketStrike 24/7 Telegram relay (Android only, opt-in start).
  if (!kIsWeb && Platform.isAndroid && enableTelegramRelay) {
    await safeInit('PocketStrike relay', initializeBackgroundRelayService);
  }
}

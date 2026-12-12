import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/core/theme/conduit_palette.dart';

class AppTheme {
  /// Builds a complete, cohesive Material 3 theme directly from a Conduit
  /// [AppPalette] for either [Brightness.dark] or [Brightness.light].
  ///
  /// Every M3 surface container (`surfaceContainerLowest`..`Highest`), border,
  /// popup menu, dialog, bottom sheet, card, chip, input, and scrollbar is
  /// derived from [palette] so no foreign Flex/mandyRed surface tones ever
  /// bleed into sidebars, cards, or popovers.
  static ThemeData fromConduitPalette(
    AppPalette palette,
    Brightness brightness, {
    Color? accentOverride,
  }) {
    final isDark = brightness == Brightness.dark;
    final canvas = palette.canvasFor(brightness);
    final panel = palette.panelFor(brightness);
    final elevated = palette.panelElevatedFor(brightness);
    final hairline = palette.hairlineFor(brightness);
    final border = palette.borderFor(brightness);
    final fg = palette.foregroundFor(brightness);
    final muted = palette.mutedForegroundFor(brightness);

    final primary = accentOverride ?? palette.accent;
    final onPrimary = primary.computeLuminance() > 0.44
        ? const Color(0xFF0A0D12)
        : Colors.white;
    final secondary = palette.accentSecondary;
    final onSecondary = secondary.computeLuminance() > 0.44
        ? const Color(0xFF0A0D12)
        : Colors.white;
    final tertiary = palette.success;
    final onTertiary = tertiary.computeLuminance() > 0.44
        ? const Color(0xFF0A0D12)
        : Colors.white;

    final containerLowest = isDark
        ? Color.lerp(canvas, Colors.black, 0.22)!
        : Colors.white;
    final containerLow = isDark
        ? Color.lerp(canvas, panel, 0.72)!
        : Color.lerp(canvas, Colors.white, 0.35)!;
    final container = panel;
    final containerHigh = elevated;
    final containerHighest = isDark
        ? Color.lerp(elevated, Colors.white, 0.06)!
        : Color.lerp(canvas, primary, 0.09)!;

    final primaryContainer = Color.lerp(
      panel,
      primary,
      isDark ? 0.22 : 0.16,
    )!;
    final secondaryContainer = Color.lerp(
      panel,
      secondary,
      isDark ? 0.20 : 0.15,
    )!;
    final errorColor = palette.danger;
    final onError = errorColor.computeLuminance() > 0.44
        ? const Color(0xFF0A0D12)
        : Colors.white;
    final errorContainer = Color.lerp(
      panel,
      errorColor,
      isDark ? 0.22 : 0.14,
    )!;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: primaryContainer,
      onPrimaryContainer: isDark ? fg : Color.lerp(primary, Colors.black, 0.55)!,
      secondary: secondary,
      onSecondary: onSecondary,
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: isDark ? fg : Color.lerp(secondary, Colors.black, 0.55)!,
      tertiary: tertiary,
      onTertiary: onTertiary,
      tertiaryContainer: Color.lerp(panel, tertiary, isDark ? 0.20 : 0.14)!,
      onTertiaryContainer: fg,
      error: errorColor,
      onError: onError,
      errorContainer: errorContainer,
      onErrorContainer: isDark ? fg : errorColor,
      surface: panel,
      onSurface: fg,
      onSurfaceVariant: muted,
      surfaceDim: containerLowest,
      surfaceBright: containerHighest,
      surfaceContainerLowest: containerLowest,
      surfaceContainerLow: containerLow,
      surfaceContainer: container,
      surfaceContainerHigh: containerHigh,
      surfaceContainerHighest: containerHighest,
      outline: border,
      outlineVariant: hairline,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: isDark ? const Color(0xFFF3F6FC) : const Color(0xFF141820),
      onInverseSurface: isDark ? const Color(0xFF12161E) : const Color(0xFFF3F6FC),
      inversePrimary: primary,
      surfaceTint: Colors.transparent,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: canvas,
      canvasColor: canvas,
      cardColor: elevated,
      dividerColor: hairline,
      splashColor: primary.withValues(alpha: 0.10),
      highlightColor: primary.withValues(alpha: 0.06),
      hoverColor: fg.withValues(alpha: 0.04),
      fontFamily: GoogleFonts.outfit().fontFamily,
      visualDensity: FlexColorScheme.comfortablePlatformDensity,
      cardTheme: CardThemeData(
        color: elevated,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: hairline),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: elevated,
        surfaceTintColor: Colors.transparent,
        elevation: 10,
        shadowColor: Colors.black.withValues(alpha: isDark ? 0.48 : 0.16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border.withValues(alpha: 0.85)),
        ),
        textStyle: TextStyle(color: fg, fontSize: 13.5),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: elevated,
        surfaceTintColor: Colors.transparent,
        elevation: 14,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: border.withValues(alpha: 0.8)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: elevated,
        modalBackgroundColor: elevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          side: BorderSide(color: hairline),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: panel,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: DividerThemeData(
        color: hairline,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: containerHigh,
        selectedColor: primaryContainer,
        disabledColor: containerLow,
        side: BorderSide(color: hairline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        labelStyle: TextStyle(color: fg, fontSize: 12.5),
        secondaryLabelStyle: TextStyle(
          color: primary,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: fg,
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: containerLow,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 11,
        ),
        hintStyle: TextStyle(color: muted, fontSize: 13.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 1.4),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: containerHighest,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: border),
        ),
        textStyle: TextStyle(color: fg, fontSize: 12),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return muted.withValues(alpha: 0.45);
          }
          if (states.contains(WidgetState.selected)) {
            return primary.computeLuminance() > 0.65
                ? const Color(0xFF0A0D12)
                : Colors.white;
          }
          return fg.withValues(alpha: 0.72);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return primary;
          }
          return containerLow;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return border;
        }),
        trackOutlineWidth: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? 0.0 : 1.2,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primary,
        inactiveTrackColor: hairline,
        thumbColor: primary,
        overlayColor: primary.withValues(alpha: 0.16),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: panel,
        foregroundColor: fg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: containerHighest,
        contentTextStyle: TextStyle(color: fg, fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: border),
        ),
      ),
      scrollbarTheme: _scrollbarTheme(primary, isDark: isDark),
    );

    return _polish(base);
  }

  static ThemeData light(FlexScheme scheme, {Color? customColor}) {
    final base = FlexThemeData.light(
      scheme: customColor == null ? scheme : null,
      colorScheme: customColor != null
          ? ColorScheme.fromSeed(
              seedColor: customColor,
              brightness: Brightness.light,
            )
          : null,
      surfaceMode: FlexSurfaceMode.levelSurfacesLowScaffold,
      blendLevel: 7,
      subThemesData: const FlexSubThemesData(
        blendOnLevel: 10,
        blendOnColors: false,
        useMaterial3Typography: true,
        useM2StyleDividerInM3: true,
        alignedDropdown: true,
        useInputDecoratorThemeInDialogs: true,
      ),
      visualDensity: FlexColorScheme.comfortablePlatformDensity,
      useMaterial3: true,
      swapLegacyOnMaterial3: true,
      fontFamily: GoogleFonts.outfit().fontFamily,
    );
    return _polish(
      base.copyWith(
        scrollbarTheme: _scrollbarTheme(
          customColor ?? base.colorScheme.primary,
          isDark: false,
        ),
      ),
    );
  }

  static ThemeData dark(FlexScheme scheme, {Color? customColor}) {
    final base = FlexThemeData.dark(
      scheme: customColor == null ? scheme : null,
      colorScheme: customColor != null
          ? ColorScheme.fromSeed(
              seedColor: customColor,
              brightness: Brightness.dark,
            )
          : null,
      surfaceMode: FlexSurfaceMode.levelSurfacesLowScaffold,
      blendLevel: 13,
      subThemesData: const FlexSubThemesData(
        blendOnLevel: 20,
        useMaterial3Typography: true,
        useM2StyleDividerInM3: true,
        alignedDropdown: true,
        useInputDecoratorThemeInDialogs: true,
      ),
      visualDensity: FlexColorScheme.comfortablePlatformDensity,
      useMaterial3: true,
      swapLegacyOnMaterial3: true,
      fontFamily: GoogleFonts.outfit().fontFamily,
    );
    return _polish(
      base.copyWith(
        scrollbarTheme: _scrollbarTheme(
          customColor ?? base.colorScheme.primary,
          isDark: true,
        ),
      ),
    );
  }

  /// Tighter type, bars and lists so titles don't collide on phones.
  static ThemeData _polish(ThemeData theme) {
    final text = GoogleFonts.outfitTextTheme(theme.textTheme);
    return theme.copyWith(
      textTheme: text,
      appBarTheme: theme.appBarTheme.copyWith(
        centerTitle: false,
        toolbarHeight: 48,
        titleSpacing: 8,
        titleTextStyle: text.titleMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: theme.colorScheme.onSurface,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      listTileTheme: theme.listTileTheme.copyWith(
        dense: true,
        visualDensity: VisualDensity.compact,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        minVerticalPadding: 2,
        titleTextStyle: text.titleSmall?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurface,
          overflow: TextOverflow.ellipsis,
        ),
        subtitleTextStyle: text.bodySmall?.copyWith(
          fontSize: 12,
          height: 1.25,
          color: theme.colorScheme.onSurfaceVariant,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      dialogTheme: theme.dialogTheme.copyWith(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        titleTextStyle: text.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: theme.colorScheme.onSurface,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      snackBarTheme: theme.snackBarTheme.copyWith(
        behavior: SnackBarBehavior.floating,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurface,
        ),
      ),
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          final cs = theme.colorScheme;
          if (states.contains(WidgetState.disabled)) {
            return cs.onSurface.withValues(alpha: 0.35);
          }
          if (states.contains(WidgetState.selected)) {
            return cs.primary.computeLuminance() > 0.65
                ? const Color(0xFF0A0D12)
                : Colors.white;
          }
          return cs.onSurface.withValues(alpha: 0.72);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          final cs = theme.colorScheme;
          if (states.contains(WidgetState.selected)) {
            return cs.primary;
          }
          return cs.surfaceContainerHighest;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          final cs = theme.colorScheme;
          return states.contains(WidgetState.selected)
              ? Colors.transparent
              : cs.outline.withValues(alpha: 0.55);
        }),
        trackOutlineWidth: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? 0.0 : 1.2,
        ),
      ),
    );
  }

  static ScrollbarThemeData _scrollbarTheme(
    Color? accentColor, {
    required bool isDark,
  }) {
    final baseColor = accentColor ?? const Color(0xFF6C63FF);
    return ScrollbarThemeData(
      interactive: true,
      thickness: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.dragged)
            ? 8.0
            : 4.5,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => baseColor.withValues(
          alpha:
              states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.dragged)
              ? 0.78
              : 0.36,
        ),
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.hovered)
            ? (isDark ? Colors.white : Colors.black).withValues(
                alpha: isDark ? 0.06 : 0.04,
              )
            : Colors.transparent,
      ),
      radius: const Radius.circular(8.0),
      thumbVisibility: WidgetStateProperty.all(false),
      trackVisibility: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.hovered),
      ),
    );
  }

  static FlexScheme getScheme(String name) => FlexScheme.values.firstWhere(
    (e) => e.name == name,
    orElse: () => FlexScheme.deepBlue,
  );
}

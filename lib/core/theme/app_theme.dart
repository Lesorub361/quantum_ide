import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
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
    ).copyWith(
      scrollbarTheme: _scrollbarTheme(customColor, isDark: false),
    );
    return _polish(base);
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
    ).copyWith(scrollbarTheme: _scrollbarTheme(customColor, isDark: true));
    return _polish(base);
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
          overflow: TextOverflow.ellipsis,
        ),
      ),
      snackBarTheme: theme.snackBarTheme.copyWith(
        behavior: SnackBarBehavior.floating,
        contentTextStyle: text.bodyMedium,
      ),
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  static ScrollbarThemeData _scrollbarTheme(
    Color? customColor, {
    required bool isDark,
  }) {
    final baseColor = customColor ?? const Color(0xFF6C63FF);
    return ScrollbarThemeData(
      interactive: true,
      thickness: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.dragged)
            ? 10.0
            : 6.0,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => baseColor.withValues(
          alpha:
              states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.dragged)
              ? 0.85
              : 0.45,
        ),
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.hovered)
            ? (isDark ? Colors.white : Colors.black).withValues(
                alpha: isDark ? 0.08 : 0.05,
              )
            : Colors.transparent,
      ),
      radius: const Radius.circular(8.0),
      thumbVisibility: WidgetStateProperty.all(true),
      trackVisibility: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.hovered),
      ),
    );
  }

  static FlexScheme getScheme(String name) => FlexScheme.values.firstWhere(
    (e) => e.name == name,
    orElse: () => FlexScheme.mandyRed,
  );
}

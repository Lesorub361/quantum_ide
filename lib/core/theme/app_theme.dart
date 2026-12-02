import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static ThemeData light(FlexScheme scheme, {Color? customColor}) =>
      FlexThemeData.light(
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
      ).copyWith(scrollbarTheme: _scrollbarTheme(customColor, isDark: false));

  static ThemeData dark(FlexScheme scheme, {Color? customColor}) =>
      FlexThemeData.dark(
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

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/services/settings_service.dart';

class GlassContainer extends ConsumerWidget {
  final Widget child;
  final double? opacity;
  final Color color;
  final BorderRadius? borderRadius;
  final Border? border;
  final EdgeInsetsGeometry? padding;
  final List<Color>? gradientColors;
  final double? blur;

  const GlassContainer({
    super.key,
    required this.child,
    this.opacity,
    this.color = Colors.white,
    this.borderRadius,
    this.border,
    this.padding,
    this.gradientColors,
    this.blur,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userOpacity = ref.watch(
      settingsProvider.select((s) => s.glassmorphismOpacity),
    );
    final effectiveOpacity = opacity ?? userOpacity;

    Widget current = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradientColors == null
            ? color.withValues(alpha: effectiveOpacity)
            : null,
        gradient: gradientColors != null
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors!
                    .map((c) => c.withValues(alpha: effectiveOpacity))
                    .toList(),
              )
            : null,
        borderRadius: borderRadius,
        border:
            border ??
            Border.all(
              color: Theme.of(context).colorScheme.onSurface
                  .withValues(alpha: 0.12),
              width: 0.5,
            ),
      ),
      child: ClipRRect(
        borderRadius: borderRadius ?? BorderRadius.zero,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur ?? 0, sigmaY: blur ?? 0),
          child: child,
        ),
      ),
    );

    if (borderRadius != null && borderRadius != BorderRadius.zero) {
      current = ClipRRect(borderRadius: borderRadius!, child: current);
    }

    return current;
  }
}

class GlassAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final Widget title;
  final List<Widget>? actions;
  final Widget? leading;
  final PreferredSizeWidget? bottom;
  final double? opacity;

  const GlassAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.bottom,
    this.opacity,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userOpacity = ref.watch(
      settingsProvider.select((s) => s.glassmorphismOpacity),
    );
    final effectiveOpacity = opacity ?? userOpacity;

    final Widget appBar = AppBar(
      title: title,
      actions: actions,
      leading: leading,
      bottom: bottom,
      backgroundColor: Theme.of(context).colorScheme.onSurface
          .withValues(alpha: effectiveOpacity),
      elevation: 0,
      scrolledUnderElevation: 0,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: Theme.of(context).colorScheme.onSurface
                  .withValues(alpha: 0.08),
              width: 0.5,
            ),
          ),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.03),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );

    return ClipRRect(child: appBar);
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));
}

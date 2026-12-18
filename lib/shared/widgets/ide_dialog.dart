import 'package:flutter/material.dart';

/// Reusable IDE modal dialog shell built with modern Flutter `spacing:` and
/// Dart 3.10+ dot shorthands to keep dialog layouts consistent and concise.
class IdeDialog extends StatelessWidget {
  const IdeDialog({
    super.key,
    required this.title,
    this.icon,
    this.subtitle,
    required this.body,
    this.actions = const [],
    this.maxWidth = 460,
  });

  final String title;
  final IconData? icon;
  final String? subtitle;
  final Widget body;
  final List<Widget> actions;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Dialog(
      insetPadding: const .symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: .circular(16)),
      backgroundColor: cs.surfaceContainerHigh,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: const .all(18),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            spacing: 14,
            children: [
              Row(
                spacing: 10,
                children: [
                  if (icon != null) Icon(icon, size: 20, color: cs.primary),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: .start,
                      spacing: 2,
                      children: [
                        Text(
                          title,
                          style: tt.titleMedium?.copyWith(fontWeight: .w600),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty)
                          Text(
                            subtitle!,
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurface.withValues(alpha: 0.7),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              body,
              if (actions.isNotEmpty)
                Row(
                  mainAxisAlignment: .end,
                  spacing: 8,
                  children: actions,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

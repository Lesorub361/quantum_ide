import 'package:flutter/material.dart';

/// Compact unified header bar for IDE side panels (Explorer, Search, Git,
/// Diagnostics, Roxum AI) using `Row(spacing:)` and Dart dot shorthands.
class IdePanelHeader extends StatelessWidget {
  const IdePanelHeader({
    super.key,
    required this.title,
    this.icon,
    this.badge,
    this.actions = const [],
  });

  final String title;
  final IconData? icon;
  final String? badge;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      height: 38,
      padding: const .symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
        ),
      ),
      child: Row(
        spacing: 8,
        children: [
          if (icon != null) Icon(icon, size: 15, color: cs.primary),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: .ellipsis,
              style: tt.labelLarge?.copyWith(fontWeight: .w600),
            ),
          ),
          if (badge != null && badge!.isNotEmpty)
            Container(
              padding: const .symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.14),
                borderRadius: .circular(6),
              ),
              child: Text(
                badge!,
                style: tt.labelSmall?.copyWith(
                  color: cs.primary,
                  fontWeight: .w600,
                ),
              ),
            ),
          ...actions,
        ],
      ),
    );
  }
}

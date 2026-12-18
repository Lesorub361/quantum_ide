import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/utils/file_icon_helper.dart';

class Breadcrumbs extends StatelessWidget {
  final String path;
  final String? workspacePath;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? accentColor;
  final Color? textColor;

  const Breadcrumbs({
    super.key,
    required this.path,
    this.workspacePath,
    this.backgroundColor,
    this.borderColor,
    this.accentColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveBg = backgroundColor ?? theme.colorScheme.surface;
    final effectiveBorder =
        borderColor ?? theme.colorScheme.onSurface.withValues(alpha: 0.06);
    final effectiveAccent = accentColor ?? Colors.cyanAccent;
    final effectiveFg = textColor ?? theme.colorScheme.onSurface;

    String relativePath = path;
    if (workspacePath != null && path.startsWith(workspacePath!)) {
      relativePath = path.substring(workspacePath!.length);
      if (relativePath.startsWith(p.separator)) {
        relativePath = relativePath.substring(1);
      }
    }

    final parts = relativePath.split(p.separator).where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: effectiveBg,
        border: Border(
          bottom: BorderSide(
            color: effectiveBorder,
            width: 0.6,
          ),
        ),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: parts.length,
        separatorBuilder: (context, index) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Icon(
            LucideIcons.chevron_right,
            size: 11,
            color: effectiveFg.withValues(alpha: 0.35),
          ),
        ),
        itemBuilder: (context, index) {
          final isLast = index == parts.length - 1;
          final name = parts[index];
          final iconInfo = isLast
              ? FileIconHelper.getIconInfo(name, false)
              : const FileIconInfo(LucideIcons.folder, Color(0xFFF59E0B));

          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 15,
                    height: 15,
                    child: Center(
                      child: Icon(
                        iconInfo.icon,
                        size: iconInfo.displaySize(12),
                        color: isLast
                            ? iconInfo.color
                            : effectiveFg.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    name,
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 11,
                      color: isLast
                          ? effectiveFg.withValues(alpha: 0.92)
                          : effectiveFg.withValues(alpha: 0.55),
                      fontWeight: isLast ? FontWeight.w600 : FontWeight.w400,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

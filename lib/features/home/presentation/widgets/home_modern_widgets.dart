import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:quantum_ide/core/services/app_update_service.dart';
import 'package:quantum_ide/core/services/system_stats_service.dart';
import 'package:quantum_ide/core/utils/platform_utils.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/models/project_model.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';

/// Subtle 2026 editorial ambient glow layered behind the Home canvas.
class HomeAmbientBackdrop extends StatelessWidget {
  const HomeAmbientBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: -180,
              right: -120,
              child: Container(
                width: 460,
                height: 460,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      scheme.primary.withValues(alpha: isDark ? 0.11 : 0.08),
                      scheme.primary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -200,
              left: -140,
              child: Container(
                width: 400,
                height: 400,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      scheme.secondary.withValues(alpha: isDark ? 0.07 : 0.05),
                      scheme.secondary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Brand mark used in Desktop sidebar, Tablet rail, and Mobile AppBar.
class HomeBrandMark extends StatelessWidget {
  const HomeBrandMark({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary,
            Color.lerp(scheme.primary, scheme.secondary, 0.55)!,
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.30),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.28),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(
        LucideIcons.terminal,
        color: scheme.onPrimary,
        size: size * 0.52,
      ),
    );
  }
}

/// Primary gradient CTA button in Desktop sidebar.
class HomeCreateProjectButton extends StatelessWidget {
  const HomeCreateProjectButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary,
            Color.lerp(scheme.primary, scheme.secondary, 0.42)!,
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Icon(LucideIcons.plus, size: 16, color: scheme.onPrimary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimary,
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
                Icon(
                  LucideIcons.arrow_right,
                  size: 14,
                  color: scheme.onPrimary.withValues(alpha: 0.78),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Refined Linear/Cursor-style sidebar navigation row.
class HomeSidebarNavTile extends StatelessWidget {
  const HomeSidebarNavTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.accentDot,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? accentDot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          hoverColor: scheme.onSurface.withValues(alpha: 0.05),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: (accentDot ?? scheme.primary).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    icon,
                    size: 15,
                    color: accentDot ?? scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurface.withValues(alpha: 0.88),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(
                  LucideIcons.chevron_right,
                  size: 13,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.35),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact icon button for the Tablet rail.
class HomeRailIconButton extends StatelessWidget {
  const HomeRailIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 11),
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: highlighted
              ? scheme.primary
              : scheme.surfaceContainerHigh.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                icon,
                size: 18,
                color: highlighted
                    ? scheme.onPrimary
                    : scheme.onSurface.withValues(alpha: 0.82),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sleek system telemetry card for Desktop sidebar, Tablet rail, and Mobile strip.
class HomeTelemetryWidget extends StatelessWidget {
  const HomeTelemetryWidget({
    super.key,
    required this.stats,
    this.mode = HomeTelemetryMode.sidebar,
  });

  final SystemStats stats;
  final HomeTelemetryMode mode;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cpuPct = (stats.cpuUsage * 100).clamp(0, 100).toStringAsFixed(0);
    final ramPct = (stats.ramUsage * 100).clamp(0, 100).toStringAsFixed(0);

    if (mode == HomeTelemetryMode.rail) {
      return Tooltip(
        message: 'CPU $cpuPct% · RAM $ramPct% (${stats.appRamFormatted})',
        child: Container(
          width: 44,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.tertiary,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '$cpuPct%',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (mode == HomeTelemetryMode.inline) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.tertiary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'CPU $cpuPct%  ·  RAM $ramPct% (${stats.appRamFormatted})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.tertiary,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                'СИСТЕМА',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Text(
                stats.appRamFormatted,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _metricBar(
            context,
            label: 'CPU',
            valueText: '$cpuPct%',
            fraction: stats.cpuUsage,
            color: scheme.primary,
          ),
          const SizedBox(height: 8),
          _metricBar(
            context,
            label: 'RAM',
            valueText: '$ramPct%',
            fraction: stats.ramUsage,
            color: scheme.secondary,
          ),
        ],
      ),
    );
  }

  Widget _metricBar(
    BuildContext context, {
    required String label,
    required String valueText,
    required double fraction,
    required Color color,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            ),
            Text(
              valueText,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: fraction.clamp(0.0, 1.0),
            minHeight: 4,
            backgroundColor: scheme.outlineVariant.withValues(alpha: 0.65),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

enum HomeTelemetryMode { sidebar, rail, inline }

/// Flagship 2026 Bento Hero Section: Continue Working card + optional Quick Launch panel on wide screens.
class HomeHeroBento extends StatelessWidget {
  const HomeHeroBento({
    super.key,
    required this.lastProject,
    required this.totalProjects,
    required this.onOpenProject,
    required this.onCreateProject,
    required this.onImportProject,
    required this.onOpenGit,
    required this.onOpenTerminal,
    required this.onOpenPackages,
    this.wideLayout = false,
  });

  final Project lastProject;
  final int totalProjects;
  final void Function(Project project, {PanelTab? panel}) onOpenProject;
  final VoidCallback onCreateProject;
  final VoidCallback onImportProject;
  final VoidCallback onOpenGit;
  final VoidCallback onOpenTerminal;
  final VoidCallback onOpenPackages;
  final bool wideLayout;

  @override
  Widget build(BuildContext context) {
    final heroCard = _HomeResumeHeroCard(
      project: lastProject,
      onOpenProject: onOpenProject,
    );
    if (!wideLayout) return heroCard;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 13, child: heroCard),
          const SizedBox(width: 14),
          Expanded(
            flex: 8,
            child: _HomeQuickLaunchBento(
              totalProjects: totalProjects,
              onCreateProject: onCreateProject,
              onImportProject: onImportProject,
              onOpenGit: onOpenGit,
              onOpenTerminal: onOpenTerminal,
              onOpenPackages: onOpenPackages,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeResumeHeroCard extends StatelessWidget {
  const _HomeResumeHeroCard({
    required this.project,
    required this.onOpenProject,
  });

  final Project project;
  final void Function(Project project, {PanelTab? panel}) onOpenProject;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final lastOpened = project.lastOpened;
    final dateStr = '${lastOpened.day}.${lastOpened.month}.${lastOpened.year}';
    final iconPath = project.appIconPath;

    final quickActions = <(IconData, String, PanelTab?)>[
      (LucideIcons.code, l10n.editor, null),
      (LucideIcons.play, l10n.run, PanelTab.run),
      (LucideIcons.hammer, l10n.build, PanelTab.buildLogs),
      (LucideIcons.terminal, l10n.terminal, PanelTab.terminal),
    ];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(scheme.surfaceContainerHigh, scheme.primary, 0.11)!,
            scheme.surfaceContainer,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.28),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ProjectAvatar(project: project, iconPath: iconPath, size: 48),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              l10n.lastActiveProject.toUpperCase(),
                              style: TextStyle(
                                color: scheme.primary,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              '${project.type.name.toUpperCase()} · $dateStr',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        project.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        project.displayPath,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'JetBrainsMono',
                          fontSize: 11,
                          color: scheme.onSurfaceVariant.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: () => onOpenProject(project),
                  icon: const Icon(LucideIcons.arrow_up_right, size: 15),
                  label: Text(
                    l10n.open,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < quickActions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(9),
                          onTap: () => onOpenProject(
                            project,
                            panel: quickActions[i].$3,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  quickActions[i].$1,
                                  size: 14,
                                  color: scheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    quickActions[i].$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeQuickLaunchBento extends StatelessWidget {
  const _HomeQuickLaunchBento({
    required this.totalProjects,
    required this.onCreateProject,
    required this.onImportProject,
    required this.onOpenGit,
    required this.onOpenTerminal,
    required this.onOpenPackages,
  });

  final int totalProjects;
  final VoidCallback onCreateProject;
  final VoidCallback onImportProject;
  final VoidCallback onOpenGit;
  final VoidCallback onOpenTerminal;
  final VoidCallback onOpenPackages;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final items = <(IconData, String, VoidCallback)>[
      (LucideIcons.folder_open, l10n.open, onImportProject),
      (LucideIcons.git_branch, 'GitHub', onOpenGit),
      (LucideIcons.terminal, l10n.terminal, onOpenTerminal),
      (LucideIcons.package, l10n.packagesAndSdkLabel, onOpenPackages),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(LucideIcons.zap, size: 14, color: scheme.primary),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'БЫСТРЫЙ ДОСТУП',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$totalProjects',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            children: [
              Row(
                children: [
                  Expanded(child: _tile(context, items[0])),
                  const SizedBox(width: 8),
                  Expanded(child: _tile(context, items[1])),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _tile(context, items[2])),
                  const SizedBox(width: 8),
                  Expanded(child: _tile(context, items[3])),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, (IconData, String, VoidCallback) item) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLowest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: item.$3,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.75),
            ),
          ),
          child: Row(
            children: [
              Icon(item.$1, size: 15, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Modern 2026 Project Card used cleanly on Desktop, Tablet, AND Mobile (with full action parity).
class HomeProjectCard extends StatelessWidget {
  const HomeProjectCard({
    super.key,
    required this.project,
    required this.isExporting,
    required this.onOpen,
    required this.onRun,
    required this.onExportSd,
    required this.onShowActions,
    this.compact = false,
  });

  final Project project;
  final bool isExporting;
  final VoidCallback onOpen;
  final VoidCallback onRun;
  final VoidCallback onExportSd;
  final VoidCallback onShowActions;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final date = project.lastOpened;
    final dateStr = '${date.day}.${date.month}.${date.year}';
    final iconPath = project.appIconPath;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onOpen,
              onLongPress: onShowActions,
              onSecondaryTap: onShowActions,
              child: Padding(
                padding: EdgeInsets.all(compact ? 13 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
                  children: [
                    Row(
                      children: [
                        _ProjectAvatar(
                          project: project,
                          iconPath: iconPath,
                          size: compact ? 38 : 42,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                project.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: scheme.onSurface,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Tooltip(
                                message: project.path,
                                child: Text(
                                  project.displayPath,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'JetBrainsMono',
                                    color: scheme.onSurfaceVariant.withValues(
                                      alpha: 0.72,
                                    ),
                                    fontSize: 10.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        _iconAction(
                          context,
                          icon: LucideIcons.play,
                          color: scheme.tertiary,
                          tooltip: l10n.runTooltip,
                          onTap: onRun,
                        ),
                        if (Platform.isAndroid)
                          _iconAction(
                            context,
                            icon: LucideIcons.hard_drive_upload,
                            color: scheme.primary,
                            tooltip: l10n.updateOnSdTooltip,
                            loading: isExporting,
                            onTap: isExporting ? null : onExportSd,
                          ),
                        if (PlatformUtils.isDesktop)
                          _iconAction(
                            context,
                            icon: LucideIcons.folder_open,
                            color: scheme.onSurfaceVariant,
                            tooltip: l10n.openFolderInManagerWithPath(
                              project.path,
                            ),
                            onTap: () =>
                                PlatformUtils.openInFileManager(project.path),
                          ),
                        _iconAction(
                          context,
                          icon: LucideIcons.ellipsis_vertical,
                          color: scheme.onSurfaceVariant,
                          tooltip: l10n.actionsTooltip,
                          onTap: onShowActions,
                        ),
                      ],
                    ),
                    if (!compact) const Spacer() else const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: project.color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            project.type.name.toUpperCase(),
                            style: TextStyle(
                              color: project.color,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        if (project.platforms != null &&
                            project.platforms!.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (final plat
                                      in project.platforms!.take(3)) ...[
                                    Container(
                                      margin: const EdgeInsets.only(right: 4),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: scheme.surfaceContainerHighest
                                            .withValues(alpha: 0.75),
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Text(
                                        plat.toUpperCase(),
                                        style: TextStyle(
                                          color: scheme.onSurfaceVariant,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ] else
                          const Spacer(),
                        Text(
                          dateStr,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: 0.72,
                            ),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _iconAction(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String tooltip,
    VoidCallback? onTap,
    bool loading = false,
  }) {
    return IconButton(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
      icon: loading
          ? SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: color),
            )
          : Icon(icon, size: 15, color: color),
      onPressed: onTap,
    );
  }
}

class _ProjectAvatar extends StatelessWidget {
  const _ProjectAvatar({
    required this.project,
    required this.iconPath,
    required this.size,
  });

  final Project project;
  final String? iconPath;
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.27;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            project.color.withValues(alpha: 0.22),
            project.color.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: project.color.withValues(alpha: 0.30)),
      ),
      child: iconPath != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(radius - 1),
              child: Image.file(
                File(iconPath!),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Icon(
                  project.icon,
                  color: project.color,
                  size: size * 0.46,
                ),
              ),
            )
          : Icon(project.icon, color: project.color, size: size * 0.46),
    );
  }
}

/// Clean theme-aligned update banner with formatted changelog preview.
class HomeUpdateBanner extends StatelessWidget {
  const HomeUpdateBanner({
    super.key,
    required this.updateState,
    required this.info,
    required this.formattedPreview,
    required this.onInstall,
    required this.onDetails,
    required this.onDismiss,
  });

  final AppUpdateState updateState;
  final AppUpdateInfo info;
  final String formattedPreview;
  final VoidCallback onInstall;
  final VoidCallback onDetails;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primaryContainer.withValues(alpha: 0.65),
            scheme.surfaceContainerHigh,
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.34)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  LucideIcons.sparkles,
                  color: scheme.primary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            l10n.updateAvailableTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.tertiary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'v${info.versionName}',
                            style: TextStyle(
                              fontFamily: 'JetBrainsMono',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: scheme.tertiary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.currentVersionOneClick(updateState.currentVersion),
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.x, size: 16),
                color: scheme.onSurfaceVariant,
                onPressed: onDismiss,
                tooltip: l10n.hideTooltip,
              ),
            ],
          ),
          if (updateState.isDownloading) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: updateState.downloadProgress > 0
                    ? updateState.downloadProgress
                    : null,
                minHeight: 7,
                backgroundColor: scheme.outlineVariant,
                valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  updateState.statusMessage ?? l10n.downloadingEllipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  '${(updateState.downloadProgress * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ] else ...[
            if (formattedPreview.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.65),
                  ),
                ),
                child: Text(
                  formattedPreview,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: onInstall,
                  icon: const Icon(LucideIcons.download, size: 15),
                  label: Text(l10n.updateAppBtn),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 10,
                    ),
                  ),
                ),
                OutlinedButton(
                  onPressed: onDetails,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  child: Text(l10n.detailsBtn),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

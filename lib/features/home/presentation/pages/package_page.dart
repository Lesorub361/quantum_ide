import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/core/models/agent_activity_item.dart';
import 'package:quantum_ide/core/services/package_service.dart';
import 'package:quantum_ide/models/optional_package.dart';
import 'package:quantum_ide/core/services/pub_package_service.dart';
import 'package:quantum_ide/models/pub_package.dart';
import 'package:quantum_ide/features/terminal/presentation/notifiers/terminal_tabs_notifier.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/services/project_service.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/features/home/presentation/widgets/package_install_dialog.dart';
import 'package:quantum_ide/features/home/presentation/widgets/package_details_dialog.dart';
import 'package:quantum_ide/core/services/cli_installer_service.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/utils/path_mapper.dart';

class PackagePage extends ConsumerStatefulWidget {
  const PackagePage({super.key});

  @override
  ConsumerState<PackagePage> createState() => _PackagePageState();
}

class _PackagePageState extends ConsumerState<PackagePage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _openSection;
  Future<Map<String, String>>? _envInfoFuture;

  static const _cliIds = {'antigravity-cli', 'claude-code', 'deepseek-harness'};

  @override
  void initState() {
    super.initState();
    _envInfoFuture = ref.read(runtimeServiceProvider).inspectEnvironment();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  OptionalPackage? _findPackage(List<OptionalPackage> all, String id) =>
      all.where((p) => p.id == id).firstOrNull ??
      defaultPackages.where((p) => p.id == id).firstOrNull;

  Widget _buildPackageList(
    BuildContext context,
    WidgetRef ref,
    String tabType,
  ) {
    final allPackages = ref.watch(packageServiceProvider);
    final query = _searchQuery.toLowerCase();
    final l10n = AppLocalizations.of(context)!;

    final filtered = allPackages.where((pkg) {
      final displayName = PackageDetailsDialog.getPackageName(pkg, l10n);
      final matchesSearch =
          displayName.toLowerCase().contains(query) ||
          pkg.name.toLowerCase().contains(query) ||
          pkg.description.toLowerCase().contains(query);
      final matchesTab = switch (tabType) {
        'installed' => pkg.isInstalled,
        'languages_ai' =>
          pkg.category == 'Languages' || pkg.category == 'AI Tools',
        'tools' =>
          pkg.category == 'Tools' ||
              pkg.category == 'Frameworks' ||
              pkg.category == 'Web' ||
              pkg.category == 'IDE Plugins',
        'build_system' =>
          pkg.category == 'System' || pkg.category == 'Build Tools',
        'sdk_platforms' => pkg.category == 'SDK Platforms',
        'apk_build' => apkBuildPackageIds.contains(pkg.id),
        'cli' => _cliIds.contains(pkg.id),
        _ => pkg.category == tabType && !_cliIds.contains(pkg.id),
      };
      return matchesSearch && matchesTab;
    }).toList();

    final theme = Theme.of(context);

    final showCliAgentsHero =
        (tabType == 'all' || tabType == 'languages_ai') && _searchQuery.isEmpty;
    final showVulkanHero =
        (tabType == 'all' || tabType == 'build_system') &&
        allPackages.any((p) => p.id == 'vulkan-graphics' && !p.isInstalled) &&
        _searchQuery.isEmpty;
    final showSdkHero =
        (tabType == 'all' || tabType == 'build_system') &&
        allPackages.any((p) => p.id == 'android-sdk' && !p.isInstalled) &&
        _searchQuery.isEmpty;
    final showFixHero =
        (tabType == 'all' || tabType == 'build_system') &&
        allPackages.any((p) => p.id == 'build-fix' && !p.isInstalled) &&
        _searchQuery.isEmpty;
    final showReleaseEngineHero =
        (tabType == 'all' || tabType == 'build_system') &&
        allPackages.any(
          (p) => p.id == 'flutter-release-engine' && !p.isInstalled,
        ) &&
        _searchQuery.isEmpty;

    final List<Widget> headers = [];
    if (tabType == 'all' && _searchQuery.isEmpty) {
      headers.add(_buildEnvironmentHeroCard(context, ref));
      headers.add(_buildSystemCleanerCard(context, ref));
    }
    if (tabType == 'apk_build' && _searchQuery.isEmpty) {
      headers.add(_buildApkBuildHeader(context, ref, allPackages));
    }
    if (showReleaseEngineHero) {
      headers.add(_buildReleaseEngineHeroCard(context, ref));
    }
    if (showVulkanHero) {
      headers.add(_buildVulkanHeroCard(context, ref));
    }
    if (showCliAgentsHero) {
      headers.add(_buildCliAgentsHeroCard(context, ref));
    }
    if (showSdkHero) {
      headers.add(_buildSDKHeroCard(context, ref));
    }
    if (showFixHero) {
      headers.add(_buildBuildFixHeroCard(context, ref));
    }

    final hiddenByHero = <String>{
      if (showCliAgentsHero) ...[
        'antigravity-cli',
        'claude-code',
        'deepseek-harness',
      ],
      if (showVulkanHero) 'vulkan-graphics',
      if (showSdkHero) 'android-sdk',
      if (showFixHero) 'build-fix',
      if (showReleaseEngineHero) 'flutter-release-engine',
    };
    final visible = filtered
        .where((p) => !hiddenByHero.contains(p.id))
        .toList();

    final slots = <Object>[];
    if (tabType == 'all') {
      const order = [
        'Languages',
        'AI Tools',
        'Build Tools',
        'SDK Platforms',
        'IDE Plugins',
        'Tools',
        'System',
        'Web',
        'Frameworks',
      ];
      final grouped = <String, List<OptionalPackage>>{};
      for (final pkg in visible) {
        grouped.putIfAbsent(pkg.category, () => []).add(pkg);
      }
      final seen = <String>{};
      void addGroup(String cat) {
        final list = grouped[cat];
        if (list == null || list.isEmpty) return;
        slots.add(cat);
        slots.addAll(list);
        seen.add(cat);
      }

      for (final cat in order) {
        addGroup(cat);
      }
      for (final cat in grouped.keys) {
        if (!seen.contains(cat)) addGroup(cat);
      }
    } else {
      slots.addAll(visible);
    }

    if (slots.isEmpty && headers.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.02),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  LucideIcons.search_code,
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.4,
                  ),
                  size: 36,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context)!.nothingFound,
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                AppLocalizations.of(context)!.tryChangingSearchQuery,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.6,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final roomy = tabType != 'all';
    return RefreshIndicator(
      onRefresh: () async {
        await ref
            .read(packageServiceProvider.notifier)
            .checkActualInstallation();
      },
      color: theme.colorScheme.primary,
      backgroundColor: theme.colorScheme.surface,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.symmetric(horizontal: roomy ? 4 : 8, vertical: 4),
        itemCount: slots.length + headers.length,
        itemBuilder: (context, index) {
          if (index < headers.length) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: headers[index],
            );
          }
          final slot = slots[index - headers.length];
          if (slot is String) {
            return _buildSectionLabel(context, slot);
          }
          return _buildPackageCard(
            context,
            ref,
            slot as OptionalPackage,
            roomy: roomy,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Background decorative gradients for rich premium look
          Positioned(
            top: -150,
            right: -100,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.primary.withValues(alpha: 0.12),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.08),
                    blurRadius: 100,
                    spreadRadius: 50,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -150,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.secondary.withValues(alpha: 0.06),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.secondary.withValues(alpha: 0.04),
                    blurRadius: 120,
                    spreadRadius: 60,
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // App Bar / Title Row
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 2, 8, 2),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.03,
                          ),
                          child: IconButton(
                            icon: Icon(
                              LucideIcons.arrow_left,
                              color: theme.colorScheme.onSurface,
                              size: 20,
                            ),
                            tooltip: AppLocalizations.of(context)!.back,
                            onPressed: () {
                              if (_openSection != null) {
                                setState(() {
                                  _openSection = null;
                                  _searchQuery = '';
                                  _searchController.clear();
                                });
                              } else {
                                context.go('/');
                              }
                            },
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          _sectionTitle(context, _openSection) ??
                              AppLocalizations.of(context)!.extensionsAndTools,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.03,
                          ),
                          child: IconButton(
                            icon: Icon(
                              LucideIcons.refresh_cw,
                              color: theme.colorScheme.primary,
                              size: 18,
                            ),
                            tooltip: l10n.packageCheckUpdatesTooltip,
                            onPressed: () async {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor:
                                      theme.colorScheme.surfaceContainerHigh,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  content: Text(
                                    l10n.packageCheckingUpdates,
                                    style: GoogleFonts.inter(
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                              await ref
                                  .read(packageServiceProvider.notifier)
                                  .checkActualInstallation();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor:
                                        theme.colorScheme.surfaceContainerHigh,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    content: Text(
                                      l10n.packageCheckUpdatesComplete,
                                      style: GoogleFonts.inter(
                                        color: Colors.greenAccent,
                                      ),
                                    ),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Search Bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.02,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.06,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.search,
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.5,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (v) => setState(() => _searchQuery = v),
                            onSubmitted: (v) {
                              if (_openSection == 'pub') {
                                ref
                                    .read(pubPackageServiceProvider.notifier)
                                    .search(v);
                              }
                            },
                            style: GoogleFonts.inter(
                              color: theme.colorScheme.onSurface,
                              fontSize: 14,
                            ),
                            decoration: InputDecoration(
                              hintText: _openSection == 'pub'
                                  ? AppLocalizations.of(context)!
                                        .searchPubdevHint
                                  : AppLocalizations.of(context)!
                                        .searchExtensionsHint,
                              hintStyle: GoogleFonts.inter(
                                color: theme.colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.5),
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 6),

                Expanded(
                  child: _openSection == 'pub'
                      ? _buildPubMarketplaceTab(context, ref)
                      : (_openSection == null && _searchQuery.isEmpty)
                      ? _buildCategoryHub(context, ref)
                      : _buildPackageList(context, ref, _openSection ?? 'all'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String? _sectionTitle(BuildContext context, String? id) {
    if (id == null) return null;
    final l10n = AppLocalizations.of(context)!;
    if (id == 'apk_build') return l10n.apkBuildSetTitle;
    if (id == 'cli') return l10n.packageCliAgentsTitle;
    if (id == 'pub') return l10n.tabPubLibraries;
    return PackageDetailsDialog.getPackageCategory(id, l10n);
  }

  Widget _buildCategoryHub(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final all = ref.watch(packageServiceProvider);
    const order = [
      'Languages',
      'AI Tools',
      'Build Tools',
      'SDK Platforms',
      'IDE Plugins',
      'Tools',
      'System',
      'Web',
      'Frameworks',
    ];
    final grouped = <String, List<OptionalPackage>>{};
    for (final pkg in all) {
      if (_cliIds.contains(pkg.id)) continue;
      grouped.putIfAbsent(pkg.category, () => []).add(pkg);
    }
    final cats = [
      ...order.where(grouped.containsKey),
      ...grouped.keys.where((c) => !order.contains(c)),
    ];
    final cli = all.where((p) => _cliIds.contains(p.id)).toList();
    final apkTools = all
        .where((p) => apkBuildPackageIds.contains(p.id))
        .toList();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
      children: [
        _buildEnvironmentHeroCard(context, ref),
        _buildSystemCleanerCard(context, ref),
        if (apkTools.isNotEmpty)
          _categoryEntry(
            context,
            icon: LucideIcons.hammer,
            title: l10n.apkBuildSetTitle,
            subtitle: l10n.apkBuildSetSubtitle,
            installed: apkTools.where((p) => p.isInstalled).length,
            total: apkTools.length,
            onTap: () => setState(() => _openSection = 'apk_build'),
          ),
        if (cli.isNotEmpty)
          _categoryEntry(
            context,
            icon: LucideIcons.bot,
            title: l10n.packageCliAgentsTitle,
            subtitle: l10n.packageCliAgentsSubtitle,
            installed: cli.where((p) => p.isInstalled).length,
            total: cli.length,
            onTap: () => setState(() => _openSection = 'cli'),
          ),
        for (final cat in cats)
          _categoryEntry(
            context,
            icon: grouped[cat]!.first.icon,
            title: PackageDetailsDialog.getPackageCategory(cat, l10n),
            subtitle: grouped[cat]!
                .take(3)
                .map((p) => PackageDetailsDialog.getPackageName(p, l10n))
                .join(', '),
            installed: grouped[cat]!.where((p) => p.isInstalled).length,
            total: grouped[cat]!.length,
            onTap: () => setState(() => _openSection = cat),
          ),
        _categoryEntry(
          context,
          icon: LucideIcons.boxes,
          title: l10n.tabPubLibraries,
          subtitle: l10n.searchPubdevHint,
          installed: 0,
          total: 0,
          onTap: () => setState(() => _openSection = 'pub'),
        ),
      ],
    );
  }

  Widget _categoryEntry(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required int installed,
    required int total,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: theme.colorScheme.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (total > 0) ...[
                  const SizedBox(width: 6),
                  Text(
                    '$installed/$total',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                Icon(
                  LucideIcons.chevron_right,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildApkBuildHeader(
    BuildContext context,
    WidgetRef ref,
    List<OptionalPackage> allPackages,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final missing = allPackages
        .where((p) => apkBuildPackageIds.contains(p.id) && !p.isInstalled)
        .toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111520),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.hammer,
                color: Colors.cyanAccent,
                size: 19,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.apkBuildSetTitle,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.apkBuildSetSubtitle,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: const Color(0xFFCBD5E1),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.apkBuildMissingCount(missing.length),
            style: GoogleFonts.inter(
              fontSize: 12,
              color: missing.isEmpty ? Colors.greenAccent : Colors.amberAccent,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          if (missing.isNotEmpty) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  for (final pkg in missing) {
                    if (!context.mounted) break;
                    await PackageInstallDialog.show(
                      context,
                      pkg,
                      autoClose: true,
                    );
                  }
                  if (context.mounted) {
                    await ref
                        .read(packageServiceProvider.notifier)
                        .checkActualInstallation();
                  }
                },
                icon: const Icon(LucideIcons.download, size: 16),
                label: Text(l10n.installAllOneClick),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.cyanAccent,
                  foregroundColor: const Color(0xFF0A0D14),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _showApkBuildCheckDialog(context, allPackages),
              icon: const Icon(LucideIcons.stethoscope, size: 16),
              label: Text(l10n.apkBuildCheckAction),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.cyanAccent.withValues(alpha: 0.18),
                foregroundColor: Colors.cyanAccent,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showApkBuildCheckDialog(
    BuildContext context,
    List<OptionalPackage> allPackages,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final tools = allPackages
        .where((p) => apkBuildPackageIds.contains(p.id))
        .toList();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF131722),
        title: Text(
          l10n.apkBuildSetTitle,
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            fontSize: 17,
            color: Colors.white,
          ),
        ),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final pkg in tools)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          pkg.isInstalled
                              ? LucideIcons.circle_check
                              : LucideIcons.circle_dashed,
                          size: 14,
                          color: pkg.isInstalled
                              ? Colors.greenAccent
                              : Colors.white54,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            PackageDetailsDialog.getPackageName(pkg, l10n),
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (!pkg.isInstalled)
                          TextButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              PackageInstallDialog.show(context, pkg);
                            },
                            child: Text(
                              l10n.apkBuildInstallAndCheck,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  Widget _buildEnvironmentHeroCard(BuildContext context, WidgetRef ref) {
    return FutureBuilder<Map<String, String>>(
      future: _envInfoFuture,
      builder: (context, snapshot) {
        final l10n = AppLocalizations.of(context)!;
        final env = snapshot.data;
        final os = env?['os'] ?? l10n.packageCliChecking;
        final glibc = env?['glibc'] ?? '...';
        final flutter = env?['flutter'] ?? '...';
        final needsUpgrade = env?['needsUpgrade'] == 'true';

        return Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: needsUpgrade
                  ? const [Color(0xFF1E293B), Color(0xFF1E1B4B)]
                  : const [Color(0xFF0F2922), Color(0xFF101C38)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: (needsUpgrade ? Colors.amberAccent : Colors.greenAccent)
                  .withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    needsUpgrade
                        ? LucideIcons.sparkles
                        : LucideIcons.shield_check,
                    color: needsUpgrade
                        ? Colors.amberAccent
                        : Colors.greenAccent,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      needsUpgrade
                          ? l10n.linuxEnvUpdateAvailable
                          : l10n.packageEnvCurrent(glibc),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                l10n.currentEnvSummary(os, glibc, flutter),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 10.5,
                  color: Colors.white70,
                  height: 1.25,
                ),
              ),
              if (needsUpgrade) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _showMigrationDialog(context, ref),
                    icon: const Icon(LucideIcons.download, size: 14),
                    label: Text(l10n.updateToUbuntu2404Btn),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.amberAccent,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _showMigrationDialog(BuildContext context, WidgetRef ref) async {
    bool started = false;
    String? errorMsg;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final l10n = AppLocalizations.of(ctx)!;
          final runtime = ref.watch(runtimeServiceProvider);
          return AlertDialog(
            title: Text(
              started
                  ? l10n.packageMigrationStartedTitle
                  : l10n.packageMigrationToUbuntuTitle,
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!started) ...[
                  Text(
                    l10n.packageMigrationWhatChanges,
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '• ${l10n.packageMigrationUbuntu}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  Text(
                    '• ${l10n.packageMigrationGlibc}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  Text(
                    '• ${l10n.packageMigrationFlutter}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.packageMigrationWhatPreserved,
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Colors.greenAccent,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '• ${l10n.packageMigrationProjectFiles}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  Text(
                    '• ${l10n.packageMigrationIdeSettings}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ] else ...[
                  LinearProgressIndicator(
                    value: runtime.progress > 0 ? runtime.progress : null,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    runtime.status,
                    style: GoogleFonts.jetBrainsMono(fontSize: 12),
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      errorMsg!,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ],
            ),
            actions: [
              if (!started || errorMsg != null)
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(l10n.close),
                ),
              if (!started)
                FilledButton(
                  onPressed: () async {
                    setDialogState(() {
                      started = true;
                      errorMsg = null;
                    });
                    try {
                      await ref
                          .read(runtimeServiceProvider)
                          .migrateToUbuntu2404();
                      await ref
                          .read(packageServiceProvider.notifier)
                          .checkActualInstallation();
                      if (mounted) {
                        setState(() {
                          _envInfoFuture = ref
                              .read(runtimeServiceProvider)
                              .inspectEnvironment();
                        });
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    } catch (e) {
                      setDialogState(() => errorMsg = '$e');
                    }
                  },
                  child: Text(l10n.downloadAndInstallBtn),
                ),
            ],
          );
        },
      ),
    );
  }

  String _formatKb(int kb) {
    final l10n = AppLocalizations.of(context)!;
    if (kb >= 1024 * 1024) {
      return l10n.gbFormat((kb / (1024 * 1024)).toStringAsFixed(2));
    }
    if (kb >= 1024) {
      return l10n.packageMegabytesFormat((kb / 1024).toStringAsFixed(1));
    }
    return l10n.packageKilobytesFormat('$kb');
  }

  Widget _buildSystemCleanerCard(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.sparkles, color: Colors.cyanAccent, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.systemCleanerTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  l10n.systemCleanerSubtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(fontSize: 11, color: Colors.white60),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _showSystemCleanerDialog(context, ref),
            style: TextButton.styleFrom(
              backgroundColor: Colors.cyanAccent.withValues(alpha: 0.16),
              foregroundColor: Colors.cyanAccent,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 28),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              l10n.systemCleanAction,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showSystemCleanerDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final runtime = ref.read(runtimeServiceProvider);
    final activeHostPath = ref.read(workspaceProvider).currentPath;
    String? activeGuestPath;
    if (activeHostPath != null && activeHostPath.isNotEmpty) {
      activeGuestPath = PathMapper.mapToGuest(
        activeHostPath,
        runtime.appDirectory,
      );
    }

    List<CleanupCategory>? categories;
    final Set<String> selectedIds = {};
    bool scanStarted = false;
    bool isCleaning = false;
    String? errorMsg;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final l10n = AppLocalizations.of(ctx)!;
          if (!scanStarted) {
            scanStarted = true;
            runtime
                .scanSystemJunk(activeProjectGuestPath: activeGuestPath)
                .then((res) {
                  if (!ctx.mounted) return;
                  setDialogState(() {
                    categories = res;
                    for (final c in res) {
                      if (c.defaultSelected && c.sizeKb > 0) {
                        selectedIds.add(c.id);
                      }
                    }
                  });
                })
                .catchError((e) {
                  if (!ctx.mounted) return;
                  setDialogState(() => errorMsg = '$e');
                });
          }

          final list = categories ?? const <CleanupCategory>[];
          final totalSelectedKb = list
              .where((c) => selectedIds.contains(c.id))
              .fold<int>(0, (sum, c) => sum + c.sizeKb);

          return AlertDialog(
            title: Row(
              children: [
                const Icon(
                  LucideIcons.trash_2,
                  size: 20,
                  color: Colors.cyanAccent,
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.systemCleanerDialogTitle,
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 420,
              child: categories == null && errorMsg == null
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(strokeWidth: 2.5),
                          SizedBox(height: 14),
                          Text(
                            l10n.systemCleanerScanProgress,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    )
                  : errorMsg != null
                  ? Text(
                      l10n.systemCleanerScanError(errorMsg ?? ''),
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12.5,
                      ),
                    )
                  : SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final cat in list)
                            CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              value: selectedIds.contains(cat.id),
                              enabled: !isCleaning && cat.sizeKb > 0,
                              onChanged: (val) {
                                setDialogState(() {
                                  if (val == true) {
                                    selectedIds.add(cat.id);
                                  } else {
                                    selectedIds.remove(cat.id);
                                  }
                                });
                              },
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      cat.title,
                                      style: GoogleFonts.inter(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _formatKb(cat.sizeKb),
                                    style: GoogleFonts.jetBrainsMono(
                                      fontSize: 11.5,
                                      color: cat.sizeKb > 0
                                          ? Colors.cyanAccent
                                          : Colors.white38,
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Text(
                                cat.subtitle,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Colors.white54,
                                ),
                              ),
                            ),
                          if (isCleaning) ...[
                            const SizedBox(height: 10),
                            const LinearProgressIndicator(),
                          ],
                        ],
                      ),
                    ),
            ),
            actions: [
              if (!isCleaning)
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(l10n.close),
                ),
              if (categories != null && !isCleaning)
                FilledButton.icon(
                  onPressed: totalSelectedKb <= 0
                      ? null
                      : () async {
                          setDialogState(() => isCleaning = true);
                          try {
                            final chosen = list
                                .where((c) => selectedIds.contains(c.id))
                                .toList();
                            final freedKb = await runtime.cleanSystemJunk(
                              chosen,
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    l10n.systemCleanerFreedSpace(
                                      _formatKb(freedKb),
                                    ),
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() {
                              isCleaning = false;
                              errorMsg = '$e';
                            });
                          }
                        },
                  icon: const Icon(LucideIcons.trash_2, size: 15),
                  label: Text(
                    totalSelectedKb > 0
                        ? l10n.systemCleanerDeleteSelected(
                            _formatKb(totalSelectedKb),
                          )
                        : l10n.systemCleanerNothingSelected,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCliAgentsHeroCard(BuildContext context, WidgetRef ref) {
    final allPackages = ref.watch(packageServiceProvider);
    final cliInstaller = ref.watch(cliInstallerProvider);
    final l10n = AppLocalizations.of(context)!;

    final agyPkg =
        allPackages.where((p) => p.id == 'antigravity-cli').firstOrNull ??
        defaultPackages.firstWhere((p) => p.id == 'antigravity-cli');
    final claudePkg =
        allPackages.where((p) => p.id == 'claude-code').firstOrNull ??
        defaultPackages.firstWhere((p) => p.id == 'claude-code');
    final dshPkg =
        allPackages.where((p) => p.id == 'deepseek-harness').firstOrNull ??
        defaultPackages.firstWhere((p) => p.id == 'deepseek-harness');
    final geminiPkg =
        allPackages.where((p) => p.id == 'gemini-cli').firstOrNull ??
        defaultPackages.firstWhere((p) => p.id == 'gemini-cli');
    final opencodePkg =
        allPackages.where((p) => p.id == 'opencode-ai').firstOrNull ??
        defaultPackages.firstWhere((p) => p.id == 'opencode-ai');
    final codexPkg =
        allPackages.where((p) => p.id == 'codex-cli').firstOrNull ??
        defaultPackages.firstWhere((p) => p.id == 'codex-cli');

    final agents = [
      (pkg: agyPkg, kind: AgentKind.antigravity),
      (pkg: claudePkg, kind: AgentKind.claudeCode),
      (pkg: dshPkg, kind: AgentKind.deepseekHarness),
      (pkg: geminiPkg, kind: AgentKind.geminiCli),
      (pkg: opencodePkg, kind: AgentKind.opencode),
      (pkg: codexPkg, kind: AgentKind.codex),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 4, 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E1035), Color(0xFF101C38)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.purpleAccent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.bot, color: Colors.purpleAccent, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.packageCliAgentsTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.white,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 28,
                ),
                tooltip: cliInstaller.isCheckingUpdates
                    ? l10n.packageCliChecking
                    : l10n.packageCliUpdates,
                onPressed: cliInstaller.isCheckingUpdates
                    ? null
                    : () async {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              l10n.packageCheckingOfficialCliUpdates,
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                        await ref
                            .read(cliInstallerProvider.notifier)
                            .checkCliUpdates();
                      },
                icon: cliInstaller.isCheckingUpdates
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.purpleAccent,
                        ),
                      )
                    : const Icon(
                        LucideIcons.refresh_cw,
                        size: 14,
                        color: Colors.purpleAccent,
                      ),
              ),
            ],
          ),
          Text(
            l10n.packageCliAgentsSubtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(color: Colors.white60, fontSize: 11),
          ),
          const SizedBox(height: 6),
          ...agents.map((item) {
            final agent = item.pkg;
            final kind = item.kind;
            final installedVersion = cliInstaller.installedVersions[kind];
            final isInstalled =
                agent.isInstalled ||
                (installedVersion != null && installedVersion.isNotEmpty);
            final updateInfo = cliInstaller.availableUpdates[kind];
            final hasUpdate = updateInfo?.hasUpdate ?? false;

            final versionLabel =
                (installedVersion != null && installedVersion.isNotEmpty)
                ? 'v$installedVersion'
                : null;
            final subtitle = hasUpdate
                ? l10n.packageCliUpdateAvailable(updateInfo!.latestVersion)
                : (versionLabel ??
                      PackageDetailsDialog.getPackageDescription(agent, l10n));

            return Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.fromLTRB(8, 6, 2, 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasUpdate
                      ? Colors.amberAccent.withValues(alpha: 0.4)
                      : Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    agent.icon,
                    size: 15,
                    color: agent.id == 'antigravity-cli'
                        ? Colors.purpleAccent
                        : agent.id == 'claude-code'
                        ? Colors.amberAccent
                        : Colors.cyanAccent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          PackageDetailsDialog.getPackageName(agent, l10n),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            height: 1.15,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            height: 1.15,
                            color: hasUpdate
                                ? Colors.amberAccent
                                : Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isInstalled) ...[
                    Icon(
                      hasUpdate ? LucideIcons.sparkles : LucideIcons.check,
                      size: 14,
                      color: hasUpdate
                          ? Colors.amberAccent
                          : Colors.greenAccent,
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 28,
                        height: 28,
                      ),
                      icon: Icon(
                        hasUpdate
                            ? LucideIcons.arrow_up
                            : LucideIcons.refresh_cw,
                        size: 14,
                        color: hasUpdate
                            ? Colors.amberAccent
                            : Colors.cyanAccent,
                      ),
                      tooltip: hasUpdate
                          ? l10n.packageCliUpdateToVersion(
                              updateInfo!.latestVersion,
                            )
                          : l10n.packageCliUpToDate,
                      onPressed: () => PackageInstallDialog.show(
                        context,
                        agent,
                        isUpdate: true,
                      ),
                    ),
                  ] else
                    TextButton(
                      onPressed: () =>
                          PackageInstallDialog.show(context, agent),
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.purpleAccent.withValues(
                          alpha: 0.22,
                        ),
                        foregroundColor: Colors.purpleAccent,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        minimumSize: const Size(0, 28),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        l10n.installAction,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSDKHeroCard(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final allPackages = ref.watch(packageServiceProvider);
    final sdkPkg = _findPackage(allPackages, 'android-sdk');

    if (sdkPkg == null || sdkPkg.isInstalled) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [theme.colorScheme.primary, theme.colorScheme.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            LucideIcons.settings_2,
            color: theme.colorScheme.onPrimary,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.readyToBuildApk,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                Text(
                  l10n.installAndroidSdkJava,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: theme.colorScheme.onPrimary.withValues(alpha: 0.8),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: () => PackageInstallDialog.show(context, sdkPkg),
            style: TextButton.styleFrom(
              backgroundColor: theme.colorScheme.onPrimary,
              foregroundColor: theme.colorScheme.primary,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 28),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              l10n.installAction,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVulkanHeroCard(BuildContext context, WidgetRef ref) {
    final allPackages = ref.watch(packageServiceProvider);
    final vulkanPkg = _findPackage(allPackages, 'vulkan-graphics');
    final l10n = AppLocalizations.of(context)!;

    if (vulkanPkg == null) return const SizedBox.shrink();

    const cardGradient = LinearGradient(
      colors: [Color(0xFF0B192C), Color(0xFF1E3E62), Color(0xFF000000)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
      decoration: BoxDecoration(
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.zap, color: Colors.cyanAccent, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  PackageDetailsDialog.getPackageName(vulkanPkg, l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  PackageDetailsDialog.getPackageDescription(vulkanPkg, l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: () => PackageInstallDialog.show(context, vulkanPkg),
            style: TextButton.styleFrom(
              backgroundColor: Colors.cyanAccent,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 28),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              l10n.installAction,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBuildFixHeroCard(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final allPackages = ref.watch(packageServiceProvider);
    final fixPkg = _findPackage(allPackages, 'build-fix');

    if (fixPkg == null) return const SizedBox.shrink();

    // Use tertiary or error color for the warning/fix card to look distinct
    final cardColor = theme.colorScheme.tertiaryContainer;
    final onCardColor = theme.colorScheme.onTertiaryContainer;

    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: onCardColor.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.wrench, color: onCardColor, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.buildIssues,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: onCardColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                Text(
                  l10n.restoreAndroidGradleEnv,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: onCardColor.withValues(alpha: 0.75),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => PackageInstallDialog.show(context, fixPkg),
            style: TextButton.styleFrom(
              backgroundColor: onCardColor,
              foregroundColor: cardColor,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 28),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              l10n.installAction,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReleaseEngineHeroCard(BuildContext context, WidgetRef ref) {
    final allPackages = ref.watch(packageServiceProvider);
    final enginePkg = _findPackage(allPackages, 'flutter-release-engine');
    final l10n = AppLocalizations.of(context)!;

    if (enginePkg == null || enginePkg.isInstalled)
      return const SizedBox.shrink();

    const cardColor = Color(0xFF1E1B4B); // Deep indigo
    const accentColor = Color(0xFF818CF8); // Indigo accent
    const onCardColor = Colors.white;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.rocket, color: accentColor, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  PackageDetailsDialog.getPackageName(enginePkg, l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: onCardColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  PackageDetailsDialog.getPackageDescription(enginePkg, l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: onCardColor.withValues(alpha: 0.75),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => PackageInstallDialog.show(context, enginePkg),
            style: TextButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 28),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              l10n.installAction,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, String category) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 4),
      child: Text(
        PackageDetailsDialog.getPackageCategory(category, l10n).toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.inter(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: theme.colorScheme.primary.withValues(alpha: 0.9),
        ),
      ),
    );
  }

  Widget _buildPackageCard(
    BuildContext context,
    WidgetRef ref,
    OptionalPackage pkg, {
    bool roomy = false,
  }) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final Color accentColor = pkg.isInstalled
        ? const Color(0xFF10B981)
        : theme.colorScheme.primary;
    final description = PackageDetailsDialog.getPackageDescription(pkg, l10n);
    final version = (pkg.version != null && pkg.version!.isNotEmpty)
        ? pkg.version!
        : null;
    final subtitle = [
      if (version != null) version,
      if (pkg.isPreinstalledInImage) l10n.packageImageBadge,
      description,
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => PackageDetailsDialog.show(context, pkg),
          child: Container(
            padding: EdgeInsets.fromLTRB(10, roomy ? 14 : 6, 6, roomy ? 14 : 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: pkg.isInstalled
                    ? const Color(0xFF10B981).withValues(alpha: 0.35)
                    : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(pkg.icon, color: accentColor, size: 15),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        PackageDetailsDialog.getPackageName(pkg, l10n),
                        maxLines: roomy ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                          fontSize: roomy ? 14 : 13,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        maxLines: roomy ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 11,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                _buildInstallButton(context, ref, pkg),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInstallButton(
    BuildContext context,
    WidgetRef ref,
    OptionalPackage pkg,
  ) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    if (pkg.isInstalled) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.check, size: 14, color: Colors.greenAccent),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
            icon: Icon(
              LucideIcons.refresh_cw,
              color: theme.colorScheme.primary,
              size: 14,
            ),
            tooltip: l10n.packageUpdateReinstallAction,
            onPressed: () =>
                PackageInstallDialog.show(context, pkg, isUpdate: true),
          ),
        ],
      );
    }

    if (pkg.id == 'build-clean') {
      return IconButton(
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 32, height: 28),
        tooltip: l10n.systemCleanAction,
        onPressed: () => PackageInstallDialog.show(context, pkg),
        icon: Icon(
          LucideIcons.refresh_ccw,
          size: 15,
          color: theme.colorScheme.onSurface,
        ),
      );
    }

    return TextButton(
      onPressed: () => PackageInstallDialog.show(context, pkg),
      style: TextButton.styleFrom(
        backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.16),
        foregroundColor: theme.colorScheme.primary,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        minimumSize: const Size(0, 28),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(
        l10n.installAction,
        style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildPubMarketplaceTab(BuildContext context, WidgetRef ref) {
    final packagesAsync = ref.watch(pubPackageServiceProvider);
    final theme = Theme.of(context);

    return packagesAsync.when(
      data: (packages) {
        if (packages.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    LucideIcons.package_search,
                    size: 64,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppLocalizations.of(context)!.searchPubdevTitle,
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppLocalizations.of(context)!.searchPubdevDescription,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: theme.colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          itemCount: packages.length,
          itemBuilder: (context, index) {
            final pkg = packages[index];
            return _buildPubPackageCard(context, ref, pkg);
          },
        );
      },
      loading: () => Center(
        child: CircularProgressIndicator(color: theme.colorScheme.primary),
      ),
      error: (err, _) => Center(
        child: Text(
          AppLocalizations.of(context)!.loadError(err.toString()),
          style: GoogleFonts.inter(
            color: theme.colorScheme.error,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildPubPackageCard(
    BuildContext context,
    WidgetRef ref,
    PubPackage pkg,
  ) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    LucideIcons.package,
                    color: theme.colorScheme.secondary,
                    size: 15,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    pkg.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'v${pkg.version}',
                  style: GoogleFonts.jetBrainsMono(
                    color: theme.colorScheme.primary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 6),
                _buildPubInstallButton(context, ref, pkg),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              pkg.description,
              style: GoogleFonts.inter(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 11,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                _buildMetric(LucideIcons.thumbs_up, pkg.likes.toString()),
                const SizedBox(width: 16),
                _buildMetric(LucideIcons.zap, pkg.pubPoints.toString()),
                const SizedBox(width: 16),
                _buildMetric(
                  LucideIcons.trending_up,
                  '${(pkg.popularity * 100).toInt()}%',
                ),
                const Spacer(),
                Wrap(
                  spacing: 4,
                  children: pkg.platforms
                      .take(3)
                      .map((p) => _buildPlatformTag(p))
                      .toList(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPubInstallButton(
    BuildContext context,
    WidgetRef ref,
    PubPackage pkg,
  ) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          colors: [theme.colorScheme.primary, theme.colorScheme.secondary],
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: () => _installPubPackage(pkg),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: theme.colorScheme.onPrimary,
          shadowColor: Colors.transparent,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          minimumSize: const Size(80, 36),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          AppLocalizations.of(context)!.addAction,
          style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Future<void> _installPubPackage(PubPackage pkg) async {
    final theme = Theme.of(context);
    var hostPath = ref.read(workspaceProvider).currentPath;
    if (hostPath == null || hostPath.isEmpty) {
      final projects = ref.read(projectServiceProvider);
      if (projects.isNotEmpty) {
        hostPath = projects.first.path;
        await ref.read(workspaceProvider.notifier).setWorkspace(hostPath);
      }
    }
    if (!mounted) return;
    if (hostPath == null || hostPath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.openProjectToInstallLibraries,
          ),
          backgroundColor: theme.colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final runtime = ref.read(runtimeServiceProvider);
    final guestPath = PathMapper.mapToGuest(hostPath, runtime.appDirectory);

    ref
        .read(terminalTabsProvider.notifier)
        .sendCommand(
          'cd "$guestPath" && flutter pub add ${pkg.name}',
          createNewTab: true,
        );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context)!.installingLibrary(pkg.name),
        ),
        backgroundColor: theme.colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: AppLocalizations.of(context)!.viewAction,
          textColor: theme.colorScheme.onPrimary,
          onPressed: () {
            if (context.mounted) {
              context.push('/terminal');
            }
          },
        ),
      ),
    );

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) context.push('/terminal');
    });
  }

  Widget _buildMetric(IconData icon, String value) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(
          icon,
          size: 14,
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildPlatformTag(String platform) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        platform.toUpperCase(),
        style: TextStyle(
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
          fontSize: 8,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/core/services/package_service.dart';
import 'package:quantum_ide/features/home/presentation/widgets/package_install_dialog.dart';
import 'package:quantum_ide/features/home/presentation/widgets/package_details_dialog.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/models/optional_package.dart';

class PackagesManagerView extends ConsumerStatefulWidget {
  const PackagesManagerView({super.key});

  @override
  ConsumerState<PackagesManagerView> createState() =>
      _PackagesManagerViewState();
}

class _PackagesManagerViewState extends ConsumerState<PackagesManagerView> {
  String _searchQuery = '';
  String _selectedCategory = 'All';
  final Set<String> _expandedPackageGroups = {};

  String _packageGroupKey(String id) {
    if (id.startsWith('platform-android-')) return 'android-platforms';
    if (id.startsWith('ndk-r')) return 'android-ndk';
    if (id.startsWith('openjdk-')) return 'openjdk';
    return id;
  }

  String _packageGroupTitle(
    String key,
    String fallback,
    AppLocalizations l10n,
  ) => switch (key) {
    'android-platforms' => l10n.packageGroupAndroidPlatform,
    'android-ndk' => l10n.packageGroupAndroidNdk,
    'openjdk' => l10n.packageGroupJavaOpenjdk,
    _ => fallback,
  };

  String _categoryTitle(String category, AppLocalizations l10n) =>
      switch (category) {
        'All' => l10n.all,
        'Installed' => l10n.installed,
        'APK Build' => l10n.apkBuildTab,
        'Build Tools' => l10n.packageCategoryBuildTools,
        'Languages' => l10n.packageCategoryLanguages,
        'AI Tools' => l10n.packageCategoryAiTools,
        'IDE Plugins' => l10n.packageCategoryIdePlugins,
        'SDK Platforms' => l10n.packageCategorySdkPlatforms,
        'System' => l10n.packageCategorySystem,
        'Web' => l10n.packageCategoryWeb,
        _ => l10n.packageCategoryTools,
      };

  String _packageVariantLabel(String key, OptionalPackage pkg) {
    if (key == 'android-platforms') {
      final match = RegExp(r'(\d+)').firstMatch(pkg.name);
      return match == null ? pkg.name : 'API ${match.group(1)}';
    }
    if (key == 'android-ndk') {
      return '${pkg.id.replaceFirst('ndk-', '').toUpperCase()} · ${pkg.version ?? ''}'
          .trim();
    }
    if (key == 'openjdk') {
      return 'Java ${pkg.version ?? pkg.name}';
    }
    return pkg.version?.isNotEmpty == true ? pkg.version! : pkg.name;
  }

  @override
  Widget build(BuildContext context) {
    final packages = ref.watch(packageServiceProvider);
    final l10n = AppLocalizations.of(context)!;
    final installedCount = packages.where((p) => p.isInstalled).length;

    // Get categories with fixed logical order and Installed tab
    final availableCategories = packages.map((p) => p.category).toSet();
    const orderedCategories = [
      'All',
      'Installed',
      'APK Build',
      'Build Tools',
      'Languages',
      'AI Tools',
      'IDE Plugins',
      'Tools',
      'SDK Platforms',
    ];
    final hasApkBuildPackages =
        packages.any((p) => apkBuildPackageIds.contains(p.id));
    final categories = [
      'All',
      'Installed',
      if (hasApkBuildPackages) 'APK Build',
      ...orderedCategories.where(
        (c) =>
            c != 'All' &&
            c != 'Installed' &&
            c != 'APK Build' &&
            availableCategories.contains(c),
      ),
      ...availableCategories.where((c) => !orderedCategories.contains(c)),
    ];

    // Keep version families together while applying search/category filters.
    final groupedPackages = <String, List<OptionalPackage>>{};
    for (final pkg in packages) {
      final localizedName = PackageDetailsDialog.getPackageName(pkg, l10n);
      final localizedDescription =
          PackageDetailsDialog.getPackageDescription(pkg, l10n);
      final matchesSearch =
          localizedName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          pkg.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          localizedDescription.toLowerCase().contains(
            _searchQuery.toLowerCase(),
          ) ||
          (pkg.version ?? '').toLowerCase().contains(
            _searchQuery.toLowerCase(),
          );
      final matchesCategory = _selectedCategory == 'All'
          ? true
          : _selectedCategory == 'Installed'
              ? pkg.isInstalled
              : _selectedCategory == 'APK Build'
                  ? apkBuildPackageIds.contains(pkg.id)
                  : pkg.category == _selectedCategory;
      if (!matchesSearch || !matchesCategory) continue;
      groupedPackages.putIfAbsent(_packageGroupKey(pkg.id), () => []).add(pkg);
    }
    final packageGroups = groupedPackages.entries.toList();

    return Column(
      children: [
        // Packages Count Stats Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.1),
            border: Border(
              bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                LucideIcons.toy_brick,
                size: 13,
                color: Colors.cyanAccent,
              ),
              const SizedBox(width: 8),
              Text(
                l10n.packagesAndEnv,
                style: GoogleFonts.inter(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(
                  LucideIcons.refresh_cw,
                  size: 12,
                  color: Colors.cyanAccent,
                ),
                tooltip: AppLocalizations.of(context)!.scrAutoaf4603,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                onPressed: () async {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Проверка установленных пакетов и обновлений...',
                      ),
                      duration: Duration(seconds: 2),
                    ),
                  );
                  await ref
                      .read(packageServiceProvider.notifier)
                      .checkActualInstallation();
                },
              ),
              const SizedBox(width: 6),
              Text(
                l10n.packagesInstalledCount(installedCount, packages.length),
                style: GoogleFonts.inter(color: Colors.white38, fontSize: 10),
              ),
            ],
          ),
        ),

        // Search and Filter Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
          child: Container(
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
            ),
            child: TextField(
              style: GoogleFonts.inter(color: Colors.white, fontSize: 12),
              decoration: InputDecoration(
                hintText: l10n.packagesSearchHint,
                hintStyle: GoogleFonts.inter(
                  color: Colors.white24,
                  fontSize: 11.5,
                ),
                prefixIcon: const Icon(
                  LucideIcons.search,
                  size: 13,
                  color: Colors.white38,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                isDense: true,
              ),
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
            ),
          ),
        ),

        // Category Filter Chips
        SizedBox(
          height: 38,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            itemCount: categories.length,
            physics: const BouncingScrollPhysics(),
            itemBuilder: (context, index) {
              final cat = categories[index];
              final isSelected = _selectedCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _selectedCategory = cat;
                    });
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.cyanAccent.withValues(alpha: 0.15)
                          : Colors.white.withValues(alpha: 0.02),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isSelected
                            ? Colors.cyanAccent.withValues(alpha: 0.3)
                            : Colors.white.withValues(alpha: 0.05),
                        width: 0.8,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        cat == 'Installed'
                            ? '${_categoryTitle(cat, l10n)} ($installedCount)'
                            : _categoryTitle(cat, l10n),
                        style: GoogleFonts.inter(
                          color: isSelected ? Colors.white : Colors.white60,
                          fontSize: 10,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // Packages List
        Expanded(
          child: packageGroups.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.package_open,
                        size: 30,
                        color: Colors.white12,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.noPackagesFound,
                        style: GoogleFonts.inter(
                          color: Colors.white30,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  itemCount: packageGroups.length,
                  physics: const BouncingScrollPhysics(),
                  itemBuilder: (context, index) {
                    final group = packageGroups[index];
                    return _buildPackageCard(group.key, group.value, l10n);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildPackageCard(
    String groupKey,
    List<OptionalPackage> variants,
    AppLocalizations l10n,
  ) {
    final first = variants.first;
    final categoryColor = _getCategoryColor(first.category);
    final isVersionFamily = const {
      'android-platforms',
      'android-ndk',
      'openjdk',
    }.contains(groupKey);
    final isExpanded = _expandedPackageGroups.contains(groupKey);
    final title = _packageGroupTitle(
      groupKey,
      PackageDetailsDialog.getPackageName(first, l10n),
      l10n,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.025),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              if (isVersionFamily) {
                setState(() {
                  if (isExpanded) {
                    _expandedPackageGroups.remove(groupKey);
                  } else {
                    _expandedPackageGroups.add(groupKey);
                  }
                });
              } else {
                PackageDetailsDialog.show(context, first);
              }
            },
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: categoryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(first.icon, color: categoryColor, size: 15),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isVersionFamily
                              ? '${l10n.packageVersionsCount(variants.length)} · ${_categoryTitle(first.category, l10n)}'
                              : '${first.version ?? _categoryTitle(first.category, l10n)} · ${_categoryTitle(first.category, l10n)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            color: Colors.white54,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (isVersionFamily)
                    Icon(
                      isExpanded
                          ? LucideIcons.chevron_up
                          : LucideIcons.chevron_down,
                      color: Colors.white54,
                      size: 16,
                    )
                  else
                    _buildPackageAction(first, l10n),
                ],
              ),
            ),
          ),
          if (isVersionFamily && isExpanded)
            ...variants.map(
              (pkg) => _buildPackageVariantRow(pkg, groupKey, l10n),
            ),
          if (!isVersionFamily)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Text(
                PackageDetailsDialog.getPackageDescription(first, l10n),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: Colors.white38,
                  fontSize: 9,
                  height: 1.3,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPackageVariantRow(
    OptionalPackage pkg,
    String groupKey,
    AppLocalizations l10n,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _packageVariantLabel(groupKey, pkg),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.jetBrainsMono(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (pkg.isInstalled)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      l10n.installedStatus,
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontSize: 9,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          _buildPackageAction(pkg, l10n),
        ],
      ),
    );
  }

  Widget _buildPackageAction(OptionalPackage pkg, AppLocalizations l10n) {
    if (pkg.isInstalled) {
      return IconButton(
        icon: const Icon(
          LucideIcons.refresh_cw,
          size: 13,
          color: Colors.greenAccent,
        ),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
        tooltip: AppLocalizations.of(context)!.scrAuto22b8b5,
        onPressed: () =>
            PackageInstallDialog.show(context, pkg, isUpdate: true),
      );
    }
    return SizedBox(
      height: 28,
      child: ElevatedButton(
        onPressed: () => PackageInstallDialog.show(context, pkg),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.cyanAccent.withValues(alpha: 0.1),
          foregroundColor: Colors.cyanAccent,
          elevation: 0,
          side: BorderSide(color: Colors.cyanAccent.withValues(alpha: 0.25)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          l10n.installAction,
          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'AI Tools':
        return Colors.purpleAccent;
      case 'Languages':
        return Colors.greenAccent;
      case 'Build Tools':
        return Colors.orangeAccent;
      case 'SDK Platforms':
        return Colors.amberAccent;
      case 'IDE Plugins':
        return Colors.tealAccent;
      case 'Tools':
        return Colors.blueAccent;
      case 'Web':
        return Colors.blueAccent;
      case 'System':
        return Colors.redAccent;
      default:
        return Colors.cyanAccent;
    }
  }
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/services/project_service.dart';
import 'package:quantum_ide/core/utils/platform_utils.dart';
import 'package:quantum_ide/models/project_model.dart';
import 'package:file_picker/file_picker.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/features/terminal/presentation/notifiers/terminal_tabs_notifier.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/core/services/system_stats_service.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/services/app_update_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quantum_ide/core/services/package_service.dart';
import 'package:quantum_ide/models/optional_package.dart';
import 'package:quantum_ide/features/home/presentation/widgets/home_modern_widgets.dart';
import 'package:quantum_ide/features/home/presentation/widgets/package_details_dialog.dart';
import 'package:quantum_ide/features/home/presentation/widgets/package_install_dialog.dart';
import 'package:quantum_ide/features/settings/ui/local_models_screen.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedStackFilter = 'all';
  bool _sortByName = false;
  bool _isExportingAllToSd = false;
  final Set<String> _exportingProjectIds = {};
  String? _dismissedUpdateTag;
  bool _dismissedPackagesBanner = false;
  bool _checkedPackagesPrompt = false;

  Future<void> _exportAllToSdCard() async {
    if (_isExportingAllToSd) return;
    setState(() => _isExportingAllToSd = true);
    try {
      final result = await ref
          .read(projectServiceProvider.notifier)
          .exportAllProjectsToSdCard();
      if (!mounted) return;
      _showSdExportSnackBar(result);
    } finally {
      if (mounted) {
        setState(() => _isExportingAllToSd = false);
      }
    }
  }

  Future<void> _exportSingleProjectToSdCard(Project project) async {
    if (_exportingProjectIds.contains(project.id)) return;
    setState(() => _exportingProjectIds.add(project.id));
    try {
      final result = await ref
          .read(projectServiceProvider.notifier)
          .exportProjectToSdCard(project);
      if (!mounted) return;
      _showSdExportSnackBar(result, projectName: project.name);
    } finally {
      if (mounted) {
        setState(() => _exportingProjectIds.remove(project.id));
      }
    }
  }

  void _showSdExportSnackBar(SdCardExportResult result, {String? projectName}) {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final String text;
    if (!result.isSuccess) {
      text = result.errorMessage ?? l10n.sdExportError;
    } else if (projectName != null) {
      final apkPart = result.copiedApks > 0
          ? ', APK: ${result.copiedApks}'
          : '';
      text = l10n.sdProjectUpdated(
        projectName,
        result.copiedFiles,
        apkPart,
        result.destinationPath,
      );
    } else {
      final apkPart = result.copiedApks > 0
          ? ', APK: ${result.copiedApks}'
          : '';
      text = l10n.sdAllUpdated(
        result.projectCount,
        result.copiedFiles,
        apkPart,
        result.destinationPath,
      );
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: result.isSuccess
            ? const Color(0xFF10B981)
            : Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _importAndOpenProject(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final dir = await FilePicker.getDirectoryPath();
    if (dir == null || dir.trim().isEmpty) return;
    // Capture notifiers BEFORE awaits: import copies whole project trees
    // and the user can navigate away meanwhile; ref.read after dispose
    // throws under Riverpod 3 ("using ref when unmounted").
    final projectNotifier = ref.read(projectServiceProvider.notifier);
    final workspaceNotifier = ref.read(workspaceProvider.notifier);
    final imported = await projectNotifier.importProject(dir);
    if (!mounted) return;
    await workspaceNotifier.setWorkspace(imported.path);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context)!.projectOpenedPath(imported.path),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
    context.go('/editor');
  }

  Future<void> _rescanProjectsFromDisk() async {
    final added = await ref
        .read(projectServiceProvider.notifier)
        .rescanProjectsFromDisk();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added > 0
              ? 'На диске найдено и добавлено проектов: $added'
              : 'Новых проектов на диске не найдено',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  bool _matchesStackFilter(Project p) => switch (_selectedStackFilter) {
    'flutter' => p.type == ProjectType.flutter || p.type == ProjectType.dart,
    'android' =>
      p.type == ProjectType.androidKotlin || p.type == ProjectType.androidJava,
    'web' => p.type == ProjectType.web || p.type == ProjectType.nodejs,
    'python' => p.type == ProjectType.python,
    'other' =>
      p.type == ProjectType.rust ||
          p.type == ProjectType.shell ||
          p.type == ProjectType.other,
    _ => true,
  };

  static const _kDismissedUpdatePrefKey = 'home_dismissed_update_tag';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final savedTag = prefs.getString(_kDismissedUpdatePrefKey);
        if (mounted && savedTag != null && savedTag.isNotEmpty) {
          setState(() => _dismissedUpdateTag = savedTag);
        }
      } catch (_) {}
      if (!mounted) return;
      if (ref.read(workspaceProvider).currentPath != null) {
        ref.read(workspaceProvider.notifier).closeWorkspace();
      }
      ref.read(editorProvider.notifier).clearWorkspace();
      ref.read(terminalTabsProvider.notifier).closeAllSessions();
      ref.read(runtimeServiceProvider).init();
      ref.read(appUpdateServiceProvider.notifier).checkForUpdates(silent: true);
      _checkAndPromptEssentialPackages();
    });
  }

  Future<void> _dismissUpdateTag(String versionTag) async {
    setState(() => _dismissedUpdateTag = versionTag);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kDismissedUpdatePrefKey, versionTag);
    } catch (_) {}
  }

  Future<void> _runProjectInTerminal(Project project) async {
    await ref.read(workspaceProvider.notifier).setWorkspace(project.path);
    ref.read(projectServiceProvider.notifier).runProject(project);
    if (!mounted) return;
    context.push('/terminal');
  }

  String _formatUpdatePreview(String raw) {
    final cleaned = raw
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .map(
          (l) => l
              .replaceFirst(RegExp(r'^#{1,6}\s*'), '')
              .replaceFirst(RegExp(r'^[-*]\s*'), '• ')
              .replaceAll('**', '')
              .replaceAll('`', ''),
        )
        .take(3)
        .join('\n');
    return cleaned.length > 220 ? '${cleaned.substring(0, 220)}…' : cleaned;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allProjects = ref.watch(projectServiceProvider);
    final projects = allProjects
        .where(
          (p) =>
              p.name.toLowerCase().contains(_searchQuery.toLowerCase()) &&
              _matchesStackFilter(p),
        )
        .toList();

    if (_sortByName) {
      projects.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
    } else {
      projects.sort((a, b) => b.lastOpened.compareTo(a.lastOpened));
    }

    final lastProject = allProjects.isNotEmpty
        ? (List<Project>.from(
            allProjects,
          )..sort((a, b) => b.lastOpened.compareTo(a.lastOpened))).first
        : null;

    // The resume card is a shortcut, not a replacement for the project grid.
    // Hiding the last project from the list left a section header with no cards.
    final otherProjects = projects;

    final width = MediaQuery.sizeOf(context).width;

    if (width >= 1024) {
      return _buildDesktopHome(
        context,
        allProjects,
        projects,
        lastProject,
        otherProjects,
      );
    } else if (width >= 600) {
      return _buildTabletHome(
        context,
        allProjects,
        projects,
        lastProject,
        otherProjects,
      );
    } else {
      return _buildMobileHome(
        context,
        allProjects,
        projects,
        lastProject,
        otherProjects,
      );
    }
  }

  Widget _buildEmptyStateSliver(BuildContext context, ThemeData theme) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.folder_search,
              size: 64,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.12),
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isEmpty
                  ? AppLocalizations.of(context)!.noProjects
                  : AppLocalizations.of(context)!.nothingFound,
              style: GoogleFonts.inter(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 16,
              ),
            ),
            if (_searchQuery.isEmpty) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => _showProjectDialog(context, ref),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(AppLocalizations.of(context)!.createFirstProject),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRailItem({
    required IconData icon,
    required String tooltip,
    required Color color,
    required VoidCallback onTap,
    bool highlighted = false,
  }) {
    return HomeRailIconButton(
      icon: icon,
      tooltip: tooltip,
      onTap: onTap,
      highlighted: highlighted,
    );
  }

  Widget _buildTabletHome(
    BuildContext context,
    List<Project> allProjects,
    List<Project> projects,
    Project? lastProject,
    List<Project> otherProjects,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final showResume =
        lastProject != null &&
        _searchQuery.isEmpty &&
        _selectedStackFilter == 'all';
    final displayedProjects = showResume ? otherProjects : projects;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          const HomeAmbientBackdrop(),
          Row(
            children: [
              Container(
                width: 68,
                decoration: BoxDecoration(
                  color: scheme.surface,
                  border: Border(
                    right: BorderSide(color: scheme.outlineVariant),
                  ),
                ),
                child: SafeArea(
                  right: false,
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      const HomeBrandMark(size: 38),
                      const SizedBox(height: 16),
                      Divider(height: 1, color: scheme.outlineVariant),
                      const SizedBox(height: 10),
                      Expanded(
                        child: ListView(
                          padding: EdgeInsets.zero,
                          children: [
                            _buildRailItem(
                              icon: LucideIcons.plus,
                              tooltip: l10n.createProject,
                              color: scheme.primary,
                              highlighted: true,
                              onTap: () => _showProjectDialog(context, ref),
                            ),
                            _buildRailItem(
                              icon: LucideIcons.folder_open,
                              tooltip: l10n.open,
                              color: scheme.primary,
                              onTap: () => _importAndOpenProject(context, ref),
                            ),
                            _buildRailItem(
                              icon: LucideIcons.git_branch,
                              tooltip: l10n.gitAndGithubTooltip,
                              color: scheme.secondary,
                              onTap: () => context.push('/github'),
                            ),
                            _buildRailItem(
                              icon: LucideIcons.terminal,
                              tooltip: l10n.terminal,
                              color: scheme.tertiary,
                              onTap: () => context.push('/terminal'),
                            ),
                            _buildRailItem(
                              icon: LucideIcons.package,
                              tooltip: l10n.packagesAndSdkLabel,
                              color: scheme.primary,
                              onTap: () => context.push('/packages'),
                            ),
                            _buildRailItem(
                              icon: LucideIcons.blocks,
                              tooltip: l10n.devToolsTooltip,
                              color: scheme.secondary,
                              onTap: () => _showDeveloperToolsSheet(context),
                            ),
                            _buildRailItem(
                              icon: LucideIcons.settings,
                              tooltip: l10n.settings,
                              color: scheme.onSurfaceVariant,
                              onTap: () => context.push('/settings'),
                            ),
                          ],
                        ),
                      ),
                      Consumer(
                        builder: (context, ref, _) => Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: HomeTelemetryWidget(
                            stats: ref.watch(systemStatsProvider),
                            mode: HomeTelemetryMode.rail,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SafeArea(
                  left: false,
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final searchWidth =
                                    (constraints.maxWidth * 0.36).clamp(
                                      200.0,
                                      300.0,
                                    );
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l10n.welcomeTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 23,
                                              fontWeight: FontWeight.w800,
                                              color: scheme.onSurface,
                                              letterSpacing: -0.5,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            l10n.welcomeSubtitle,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    SizedBox(
                                      width: searchWidth,
                                      child: _buildSearchField(),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 18),
                            _buildAppUpdateBanner(context),
                            _buildPackagesRecommendationBanner(context),
                            if (showResume) ...[
                              HomeHeroBento(
                                lastProject: lastProject,
                                totalProjects: allProjects.length,
                                onOpenProject: _openProject,
                                onCreateProject: () =>
                                    _showProjectDialog(context, ref),
                                onImportProject: () =>
                                    _importAndOpenProject(context, ref),
                                onOpenGit: () => context.push('/github'),
                                onOpenTerminal: () => context.push('/terminal'),
                                onOpenPackages: () => context.push('/packages'),
                                wideLayout:
                                    MediaQuery.sizeOf(context).width >= 880,
                              ),
                              const SizedBox(height: 18),
                            ],
                            _buildStackFilterChips(context),
                            const SizedBox(height: 14),
                            if (displayedProjects.isNotEmpty) ...[
                              _buildProjectsHeader(
                                displayedProjects.length,
                                hasAnyProjects: allProjects.isNotEmpty,
                              ),
                              const SizedBox(height: 12),
                            ],
                          ]),
                        ),
                      ),
                      if (projects.isEmpty)
                        _buildEmptyStateSliver(context, theme)
                      else if (displayedProjects.isNotEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                          sliver: SliverGrid(
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 370,
                                  mainAxisExtent: 142,
                                  mainAxisSpacing: 14,
                                  crossAxisSpacing: 14,
                                ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => _buildDesktopProjectCard(
                                context,
                                ref,
                                displayedProjects[index],
                              ),
                              childCount: displayedProjects.length,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileHome(
    BuildContext context,
    List<Project> allProjects,
    List<Project> projects,
    Project? lastProject,
    List<Project> otherProjects,
  ) {
    final theme = Theme.of(context);
    final isLandscapeMobile =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final showResume =
        lastProject != null &&
        _searchQuery.isEmpty &&
        _selectedStackFilter == 'all';
    final displayedProjects = showResume ? otherProjects : projects;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          const HomeAmbientBackdrop(),
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildSliverAppBar(context),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const SizedBox(height: 6),
                      _buildSearchField(),
                      const SizedBox(height: 12),
                      _buildAppUpdateBanner(context),
                      _buildPackagesRecommendationBanner(context),
                      if (showResume) ...[
                        HomeHeroBento(
                          lastProject: lastProject,
                          totalProjects: allProjects.length,
                          onOpenProject: _openProject,
                          onCreateProject: () =>
                              _showProjectDialog(context, ref),
                          onImportProject: () =>
                              _importAndOpenProject(context, ref),
                          onOpenGit: () => context.push('/github'),
                          onOpenTerminal: () => context.push('/terminal'),
                          onOpenPackages: () => context.push('/packages'),
                          wideLayout: false,
                        ),
                        const SizedBox(height: 14),
                      ],
                      _buildMobileQuickActionsBar(context),
                      const SizedBox(height: 12),
                      _buildCompactSystemMonitorChip(context),
                      const SizedBox(height: 14),
                      _buildStackFilterChips(context),
                      const SizedBox(height: 12),
                      if (displayedProjects.isNotEmpty) ...[
                        _buildProjectsHeader(
                          displayedProjects.length,
                          hasAnyProjects: allProjects.isNotEmpty,
                        ),
                        const SizedBox(height: 10),
                      ],
                    ]),
                  ),
                ),
                if (projects.isEmpty)
                  _buildEmptyStateSliver(context, theme)
                else if (displayedProjects.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                    sliver: isLandscapeMobile
                        ? SliverGrid(
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 380,
                                  mainAxisExtent: 126,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => _buildProjectCard(
                                context,
                                ref,
                                displayedProjects[index],
                              ),
                              childCount: displayedProjects.length,
                            ),
                          )
                        : SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _buildProjectCard(
                                  context,
                                  ref,
                                  displayedProjects[index],
                                ),
                              ),
                              childCount: displayedProjects.length,
                            ),
                          ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopHome(
    BuildContext context,
    List<Project> allProjects,
    List<Project> projects,
    Project? lastProject,
    List<Project> otherProjects,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final showResume =
        lastProject != null &&
        _searchQuery.isEmpty &&
        _selectedStackFilter == 'all';
    final displayedProjects = showResume ? otherProjects : projects;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          const HomeAmbientBackdrop(),
          Row(
            children: [
              // Refined Studio Sidebar
              Container(
                width: 248,
                decoration: BoxDecoration(
                  color: scheme.surface,
                  border: Border(
                    right: BorderSide(color: scheme.outlineVariant),
                  ),
                ),
                child: SafeArea(
                  right: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                        child: Row(
                          children: [
                            const HomeBrandMark(size: 34),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Quantum IDE',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: scheme.onSurface,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  Text(
                                    'AI Workspace',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: scheme.outlineVariant),
                      const SizedBox(height: 14),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          children: [
                            _buildPrimaryCreateButton(context, ref),
                            const SizedBox(height: 18),
                            _buildSidebarSectionLabel(
                              l10n.genericProject.toUpperCase(),
                            ),
                            _buildSidebarItem(
                              icon: LucideIcons.folder_open,
                              label: l10n.open,
                              color: scheme.primary,
                              onTap: () => _importAndOpenProject(context, ref),
                            ),
                            _buildSidebarItem(
                              icon: LucideIcons.git_branch,
                              label: l10n.gitAndGithubLabel,
                              color: scheme.secondary,
                              onTap: () => context.push('/github'),
                            ),
                            const SizedBox(height: 14),
                            _buildSidebarSectionLabel(l10n.tools.toUpperCase()),
                            _buildSidebarItem(
                              icon: LucideIcons.terminal,
                              label: l10n.terminal,
                              color: scheme.tertiary,
                              onTap: () => context.push('/terminal'),
                            ),
                            _buildSidebarItem(
                              icon: LucideIcons.package,
                              label: l10n.packagesAndSdkLabel,
                              color: scheme.primary,
                              onTap: () => context.push('/packages'),
                            ),
                            _buildSidebarItem(
                              icon: LucideIcons.blocks,
                              label: l10n.devToolsTitle,
                              color: scheme.secondary,
                              onTap: () => _showDeveloperToolsSheet(context),
                            ),
                            const SizedBox(height: 14),
                            _buildSidebarSectionLabel(
                              l10n.system.toUpperCase(),
                            ),
                            _buildSidebarItem(
                              icon: LucideIcons.settings,
                              label: l10n.settings,
                              color: scheme.onSurfaceVariant,
                              onTap: () => context.push('/settings'),
                            ),
                          ],
                        ),
                      ),
                      Consumer(
                        builder: (context, ref, _) => Padding(
                          padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                          child: HomeTelemetryWidget(
                            stats: ref.watch(systemStatsProvider),
                            mode: HomeTelemetryMode.sidebar,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Main Content Canvas
              Expanded(
                child: SafeArea(
                  left: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1320),
                      child: CustomScrollView(
                        physics: const BouncingScrollPhysics(),
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(28, 26, 28, 0),
                            sliver: SliverList(
                              delegate: SliverChildListDelegate([
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l10n.welcomeTitle,
                                            style: TextStyle(
                                              fontSize: 26,
                                              fontWeight: FontWeight.w800,
                                              color: scheme.onSurface,
                                              letterSpacing: -0.6,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            l10n.welcomeSubtitle,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 24),
                                    SizedBox(
                                      width: 310,
                                      child: _buildSearchField(),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                _buildAppUpdateBanner(context),
                                _buildPackagesRecommendationBanner(context),
                                if (showResume) ...[
                                  HomeHeroBento(
                                    lastProject: lastProject,
                                    totalProjects: allProjects.length,
                                    onOpenProject: _openProject,
                                    onCreateProject: () =>
                                        _showProjectDialog(context, ref),
                                    onImportProject: () =>
                                        _importAndOpenProject(context, ref),
                                    onOpenGit: () => context.push('/github'),
                                    onOpenTerminal: () =>
                                        context.push('/terminal'),
                                    onOpenPackages: () =>
                                        context.push('/packages'),
                                    wideLayout: true,
                                  ),
                                  const SizedBox(height: 22),
                                ],
                                _buildStackFilterChips(context),
                                const SizedBox(height: 16),
                                if (displayedProjects.isNotEmpty) ...[
                                  _buildProjectsHeader(
                                    displayedProjects.length,
                                    hasAnyProjects: allProjects.isNotEmpty,
                                  ),
                                  const SizedBox(height: 14),
                                ],
                              ]),
                            ),
                          ),
                          if (projects.isEmpty)
                            _buildEmptyStateSliver(context, theme)
                          else if (displayedProjects.isNotEmpty)
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
                              sliver: SliverGrid(
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 380,
                                      mainAxisExtent: 142,
                                      mainAxisSpacing: 14,
                                      crossAxisSpacing: 14,
                                    ),
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) => _buildDesktopProjectCard(
                                    context,
                                    ref,
                                    displayedProjects[index],
                                  ),
                                  childCount: displayedProjects.length,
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
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarSectionLabel(String text) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 10, bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: scheme.onSurfaceVariant.withValues(alpha: 0.62),
        ),
      ),
    );
  }

  Widget _buildPrimaryCreateButton(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return HomeCreateProjectButton(
      label: l10n.createProject,
      onTap: () => _showProjectDialog(context, ref),
    );
  }

  Widget _buildSidebarItem({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return HomeSidebarNavTile(
      icon: icon,
      label: label,
      accentDot: color,
      onTap: onTap,
    );
  }

  Widget _buildDesktopProjectCard(
    BuildContext context,
    WidgetRef ref,
    Project project,
  ) {
    return HomeProjectCard(
      project: project,
      isExporting: _exportingProjectIds.contains(project.id),
      onOpen: () => _openProject(project),
      onRun: () => _runProjectInTerminal(project),
      onExportSd: () => _exportSingleProjectToSdCard(project),
      onShowActions: () => _showProjectActions(context, ref, project),
    );
  }

  Widget _buildSliverAppBar(BuildContext context) {
    final theme = Theme.of(context);
    return SliverAppBar(
      backgroundColor: theme.scaffoldBackgroundColor.withValues(alpha: 0.92),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      pinned: true,
      toolbarHeight: 54,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: Row(
        children: [
          const HomeBrandMark(size: 30),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              'Quantum IDE',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurface,
                letterSpacing: -0.35,
              ),
            ),
          ),
        ],
      ),
      actions: [
        _buildAppActionButton(
          icon: LucideIcons.blocks,
          tooltip: AppLocalizations.of(context)!.devToolsTitle,
          onTap: () => _showDeveloperToolsSheet(context),
        ),
        _buildAppActionButton(
          icon: LucideIcons.settings,
          tooltip: AppLocalizations.of(context)!.settings,
          onTap: () => context.push('/settings'),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildAppActionButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return Container(
      width: 34,
      height: 34,
      margin: const EdgeInsets.only(right: 6, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: IconButton(
        icon: Icon(icon, color: theme.colorScheme.onSurfaceVariant, size: 16),
        onPressed: onTap,
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
      ),
    );
  }


  Widget _buildAppUpdateBanner(BuildContext context) {
    final updateState = ref.watch(appUpdateServiceProvider);
    if (!updateState.hasUpdate) return const SizedBox.shrink();

    final info = updateState.updateInfo!;
    if (_dismissedUpdateTag == info.versionName) return const SizedBox.shrink();

    return HomeUpdateBanner(
      updateState: updateState,
      info: info,
      formattedPreview: _formatUpdatePreview(info.notes),
      onInstall: () => ref
          .read(appUpdateServiceProvider.notifier)
          .downloadAndInstallUpdate(info),
      onDetails: () => _showUpdateDialog(context, info),
      onDismiss: () => _dismissUpdateTag(info.versionName),
    );
  }

  Future<void> _checkAndPromptEssentialPackages() async {
    if (_checkedPackagesPrompt || !mounted) return;
    _checkedPackagesPrompt = true;

    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;

    final prefs = await SharedPreferences.getInstance();
    final hasDismissed =
        prefs.getBool('essential_packages_prompt_dismissed') ?? false;
    if (hasDismissed) return;

    final allPackages = ref.read(packageServiceProvider);
    const essentialIds = [
      'android-sdk',
      'android-sdk-tools-arm64',
      'flutter-release-engine',
      'box64-emulator',
    ];
    final uninstalled = allPackages
        .where((p) => essentialIds.contains(p.id) && !p.isInstalled)
        .toList();

    if (uninstalled.isEmpty) return;
    if (!mounted) return;

    _showEssentialPackagesDialog(context, uninstalled);
  }

  void _showEssentialPackagesDialog(
    BuildContext context,
    List<OptionalPackage> uninstalled,
  ) {
    final theme = Theme.of(context);
    bool doNotShowAgain = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: theme.colorScheme.primary.withValues(alpha: 0.3),
                width: 1.2,
              ),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    LucideIcons.zap,
                    color: Colors.amber,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(
                          context,
                        )!.recommendedComponentsTitle,
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        AppLocalizations.of(
                          context,
                        )!.recommendedComponentsSubtitle,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 500,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context)!.recommendedComponentsDesc,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      height: 1.4,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        children: uninstalled.map((pkg) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  pkg.icon,
                                  color: theme.colorScheme.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        PackageDetailsDialog.getPackageName(
                                          pkg,
                                          AppLocalizations.of(context)!,
                                        ),
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        PackageDetailsDialog.getPackageDescription(
                                          pkg,
                                          AppLocalizations.of(context)!,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.6),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withValues(
                                      alpha: 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    AppLocalizations.of(context)!.requiredBadge,
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.orangeAccent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Checkbox(
                        value: doNotShowAgain,
                        activeColor: theme.colorScheme.primary,
                        onChanged: (val) {
                          setDialogState(() {
                            doNotShowAgain = val ?? false;
                          });
                        },
                      ),
                      Text(
                        AppLocalizations.of(context)!.doNotShowOnStartup,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  if (doNotShowAgain) {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool(
                      'essential_packages_prompt_dismissed',
                      true,
                    );
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: Text(
                  AppLocalizations.of(context)!.laterAction,
                  style: GoogleFonts.inter(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(LucideIcons.download, size: 16),
                label: Text(
                  AppLocalizations.of(context)!.installAllOneClick,
                  style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                ),
                onPressed: () async {
                  if (doNotShowAgain) {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool(
                      'essential_packages_prompt_dismissed',
                      true,
                    );
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  await _installAllRecommended(uninstalled);
                },
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(LucideIcons.package, size: 16),
                label: Text(
                  AppLocalizations.of(context)!.openPackageManagerBtn,
                  style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                ),
                onPressed: () async {
                  if (doNotShowAgain) {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool(
                      'essential_packages_prompt_dismissed',
                      true,
                    );
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (context.mounted) context.push('/packages');
                },
              ),
            ],
          );
        },
      ),
    );
  }

  /// 1-click installer for the startup recommendation (dialog + banner):
  /// runs every missing package sequentially, auto-closing each install dialog
  /// on success and continuing even if one package fails.
  Future<void> _installAllRecommended(List<OptionalPackage> pkgs) async {
    var ok = 0;
    final queue = List<OptionalPackage>.of(pkgs);
    for (final pkg in queue) {
      if (!mounted) return;
      final installed = await PackageInstallDialog.show(
        context,
        pkg,
        autoClose: true,
      );
      if (installed == true) ok++;
    }
    if (!mounted) return;
    setState(() => _dismissedPackagesBanner = ok == queue.length);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('✅ $ok / ${queue.length}')),
    );
  }

  Widget _buildPackagesRecommendationBanner(BuildContext context) {
    if (!Platform.isAndroid || _dismissedPackagesBanner) {
      return const SizedBox.shrink();
    }

    final allPackages = ref.watch(packageServiceProvider);
    const essentialIds = [
      'android-sdk',
      'android-sdk-tools-arm64',
      'flutter-release-engine',
      'box64-emulator',
    ];
    final uninstalled = allPackages
        .where((p) => essentialIds.contains(p.id) && !p.isInstalled)
        .toList();

    if (uninstalled.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary.withValues(alpha: 0.16),
            theme.colorScheme.tertiary.withValues(alpha: 0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF0891B2).withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0891B2).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0891B2).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  LucideIcons.zap,
                  color: const Color(0xFF0891B2),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          AppLocalizations.of(
                            context,
                          )!.recommendedEnvComponentsTitle,
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF0891B2,
                            ).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            AppLocalizations.of(
                              context,
                            )!.availableCountBadge(uninstalled.length),
                            style: GoogleFonts.firaCode(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0891B2),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppLocalizations.of(
                        context,
                      )!.recommendedEnvComponentsDesc,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  LucideIcons.x,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                onPressed: () {
                  setState(() {
                    _dismissedPackagesBanner = true;
                  });
                },
                tooltip: AppLocalizations.of(context)!.hideTooltip,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              TextButton(
                onPressed: () {
                  setState(() {
                    _dismissedPackagesBanner = true;
                  });
                },
                child: Text(
                  AppLocalizations.of(context)!.laterAction,
                  style: GoogleFonts.inter(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(LucideIcons.download, size: 16),
                label: Text(
                  AppLocalizations.of(context)!.installAllOneClick,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: () => _installAllRecommended(uninstalled),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(LucideIcons.package, size: 16),
                label: Text(
                  AppLocalizations.of(context)!.configurePackagesBtn,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: () {
                  context.push('/packages');
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showUpdateDialog(BuildContext context, AppUpdateInfo info) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final sizeMb = info.sizeBytes > 0
        ? ' • ${(info.sizeBytes / 1024 / 1024).toStringAsFixed(1)} MB'
        : '';

    showDialog(
      context: context,
      builder: (ctx) => Consumer(
        builder: (context, ref, _) {
          final state = ref.watch(appUpdateServiceProvider);
          return AlertDialog(
            backgroundColor: theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Row(
              children: [
                const Icon(LucideIcons.sparkles, color: Colors.amber, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.quantumIdeUpdateTitle,
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.15,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        l10n.versionLabel(info.versionName, sizeMb),
                        style: GoogleFonts.firaCode(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (info.notes.isNotEmpty) ...[
                      Text(
                        l10n.whatsNewLabel,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                        child: Text(
                          info.notes,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            height: 1.4,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (state.isDownloading) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: state.downloadProgress > 0
                              ? state.downloadProgress
                              : null,
                          minHeight: 8,
                          backgroundColor: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        state.statusMessage ?? l10n.downloadingEllipsis,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(l10n.close),
              ),
              if (!state.isDownloading)
                ElevatedButton.icon(
                  onPressed: () {
                    ref
                        .read(appUpdateServiceProvider.notifier)
                        .downloadAndInstallUpdate(info);
                  },
                  icon: const Icon(LucideIcons.download, size: 16),
                  label: Text(l10n.downloadAndInstallBtn),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openProject(Project project, {PanelTab? panel}) async {
    await ref.read(workspaceProvider.notifier).setWorkspace(project.path);
    if (panel != null) {
      ref.read(panelProvider.notifier).selectTab(panel);
    }
    if (!mounted) return;
    context.go('/editor');
  }

  Widget _buildSearchField() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v),
        style: TextStyle(color: scheme.onSurface, fontSize: 13.5),
        decoration: InputDecoration(
          filled: false,
          hintText: AppLocalizations.of(context)!.searchProjects,
          hintStyle: TextStyle(
            color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
            fontSize: 13,
          ),
          prefixIcon: Icon(
            LucideIcons.search,
            color: scheme.onSurfaceVariant,
            size: 16,
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    LucideIcons.x,
                    color: scheme.onSurfaceVariant,
                    size: 15,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 11),
        ),
      ),
    );
  }

  Widget _buildStackFilterChips(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final filters = [
      (id: 'all', label: l10n.filterAllProjects, icon: LucideIcons.layers),
      (id: 'flutter', label: 'Flutter / Dart', icon: LucideIcons.smartphone),
      (id: 'android', label: 'Android (Kotlin/Java)', icon: LucideIcons.cpu),
      (id: 'web', label: 'Web / Node.js', icon: LucideIcons.globe),
      (id: 'python', label: 'Python', icon: LucideIcons.terminal),
      (id: 'other', label: l10n.filterRustScripts, icon: LucideIcons.code),
    ];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final f = filters[index];
          final isSelected = _selectedStackFilter == f.id;
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => setState(() => _selectedStackFilter = f.id),
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? scheme.primary.withValues(alpha: 0.14)
                      : scheme.surfaceContainerHigh.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected
                        ? scheme.primary.withValues(alpha: 0.52)
                        : scheme.outlineVariant,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      f.icon,
                      size: 13.5,
                      color: isSelected
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      f.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? scheme.primary
                            : scheme.onSurface.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showDeveloperToolsSheet(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final tools = [
      (
        section: 'main',
        icon: LucideIcons.package,
        title: l10n.devToolPackagesTitle,
        subtitle: l10n.devToolPackagesSubtitle,
        color: Colors.pinkAccent,
        onTap: () {
          Navigator.pop(context);
          context.push('/packages');
        },
      ),
      (
        section: 'main',
        icon: LucideIcons.folder_search,
        title: l10n.devToolFilesTitle,
        subtitle: l10n.devToolFilesSubtitle,
        color: const Color(0xFFFBBF24),
        onTap: () {
          Navigator.pop(context);
          context.push('/explorer');
        },
      ),
      (
        section: 'main',
        icon: LucideIcons.rocket,
        title: 'Release Studio & Deploy',
        subtitle: lang == 'ru'
            ? 'Keystore Vault, APK-инспектор, деплой и Actions'
            : 'Keystore vault, APK inspector, deploy & Actions',
        color: const Color(0xFFF97316),
        onTap: () {
          Navigator.pop(context);
          context.push('/release-studio');
        },
      ),
      (
        section: 'main',
        icon: LucideIcons.palette,
        title: 'Asset & Icon Studio',
        subtitle: lang == 'ru'
            ? 'Иконки mipmap/OG, оптимизатор, палитра и SVG'
            : 'Mipmap/OG icons, optimizer, palette & SVG',
        color: const Color(0xFFC084FC),
        onTap: () {
          Navigator.pop(context);
          context.push('/asset-studio');
        },
      ),
      (
        section: 'main',
        icon: LucideIcons.cpu,
        title: lang == 'ru' ? 'Локальные модели и ИИ-кластер' : 'Local AI & Cluster',
        subtitle: lang == 'ru'
            ? 'GGUF, Vision mmproj, PocketStrike и мульти-телефон RPC'
            : 'GGUF, Vision mmproj, PocketStrike & multi-phone RPC',
        color: Colors.cyanAccent,
        onTap: () {
          Navigator.pop(context);
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const LocalModelsScreen()),
          );
        },
      ),
      (
        section: 'pro',
        icon: LucideIcons.server,
        title: l10n.devToolServersTitle,
        subtitle: l10n.devToolServersSubtitle,
        color: theme.colorScheme.error,
        onTap: () {
          Navigator.pop(context);
          context.push('/servers');
        },
      ),
      (
        section: 'pro',
        icon: LucideIcons.globe,
        title: l10n.devToolSftpTitle,
        subtitle: l10n.devToolSftpSubtitle,
        color: const Color(0xFFFF9100),
        onTap: () {
          Navigator.pop(context);
          context.push('/sftp-explorer');
        },
      ),
      (
        section: 'pro',
        icon: LucideIcons.database,
        title: l10n.devToolSqliteTitle,
        subtitle: l10n.devToolSqliteSubtitle,
        color: const Color(0xFF10B981),
        onTap: () {
          Navigator.pop(context);
          context.push('/database-viewer');
        },
      ),
      (
        section: 'pro',
        icon: LucideIcons.layers,
        title: lang == 'ru' ? 'Порты, .env & Remote DB' : 'Ports, .env & Remote DB',
        subtitle: lang == 'ru'
            ? 'Сервисы, сейф секретов, Postgres/Supabase и бэкапы'
            : 'Services, env vault, Postgres/Supabase & backups',
        color: const Color(0xFF38BDF8),
        onTap: () {
          Navigator.pop(context);
          context.push('/services-hub');
        },
      ),
      (
        section: 'pro',
        icon: LucideIcons.send,
        title: l10n.devToolRestTitle,
        subtitle: l10n.devToolRestSubtitle,
        color: const Color(0xFF818CF8),
        onTap: () {
          Navigator.pop(context);
          context.push('/rest-client');
        },
      ),
      (
        section: 'pro',
        icon: LucideIcons.activity,
        title: l10n.devToolNetworkTitle,
        subtitle: l10n.devToolNetworkSubtitle,
        color: const Color(0xFF34D399),
        onTap: () {
          Navigator.pop(context);
          context.push('/network-inspector');
        },
      ),
      (
        section: 'pro',
        icon: LucideIcons.wrench,
        title: l10n.devToolUtilsTitle,
        subtitle: l10n.devToolUtilsSubtitle,
        color: const Color(0xFF00E5FF),
        onTap: () {
          Navigator.pop(context);
          context.push('/devtools');
        },
      ),
    ];

    final mainTools = tools.where((t) => t.section == 'main').toList();
    final proTools = tools.where((t) => t.section == 'pro').toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: theme.colorScheme.surfaceContainerHigh,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        var showProTools = false;
        Widget tile(dynamic t) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: InkWell(
              onTap: t.onTap as VoidCallback,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.45,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: (t.color as Color).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(t.icon as IconData, color: t.color as Color, size: 16),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.title as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            t.subtitle as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      LucideIcons.chevron_right,
                      size: 15,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) => SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.86,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          LucideIcons.blocks,
                          size: 16,
                          color: Color(0xFF0891B2),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.devToolsTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lang == 'ru'
                          ? 'Только нужное сверху · редкие инструменты убраны в «Для профи»'
                          : l10n.devToolsSheetSubtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
                            child: Text(
                              (lang == 'ru' ? 'Основное' : 'Essentials').toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          for (final t in mainTools) tile(t),
                          const SizedBox(height: 4),
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () =>
                                setSheetState(() => showProTools = !showProTools),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    showProTools
                                        ? LucideIcons.chevron_down
                                        : LucideIcons.chevron_right,
                                    size: 15,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      lang == 'ru'
                                          ? 'ДЛЯ ПРОФИ (${proTools.length}) · SSH, SQLite, REST, порты…'
                                          : 'PRO TOOLS (${proTools.length}) · SSH, SQLite, REST, ports…',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.4,
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (showProTools) ...[
                            for (final t in proTools) tile(t),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildProjectsHeader(int count, {bool hasAnyProjects = true}) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Row(
      children: [
        Expanded(
          child: Text(
            AppLocalizations.of(context)!.projectsHeader(count),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        if (Platform.isAndroid && hasAnyProjects)
          _isExportingAllToSd
              ? const Padding(
                  padding: EdgeInsets.all(10),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : IconButton(
                  tooltip: AppLocalizations.of(
                    context,
                  )!.updateProjectsOnSdTooltip,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    LucideIcons.hard_drive_upload,
                    size: 18,
                    color: muted,
                  ),
                  onPressed: _exportAllToSdCard,
                ),
        IconButton(
          tooltip: AppLocalizations.of(context)!.refreshProjectFiles,
          visualDensity: VisualDensity.compact,
          icon: Icon(LucideIcons.refresh_cw, size: 18, color: muted),
          onPressed: _rescanProjectsFromDisk,
        ),
        IconButton(
          tooltip: _sortByName
              ? AppLocalizations.of(context)!.sortByNameTooltip
              : AppLocalizations.of(context)!.sortByDateTooltip,
          visualDensity: VisualDensity.compact,
          icon: Icon(
            _sortByName ? LucideIcons.arrow_down_a_z : LucideIcons.list_filter,
            size: 18,
            color: muted,
          ),
          onPressed: () => setState(() => _sortByName = !_sortByName),
        ),
      ],
    );
  }

  Widget _buildMobileQuickActionsBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final actions =
        <({IconData icon, String label, bool primary, VoidCallback onTap})>[
          (
            icon: LucideIcons.plus,
            label: l10n.createProject.split(' ').first,
            primary: true,
            onTap: () => _showProjectDialog(context, ref),
          ),
          (
            icon: LucideIcons.folder_open,
            label: l10n.open,
            primary: false,
            onTap: () => _importAndOpenProject(context, ref),
          ),
          (
            icon: LucideIcons.git_branch,
            label: 'Git',
            primary: false,
            onTap: () => context.push('/github'),
          ),
          (
            icon: LucideIcons.terminal,
            label: l10n.terminal,
            primary: false,
            onTap: () => context.push('/terminal'),
          ),
          (
            icon: LucideIcons.blocks,
            label: l10n.moreTooltip,
            primary: false,
            onTap: () => _showDeveloperToolsSheet(context),
          ),
        ];
    return Row(
      children: [
        for (final a in actions)
          Expanded(
            child: InkWell(
              onTap: a.onTap,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: a.primary
                            ? scheme.primary
                            : scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: a.primary
                              ? scheme.primary
                              : scheme.outlineVariant,
                        ),
                      ),
                      child: Icon(
                        a.icon,
                        color: a.primary
                            ? scheme.onPrimary
                            : scheme.onSurface.withValues(alpha: 0.85),
                        size: 19,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      a.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface.withValues(alpha: 0.88),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCompactSystemMonitorChip(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) => HomeTelemetryWidget(
        stats: ref.watch(systemStatsProvider),
        mode: HomeTelemetryMode.inline,
      ),
    );
  }

  Widget _buildProjectCard(
    BuildContext context,
    WidgetRef ref,
    Project project,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: Key(project.id),
      direction: DismissDirection.endToStart,
      background: Container(
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(LucideIcons.trash_2, color: scheme.error),
      ),
      confirmDismiss: (_) => _confirmDelete(context, ref, project),
      child: HomeProjectCard(
        project: project,
        compact: true,
        isExporting: _exportingProjectIds.contains(project.id),
        onOpen: () => _openProject(project),
        onRun: () => _runProjectInTerminal(project),
        onExportSd: () => _exportSingleProjectToSdCard(project),
        onShowActions: () => _showProjectActions(context, ref, project),
      ),
    );
  }

  /// Показывает меню действий для проекта (долгое нажатие).
  void _showProjectActions(
    BuildContext context,
    WidgetRef ref,
    Project project,
  ) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 540,
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.9,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHigh,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Container(
                  width: 32,
                  height: 4,
                  decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.12,
                      ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                // Project title
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: project.color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: project.color.withValues(alpha: 0.3),
                        ),
                      ),
                      child: project.appIconPath != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.file(
                                File(project.appIconPath!),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Icon(
                                      project.icon,
                                      color: project.color,
                                      size: 22,
                                    ),
                              ),
                            )
                            : Icon(
                                project.icon,
                                color: project.color,
                                size: 22,
                              ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            project.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                project.type.name.toUpperCase(),
                                style: GoogleFonts.inter(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontSize: 11,
                                ),
                              ),
                              if (project.platforms != null &&
                                  project.platforms!.isNotEmpty) ...[
                                const SizedBox(width: 6),
                                Text(
                                  '•',
                                  style: GoogleFonts.inter(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    project.platforms!.join(', ').toUpperCase(),
                                    style: GoogleFonts.inter(
                                      color: theme.colorScheme.onSurfaceVariant,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            project.path,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.jetBrainsMono(
                              color: theme.colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.55),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Divider(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                  height: 1,
                ),
                const SizedBox(height: 12),

                // Action: Open
                _buildActionTile(
                  icon: LucideIcons.folder_open,
                  label: AppLocalizations.of(context)!.open,
                  color: theme.colorScheme.primary,
                  onTap: () async {
                    Navigator.pop(ctx);
                    await ref
                        .read(workspaceProvider.notifier)
                        .setWorkspace(project.path);
                    if (context.mounted) context.go('/editor');
                  },
                ),

                if (PlatformUtils.isDesktop)
                  _buildActionTile(
                    icon: LucideIcons.external_link,
                      label: AppLocalizations.of(
                        context,
                      )!.showInFileManagerLabel,
                    sublabel: project.path,
                    color: const Color(0xFF0891B2),
                    onTap: () {
                      Navigator.pop(ctx);
                      PlatformUtils.openInFileManager(project.path);
                    },
                  ),

                // Action: Fix Android Build (only for Flutter)
                if (project.type == ProjectType.flutter) ...[
                  _buildActionTile(
                    icon: LucideIcons.wrench,
                    label: AppLocalizations.of(context)!.fixAndroidBuild,
                      sublabel: AppLocalizations.of(
                        context,
                      )!.patchAndroidBuildDescription,
                    color: Colors.orangeAccent,
                    onTap: () async {
                      Navigator.pop(ctx);
                      // Patch build files via Dart
                      await ref
                          .read(projectServiceProvider.notifier)
                          .patchExistingProject(project);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                AppLocalizations.of(
                                  context,
                                )!.apkBuildFixed(project.name),
                              style: GoogleFonts.inter(),
                            ),
                            backgroundColor: const Color(0xFF10B981),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        );
                      }
                    },
                  ),

                  // Action: Build APK
                  _buildActionTile(
                    icon: LucideIcons.package,
                    label: AppLocalizations.of(context)!.buildApk,
                      sublabel: AppLocalizations.of(
                        context,
                      )!.buildApkDescription,
                    color: Colors.tealAccent,
                    onTap: () {
                      Navigator.pop(ctx);
                      ref
                          .read(projectServiceProvider.notifier)
                          .buildProject(project);
                      context.push('/terminal');
                    },
                  ),
                ],

                // Action: Settings/Rename
                _buildActionTile(
                  icon: LucideIcons.settings_2,
                  label: AppLocalizations.of(context)!.settings,
                  color: theme.colorScheme.onSurfaceVariant,
                  onTap: () {
                    Navigator.pop(ctx);
                    _showProjectDialog(context, ref, project: project);
                  },
                ),

                // Action: Delete
                _buildActionTile(
                  icon: LucideIcons.trash_2,
                  label: AppLocalizations.of(context)!.delete,
                  color: Colors.redAccent,
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _confirmDelete(context, ref, project);
                  },
                ),
              ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String label,
    String? sublabel,
    required Color color,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  if (sublabel != null)
                    Text(
                      sublabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Project project,
  ) {
    final theme = Theme.of(context);
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppLocalizations.of(context)!.confirmDeleteTitle(project.name),
          style: GoogleFonts.inter(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          AppLocalizations.of(context)!.confirmDeleteMessage,
          style: GoogleFonts.inter(color: theme.colorScheme.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () {
              ref
                  .read(projectServiceProvider.notifier)
                  .removeProject(project.id, deleteFiles: false);
              Navigator.pop(ctx, true);
            },
            child: Text(AppLocalizations.of(context)!.deleteFromListOnly),
          ),
          ElevatedButton(
            onPressed: () {
              ref
                  .read(projectServiceProvider.notifier)
                  .removeProject(project.id, deleteFiles: true);
              Navigator.pop(ctx, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent.withValues(alpha: 0.2),
              foregroundColor: Colors.redAccent,
            ),
            child: Text(AppLocalizations.of(context)!.deleteFromDisk),
          ),
        ],
      ),
    );
  }

  static final _nonPkgCharRe = RegExp(r"[^a-z0-9_]+");
  static final _multiUnderscoreRe = RegExp(r"_+");
  static final _trimUnderscoreRe = RegExp(r"^_+|_+$");
  static final _startsWithDigitRe = RegExp(r"^[0-9]");
  static final _nonOrgCharRe = RegExp(r"[^a-z0-9._]");
  static final _trimDotRe = RegExp(r"^\.+|\.+$");

  String _sanitizePackageSegment(String raw) {
    var s = raw
        .trim()
        .toLowerCase()
        .replaceAll(_nonPkgCharRe, "_")
        .replaceAll(_multiUnderscoreRe, "_")
        .replaceAll(_trimUnderscoreRe, "");
    if (s.isEmpty) return "app";
    if (_startsWithDigitRe.hasMatch(s)) s = "app_$s";
    return s;
  }

  void _showProjectDialog(
    BuildContext context,
    WidgetRef ref, {
    Project? project,
  }) async {
    final isEdit = project != null;
    final nameCtrl = TextEditingController(text: project?.name ?? "");
    final orgCtrl = TextEditingController(text: "com.example");
    final initialPkg = (project != null)
        ? "${orgCtrl.text}.${_sanitizePackageSegment(project.name)}"
        : "com.example.app";
    final packageCtrl = TextEditingController(text: initialPkg);
    final locationCtrl = TextEditingController(
      text: project != null
          ? p.dirname(project.path)
          : PlatformUtils.defaultDesktopProjectsDir,
    );
    ProjectType selectedType = project?.type ?? ProjectType.flutter;
    String selectedCompileSdk =
        (project?.sdkVersion != null &&
            int.tryParse(project!.sdkVersion!) != null)
        ? project.sdkVersion!
        : "35";
    String selectedMinSdk = "24";
    const availablePlatforms = [
      "android",
      "ios",
      "web",
      "windows",
      "macos",
      "linux",
    ];
    final List<String> selectedPlatforms = List<String>.from(
      (project?.platforms != null && project!.platforms!.isNotEmpty)
          ? project.platforms!
          : const ["android"],
    );
    bool packageEditedManually = false;
    bool isCreating = false;
    String? creationError;

    void syncPackageFromNameAndOrg() {
      if (packageEditedManually) return;
      final org = orgCtrl.text
          .trim()
          .toLowerCase()
          .replaceAll(_nonOrgCharRe, "")
          .replaceAll(_trimDotRe, "");
      final baseOrg = org.isEmpty ? "com.example" : org;
      final seg = _sanitizePackageSegment(nameCtrl.text);
      packageCtrl.text = "$baseOrg.$seg";
    }

    final dialogL10n = AppLocalizations.of(context)!;
    final projectTemplates = [
      (
        type: ProjectType.flutter,
        title: "Flutter App",
        subtitle: dialogL10n.tplFlutterSubtitle,
        icon: LucideIcons.smartphone,
        color: const Color(0xFF38BDF8),
        badge: "Flutter",
      ),
      (
        type: ProjectType.androidKotlin,
        title: "Android (Kotlin)",
        subtitle: dialogL10n.tplAndroidKotlinSubtitle,
        icon: LucideIcons.layers,
        color: const Color(0xFF7F52FF),
        badge: "Kotlin",
      ),
      (
        type: ProjectType.androidJava,
        title: "Android (Java)",
        subtitle: dialogL10n.tplAndroidJavaSubtitle,
        icon: LucideIcons.coffee,
        color: const Color(0xFFF89820),
        badge: "Java",
      ),
      (
        type: ProjectType.web,
        title: "Web / Frontend",
        subtitle: "HTML5, CSS3, JavaScript / Vite",
        icon: LucideIcons.globe,
        color: const Color(0xFF00D8FF),
        badge: "Web",
      ),
      (
        type: ProjectType.nodejs,
        title: "Node.js Backend",
        subtitle: dialogL10n.tplNodeSubtitle,
        icon: LucideIcons.server,
        color: const Color(0xFF68A063),
        badge: "Node",
      ),
      (
        type: ProjectType.python,
        title: "Python Project",
        subtitle: dialogL10n.tplPythonSubtitle,
        icon: LucideIcons.terminal,
        color: const Color(0xFFFFD43B),
        badge: "Python",
      ),
      (
        type: ProjectType.rust,
        title: "Rust Binary",
        subtitle: dialogL10n.tplRustSubtitle,
        icon: LucideIcons.cpu,
        color: const Color(0xFFDEA584),
        badge: "Rust",
      ),
    ];

    Widget buildForm(
      BuildContext ctx,
      StateSetter setState, {
      required bool isWide,
    }) {
      final theme = Theme.of(ctx);
      final l10n = AppLocalizations.of(ctx)!;
      final isMobileTemplate =
          selectedType == ProjectType.flutter ||
          selectedType == ProjectType.androidKotlin ||
          selectedType == ProjectType.androidJava;
      final isNativeAndroid =
          selectedType == ProjectType.androidKotlin ||
          selectedType == ProjectType.androidJava;

      InputDecoration fieldDeco(String hint, {Widget? prefixIcon}) =>
          InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              fontSize: 13.5,
            ),
            prefixIcon: prefixIcon,
            filled: true,
            fillColor: theme.colorScheme.onSurface.withValues(alpha: 0.045),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: theme.colorScheme.primary,
                width: 1.5,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            isDense: true,
          );

      Widget sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Text(
          text,
          style: GoogleFonts.inter(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
          ),
        ),
      );

      Future<void> handleSubmit() async {
        final rawName = nameCtrl.text.trim();
        if (rawName.isEmpty) {
          setState(() => creationError = l10n.enterProjectNameError);
          return;
        }
        setState(() {
          isCreating = true;
          creationError = null;
        });
        try {
          if (isEdit) {
            await ref
                .read(projectServiceProvider.notifier)
                .saveProject(
                  Project(
                    id: project.id,
                    name: rawName,
                    path: project.path,
                    type: project.type,
                    lastOpened: project.lastOpened,
                    isInternal: project.isInternal,
                    platforms: project.platforms,
                    sdkVersion: project.sdkVersion,
                  ),
                );
          } else {
            final newProj = await ref
                .read(projectServiceProvider.notifier)
                .createProject(
                  name: rawName,
                  path: PlatformUtils.isDesktop ? locationCtrl.text.trim() : "",
                  type: selectedType,
                  platforms: selectedType == ProjectType.flutter
                      ? selectedPlatforms
                      : null,
                  sdkVersion: isMobileTemplate ? selectedCompileSdk : null,
                  packageName: isMobileTemplate
                      ? packageCtrl.text.trim()
                      : null,
                  minSdk: isNativeAndroid ? selectedMinSdk : null,
                );
            await ref
                .read(workspaceProvider.notifier)
                .setWorkspace(newProj.path);
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) context.go("/editor");
            return;
          }
          if (ctx.mounted) Navigator.pop(ctx);
        } catch (e) {
          if (ctx.mounted) {
            setState(() {
              isCreating = false;
              creationError = e.toString();
            });
          }
        }
      }

      final templateColumn = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionLabel(l10n.projectTypeSection),
          ...projectTemplates.map((t) {
            final isSel = selectedType == t.type;
            return InkWell(
              onTap: isEdit
                  ? null
                  : () => setState(() => selectedType = t.type),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                margin: const EdgeInsets.only(bottom: 7),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSel
                      ? theme.colorScheme.primary.withValues(alpha: 0.12)
                      : theme.colorScheme.onSurface.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSel
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant.withValues(
                            alpha: 0.25,
                          ),
                    width: isSel ? 1.4 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: t.color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(t.icon, size: 17, color: t.color),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  t.title,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    color: theme.colorScheme.onSurface,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: t.color.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  t.badge,
                                  style: GoogleFonts.inter(
                                    color: t.color,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            t.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      isSel ? LucideIcons.circle_check : LucideIcons.circle,
                      size: 17,
                      color: isSel
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant.withValues(
                              alpha: 0.35,
                            ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      );

      final paramsColumn = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionLabel(l10n.projectNameSection),
          TextField(
            controller: nameCtrl,
            autofocus: !isEdit,
            onChanged: (_) {
              syncPackageFromNameAndOrg();
              setState(() => creationError = null);
            },
            style: GoogleFonts.inter(
              color: theme.colorScheme.onSurface,
              fontSize: 14.5,
            ),
            decoration: fieldDeco(
              l10n.projectName,
              prefixIcon: Icon(
                LucideIcons.folder_plus,
                size: 17,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          if (!isEdit && PlatformUtils.isDesktop) ...[
            const SizedBox(height: 14),
            sectionLabel(l10n.projectLocationSection),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: locationCtrl,
                    onChanged: (_) => setState(() {}),
                    style: GoogleFonts.jetBrainsMono(
                      color: theme.colorScheme.onSurface,
                      fontSize: 12,
                    ),
                    decoration: fieldDeco(
                      PlatformUtils.defaultDesktopProjectsDir,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: l10n.chooseFolderTooltip,
                  onPressed: () async {
                    final picked = await FilePicker.getDirectoryPath(
                      initialDirectory: locationCtrl.text.trim(),
                    );
                    if (picked != null) {
                      setState(() => locationCtrl.text = picked);
                    }
                  },
                  icon: const Icon(LucideIcons.folder_open, size: 17),
                ),
              ],
            ),
          ],
          if (!isEdit && isMobileTemplate) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      sectionLabel(l10n.domainOrgSection),
                      TextField(
                        controller: orgCtrl,
                        onChanged: (_) {
                          syncPackageFromNameAndOrg();
                          setState(() {});
                        },
                        style: GoogleFonts.jetBrainsMono(
                          color: theme.colorScheme.onSurface,
                          fontSize: 12.5,
                        ),
                        decoration: fieldDeco("com.example"),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      sectionLabel("APPLICATION ID / PACKAGE"),
                      TextField(
                        controller: packageCtrl,
                        onChanged: (_) {
                          packageEditedManually = true;
                          setState(() {});
                        },
                        style: GoogleFonts.jetBrainsMono(
                          color: theme.colorScheme.onSurface,
                          fontSize: 12.5,
                        ),
                        decoration: fieldDeco("com.example.app"),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      sectionLabel("COMPILE SDK"),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: ["34", "35", "36"].map((sdk) {
                          final sel = selectedCompileSdk == sdk;
                          return ChoiceChip(
                            label: Text(
                              "API $sdk",
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            selected: sel,
                            onSelected: (_) =>
                                setState(() => selectedCompileSdk = sdk),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                if (isNativeAndroid) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        sectionLabel("MIN SDK"),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: ["21", "24", "26"].map((sdk) {
                            final sel = selectedMinSdk == sdk;
                            return ChoiceChip(
                              label: Text(
                                "API $sdk",
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              selected: sel,
                              onSelected: (_) =>
                                  setState(() => selectedMinSdk = sdk),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (!isEdit && selectedType == ProjectType.flutter) ...[
            const SizedBox(height: 14),
            sectionLabel(l10n.targetPlatformsSection),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: availablePlatforms.map((plat) {
                final isSel = selectedPlatforms.contains(plat);
                return FilterChip(
                  label: Text(
                    plat.toUpperCase(),
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: isSel,
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        if (!selectedPlatforms.contains(plat))
                          selectedPlatforms.add(plat);
                      } else if (selectedPlatforms.length > 1) {
                        selectedPlatforms.remove(plat);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
          if (creationError != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.redAccent.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                creationError!,
                style: GoogleFonts.inter(color: Colors.redAccent, fontSize: 12),
              ),
            ),
          ],
        ],
      );

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isEdit ? l10n.projectSettings : l10n.createProject,
                  style: GoogleFonts.inter(
                    fontSize: isWide ? 20 : 18,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.x),
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: paramsColumn),
                const SizedBox(width: 24),
                Expanded(flex: 5, child: templateColumn),
              ],
            )
          else ...[
            paramsColumn,
            if (!isEdit) ...[const SizedBox(height: 18), templateColumn],
          ],
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: isCreating ? null : () => Navigator.pop(ctx),
                child: Text(l10n.cancel),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: isCreating ? null : handleSubmit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: isCreating
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      )
                    : Text(
                        isEdit ? l10n.saveAction : l10n.createProject,
                        style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          ),
        ],
      );
    }

    final isWide = MediaQuery.sizeOf(context).width >= 720;
    final theme = Theme.of(context);
    try {
      if (isWide) {
        await showDialog(
          context: context,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setState) => Dialog(
              backgroundColor: theme.colorScheme.surfaceContainerHigh,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 820),
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                  child: buildForm(ctx, setState, isWide: true),
                ),
              ),
            ),
          ),
        );
      } else {
        await showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: theme.colorScheme.surfaceContainerHigh,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setState) => Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                child: buildForm(ctx, setState, isWide: false),
              ),
            ),
          ),
        );
      }
    } finally {
      nameCtrl.dispose();
      orgCtrl.dispose();
      packageCtrl.dispose();
      locationCtrl.dispose();
    }
  }
}

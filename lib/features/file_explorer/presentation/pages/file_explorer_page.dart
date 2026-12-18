import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/features/file_explorer/presentation/notifiers/file_explorer_notifier.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/core/theme/conduit_palette.dart';
import 'package:quantum_ide/features/terminal/conduit/conduit_appearance_sheet.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/features/file_explorer/domain/file_node.dart';
import 'package:quantum_ide/core/utils/file_icon_helper.dart';
import 'package:open_filex/open_filex.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/file_tree_node.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/features/git/presentation/notifiers/git_notifier.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:quantum_ide/features/file_explorer/presentation/pages/file_preview_page.dart';

class FileExplorerPage extends ConsumerStatefulWidget {
  const FileExplorerPage({super.key});

  @override
  ConsumerState<FileExplorerPage> createState() => _FileExplorerPageState();
}

class _FileExplorerPageState extends ConsumerState<FileExplorerPage> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _breadcrumbScrollController = ScrollController();
  String _searchQuery = '';
  String? _selectedPreviewPath;
  
  bool _isSelectMode = false;
  final Set<String> _selectedPaths = {};
  bool _isDraggingOver = false;

  @override
  void dispose() {
    _searchController.dispose();
    _breadcrumbScrollController.dispose();
    super.dispose();
  }

  double _horizontalPaddingForWidth(double width) {
    if (width >= 1024) return 20.0;
    if (width >= 600) return 16.0;
    return 12.0;
  }

  @override
  Widget build(BuildContext context) {
    final explorerState = ref.watch(fileExplorerProvider);
    final notifier = ref.read(fileExplorerProvider.notifier);
    final workspaceRoot = ref.watch(workspaceProvider).currentPath;
    final isRoot = explorerState.currentPath == workspaceRoot || explorerState.currentPath.isEmpty;

    final settings = ref.watch(settingsProvider);
    final palette = settings.syncAppWithTerminalPalette
        ? resolveConduitPalette(settings.terminalTheme)
        : null;
    final bgColor = palette?.canvas ?? Theme.of(context).scaffoldBackgroundColor;
    final panelColor = palette?.panel ?? const Color(0xFF10131B);
    final accentColor = palette?.accent ?? Theme.of(context).colorScheme.primary;
    final borderColor = palette?.border ?? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06);

    return DropTarget(
      onDragEntered: (details) {
        setState(() {
          _isDraggingOver = true;
        });
      },
      onDragExited: (details) {
        setState(() {
          _isDraggingOver = false;
        });
      },
      onDragDone: (details) async {
        // Capture context-dependent objects BEFORE any async gaps
        final l10n = AppLocalizations.of(context)!;
        final messenger = ScaffoldMessenger.of(context);
        final explorerNotifier = ref.read(fileExplorerProvider.notifier);
        setState(() {
          _isDraggingOver = false;
        });
        final currentPath = ref.read(fileExplorerProvider).currentPath;
        if (currentPath.isEmpty) return;

        for (final file in details.files) {
          try {
            final fileType = FileSystemEntity.typeSync(file.path);
            if (fileType == FileSystemEntityType.directory) {
              final srcDir = Directory(file.path);
              final destDir = Directory(p.join(currentPath, p.basename(file.path)));
              await _copyDirectory(srcDir, destDir);
            } else if (fileType == FileSystemEntityType.file) {
              final srcFile = File(file.path);
              final destFile = File(p.join(currentPath, p.basename(file.path)));
              await destFile.create(recursive: true);
              await srcFile.copy(destFile.path);
            }
          } catch (e) {
            // messenger was captured before async so it's safe to use
            messenger.showSnackBar(
              SnackBar(content: Text(l10n.importError(e.toString()))),
            );
          }
        }

        if (!context.mounted) return;
        explorerNotifier.scanDirectory(currentPath);
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.filesImportedSuccessfully)),
        );
      },
      child: Stack(
        children: [
          PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, result) async {
              if (didPop) return;
              if (_isSelectMode) {
                setState(() {
                  _isSelectMode = false;
                  _selectedPaths.clear();
                });
              } else if (!isRoot) {
                notifier.goUp();
              } else {
                await ref.read(workspaceProvider.notifier).closeWorkspace();
                if (context.mounted) {
                  context.go('/');
                }
              }
            },
            child: Scaffold(
              backgroundColor: bgColor,
              body: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 768;
                  final hPad = _horizontalPaddingForWidth(constraints.maxWidth);
                  final explorerBody = _buildExplorerBody(
                    context,
                    ref,
                    explorerState,
                    notifier,
                    workspaceRoot,
                    horizontalPadding: hPad,
                    bgColor: bgColor,
                    accentColor: accentColor,
                    borderColor: borderColor,
                  );
                  if (isWide) {
                    return Row(
                      children: [
                        SizedBox(
                          width: (constraints.maxWidth * 0.4).clamp(360.0, 500.0),
                          child: explorerBody,
                        ),
                        VerticalDivider(width: 1, color: borderColor),
                        Expanded(
                          child: _selectedPreviewPath != null
                              ? _buildPreviewPane(
                                  context,
                                  ref,
                                  _selectedPreviewPath!,
                                  bgColor: bgColor,
                                  panelColor: panelColor,
                                  accentColor: accentColor,
                                  borderColor: borderColor,
                                )
                              : _buildEmptyPreviewPane(context),
                        ),
                      ],
                    );
                  }
                  return explorerBody;
                },
              ),
              floatingActionButton: _buildFAB(
                context,
                ref,
                accentColor: accentColor,
                panelColor: panelColor,
              ),
            ),
          ),
          if (_isDraggingOver)
            Container(
              color: accentColor.withValues(alpha: 0.15),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: panelColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: accentColor, width: 2),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.cloud_upload, size: 48, color: accentColor),
                      const SizedBox(height: 16),
                      Text(
                        AppLocalizations.of(context)!.dragFilesHereToImport,
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildExplorerBody(
    BuildContext context,
    WidgetRef ref,
    FileExplorerState explorerState,
    FileExplorerNotifier notifier,
    String? workspaceRoot, {
    required double horizontalPadding,
    required Color bgColor,
    required Color accentColor,
    required Color borderColor,
  }) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.02, 0.0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: CustomScrollView(
        key: ValueKey(explorerState.currentPath),
        slivers: [
          _isSelectMode
              ? explorerState.files.when(
                  data: (nodes) => _buildSelectionAppBar(context, ref, nodes, accentColor: accentColor),
                  loading: () => _buildSelectionAppBar(context, ref, [], accentColor: accentColor),
                  error: (err, stack) => _buildSelectionAppBar(context, ref, [], accentColor: accentColor),
                )
              : _buildSliverAppBar(
                  context,
                  ref,
                  explorerState,
                  workspaceRoot,
                  bgColor: bgColor,
                  accentColor: accentColor,
                ),
          if (!_isSelectMode)
            SliverToBoxAdapter(
              child: _buildBreadcrumbs(
                context,
                explorerState.currentPath,
                workspaceRoot,
                horizontalPadding: horizontalPadding,
                accentColor: accentColor,
                borderColor: borderColor,
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(horizontalPadding, 8, horizontalPadding, 10),
              child: _buildSearchBar(),
            ),
          ),
          explorerState.files.when(
            data: (nodes) => SliverToBoxAdapter(
              child: _buildStatsPanel(
                nodes,
                horizontalPadding: horizontalPadding,
                borderColor: borderColor,
              ),
            ),
            loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
            error: (err, stack) => const SliverToBoxAdapter(child: SizedBox.shrink()),
          ),
          explorerState.files.when(
            data: (nodes) {
              final filteredNodes = nodes
                  .where((n) => n.name.toLowerCase().contains(_searchQuery.toLowerCase()))
                  .toList();

              if (filteredNodes.isEmpty) {
                return SliverFillRemaining(
                  child: Center(
                    child: Text(
                      AppLocalizations.of(context)!.noFilesFound,
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24)),
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildFileItem(
                      context,
                      ref,
                      filteredNodes[index],
                      accentColor: accentColor,
                    ),
                    childCount: filteredNodes.length,
                  ),
                ),
              );
            },
            loading: () => SliverFillRemaining(
              child: Center(child: CircularProgressIndicator(color: accentColor)),
            ),
            error: (err, stack) => SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(LucideIcons.circle_alert, size: 48, color: Colors.redAccent),
                    const SizedBox(height: 16),
                    Text(
                      AppLocalizations.of(context)!.errorOccurred(err.toString()),
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38)),
                    ),
                    TextButton(
                      onPressed: () => notifier.scanDirectory(explorerState.currentPath),
                      child: Text(
                        AppLocalizations.of(context)!.retry,
                        style: TextStyle(color: accentColor),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
      ),
    );
  }

  Widget _buildEmptyPreviewPane(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.02),
              border: Border.all(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06)),
            ),
            child: Icon(LucideIcons.file_text, size: 48, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24)),
          ),
          const SizedBox(height: 16),
          Text(
            'Select a file to inspect',
            style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38)),
          ),
          const SizedBox(height: 6),
          Text(
            'Preview images, code, and file details',
            style: GoogleFonts.inter(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24)),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewPane(
    BuildContext context,
    WidgetRef ref,
    String filePath, {
    required Color bgColor,
    required Color panelColor,
    required Color accentColor,
    required Color borderColor,
  }) {
    final file = File(filePath);
    final exists = file.existsSync();
    final fileName = p.basename(filePath);
    final ext = p.extension(filePath).toLowerCase();
    final isImg = ext == '.png' || ext == '.jpg' || ext == '.jpeg' || ext == '.gif' || ext == '.webp' || ext == '.bmp';
    final iconInfo = FileIconHelper.getIconInfo(fileName, false);

    return Container(
      color: bgColor,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: panelColor,
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Row(
              children: [
                Icon(iconInfo.icon, size: 18, color: iconInfo.color),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fileName,
                        style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13.5, color: Theme.of(context).colorScheme.onSurface),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        filePath,
                        style: GoogleFonts.inter(fontSize: 10, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    await ref.read(editorProvider.notifier).openFile(filePath);
                    if (context.mounted) context.push('/editor');
                  },
                  icon: const Icon(LucideIcons.pencil, size: 14),
                  label: Text(AppLocalizations.of(context)!.scrOpenInEditore7f612, style: TextStyle(fontSize: 12)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(LucideIcons.x, size: 16, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38)),
                  tooltip: AppLocalizations.of(context)!.scrClosePreviewed326d,
                  onPressed: () => setState(() => _selectedPreviewPath = null),
                ),
              ],
            ),
          ),
          Expanded(
            child: !exists
                ? Center(child: Text(AppLocalizations.of(context)!.scrFileDoesNotExist45372e, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38))))
                : isImg
                    ? Center(
                        child: SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Image.file(
                              file,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) => Icon(LucideIcons.image_off, size: 48, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24)),
                            ),
                          ),
                        ),
                      )
                    : FutureBuilder<String>(
                        future: () async {
                          try {
                            final length = await file.length();
                            if (length > 100 * 1024) {
                              final bytes = await file.openRead(0, 100 * 1024).first;
                              return '${String.fromCharCodes(bytes)}\n\n--- [Preview truncated, file size > 100KB] ---';
                            }
                            return await file.readAsString();
                          } catch (e) {
                            return 'Binary file or unsupported encoding';
                          }
                        }(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return Center(child: CircularProgressIndicator(color: accentColor));
                          }
                          final content = snapshot.data ?? '';
                          return Container(
                            width: double.infinity,
                            color: bgColor,
                            padding: const EdgeInsets.all(16),
                            child: SingleChildScrollView(
                              child: SelectableText(
                                content,
                                style: GoogleFonts.jetBrainsMono(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7), height: 1.4),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(
    BuildContext context,
    WidgetRef ref,
    FileExplorerState state,
    String? root, {
    required Color bgColor,
    required Color accentColor,
  }) {
    final pathSegments = state.currentPath.replaceFirst(root ?? '', '').split('/').where((s) => s.isNotEmpty).toList();
    final isRoot = state.currentPath == root || state.currentPath.isEmpty;

    return SliverAppBar(
      expandedHeight: 52,
      pinned: true,
      backgroundColor: bgColor,
      elevation: 0,
      leading: IconButton(
        icon: Icon(isRoot ? LucideIcons.arrow_left : LucideIcons.chevron_left, color: Theme.of(context).colorScheme.onSurface),
        onPressed: () async {
          if (isRoot) {
            await ref.read(workspaceProvider.notifier).closeWorkspace();
            if (context.mounted) {
              context.go('/');
            }
          } else {
            ref.read(fileExplorerProvider.notifier).goUp();
          }
        },
      ),
      flexibleSpace: FlexibleSpaceBar(
        centerTitle: false,
        titlePadding: const EdgeInsets.only(left: 48, right: 132, bottom: 10),
        title: Text(
          isRoot ? AppLocalizations.of(context)!.explorer : (pathSegments.isEmpty ? 'Root' : pathSegments.last),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.onSurface),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accentColor.withValues(alpha: 0.1),
                bgColor,
              ],
            ),
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(LucideIcons.refresh_cw, size: 18, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
          tooltip: AppLocalizations.of(context)!.refresh,
          onPressed: () => ref.read(fileExplorerProvider.notifier).scanDirectory(state.currentPath),
        ),
        PopupMenuButton<FileSortMode>(
          icon: Icon(LucideIcons.arrow_up_down, size: 18, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
          tooltip: AppLocalizations.of(context)!.scrSortFiles0251b8,
          onSelected: (mode) {
            ref.read(fileSortModeProvider.notifier).state = mode;
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: FileSortMode.name,
              child: Row(
                children: [
                  Icon(LucideIcons.file_text, size: 16, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                  const SizedBox(width: 8),
                  Text(AppLocalizations.of(context)!.sortByName),
                ],
              ),
            ),
            PopupMenuItem(
              value: FileSortMode.size,
              child: Row(
                children: [
                  Icon(LucideIcons.database, size: 16, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                  const SizedBox(width: 8),
                  Text(AppLocalizations.of(context)!.sortBySize),
                ],
              ),
            ),
            PopupMenuItem(
              value: FileSortMode.date,
              child: Row(
                children: [
                  Icon(LucideIcons.calendar, size: 16, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                  const SizedBox(width: 8),
                  Text(AppLocalizations.of(context)!.sortByDate),
                ],
              ),
            ),
          ],
        ),
        IconButton(
          icon: const Icon(LucideIcons.log_out, size: 18, color: Colors.redAccent),
          tooltip: AppLocalizations.of(context)!.closeProject,
          onPressed: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                title: Text(
                  AppLocalizations.of(context)!.closeProject,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold),
                ),
                content: Text(
                  AppLocalizations.of(context)!.closeProjectConfirm,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(
                      AppLocalizations.of(context)!.cancel,
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38)),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text(
                      'OK',
                      style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            );
            if (confirm == true) {
              await ref.read(workspaceProvider.notifier).closeWorkspace();
              if (context.mounted) {
                context.go('/');
              }
            }
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildSelectionAppBar(
    BuildContext context,
    WidgetRef ref,
    List<FileNode> allNodes, {
    required Color accentColor,
  }) {
    return SliverAppBar(
      pinned: true,
      backgroundColor: const Color(0xFF1E2130),
      elevation: 4,
      leading: IconButton(
        icon: Icon(LucideIcons.x, color: Theme.of(context).colorScheme.onSurface),
        onPressed: () {
          setState(() {
            _isSelectMode = false;
            _selectedPaths.clear();
          });
        },
      ),
      title: Text(
        AppLocalizations.of(context)!.selectedCount(_selectedPaths.length),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: Theme.of(context).colorScheme.onSurface),
      ),
      actions: [
        IconButton(
          icon: Icon(LucideIcons.check, size: 18, color: accentColor),
          tooltip: AppLocalizations.of(context)!.selectAllTooltip,
          onPressed: () {
            setState(() {
              if (_selectedPaths.length == allNodes.length) {
                _selectedPaths.clear();
                _isSelectMode = false;
              } else {
                _selectedPaths.addAll(allNodes.map((n) => n.path));
              }
            });
          },
        ),
        IconButton(
          icon: Icon(LucideIcons.copy, size: 18, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
          tooltip: AppLocalizations.of(context)!.copyTooltip,
          onPressed: () {
            ref.read(fileClipboardProvider.notifier).state = ClipboardData(
              paths: _selectedPaths.toList(),
              isCut: false,
            );
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(AppLocalizations.of(context)!.copiedCount(_selectedPaths.length))),
            );
            setState(() {
              _isSelectMode = false;
              _selectedPaths.clear();
            });
          },
        ),
        IconButton(
          icon: Icon(LucideIcons.scissors, size: 18, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
          tooltip: AppLocalizations.of(context)!.cutTooltip,
          onPressed: () {
            ref.read(fileClipboardProvider.notifier).state = ClipboardData(
              paths: _selectedPaths.toList(),
              isCut: true,
            );
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(AppLocalizations.of(context)!.cutCount(_selectedPaths.length))),
            );
            setState(() {
              _isSelectMode = false;
              _selectedPaths.clear();
            });
          },
        ),
        IconButton(
          icon: const Icon(LucideIcons.file_archive, size: 18, color: Colors.amberAccent),
          tooltip: AppLocalizations.of(context)!.zipTooltip,
          onPressed: () => _showCompressDialog(context, ref, _selectedPaths.toList()),
        ),
        IconButton(
          icon: const Icon(LucideIcons.trash_2, size: 18, color: Colors.redAccent),
          tooltip: AppLocalizations.of(context)!.deleteTooltip,
          onPressed: () => _showBatchDeleteConfirm(context, ref, _selectedPaths.toList()),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildStatsPanel(
    List<FileNode> nodes, {
    required double horizontalPadding,
    required Color borderColor,
  }) {
    final folderCount = nodes.where((n) => n.isDirectory).length;
    final fileCount = nodes.where((n) => !n.isDirectory).length;
    final totalSizeBytes = nodes.where((n) => !n.isDirectory).fold<int>(0, (sum, n) => sum + n.size);

    final sizeStr = _formatSize(totalSizeBytes);

    final scheme = Theme.of(context).colorScheme;
    Widget statChip(IconData icon, String label, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.22), width: 0.6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: scheme.onSurface.withValues(alpha: 0.82),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.only(left: horizontalPadding, right: horizontalPadding, bottom: 10),
      child: Row(
        children: [
          statChip(
            LucideIcons.folder,
            AppLocalizations.of(context)!.foldersCount(folderCount),
            const Color(0xFFF59E0B),
          ),
          const SizedBox(width: 7),
          statChip(
            LucideIcons.file,
            AppLocalizations.of(context)!.filesCount(fileCount),
            const Color(0xFF38BDF8),
          ),
          const Spacer(),
          statChip(
            LucideIcons.hard_drive,
            sizeStr,
            const Color(0xFFA78BFA),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
          width: 0.8,
        ),
      ),
      alignment: Alignment.center,
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v),
        style: TextStyle(color: scheme.onSurface, fontSize: 13),
        decoration: InputDecoration(
          hintText: AppLocalizations.of(context)!.scrSearchInFolder463d56,
          hintStyle: TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: 0.6)),
          prefixIcon: Icon(LucideIcons.search, size: 15, color: scheme.onSurfaceVariant),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(LucideIcons.x, size: 14, color: scheme.onSurfaceVariant),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    );
  }

  ({Color color, String letter})? _gitStatusInfo(
    WidgetRef ref,
    String nodePath,
    bool isDirectory, {
    required bool watch,
  }) {
    final status = (watch ? ref.watch(gitProvider) : ref.read(gitProvider)).status;
    final currentWorkspace = ref.read(workspaceProvider).currentPath;
    if (status == null || currentWorkspace == null) return null;

    final rel = p.relative(nodePath, from: currentWorkspace);
    bool has(List<String> files) => isDirectory
        ? files.any((f) => f.startsWith('$rel/'))
        : files.contains(rel);

    if (has(status.modifiedFiles)) return (color: Colors.blueAccent, letter: 'M');
    if (has(status.stagedFiles)) return (color: Colors.greenAccent, letter: 'A');
    if (has(status.untrackedFiles)) return (color: Colors.orangeAccent, letter: 'U');
    return null;
  }

  Widget _buildGitBadge(Color color, WidgetRef ref, String nodePath, bool isDirectory) {
    final letter = _gitStatusInfo(ref, nodePath, isDirectory, watch: false)?.letter;
    if (letter == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(right: 4.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 1.0),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color.withValues(alpha: 0.25), width: 0.5),
        ),
        child: Text(
          letter,
          style: TextStyle(
            color: color,
            fontSize: 8.5,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildFileItem(
    BuildContext context,
    WidgetRef ref,
    FileNode node, {
    Color? accentColor,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final effectiveAccent = accentColor ?? scheme.primary;
    final iconInfo = FileIconHelper.getIconInfo(node.name, node.isDirectory);
    final isSelected = _selectedPaths.contains(node.path);
    final isPreviewActive = _selectedPreviewPath == node.path;
    final gitInfo = _gitStatusInfo(ref, node.path, node.isDirectory, watch: true);
    final gitColor = gitInfo?.color;

    return GestureDetector(
      onSecondaryTap: () {
        if (!_isSelectMode) {
          _showItemContextMenu(context, ref, node);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? effectiveAccent.withValues(alpha: 0.14)
              : (isPreviewActive
                    ? effectiveAccent.withValues(alpha: 0.11)
                    : scheme.surfaceContainerHigh.withValues(alpha: 0.42)),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: isSelected
                ? effectiveAccent.withValues(alpha: 0.45)
                : (isPreviewActive
                      ? effectiveAccent.withValues(alpha: 0.38)
                      : scheme.outlineVariant.withValues(alpha: 0.45)),
            width: isSelected || isPreviewActive ? 1.0 : 0.7,
          ),
        ),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconInfo.color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: iconInfo.color.withValues(alpha: 0.22),
                width: 0.6,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(
              iconInfo.icon,
              size: 17,
              color: iconInfo.color,
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  node.name,
                  style: GoogleFonts.inter(
                    color: gitColor ?? scheme.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (gitColor != null)
                _buildGitBadge(gitColor, ref, node.path, node.isDirectory),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 3.0),
            child: Row(
              children: [
                Text(
                  node.isDirectory ? 'Папка' : _getFileTypeLabel(node.name),
                  style: TextStyle(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (!node.isDirectory) ...[
                  const SizedBox(width: 5),
                  Text('·', style: TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: 0.45), fontSize: 10.5)),
                  const SizedBox(width: 5),
                  Text(
                    _formatSize(node.size),
                    style: TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: 0.7), fontSize: 10.5),
                  ),
                ],
                const SizedBox(width: 5),
                Text('·', style: TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: 0.45), fontSize: 10.5)),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    _formatDateTime(node.modified),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: 0.62), fontSize: 10.5),
                  ),
                ),
              ],
            ),
          ),
          trailing: _isSelectMode
              ? Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? effectiveAccent : scheme.onSurface.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                    color: isSelected ? effectiveAccent : Colors.transparent,
                  ),
                  child: isSelected
                      ? Icon(
                          LucideIcons.check,
                          size: 12,
                          color: ThemeData.estimateBrightnessForColor(effectiveAccent) == Brightness.dark
                              ? Colors.white
                              : const Color(0xFF0F172A),
                        )
                      : null,
                )
              : _buildItemActions(context, ref, node),
        onTap: () async {
          if (_isSelectMode) {
            setState(() {
              if (isSelected) {
                _selectedPaths.remove(node.path);
                if (_selectedPaths.isEmpty) {
                  _isSelectMode = false;
                }
              } else {
                _selectedPaths.add(node.path);
              }
            });
          } else {
            if (node.isDirectory) {
              ref.read(fileExplorerProvider.notifier).navigateTo(node.path);
            } else if (MediaQuery.sizeOf(context).width >= 768) {
              setState(() => _selectedPreviewPath = node.path);
            } else if (node.name.toLowerCase().endsWith('.apk')) {
               try {
                await OpenFilex.open(node.path);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error opening APK: $e')),
                  );
                }
              }
            } else {
              final ext = p.extension(node.path).toLowerCase();
              final isPreviewable = ext == '.md' || 
                  ext == '.png' || 
                  ext == '.jpg' || 
                  ext == '.jpeg' || 
                  ext == '.gif' || 
                  ext == '.webp';
              if (isPreviewable) {
                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FilePreviewPage(filePath: node.path),
                    ),
                  );
                }
              } else {
                await ref.read(editorProvider.notifier).openFile(node.path);
                if (context.mounted) context.push('/editor');
              }
            }
          }
        },
        onLongPress: () {
          if (!_isSelectMode) {
            setState(() {
              _isSelectMode = true;
              _selectedPaths.add(node.path);
            });
          }
        },
      ),
    ));
  }

  void _showItemContextMenu(BuildContext context, WidgetRef ref, FileNode node) {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              border: Border.all(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1)),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  leading: const Icon(LucideIcons.file_text, color: Colors.cyanAccent),
                  title: Text(
                    node.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface, fontSize: 14),
                  ),
                  subtitle: Text(
                    _formatSize(node.size),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38), fontSize: 11),
                  ),
                ),
                Divider(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1)),
                if (!node.isDirectory)
                  ListTile(
                    leading: const Icon(LucideIcons.code, color: Colors.cyanAccent, size: 18),
                    title: Text(AppLocalizations.of(context)!.scrOpenInEditore7f612, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 13)),
                    onTap: () async {
                      Navigator.pop(ctx);
                      await ref.read(editorProvider.notifier).openFile(node.path);
                      if (context.mounted) context.push('/editor');
                    },
                  ),
                ListTile(
                  leading: Icon(LucideIcons.pencil, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7), size: 18),
                  title: Text(l10n.rename, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 13)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showRenameDialog(context, ref, node);
                  },
                ),
                ListTile(
                  leading: const Icon(LucideIcons.trash_2, color: Colors.redAccent, size: 18),
                  title: Text(l10n.deleteTooltip, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showDeleteConfirm(context, ref, node);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItemActions(BuildContext context, WidgetRef ref, FileNode node) {
    final isZip = node.name.toLowerCase().endsWith('.zip');

    return SizedBox(
      width: 44,
      height: 44,
      child: PopupMenuButton<String>(
      icon: Icon(LucideIcons.ellipsis_vertical, size: 20, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38)),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      offset: const Offset(0, 44),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (value) async {
        if (value == 'rename') {
          _showRenameDialog(context, ref, node);
        } else if (value == 'delete') {
          _showDeleteConfirm(context, ref, node);
        } else if (value == 'extract') {
          _extractZip(context, ref, node.path);
        } else if (value == 'compress') {
          _showCompressDialog(context, ref, [node.path]);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'rename',
          child: Row(children: [Icon(LucideIcons.pencil, size: 14, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)), SizedBox(width: 12), Text('Rename', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)))]),
        ),
        if (isZip)
          PopupMenuItem(
            value: 'extract',
            child: Row(children: [Icon(LucideIcons.file_archive, size: 14, color: Colors.greenAccent), SizedBox(width: 12), Text(AppLocalizations.of(context)!.scrExtractZipe03f9b, style: TextStyle(color: Colors.greenAccent))]),
          ),
        if (!isZip)
          PopupMenuItem(
            value: 'compress',
            child: Row(children: [Icon(LucideIcons.file_archive, size: 14, color: Colors.amberAccent), SizedBox(width: 12), Text(AppLocalizations.of(context)!.scrCompressToZiped33ff, style: TextStyle(color: Colors.amberAccent))]),
          ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(children: [Icon(LucideIcons.trash_2, size: 14, color: Colors.redAccent), SizedBox(width: 12), Text('Delete', style: TextStyle(color: Colors.redAccent))]),
        ),
      ],
    ),
    );
  }

  Widget _buildFAB(
    BuildContext context,
    WidgetRef ref, {
    Color? accentColor,
    Color? panelColor,
  }) {
    final clipboard = ref.watch(fileClipboardProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (clipboard != null) ...[
          FloatingActionButton.extended(
            heroTag: 'paste_files',
            backgroundColor: Colors.greenAccent,
            foregroundColor: Colors.black,
            onPressed: () => _handlePaste(context, ref, clipboard),
            icon: const Icon(LucideIcons.clipboard_paste),
            label: Text(AppLocalizations.of(context)!.pasteCount(clipboard.paths.length)),
          ),
          const SizedBox(height: 12),
        ],
        FloatingActionButton.small(
          heroTag: 'new_folder',
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          foregroundColor: Colors.amberAccent,
          onPressed: () => _showCreateDialog(context, ref, true),
          child: const Icon(LucideIcons.folder_plus, size: 18),
        ),
        const SizedBox(height: 12),
        FloatingActionButton(
          heroTag: 'new_file',
          backgroundColor: const Color(0xFF6C63FF),
          foregroundColor: Colors.white,
          onPressed: () => _showCreateDialog(context, ref, false),
          child: const Icon(LucideIcons.file_plus),
        ),
      ],
    );
  }

  void _showCreateDialog(BuildContext context, WidgetRef ref, bool isDirectory) async {
    final notifier = ref.read(fileExplorerProvider.notifier);
    final currentPath = ref.read(fileExplorerProvider).currentPath;
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    final String? name;
    try {
      name = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          title: Text(isDirectory ? 'New Folder' : 'New File', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
          content: StatefulBuilder(
            builder: (context, setStateDialog) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: controller,
                    autofocus: true,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                    decoration: InputDecoration(
                      hintText: isDirectory ? 'folder_name' : 'file.dart',
                      hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24)),
                      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1))),
                      focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF6C63FF))),
                    ),
                  ),
                  if (!isDirectory) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: ['.dart', '.yaml', '.json', '.md', '.html', '.css', '.js', '.txt'].map((ext) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: ActionChip(
                              label: Text(ext, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface)),
                              backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
                              padding: EdgeInsets.zero,
                              onPressed: () {
                                final text = controller.text;
                                if (text.contains('.')) {
                                  final lastDot = text.lastIndexOf('.');
                                  controller.text = text.substring(0, lastDot) + ext;
                                } else {
                                  controller.text = text + ext;
                                }
                                controller.selection = TextSelection.fromPosition(
                                  TextPosition(offset: controller.text.length),
                                );
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38)))),
            TextButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Create', style: TextStyle(color: Color(0xFF6C63FF), fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }

    if (name != null && name.isNotEmpty) {
      final path = '$currentPath/$name';
      try {
        if (isDirectory) {
          await Directory(path).create();
        } else {
          await File(path).create();
        }
        notifier.scanDirectory(currentPath);
      } catch (e) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _showRenameDialog(BuildContext context, WidgetRef ref, FileNode node) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController(text: node.name);
    final String? newName;
    try {
      newName = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          title: Text(l10n.rename, style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            decoration: InputDecoration(
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1))),
              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF6C63FF))),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38)))),
            TextButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: Text(l10n.rename, style: const TextStyle(color: Color(0xFF6C63FF), fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }

    if (newName != null && newName.isNotEmpty && newName != node.name) {
      try {
        await ref.read(fileExplorerProvider.notifier).renameEntity(node.path, newName);
      } catch (e) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _showDeleteConfirm(BuildContext context, WidgetRef ref, FileNode node) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        title: Text(l10n.delete, style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        content: Text('Are you sure you want to delete ${node.name}?', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38)))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ref.read(fileExplorerProvider.notifier).deleteEntity(node.path);
      } catch (e) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _showCompressDialog(BuildContext context, WidgetRef ref, List<String> paths) async {
    final controller = TextEditingController(text: 'archive');
    final String? zipName;
    try {
      zipName = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(AppLocalizations.of(context)!.zipTooltip, style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            decoration: InputDecoration(
              hintText: AppLocalizations.of(context)!.archiveNameHint,
              hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24)),
              suffixText: '.zip',
              suffixStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.54)),
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1))),
              focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF6C63FF))),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppLocalizations.of(context)!.cancel, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38))),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: Text(AppLocalizations.of(context)!.compressAction, style: const TextStyle(color: Color(0xFF6C63FF), fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }

    if (zipName != null && zipName.isNotEmpty) {
      try {
        if (context.mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => const Center(
              child: CircularProgressIndicator(color: Colors.cyanAccent),
            ),
          );
        }
        
        await ref.read(fileExplorerProvider.notifier).compressToZip(paths, zipName);
        
        if (context.mounted) {
          Navigator.pop(context); // close progress
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.archiveCreatedSuccessfully)),
          );
          setState(() {
            _isSelectMode = false;
            _selectedPaths.clear();
          });
        }
      } catch (e) {
        if (context.mounted) {
          Navigator.pop(context); // close progress
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.compressionError(e.toString()))),
          );
        }
      }
    }
  }

  void _extractZip(BuildContext context, WidgetRef ref, String path) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(color: Colors.cyanAccent),
        ),
      );
      await ref.read(fileExplorerProvider.notifier).extractZip(path);
      if (context.mounted) {
        Navigator.pop(context); // close progress dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.archiveExtractedSuccessfully)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // close progress dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.extractionError(e.toString()))),
        );
      }
    }
  }

  void _showBatchDeleteConfirm(BuildContext context, WidgetRef ref, List<String> paths) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(LucideIcons.trash_2, color: Colors.redAccent),
            const SizedBox(width: 10),
            Text(AppLocalizations.of(context)!.deleteSelectedTitle, style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
          ],
        ),
        content: Text(
          AppLocalizations.of(context)!.deleteSelectedConfirmation(paths.length),
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context)!.cancel, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppLocalizations.of(context)!.delete, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ref.read(fileExplorerProvider.notifier).deleteMultipleEntities(paths);
        setState(() {
          _isSelectMode = false;
          _selectedPaths.clear();
        });
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.selectedElementsDeleted)),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.deleteError(e.toString()))),
          );
        }
      }
    }
  }

  void _handlePaste(BuildContext context, WidgetRef ref, ClipboardData clipboard) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(color: Colors.cyanAccent),
        ),
      );

      final currentPath = ref.read(fileExplorerProvider).currentPath;

      for (final sourcePath in clipboard.paths) {
        final name = sourcePath.split(Platform.pathSeparator).last;
        final destPath = '$currentPath/$name';

        if (clipboard.isCut) {
          final type = FileSystemEntity.typeSync(sourcePath);
          if (type == FileSystemEntityType.directory) {
            await Directory(sourcePath).rename(destPath);
          } else if (type == FileSystemEntityType.file) {
            await File(sourcePath).rename(destPath);
          }
        } else {
          final type = FileSystemEntity.typeSync(sourcePath);
          if (type == FileSystemEntityType.directory) {
            await _copyDirectory(Directory(sourcePath), Directory(destPath));
          } else if (type == FileSystemEntityType.file) {
            await File(sourcePath).copy(destPath);
          }
        }
      }

      if (clipboard.isCut) {
        ref.read(fileClipboardProvider.notifier).state = null;
      }
      
      if (context.mounted) {
        Navigator.pop(context); // close progress dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.filesPastedSuccessfully)),
        );
      }
      
      await ref.read(fileExplorerProvider.notifier).scanDirectory(currentPath);
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // close progress dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.pasteError(e.toString()))),
        );
      }
    }
  }

  Future<void> _copyDirectory(Directory source, Directory destination) async {
    await destination.create(recursive: true);
    await for (final entity in source.list(recursive: false)) {
      final name = entity.path.split(Platform.pathSeparator).last;
      final newPath = '${destination.path}/$name';
      if (entity is Directory) {
        await _copyDirectory(entity, Directory(newPath));
      } else if (entity is File) {
        await entity.copy(newPath);
      }
    }
  }

  String _getFileTypeLabel(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    return switch (ext) {
      'dart' => 'Dart Source',
      'yaml' => 'Config',
      'md' => 'Markdown',
      'xml' => 'Android Manifest',
      'gradle' => 'Gradle Config',
      'html' => 'Web Page',
      'js' => 'JavaScript',
      _ => '${ext.toUpperCase()} File',
    };
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  String _formatDateTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';
  }

  List<({String name, String path})> _getBreadcrumbs(String currentPath, String? rootPath) {
    if (rootPath == null || rootPath.isEmpty) {
      return [
        (name: 'Root', path: currentPath),
      ];
    }
    
    final List<({String name, String path})> crumbs = [];
    final rootDirName = p.basename(rootPath);
    crumbs.add((name: rootDirName.isEmpty ? 'Project' : rootDirName, path: rootPath));
    
    if (currentPath == rootPath || !currentPath.startsWith(rootPath)) {
      return crumbs;
    }
    
    final relativePath = p.relative(currentPath, from: rootPath);
    if (relativePath == '.') {
      return crumbs;
    }
    
    final parts = relativePath.split(Platform.pathSeparator);
    String currentBuildPath = rootPath;
    for (final part in parts) {
      if (part.isEmpty) continue;
      currentBuildPath = p.join(currentBuildPath, part);
      crumbs.add((name: part, path: currentBuildPath));
    }
    return crumbs;
  }

  Widget _buildBreadcrumbs(
    BuildContext context,
    String currentPath,
    String? rootPath, {
    double horizontalPadding = 0,
    Color? accentColor,
    Color? borderColor,
  }) {
    final crumbs = _getBreadcrumbs(currentPath, rootPath);
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_breadcrumbScrollController.hasClients) {
        _breadcrumbScrollController.animateTo(
          _breadcrumbScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });

    final scheme = Theme.of(context).colorScheme;
    final effectiveAccent = accentColor ?? scheme.primary;
    return Container(
      height: 36,
      margin: EdgeInsets.symmetric(
        horizontal: horizontalPadding > 0 ? horizontalPadding : 12,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: borderColor ?? scheme.outlineVariant.withValues(alpha: 0.5),
          width: 0.7,
        ),
      ),
      child: ListView.builder(
        controller: _breadcrumbScrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        itemCount: crumbs.length,
        itemBuilder: (context, index) {
          final crumb = crumbs[index];
          final isLast = index == crumbs.length - 1;

          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(7),
                onTap: isLast
                    ? null
                    : () => ref.read(fileExplorerProvider.notifier).navigateTo(crumb.path),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isLast
                        ? effectiveAccent.withValues(alpha: 0.14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    crumb.name,
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: isLast ? FontWeight.w600 : FontWeight.w500,
                      color: isLast
                          ? effectiveAccent
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              if (!isLast)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Icon(
                    LucideIcons.chevron_right,
                    size: 11.5,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.45),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/services/quantum_plugin_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/utils/file_icon_helper.dart';
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/inline_ai_edit_sheet.dart';
import 'package:quantum_ide/features/editor/presentation/widgets/quick_switcher_dialog.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

class EditorAppBarTitle extends ConsumerWidget {
  const EditorAppBarTitle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    ref.watch(quantumPluginServiceProvider.select((s) => s.plugins.length));
    final activeFile = ref.watch(editorProvider.select((s) {
      if (s.openFiles.isEmpty) return null;
      int idx = s.activeTabIndex;
      if (idx < 0 || idx >= s.openFiles.length) {
        idx = s.openFiles.length - 1;
      }
      return s.openFiles[idx];
    }));

    final workspacePath = ref.watch(
      workspaceProvider.select((s) => s.currentPath),
    );
    final projectName = (workspacePath != null && workspacePath.isNotEmpty)
        ? p.basename(workspacePath)
        : 'QuantumIDE';

    return Tooltip(
      message: 'Быстрый переход к файлу (Ctrl+P)',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => QuickSwitcherDialog.show(
          context,
          initialMode: SwitcherMode.files,
        ),
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh.withValues(alpha: 0.58),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.55),
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                activeFile == null ? LucideIcons.sparkles : LucideIcons.folder_code,
                size: 13.5,
                color: scheme.primary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  projectName,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                    letterSpacing: -0.15,
                  ),
                ),
              ),
              if (activeFile?.isModified ?? false) ...[
                const SizedBox(width: 6),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
              const SizedBox(width: 6),
              Icon(
                LucideIcons.search,
                size: 12,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Modern Editor Tab Bar ──────────────────────────────────────────────────

class EditorTabBar extends ConsumerStatefulWidget {
  const EditorTabBar({super.key});

  @override
  ConsumerState<EditorTabBar> createState() => _EditorTabBarState();
}

class _EditorTabBarState extends ConsumerState<EditorTabBar> {
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _tabKeys = {};
  String? _lastScrolledPath;
  int _lastTabCount = 0;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _ensureActiveTabVisible(String? activePath, int count) {
    if (activePath == null) return;
    if (activePath == _lastScrolledPath && count == _lastTabCount) return;
    _lastScrolledPath = activePath;
    _lastTabCount = count;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final key = _tabKeys[activePath];
      final ctx = key?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          alignment: 0.5,
        );
      }
    });
  }

  void _showTabContextMenu(
    BuildContext context,
    WidgetRef ref,
    int index,
    Offset globalPosition,
  ) async {
    final notifier = ref.read(editorProvider.notifier);
    final openFiles = ref.read(editorProvider).openFiles;
    if (index < 0 || index >= openFiles.length) return;
    final file = openFiles[index];
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    PopupMenuItem<String> menuItem(String value, IconData icon, String label) =>
        PopupMenuItem<String>(
          value: value,
          height: 36,
          child: Row(
            children: [
              Icon(icon, size: 14, color: scheme.onSurfaceVariant),
              const SizedBox(width: 9),
              Text(
                label,
                style: TextStyle(fontSize: 12.5, color: scheme.onSurface),
              ),
            ],
          ),
        );

    final result = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        globalPosition.dx + 1,
        globalPosition.dy + 1,
      ),
      color: scheme.surfaceContainerHigh,
      elevation: 10,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant, width: 0.8),
      ),
      items: [
        menuItem('close', LucideIcons.x, l10n.close),
        menuItem('close_others', LucideIcons.circle_minus, l10n.closeOthers),
        menuItem('close_right', LucideIcons.arrow_right, l10n.closeToRight),
        const PopupMenuDivider(height: 6),
        menuItem('copy_path', LucideIcons.copy, l10n.copyPath),
      ],
    );

    if (result == 'close') {
      notifier.closeTab(index);
    } else if (result == 'close_others') {
      final currentOpen = [...ref.read(editorProvider).openFiles];
      for (int i = currentOpen.length - 1; i >= 0; i--) {
        if (i != index) notifier.closeTab(i);
      }
    } else if (result == 'close_right') {
      final currentOpen = [...ref.read(editorProvider).openFiles];
      for (int i = currentOpen.length - 1; i > index; i--) {
        notifier.closeTab(i);
      }
    } else if (result == 'copy_path') {
      await Clipboard.setData(ClipboardData(text: file.path));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.pathCopied(p.basename(file.path)),
            ),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final openFiles = ref.watch(editorProvider.select((s) => s.openFiles));
    final activeTabIndex = ref.watch(
      editorProvider.select((s) => s.activeTabIndex),
    );
    ref.watch(quantumPluginServiceProvider.select((s) => s.plugins.length));
    final notifier = ref.read(editorProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    if (openFiles.isEmpty) {
      _tabKeys.clear();
      _lastScrolledPath = null;
      _lastTabCount = 0;
      return const SizedBox.shrink();
    }

    final safeActiveIdx = activeTabIndex.clamp(0, openFiles.length - 1);
    final openPaths = openFiles.map((f) => f.path).toSet();
    _tabKeys.removeWhere((path, _) => !openPaths.contains(path));
    for (final f in openFiles) {
      _tabKeys.putIfAbsent(f.path, GlobalKey.new);
    }
    _ensureActiveTabVisible(openFiles[safeActiveIdx].path, openFiles.length);

    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.55), width: 0.7),
          bottom: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.65), width: 0.8),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int index = 0; index < openFiles.length; index++)
                    _buildTabItem(
                      context: context,
                      index: index,
                      file: openFiles[index],
                      isActive: index == safeActiveIdx,
                      scheme: scheme,
                      notifier: notifier,
                    ),
                ],
              ),
            ),
          ),
          Container(
            width: 1,
            height: 18,
            margin: const EdgeInsets.only(right: 6),
            color: scheme.outlineVariant.withValues(alpha: 0.55),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Tooltip(
              message: 'Inline AI Edit (Ctrl+K)',
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () =>
                    InlineAiEditSheet.show(context, openFiles[safeActiveIdx]),
                child: Container(
                  height: 25,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: scheme.primary.withValues(alpha: 0.30),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.sparkles,
                        size: 11.5,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'ИИ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => QuickSwitcherDialog.show(
                context,
                initialMode: SwitcherMode.files,
              ),
              child: Container(
                width: 25,
                height: 25,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.55),
                    width: 0.7,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(LucideIcons.plus, size: 13, color: scheme.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem({
    required BuildContext context,
    required int index,
    required EditorFile file,
    required bool isActive,
    required ColorScheme scheme,
    required EditorNotifier notifier,
  }) {
    final iconInfo = FileIconHelper.getIconInfo(file.name, false);

    return Listener(
      key: _tabKeys[file.path],
      onPointerDown: (event) {
        if (event.buttons == 4) {
          notifier.closeTab(index);
        }
      },
      child: GestureDetector(
        onTap: () => notifier.setActiveTab(index),
        onSecondaryTapDown: (details) =>
            _showTabContextMenu(context, ref, index, details.globalPosition),
        onLongPressStart: (details) =>
            _showTabContextMenu(context, ref, index, details.globalPosition),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.fromLTRB(0, 3, 4, 0),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: isActive
                ? scheme.surfaceContainerHigh.withValues(alpha: 0.92)
                : Colors.transparent,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
            border: isActive
                ? Border(
                    top: BorderSide(color: scheme.primary, width: 2.0),
                    left: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.45),
                      width: 0.7,
                    ),
                    right: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.45),
                      width: 0.7,
                    ),
                  )
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: Center(
                  child: Icon(
                    iconInfo.icon,
                    size: iconInfo.displaySize(13.5),
                    color: isActive
                        ? iconInfo.color
                        : iconInfo.color.withValues(alpha: 0.75),
                  ),
                ),
              ),
              const SizedBox(width: 5.5),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 165),
                child: Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 11.5,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                    color: isActive
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant.withValues(alpha: 0.78),
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              if (file.isModified)
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => notifier.closeTab(index),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Icon(
                    LucideIcons.x,
                    size: 11.5,
                    color: isActive
                        ? scheme.onSurfaceVariant
                        : scheme.onSurfaceVariant.withValues(alpha: 0.48),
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

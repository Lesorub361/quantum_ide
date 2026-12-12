import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/services/quantum_plugin_service.dart';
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

    if (activeFile == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.sparkles, size: 12, color: scheme.primary),
                const SizedBox(width: 6),
                Text(
                  'QuantumIDE',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final iconInfo = FileIconHelper.getIconInfo(activeFile.name, false);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(iconInfo.icon, size: 14, color: iconInfo.color),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            activeFile.name,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
              letterSpacing: -0.15,
            ),
          ),
        ),
        if (activeFile.isModified) ...[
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
      ],
    );
  }
}

// ─── Modern Editor Tab Bar ──────────────────────────────────────────────────

class EditorTabBar extends ConsumerWidget {
  const EditorTabBar({super.key});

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
  Widget build(BuildContext context, WidgetRef ref) {
    final openFiles = ref.watch(editorProvider.select((s) => s.openFiles));
    final activeTabIndex = ref.watch(
      editorProvider.select((s) => s.activeTabIndex),
    );
    ref.watch(quantumPluginServiceProvider.select((s) => s.plugins.length));
    final notifier = ref.read(editorProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    if (openFiles.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant, width: 0.7),
          bottom: BorderSide(color: scheme.outlineVariant, width: 0.8),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              itemCount: openFiles.length,
              itemBuilder: (context, index) {
                final file = openFiles[index];
                final isActive = index == activeTabIndex;
                final iconInfo = FileIconHelper.getIconInfo(file.name, false);

                return Listener(
                  onPointerDown: (event) {
                    if (event.buttons == 4) {
                      notifier.closeTab(index);
                    }
                  },
                  child: GestureDetector(
                    onTap: () => notifier.setActiveTab(index),
                    onSecondaryTapDown: (details) => _showTabContextMenu(
                      context,
                      ref,
                      index,
                      details.globalPosition,
                    ),
                    onLongPressStart: (details) => _showTabContextMenu(
                      context,
                      ref,
                      index,
                      details.globalPosition,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.only(right: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: isActive
                            ? scheme.surfaceContainerHigh
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isActive
                              ? scheme.primary.withValues(alpha: 0.42)
                              : Colors.transparent,
                          width: 0.9,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            iconInfo.icon,
                            size: 13.5,
                            color: isActive
                                ? iconInfo.color
                                : iconInfo.color.withValues(alpha: 0.6),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            file.name,
                            style: TextStyle(
                              fontFamily: 'JetBrainsMono',
                              fontSize: 11.5,
                              fontWeight: isActive
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: isActive
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (file.isModified)
                            Container(
                              width: 6,
                              height: 6,
                              margin: const EdgeInsets.only(right: 4),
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
                                    : scheme.onSurfaceVariant.withValues(
                                        alpha: 0.45,
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Tooltip(
              message: 'Inline AI Edit (Ctrl+K)',
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  final safeIdx = activeTabIndex.clamp(0, openFiles.length - 1);
                  InlineAiEditSheet.show(context, openFiles[safeIdx]);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4.5,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: scheme.primary.withValues(alpha: 0.35),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.sparkles,
                        size: 12,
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
                padding: const EdgeInsets.all(5.5),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: scheme.outlineVariant, width: 0.7),
                ),
                child: Icon(LucideIcons.plus, size: 13, color: scheme.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

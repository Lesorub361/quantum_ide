import 'package:code_forge/code_forge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

final activeFindControllerProvider = StateProvider<FindController?>(
  (ref) => null,
);

const double _kFindPanelWidth = 380;
const double _kFindPanelHeight = 44;
const double _kReplacePanelHeight = _kFindPanelHeight * 2;

/// Панель поиска/замены поверх редактора ([FindController] из code_forge).
class CodeFindPanelView extends StatelessWidget implements PreferredSizeWidget {
  final FindController controller;
  final bool readOnly;

  const CodeFindPanelView({
    super.key,
    required this.controller,
    this.readOnly = false,
  });

  @override
  Size get preferredSize => Size(
    double.infinity,
    (controller.isReplaceMode ? _kReplacePanelHeight : _kFindPanelHeight) + 12,
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final screenWidth = MediaQuery.sizeOf(context).width;
        final panelWidth = (screenWidth - 20).clamp(260.0, _kFindPanelWidth);

        return Container(
          margin: const EdgeInsets.only(right: 10, top: 6, bottom: 6),
          alignment: Alignment.topRight,
          height: preferredSize.height,
          child: Container(
            width: panelWidth,
            decoration: BoxDecoration(
              color: const Color(0xFF141824).withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildFindRow(theme),
                if (controller.isReplaceMode) ...[
                  const SizedBox(height: 6),
                  _buildReplaceRow(),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFindRow(ThemeData theme) {
    final count = controller.matchCount;
    final matchText =
        count == 0 ? '0/0' : '${controller.currentMatchIndex + 1}/$count';

    return SizedBox(
      height: 32,
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 32,
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white12),
              ),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  TextField(
                    controller: controller.findInputController,
                    focusNode: controller.findInputFocusNode,
                    maxLines: 1,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.fromLTRB(8, 6, 64, 6),
                      border: InputBorder.none,
                      hintText: 'Поиск…',
                      hintStyle: TextStyle(color: Colors.white38, fontSize: 13),
                    ),
                    onSubmitted: (_) => controller.next(),
                  ),
                  Positioned(
                    right: 4,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildToggleOption(
                          text: 'Aa',
                          checked: controller.caseSensitive,
                          onTap: controller.toggleCaseSensitive,
                          theme: theme,
                        ),
                        const SizedBox(width: 4),
                        _buildToggleOption(
                          text: '.*',
                          checked: controller.isRegex,
                          onTap: controller.toggleRegex,
                          theme: theme,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            matchText,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildIconButton(
                icon: LucideIcons.arrow_up,
                onPressed: count == 0 ? null : controller.previous,
                tooltip: 'Предыдущее совпадение',
              ),
              _buildIconButton(
                icon: LucideIcons.arrow_down,
                onPressed: count == 0 ? null : controller.next,
                tooltip: 'Следующее совпадение',
              ),
              _buildIconButton(
                icon: LucideIcons.replace,
                onPressed: readOnly ? null : controller.toggleReplaceMode,
                tooltip: 'Замена',
                color: controller.isReplaceMode
                    ? theme.colorScheme.primary
                    : Colors.white60,
              ),
              _buildIconButton(
                icon: LucideIcons.x,
                onPressed: () => controller.isActive = false,
                tooltip: 'Закрыть',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReplaceRow() {
    final hasMatches = controller.matchCount > 0 && !readOnly;
    return SizedBox(
      height: 32,
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 32,
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white12),
              ),
              child: TextField(
                controller: controller.replaceInputController,
                focusNode: controller.replaceInputFocusNode,
                maxLines: 1,
                readOnly: readOnly,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  border: InputBorder.none,
                  hintText: 'Заменить на…',
                  hintStyle: TextStyle(color: Colors.white38, fontSize: 13),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildIconButton(
                icon: LucideIcons.check,
                onPressed: hasMatches ? controller.replace : null,
                tooltip: 'Заменить',
              ),
              _buildIconButton(
                icon: LucideIcons.check_check,
                onPressed: hasMatches ? controller.replaceAll : null,
                tooltip: 'Заменить все',
              ),
              const SizedBox(width: 28),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildToggleOption({
    required String text,
    required bool checked,
    required VoidCallback onTap,
    required ThemeData theme,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            color: checked
                ? theme.colorScheme.primary.withValues(alpha: 0.2)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: checked
                  ? theme.colorScheme.primary.withValues(alpha: 0.5)
                  : Colors.transparent,
            ),
          ),
          child: Text(
            text,
            style: TextStyle(
              color: checked ? theme.colorScheme.primary : Colors.white54,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required VoidCallback? onPressed,
    required String tooltip,
    Color? color,
  }) {
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          onTap: onPressed,
          child: Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(4)),
            child: Icon(
              icon,
              size: 16,
              color: color ?? (enabled ? Colors.white70 : Colors.white24),
            ),
          ),
        ),
      ),
    );
  }
}

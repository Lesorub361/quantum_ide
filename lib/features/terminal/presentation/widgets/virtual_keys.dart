import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:quantum_ide/core/services/settings_service.dart';

class VirtualKey {
  final String label;
  final String? value;
  final IconData? icon;
  final bool isToggle;
  final String? tooltip;
  final Color? color;

  const VirtualKey({
    required this.label,
    this.value,
    this.icon,
    this.isToggle = false,
    this.tooltip,
    this.color,
  });
}

class VirtualKeysView extends ConsumerStatefulWidget {
  final Function(String) onKeyTap;
  final Set<String> activeKeys;
  final bool isCompact;
  final VoidCallback? onOpenSelectionModal;
  final VoidCallback? onRestartSession;
  final VoidCallback? onClearTerminal;
  final VoidCallback? onToggleWakelock;
  final bool isWakelockEnabled;

  const VirtualKeysView({
    super.key,
    required this.onKeyTap,
    this.activeKeys = const {},
    this.isCompact = false,
    this.onOpenSelectionModal,
    this.onRestartSession,
    this.onClearTerminal,
    this.onToggleWakelock,
    this.isWakelockEnabled = false,
  });

  @override
  ConsumerState<VirtualKeysView> createState() => _VirtualKeysViewState();
}

class _VirtualKeysViewState extends ConsumerState<VirtualKeysView> {
  static const List<VirtualKey> _primaryKeys = [
    VirtualKey(label: 'ESC', value: '\x1b', tooltip: 'Escape'),
    VirtualKey(label: 'TAB', value: '\t', tooltip: 'Tab / Автодополнение'),
    VirtualKey(label: 'CTRL', value: 'ctrl', isToggle: true, tooltip: 'Зажать Ctrl'),
    VirtualKey(label: 'ALT', value: 'ALT', isToggle: true, tooltip: 'Зажать Alt'),
    VirtualKey(label: 'C-C', value: 'ctrl+c', color: Color(0xFFFF5252), tooltip: 'Прервать процесс (Ctrl+C)'),
    VirtualKey(label: 'PASTE', value: 'paste', icon: LucideIcons.clipboard_paste, tooltip: 'Вставить из буфера'),
    VirtualKey(label: '←', value: '\x1b[D', icon: LucideIcons.arrow_left, tooltip: 'Влево'),
    VirtualKey(label: '↓', value: '\x1b[B', icon: LucideIcons.arrow_down, tooltip: 'Вниз'),
    VirtualKey(label: '↑', value: '\x1b[A', icon: LucideIcons.arrow_up, tooltip: 'Вверх'),
    VirtualKey(label: '→', value: '\x1b[C', icon: LucideIcons.arrow_right, tooltip: 'Вправо'),
    VirtualKey(label: 'KEYB', value: 'toggle_keyboard', icon: LucideIcons.keyboard, tooltip: 'Клавиатура'),
  ];

  void _showTerminalToolsSheet(BuildContext context) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return _TerminalToolsSheet(
          onKeyTap: (val) {
            Navigator.of(ctx).pop();
            widget.onKeyTap(val);
          },
          onOpenSelectionModal: () {
            Navigator.of(ctx).pop();
            widget.onOpenSelectionModal?.call();
          },
          onRestartSession: () {
            Navigator.of(ctx).pop();
            widget.onRestartSession?.call();
          },
          onClearTerminal: () {
            Navigator.of(ctx).pop();
            widget.onClearTerminal?.call();
          },
          onToggleWakelock: () {
            Navigator.of(ctx).pop();
            widget.onToggleWakelock?.call();
          },
          isWakelockEnabled: widget.isWakelockEnabled,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      clipBehavior: Clip.hardEdge,
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF0D0F14).withValues(alpha: 0.98),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.08),
            width: 0.8,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: _primaryKeys.length,
              separatorBuilder: (_, _) => const SizedBox(width: 4),
              itemBuilder: (context, index) {
                final key = _primaryKeys[index];
                final isActive = widget.activeKeys.contains(key.label) ||
                    (key.value != null && widget.activeKeys.contains(key.value));
                return _VirtualKeyButton(
                  keyData: key,
                  isActive: isActive,
                  onTap: () => widget.onKeyTap(key.value ?? key.label),
                );
              },
            ),
          ),
          Container(
            width: 1,
            height: 20,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            color: Colors.white.withValues(alpha: 0.1),
          ),
          _VirtualKeyButton(
            keyData: const VirtualKey(
              label: '',
              value: 'more_tools',
              icon: LucideIcons.ellipsis,
              tooltip: 'Инструменты терминала и копирования',
            ),
            isActive: false,
            isHighlightedAction: true,
            onTap: () => _showTerminalToolsSheet(context),
          ),
        ],
      ),
    );
  }
}

class _TerminalToolsSheet extends ConsumerWidget {
  final Function(String) onKeyTap;
  final VoidCallback onOpenSelectionModal;
  final VoidCallback onRestartSession;
  final VoidCallback onClearTerminal;
  final VoidCallback onToggleWakelock;
  final bool isWakelockEnabled;

  const _TerminalToolsSheet({
    required this.onKeyTap,
    required this.onOpenSelectionModal,
    required this.onRestartSession,
    required this.onClearTerminal,
    required this.onToggleWakelock,
    required this.isWakelockEnabled,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF131722),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(
          top: BorderSide(color: Color(0x3322D3EE), width: 1),
          left: BorderSide(color: Color(0x1AFFFFFF), width: 0.5),
          right: BorderSide(color: Color(0x1AFFFFFF), width: 0.5),
        ),
      ),
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    const Icon(LucideIcons.terminal, size: 16, color: Colors.cyanAccent),
                    const SizedBox(width: 8),
                    Text(
                      'Инструменты терминала',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(LucideIcons.x, size: 16, color: Colors.white54),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 12, color: Colors.white10),

              // Quick Copy & Selection Section
              _buildSectionTitle('ВЫДЕЛЕНИЕ И БУФЕР ОБМЕНА'),
              _buildActionTile(
                icon: LucideIcons.copy,
                iconColor: Colors.cyanAccent,
                title: 'Режим удобного копирования',
                subtitle: 'Выделяйте любой текст капельками, ищите и копируйте без мучений',
                onTap: onOpenSelectionModal,
              ),
              _buildActionTile(
                icon: LucideIcons.clipboard_copy,
                iconColor: Colors.greenAccent,
                title: 'Скопировать весь вывод',
                subtitle: 'Поместить весь текст терминала в буфер обмена',
                onTap: () => onKeyTap('copy_all_output'),
              ),
              _buildActionTile(
                icon: LucideIcons.clipboard_paste,
                iconColor: Colors.blueAccent,
                title: 'Вставить из буфера',
                subtitle: 'Вставить текущий буфер в активный терминал',
                onTap: () => onKeyTap('paste'),
              ),

              const Divider(height: 16, color: Colors.white10),

              // Process Control Section
              _buildSectionTitle('УПРАВЛЕНИЕ ПРОЦЕССОМ'),
              _buildActionTile(
                icon: LucideIcons.square,
                iconColor: Colors.redAccent,
                title: 'Прервать процесс (Ctrl+C)',
                subtitle: 'Отправить сигнал SIGINT активной команде',
                onTap: () => onKeyTap('ctrl+c'),
              ),
              _buildActionTile(
                icon: LucideIcons.pause,
                iconColor: Colors.amberAccent,
                title: 'Пауза процесса (Ctrl+Z)',
                subtitle: 'Приостановить процесс и перевести в фон',
                onTap: () => onKeyTap('ctrl+z'),
              ),
              _buildActionTile(
                icon: LucideIcons.log_out,
                iconColor: Colors.purpleAccent,
                title: 'Конец ввода / Выход (Ctrl+D)',
                subtitle: 'Отправить EOF активной оболочке',
                onTap: () => onKeyTap('ctrl+d'),
              ),
              _buildActionTile(
                icon: LucideIcons.eraser,
                iconColor: Colors.tealAccent,
                title: 'Очистить экран (Ctrl+L)',
                subtitle: 'Очистить видимую область терминала',
                onTap: onClearTerminal,
              ),
              _buildActionTile(
                icon: LucideIcons.refresh_cw,
                iconColor: Colors.orangeAccent,
                title: 'Перезапустить шелл',
                subtitle: 'Перезапустить текущую сессию терминала',
                onTap: onRestartSession,
              ),

              const Divider(height: 16, color: Colors.white10),

              // Navigation Shortcuts
              _buildSectionTitle('БЫСТРЫЕ СОЧЕТАНИЯ КЛАВИШ'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _buildShortcutChip('В начало (Ctrl+A)', '\x01'),
                    _buildShortcutChip('В конец (Ctrl+E)', '\x05'),
                    _buildShortcutChip('Стереть слово (Ctrl+W)', '\x17'),
                    _buildShortcutChip('Стереть строку (Ctrl+U)', '\x15'),
                    _buildShortcutChip('Home', '\x1b[H'),
                    _buildShortcutChip('End', '\x1b[F'),
                    _buildShortcutChip('Page Up', '\x1b[5~'),
                    _buildShortcutChip('Page Down', '\x1b[6~'),
                  ],
                ),
              ),

              const Divider(height: 16, color: Colors.white10),

              // Display and Wakelock Settings
              _buildSectionTitle('ПАРАМЕТРЫ И ШРИФТ'),
              _buildActionTile(
                icon: LucideIcons.coffee,
                iconColor: isWakelockEnabled ? Colors.orangeAccent : Colors.white60,
                title: isWakelockEnabled ? 'Экран не гаснет: Включено' : 'Не гасить экран (Wakelock)',
                subtitle: 'Предотвратить засыпание экрана во время сборки/команд',
                onTap: onToggleWakelock,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const Icon(LucideIcons.type, size: 16, color: Colors.white70),
                    const SizedBox(width: 10),
                    Text(
                      'Размер шрифта: ${settings.terminalFontSize.toInt()} pt',
                      style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(LucideIcons.minus, size: 16, color: Colors.white70),
                      onPressed: () {
                        final cur = settings.terminalFontSize;
                        if (cur > 9) settingsNotifier.setTerminalFontSize(cur - 1);
                      },
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.plus, size: 16, color: Colors.cyanAccent),
                      onPressed: () {
                        final cur = settings.terminalFontSize;
                        if (cur < 28) settingsNotifier.setTerminalFontSize(cur + 1);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      child: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: Colors.white38,
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: iconColor.withValues(alpha: 0.25), width: 0.8),
              ),
              child: Icon(icon, size: 16, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: Colors.white54,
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

  Widget _buildShortcutChip(String label, String value) {
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        onKeyTap(value);
      },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 0.8),
        ),
        child: Text(
          label,
          style: GoogleFonts.jetBrainsMono(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.85),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _VirtualKeyButton extends StatelessWidget {
  final VirtualKey keyData;
  final bool isActive;
  final bool isHighlightedAction;
  final VoidCallback onTap;

  const _VirtualKeyButton({
    required this.keyData,
    required this.isActive,
    this.isHighlightedAction = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color buttonColor = Colors.white.withValues(alpha: 0.06);
    Color borderColor = Colors.white.withValues(alpha: 0.10);
    Color themeColor = Colors.white.withValues(alpha: 0.85);

    if (isActive) {
      buttonColor = Colors.cyanAccent.withValues(alpha: 0.22);
      borderColor = Colors.cyanAccent.withValues(alpha: 0.6);
      themeColor = Colors.cyanAccent;
    } else if (isHighlightedAction) {
      buttonColor = const Color(0xFF0EA5E9).withValues(alpha: 0.18);
      borderColor = const Color(0xFF38BDF8).withValues(alpha: 0.45);
      themeColor = const Color(0xFF7DD3FC);
    } else if (keyData.color != null) {
      buttonColor = keyData.color!.withValues(alpha: 0.12);
      borderColor = keyData.color!.withValues(alpha: 0.35);
      themeColor = keyData.color!;
    } else if (keyData.value == 'ctrl+c') {
      buttonColor = Colors.redAccent.withValues(alpha: 0.12);
      borderColor = Colors.redAccent.withValues(alpha: 0.35);
      themeColor = const Color(0xFFFF6B6B);
    } else if (keyData.value == 'paste') {
      buttonColor = const Color(0xFF8B5CF6).withValues(alpha: 0.16);
      borderColor = const Color(0xFF8B5CF6).withValues(alpha: 0.35);
      themeColor = const Color(0xFFC084FC);
    }

    final isArrow = keyData.label == '↑' ||
        keyData.label == '↓' ||
        keyData.label == '←' ||
        keyData.label == '→';

    final Widget btn = Material(
      color: buttonColor,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(6),
        child: Container(
          height: 30,
          constraints: const BoxConstraints(minWidth: 34),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: borderColor, width: 0.8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (keyData.icon != null) ...[
                Icon(keyData.icon, size: 14, color: themeColor),
                if (keyData.label.isNotEmpty && !isArrow) const SizedBox(width: 4),
              ],
              if (keyData.icon == null || (keyData.label.isNotEmpty && !isArrow))
                Flexible(
                  child: Text(
                    keyData.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.jetBrainsMono(
                      color: themeColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (keyData.tooltip != null && keyData.tooltip!.isNotEmpty) {
      return Tooltip(
        message: keyData.tooltip!,
        waitDuration: const Duration(milliseconds: 500),
        child: btn,
      );
    }
    return btn;
  }
}

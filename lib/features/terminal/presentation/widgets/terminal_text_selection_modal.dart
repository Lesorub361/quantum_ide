import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:conduit_vt/conduit_vt.dart' as xt;
import 'package:flutter_linkify/flutter_linkify.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:quantum_ide/shared/providers/ai_panel_provider.dart';
import 'package:quantum_ide/features/ai_assistant/presentation/notifiers/ai_notifier.dart';

class TerminalTextSelectionModal extends ConsumerStatefulWidget {
  final xt.Terminal terminal;
  final String title;

  const TerminalTextSelectionModal({
    super.key,
    required this.terminal,
    required this.title,
  });

  static Future<void> show(
    BuildContext context,
    xt.Terminal terminal,
    String title,
  ) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          TerminalTextSelectionModal(terminal: terminal, title: title),
    );
  }

  @override
  ConsumerState<TerminalTextSelectionModal> createState() =>
      _TerminalTextSelectionModalState();
}

class _TerminalTextSelectionModalState
    extends ConsumerState<TerminalTextSelectionModal> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _extractedText = '';
  List<String> _lines = [];
  String _searchQuery = '';
  int _matchCount = 0;
  bool _wrapLines = true;
  bool _filterOnlyMatches = false;

  @override
  void initState() {
    super.initState();
    _extractText();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _extractText() {
    final buffer = widget.terminal.buffer;
    final linesList = <String>[];
    for (var i = 0; i < buffer.lines.length; i++) {
      linesList.add(buffer.lines[i].toString().trimRight());
    }
    while (linesList.isNotEmpty && linesList.last.isEmpty) {
      linesList.removeLast();
    }
    _lines = linesList;
    _extractedText = linesList.join('\n');
    _updateSearchMatches();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.trim();
      _updateSearchMatches();
    });
  }

  void _updateSearchMatches() {
    if (_searchQuery.isEmpty) {
      _matchCount = 0;
      return;
    }
    final q = _searchQuery.toLowerCase();
    int count = 0;
    for (final line in _lines) {
      int idx = 0;
      final lineLower = line.toLowerCase();
      while ((idx = lineLower.indexOf(q, idx)) != -1) {
        count++;
        idx += q.length;
      }
    }
    _matchCount = count;
  }

  String get _displayedText {
    if (_searchQuery.isEmpty || !_filterOnlyMatches) {
      return _extractedText;
    }
    final q = _searchQuery.toLowerCase();
    final matchingLines = _lines
        .where((l) => l.toLowerCase().contains(q))
        .toList();
    return matchingLines.join('\n');
  }

  Future<void> _copyText(String text, String successMsg) async {
    HapticFeedback.lightImpact();
    if (text.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  LucideIcons.check,
                  color: Colors.greenAccent,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(successMsg)),
              ],
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
            backgroundColor: const Color(0xFF1E2230),
          ),
        );
      }
    }
  }

  void _copyAll() {
    _copyText(
      _extractedText,
      'Весь вывод терминала скопирован (${_lines.length} строк)',
    );
  }

  void _copyLastNLines(int n) {
    if (_lines.isEmpty) return;
    final startIndex = (_lines.length - n).clamp(0, _lines.length);
    final subset = _lines.sublist(startIndex).join('\n');
    _copyText(
      subset,
      'Последние ${_lines.length - startIndex} строк скопированы',
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final displayedText = _displayedText;

    return Container(
      height: mediaQuery.size.height * 0.90,
      decoration: const BoxDecoration(
        color: Color(0xFF0F1219),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        border: Border(
          top: BorderSide(color: Color(0x3322D3EE), width: 1.2),
          left: BorderSide(color: Color(0x1AFFFFFF), width: 0.5),
          right: BorderSide(color: Color(0x1AFFFFFF), width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Handle bar
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 8, bottom: 6),
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 12, 6),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.cyanAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.cyanAccent.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Icon(
                      LucideIcons.copy,
                      size: 16,
                      color: Colors.cyanAccent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Копирование текста терминала',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '${widget.title} • ${_lines.length} строк • Удерживайте для выделения',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: Colors.white54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _wrapLines
                          ? LucideIcons.text_wrap
                          : LucideIcons.fold_horizontal,
                      size: 16,
                      color: _wrapLines ? Colors.cyanAccent : Colors.white60,
                    ),
                    tooltip: _wrapLines
                        ? 'Перенос строк: Вкл'
                        : 'Перенос строк: Выкл',
                    onPressed: () => setState(() => _wrapLines = !_wrapLines),
                  ),
                  IconButton(
                    icon: const Icon(
                      LucideIcons.x,
                      size: 18,
                      color: Colors.white60,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Quick Copy Action Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Row(
                children: [
                  _buildQuickChip(
                    icon: LucideIcons.copy,
                    label: 'Скопировать всё',
                    color: Colors.cyanAccent,
                    onTap: _copyAll,
                  ),
                  const SizedBox(width: 6),
                  _buildQuickChip(
                    icon: LucideIcons.arrow_down_to_line,
                    label: 'Последние 25 строк',
                    color: const Color(0xFF38BDF8),
                    onTap: () => _copyLastNLines(25),
                  ),
                  const SizedBox(width: 6),
                  _buildQuickChip(
                    icon: LucideIcons.list_collapse,
                    label: 'Последние 50 строк',
                    color: const Color(0xFF818CF8),
                    onTap: () => _copyLastNLines(50),
                  ),
                  if (_searchQuery.isNotEmpty && _matchCount > 0) ...[
                    const SizedBox(width: 6),
                    _buildQuickChip(
                      icon: _filterOnlyMatches
                          ? LucideIcons.x
                          : LucideIcons.search,
                      label: _filterOnlyMatches
                          ? 'Показать всё'
                          : 'Только найденное',
                      color: Colors.amberAccent,
                      onTap: () => setState(
                        () => _filterOnlyMatches = !_filterOnlyMatches,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
              child: Container(
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _searchQuery.isNotEmpty
                        ? Colors.cyanAccent.withValues(alpha: 0.45)
                        : Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(
                        LucideIcons.search,
                        size: 14,
                        color: Colors.white38,
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.white,
                        ),
                        decoration: InputDecoration(
                          hintText:
                              'Поиск по тексту вывода (ошибки, url, ip)...',
                          hintStyle: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.white24,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 9,
                          ),
                        ),
                      ),
                    ),
                    if (_searchQuery.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          '$_matchCount совп.',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 10.5,
                            color: _matchCount > 0
                                ? Colors.cyanAccent
                                : Colors.redAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          _searchController.clear();
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(
                            LucideIcons.x,
                            size: 14,
                            color: Colors.white38,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Selectable Content Container
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF07090E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
                child: displayedText.isEmpty
                    ? Center(
                        child: Text(
                          _searchQuery.isNotEmpty
                              ? 'Ничего не найдено'
                              : 'Терминал пуст',
                          style: GoogleFonts.inter(
                            color: Colors.white24,
                            fontSize: 13,
                          ),
                        ),
                      )
                    : Scrollbar(
                        controller: _scrollController,
                        thumbVisibility: true,
                        child: SingleChildScrollView(
                          controller: _scrollController,
                          physics: const BouncingScrollPhysics(),
                          scrollDirection: Axis.vertical,
                          child: _wrapLines
                              ? SelectableLinkify(
                                  text: displayedText,
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 12,
                                    color: const Color(0xFFE2E8F0),
                                    height: 1.45,
                                  ),
                                  linkStyle: GoogleFonts.jetBrainsMono(
                                    fontSize: 12,
                                    color: Colors.cyanAccent,
                                    decoration: TextDecoration.underline,
                                    height: 1.45,
                                  ),
                                  onOpen: (link) async {
                                    final uri = Uri.tryParse(link.url);
                                    if (uri != null) {
                                      await launchUrl(
                                        uri,
                                        mode: LaunchMode.externalApplication,
                                      );
                                    }
                                  },
                                  showCursor: true,
                                  cursorColor: Colors.cyanAccent,
                                  contextMenuBuilder: (context, editableTextState) {
                                    return AdaptiveTextSelectionToolbar.editableText(
                                      editableTextState: editableTextState,
                                    );
                                  },
                                )
                              : SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  child: SelectableLinkify(
                                    text: displayedText,
                                    style: GoogleFonts.jetBrainsMono(
                                      fontSize: 12,
                                      color: const Color(0xFFE2E8F0),
                                      height: 1.45,
                                    ),
                                    linkStyle: GoogleFonts.jetBrainsMono(
                                      fontSize: 12,
                                      color: Colors.cyanAccent,
                                      decoration: TextDecoration.underline,
                                      height: 1.45,
                                    ),
                                    onOpen: (link) async {
                                      final uri = Uri.tryParse(link.url);
                                      if (uri != null) {
                                        await launchUrl(
                                          uri,
                                          mode: LaunchMode.externalApplication,
                                        );
                                      }
                                    },
                                    showCursor: true,
                                    cursorColor: Colors.cyanAccent,
                                    contextMenuBuilder:
                                        (context, editableTextState) {
                                          return AdaptiveTextSelectionToolbar.editableText(
                                            editableTextState:
                                                editableTextState,
                                          );
                                        },
                                  ),
                                ),
                        ),
                      ),
              ),
            ),

            // Bottom Actions Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.02),
                border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(
                        LucideIcons.copy,
                        size: 14,
                        color: Colors.cyanAccent,
                      ),
                      label: Text(
                        'Скопировать всё',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.cyanAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: Colors.cyanAccent.withValues(alpha: 0.3),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: _copyAll,
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    icon: const Icon(
                      LucideIcons.sparkles,
                      size: 14,
                      color: Colors.purpleAccent,
                    ),
                    label: Text(
                      'Анализ с ИИ',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.purpleAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: Colors.purpleAccent.withValues(alpha: 0.35),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      ref.read(rightChatPanelOpenProvider.notifier).state =
                          true;
                      ref
                          .read(aiProvider.notifier)
                          .askAI(
                            'Проанализируй вывод терминала и помоги разобраться в ошибках:\n\n```\n$_extractedText\n```',
                          );
                    },
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Закрыть',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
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

  Widget _buildQuickChip({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withValues(alpha: 0.3), width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

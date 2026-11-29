import 'package:flutter/material.dart';

/// Рендерит потоковый markdown, не перепарсивая уже завершённые блоки.
///
/// Текст делится на блоки по пустым строкам (вне ```-блоков кода и не внутри
/// списков). Все блоки, кроме последнего, мемоизируются: при добавлении новых
/// токенов перестраивается только «хвост», а не весь ответ.
class IncrementalMarkdown extends StatelessWidget {
  const IncrementalMarkdown({
    super.key,
    required this.text,
    required this.styleKey,
    required this.builder,
    this.minLength = 500,
  });

  final String text;

  /// Любое значение, которое меняется при смене оформления (цвета, режим).
  final Object styleKey;
  final Widget Function(String chunk) builder;

  /// Короткие тексты рендерим целиком — выигрыша от деления нет.
  final int minLength;

  static final RegExp _listOrIndent = RegExp(r'^(\s+|[-*+]\s|\d+[.)]\s|\|)');

  @visibleForTesting
  static List<String> splitBlocks(String text) {
    final lines = text.split('\n');
    final chunks = <String>[];
    final buf = <String>[];
    var inFence = false;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.trimLeft().startsWith('```')) inFence = !inFence;
      buf.add(line);

      if (!inFence && line.trim().isEmpty && buf.length > 1) {
        // Следующая непустая строка решает, можно ли тут резать.
        String? next;
        for (var j = i + 1; j < lines.length; j++) {
          if (lines[j].trim().isNotEmpty) {
            next = lines[j];
            break;
          }
        }
        if (next != null && !_listOrIndent.hasMatch(next)) {
          chunks.add(buf.join('\n').trimRight());
          buf.clear();
        }
      }
    }
    if (buf.isNotEmpty) chunks.add(buf.join('\n'));
    return chunks;
  }

  @override
  Widget build(BuildContext context) {
    if (text.length < minLength) return builder(text);
    final chunks = splitBlocks(text);
    if (chunks.length <= 1) return builder(text);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < chunks.length - 1; i++) ...[
          _MemoMarkdownBlock(
            key: ValueKey('md_$i'),
            text: chunks[i],
            styleKey: styleKey,
            builder: builder,
          ),
          const SizedBox(height: 8),
        ],
        builder(chunks.last),
      ],
    );
  }
}

class _MemoMarkdownBlock extends StatefulWidget {
  const _MemoMarkdownBlock({
    super.key,
    required this.text,
    required this.styleKey,
    required this.builder,
  });

  final String text;
  final Object styleKey;
  final Widget Function(String chunk) builder;

  @override
  State<_MemoMarkdownBlock> createState() => _MemoMarkdownBlockState();
}

class _MemoMarkdownBlockState extends State<_MemoMarkdownBlock> {
  Widget? _built;
  String? _text;
  Object? _styleKey;

  @override
  Widget build(BuildContext context) {
    if (_built == null ||
        _text != widget.text ||
        _styleKey != widget.styleKey) {
      _text = widget.text;
      _styleKey = widget.styleKey;
      _built = RepaintBoundary(child: widget.builder(widget.text));
    }
    // Тот же экземпляр виджета — Flutter не перестраивает поддерево.
    return _built!;
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:re_highlight/languages/all.dart';
import 'package:re_highlight/re_highlight.dart';
import 'package:re_highlight/styles/atom-one-dark.dart';
import 'package:re_highlight/styles/atom-one-light.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/glass_tokens.dart';

/// Shared singleton `re_highlight` engine with all built-in languages
/// registered once (replaces duplicate `flutter_highlight` dependency).
class _ReHighlightEngine {
  static final Highlight instance = Highlight()
    ..registerLanguages(builtinAllLanguages);

  static final Map<String, TextStyle> darkTheme = {
    ...atomOneDarkTheme,
    'root': (atomOneDarkTheme['root'] ?? const TextStyle())
        .copyWith(backgroundColor: Colors.transparent),
  };

  static final Map<String, TextStyle> lightTheme = {
    ...atomOneLightTheme,
    'root': (atomOneLightTheme['root'] ?? const TextStyle())
        .copyWith(backgroundColor: Colors.transparent),
  };

  static String? normalizeLanguage(String? raw) {
    final lang = raw?.trim().toLowerCase();
    if (lang == null || lang.isEmpty || lang == 'plaintext' || lang == 'text') {
      return null;
    }
    const aliases = <String, String>{
      'ts': 'typescript',
      'tsx': 'typescript',
      'js': 'javascript',
      'jsx': 'javascript',
      'py': 'python',
      'sh': 'bash',
      'shell': 'bash',
      'zsh': 'bash',
      'yml': 'yaml',
      'kt': 'kotlin',
      'kts': 'kotlin',
      'rs': 'rust',
      'md': 'markdown',
      'rb': 'ruby',
      'cs': 'csharp',
      'c++': 'cpp',
      'h': 'cpp',
      'hpp': 'cpp',
    };
    final mapped = aliases[lang] ?? lang;
    return builtinAllLanguages.containsKey(mapped) ? mapped : null;
  }
}

/// Lightweight, unified syntax-highlighted code text view powered by
/// `re_highlight` (the same engine used by `code_forge`).
class ReHighlightCodeView extends StatelessWidget {
  const ReHighlightCodeView({
    super.key,
    required this.code,
    this.language,
    required this.isDark,
    required this.textStyle,
  });

  final String code;
  final String? language;
  final bool isDark;
  final TextStyle textStyle;

  TextSpan? _highlightWithRust(
    String rawCode,
    String? rawLang,
    Map<String, TextStyle> theme,
  ) {
    final lang = rawLang?.trim().toLowerCase() ?? '';
    if (lang.isEmpty || !QuantumCoreBridge.instance.isAvailable) return null;

    TextStyle resolve(List<String> keys) {
      for (final k in keys) {
        final s = theme[k];
        if (s != null) return textStyle.merge(s);
      }
      return textStyle;
    }

    final styles = <TextStyle>[
      textStyle,
      resolve(const ['comment']),
      resolve(const ['string']),
      resolve(const ['number']),
      resolve(const ['keyword']),
      resolve(const ['type', 'title.class', 'class', 'built_in']),
      resolve(const ['title.function', 'title', 'section']),
      resolve(const ['meta', 'symbol', 'decorator']),
      resolve(const ['literal', 'keyword']),
      resolve(const ['built_in', 'type', 'keyword']),
      resolve(const ['attr', 'attribute', 'property', 'variable']),
    ];

    final lines = rawCode.split('\n');
    final spans = <InlineSpan>[];
    for (var li = 0; li < lines.length; li++) {
      final line = lines[li];
      if (li > 0) spans.add(const TextSpan(text: '\n'));
      if (line.isEmpty) continue;
      final packed = QuantumCoreBridge.instance.highlightLinePackedSync(
        lang,
        line,
      );
      if (packed == null) return null;
      if (packed.isEmpty) {
        spans.add(TextSpan(text: line, style: textStyle));
        continue;
      }
      var cursor = 0;
      for (var i = 0; i + 2 < packed.length; i += 3) {
        final start = packed[i];
        final end = packed[i + 1];
        final kind = packed[i + 2];
        if (start < cursor || start >= line.length || end <= start || end > line.length) {
          continue;
        }
        if (start > cursor) {
          spans.add(TextSpan(text: line.substring(cursor, start), style: textStyle));
        }
        spans.add(
          TextSpan(
            text: line.substring(start, end),
            style: kind < styles.length ? styles[kind] : textStyle,
          ),
        );
        cursor = end;
      }
      if (cursor < line.length) {
        spans.add(TextSpan(text: line.substring(cursor), style: textStyle));
      }
    }
    return TextSpan(style: textStyle, children: spans);
  }

  @override
  Widget build(BuildContext context) {
    final theme = isDark
        ? _ReHighlightEngine.darkTheme
        : _ReHighlightEngine.lightTheme;
    final lang = _ReHighlightEngine.normalizeLanguage(language);

    TextSpan? highlighted;
    if (code.isNotEmpty) {
      highlighted = _highlightWithRust(code, language ?? lang, theme);
      if (highlighted == null) {
        try {
          final result = lang != null
              ? _ReHighlightEngine.instance.highlight(code: code, language: lang)
              : _ReHighlightEngine.instance.highlightAuto(code);
          final renderer = TextSpanRenderer(textStyle, theme);
          result.render(renderer);
          highlighted = renderer.span;
        } catch (_) {
          highlighted = null;
        }
      }
    }

    return Text.rich(
      highlighted ?? TextSpan(text: code, style: textStyle),
      style: textStyle,
    );
  }
}

/// Terminal-styled code block with language label and copy button.
class CodeBlock extends StatelessWidget {
  const CodeBlock({super.key, required this.code, this.language});

  final String code;
  final String? language;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: tokens.terminalSurface,
        borderRadius: BorderRadius.circular(tokens.radiusSm),
        border: Border.all(color: tokens.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: tokens.glassBorder)),
            ),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    (language == null || language!.isEmpty) ? 'code' : language!,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: AppTheme.mono(
                      fontSize: 11,
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Clipboard.setData(ClipboardData(text: code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          AppLocalizations.of(context)!.scrCodeCopiedToClipboard7b46fa,
                        ),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.copy_rounded,
                      size: 14,
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: .horizontal,
            padding: const EdgeInsets.all(12),
            child: SelectionArea(
              child: ReHighlightCodeView(
                code: code,
                language: language,
                isDark: isDark,
                textStyle: AppTheme.mono(fontSize: 12.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

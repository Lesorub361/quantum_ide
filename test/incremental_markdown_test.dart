import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/incremental_markdown.dart';

void main() {
  group('IncrementalMarkdown.splitBlocks (zero-regex linear scanner)', () {
    test('handles empty and short single-block inputs', () {
      expect(IncrementalMarkdown.splitBlocks(''), equals(['']));
      expect(IncrementalMarkdown.splitBlocks('hello'), equals(['hello']));
      expect(
        IncrementalMarkdown.splitBlocks('line 1\nline 2'),
        equals(['line 1\nline 2']),
      );
    });

    test('splits paragraphs on blank lines while preserving fenced code blocks', () {
      final md = [
        '## Header',
        '',
        'Paragraph one.',
        '',
        '```dart',
        'void main() {',
        '',
        '  final x = 1;',
        '}',
        '```',
        '',
        'Tail paragraph.',
      ].join('\n');

      final chunks = IncrementalMarkdown.splitBlocks(md);
      expect(chunks, hasLength(4));
      expect(chunks[0], '## Header');
      expect(chunks[1], 'Paragraph one.');
      expect(chunks[2], contains('final x = 1;'));
      expect(chunks[2], contains('```dart'));
      expect(chunks[3], 'Tail paragraph.');
    });

    test('keeps lists, numbered entries, indents, and tables attached', () {
      final md = [
        'Intro:',
        '',
        '- bullet one',
        '- bullet two',
        '',
        '1. first',
        '2) second',
        '',
        '| a | b |',
        '|---|---|',
        '',
        'After list.',
      ].join('\n');

      final chunks = IncrementalMarkdown.splitBlocks(md);
      expect(chunks, hasLength(2));
      expect(chunks[0], contains('- bullet one'));
      expect(chunks[0], contains('1. first'));
      expect(chunks[0], contains('2) second'));
      expect(chunks[0], contains('| a | b |'));
      expect(chunks[1], 'After list.');
    });

    test('keeps CRLF and indented code fences intact', () {
      const md = 'Intro line\r\n\r\n  ```rust\r\nfn a() {}\r\n\r\nfn b() {}\r\n  ```\r\n\r\nDone.';
      final chunks = IncrementalMarkdown.splitBlocks(md);
      expect(chunks, hasLength(2));
      expect(chunks[0], contains('Intro line'));
      expect(chunks[0], contains('fn b() {}'));
      expect(chunks[1], 'Done.');
    });
  });
}

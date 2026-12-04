import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_ide/features/providers/data/think_tag_splitter.dart';

({String text, String reasoning}) run(List<String> chunks) {
  final s = ThinkTagSplitter();
  final text = StringBuffer();
  final reasoning = StringBuffer();
  for (final c in chunks) {
    final r = s.feed(c);
    text.write(r.text);
    reasoning.write(r.reasoning);
  }
  final tail = s.flush();
  text.write(tail.text);
  reasoning.write(tail.reasoning);
  return (text: text.toString(), reasoning: reasoning.toString());
}

void main() {
  test('plain text passes through', () {
    final r = run(['Hello ', 'world']);
    expect(r.text, 'Hello world');
    expect(r.reasoning, '');
  });

  test('splits think block in one chunk', () {
    final r = run(['<think>plan</think>answer']);
    expect(r.reasoning, 'plan');
    expect(r.text, 'answer');
  });

  test('handles tags split across chunks', () {
    final r = run(['<thi', 'nk>pla', 'n</th', 'ink>ans', 'wer']);
    expect(r.reasoning, 'plan');
    expect(r.text, 'answer');
  });

  test('does not swallow a lone angle bracket', () {
    final r = run(['a < b', ' and c <', 'div>']);
    expect(r.text, 'a < b and c <div>');
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/core/services/workspace_path_resolver.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_genui_surface.dart';
import 'package:quantum_ide/features/providers/data/anthropic_provider.dart';
import 'package:quantum_ide/features/providers/data/gemini_provider.dart';

void main() {
  group('AnthropicProvider.convertMessages', () {
    test('coalesces parallel tool results into one user turn', () {
      final msgs = [
        const ChatMessage(id: 's0', role: MessageRole.system, content: 'SYS'),
        const ChatMessage(id: 'u1', role: MessageRole.user, content: 'Inspect'),
        const ChatMessage(
          id: 'a1',
          role: MessageRole.assistant,
          content: '',
          toolCalls: [
            ToolCallInfo(id: 'c1', name: 'readFile', argumentsJson: '{"path":"a.dart"}'),
            ToolCallInfo(id: 'c2', name: 'readFile', argumentsJson: '{"path":"b.dart"}'),
          ],
        ),
        const ChatMessage(
          id: 't1',
          role: MessageRole.tool,
          toolCallId: 'c1',
          toolName: 'readFile',
          content: 'content A',
        ),
        const ChatMessage(
          id: 't2',
          role: MessageRole.tool,
          toolCallId: 'c2',
          toolName: 'readFile',
          content: 'content B',
        ),
      ];

      final (sys, out) = AnthropicProvider.convertMessages(msgs, null);
      expect(sys, 'SYS');
      expect(out.length, 3);
      expect(out[2]['role'], 'user');
      final blocks = out[2]['content'] as List;
      expect(blocks.length, 2);
      expect(blocks[0]['type'], 'tool_result');
      expect(blocks[0]['tool_use_id'], 'c1');
      expect(blocks[1]['type'], 'tool_result');
      expect(blocks[1]['tool_use_id'], 'c2');
    });

    test('serializes imageDataUrls and keeps mid-turn system out of cached top system', () {
      final msgs = [
        const ChatMessage(id: 's0', role: MessageRole.system, content: 'ROOT_SYS'),
        const ChatMessage(
          id: 'u1',
          role: MessageRole.user,
          content: 'See screenshot',
          imageDataUrls: ['data:image/png;base64,AAAA'],
        ),
        const ChatMessage(id: 'a1', role: MessageRole.assistant, content: 'Looking...'),
        const ChatMessage(
          id: 's_mid',
          role: MessageRole.system,
          content: 'Continue calling tools.',
        ),
      ];

      final (sys, out) = AnthropicProvider.convertMessages(msgs, null);
      expect(sys, 'ROOT_SYS');
      expect(sys, isNot(contains('Continue calling tools')));
      final userBlocks = out[0]['content'] as List;
      expect(userBlocks.any((b) => b['type'] == 'image'), isTrue);
    });
  });

  group('GeminiProvider.convertMessages', () {
    test('coalesces functionResponse parts and echoes thoughtSignature', () {
      final msgs = [
        const ChatMessage(id: 's0', role: MessageRole.system, content: 'SYS'),
        const ChatMessage(id: 'u1', role: MessageRole.user, content: 'Go'),
        const ChatMessage(
          id: 'a1',
          role: MessageRole.assistant,
          content: '',
          toolCalls: [
            ToolCallInfo(
              id: 'c1',
              name: 'readFile',
              argumentsJson: '{"path":"a.dart"}',
              thoughtSignature: 'sig-123',
            ),
            ToolCallInfo(
              id: 'c2',
              name: 'grepInFiles',
              argumentsJson: '{"query":"foo"}',
            ),
          ],
        ),
        const ChatMessage(
          id: 't1',
          role: MessageRole.tool,
          toolCallId: 'c1',
          toolName: 'readFile',
          content: 'ok1',
        ),
        const ChatMessage(
          id: 't2',
          role: MessageRole.tool,
          toolCallId: 'c2',
          toolName: 'grepInFiles',
          content: 'ok2',
        ),
      ];

      final (sys, contents) = GeminiProvider.convertMessages(msgs, null);
      expect(sys, 'SYS');
      expect(contents.length, 3);
      final modelParts = contents[1]['parts'] as List;
      expect(modelParts.first['thoughtSignature'], 'sig-123');
      final toolTurn = contents[2];
      expect(toolTurn['role'], 'user');
      final toolParts = toolTurn['parts'] as List;
      expect(toolParts.length, 2);
      expect(toolParts[0]['functionResponse']['name'], 'readFile');
      expect(toolParts[1]['functionResponse']['name'], 'grepInFiles');
    });

    test('serializes imageDataUrls as inlineData', () {
      final msgs = [
        const ChatMessage(
          id: 'u1',
          role: MessageRole.user,
          content: 'Check UI',
          imageDataUrls: ['data:image/jpeg;base64,/9j/4AAQ'],
        ),
      ];
      final (_, contents) = GeminiProvider.convertMessages(msgs, null);
      final parts = contents.single['parts'] as List;
      expect(
        parts.any(
          (p) =>
              p['inlineData'] != null &&
              p['inlineData']['mimeType'] == 'image/jpeg',
        ),
        isTrue,
      );
    });
  });

  group('WorkspacePathResolver symlink escape guard', () {
    test('rejects symlink pointing outside workspace root', () {
      final tmp = Directory.systemTemp.createTempSync('qide_ws_test_');
      try {
        final wsDir = Directory(p.join(tmp.path, 'workspace'))..createSync();
        final outsideFile = File(p.join(tmp.path, 'secret.txt'))
          ..writeAsStringSync('secret');
        final link = Link(p.join(wsDir.path, 'escape.txt'))
          ..createSync(outsideFile.path);
        expect(link.existsSync(), isTrue);

        final resolver = WorkspacePathResolver(wsDir.path);
        expect(
          () => resolver.toHostPath('escape.txt'),
          throwsA(isA<WorkspacePathException>()),
        );
      } finally {
        tmp.deleteSync(recursive: true);
      }
    });
  });

  group('RoxumGenUiPayload', () {
    test('extracts and strips ASK_USER_CARD and GENUI_SURFACE markers', () {
      const text =
          'Let us choose:\n'
          '[ASK_USER_CARD:{"title":"State management?","options":["Riverpod","Bloc"]}]\n'
          '[GENUI_SURFACE:{"kind":"metrics","title":"Benchmarks","metrics":[{"label":"grep","value":29,"display":"29 ms"}]}]';
      final payloads = RoxumGenUiPayload.extractFromText(text);
      expect(payloads.length, 2);
      expect(payloads[0].kind, 'choice');
      expect(payloads[0].title, 'State management?');
      expect(payloads[1].kind, 'metrics');
      expect(payloads[1].title, 'Benchmarks');
      expect(RoxumGenUiPayload.stripMarkers(text), 'Let us choose:');
    });
  });
}

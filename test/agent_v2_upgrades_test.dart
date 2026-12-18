import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/core/services/workspace_path_resolver.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_genui_surface.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_tool_catalog.dart';
import 'package:quantum_ide/features/providers/data/anthropic_provider.dart';
import 'package:quantum_ide/features/providers/data/gemini_provider.dart';
import 'package:quantum_ide/features/providers/data/openai_responses_provider.dart';
import 'package:quantum_ide/features/providers/domain/ai_provider.dart';

class _FakeSseAdapter implements HttpClientAdapter {
  _FakeSseAdapter(this.ssePayload);
  final String ssePayload;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody(
      Stream<Uint8List>.fromIterable([Uint8List.fromList(utf8.encode(ssePayload))]),
      200,
      headers: {
        Headers.contentTypeHeader: ['text/event-stream'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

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

  group('OpenAiResponsesProvider function_call deduplication', () {
    test('emits each function_call once even when item.id != item.call_id', () async {
      const sse =
          'data: {"type":"response.output_item.added","item":{"id":"fc_1","call_id":"call_1","type":"function_call","name":"readFile"}}\n\n'
          'data: {"type":"response.function_call_arguments.delta","item_id":"fc_1","delta":"{\\"filePath\\":\\"index.html\\"}"}\n\n'
          'data: {"type":"response.output_item.done","item":{"id":"fc_2","call_id":"call_2","type":"function_call","name":"projectOverview","arguments":"{\\"maxDepth\\":2}"}}\n\n'
          'data: {"type":"response.completed","response":{"usage":{"input_tokens":100,"output_tokens":20}}}\n\n';
      final dio = Dio()..httpClientAdapter = _FakeSseAdapter(sse);
      final provider = OpenAiResponsesProvider(
        configId: 'test-responses',
        baseUrl: 'https://example.test/v1',
        dio: dio,
      );
      final events = await provider
          .streamMessage(
            const ChatRequest(
              messages: [
                ChatMessage(id: 'u1', role: MessageRole.user, content: 'analyze'),
              ],
              model: 'z-ai/glm-5.3-flash-free',
              params: GenerationParams(),
            ),
          )
          .toList();
      final toolEvents = events.whereType<ToolCallsEvent>().toList();
      expect(toolEvents.length, 1);
      final calls = toolEvents.single.calls;
      expect(calls.length, 2);
      expect(calls[0].id, 'call_1');
      expect(calls[0].name, 'readFile');
      expect(calls[0].argumentsJson, '{"filePath":"index.html"}');
      expect(calls[1].id, 'call_2');
      expect(calls[1].name, 'projectOverview');
      expect(calls[1].argumentsJson, '{"maxDepth":2}');
    });
  });

  group('v1.8.1 Pro coding tools catalog', () {
    test('registers all 8 new coding tools cleanly', () {
      final names = agenticToolSpecs.map((s) => s.name).toSet();
      expect(
        names,
        containsAll([
          'applyPatch',
          'projectOverview',
          'importGraph',
          'formatCode',
          'inspectPackage',
          'inspectImage',
          'saveMemory',
          'recallMemory',
        ]),
      );
    });
  });
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_agent/quantum_agent.dart' as qa;
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/core/services/adb_device_service.dart';
import 'package:quantum_ide/core/services/asset_studio_service.dart';
import 'package:quantum_ide/core/services/workspace_backup_service.dart';
import 'package:quantum_ide/features/agent/data/agent_engine.dart';
import 'package:quantum_ide/core/services/runtime/resilient_http.dart';
import 'package:quantum_ide/core/services/workspace_path_resolver.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_agentic_tools.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_next_gen_tools.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/smart_model_router.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_genui_surface.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_modern_cards.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_pro_suite_tools.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_tool_catalog.dart';
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:quantum_ide/features/providers/data/anthropic_provider.dart';
import 'package:quantum_ide/features/providers/data/gemini_provider.dart';
import 'package:quantum_ide/features/providers/data/gemini_quota_service.dart';
import 'package:quantum_ide/features/providers/data/sse_parser.dart';
import 'package:quantum_ide/features/providers/data/openai_responses_provider.dart';
import 'package:quantum_ide/features/providers/domain/ai_provider.dart';
import 'package:quantum_ide/features/providers/domain/provider_types.dart';
import 'package:quantum_ide/features/local_models/data/local_openai_server_io.dart';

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

  group('LocalOpenAiServer security', () {
    test('always generates or preserves an API key', () {
      final server = LocalOpenAiServer.instance;
      server.updateApiKey(null);
      final generated = server.ensureApiKey();
      expect(generated, startsWith('qide-'));
      expect(server.ensureApiKey(), generated);
      server.updateApiKey(' test-key ');
      expect(server.ensureApiKey('test-key'), 'test-key');
      server.updateApiKey(null);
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

  group('v1.8.3 Agent & Preview Reliability Fixes', () {
    test('resilient_http never routes localhost or Connection refused to DoH', () {
      expect(isLoopbackHost('localhost'), isTrue);
      expect(isLoopbackHost('sub.localhost'), isTrue);
      expect(isLoopbackHost('127.0.0.1'), isTrue);
      expect(isLoopbackHost('::1'), isTrue);
      expect(isLoopbackHost('github.com'), isFalse);

      const refused = SocketException(
        'Connection failed',
        osError: OSError('Connection refused', 111),
      );
      const dnsFail = SocketException("Failed host lookup: 'github.com'");
      expect(shouldFallbackToDoh(dnsFail, 'localhost'), isFalse);
      expect(shouldFallbackToDoh(refused, 'localhost'), isFalse);
      expect(shouldFallbackToDoh(refused, 'example.com'), isFalse);
      expect(shouldFallbackToDoh(dnsFail, 'github.com'), isTrue);
      expect(shouldFallbackToDoh(TimeoutException('dns'), 'github.com'), isTrue);
    });

    test('startStaticWorkspaceServer serves workspace files and blocks traversal', () async {
      final tmp = await Directory.systemTemp.createTemp('quantum_static_srv_');
      try {
        await File(p.join(tmp.path, 'index.html'))
            .writeAsString('<!doctype html><html><body>Hello</body></html>');
        await File(p.join(tmp.path, 'style.css'))
            .writeAsString('body { color: green; }');

        await HttpOverrides.runZoned(() async {
          final server = await RoxumAgenticTools.startStaticWorkspaceServer(tmp.path);
          final client = HttpClient();
          try {
            final req = await client.get('127.0.0.1', server.port, '/index.html');
            final res = await req.close();
            expect(res.statusCode, HttpStatus.ok);
            expect(res.headers.contentType?.mimeType, 'text/html');
            final body = await utf8.decoder.bind(res).join();
            expect(body, contains('Hello'));

            final cssReq = await client.get('127.0.0.1', server.port, '/style.css');
            final cssRes = await cssReq.close();
            expect(cssRes.statusCode, HttpStatus.ok);
            expect(cssRes.headers.contentType?.mimeType, 'text/css');
            await cssRes.drain<void>();

            final missReq = await client.get('127.0.0.1', server.port, '/nope.js');
            final missRes = await missReq.close();
            expect(missRes.statusCode, HttpStatus.notFound);
            await missRes.drain<void>();

            final travReq = await client.get(
              '127.0.0.1',
              server.port,
              '/%2e%2e/secret.txt',
            );
            final travRes = await travReq.close();
            expect(
              travRes.statusCode,
              anyOf(HttpStatus.forbidden, HttpStatus.notFound),
            );
            await travRes.drain<void>();
          } finally {
            client.close(force: true);
            await server.close(force: true);
          }
        });
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('inspectStaticWebWorkspace catches broken local assets & WebView sync drift', () async {
      final tmp = await Directory.systemTemp.createTemp('quantum_web_verify_');
      try {
        await File(p.join(tmp.path, 'index.html')).writeAsString(
          '<!doctype html><html><head>'
          '<link rel="stylesheet" href="style.css">'
          '<link rel="stylesheet" href="missing.css">'
          '</head><body><script src="script.js"></script></body></html>',
        );
        await File(p.join(tmp.path, 'style.css')).writeAsString('body { margin: 0; }');
        await File(p.join(tmp.path, 'script.js')).writeAsString('const ok = 1;');

        final wwwDir = Directory(
          p.join(tmp.path, '.quantum_android_apk', 'app', 'src', 'main', 'assets', 'www'),
        );
        await wwwDir.create(recursive: true);
        await File(p.join(wwwDir.path, 'index.html')).writeAsString('<html>old</html>');

        final res = await RoxumAgenticTools.inspectStaticWebWorkspace(tmp.path);
        expect(res.ok, isFalse);
        expect(res.errors, contains(contains('missing.css')));
        expect(res.warnings, contains(contains('[sync] index.html differs')));
        expect(res.jsFiles, contains('script.js'));
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('checkKotlinCommonImports catches missing android.content.Intent import', () {
      const broken = '''
package com.example.test4
import android.webkit.WebView
class MainActivity {
    fun open(url: String) {
        val i = Intent(Intent.ACTION_VIEW, Uri.parse(url))
    }
}
''';
      final issues = RoxumAgenticTools.checkKotlinCommonImports('MainActivity.kt', broken);
      expect(issues.length, 2);
      expect(issues.join('\n'), contains('android.content.Intent'));
      expect(issues.join('\n'), contains('android.net.Uri'));

      const fixed = '''
package com.example.test4
import android.content.Intent
import android.net.Uri
class MainActivity {
    fun open(url: String) {
        val i = Intent(Intent.ACTION_VIEW, Uri.parse(url))
    }
}
''';
      expect(RoxumAgenticTools.checkKotlinCommonImports('MainActivity.kt', fixed), isEmpty);
    });

    test('non-coding tools are deferred and preview tools render rich preview cards', () {
      expect(isAgenticToolDeferredByDefault('update_agent_soul'), isTrue);
      expect(isAgenticToolDeferredByDefault('learn_user_preference'), isTrue);
      expect(isAgenticToolDeferredByDefault('remember_fact'), isTrue);
      expect(isAgenticToolDeferredByDefault('schedule_task'), isTrue);
      expect(isAgenticToolDeferredByDefault('get_current_time'), isTrue);
      expect(isAgenticToolDeferredByDefault('calculator'), isTrue);
      expect(isAgenticToolDeferredByDefault('captureWebPreview'), isTrue);
      expect(isAgenticToolDeferredByDefault('readFile'), isFalse);

      expect(isUiPreviewToolName('captureUiPreview'), isTrue);
      expect(isUiPreviewToolName('captureWebPreview'), isTrue);
      expect(isUiPreviewToolName('captureDeviceScreen'), isTrue);
      expect(isUiPreviewToolName('inspectImage'), isTrue);
      expect(isUiPreviewToolName('readFile'), isFalse);
    });
  });

  group('v1.8.4 DOM Layout Audit, grepInFiles & Kotlin Import Fixes', () {
    test('formatDomAuditReport detects unstyled duplicate decor images pushing h1 off-screen', () {
      final brokenJson = jsonEncode({
        'vw': 412,
        'vh': 915,
        'scrollW': 412,
        'scrollH': 2400,
        'sheetsReadable': 1,
        'heading': {
          'tag': 'h1',
          'text': 'Кубатурник и расчёт леса',
          'top': 945,
          'bottom': 1020,
          'height': 75,
          'opacity': 1.0,
          'display': 'block',
        },
        'brokenImages': const [],
        'largeFoldImages': [
          {
            'selector': 'div.decor-leaf.decor-leaf--tl > img',
            'src': 'images/lesorub/icon.jpg',
            'x': 0,
            'y': 64,
            'w': 412,
            'h': 412,
            'areaPct': 45,
            'pos': 'static',
            'parentPos': 'static',
            'overlapsHeading': false,
            'missingClasses': ['.decor-leaf', '.decor-leaf--tl'],
          },
          {
            'selector': 'div.decor-leaf.decor-leaf--tr > img',
            'src': 'images/lesorub/icon.jpg',
            'x': 0,
            'y': 476,
            'w': 412,
            'h': 412,
            'areaPct': 45,
            'pos': 'static',
            'parentPos': 'static',
            'overlapsHeading': false,
            'missingClasses': ['.decor-leaf', '.decor-leaf--tr'],
          },
        ],
        'duplicateLargeImages': [
          {'src': 'images/lesorub/icon.jpg', 'count': 2},
        ],
        'overflowEls': const [],
      });

      final report = RoxumAgenticTools.formatDomAuditReport(
        brokenJson,
        consoleErrors: const ['TypeError: null is not an object'],
      );
      expect(report, contains('LAYOUT/RUNTIME ISSUE(S) DETECTED'));
      expect(report, contains('JS console: TypeError: null is not an object'));
      expect(report, contains('pushed BELOW the initial viewport'));
      expect(report, contains('Unstyled large image above the fold'));
      expect(report, contains('.decor-leaf'));
      expect(report, contains('Duplicate large image above the fold'));

      final cleanJson = jsonEncode({
        'vw': 412,
        'vh': 915,
        'scrollW': 412,
        'scrollH': 1800,
        'sheetsReadable': 1,
        'heading': {
          'tag': 'h1',
          'text': 'Кубатурник и расчёт леса',
          'top': 120,
          'bottom': 190,
          'height': 70,
          'opacity': 1.0,
          'display': 'block',
        },
        'brokenImages': const [],
        'largeFoldImages': const [],
        'duplicateLargeImages': const [],
        'overflowEls': const [],
      });
      expect(
        RoxumAgenticTools.formatDomAuditReport(cleanJson),
        '[DOM Layout Audit (412x915)]: OK (0 console errors, 0 broken images, 0 overflow, <h1> visible at y=120px).',
      );
    });

    test('checkKotlinCommonImports catches mixed qualified and unqualified Intent usage', () {
      const mixed = '''
package com.example.test4
import android.webkit.WebView
class MainActivity {
    fun open(url: String) {
        val i = android.content.Intent(Intent.ACTION_VIEW, android.net.Uri.parse(url))
    }
}
''';
      final issues = RoxumAgenticTools.checkKotlinCommonImports('MainActivity.kt', mixed);
      expect(issues, ['MainActivity.kt: uses `Intent` without `import android.content.Intent`']);

      const allFqcn = '''
package com.example.test4
class MainActivity {
    fun open(url: String) {
        val i = android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse(url))
    }
}
''';
      expect(RoxumAgenticTools.checkKotlinCommonImports('MainActivity.kt', allFqcn), isEmpty);
    });
  });

  group('v1.9.0 2027 Pro Suite Tools', () {
    test('parseAndroidUiTreeXml extracts clickable elements & tap center coordinates', () {
      const xml = '''
<hierarchy rotation="0">
  <node index="0" text="" resource-id="" class="android.widget.FrameLayout" clickable="false" bounds="[0,0][1080,2400]">
    <node index="1" text="Скачать APK" resource-id="com.wood.calc:id/btn_dl" class="android.widget.Button" clickable="true" enabled="true" bounds="[100,1000][500,1200]" />
    <node index="2" text="Отмена" content-desc="cancel_btn" resource-id="" class="android.widget.TextView" clickable="false" bounds="[600,1000][800,1200]" />
  </node>
</hierarchy>
''';
      final all = RoxumProSuite.parseAndroidUiTreeXml(xml);
      expect(all, contains('(cx=300, cy=1100)'));
      expect(all, contains('text="Скачать APK"'));
      expect(all, contains('id="btn_dl"'));
      expect(all, contains('(cx=700, cy=1100)'));

      final filtered = RoxumProSuite.parseAndroidUiTreeXml(xml, filterText: 'скачать');
      expect(filtered, contains('btn_dl'));
      expect(filtered, isNot(contains('cancel_btn')));
    });

    test('inspectApkFile decodes APK, lists ABIs, DEX, and flags debug signing', () async {
      if (!QuantumCoreBridge.instance.isAvailable) return;
      final tmp = await Directory.systemTemp.createTemp('quantum_apk_inspect_');
      try {
        final srcDir = Directory(p.join(tmp.path, 'apk_src'));
        await Directory(p.join(srcDir.path, 'lib', 'arm64-v8a')).create(recursive: true);
        await Directory(p.join(srcDir.path, 'assets', 'www')).create(recursive: true);
        await Directory(p.join(srcDir.path, 'META-INF')).create(recursive: true);
        await File(p.join(srcDir.path, 'AndroidManifest.xml')).writeAsBytes([1, 2, 3, 4]);
        await File(p.join(srcDir.path, 'resources.arsc')).writeAsBytes(List.filled(8, 0));
        await File(p.join(srcDir.path, 'classes.dex')).writeAsBytes(List.filled(16, 1));
        await File(p.join(srcDir.path, 'lib', 'arm64-v8a', 'libapp.so')).writeAsBytes(List.filled(32, 2));
        await File(p.join(srcDir.path, 'assets', 'www', 'index.html')).writeAsBytes(utf8.encode('<html></html>'));
        await File(p.join(srcDir.path, 'META-INF', 'CERT.RSA')).writeAsBytes(latin1.encode('CN=Android Debug,O=Android'));

        final apkPath = p.join(tmp.path, 'app-debug.apk');
        final zipped = await QuantumCoreBridge.instance.zipCreate(
          sources: [srcDir.path],
          outputZip: apkPath,
          baseDir: srcDir.path,
        );
        expect(zipped?.ok, isTrue);

        final report = await RoxumProSuite.inspectApkFile(apkPath);
        expect(report, contains('ABIs: arm64-v8a'));
        expect(report, contains('DEX: 1 file(s)'));
        expect(report, contains('DEBUG-SIGNED'));
        expect(report, contains('WebView assets/www/: 1 file(s)'));
        expect(report, contains('lib/arm64-v8a/libapp.so'));
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('syncWebAssetsToAndroid copies changed files cleanly and respects dryRun', () async {
      final tmp = await Directory.systemTemp.createTemp('quantum_sync_web_');
      try {
        await Directory(p.join(tmp.path, '.quantum_android_apk', 'app', 'src', 'main', 'assets', 'www'))
            .create(recursive: true);
        await Directory(p.join(tmp.path, 'images')).create(recursive: true);
        await File(p.join(tmp.path, 'index.html')).writeAsString('<h1>New</h1>');
        await File(p.join(tmp.path, 'images', 'logo.png')).writeAsBytes([1, 2, 3, 4]);

        final dry = await RoxumProSuite.syncWebAssetsToAndroid(tmp.path, dryRun: true);
        expect(dry.ok, isTrue);
        expect(dry.copied, 2);
        expect(
          await File(p.join(tmp.path, '.quantum_android_apk/app/src/main/assets/www/index.html')).exists(),
          isFalse,
        );

        final synced = await RoxumProSuite.syncWebAssetsToAndroid(tmp.path);
        expect(synced.ok, isTrue);
        expect(synced.copied, 2);
        expect(
          await File(p.join(tmp.path, '.quantum_android_apk/app/src/main/assets/www/index.html')).readAsString(),
          '<h1>New</h1>',
        );

        final second = await RoxumProSuite.syncWebAssetsToAndroid(tmp.path);
        expect(second.copied, 0);
        expect(second.unchanged, 2);
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('semanticSearchWorkspace matches bilingual RU/EN concepts & camelCase tokens', () async {
      final tmp = await Directory.systemTemp.createTemp('quantum_sem_');
      try {
        await Directory(p.join(tmp.path, 'lib')).create(recursive: true);
        await File(p.join(tmp.path, 'lib', 'auth_service.dart')).writeAsString('''
class AuthService {
  Future<String?> refreshAccessToken() async => 'tok';
}
''');
        await File(p.join(tmp.path, 'lib', 'theme_helper.dart')).writeAsString('''
class ThemeHelper {
  void applyDarkPalette() {}
}
''');
        final res = await RoxumProSuite.semanticSearchWorkspace(
          tmp.path,
          'обновление токена авторизации',
        );
        expect(res, contains('lib/auth_service.dart'));
        expect(res, contains('refreshAccessToken'));
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('runSecurityAudit flags masked secrets, manifest flags & debug release signing', () async {
      final tmp = await Directory.systemTemp.createTemp('quantum_sec_');
      try {
        const fakeSecret = 'ghp_1234567890abcdefghijklmnop';
        await File(p.join(tmp.path, 'config.dart')).writeAsString("const tok = '$fakeSecret';\n");
        await File(p.join(tmp.path, 'AndroidManifest.xml')).writeAsString(
          '<application android:usesCleartextTraffic="true" android:debuggable="true"></application>',
        );
        await File(p.join(tmp.path, 'build.gradle.kts')).writeAsString('''
buildTypes {
  release {
    signingConfig = signingConfigs.getByName("debug")
  }
}
''');
        final res = await RoxumProSuite.runSecurityAudit(tmp.path);
        expect(res.critical, 1);
        expect(res.high, 3);
        expect(res.medium, 0);
        expect(res.report, contains('GitHub PAT'));
        expect(res.report, isNot(contains(fakeSecret)));
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('computeSizeReport finds dead images and computes baseline delta', () async {
      final tmp = await Directory.systemTemp.createTemp('quantum_size_');
      try {
        await Directory(p.join(tmp.path, 'images')).create(recursive: true);
        await File(p.join(tmp.path, 'index.html')).writeAsString('<img src="images/used.png">');
        await File(p.join(tmp.path, 'images', 'used.png')).writeAsBytes(List.filled(64, 1));
        await File(p.join(tmp.path, 'images', 'unused_old.jpg')).writeAsBytes(List.filled(200, 2));

        final r1 = await RoxumProSuite.computeSizeReport(tmp.path, saveBaseline: true);
        expect(r1, contains('Potentially unreferenced images (1 file(s)'));
        expect(r1, contains('images/unused_old.jpg'));

        await File(p.join(tmp.path, 'app.apk')).writeAsBytes(List.filled(2048, 3));
        final r2 = await RoxumProSuite.computeSizeReport(tmp.path);
        expect(r2, contains('Delta vs baseline:'));
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('parseGitHubRepoFromRemote handles HTTPS and SSH remotes & catalog registers 10 tools', () {
      expect(
        RoxumProSuite.parseGitHubRepoFromRemote('https://github.com/Lesorub361/quantum_ide.git'),
        (owner: 'Lesorub361', repo: 'quantum_ide'),
      );
      expect(
        RoxumProSuite.parseGitHubRepoFromRemote('git@github.com:Lesorub361/quantum_ide.git'),
        (owner: 'Lesorub361', repo: 'quantum_ide'),
      );
      for (final name in const [
        'webInteract',
        'androidUiTree',
        'apkInspect',
        'syncWebToAndroid',
        'semanticSearch',
        'lspCallHierarchy',
        'securityAudit',
        'dependencyAudit',
        'sizeDiff',
        'githubCi',
      ]) {
        expect(isAgenticToolDeferredByDefault(name), isTrue, reason: '$name should be deferred');
      }
      expect(isUiPreviewToolName('webInteract'), isTrue);
    });
  });

  group('Vision / safety screening fallback', () {
    test('stripSyntheticVisualFollowUps strips only synthetic preview images and preserves user photos', () {
      final userPhoto = ChatMessage(
        id: 'u-photo',
        role: MessageRole.user,
        content: 'Проверь мой макет',
        imageDataUrls: const ['data:image/png;base64,AAA='],
        createdAt: DateTime(2026),
      );
      final syntheticPreview = ChatMessage(
        id: 'syn-preview',
        role: MessageRole.user,
        content: '[Visual self-check — rendered UI preview]\nInspect carefully',
        imageDataUrls: const ['data:image/png;base64,BBB='],
        createdAt: DateTime(2026),
      );
      final messages = <qa.Message>[
        qa.Message.user(userPhoto.content, meta: userPhoto),
        qa.Message.user(syntheticPreview.content, meta: syntheticPreview),
      ];

      expect(AgentEngine.stripSyntheticVisualFollowUps(messages), isTrue);

      final keptUser = messages[0].meta as ChatMessage;
      expect(keptUser.imageDataUrls, ['data:image/png;base64,AAA=']);
      expect(keptUser.content, 'Проверь мой макет');

      final strippedPreview = messages[1].meta as ChatMessage;
      expect(strippedPreview.imageDataUrls, isEmpty);
      expect(messages[1].content, contains('[Visual self-check image omitted'));

      // Second pass returns false because no synthetic images remain.
      expect(AgentEngine.stripSyntheticVisualFollowUps(messages), isFalse);
    });
  });

  group('v2.0 Next-Gen tools', () {
    RoxumModelOption model(
      String id,
      String provider, {
      bool free = false,
      String key = 'k',
      String url = 'https://api.example.com/v1',
    }) => RoxumModelOption(
      id: id,
      name: id,
      provider: provider,
      url: url,
      apiKey: key,
      model: 'm-$id',
      method: RoxumToolCallingMethod.openAiCompatible,
      isFree: free,
    );

    test('FallbackChainBuilder is cost-safe and prefers other providers', () {
      final primary = model('p', 'OpenRouter', free: true);
      final chain = FallbackChainBuilder.build(
        primary: primary,
        available: [
          primary,
          model('paid', 'OpenAI'), // paid -> must never be picked for a free primary
          model('groq', 'Groq', free: true),
          model('or2', 'OpenRouter', free: true),
          model('nokey', 'Mistral', free: true, key: ''),
          model('local', 'Ollama', free: true, key: '', url: 'http://127.0.0.1:11434/v1'),
        ],
      );
      expect(chain.map((m) => m.id), ['groq', 'or2']);
    });

    test('FallbackChainBuilder allows paid backups for a paid primary and caps length', () {
      final primary = model('p', 'OpenAI');
      final chain = FallbackChainBuilder.build(
        primary: primary,
        available: [
          primary,
          model('a', 'Anthropic'),
          model('b', 'Groq', free: true),
          model('c', 'Mistral'),
        ],
        maxFallbacks: 2,
      );
      expect(chain.length, 2);
      expect(chain.map((m) => m.id), isNot(contains('p')));
      expect(FallbackChainBuilder.build(primary: primary, available: [primary], maxFallbacks: 2), isEmpty);
    });

    test('next-gen tools are registered, deferred, and previewable', () {
      for (final name in const ['repoMap', 'docsLookup', 'pixelDiff', 'crashAnalyze', 'mcpServe', 'stepCheckpoints', 'debugInspect', 'replaceSymbol']) {
        expect(agenticToolSpecs.any((s) => s.name == name), isTrue, reason: name);
        expect(isAgenticToolDeferredByDefault(name), isTrue, reason: name);
      }
      expect(isUiPreviewToolName('pixelDiff'), isTrue);
      expect(isAgenticWriteTool('mcpServe'), isTrue);
      expect(isAgenticWriteTool('stepCheckpoints'), isTrue);
      expect(isAgenticWriteTool('replaceSymbol'), isTrue);
      // Verify FFI bridge web-stub / model parsing contracts compile cleanly.
      expect(QuantumCoreBridge.instance, isNotNull);
      final axml = QcAxmlManifest.fromJson({
        'ok': true,
        'package': 'com.demo.app',
        'version_code': 42,
        'version_name': '2.0.0',
        'min_sdk': 24,
        'target_sdk': 36,
        'permissions': ['android.permission.INTERNET'],
      });
      expect(axml.packageName, 'com.demo.app');
      expect(axml.versionCode, 42);
      final gfi = QcGitFastInfo.fromJson({
        'ok': true,
        'is_repo': true,
        'branch': 'main',
        'head_sha': 'abc1234567',
        'short_sha': 'abc1234',
        'branches': ['main', 'dev'],
        'tracked_count': 12,
      });
      expect(gfi.branch, 'main');
      expect(gfi.trackedCount, 12);
    });

    test('RoxumNextGen.stepCheckpoints lists, diffs, and rolls back steps', () async {
      final tmp = await Directory.systemTemp.createTemp('quantum_ng_cp_');
      try {
        final f = File(p.join(tmp.path, 'main.dart'))..writeAsStringSync('step0\n');
        final mgr = qa.StepCheckpointManager(tmp.path, 'turn_demo');
        f.writeAsStringSync('step1\n');
        mgr.recordEdit(
          step: 1,
          relPath: 'main.dart',
          existedBefore: true,
          beforeContent: 'step0\n',
          afterContent: 'step1\n',
        );
        f.writeAsStringSync('step2\n');
        mgr.recordEdit(
          step: 2,
          relPath: 'main.dart',
          existedBefore: true,
          beforeContent: 'step1\n',
          afterContent: 'step2\n',
        );

        final listed = await RoxumNextGen.stepCheckpoints(tmp.path, action: 'list');
        expect(listed, contains('Шаг 1'));
        expect(listed, contains('Шаг 2'));

        final diff = await RoxumNextGen.stepCheckpoints(tmp.path, action: 'diff', step: 2);
        expect(diff, contains('+ step2'));

        final rolled = await RoxumNextGen.stepCheckpoints(tmp.path, action: 'rollback', step: 1);
        expect(rolled, contains('restored 1 file(s)'));
        expect(f.readAsStringSync(), 'step1\n');
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('crashAnalyze reads a saved log file and stays inside the workspace', () async {
      final tmp = await Directory.systemTemp.createTemp('quantum_crash_');
      try {
        await File(p.join(tmp.path, 'crash.log')).writeAsString(
          'E AndroidRuntime: FATAL EXCEPTION: main\n'
          'E AndroidRuntime: java.lang.IllegalStateException: boom\n'
          'E AndroidRuntime: \tat com.example.app.Main.run(Main.kt:5)\n',
        );
        final ok = await RoxumNextGen.crashAnalyze(tmp.path, source: 'file', file: 'crash.log');
        expect(ok, contains('IllegalStateException'));
        expect(ok, contains('com.example.app.Main.run'));
        final escape = await RoxumNextGen.crashAnalyze(tmp.path, source: 'file', file: '../../etc/passwd');
        expect(escape, contains('outside the workspace'));
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('repoMap focus surfaces relevant files first', () async {
      final tmp = await Directory.systemTemp.createTemp('quantum_repomap_');
      try {
        await Directory(p.join(tmp.path, 'lib')).create(recursive: true);
        for (var i = 0; i < 6; i++) {
          await File(p.join(tmp.path, 'lib', 'widget_$i.dart')).writeAsString('class Widget$i {}\n');
        }
        await File(p.join(tmp.path, 'lib', 'payment_gateway.dart'))
            .writeAsString('class PaymentGateway { void charge() {} }\n');
        final map = await RoxumNextGen.repoMap(tmp.path, focus: 'payment charge', maxFiles: 3);
        expect(map, contains('payment_gateway.dart'));
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('hybrid semanticSearch still finds the RU/EN concept and stays deterministic', () async {
      final tmp = await Directory.systemTemp.createTemp('quantum_hybrid_');
      try {
        await Directory(p.join(tmp.path, 'lib')).create(recursive: true);
        await File(p.join(tmp.path, 'lib', 'auth_service.dart')).writeAsString(
          'class AuthService {\n  Future<String?> refreshAccessToken() async => "t";\n}\n',
        );
        await File(p.join(tmp.path, 'lib', 'theme_helper.dart')).writeAsString(
          'class ThemeHelper {\n  void applyDarkPalette() {}\n}\n',
        );
        final a = await RoxumProSuite.semanticSearchWorkspace(tmp.path, 'refresh access token');
        final b = await RoxumProSuite.semanticSearchWorkspace(tmp.path, 'refresh access token');
        String stripCacheHits(String s) =>
            s.replaceAll(RegExp(r'cache hits: \d+'), 'cache hits: N');
        expect(stripCacheHits(a), stripCacheHits(b));
        expect(a.indexOf('lib/auth_service.dart'), lessThan(a.contains('theme_helper') ? a.indexOf('theme_helper') : 1 << 30));
        expect(a, contains('hybrid BM25'));
      } finally {
        await tmp.delete(recursive: true);
      }
    });
  });

  group('Gemini HTTP 400 fixes & quota tracker (v2.1.0)', () {
    test('convertTools strips forbidden JSON Schema fields and omits empty parameters', () {
      final converted = GeminiProvider.convertTools([
        const ProviderToolSpec(
          name: 'noArgs',
          description: 'Zero-arg tool',
          parameters: {'type': 'object', 'properties': {}, 'additionalProperties': false},
        ),
        const ProviderToolSpec(
          name: 'withArgs',
          description: 'Typed tool',
          parameters: {
            r'$schema': 'https://json-schema.org/draft/2020-12/schema',
            'type': 'object',
            'additionalProperties': false,
            'properties': {
              'path': {'type': ['string', 'null'], 'default': 'a.dart'},
              'items': {'type': 'array'},
            },
            'required': ['path', 'missing'],
          },
        ),
      ]);
      expect(converted[0].containsKey('parameters'), isFalse);
      final params = converted[1]['parameters'] as Map<String, dynamic>;
      expect(params.containsKey(r'$schema'), isFalse);
      expect(params.containsKey('additionalProperties'), isFalse);
      expect(params['required'], ['path']);
      final props = params['properties'] as Map<String, dynamic>;
      expect((props['path'] as Map)['type'], 'string');
      expect((props['path'] as Map)['nullable'], isTrue);
      expect((props['items'] as Map)['items'], {'type': 'string'});
    });

    test('thinkingConfigFor avoids budget 0 on pro/v3 and disables on 2.0/gemma', () {
      expect(GeminiProvider.thinkingConfigFor('gemini-2.5-pro', 'off'), isNull);
      expect(GeminiProvider.thinkingConfigFor('gemini-2.0-flash', 'high'), isNull);
      expect(GeminiProvider.thinkingConfigFor('gemma-3-27b-it', 'low'), isNull);
      expect(
        GeminiProvider.thinkingConfigFor('gemini-2.5-flash', 'off'),
        {'thinkingBudget': 0},
      );
      expect(
        GeminiProvider.thinkingConfigFor('gemini-2.5-pro', 'low'),
        {'thinkingBudget': 1024},
      );
    });

    test('readDioErrorMessage unwraps array-based Gemini SSE error bodies', () async {
      final body = ResponseBody.fromString(
        jsonEncode([
          {
            'error': {
              'code': 429,
              'status': 'RESOURCE_EXHAUSTED',
              'message': 'Quota exceeded for quota metric',
              'details': [
                {'retryDelay': '42s'},
              ],
            },
          },
        ]),
        429,
      );
      final err = DioException(
        requestOptions: RequestOptions(path: '/v1beta/models/gemini-2.5-flash:streamGenerateContent'),
        response: Response(
          requestOptions: RequestOptions(path: '/'),
          statusCode: 429,
          data: body,
        ),
        type: DioExceptionType.badResponse,
      );
      final msg = await readDioErrorMessage(err);
      expect(msg, contains('RESOURCE_EXHAUSTED'));
      expect(msg, contains('retry in 42s'));
      expect(GeminiQuotaTracker.parseRetryDelaySeconds(msg), 42);
    });

    test('GeminiQuotaTracker tracks RPM/RPD and cooldown', () {
      final tracker = GeminiQuotaTracker.instance..resetAllForTesting();
      tracker.recordRequest('models/gemini-2.5-flash');
      tracker.recordUsage('gemini-2.5-flash', 500);
      tracker.recordRateLimit('gemini-2.5-flash', retryAfterSeconds: 30);
      final snap = tracker.snapshotFor('gemini-2.5-flash');
      expect(snap.rpmUsed, 1);
      expect(snap.rpdUsed, 1);
      expect(snap.tpmUsed, 500);
      expect(snap.isRateLimited, isTrue);
    });
  });

  group('Workstation v2.1.0 services', () {
    test('AssetStudioService generates icons, palette, and optimizes oversized images', () async {
      if (!QuantumCoreBridge.instance.isAvailable) return;
      final tmp = await Directory.systemTemp.createTemp('quantum_asset_studio_');
      try {
        final iconPath = p.join(tmp.path, 'icon.png');
        final art = await QuantumCoreBridge.instance.imageGenerateArtwork(
          prompt: 'emerald geometric icon',
          aspectRatio: '1:1',
          outputPath: iconPath,
        );
        expect(art?.ok, isTrue);

        final res = await AssetStudioService.generateAppIcons(
          sourceImagePath: iconPath,
          workspacePath: tmp.path,
        );
        expect(res.generated.length, greaterThanOrEqualTo(10));
        expect(
          File(p.join(tmp.path, 'assets/generated_icons/playstore-512.png')).existsSync(),
          isTrue,
        );
        final ogBytes = await File(p.join(tmp.path, 'assets/generated_icons/web/og-image.png')).readAsBytes();
        final ogHdr = ByteData.sublistView(ogBytes, 16, 24);
        expect(ogHdr.getUint32(0), 1200);
        expect(ogHdr.getUint32(4), 630);

        final palette = await AssetStudioService.extractColorPalette(imagePath: iconPath);
        expect(palette, isNotEmpty);

        final opt = await AssetStudioService.optimizeWorkspaceImages(
          workspacePath: tmp.path,
          jpegQuality: 70,
          maxDimension: 512,
        );
        expect(opt.dryRun, isFalse);
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('WorkspaceBackupService zips cleanly, restores safely, and scaffolds templates', () async {
      final tmp = await Directory.systemTemp.createTemp('quantum_backup_');
      final restoreDir = await Directory.systemTemp.createTemp('quantum_restore_');
      try {
        await Directory(p.join(tmp.path, 'src')).create(recursive: true);
        await Directory(p.join(tmp.path, 'build')).create(recursive: true);
        await Directory(p.join(tmp.path, 'node_modules/pkg')).create(recursive: true);
        await File(p.join(tmp.path, 'src/main.dart')).writeAsString('void main() {}\n');
        await File(p.join(tmp.path, 'build/junk.bin')).writeAsString('skip me');
        await File(p.join(tmp.path, 'node_modules/pkg/a.js')).writeAsString('skip me');

        if (QuantumCoreBridge.instance.isAvailable) {
          final backup = await WorkspaceBackupService.createBackupZip(workspacePath: tmp.path);
          expect(backup.fileCount, 1);
          final restoredCount = await WorkspaceBackupService.restoreBackupZip(
            zipPath: backup.zipPath,
            targetDir: restoreDir.path,
          );
          expect(restoredCount, 1);
          expect(
            await File(p.join(restoreDir.path, 'src/main.dart')).readAsString(),
            'void main() {}\n',
          );
          expect(File(p.join(restoreDir.path, 'build/junk.bin')).existsSync(), isFalse);
        }

        final tplDir = await WorkspaceBackupService.scaffoldProductionTemplate(
          templateId: 'webview_apk',
          projectName: 'demo_app',
          parentDir: restoreDir.path,
        );
        expect(File(p.join(tplDir, 'index.html')).existsSync(), isTrue);
        expect(File(p.join(tplDir, 'sync_www.sh')).existsSync(), isTrue);

        final parsed = EnvVaultHelper.parseEnv('# comment\nAPI_KEY="abc 123"\nPORT=8080\n');
        expect(parsed['API_KEY'], 'abc 123');
        expect(parsed['PORT'], '8080');
        await EnvVaultHelper.ensureGitignoreProtectsEnv(tmp.path);
        expect(await File(p.join(tmp.path, '.gitignore')).readAsString(), contains('.env'));
      } finally {
        await tmp.delete(recursive: true);
        await restoreDir.delete(recursive: true);
      }
    });

    test('v2.1.0 deferred tools are registered in catalog', () {
      final byName = {for (final s in agenticToolSpecs) s.name: s};
      expect(byName['generateAppIcons']?.deferredByDefault, isTrue);
      expect(byName['backupWorkspace']?.deferredByDefault, isTrue);
    });
  });

  group('v2.2.0 Rust ADB FFI models & APK discovery', () {
    test('scanApkFilesInDirectories finds root and .quantum_android_apk APKs newest first', () async {
      final tmp = await Directory.systemTemp.createTemp('quantum_apk_scan_');
      try {
        final rootApk = File(p.join(tmp.path, 'fff.apk'));
        await rootApk.writeAsBytes([1, 2, 3, 4]);
        final nestedDir = Directory(
          p.join(tmp.path, '.quantum_android_apk', 'app', 'build', 'outputs', 'apk', 'debug'),
        );
        await nestedDir.create(recursive: true);
        final nestedApk = File(p.join(nestedDir.path, 'app-debug.apk'));
        await nestedApk.writeAsBytes([5, 6, 7, 8, 9]);
        final emptyApk = File(p.join(tmp.path, 'empty.apk'));
        await emptyApk.writeAsBytes(const []);

        // Ensure deterministic mtime ordering (rootApk newer than nestedApk)
        await nestedApk.setLastModified(DateTime.utc(2026, 12, 18, 10));
        await rootApk.setLastModified(DateTime.utc(2026, 12, 19, 10));

        final results = AdbDeviceService.scanApkFilesInDirectories([tmp.path]);
        expect(results.length, 2);
        expect(results[0], p.normalize(rootApk.path));
        expect(results[1], p.normalize(nestedApk.path));
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('QcAdbDevice and QcAdbCommandResult parse JSON cleanly', () {
      final dev = QcAdbDevice.fromJson({
        'id': '127.0.0.1:5556',
        'status': 'device',
        'model': 'Redmi_Note_12',
        'product': 'tapas',
        'device': 'tapas',
        'transport_id': '3',
        'usb': true,
      });
      expect(dev.id, '127.0.0.1:5556');
      expect(dev.status, 'device');
      expect(dev.model, 'Redmi_Note_12');
      expect(dev.transportId, '3');
      expect(dev.usb, isTrue);

      final res = QcAdbCommandResult.fromJson({
        'ok': true,
        'output': 'List of devices attached',
        'duration_ms': 14,
        'devices': [
          {
            'id': '127.0.0.1:5556',
            'status': 'device',
            'model': 'Redmi_Note_12',
            'product': 'tapas',
            'device': 'tapas',
            'usb': true,
          },
        ],
      });
      expect(res.ok, isTrue);
      expect(res.durationMs, 14);
      expect(res.devices.length, 1);
      expect(res.devices.single.model, 'Redmi_Note_12');
      expect(res.error, isNull);
    });

    test('v2.2.1 extractForegroundFocus and isDestructiveAdbShellCommand work cleanly', () {
      const sampleFocus = '''
  mCurrentFocus=Window{a1b2c3 u0 com.example.fff/com.example.fff.MainActivity}
  mFocusedApp=ActivityRecord{d4e5f6 u0 com.example.fff/.MainActivity t42}
''';
      expect(
        AdbDeviceService.extractForegroundFocus(sampleFocus),
        'com.example.fff/com.example.fff.MainActivity',
      );
      const fallbackApp = '''
  mCurrentFocus=null
  mFocusedApp=ActivityRecord{d4e5f6 u0 com.wood.calc/.HomeActivity t19}
''';
      expect(
        AdbDeviceService.extractForegroundFocus(fallbackApp),
        'com.wood.calc/.HomeActivity',
      );
      expect(AdbDeviceService.extractForegroundFocus('nothing here'), isNull);

      expect(RoxumAgenticTools.isDestructiveAdbShellCommand('adb kill-server'), isTrue);
      expect(
        RoxumAgenticTools.isDestructiveAdbShellCommand('adb -P 5037 kill-server && adb start-server'),
        isTrue,
      );
      expect(
        RoxumAgenticTools.isDestructiveAdbShellCommand('rm -f ~/.android/adbkey ~/.android/adbkey.pub'),
        isTrue,
      );
      expect(RoxumAgenticTools.isDestructiveAdbShellCommand('adb devices -l'), isFalse);
      expect(
        RoxumAgenticTools.isDestructiveAdbShellCommand('adb -s 127.0.0.1:15555 logcat -d -t 50'),
        isFalse,
      );
    });

    test('v2.2.2 resolveProjectRootForApk and isAsciiInputText work cleanly', () {
      expect(
        AdbDeviceService.resolveProjectRootForApk('/root/projects/fff/fff.apk'),
        '/root/projects/fff',
      );
      expect(
        AdbDeviceService.resolveProjectRootForApk(
          '/root/projects/fff/.quantum_android_apk/app/build/outputs/apk/debug/app-debug.apk',
        ),
        '/root/projects/fff',
      );
      expect(
        AdbDeviceService.resolveProjectRootForApk(
          '/root/projects/app/build/app/outputs/flutter-apk/app-release.apk',
        ),
        '/root/projects/app',
      );
      expect(AdbDeviceService.isAsciiInputText('hello 123 !?'), isTrue);
      expect(AdbDeviceService.isAsciiInputText('лесоруб'), isFalse);
      expect(AdbDeviceService.isAsciiInputText('hello лесоруб'), isFalse);
    });
  });
}

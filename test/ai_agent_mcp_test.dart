import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_ide/core/db/app_database.dart' show McpServer;
import 'package:quantum_ide/core/services/agent_toolbox.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:acp_dart/acp_dart.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_acp_bridge.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_agentic_tools.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_skill_loader.dart';
import 'package:quantum_ide/features/mcp/application/mcp_controller.dart';
import 'package:quantum_ide/features/mcp/data/mcp_connection_manager.dart';
import 'package:quantum_ide/features/mcp/ui/mcp_marketplace_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The legacy in-process "quantum-*" MCP servers (codegraph, memory, token
  // saver, …) were removed. MCP is now handled by McpConnectionManager against
  // externally configured servers, with catalog data in the UI layer. These
  // tests exercise that current API instead of the removed service.
  group('MCP catalog presets & connection manager', () {
    late ProviderContainer container;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    McpServer server({
      required String id,
      required String transport,
      required String url,
      String toolConfirmations = '{}',
    }) =>
        McpServer(
          id: id,
          name: id,
          transport: transport,
          url: url,
          enabled: true,
          lastStatus: 'idle',
          toolConfirmations: toolConfirmations,
          createdAt: DateTime(2026),
        );

    test('MCP marketplace catalog presets are unique and well-formed', () {
      expect(mcpMarketplacePresets, isNotEmpty);
      final ids = mcpMarketplacePresets.map((p) => p.id).toSet();
      expect(ids.length, equals(mcpMarketplacePresets.length));
      for (final preset in mcpMarketplacePresets) {
        expect(preset.url.trim(), isNotEmpty);
        expect(
          const {'streamableHttp', 'sse', 'stdio'},
          contains(preset.transport),
        );
        expect(preset.toolCountHint, isNotEmpty);
      }
      expect(ids, contains('fastmcp_calc'));
      expect(ids, contains('memory_graph'));
    });

    test('stdio preset commands split into executable and arguments', () {
      expect(
        McpConnectionManager.splitCommandLine('dart mcp-server'),
        equals(['dart', 'mcp-server']),
      );
      expect(
        McpConnectionManager.splitCommandLine(
          'npx -y @modelcontextprotocol/server-memory',
        ),
        equals(['npx', '-y', '@modelcontextprotocol/server-memory']),
      );
      expect(
        McpConnectionManager.splitCommandLine(
          'my-mcp --token "a b" --path \'c d\'',
        ),
        equals(['my-mcp', '--token', 'a b', '--path', 'c d']),
      );
      expect(McpConnectionManager.splitCommandLine('   '), isEmpty);
    });

    test('McpActions exposes persisted per-tool confirmation toggles', () {
      expect(container.read(mcpActionsProvider), isA<McpActions>());

      final configured = server(
        id: 'srv',
        transport: 'stdio',
        url: 'dart mcp-server',
        toolConfirmations: jsonEncode({'delete_file': true, 'read_file': false}),
      );
      expect(
        McpActions.forcedConfirmations(configured),
        equals({'mcp__srv__delete_file'}),
      );
      expect(
        McpActions.forcedConfirmations(
          configured.copyWith(toolConfirmations: 'not json'),
        ),
        isEmpty,
      );
    });

    test('connect reports failure via status callbacks and persists error', () async {
      final statuses = <McpStatus>[];
      final persisted = <String>[];
      final manager = McpConnectionManager(
        onStatusChanged: (connection) => statuses.add(connection.status),
        persistStatus: (_, status) async => persisted.add(status),
        resolveStdio: (_, __) async => throw ArgumentError('bad stdio config'),
      );

      await manager.connect(
        server(id: 'bad', transport: 'stdio', url: 'not-a-command'),
      );

      expect(statuses, equals([McpStatus.connecting, McpStatus.error]));
      expect(persisted, equals(['error']));
      final connection = manager.connections['bad'];
      expect(connection, isNotNull);
      expect(connection!.status, McpStatus.error);
      expect(connection.errorMessage, contains('bad stdio config'));
      expect(manager.toolsForServers({'bad'}), isEmpty);

      // Clear the error so the scheduled reconnect becomes a no-op.
      await manager.disconnect('bad');
      expect(manager.connections['bad']!.status, McpStatus.idle);
    });

    test('probe rejects an empty stdio command without spawning a process', () async {
      final manager = McpConnectionManager(
        onStatusChanged: (_) {},
        persistStatus: (_, __) async {},
      );
      await expectLater(manager.probe('   ', 'stdio'), throwsArgumentError);
    });
  });

  group('RoxumAgenticTools & AgentToolbox MCP Parsing', () {
    test(
      'RoxumAgenticTools caps MCP function names at <= 64 chars and formats output cleanly',
      () {
        final rawTools = [
          {
            'server': 'very_long_custom_enterprise_mcp_server_name_identifier',
            'name':
                'extremely_long_tool_function_name_that_exceeds_sixty_four_characters',
            'description': 'Test long MCP tool name',
            'inputSchema': {
              'type': 'object',
              'properties': {
                'query': {'type': 'string'},
              },
              'required': ['query'],
            },
          },
        ];

        final built = RoxumAgenticTools.buildMcpOpenAiTools(rawTools);
        expect(built, hasLength(1));
        final fn = built.first['function'] as Map<String, dynamic>;
        final safeName = fn['name'] as String;
        expect(safeName.length, lessThanOrEqualTo(64));
        expect(safeName, startsWith('mcp__'));

        final formatted = RoxumAgenticTools.formatMcpResult({
          'content': [
            {'type': 'text', 'text': 'Line 1'},
            {'type': 'text', 'text': 'Line 2'},
          ],
        });
        expect(formatted, equals('Line 1\nLine 2'));
      },
    );

    test('AgentToolbox.parse supports single/double quotes and MCP calls', () {
      const sampleOutput = '''
Let's inspect the symbols first:
<tool name="mcp" server="quantum-codegraph" tool="project_symbols">{"directory":"lib"}</tool>
And with single quotes:
<tool name='read_file' path='lib/main.dart' start='1' end='40'/>
''';
      final calls = AgentToolbox.parse(sampleOutput);
      expect(calls, hasLength(2));
      expect(calls[0].name, equals('mcp'));
      expect(calls[0].args['server'], equals('quantum-codegraph'));
      expect(calls[0].args['tool'], equals('project_symbols'));
      expect(calls[0].args['_body'], equals('{"directory":"lib"}'));
      expect(calls[1].name, equals('read_file'));
      expect(calls[1].args['path'], equals('lib/main.dart'));
    });

    test(
      'RoxumAiClient.compactMessagesForTokenSavings compacts old/superseded writeFile args',
      () {
        final bigCode1 = List.generate(
          60,
          (i) => 'final v$i = $i; // line',
        ).join('\n');
        final bigCode2 = List.generate(
          65,
          (i) => 'final u$i = $i; // updated',
        ).join('\n');
        final messages = <Map<String, dynamic>>[
          {'role': 'system', 'content': 'sys'},
          {'role': 'user', 'content': 'build game'},
          {
            'role': 'assistant',
            'content': null,
            'tool_calls': [
              {
                'id': 'call_1',
                'type': 'function',
                'function': {
                  'name': 'writeFile',
                  'arguments': jsonEncode({
                    'filePath': 'lib/main.dart',
                    'content': bigCode1,
                  }),
                },
              },
            ],
          },
          {'role': 'tool', 'tool_call_id': 'call_1', 'content': 'Wrote lib/main.dart'},
          {
            'role': 'assistant',
            'content': null,
            'tool_calls': [
              {
                'id': 'call_2',
                'type': 'function',
                'function': {
                  'name': 'writeFile',
                  'arguments': jsonEncode({
                    'filePath': 'lib/main.dart',
                    'content': bigCode2,
                  }),
                },
              },
            ],
          },
          {'role': 'tool', 'tool_call_id': 'call_2', 'content': 'Wrote lib/main.dart'},
        ];

        RoxumAiClient.compactMessagesForTokenSavings(messages);

        final firstCallArgs = jsonDecode(
          ((messages[2]['tool_calls'] as List).first as Map)['function']['arguments']
              as String,
        ) as Map<String, dynamic>;
        final latestCallArgs = jsonDecode(
          ((messages[4]['tool_calls'] as List).first as Map)['function']['arguments']
              as String,
        ) as Map<String, dynamic>;

        expect(
          firstCallArgs['content'].toString(),
          startsWith('[compacted writeFile content: 60 lines'),
        );
        expect(latestCallArgs['content'], equals(bigCode2));
      },
    );

    test(
      'McpService.formatCompactAnalyzerDiagnostics is a pass-through shim',
      () {
        // The legacy grouping/deduplication formatter was removed; McpService
        // is now only a compatibility shim (see roxum_agentic_tools.dart) that
        // returns diagnostics text unchanged.
        final lines = <String>[
          for (var i = 0; i < 12; i++)
            "  error • The name 'Colors' is defined in the libraries 'package:flutter/material.dart' and 'package:vector_math/vector_math_64.dart' • lib/main.dart:${100 + i * 10}:5 • ambiguous_import",
          for (var i = 0; i < 6; i++)
            '  error • Evaluation of this constant expression throws an exception • lib/world.dart:${20 + i}:3 • const_with_non_const',
          '  warning • Unused import • lib/world.dart:2:8 • unused_import',
        ];
        final raw = lines.join('\n');
        expect(McpService.formatCompactAnalyzerDiagnostics(raw), equals(raw));
      },
    );

    test(
      'McpService.formatCompactAnalyzerDiagnostics preserves raw analyzer text',
      () {
        final dupLines = <String>[
          "  error • Undefined name 'x' • main.dart:257:11 • undefined_identifier",
          "  error • Undefined name 'x' • lib/main.dart:257:11 • undefined_identifier",
          '  warning • Unused import • lib/world.dart:2:8 • unused_import',
        ];
        final raw = dupLines.join('\n');
        final formatted = McpService.formatCompactAnalyzerDiagnostics(raw);

        // No Summary/[Nx]/line-range collapsing is performed anymore.
        expect(formatted, equals(raw));
        expect(formatted, contains('main.dart:257:11'));
        expect(formatted, contains('lib/main.dart:257:11'));
      },
    );

    test(
      'RoxumAiClient.compactMessagesForTokenSavings preserves latest diagnostics while collapsing superseded diagnostics',
      () {
        final oldDiag = jsonEncode({
          'success': true,
          'output':
              'Summary: 29 error(s), 0 warning(s), 0 info(s).\n${List.filled(40, "error • lib/main.dart:257: undefined_identifier — Undefined name 'x'.").join('\n')}',
        });
        final latestDiag = jsonEncode({
          'success': true,
          'output':
              'Summary: 2 error(s), 0 warning(s), 0 info(s).\n${List.filled(35, "error • lib/main.dart:812: invalid_constant — Invalid constant value.").join('\n')}',
        });
        final messages = <Map<String, dynamic>>[
          {'role': 'system', 'content': 'sys'},
          {'role': 'user', 'content': 'fix game'},
          {
            'role': 'tool',
            'tool_call_id': 'diag_1',
            'name': 'getLspDiagnostics',
            'content': oldDiag,
          },
          {
            'role': 'tool',
            'tool_call_id': 'diag_2',
            'name': 'getLspDiagnostics',
            'content': latestDiag,
          },
          for (var i = 0; i < 12; i++)
            {
              'role': 'tool',
              'tool_call_id': 'read_$i',
              'name': 'readFile',
              'content': 'short read $i',
            },
        ];

        RoxumAiClient.compactMessagesForTokenSavings(messages);

        expect(
          messages[2]['content'].toString(),
          contains('[superseded diagnostics'),
        );
        // Latest diagnostics MUST remain intact even when older than 10 messages!
        expect(messages[3]['content'], equals(latestDiag));
      },
    );

    test(
      'RoxumAiClient.extractTextToolCalls parses <tool_call> and <function=...> fallback blocks',
      () {
        const sample = '''
Сейчас применю правку:
<tool_call>
{"name": "editFile", "arguments": {"filePath": "lib/main.dart", "oldText": "int i = 0;", "newText": "int x = 0;"}}
</tool_call>
''';
        final res = RoxumAiClient.extractTextToolCalls(sample);
        expect(res.calls, hasLength(1));
        expect(res.calls.first.name, equals('editFile'));
        expect(res.calls.first.args['filePath'], equals('lib/main.dart'));
        expect(res.remainingText, equals('Сейчас применю правку:'));
      },
    );

    test(
      'RoxumAgenticTools supports fuzzy editFile, multiEditFile, placeholder rejection, and gitDiff outside git',
      () async {
        SharedPreferences.setMockInitialValues({});
        final tempDir = await Directory.systemTemp.createTemp('roxum_tools_test_');
        final localContainer = ProviderContainer();
        addTearDown(() async {
          localContainer.dispose();
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });
        await localContainer
            .read(workspaceProvider.notifier)
            .setWorkspace(tempDir.path);

        final toolsProvider = Provider<RoxumAgenticTools>(
          (ref) => RoxumAgenticTools(ref, pendingEdits: {}),
        );
        final tools = localContainer.read(toolsProvider);

        final gitRes = await tools.execute('gitDiff', {'filePath': 'sample.dart'});
        expect(gitRes.success, isFalse);
        expect(gitRes.output, equals('Not a git repository.'));

        final codeLines = <String>[
          for (var i = 0; i < 40; i++) '  final line$i = $i;',
        ].join('\n');
        await File('${tempDir.path}/game.dart').writeAsString(
          'class Game {\n$codeLines\n  void tick() {\n    int i = 0;\n  }\n}\n',
        );

        // Reject destructive lazy placeholder overwrite
        final lazyWrite = await tools.execute('writeFile', {
          'filePath': 'game.dart',
          'content': 'class Game {\n  // ... existing code ...\n}\n',
        });
        expect(lazyWrite.success, isFalse);
        expect(lazyWrite.output, contains('REJECTED'));

        // Fuzzy indentation-tolerant editFile + multiEditFile
        final multiRes = await tools.execute('multiEditFile', {
          'filePath': 'game.dart',
          'edits': [
            {
              'oldText': 'final line0 = 0;',
              'newText': '  final line0 = 100;',
            },
            {
              'oldText': 'void tick() {\n  int i = 0;\n}',
              'newText': '  void tick() {\n    int x = 1;\n  }',
            },
          ],
        });
        expect(multiRes.success, isTrue);
        final updatedDisk = await File('${tempDir.path}/game.dart').readAsString();
        expect(updatedDisk, contains('final line0 = 100;'));
        expect(updatedDisk, contains('int x = 1;'));
      },
    );

    test('Official Dart & Flutter MCP (dart mcp-server) command is supported', () {
      // `McpCatalog.items` and `McpService.topPresets()` were removed in the
      // MCP refactor. The preset now lives in the private `_mcpCatalog` of
      // mcp_center_screen.dart (url: 'dart mcp-server', transport: 'stdio').
      // Verify the connection layer parses that exact command instead of
      // fabricating a public catalog API.
      final parts = McpConnectionManager.splitCommandLine('dart mcp-server');
      expect(parts, equals(['dart', 'mcp-server']));
      expect(parts.first, equals('dart'));
      expect(parts.last, equals('mcp-server'));
    });

    test(
      'RoxumSkillLoader loads workspace SKILL.md and matches built-in Flutter/Genkit skills on demand',
      () async {
        final tempSkillWs = await Directory.systemTemp.createTemp('roxum_skill_test_');
        addTearDown(() async {
          if (await tempSkillWs.exists()) {
            await tempSkillWs.delete(recursive: true);
          }
        });
        final skillDir = Directory('${tempSkillWs.path}/.agents/skills/custom-game');
        await skillDir.create(recursive: true);
        await File('${skillDir.path}/SKILL.md').writeAsString('''
---
name: Custom Game Loop
description: Rules for 60fps Flame game loop
---
Always use fixed timestep for physics updates.
''');

        final matchedCustom = RoxumSkillLoader.buildMatchedSkillsBlock(
          workspace: tempSkillWs.path,
          userPrompt: 'Помоги оптимизировать custom game loop',
        );
        expect(matchedCustom, contains('Custom Game Loop'));
        expect(matchedCustom, contains('fixed timestep'));

        final matchedPreview = RoxumSkillLoader.buildMatchedSkillsBlock(
          workspace: tempSkillWs.path,
          userPrompt: 'Добавь @Preview для моей кнопки',
          activeFilePath: 'lib/widgets/my_button.dart',
        );
        expect(matchedPreview, contains('Flutter Widget Previews (@Preview)'));
        expect(matchedPreview, contains('package:flutter/widget_previews.dart'));
      },
    );

    test(
      'RoxumAcpBridge resolves ACP model IDs and engine identifiers accurately',
      () {
        expect(RoxumAgentEngine.fromId('opencodeAcp'), equals(RoxumAgentEngine.opencodeAcp));
        expect(RoxumAgentEngine.fromId('unknown'), equals(RoxumAgentEngine.builtIn));

        final available = [
          ModelInfo(
            modelId: 'openrouter/qwen/qwen3-coder:free',
            name: 'Qwen3 Coder',
          ),
          ModelInfo(
            modelId: 'deepseek/deepseek-chat',
            name: 'DeepSeek Chat',
          ),
        ];
        expect(
          RoxumAcpBridge.resolveAcpModelId(
            'openrouter:qwen/qwen3-coder:free',
            available,
          ),
          equals('openrouter/qwen/qwen3-coder:free'),
        );
        expect(
          RoxumAcpBridge.resolveAcpModelId('deepseek:deepseek-chat', available),
          equals('deepseek/deepseek-chat'),
        );
      },
    );

    test(
      'McpService.formatCompactAnalyzerDiagnostics(errorsOnly: true) keeps raw text',
      () {
        // The errorsOnly flag is still accepted by the compatibility shim, but
        // filtering is no longer implemented — the input is returned verbatim.
        const raw = '''
  warning • Unused field _tick • lib/main.dart:195:7 • unused_field
  info • 'withOpacity' is deprecated • lib/main.dart:585:49 • deprecated_member_use
  info • Prefer final fields • lib/main.dart:172:7 • prefer_final_fields
''';
        final compact = McpService.formatCompactAnalyzerDiagnostics(
          raw,
          errorsOnly: true,
        );
        expect(compact, equals(raw));
        expect(compact, contains('deprecated_member_use'));
        expect(compact, contains('unused_field'));
      },
    );

    test(
      'RoxumAiClient.compactMessagesForTokenSavings aggressively compacts old large readFile outputs',
      () {
        final hugeRead = jsonEncode({
          'success': true,
          'output':
              '[File: lib/main.dart #L1-922 of 922 lines]\n${List.filled(180, 'final x = 1234567890; // sample code line').join('\n')}',
        });
        final messages = <Map<String, dynamic>>[
          {'role': 'system', 'content': 'sys'},
          {'role': 'user', 'content': 'fix'},
          {
            'role': 'tool',
            'tool_call_id': 'read_1',
            'name': 'readFile',
            'content': hugeRead,
          },
          {'role': 'assistant', 'content': 'step 1'},
          {'role': 'tool', 'tool_call_id': 'e1', 'name': 'editFile', 'content': 'ok'},
          {'role': 'assistant', 'content': 'step 2'},
          {'role': 'tool', 'tool_call_id': 'e2', 'name': 'editFile', 'content': 'ok'},
        ];
        RoxumAiClient.compactMessagesForTokenSavings(messages);
        final compacted = messages[2]['content'].toString();
        expect(compacted, contains('[compacted readFile:'));
        expect(compacted, contains('[File: lib/main.dart #L1-922 of 922 lines]'));
        expect(compacted.length, lessThan(400));
      },
    );
  });
}

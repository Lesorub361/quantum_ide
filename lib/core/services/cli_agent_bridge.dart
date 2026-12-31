import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/models/agent_activity_item.dart';
import 'package:quantum_ide/models/chat_message.dart';
import 'package:quantum_ide/core/services/local_format_gateway.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/services/workspace_checkpoints_service.dart';
import 'package:quantum_ide/core/utils/path_mapper.dart';
import 'package:quantum_ide/core/utils/platform_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

final cliAgentBridgeProvider = Provider<CliAgentBridge>((ref) {
  final runtime = ref.watch(runtimeServiceProvider);
  return CliAgentBridge(runtime);
});

class CliAgentBridge {
  final RuntimeService _runtime;
  Process? _activeProcess;
  StreamingCommand? _activeStreamingHandle;
  StreamSubscription? _stdoutSub;
  StreamSubscription? _stderrSub;
  bool _isStopping = false;

  CliAgentBridge(this._runtime);

  bool get isRunning =>
      _activeProcess != null || _activeStreamingHandle != null;

  /// Candidate binary paths depending on agent and system
  List<String> _candidateBinaries(AgentKind kind) {
    final home = PlatformUtils.userHomeDir;
    final nvmBase = p.join(home, '.config', 'nvm', 'versions', 'node');
    final List<String> nvmBins = [];
    if (Directory(nvmBase).existsSync()) {
      try {
        for (final versionDir in Directory(nvmBase).listSync()) {
          if (versionDir is Directory) {
            nvmBins.add(p.join(versionDir.path, 'bin'));
          }
        }
      } catch (_) {}
    }

    switch (kind) {
      case AgentKind.native:
        return [];
      case AgentKind.antigravity:
        return [
          p.join(home, '.local', 'bin', 'agy'),
          p.join(home, '.local', 'bin', 'agy.real'),
          for (final b in nvmBins) p.join(b, 'gemini'),
          p.join(home, '.local', 'bin', 'gemini'),
          '/usr/local/bin/agy',
          '/usr/local/bin/antigravity',
          '/usr/local/lib/nodejs/bin/agy',
          '/usr/local/lib/nodejs/bin/gemini',
          '/usr/bin/agy',
          '/root/.local/bin/agy',
          'agy',
          'gemini',
          'antigravity',
        ];
      case AgentKind.claudeCode:
        return [
          'claude',
          p.join(home, '.local', 'bin', 'claude'),
          for (final b in nvmBins) p.join(b, 'claude'),
          p.join(
            home,
            '.config',
            'nvm',
            'versions',
            'node',
            'v22.18.0',
            'bin',
            'claude',
          ),
          '/usr/local/lib/nodejs/bin/claude',
          '/usr/local/bin/claude',
          '/usr/bin/claude',
          '/root/.local/bin/claude',
        ];
      case AgentKind.deepseekHarness:
        return [
          'dsh',
          '/usr/local/bin/dsh',
          '/usr/bin/dsh',
          p.join(home, '.local', 'bin', 'dsh'),
          '/root/.local/bin/dsh',
          '/usr/local/lib/nodejs/bin/dsh',
          '/usr/local/lib/dsh/node_modules/.bin/dsh',
          '/usr/local/lib/nodejs/lib/node_modules/@deepseek-ai/dsh/lib/bin.js',
          '/usr/local/lib/nodejs/bin/deepseek-harness',
          '/usr/local/bin/deepseek-harness',
          p.join(home, '.local', 'bin', 'deepseek-harness'),
          'deepseek-harness',
        ];
      default:
        return [];
    }
  }

  /// Resolve absolute or usable path to the binary
  String? resolveBinary(AgentKind kind) {
    if (kind == AgentKind.native) return null;

    for (final candidate in _candidateBinaries(kind)) {
      if (candidate.contains('/') || candidate.contains(r'\')) {
        final f = File(candidate);
        if (f.existsSync()) return candidate;
      } else {
        try {
          final res = Process.runSync(PlatformUtils.whichCommand, [
            candidate,
          ], runInShell: Platform.isWindows);
          if (res.exitCode == 0 && res.stdout.toString().trim().isNotEmpty) {
            return res.stdout.toString().trim().split('\n').first.trim();
          }
        } catch (_) {}
      }
    }

    if (Platform.isAndroid || Platform.isIOS) {
      // In Android, check if file exists inside rootfs
      final filesDirs = <String>{
        if (_runtime.filesDir.isNotEmpty) _runtime.filesDir,
        if (Platform.environment['FILES_DIR'] != null &&
            Platform.environment['FILES_DIR']!.isNotEmpty)
          Platform.environment['FILES_DIR']!,
        '/data/user/0/com.example.quantum_ide/files',
        '/data/data/com.example.quantum_ide/files',
        '/data/user/0/com.quantum.ide/files',
        '/data/data/com.quantum.ide/files',
      };

      for (final candidate in _candidateBinaries(kind)) {
        if (!candidate.contains('/')) continue;
        final guestPath = candidate.startsWith('/')
            ? candidate.substring(1)
            : candidate;
        for (final filesDir in filesDirs) {
          final rootfsCandidate = File(
            p.join(filesDir, 'rootfs', 'ubuntu', guestPath),
          );
          if (rootfsCandidate.existsSync()) {
            return candidate;
          }
        }
      }

      // Guest PRoot environment fallback: inside the Ubuntu container binaries reside in standard PATH
      switch (kind) {
        case AgentKind.antigravity:
          return '/usr/local/bin/agy';
        case AgentKind.claudeCode:
          return '/usr/local/bin/claude';
        case AgentKind.deepseekHarness:
          return '/usr/local/bin/dsh';
        case AgentKind.native:
          return null;
        default:
          return null;
      }
    }

    return null;
  }

  /// Check if agent executable exists
  Future<bool> isAgentInstalled(AgentKind kind) async {
    final direct = resolveBinary(kind);
    if (direct != null) return true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final installedPackages = prefs.getStringList('installed_packages') ?? [];
      if (kind == AgentKind.antigravity &&
          (installedPackages.contains('antigravity-cli') ||
              prefs.getString('cli_antigravity-version') != null)) {
        return true;
      }
      if (kind == AgentKind.claudeCode &&
          (installedPackages.contains('claude-code') ||
              prefs.getString('cli_claude-version') != null)) {
        return true;
      }
      if (kind == AgentKind.deepseekHarness &&
          (installedPackages.contains('deepseek-harness') ||
              prefs.getString('cli_dsh-version') != null)) {
        return true;
      }

      final names = kind == AgentKind.antigravity
          ? ['agy', 'antigravity', 'gemini']
          : (kind == AgentKind.claudeCode
                ? ['claude']
                : ['dsh', 'deepseek-harness']);

      if (Platform.isAndroid || Platform.isIOS) {
        for (final n in names) {
          final res = await _runtime.runCommand(
            'which $n || command -v $n || '
            '(test -f /usr/local/bin/$n && echo /usr/local/bin/$n) || '
            '(test -f /usr/local/lib/nodejs/bin/$n && echo /usr/local/lib/nodejs/bin/$n) || '
            '(test -f /root/.local/bin/$n && echo /root/.local/bin/$n) || '
            '(test -f /usr/bin/$n && echo /usr/bin/$n) || '
            '(test -d /usr/local/lib/nodejs/lib/node_modules/@anthropic-ai/claude-code && echo claude) || '
            '(test -d /usr/local/lib/nodejs/lib/node_modules/@deepseek-ai/dsh && echo dsh)',
          );
          if (res.trim().isNotEmpty && !res.toLowerCase().contains('not found'))
            return true;
        }
        return false;
      } else {
        // Desktop platform check via which/where and common binary directories
        final whichCmd = PlatformUtils.whichCommand;
        for (final n in names) {
          final res = await Process.run(whichCmd, [
            n,
          ], runInShell: Platform.isWindows);
          if (res.exitCode == 0 && res.stdout.toString().trim().isNotEmpty)
            return true;
        }
        for (final dir in PlatformUtils.commonBinaryDirs) {
          for (final n in names) {
            if (await File(p.join(dir, n)).exists() ||
                (Platform.isWindows &&
                    await File(p.join(dir, '$n.cmd')).exists()) ||
                (Platform.isWindows &&
                    await File(p.join(dir, '$n.exe')).exists())) {
              return true;
            }
          }
        }
        return false;
      }
    } catch (_) {
      return false;
    }
  }

  /// Returns commands supported by the chosen CLI agent
  List<String> getCliCommands(AgentKind kind) {
    switch (kind) {
      case AgentKind.native:
        return [
          '/plan',
          '/goal',
          '/search',
          '/terminal',
          '/diff',
          '/rollback',
          '/clear',
        ];
      case AgentKind.antigravity:
        return [
          '/help',
          '/skills',
          '/mcp',
          '/plan',
          '/goal',
          '/schedule',
          '/browser',
          '/grill-me',
          '/boost',
          '/learn',
          '/clear',
          '/yolo',
        ];
      case AgentKind.claudeCode:
        return ['/help', '/compact', '/cost', '/doctor', '/review', '/init'];
      case AgentKind.deepseekHarness:
        return ['/reasoning', '/diff', '/files', '/rollback', '/clear'];
      default:
        return [];
    }
  }

  /// Returns available models for the chosen CLI agent
  List<String> getCliModels(AgentKind kind) {
    switch (kind) {
      case AgentKind.native:
        return [
          'google/gemma-4-31b-it:free',
          'cohere/north-mini-code:free',
          'deepseek/deepseek-chat',
          'deepseek/deepseek-r1:free',
          'gemini-2.5-flash',
          'claude-3-7-sonnet',
        ];
      case AgentKind.antigravity:
        return [
          'gemini-3.8-flash-high',
          'gemini-3.8-flash-medium',
          'gemini-3.8-flash-low',
          'gemini-3.7-flash-high',
          'gemini-3.7-flash-medium',
          'gemini-3.7-flash-low',
          'gemini-3.6-flash-high',
          'gemini-3.6-flash-medium',
          'gemini-3.6-flash-low',
          'gemini-3.1-pro-high',
          'gemini-3.1-pro-low',
          'claude-sonnet-4-6',
          'claude-opus-4-6-thinking',
          'gpt-oss-120b-medium',
          'gemini-2.5-pro',
          'gemini-2.5-flash',
        ];
      case AgentKind.claudeCode:
        return [
          'claude-3-7-sonnet-20250219',
          'claude-3-5-sonnet-20241022',
          'claude-3-5-haiku-20241022',
          'claude-sonnet-4-6',
          'claude-opus-4-6',
          'anthropic/claude-3.7-sonnet',
          'anthropic/claude-3.5-sonnet',
          'default',
        ];
      case AgentKind.deepseekHarness:
        return [
          'deepseek-chat',
          'deepseek-reasoner',
          'deepseek-v4-flash',
          'google/gemma-4-31b-it:free',
          'cohere/north-mini-code:free',
          'qwen/qwen3.8-27b:free',
          'deepseek/deepseek-r1:free',
          'deepseek/deepseek-chat',
        ];
      default:
        return [];
    }
  }

  /// Start a headless streaming CLI agent session
  Future<void> startSession({
    required String projectId,
    required String projectPath,
    required String prompt,
    required AgentKind agentKind,
    String? model,
    String? apiKey,
    List<ChatMessage>? conversationHistory,
    required void Function(ActivityItem item) onActivity,
    required void Function(String textDelta) onDeltaText,
    required void Function(String thinking) onThinking,
    required void Function(int durationMillis) onComplete,
    required void Function(String error) onError,
    void Function(Map<String, dynamic> usage)? onUsage,
  }) async {
    _isStopping = false;
    final startTime = DateTime.now();

    final binaryPath = resolveBinary(agentKind);
    final isInstalled = binaryPath != null;

    if (!isInstalled) {
      onActivity(
        ActivityItem(
          title: 'Checking ${agentKind.title}',
          detail: '${agentKind.title} CLI не установлен в системе.',
          isComplete: true,
        ),
      );

      onDeltaText(
        '### ${agentKind.title} CLI не установлен\n\n'
        'Для автономного выполнения задач установите агент в разделе **Пакеты** или выполните в терминале:\n\n'
        '```bash\n${_getInstallCommand(agentKind)}\n```\n\n'
        'После установки агент будет автоматически выполнять команды bash, читать/писать файлы и создавать код без ручных подтверждений.',
      );
      final duration = DateTime.now().difference(startTime).inMilliseconds;
      onComplete(duration);
      return;
    }

    final isGeminiCli = binaryPath.endsWith('gemini');
    final guestProjectPath =
        (Platform.isAndroid || Platform.isIOS) && projectPath.isNotEmpty
        ? PathMapper.mapToGuest(projectPath, _runtime.appDirectory)
        : projectPath;
    final commandArgs = _buildCommand(
      agentKind,
      prompt,
      model,
      isGeminiCli: isGeminiCli,
      projectPath: guestProjectPath,
      conversationHistory: conversationHistory,
    );

    debugPrint(
      'CliAgentBridge: Launching $binaryPath in $guestProjectPath with args: $commandArgs',
    );

    LocalFormatGateway? localGateway;
    WorkspaceCheckpointsService? checkpoints;

    try {
      if (projectPath.isNotEmpty && Directory(projectPath).existsSync()) {
        try {
          checkpoints = WorkspaceCheckpointsService();
          await checkpoints.createCheckpoint(projectId, projectPath);
        } catch (e) {
          debugPrint('CliAgentBridge: Checkpoint warning: $e');
        }
      }

      final env = Map<String, String>.from(Platform.environment);
      final home = Platform.environment['HOME'] ?? '';
      final localBin = p.join(home, '.local', 'bin');
      final nvmBin = p.join(
        home,
        '.config',
        'nvm',
        'versions',
        'node',
        'v22.18.0',
        'bin',
      );
      var path = env['PATH'] ?? '';
      final candidatePaths = [
        localBin,
        p.join(home, '.npm-global', 'bin'),
        '/root/.local/bin',
        '/usr/local/bin',
        '/usr/local/lib/nodejs/bin',
        '/usr/bin',
        '/bin',
        nvmBin,
      ];
      for (final cp in candidatePaths) {
        if (!path.contains(cp) && Directory(cp).existsSync()) {
          path = '$cp:$path';
        }
      }
      env['PATH'] = path;

      if (agentKind == AgentKind.claudeCode) {
        if (apiKey != null && apiKey.isNotEmpty) {
          final isNonAnthropic =
              apiKey.startsWith('sk-or-') ||
              !apiKey.startsWith('sk-ant-') ||
              (model != null && model.contains('/'));

          if (isNonAnthropic) {
            final targetModel = (model != null && model.isNotEmpty)
                ? model
                : (apiKey.startsWith('sk-or-')
                      ? 'anthropic/claude-3.7-sonnet'
                      : 'deepseek-chat');
            final upstreamUrl = apiKey.startsWith('sk-or-')
                ? 'https://openrouter.ai/api/v1'
                : (env['OPENAI_BASE_URL'] ?? 'https://api.deepseek.com/v1');

            try {
              localGateway = LocalFormatGateway(
                upstreamBaseUrl: upstreamUrl,
                upstreamApiKey: apiKey,
                targetModel: targetModel,
                extraHeaders: apiKey.startsWith('sk-or-')
                    ? {
                        'HTTP-Referer':
                            'https://github.com/Lesorub361/quantum_ide',
                        'X-Title': 'QuantumIDE Mobile',
                      }
                    : {},
              );
              await localGateway.start();

              env['ANTHROPIC_BASE_URL'] = localGateway.url;
              env['ANTHROPIC_AUTH_TOKEN'] = apiKey;
              env['ANTHROPIC_API_KEY'] = 'token-placeholder';
              env['OPENROUTER_API_KEY'] = apiKey;
              env['ANTHROPIC_MODEL'] = targetModel;
              env['ANTHROPIC_DEFAULT_OPUS_MODEL'] = targetModel;
              env['ANTHROPIC_DEFAULT_SONNET_MODEL'] = targetModel;
              env['ANTHROPIC_DEFAULT_HAIKU_MODEL'] = targetModel;
              env['ANTHROPIC_SMALL_MODEL'] = targetModel;
              env['ANTHROPIC_FAST_MODEL'] = targetModel;
              env['CLAUDE_CODE_SUBAGENT_MODEL'] = targetModel;
              env['CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY'] = '1';
              env['CLAUDE_CODE_DISABLE_TOKEN_COUNTING'] = '1';
              env['DISABLE_TELEMETRY'] = '1';
              env['DISABLE_AUTOUPDATER'] = '1';
            } catch (e) {
              debugPrint(
                'CliAgentBridge: Failed to start LocalFormatGateway: $e',
              );
              // Fallback to direct URL if gateway bind failed
              env['ANTHROPIC_BASE_URL'] = 'https://openrouter.ai/api';
              env['ANTHROPIC_AUTH_TOKEN'] = apiKey;
              env['OPENROUTER_API_KEY'] = apiKey;
            }
          } else {
            env['ANTHROPIC_API_KEY'] = apiKey;
            if (model != null && model.isNotEmpty) {
              env['ANTHROPIC_MODEL'] = model;
            }
          }
        }
      } else if (agentKind == AgentKind.deepseekHarness) {
        env['DSH_PERMISSION_MODE'] = 'danger-full-access';
        final dshHome = p.join(home, '.dsh');
        env['DSH_HOME'] = dshHome;

        final isOrKey =
            apiKey != null && apiKey.isNotEmpty && apiKey.startsWith('sk-or-');
        final isOrModel = model != null && model.contains('/');
        final isOpenRouter = isOrKey || isOrModel;

        final m = (model != null && model.isNotEmpty)
            ? model
            : (isOpenRouter ? 'deepseek/deepseek-r1:free' : 'deepseek-chat');

        try {
          final patchFile = File(
            p.join(dshHome, 'profiles', 'headless', 'cordis.patch.yml'),
          );
          patchFile.parent.createSync(recursive: true);

          final settingsFile = File(p.join(dshHome, 'settings.yaml'));
          settingsFile.parent.createSync(recursive: true);

          if (isOpenRouter) {
            env['OPENROUTER_API_KEY'] = apiKey ?? '';
            patchFile.writeAsStringSync('''
- id: agent-default-model
  name: "@deepseek-ai/dsh-agent-default-model"
  config:
    provider: openrouter
    model: $m
- id: llm-pi-ai
  name: "@deepseek-ai/dsh-llm-pi-ai"
  config:
    providers:
      openrouter:
        apiKeyEnv: OPENROUTER_API_KEY
        api: openai-completions
        baseURL: https://openrouter.ai/api/v1
        models:
          - id: $m
''');
            settingsFile.writeAsStringSync('''
agent-default-model:
  provider: openrouter
  model: '$m'
llm-pi-ai:
  providers:
    openrouter:
      apiKeyEnv: OPENROUTER_API_KEY
      api: openai-completions
      baseURL: 'https://openrouter.ai/api/v1'
      models:
        - id: '$m'
''');
          } else {
            if (apiKey != null && apiKey.isNotEmpty) {
              env['DEEPSEEK_API_KEY'] = apiKey;
            }
            patchFile.writeAsStringSync('''
- id: agent-default-model
  name: "@deepseek-ai/dsh-agent-default-model"
  config:
    provider: deepseek-official
    model: $m
''');
            settingsFile.writeAsStringSync('''
agent-default-model:
  provider: deepseek-official
  model: '$m'
''');
          }
        } catch (e) {
          debugPrint('CliAgentBridge: Warning writing dsh profile patch: $e');
        }
      } else if (agentKind == AgentKind.antigravity) {
        env.remove('SSH_CONNECTION');
        env.remove('SSH_CLIENT');
        if (apiKey != null && apiKey.isNotEmpty) {
          env['GEMINI_API_KEY'] = apiKey;
        }
      }

      // Mobile-Harness Guards: Ensure child compilers/tools do not spawn unbounded daemons or cause OOM
      env['GRADLE_OPTS'] = '-Dorg.gradle.workers.max=2 -Dorg.gradle.daemon=false -Dorg.gradle.jvmargs="-Xmx1024m -XX:MaxMetaspaceSize=256m"';
      env['ANDROID_AAPT2_NO_DAEMON'] = '1';
      env['CI'] = '1';

      onActivity(
        const ActivityItem(
          title: 'Think',
          detail: 'Анализ задачи и планирование действий...',
          isComplete: false,
        ),
      );

      int exitCode;
      bool hasStreamedText = false;
      String lastErrorMessage = '';

      if (Platform.isAndroid || Platform.isIOS) {
        final envPairs = <String>[];
        for (final entry in env.entries) {
          if (entry.key.isNotEmpty && entry.value.isNotEmpty) {
            if (entry.key == 'PATH' ||
                entry.key == 'ANDROID_ROOT' ||
                entry.key == 'ANDROID_DATA')
              continue;
            envPairs.add('export ${entry.key}=${_shellQuote(entry.value)}');
          }
        }
        // Ensure guest PRoot Ubuntu PATH contains all nodejs, npm, local, and system binary dirs
        envPairs.add(
          'export PATH="/usr/local/sbin:/usr/local/bin:/usr/local/lib/nodejs/bin:/usr/sbin:/usr/bin:/sbin:/bin:/root/android-sdk/cmdline-tools/latest/bin:/root/android-sdk/platform-tools:/root/flutter/bin:/root/.local/bin:\$PATH"',
        );
        final envExports = envPairs.isEmpty ? '' : '${envPairs.join('; ')}; ';
        final escapedArgs = commandArgs.map(_shellQuote).join(' ');
        final runCmd =
            '$envExports exec ${_shellQuote(binaryPath)} $escapedArgs';

        final handle = _runtime.runCommandStream(
          runCmd,
          workingDirectory: projectPath.isNotEmpty ? projectPath : null,
          onLine: (line, {bool isError = false, bool replace = false}) {
            if (!isError) {
              _handleOutputLine(
                line,
                agentKind,
                onActivity,
                (delta) {
                  hasStreamedText = true;
                  onDeltaText(delta);
                },
                onThinking,
                onUsage,
                hasStreamedText: hasStreamedText,
                onErrorDetected: (err) => lastErrorMessage = err,
              );
            } else {
              final trimmed = line.trim();
              if (trimmed.isEmpty || trimmed.startsWith('bash: warning:'))
                return;
              if (trimmed.startsWith('dsh:')) {
                if (trimmed.startsWith('dsh: reasoning:')) {
                  onThinking(
                    trimmed.replaceFirst(RegExp(r'^dsh:\s*reasoning:\s*'), ''),
                  );
                } else if (trimmed.startsWith('dsh: warning:')) {
                  debugPrint('DSH Warning: $trimmed');
                } else {
                  debugPrint('CliAgentBridge PRoot DSH STDERR: $trimmed');
                  lastErrorMessage = trimmed.replaceFirst(
                    RegExp(r'^dsh:\s*'),
                    '',
                  );
                }
              } else if (trimmed.toLowerCase().contains('reasoning') ||
                  trimmed.toLowerCase().contains('thinking')) {
                onThinking(trimmed);
              } else {
                debugPrint('CliAgentBridge PRoot STDERR: $trimmed');
                if (trimmed.toLowerCase().contains('error') ||
                    trimmed.toLowerCase().contains('failed')) {
                  lastErrorMessage = trimmed;
                }
              }
            }
          },
        );

        _activeStreamingHandle = handle;
        exitCode = await handle.exitCode;
        _activeStreamingHandle = null;
      } else {
        _activeProcess = await Process.start(
          binaryPath,
          commandArgs,
          workingDirectory: projectPath.isNotEmpty ? projectPath : null,
          environment: env,
        );

        final stdoutLines = _activeProcess!.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter());

        final stderrLines = _activeProcess!.stderr
            .transform(utf8.decoder)
            .transform(const LineSplitter());

        _stdoutSub = stdoutLines.listen((line) {
          _handleOutputLine(
            line,
            agentKind,
            onActivity,
            (delta) {
              hasStreamedText = true;
              onDeltaText(delta);
            },
            onThinking,
            onUsage,
            hasStreamedText: hasStreamedText,
            onErrorDetected: (err) => lastErrorMessage = err,
          );
        });

        _stderrSub = stderrLines.listen((line) {
          final trimmed = line.trim();
          if (trimmed.isEmpty || trimmed.startsWith('bash: warning:')) return;

          if (trimmed.startsWith('dsh:')) {
            if (trimmed.startsWith('dsh: reasoning:')) {
              onThinking(
                trimmed.replaceFirst(RegExp(r'^dsh:\s*reasoning:\s*'), ''),
              );
            } else if (trimmed.startsWith('dsh: warning:')) {
              debugPrint('DSH Warning: $trimmed');
            } else {
              debugPrint('CliAgentBridge DSH STDERR: $trimmed');
              lastErrorMessage = trimmed.replaceFirst(RegExp(r'^dsh:\s*'), '');
            }
          } else if (trimmed.toLowerCase().contains('reasoning') ||
              trimmed.toLowerCase().contains('thinking')) {
            onThinking(trimmed);
          } else {
            debugPrint('CliAgentBridge STDERR: $trimmed');
            if (trimmed.toLowerCase().contains('error') ||
                trimmed.toLowerCase().contains('failed')) {
              lastErrorMessage = trimmed;
            }
          }
        });

        exitCode = await _activeProcess!.exitCode;
        _activeProcess = null;
      }

      if (_isStopping) {
        onActivity(
          const ActivityItem(
            title: 'Остановлено',
            detail: 'Задача остановлена пользователем',
            isComplete: true,
          ),
        );
        onError('Остановлено пользователем');
        return;
      }

      final duration = DateTime.now().difference(startTime).inMilliseconds;
      if (exitCode == 0) {
        if (checkpoints != null && projectPath.isNotEmpty) {
          try {
            final changes = await checkpoints.calculateChanges(
              projectId,
              projectPath,
            );
            if (changes.isNotEmpty) {
              onActivity(
                ActivityItem(
                  title: 'Контрольная точка',
                  detail:
                      'Изменено файлов: ${changes.length}. Доступен просмотр Diff и пофайловый откат (Undo/Keep).',
                  isComplete: true,
                ),
              );
            }
          } catch (e) {
            debugPrint('CliAgentBridge: Calculate changes error: $e');
          }
        }
        onComplete(duration);
      } else {
        String errorDetail;
        if (exitCode == 127) {
          errorDetail =
              'Исполняемый файл $binaryPath или Node.js не найден в системе (код 127).\n'
              'Убедитесь, что пакет ${agentKind.title} установлен в разделе "Пакеты", либо используйте встроенный "Native Agent".';
        } else if (lastErrorMessage.isNotEmpty) {
          errorDetail = lastErrorMessage;
        } else {
          errorDetail = '$binaryPath завершился с кодом $exitCode';
        }
        onError(errorDetail);
      }
    } catch (e) {
      if (_isStopping) {
        onError('Остановлено');
      } else {
        onError('Ошибка запуска $binaryPath: $e');
      }
    } finally {
      _activeProcess = null;
      _activeStreamingHandle = null;
      _stdoutSub?.cancel();
      _stderrSub?.cancel();
      try {
        await localGateway?.stop();
      } catch (_) {}
    }
  }

  void _handleOutputLine(
    String line,
    AgentKind agentKind,
    void Function(ActivityItem) onActivity,
    void Function(String) onDeltaText,
    void Function(String) onThinking,
    void Function(Map<String, dynamic>)? onUsage, {
    bool hasStreamedText = false,
    void Function(String)? onErrorDetected,
  }) {
    if (line.trim().isEmpty) return;

    if (line.startsWith('dsh:')) {
      final trimmed = line.trim();
      if (trimmed.startsWith('dsh: reasoning:')) {
        onThinking(trimmed.replaceFirst(RegExp(r'^dsh:\s*reasoning:\s*'), ''));
        return;
      } else if (trimmed.startsWith('dsh: warning:')) {
        return;
      }
      final msg = trimmed.replaceFirst(RegExp(r'^dsh:\s*'), '').trim();
      onErrorDetected?.call(msg);
      return;
    }

    try {
      final json = jsonDecode(line) as Map<String, dynamic>;
      final event = json['event'] as String?;
      final type = json['type'] as String?;

      // DeepSeek Harness JSON events
      if (type == 'text' || type == 'delta') {
        final text = json['text'] as String?;
        if (text != null && text.isNotEmpty) {
          onDeltaText(text);
          return;
        }
      } else if (type == 'thinking') {
        final text = json['text'] as String?;
        if (text != null && text.isNotEmpty) {
          onThinking(text);
          return;
        }
      } else if (type == 'tool_call') {
        final tool = json['tool'] as String? ?? 'Tool';
        final input = json['input'];
        final displayName = _mapToolDisplayName(tool);
        String detail = '';
        String? targetFile;
        String? instruction;
        String? targetContent;
        String? replacementContent;
        if (input is Map<String, dynamic>) {
          targetFile =
              input['path'] as String? ?? input['file_path'] as String?;
          instruction =
              input['command'] as String? ??
              input['query'] as String? ??
              input['pattern'] as String?;
          targetContent =
              input['target'] as String? ?? input['old_string'] as String?;
          replacementContent =
              input['replacement'] as String? ??
              input['new_string'] as String? ??
              input['content'] as String?;
          detail = _extractToolDetail(
            {
              'tool_info': {'parameters': input},
            },
            tool,
            targetFile: targetFile,
            instruction: instruction,
          );
        } else if (input != null) {
          detail = input.toString();
        }
        onActivity(
          ActivityItem(
            title: displayName,
            detail: detail.isNotEmpty ? detail : displayName,
            isComplete: false,
            isCommand:
                tool.toLowerCase().contains('bash') ||
                tool.toLowerCase().contains('command'),
            targetFile: targetFile,
            instruction: instruction,
            targetContent: targetContent,
            replacementContent: replacementContent,
          ),
        );
        return;
      } else if (type == 'tool_result') {
        final status = json['status'] as String? ?? 'completed';
        final result = json['result']?.toString() ?? '';
        final isError = status == 'error';
        final summary = result.length > 200
            ? '${result.substring(0, 197)}...'
            : result;
        onActivity(
          ActivityItem(
            title: isError ? 'Tool Error' : 'Tool Result',
            detail: summary.isNotEmpty
                ? summary
                : (isError ? 'Команда завершилась с ошибкой' : 'Выполнено'),
            isComplete: true,
            output: result.isNotEmpty ? result : null,
          ),
        );
        return;
      } else if (type == 'status') {
        final phase = json['phase'] as String?;
        if (phase == 'turn_start') {
          final turn = json['turn'];
          onActivity(
            ActivityItem(
              title: 'DeepSeek',
              detail: 'Шаг $turn: планирование и выполнение...',
              isComplete: false,
            ),
          );
        } else if (phase == 'step_end') {
          final usage = json['usage'] as Map<String, dynamic>?;
          if (usage != null && onUsage != null) {
            onUsage(usage);
          }
        } else if (phase == 'turn_end') {
          final reason = json['reason'] as Map<String, dynamic>?;
          if (reason?['kind'] == 'error') {
            final err = reason?['error'] as Map<String, dynamic>?;
            final msg =
                err?['message']?.toString() ?? 'Ошибка DeepSeek Harness';
            onErrorDetected?.call(msg);
          }
        }
        return;
      } else if (type == 'final') {
        final text = json['text'] as String?;
        if (!hasStreamedText && text != null && text.isNotEmpty) {
          onDeltaText(text);
        }
        return;
      }

      // Claude Code / Antigravity error detection
      if (json['is_error'] == true || json['error'] != null) {
        final err =
            json['error']?.toString() ??
            json['result']?.toString() ??
            'Ошибка выполнения';
        if (err.contains('Not logged in') ||
            err.contains('authentication_failed')) {
          onErrorDetected?.call(
            'Не выполнен вход в Claude Code. Укажите API ключ Anthropic/OpenRouter или выполните вход.',
          );
        } else if (err.contains('rate_limit') || err.contains('429')) {
          onErrorDetected?.call(
            'Превышен лимит запросов (Rate Limit 429). Повторите через минуту или смените модель.',
          );
        } else {
          onErrorDetected?.call(err);
        }
      }

      if (json['subtype'] == 'api_retry') {
        final status = json['error_status'];
        if (status == 429) {
          onErrorDetected?.call(
            'Модель перегружена (429 Rate Limit). Ожидание ответа...',
          );
        }
      }

      if (event == 'step_update') {
        final step = json['step_update'] as Map<String, dynamic>?;
        if (step != null) {
          final delta = step['text_delta'] as String?;
          if (delta != null && delta.isNotEmpty) {
            onDeltaText(delta);
            return;
          }

          final stepType = (step['step_type'] as String? ?? '').toLowerCase();
          if (stepType.contains('tool') || stepType.contains('command')) {
            final rawName =
                (step['tool_name'] as String? ??
                (step['tool_info'] as Map<String, dynamic>?)?['name']
                    as String? ??
                'Tool');
            final name = _mapToolDisplayName(rawName);
            final info = step['tool_info'] as Map<String, dynamic>?;
            final params = info?['parameters'] as Map<String, dynamic>?;

            final targetFile =
                params?['TargetFile'] as String? ??
                params?['AbsolutePath'] as String? ??
                params?['path'] as String? ??
                params?['file'] as String?;
            final instruction =
                params?['Instruction'] as String? ??
                params?['Description'] as String? ??
                step['description'] as String?;
            final targetContent = params?['TargetContent'] as String?;
            final replacementContent =
                params?['ReplacementContent'] as String? ??
                params?['CodeContent'] as String?;
            final output = info?['output']?.toString();

            final detail = _extractToolDetail(
              step,
              rawName,
              targetFile: targetFile,
              instruction: instruction,
            );
            final state = step['state'] as String? ?? '';
            final isDone = state == 'DONE';

            onActivity(
              ActivityItem(
                title: name,
                detail: detail.isNotEmpty ? detail : name,
                isComplete: isDone,
                isCommand:
                    rawName.toLowerCase() == 'run_command' ||
                    rawName.toLowerCase() == 'bash',
                targetFile: targetFile,
                instruction: instruction,
                targetContent: targetContent,
                replacementContent: replacementContent,
                output: output,
              ),
            );
          }
        }
      } else if (event == 'result' || type == 'result') {
        final result = (json['result'] as Map<String, dynamic>?) ?? json;
        final response =
            result['response'] as String? ??
            (json['result'] is String ? json['result'] as String : null);
        if (response != null && response.isNotEmpty) {
          // If streaming already delivered the text, do not duplicate it!
          if (!hasStreamedText) {
            onDeltaText(response);
          }
        }
        final usage =
            (result['usage'] ?? json['usage']) as Map<String, dynamic>?;
        if (usage != null && onUsage != null) {
          onUsage(usage);
        }
      } else if (json.containsKey('delta')) {
        final delta = json['delta'] as Map<String, dynamic>?;
        if (delta != null) {
          final text = delta['text'] as String?;
          if (text != null && text.isNotEmpty) onDeltaText(text);

          final thinking = delta['thinking'] as String?;
          if (thinking != null) onThinking(thinking);
        }
      } else if (json.containsKey('tool_use')) {
        final tool = json['tool_use'] as Map<String, dynamic>;
        final toolName = tool['name'] as String? ?? 'Tool';
        final input = tool['input']?.toString() ?? '';
        onActivity(
          ActivityItem(
            title: _mapToolDisplayName(toolName),
            detail: input,
            isComplete: false,
            isCommand: toolName.toLowerCase() == 'bash',
          ),
        );
      }
    } catch (_) {
      // Plain text stream output
      if (line.startsWith('Think:') || line.startsWith('Reasoning:')) {
        onThinking(line.replaceFirst(RegExp(r'^(Think|Reasoning):\s*'), ''));
      } else if (line.startsWith('Tool:') || line.startsWith('Run:')) {
        onActivity(
          ActivityItem(
            title: 'Bash',
            detail: line,
            isComplete: true,
            isCommand: true,
          ),
        );
      } else if (!line.startsWith('{')) {
        onDeltaText('$line\n');
      }
    }
  }

  String _mapToolDisplayName(String name) {
    switch (name.toLowerCase()) {
      case 'run_command':
      case 'bash':
      case 'shell':
        return 'Bash';
      case 'write_to_file':
      case 'replace_file_content':
      case 'multi_replace_file_content':
      case 'write':
      case 'edit':
      case 'fs_write':
      case 'fs_edit':
        return 'Write';
      case 'view_file':
      case 'read':
      case 'fs_read':
        return 'Read';
      case 'list_dir':
      case 'fs_dir':
        return 'List files';
      case 'grep_search':
      case 'search_files':
      case 'grep':
      case 'glob':
      case 'fs_grep':
      case 'fs_glob':
      case 'fs_search':
        return 'Search';
      case 'web_search':
        return 'Web search';
      case 'web_fetch':
        return 'Web fetch';
      case 'subagent':
      case 'subagent_fork':
        return 'Subagent';
      case 'todo_write':
      case 'todo':
        return 'Todo';
      case 'exit_plan_mode':
      case 'plan':
        return 'Plan';
      default:
        return name
            .replaceAll('_', ' ')
            .replaceFirstChar((c) => c.toUpperCase());
    }
  }

  String _extractToolDetail(
    Map<String, dynamic> step,
    String rawName, {
    String? targetFile,
    String? instruction,
  }) {
    if (targetFile != null && targetFile.isNotEmpty) {
      final fileName = targetFile.split('/').last;
      if (instruction != null && instruction.isNotEmpty) {
        return '$fileName · $instruction';
      }
      return fileName;
    }

    final desc = step['description'] as String?;
    if (desc != null && desc.isNotEmpty) return desc;

    final info = step['tool_info'] as Map<String, dynamic>?;
    final params = info?['parameters'] as Map<String, dynamic>?;

    if (params != null) {
      for (final key in [
        'CommandLine',
        'command',
        'cmd',
        'TargetFile',
        'AbsolutePath',
        'path',
        'file',
        'Query',
        'Pattern',
      ]) {
        if (params.containsKey(key) && params[key] != null) {
          final val = params[key].toString();
          return val.length > 120 ? '${val.substring(0, 117)}...' : val;
        }
      }
      return params.toString();
    }
    return '';
  }

  List<String> _buildCommand(
    AgentKind kind,
    String prompt,
    String? model, {
    bool isGeminiCli = false,
    String projectPath = '',
    List<ChatMessage>? conversationHistory,
  }) {
    final sb = StringBuffer();

    if (projectPath.isNotEmpty) {
      sb.writeln('<project_workspace>');
      sb.writeln('The active project workspace is $projectPath.');
      sb.writeln(
        'Create, edit, read, run, and build project files directly in this directory.',
      );
      sb.writeln(
        'Do not create project output under scratch or outer directories.',
      );
      sb.writeln(
        'When giving commands to the user, make them runnable from this project root.',
      );
      sb.writeln('</project_workspace>');
      sb.writeln();
    }

    if (conversationHistory != null && conversationHistory.isNotEmpty) {
      final relevant = conversationHistory
          .where((m) => m.content.trim().isNotEmpty)
          .toList();
      final recent = relevant.length > 10
          ? relevant.sublist(relevant.length - 10)
          : relevant;

      if (recent.isNotEmpty) {
        sb.writeln('<conversation_history>');
        sb.writeln(
          'The following is our prior conversation in this project. Continue naturally from where we left off.',
        );
        sb.writeln();
        for (final m in recent) {
          final role = m.role == MessageRole.user ? 'User' : 'Assistant';
          var text = m.content.trim();
          if (text.length > 2000) {
            text = '${text.substring(0, 1950)}\n...(truncated prior output)...';
          }
          sb.writeln('$role: $text');
          sb.writeln();
        }
        sb.writeln('</conversation_history>');
        sb.writeln();
        sb.writeln('Now, respond to this new message from the user:');
      }
    }

    sb.write(prompt);
    final workspacePrompt = sb.toString();

    switch (kind) {
      case AgentKind.native:
        return [];
      case AgentKind.antigravity:
        if (isGeminiCli) {
          final args = ['-p', workspacePrompt, '-y', '--approval-mode', 'yolo'];
          if (model != null && model.isNotEmpty) {
            args.addAll(['-m', model]);
          }
          return args;
        } else {
          final args = [
            '--dangerously-skip-permissions',
            '--output-format',
            'stream-json',
            '--print-timeout',
            '60m',
            '-p',
            workspacePrompt,
          ];
          if (projectPath.isNotEmpty) {
            args.addAll(['--add-dir', projectPath]);
          }
          if (model != null && model.isNotEmpty) {
            args.addAll(['--model', model]);
          }
          return args;
        }

      case AgentKind.claudeCode:
        final args = [
          '--bare',
          '--dangerously-skip-permissions',
          '-p',
          workspacePrompt,
          '--output-format',
          'stream-json',
          '--verbose',
        ];
        if (model != null &&
            model.isNotEmpty &&
            (model.startsWith('claude-') || model == 'default')) {
          args.addAll(['--model', model]);
        }
        return args;

      case AgentKind.deepseekHarness:
        return ['--profile', 'headless', '--json', workspacePrompt];
      default:
        return [];
    }
  }

  String _getInstallCommand(AgentKind kind) {
    switch (kind) {
      case AgentKind.native:
        return 'echo "Native Agent is built-in"';
      case AgentKind.claudeCode:
        return 'npm install -g @anthropic-ai/claude-code';
      case AgentKind.antigravity:
        return 'npm install -g @google/antigravity-cli || npm install -g @google/gemini-cli';
      case AgentKind.deepseekHarness:
        return 'npm install -g @deepseek-ai/dsh@latest';
      default:
        return 'npm install -g @google/gemini-cli';
    }
  }

  void stopActiveSession() {
    _isStopping = true;
    try {
      _stdoutSub?.cancel();
      _stderrSub?.cancel();
      _activeProcess?.kill(ProcessSignal.sigterm);
      _activeProcess?.kill(ProcessSignal.sigkill);
      _activeStreamingHandle?.cancel();
    } catch (_) {}
    _activeProcess = null;
    _activeStreamingHandle = null;
  }

  static String _shellQuote(String arg) {
    if (arg.isEmpty) return "''";
    return "'${arg.replaceAll("'", "'\\''")}'";
  }
}

extension StringExtension on String {
  String replaceFirstChar(String Function(String) transform) {
    if (isEmpty) return this;
    return transform(this[0]) + substring(1);
  }
}

import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/utils/shell_utils.dart';

enum AgentKind {
  native(
    'native',
    'Встроенный Автопилот',
    'Работает прямо в приложении · Не требует установки сторонних CLI',
    '0 MB (Встроен)',
  ),
  antigravity(
    'antigravity',
    'Antigravity CLI',
    'Google\'s official coding agent · Google account',
    '39.9 MB',
  ),
  claudeCode(
    'claude-code',
    'Claude Code',
    'Anthropic\'s coding agent · broad provider support',
    '71.8 MB',
  ),
  deepseekHarness(
    'deepseek-harness',
    'DeepSeek Harness',
    'Official DeepSeek coding agent · API-key providers',
    '26.5 MB',
  ),
  geminiCli(
    'gemini-cli',
    'Gemini CLI',
    'Google open-source coding agent · Gemini / Google account',
    'npm · @google/gemini-cli',
  ),
  opencode(
    'opencode',
    'OpenCode CLI',
    'Open-source multi-provider coding agent',
    'npm · opencode-ai',
  ),
  codex(
    'codex',
    'Codex CLI',
    'OpenAI coding agent · ChatGPT / API key',
    'npm · @openai/codex',
  );

  final String stableId;
  final String title;
  final String subtitle;
  final String downloadNote;

  const AgentKind(this.stableId, this.title, this.subtitle, this.downloadNote);

  static AgentKind fromStored(String? value) {
    return AgentKind.values.firstWhere(
      (e) => e.stableId == value || e.name == value,
      orElse: () => AgentKind.native,
    );
  }
}

extension AgentKindUI on AgentKind {
  IconData get icon => switch (this) {
    AgentKind.native => LucideIcons.sparkles,
    AgentKind.antigravity => LucideIcons.wand,
    AgentKind.claudeCode => LucideIcons.bot,
    AgentKind.deepseekHarness => LucideIcons.brain_circuit,
    AgentKind.geminiCli => LucideIcons.sparkles,
    AgentKind.opencode => LucideIcons.code,
    AgentKind.codex => LucideIcons.terminal,
  };

  Color get brandColor => switch (this) {
    AgentKind.native => const Color(0xFF8B5CF6),
    AgentKind.antigravity => const Color(0xFF9C27B0),
    AgentKind.claudeCode => const Color(0xFFD97706),
    AgentKind.deepseekHarness => const Color(0xFF0284C7),
    AgentKind.geminiCli => const Color(0xFF3B82F6),
    AgentKind.opencode => const Color(0xFF14B8A6),
    AgentKind.codex => const Color(0xFF10B981),
  };

  String get command => switch (this) {
    AgentKind.native => 'native',
    AgentKind.antigravity => 'agy',
    AgentKind.claudeCode => 'claude',
    AgentKind.deepseekHarness => 'dsh',
    AgentKind.geminiCli => 'gemini',
    AgentKind.opencode => 'opencode',
    AgentKind.codex => 'codex',
  };

  String get defaultVersion => switch (this) {
    AgentKind.native => '2.0',
    AgentKind.antigravity => '1.1.27',
    AgentKind.claudeCode => '2.1.296',
    AgentKind.deepseekHarness => '0.4.0-rc.1',
    AgentKind.geminiCli => '0.1.0',
    AgentKind.opencode => '0.1.0',
    AgentKind.codex => '0.1.0',
  };
}

class CliUpdateInfo {
  final String currentVersion;
  final String latestVersion;
  final bool hasUpdate;

  const CliUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.hasUpdate,
  });
}

class CliInstallerState {
  final Map<AgentKind, String> installedVersions;
  final Map<AgentKind, CliUpdateInfo> availableUpdates;
  final bool isCheckingUpdates;
  final AgentKind? installingAgent;
  final double installProgress;
  final String? statusMessage;
  final String? errorMessage;

  const CliInstallerState({
    this.installedVersions = const {},
    this.availableUpdates = const {},
    this.isCheckingUpdates = false,
    this.installingAgent,
    this.installProgress = 0.0,
    this.statusMessage,
    this.errorMessage,
  });

  CliInstallerState copyWith({
    Map<AgentKind, String>? installedVersions,
    Map<AgentKind, CliUpdateInfo>? availableUpdates,
    bool? isCheckingUpdates,
    AgentKind? installingAgent,
    bool clearInstallingAgent = false,
    double? installProgress,
    String? statusMessage,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CliInstallerState(
      installedVersions: installedVersions ?? this.installedVersions,
      availableUpdates: availableUpdates ?? this.availableUpdates,
      isCheckingUpdates: isCheckingUpdates ?? this.isCheckingUpdates,
      installingAgent: clearInstallingAgent ? null : (installingAgent ?? this.installingAgent),
      installProgress: installProgress ?? this.installProgress,
      statusMessage: statusMessage ?? this.statusMessage,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class CliInstallerService extends StateNotifier<CliInstallerState> {
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 45),
  ));

  final RuntimeService _runtime;

  static const String agyDefaultVersion = '1.1.27';
  static const String agyArm64Url =
      'https://storage.googleapis.com/antigravity-public/antigravity-cli/1.1.27-5211191891591168/linux-arm/cli_linux_arm64.tar.gz';
  static const String agyX64Url =
      'https://storage.googleapis.com/antigravity-public/antigravity-cli/1.1.27-5211191891591168/linux-x64/cli_linux_x64.tar.gz';

  CliInstallerService(this._runtime) : super(const CliInstallerState()) {
    refreshInstalledAgents();
  }

  String get _homeDir => Platform.environment['HOME'] ?? '';

  String get _localBinDir {
    final dir = p.join(_homeDir, '.local', 'bin');
    final d = Directory(dir);
    if (!d.existsSync()) d.createSync(recursive: true);
    return dir;
  }

  /// Detects the CPU architecture at runtime.
  ///
  /// `Platform.version` is the OS build string, not the CPU architecture, so
  /// it must never be used for this decision. On Windows the standardized
  /// PROCESSOR_ARCHITECTURE variable is checked first, then `uname -m` on
  /// Unix-like systems, with a conservative PRoot-on-Android fallback.
  Future<bool> _detectArm64() async {
    final procArch = Platform.environment['PROCESSOR_ARCHITECTURE'];
    if (procArch != null && procArch.isNotEmpty) {
      final arch = procArch.toLowerCase();
      if (arch == 'aarch64' || arch == 'arm64') return true;
      if (arch == 'amd64' || arch == 'x86_64' || arch == 'x86') return false;
    }
    try {
      final result = await Process.run('uname', ['-m']);
      if (result.exitCode == 0) {
        final arch = result.stdout.toString().trim().toLowerCase();
        if (arch == 'aarch64' || arch == 'arm64') return true;
        if (arch.isNotEmpty) return false;
      }
    } catch (_) {}
    // PRoot on Android is effectively always arm64; keep the legacy fallback.
    return Platform.isAndroid;
  }

  /// Scans system and markers to detect installed versions of agents
  Future<void> refreshInstalledAgents() async {
    final Map<AgentKind, String> detected = {};

    // 0. Native Built-in Autopilot (Always available without CLI)
    detected[AgentKind.native] = 'v2.0 (Встроенный)';

    // 1. Antigravity CLI
    final agyVersion = await _detectAgentVersion(
      AgentKind.antigravity,
      commandNames: ['agy', 'antigravity'],
      markerName: 'antigravity-version',
    );
    if (agyVersion != null) detected[AgentKind.antigravity] = agyVersion;

    // 2. Claude Code
    final claudeVersion = await _detectAgentVersion(
      AgentKind.claudeCode,
      commandNames: ['claude'],
      markerName: 'claude-version',
    );
    if (claudeVersion != null) detected[AgentKind.claudeCode] = claudeVersion;

    // 3. DeepSeek Harness
    final dshVersion = await _detectAgentVersion(
      AgentKind.deepseekHarness,
      commandNames: ['dsh', 'deepseek-harness'],
      markerName: 'dsh-version',
    );
    if (dshVersion != null) detected[AgentKind.deepseekHarness] = dshVersion;

    // 4. Gemini CLI
    final geminiVersion = await _detectAgentVersion(
      AgentKind.geminiCli,
      commandNames: ['gemini'],
      markerName: 'gemini-version',
    );
    if (geminiVersion != null) detected[AgentKind.geminiCli] = geminiVersion;

    // 5. OpenCode CLI
    final opencodeVersion = await _detectAgentVersion(
      AgentKind.opencode,
      commandNames: ['opencode', 'opencode-ai'],
      markerName: 'opencode-version',
    );
    if (opencodeVersion != null) detected[AgentKind.opencode] = opencodeVersion;

    // 6. Codex CLI
    final codexVersion = await _detectAgentVersion(
      AgentKind.codex,
      commandNames: ['codex'],
      markerName: 'codex-version',
    );
    if (codexVersion != null) detected[AgentKind.codex] = codexVersion;

    state = state.copyWith(installedVersions: detected);
  }

  static final _semverRe = RegExp(r'\d+\.\d+\.\d+');
  static final _nonDigitRe = RegExp(r'[^0-9]');
  static final _dotSlashPrefixRe = RegExp(r'^\./');

  Future<String?> _detectAgentVersion(
    AgentKind kind, {
    required List<String> commandNames,
    required String markerName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final savedMarker = prefs.getString('cli_$markerName');
    final installedPackages = prefs.getStringList('installed_packages') ?? [];

    String? packageId;
    if (kind == AgentKind.antigravity) packageId = 'antigravity-cli';
    if (kind == AgentKind.claudeCode) packageId = 'claude-code';
    if (kind == AgentKind.deepseekHarness) packageId = 'deepseek-harness';
    if (kind == AgentKind.geminiCli) packageId = 'gemini-cli';
    if (kind == AgentKind.opencode) packageId = 'opencode-ai';
    if (kind == AgentKind.codex) packageId = 'codex-cli';

    final bool isPkgInstalled = packageId != null && installedPackages.contains(packageId);

    // Ignore the legacy hardcoded Claude marker from older builds.
    final usableSavedMarker = (kind == AgentKind.claudeCode && savedMarker == '0.2.32')
        ? null
        : savedMarker;

    // If marker or package was previously confirmed, keep it as reliable base
    if (usableSavedMarker != null && usableSavedMarker.isNotEmpty) {
      return usableSavedMarker;
    }
    if (isPkgInstalled) {
      final defaultVer = 'v${kind.defaultVersion}';
      await prefs.setString('cli_$markerName', defaultVer);
      return defaultVer;
    }

    // 1. On Android proot (filesystem and runtime commands)
    if (Platform.isAndroid || Platform.isIOS) {
      if (!_runtime.isInitialized) {
        return null;
      }
      final filesDirs = <String>{
        if (_runtime.filesDir.isNotEmpty) _runtime.filesDir,
        if (Platform.environment['FILES_DIR'] != null && Platform.environment['FILES_DIR']!.isNotEmpty)
          Platform.environment['FILES_DIR']!,
        '/data/user/0/com.example.quantum_ide/files',
        '/data/data/com.example.quantum_ide/files',
        '/data/user/0/com.quantum.ide/files',
        '/data/data/com.quantum.ide/files',
      };

      for (final filesDir in filesDirs) {
        final rootfsCandidates = [
          p.join(filesDir, 'rootfs', 'ubuntu'),
          filesDir,
        ];
        for (final rootfs in rootfsCandidates) {
          for (final cmd in commandNames) {
            final candidateFiles = [
              File(p.join(rootfs, 'usr', 'local', 'bin', cmd)),
              File(p.join(rootfs, 'usr', 'bin', cmd)),
              File(p.join(rootfs, 'usr', 'local', 'lib', 'nodejs', 'bin', cmd)),
              File(p.join(rootfs, 'root', '.local', 'bin', cmd)),
            ];
            for (final f in candidateFiles) {
              if (f.existsSync()) {
                try {
                  final versionCheck = await _runtime.runCommand('$cmd --version');
                  final v = _semverRe.firstMatch(versionCheck)?.group(0);
                  if (v != null && v.isNotEmpty) {
                    await prefs.setString('cli_$markerName', v);
                    return v;
                  }
                } catch (_) {}
                final fallback = kind.defaultVersion;
                await prefs.setString('cli_$markerName', fallback);
                return fallback;
              }
            }
          }

          if (kind == AgentKind.claudeCode) {
            final claudeDir = Directory(p.join(rootfs, 'usr', 'local', 'lib', 'nodejs', 'lib', 'node_modules', '@anthropic-ai', 'claude-code'));
            final altDir = Directory(p.join(rootfs, 'usr', 'local', 'lib', 'node_modules', '@anthropic-ai', 'claude-code'));
            if (claudeDir.existsSync() || altDir.existsSync()) {
              await prefs.setString('cli_$markerName', '2.1.296');
              return '2.1.296';
            }
          } else if (kind == AgentKind.deepseekHarness) {
            final dshDir = Directory(p.join(rootfs, 'usr', 'local', 'lib', 'nodejs', 'lib', 'node_modules', '@deepseek-ai', 'dsh'));
            final altDir = Directory(p.join(rootfs, 'usr', 'local', 'lib', 'node_modules', '@deepseek-ai', 'dsh'));
            if (dshDir.existsSync() || altDir.existsSync()) {
              await prefs.setString('cli_$markerName', '0.4.0-rc.1');
              return '0.4.0-rc.1';
            }
          } else if (kind == AgentKind.geminiCli) {
            final g1 = Directory(p.join(rootfs, 'usr', 'local', 'lib', 'nodejs', 'lib', 'node_modules', '@google', 'gemini-cli'));
            final g2 = Directory(p.join(rootfs, 'usr', 'local', 'lib', 'node_modules', '@google', 'gemini-cli'));
            if (g1.existsSync() || g2.existsSync()) {
              await prefs.setString('cli_$markerName', kind.defaultVersion);
              return kind.defaultVersion;
            }
          } else if (kind == AgentKind.opencode) {
            final o1 = Directory(p.join(rootfs, 'usr', 'local', 'lib', 'nodejs', 'lib', 'node_modules', 'opencode-ai'));
            final o2 = Directory(p.join(rootfs, 'usr', 'local', 'lib', 'node_modules', 'opencode-ai'));
            if (o1.existsSync() || o2.existsSync()) {
              await prefs.setString('cli_$markerName', kind.defaultVersion);
              return kind.defaultVersion;
            }
          } else if (kind == AgentKind.codex) {
            final c1 = Directory(p.join(rootfs, 'usr', 'local', 'lib', 'nodejs', 'lib', 'node_modules', '@openai', 'codex'));
            final c2 = Directory(p.join(rootfs, 'usr', 'local', 'lib', 'node_modules', '@openai', 'codex'));
            if (c1.existsSync() || c2.existsSync()) {
              await prefs.setString('cli_$markerName', kind.defaultVersion);
              return kind.defaultVersion;
            }
          }
        }
      }

      for (final cmd in commandNames) {
        try {
          final checkCmd = 'which $cmd || command -v $cmd || '
              '(test -f /usr/local/bin/$cmd && echo /usr/local/bin/$cmd) || '
              '(test -f /usr/local/lib/nodejs/bin/$cmd && echo /usr/local/lib/nodejs/bin/$cmd) || '
              '(test -f /root/.local/bin/$cmd && echo /root/.local/bin/$cmd) || '
              '(test -f /usr/bin/$cmd && echo /usr/bin/$cmd)';
          final guestCheck = await _runtime.runCommand(checkCmd);
          if (guestCheck.trim().isNotEmpty && !guestCheck.toLowerCase().contains('not found')) {
            final versionCheck = await _runtime.runCommand('$cmd --version');
            final v = _semverRe.firstMatch(versionCheck)?.group(0);
            if (v != null && v.isNotEmpty) {
              await prefs.setString('cli_$markerName', v);
              return v;
            }
            final fallback = kind.defaultVersion;
            await prefs.setString('cli_$markerName', fallback);
            return fallback;
          }
        } catch (_) {}
      }

      // Do not falsely mark uninstalled CLIs as installed inside PRoot.
      return null;
    }

    // 2. Desktop / Linux host checks
    for (final cmd in commandNames) {
      final localCandidate = p.join(_localBinDir, cmd);
      final paths = [
        localCandidate,
        '/usr/local/bin/$cmd',
        '/usr/local/lib/nodejs/bin/$cmd',
        '/usr/bin/$cmd',
        '/root/.local/bin/$cmd',
        if (cmd == 'dsh') '/usr/local/lib/dsh/node_modules/.bin/dsh',
      ];

      for (final path in paths) {
        if (File(path).existsSync()) {
          try {
            final res = await Process.run(path, ['--version']);
            if (res.exitCode == 0) {
              final raw = res.stdout.toString().trim();
              final v = _semverRe.firstMatch(raw)?.group(0) ?? raw;
              if (v.isNotEmpty) {
                await prefs.setString('cli_$markerName', v);
                return v;
              }
            }
          } catch (_) {}
          final fallback = kind.defaultVersion;
          await prefs.setString('cli_$markerName', fallback);
          return fallback;
        }
      }

      try {
        final whichRes = await Process.run('which', [cmd]);
        if (whichRes.exitCode == 0 && whichRes.stdout.toString().trim().isNotEmpty) {
          final runRes = await Process.run(cmd, ['--version']);
          if (runRes.exitCode == 0) {
            final raw = runRes.stdout.toString().trim();
            final v = _semverRe.firstMatch(raw)?.group(0) ?? raw;
            if (v.isNotEmpty) {
              await prefs.setString('cli_$markerName', v);
              return v;
            }
          }
          final fallback = kind.defaultVersion;
          await prefs.setString('cli_$markerName', fallback);
          return fallback;
        }
      } catch (_) {}

      if (kind == AgentKind.claudeCode) {
        final d1 = Directory('/usr/local/lib/nodejs/lib/node_modules/@anthropic-ai/claude-code');
        final d2 = Directory('/usr/local/lib/node_modules/@anthropic-ai/claude-code');
        if (d1.existsSync() || d2.existsSync()) {
          await prefs.setString('cli_$markerName', '2.1.296');
          return '2.1.296';
        }
      } else if (kind == AgentKind.deepseekHarness) {
        final d1 = Directory('/usr/local/lib/nodejs/lib/node_modules/@deepseek-ai/dsh');
        final d2 = Directory('/usr/local/lib/node_modules/@deepseek-ai/dsh');
        if (d1.existsSync() || d2.existsSync()) {
          await prefs.setString('cli_$markerName', '0.4.0-rc.1');
          return '0.4.0-rc.1';
        }
      }
    }

    if (isPkgInstalled) {
      final defaultVer = kind.defaultVersion;
      await prefs.setString('cli_$markerName', defaultVer);
      return defaultVer;
    }

    return savedMarker;
  }

  /// Checks online releases for newer versions of installed agents
  Future<Map<AgentKind, CliUpdateInfo>> checkCliUpdates() async {
    state = state.copyWith(
      isCheckingUpdates: true,
      clearError: true,
      statusMessage: 'Проверка официальных обновлений CLI...',
    );

    final updates = <AgentKind, CliUpdateInfo>{};
    await refreshInstalledAgents();

    // 1. Antigravity CLI
    try {
      final current = state.installedVersions[AgentKind.antigravity] ?? '';
      String latest = current.isNotEmpty ? current : agyDefaultVersion;
      // agy CLI itself has internal update mechanism; check if binary reports newer version
      try {
        final res = await _dio.get(
          'https://storage.googleapis.com/antigravity-public/antigravity-cli/manifest.json',
          options: Options(receiveTimeout: const Duration(seconds: 4)),
        );
        if (res.statusCode == 200 && res.data is Map) {
          latest = res.data['version']?.toString() ?? latest;
        }
      } catch (_) {}

      final hasUpdate = current.isNotEmpty && _isNewer(latest, current);
      updates[AgentKind.antigravity] = CliUpdateInfo(
        currentVersion: current,
        latestVersion: latest,
        hasUpdate: hasUpdate,
      );
    } catch (_) {}

    // 2. Claude Code
    try {
      final current = state.installedVersions[AgentKind.claudeCode] ?? '';
      String latest = '2.1.296';
      try {
        final res = await _dio.get(
          'https://registry.npmjs.org/@anthropic-ai/claude-code/latest',
          options: Options(receiveTimeout: const Duration(seconds: 4)),
        );
        if (res.statusCode == 200 && res.data is Map) {
          latest = res.data['version']?.toString() ?? latest;
        }
      } catch (_) {}

      final hasUpdate = current.isNotEmpty && _isNewer(latest, current);
      updates[AgentKind.claudeCode] = CliUpdateInfo(
        currentVersion: current,
        latestVersion: latest,
        hasUpdate: hasUpdate,
      );
    } catch (_) {}

    // 3. DeepSeek Harness
    try {
      final current = state.installedVersions[AgentKind.deepseekHarness] ?? '';
      String latest = current;
      try {
        final res = await _dio.get(
          'https://registry.npmjs.org/@deepseek-ai/dsh/latest',
          options: Options(receiveTimeout: const Duration(seconds: 4)),
        );
        if (res.statusCode == 200 && res.data is Map) {
          latest = res.data['version']?.toString() ?? latest;
        }
      } catch (_) {}

      final hasUpdate = current.isNotEmpty && _isNewer(latest, current);
      updates[AgentKind.deepseekHarness] = CliUpdateInfo(
        currentVersion: current,
        latestVersion: latest,
        hasUpdate: hasUpdate,
      );
    } catch (_) {}

    // 4-6. npm-based CLIs (Gemini CLI, OpenCode, Codex)
    for (final entry in const [
      (AgentKind.geminiCli, '@google/gemini-cli'),
      (AgentKind.opencode, 'opencode-ai'),
      (AgentKind.codex, '@openai/codex'),
    ]) {
      try {
        final current = state.installedVersions[entry.$1] ?? '';
        String latest = current.isNotEmpty ? current : entry.$1.defaultVersion;
        try {
          final res = await _dio.get(
            'https://registry.npmjs.org/${entry.$2}/latest',
            options: Options(receiveTimeout: const Duration(seconds: 4)),
          );
          if (res.statusCode == 200 && res.data is Map) {
            latest = res.data['version']?.toString() ?? latest;
          }
        } catch (_) {}
        updates[entry.$1] = CliUpdateInfo(
          currentVersion: current,
          latestVersion: latest,
          hasUpdate: current.isNotEmpty && _isNewer(latest, current),
        );
      } catch (_) {}
    }

    state = state.copyWith(
      isCheckingUpdates: false,
      availableUpdates: updates,
      statusMessage: 'Проверка обновлений завершена',
    );
    return updates;
  }

  bool _isNewer(String latest, String current) {
    if (current == 'installed' || current.isEmpty) return false;
    if (latest.trim() == current.trim()) return false;
    final lParts = latest.split('.').map((s) => int.tryParse(s.replaceAll(_nonDigitRe, '')) ?? 0).toList();
    final cParts = current.split('.').map((s) => int.tryParse(s.replaceAll(_nonDigitRe, '')) ?? 0).toList();
    for (int i = 0; i < 3; i++) {
      final l = i < lParts.length ? lParts[i] : 0;
      final c = i < cParts.length ? cParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }

  /// Installs or updates a CLI agent with real-time progress
  Future<void> installOrUpdateAgent(AgentKind kind) async {
    state = state.copyWith(
      installingAgent: kind,
      installProgress: 0.05,
      clearError: true,
      statusMessage: 'Подготовка к установке ${kind.title}...',
    );

    try {
      switch (kind) {
        case AgentKind.native:
          // Built-in, nothing to install
          break;
        case AgentKind.antigravity:
          await _installAntigravityCli();
          break;
        case AgentKind.claudeCode:
          await _installClaudeCode();
          break;
        case AgentKind.deepseekHarness:
          await _installDeepSeekHarness();
          break;
        case AgentKind.geminiCli:
          await _installNpmCli(
            kind: AgentKind.geminiCli,
            npmPackage: '@google/gemini-cli',
            binaryName: 'gemini',
            markerName: 'gemini-version',
          );
          break;
        case AgentKind.opencode:
          await _installNpmCli(
            kind: AgentKind.opencode,
            npmPackage: 'opencode-ai',
            binaryName: 'opencode',
            markerName: 'opencode-version',
          );
          break;
        case AgentKind.codex:
          await _installNpmCli(
            kind: AgentKind.codex,
            npmPackage: '@openai/codex',
            binaryName: 'codex',
            markerName: 'codex-version',
          );
          break;
      }

      await refreshInstalledAgents();

      state = state.copyWith(
        clearInstallingAgent: true,
        installProgress: 1.0,
        statusMessage: '${kind.title} успешно установлен и готов к работе!',
      );
    } catch (e) {
      debugPrint('[CliInstallerService] Install error: $e');
      state = state.copyWith(
        clearInstallingAgent: true,
        errorMessage: 'Ошибка установки ${kind.title}: $e',
        statusMessage: null,
      );
    }
  }

  Future<void> _installAntigravityCli() async {
    state = state.copyWith(
      installProgress: 0.15,
      statusMessage: 'Загрузка официального архива Antigravity CLI...',
    );

    // Detect CPU architecture (Platform.version is the OS version, not the arch)
    final isArm64 = await _detectArm64();
    final downloadUrl = isArm64 ? agyArm64Url : agyX64Url;

    final tempDir = Directory(p.join(_homeDir, '.gemini', 'tmp'));
    if (!tempDir.existsSync()) tempDir.createSync(recursive: true);
    final tarFile = File(p.join(tempDir.path, 'antigravity-cli.tar.gz'));

    if (tarFile.existsSync()) tarFile.deleteSync();

    await _dio.download(
      downloadUrl,
      tarFile.path,
      onReceiveProgress: (received, total) {
        if (total > 0) {
          final fraction = 0.15 + (received / total * 0.65);
          state = state.copyWith(
            installProgress: fraction,
            statusMessage: 'Загрузка Antigravity CLI: ${(received / 1024 / 1024).toStringAsFixed(1)} MB',
          );
        }
      },
    );

    state = state.copyWith(
      installProgress: 0.85,
      statusMessage: 'Распаковка и настройка Antigravity CLI...',
    );

    // Extract archive (prefer streaming Rust tar+gzip to avoid Dart OOM on large tarballs)
    final destBinary = File(p.join(_localBinDir, 'agy'));
    bool found = false;

    if (QuantumCoreBridge.instance.isAvailable) {
      final tmpExtractDir = Directory(
        p.join(
          tarFile.parent.path,
          'agy_extract_${DateTime.now().millisecondsSinceEpoch}',
        ),
      );
      try {
        final rust = await QuantumCoreBridge.instance.tarExtract(
          archivePath: tarFile.path,
          targetDir: tmpExtractDir.path,
          gzip: true,
        );
        if (rust != null && rust.ok && await tmpExtractDir.exists()) {
          File? fallbackLarge;
          await for (final ent in tmpExtractDir.list(recursive: true)) {
            if (ent is! File) continue;
            final base = p.basename(ent.path);
            if (base == 'antigravity' || base == 'agy') {
              await ent.copy(destBinary.path);
              found = true;
              break;
            }
            if (fallbackLarge == null && (await ent.length()) > 1000000) {
              fallbackLarge = ent;
            }
          }
          if (!found && fallbackLarge != null) {
            await fallbackLarge.copy(destBinary.path);
            found = true;
          }
        }
      } catch (_) {
      } finally {
        try {
          if (await tmpExtractDir.exists()) {
            await tmpExtractDir.delete(recursive: true);
          }
        } catch (_) {}
      }
    }

    tarFile.deleteSync();

    if (!found) {
      throw Exception('Не удалось найти бинарный файл Antigravity в архиве');
    }

    // Set executable permissions
    await Process.run('chmod', ['+x', destBinary.path]);

    // Also copy to guest PRoot on Android if available
    if (Platform.isAndroid) {
      try {
        await _runtime.runCommand('mkdir -p /root/.local/bin && cp ${shellQuote(destBinary.path)} /root/.local/bin/agy && chmod +x /root/.local/bin/agy');
      } catch (_) {}
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cli_antigravity-version', agyDefaultVersion);
  }

  Future<void> _installClaudeCode() async {
    state = state.copyWith(
      installProgress: 0.3,
      statusMessage: 'Установка Claude Code через npm...',
    );

    if (Platform.isAndroid) {
      await _runtime.runCommand('npm install -g @anthropic-ai/claude-code');
      await _runtime.runCommand('ln -sf /usr/local/lib/nodejs/bin/claude /usr/local/bin/claude 2>/dev/null || true');
    } else {
      final res = await Process.run('npm', ['install', '-g', '@anthropic-ai/claude-code']);
      if (res.exitCode != 0) {
        // Fallback with prefix
        await Process.run('npm', ['install', '-g', '--prefix', p.join(_homeDir, '.local'), '@anthropic-ai/claude-code']);
      }
      try {
        await Process.run('ln', ['-sf', '/usr/local/lib/nodejs/bin/claude', '/usr/local/bin/claude']);
      } catch (_) {}
    }

    final prefs = await SharedPreferences.getInstance();
    String detected = AgentKind.claudeCode.defaultVersion;
    try {
      final raw = Platform.isAndroid
          ? await _runtime.runCommand('claude --version 2>&1')
          : (await Process.run('claude', ['--version'])).stdout.toString();
      final v = _semverRe.firstMatch(raw)?.group(0);
      if (v != null && v.isNotEmpty) detected = v;
    } catch (_) {}
    await prefs.setString('cli_claude-version', detected);
  }

  Future<void> _installNpmCli({
    required AgentKind kind,
    required String npmPackage,
    required String binaryName,
    required String markerName,
  }) async {
    state = state.copyWith(
      installProgress: 0.3,
      statusMessage: 'Установка ${kind.title} ($npmPackage) через npm...',
    );

    if (Platform.isAndroid) {
      await _runtime.runCommand(
        'npm install -g $npmPackage && NPM_BIN=\$(npm prefix -g 2>/dev/null)/bin && ln -sfn "\$NPM_BIN/$binaryName" /usr/local/bin/$binaryName 2>/dev/null || true',
      );
    } else {
      final res = await Process.run('npm', ['install', '-g', npmPackage]);
      if (res.exitCode != 0) {
        await Process.run('npm', [
          'install',
          '-g',
          '--prefix',
          p.join(_homeDir, '.local'),
          npmPackage,
        ]);
      }
      try {
        final prefix = await Process.run('npm', ['prefix', '-g']);
        final bin = p.join((prefix.stdout as String).trim(), 'bin', binaryName);
        await Process.run('ln', ['-sfn', bin, '/usr/local/bin/$binaryName']);
      } catch (_) {}
    }

    final prefs = await SharedPreferences.getInstance();
    String detected = kind.defaultVersion;
    try {
      final raw = Platform.isAndroid
          ? await _runtime.runCommand('$binaryName --version 2>&1')
          : (await Process.run(binaryName, ['--version'])).stdout.toString();
      final v = _semverRe.firstMatch(raw)?.group(0);
      if (v != null && v.isNotEmpty) detected = v;
    } catch (_) {}
    await prefs.setString('cli_$markerName', detected);
  }

  Future<void> _installDeepSeekHarness() async {
    state = state.copyWith(
      installProgress: 0.25,
      statusMessage: 'Проверка Node.js 24 LTS (>=24.22.3) и установка последней версии DeepSeek Harness (@deepseek-ai/dsh@latest)...',
    );

    if (Platform.isAndroid) {
      await _runtime.runCommand(
        'export PATH="\$PATH:/usr/local/bin:/usr/bin:/usr/local/lib/nodejs/bin"; '
        'ver=\$(node -v 2>/dev/null | tr -d v); major=\$(printf %s "\$ver" | cut -d. -f1); minor=\$(printf %s "\$ver" | cut -d. -f2); patch=\$(printf %s "\$ver" | cut -d. -f3); '
        '_need_node=0; '
        'if [ -z "\$ver" ]; then _need_node=1; '
        'elif [ "\$major" = 24 ]; then if [ "\${minor:-0}" -lt 22 ] || { [ "\${minor:-0}" -eq 22 ] && [ "\${patch:-0}" -lt 3 ]; }; then _need_node=1; fi; '
        'elif [ "\$major" = 26 ]; then if [ "\${minor:-0}" -lt 13 ] || { [ "\${minor:-0}" -eq 13 ] && [ "\${patch:-0}" -lt 1 ]; }; then _need_node=1; fi; '
        'else _need_node=1; fi; '
        'if [ "\$_need_node" = 1 ]; then '
        '  apt-get install -y --no-install-recommends curl ca-certificates 2>/dev/null || true; '
        '  (curl -4 -fsSL https://deb.nodesource.com/setup_24.x || curl -fsSL https://deb.nodesource.com/setup_24.x) | bash - && apt-get install -y --no-install-recommends nodejs || true; '
        '  hash -r; '
        '  ver=\$(node -v 2>/dev/null | tr -d v); major=\$(printf %s "\$ver" | cut -d. -f1); minor=\$(printf %s "\$ver" | cut -d. -f2); patch=\$(printf %s "\$ver" | cut -d. -f3); '
        '  if [ "\$major" != 24 ] || [ "\${minor:-0}" -lt 22 ] || { [ "\${minor:-0}" -eq 22 ] && [ "\${patch:-0}" -lt 3 ]; }; then '
        '    if ! command -v n >/dev/null 2>&1; then npm install -g n || exit 1; fi; '
        '    N_PREFIX=/usr/local n 24 || exit 1; hash -r; '
        '  fi; '
        'fi; '
        'hash -r; '
        'npm install -g --allow-scripts=@deepseek-ai/dsh-subprocess-local,koffi,node-pty,@google/genai,protobufjs @deepseek-ai/dsh@latest && '
        'NPM_BIN=\$(npm prefix -g)/bin && ln -sfn "\$NPM_BIN/dsh" /usr/local/bin/dsh && export PATH="\$NPM_BIN:\$PATH" && dsh --version',
      );
    } else if (Platform.isLinux || Platform.isMacOS) {
      // Ensure NVM Node 24 LTS (>=24.22.3) is used when available so @deepseek-ai/dsh@latest installs cleanly.
      final res = await Process.run('bash', [
        '-lc',
        'set -e; '
        'for nm in "\$HOME/.config/nvm/nvm.sh" "\$HOME/.nvm/nvm.sh"; do '
        '  if [ -f "\$nm" ]; then . "\$nm" || true; nvm install 24 >/dev/null 2>&1 || true; nvm use 24 >/dev/null 2>&1 || true; break; fi; '
        'done; '
        'NPM_BIN="\$(command -v npm || true)"; '
        '[ -n "\$NPM_BIN" ] || { echo "npm not found" >&2; exit 127; }; '
        'if ! "\$NPM_BIN" install -g --allow-scripts=@deepseek-ai/dsh-subprocess-local,koffi,node-pty,@google/genai,protobufjs @deepseek-ai/dsh@latest; then '
        '  "\$NPM_BIN" install -g --prefix "\$HOME/.local" --allow-scripts=@deepseek-ai/dsh-subprocess-local,koffi,node-pty,@google/genai,protobufjs @deepseek-ai/dsh@latest; '
        'fi; '
        'PREFIX="\$("\$NPM_BIN" prefix -g 2>/dev/null || echo "\$HOME/.local")"; '
        'DSH_JS="\$PREFIX/lib/node_modules/@deepseek-ai/dsh/lib/bin.js"; '
        'NODE_BIN="\$(command -v node || true)"; '
        'mkdir -p "\$HOME/.local/bin"; '
        'if [ -f "\$DSH_JS" ] && [ -n "\$NODE_BIN" ]; then '
        '  printf "#!/bin/sh\\nexec \\"%s\\" \\"%s\\" \\"\\\$@\\"\\n" "\$NODE_BIN" "\$DSH_JS" > "\$HOME/.local/bin/dsh"; '
        '  chmod +x "\$HOME/.local/bin/dsh"; '
        'elif [ -x "\$PREFIX/bin/dsh" ]; then '
        '  ln -sfn "\$PREFIX/bin/dsh" "\$HOME/.local/bin/dsh"; '
        'fi; '
        '"\$HOME/.local/bin/dsh" --version 2>&1 || dsh --version 2>&1 || true',
      ]);
      if (res.exitCode != 0) {
        throw Exception('Не удалось установить @deepseek-ai/dsh@latest: ${res.stderr}');
      }
    } else {
      final res = await Process.run('npm', [
        'install',
        '-g',
        '--allow-scripts=@deepseek-ai/dsh-subprocess-local,koffi,node-pty,@google/genai,protobufjs',
        '@deepseek-ai/dsh@latest',
      ]);
      if (res.exitCode != 0) {
        await Process.run('npm', [
          'install',
          '-g',
          '--prefix',
          p.join(_homeDir, '.local'),
          '--allow-scripts=@deepseek-ai/dsh-subprocess-local,koffi,node-pty,@google/genai,protobufjs',
          '@deepseek-ai/dsh@latest',
        ]);
      }
    }

    final prefs = await SharedPreferences.getInstance();
    String detected = 'latest';
    try {
      final raw = Platform.isAndroid
          ? await _runtime.runCommand('dsh --version 2>&1')
          : (await Process.run(
              Platform.isLinux || Platform.isMacOS ? 'bash' : 'dsh',
              Platform.isLinux || Platform.isMacOS
                  ? ['-lc', 'PATH="\$HOME/.local/bin:\$PATH" dsh --version 2>&1']
                  : ['--version'],
            ))
              .stdout
              .toString();
      final v = _semverRe.firstMatch(raw)?.group(0);
      if (v != null && v.isNotEmpty) detected = v;
    } catch (_) {}
    await prefs.setString('cli_dsh-version', detected);
  }
}

final cliInstallerProvider =
    StateNotifierProvider<CliInstallerService, CliInstallerState>((ref) {
  final runtime = ref.read(runtimeServiceProvider);
  return CliInstallerService(runtime);
});

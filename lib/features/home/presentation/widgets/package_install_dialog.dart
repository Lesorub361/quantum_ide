import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/core/services/package_service.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/features/home/presentation/widgets/package_details_dialog.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/models/optional_package.dart';

class PackageInstallDialog extends ConsumerStatefulWidget {
  final OptionalPackage package;
  final bool isUpdate;

  const PackageInstallDialog({
    super.key,
    required this.package,
    this.isUpdate = false,
  });

  static Future<bool?> show(BuildContext context, OptionalPackage package, {bool isUpdate = false}) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PackageInstallDialog(package: package, isUpdate: isUpdate),
    );
  }

  @override
  ConsumerState<PackageInstallDialog> createState() => _PackageInstallDialogState();
}

class _PackageInstallDialogState extends ConsumerState<PackageInstallDialog> {
  final List<String> _logs = [];
  final ScrollController _scrollController = ScrollController();
  Process? _process;
  StreamingCommand? _streamingCommand;
  bool _isRunning = true;
  bool _isSuccess = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startProcess();
  }

  @override
  void dispose() {
    _process?.kill(ProcessSignal.sigkill);
    _streamingCommand?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
        );
      }
    });
  }

  bool _isNoisyLog(String text) {
    final lower = text.toLowerCase();
    if (lower.contains("proot warning: can't sanitize binding")) return true;
    if (lower.contains('apt does not have a stable cli interface')) return true;
    if (lower.contains('debconf: delaying package configuration')) return true;
    if (lower.contains('/proc/self/fd/')) return true;
    if (lower.contains('scanning processes')) return true;
    if (lower.contains('unable to resolve host')) return true;
    return false;
  }

  bool _isHarmlessInfo(String text) {
    final lower = text.toLowerCase();
    return lower.contains('get:') ||
        lower.contains('hit:') ||
        lower.contains('unpacking') ||
        lower.contains('setting up') ||
        lower.contains('selecting previously') ||
        lower.contains('progress:') ||
        lower.contains('picked up _java_options') ||
        lower.contains('update-alternatives') ||
        lower.contains('processing triggers') ||
        lower.contains('updating certificates') ||
        lower.contains('running hooks') ||
        lower.contains('done.') ||
        _isTransferProgress(text);
  }

  bool _isTransferProgress(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('error') ||
        lower.contains('failed') ||
        lower.contains('notarget') ||
        lower.contains('err!')) {
      return false;
    }
    return lower.contains('% total') ||
        lower.contains('% received') ||
        lower.contains('dload') ||
        lower.contains('average speed') ||
        lower.contains('elapsed') ||
        RegExp(r'\d+\s*%').hasMatch(lower);
  }

  static const _alertColor = Color(0xFFE0A85A);
  static const _stopColor = Color(0xFFCBD5E1);
  static final _ansiRegex = RegExp(r'\x1B(?:\[[0-?]*[ -/]*[@-~]|\][^\x07]*\x07|[()][A-Za-z0-9])');
  String _cleanAnsi(String text) => text.replaceAll(_ansiRegex, '');

  String _adaptCommandForNativeRoot(String command, String filesDir) {
    final nativeHome = '$filesDir/home';
    final nativeTmp = '$filesDir/tmp';
    final nativeBin = '$filesDir/bin';

    var adapted = command;
    const lockMarker = 'ca-certificates 2>/dev/null || true ; ';
    if (adapted.contains(lockMarker)) {
      adapted = adapted.substring(adapted.indexOf(lockMarker) + lockMarker.length);
    } else if (adapted.contains('kill -9 \$(pgrep')) {
      final parts = adapted.split(' ; ');
      adapted = parts
          .where((part) =>
              !part.contains('pgrep') &&
              !part.contains('/var/lib/') &&
              !part.contains('/var/cache/') &&
              !part.contains('dpkg --configure') &&
              !part.contains('dpkg --remove') &&
              !part.contains('apt-get install -f') &&
              !part.contains('export HOME=/root') &&
              !part.contains('export USER=root'))
          .join(' ; ');
    }

    adapted = adapted
        .replaceAll('(/bin/bash /root/setup-arm64.sh 2>/dev/null || true)', 'true')
        .replaceAll('/bin/bash /root/setup-arm64.sh', 'true')
        .replaceAll('/root/setup-arm64.sh', 'true')
        .replaceAll('/root/', '$nativeHome/')
        .replaceAll('/root', nativeHome)
        .replaceAll('/tmp/', '$nativeTmp/')
        .replaceAll('/usr/local/bin/', '$nativeBin/')
        .replaceAll('/usr/local/bin', nativeBin);

    // Never replace apt operations with a successful no-op. The old shim
    // returned success when git/curl existed, without installing anything.
    final prelude =
        'mkdir -p "$filesDir/home" "$filesDir/tmp" "$filesDir/bin" 2>/dev/null || true; '
        'export HOME="$filesDir/home" TMPDIR="$filesDir/tmp" TEMP="$filesDir/tmp"; ';

    return '$prelude$adapted';
  }

  bool _requiresApt(String command) => RegExp(
        r'\b(?:apt-get|apt)\s+(?:update|install|upgrade|remove|purge|download)\b',
      ).hasMatch(command);

  Future<bool> _nativeRootCanUseUbuntu(RuntimeService runtime) async {
    final filesDir = runtime.filesDir;
    if (filesDir.isEmpty) return false;
    if (!await File('$filesDir/rootfs/ubuntu/bin/bash').exists() ||
        !await File('$filesDir/bin/ruri').exists()) {
      return false;
    }
    if (runtime.hasRootAccessCached == true) return true;
    return runtime.checkRootAccess(forceRefresh: true);
  }

  Future<void> _recordInstallAndVerify() async {
    await ref
        .read(packageServiceProvider.notifier)
        .markPackageInstalled(widget.package.id);
    if (!mounted) return;

    final isDetected = ref
        .read(packageServiceProvider)
        .any((pkg) => pkg.id == widget.package.id && pkg.isInstalled);
    if (!isDetected) {
      final l10n = AppLocalizations.of(context)!;
      setState(() {
        _isSuccess = false;
        _errorMessage = l10n.packageInstallNotDetected;
        _logs.add('⚠️ $_errorMessage');
      });
      _scrollToBottom();
    }
  }

  Future<void> _startProcess() async {
    final l10n = AppLocalizations.of(context)!;
    final packageName = PackageDetailsDialog.getPackageName(widget.package, l10n);
    setState(() {
      _isRunning = true;
      _isSuccess = false;
      _errorMessage = null;
      _logs.clear();
      _logs.add('🚀 ${l10n.packageInstallStarted(packageName)}');
      if (widget.isUpdate) {
        _logs.add('🔄 ${l10n.packageUpdatingName(packageName)}');
      }
    });

    final runtime = ref.read(runtimeServiceProvider);
    String command = widget.package.command;

    if (widget.isUpdate) {
      if (widget.package.id == 'antigravity-cli') {
        command = 'agy update || (ARCH=\$(uname -m) && if [ "\$ARCH" = "aarch64" ] || [ "\$ARCH" = "arm64" ]; then URL="https://storage.googleapis.com/antigravity-public/antigravity-cli/1.1.27-5211191891591168/linux-arm/cli_linux_arm64.tar.gz"; else URL="https://storage.googleapis.com/antigravity-public/antigravity-cli/1.1.27-5211191891591168/linux-x64/cli_linux_x64.tar.gz"; fi && mkdir -p /tmp/agy_dl && (curl -k -fL --retry 3 "\$URL" || wget --no-check-certificate -qO- "\$URL") | tar -xz -C /tmp/agy_dl && mkdir -p /usr/local/bin && mv /tmp/agy_dl/antigravity /usr/local/bin/agy && ln -sf /usr/local/bin/agy /usr/local/bin/antigravity && chmod +x /usr/local/bin/agy && rm -rf /tmp/agy_dl && echo "Antigravity CLI updated successfully")';
      } else if (widget.package.id == 'claude-code') {
        command = 'npm install -g @anthropic-ai/claude-code@latest';
      } else if (widget.package.id == 'deepseek-harness') {
        command = '${ensureNodeLtsShell}npm install -g --allow-scripts=@deepseek-ai/dsh-subprocess-local,koffi,node-pty,@google/genai,protobufjs @deepseek-ai/dsh@0.2.2-rc.5 && NPM_BIN=\$(npm prefix -g)/bin && ln -sfn "\$NPM_BIN/dsh" /usr/local/bin/dsh && export PATH="\$NPM_BIN:\$PATH" && dsh --version';
      } else if (widget.package.id == 'kilocode-cli') {
        command = 'npm install -g @kilocode/cli@latest';
      } else if (widget.package.id == 'opencode-ai') {
        command = 'npm install -g opencode-ai@latest';
      } else if (widget.package.id == 'flutter') {
        command = 'if [ -d /root/flutter/.git ]; then cd /root/flutter && git pull && /root/flutter/bin/flutter precache; else ${widget.package.command}; fi';
      } else if (widget.package.id == 'python') {
        command = 'export HOME=/root ; export USER=root ; apt update && apt install --reinstall -y python3 python3-pip python-is-python3';
      } else if (widget.package.id == 'git') {
        command = 'export HOME=/root ; export USER=root ; apt update && apt install --reinstall -y git ca-certificates';
      } else if (widget.package.id == 'nodejs') {
        command = 'export HOME=/root ; export USER=root ; $ensureNodeLtsShell node -v && npm -v';
      } else if (widget.package.id == 'build-essential') {
        command = 'export HOME=/root ; export USER=root ; apt update && apt install --reinstall -y build-essential';
      } else if (widget.package.id == 'uv') {
        command = 'uv self update || (curl -LsSf https://astral.sh/uv/install.sh | sh)';
      } else if (widget.package.id == 'bun') {
        command = 'bun upgrade || (curl -fsSL https://bun.sh/install | bash)';
      } else if (widget.package.id == 'pnpm') {
        command = 'npm install -g pnpm@latest';
      } else if (widget.package.id == 'flutter-distributor') {
        command = 'dart pub global activate flutter_distributor';
      } else {
        // Run full package command for SDK components, LSPs, etc.
        command = widget.package.command;
      }
    }

    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final isNativeRoot = Platform.isAndroid && runtime.useNativeRootMode;
        if (isNativeRoot) {
          if (await _nativeRootCanUseUbuntu(runtime)) {
            // init-host routes this through RURI into Ubuntu when rootfs,
            // ruri and su are available; keep its /root and apt paths intact.
            _logs.add('📦 ${l10n.packageEnvironmentRootfs}');
          } else {
            if (_requiresApt(command)) {
              throw StateError(
                l10n.packageRequiresUbuntu,
              );
            }
            command = _adaptCommandForNativeRoot(command, runtime.filesDir);
            _logs.add('📦 ${l10n.packageEnvironmentNative}');
          }
        } else {
          _logs.add('📦 ${l10n.packageEnvironmentProot}');
        }
        _logs.add('\$ $command\n');

        _streamingCommand = runtime.runCommandStream(
          command,
          onLine: (line, {bool isError = false, bool replace = false}) {
            if (mounted) {
              final cleaned = _cleanAnsi(line);
              if (cleaned.trim().isNotEmpty && !_isNoisyLog(cleaned)) {
                final markAsError = isError && !_isHarmlessInfo(cleaned);
                setState(() {
                  if (replace && _logs.isNotEmpty) {
                    _logs[_logs.length - 1] = markAsError ? '⚠️ $cleaned' : cleaned;
                  } else {
                    _logs.add(markAsError ? '⚠️ $cleaned' : cleaned);
                  }
                });
                _scrollToBottom();
              }
            }
          },
        );

        final exitCode = await _streamingCommand!.exitCode;
        _streamingCommand = null;

        if (mounted) {
          setState(() {
            _isRunning = false;
            if (exitCode == 0) {
              _isSuccess = true;
              _logs.add('✨ ${l10n.packageInstallSucceeded(packageName)}');
            } else {
              _isSuccess = false;
              _errorMessage = l10n.packageInstallExitCode(exitCode);
              _logs.add('❌ Ошибка: $_errorMessage');
            }
          });
          _scrollToBottom();

          if (_isSuccess) {
            await _recordInstallAndVerify();
          }
        }
      } else {
        // Desktop Linux/macOS/Windows
        _logs.add('💻 Окружение: Нативная система (${Platform.operatingSystem})');
        
        // Adapt command for PC if needed
        String desktopCmd = command;
        final isRoot = (Platform.environment['USER'] == 'root') || (Platform.environment['HOME'] == '/root');

        if (widget.package.id == 'claude-code') {
          desktopCmd = widget.isUpdate
              ? 'npm update -g @anthropic-ai/claude-code'
              : 'npm install -g @anthropic-ai/claude-code';
        } else if (widget.package.id == 'deepseek-harness') {
          desktopCmd = 'npm install -g --allow-scripts=@deepseek-ai/dsh-subprocess-local,koffi,node-pty,@google/genai,protobufjs @deepseek-ai/dsh@0.2.2-rc.5 && NPM_BIN=\$(npm prefix -g)/bin && mkdir -p "\$HOME/.local/bin" && (ln -sfn "\$NPM_BIN/dsh" /usr/local/bin/dsh 2>/dev/null || ln -sfn "\$NPM_BIN/dsh" "\$HOME/.local/bin/dsh") && export PATH="\$NPM_BIN:\$PATH" && dsh --version';
        } else if (widget.package.id == 'antigravity-cli') {
          final isArm = Platform.version.toLowerCase().contains('arm') || Platform.version.toLowerCase().contains('aarch64');
          final url = isArm
              ? 'https://storage.googleapis.com/antigravity-public/antigravity-cli/1.1.27-5211191891591168/linux-arm/cli_linux_arm64.tar.gz'
              : 'https://storage.googleapis.com/antigravity-public/antigravity-cli/1.1.27-5211191891591168/linux-x64/cli_linux_x64.tar.gz';
          desktopCmd = 'mkdir -p ~/.local/bin /tmp/agy_dl && curl -fL --retry 3 "$url" | tar -xz -C /tmp/agy_dl && (mv /tmp/agy_dl/antigravity ~/.local/bin/agy 2>/dev/null || mv /tmp/agy_dl/antigravity /usr/local/bin/agy 2>/dev/null || true) && (chmod +x ~/.local/bin/agy 2>/dev/null || true) && (chmod +x /usr/local/bin/agy 2>/dev/null || true) && rm -rf /tmp/agy_dl && agy --version';
        } else if (!isRoot) {
          const lockMarker = 'ca-certificates 2>/dev/null || true ; ';
          if (desktopCmd.contains(lockMarker)) {
            final idx = desktopCmd.indexOf(lockMarker);
            desktopCmd = desktopCmd.substring(idx + lockMarker.length);
          } else if (desktopCmd.contains('kill -9 \$(pgrep')) {
            final parts = desktopCmd.split(' ; ');
            desktopCmd = parts.where((p) => 
              !p.contains('pgrep') && 
              !p.contains('/var/lib/') && 
              !p.contains('/var/cache/') && 
              !p.contains('dpkg --configure') &&
              !p.contains('export HOME=/root') &&
              !p.contains('export USER=root')
            ).join(' ; ');
          }
          desktopCmd = desktopCmd.replaceAll('apt update', '(sudo apt-get update -o Acquire::Retries=1 2>/dev/null || sudo apt update 2>/dev/null || true)')
                                 .replaceAll('apt install', 'sudo apt install')
                                  .replaceAll('/root/android-sdk', r'$HOME/Android/Sdk')
                                  .replaceAll('/root/flutter', r'$HOME/flutter')
                                  .replaceAll('/root/.bashrc', r'$HOME/.bashrc')
                                  .replaceAll('/root/.profile', r'$HOME/.profile')
                                  .replaceAll('/root/projects', r'$HOME/projects')
                                  .replaceAll('/root/', r'$HOME/')
                                 .replaceAll('npm install -g', 'sudo npm install -g')
                                 .replaceAll('npm i -g', 'sudo npm i -g')
                                 .replaceAll('| bash', '| sudo bash')
                                 .replaceAll('cp {} /usr/bin/', 'sudo cp {} /usr/bin/')
                                 .replaceAll('cp {} /usr/lib/', 'sudo cp {} /usr/lib/')
                                 .replaceAll('chmod +x /usr/bin/', 'sudo chmod +x /usr/bin/')
                                 .replaceAll('ln -sf ', 'sudo ln -sf ')
                                 .replaceAll('chown -R root:root', 'chown -R \$(id -u):\$(id -g)');
        }

        final env = Map<String, String>.from(Platform.environment);
        final home = Platform.environment['HOME'] ?? '';
        final nvmBin = '$home/.config/nvm/versions/node/v22.18.0/bin';
        final localBin = '$home/.local/bin';
        env['PATH'] = '/usr/local/lib/nodejs/bin:/usr/local/bin:/root/.local/bin:$localBin:$nvmBin:${env['PATH'] ?? ''}';

        _logs.add('\$ $desktopCmd\n');

        _process = await Process.start(
          'bash',
          ['-c', desktopCmd],
          environment: env,
        );

        _process!.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen((line) {
          if (mounted) {
            setState(() {
              _logs.add(_cleanAnsi(line));
            });
            _scrollToBottom();
          }
        });

        _process!.stderr
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen((line) {
          if (mounted) {
            final cleaned = _cleanAnsi(line);
            if (cleaned.trim().isNotEmpty && !_isNoisyLog(cleaned)) {
              final markAsError = !_isHarmlessInfo(cleaned);
              setState(() {
                _logs.add(markAsError ? '⚠️ $cleaned' : cleaned);
              });
              _scrollToBottom();
            }
          }
        });

        final exitCode = await _process!.exitCode;
        _process = null;

        if (mounted) {
          setState(() {
            _isRunning = false;
            if (exitCode == 0) {
              _isSuccess = true;
              _logs.add('✨ ${l10n.packageInstallSucceeded(packageName)}');
            } else {
              _isSuccess = false;
              _errorMessage = l10n.packageInstallExitCode(exitCode);
              _logs.add('❌ Ошибка: $_errorMessage');
            }
          });
          _scrollToBottom();

          if (_isSuccess) {
            await _recordInstallAndVerify();
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isRunning = false;
          _isSuccess = false;
          _errorMessage = e.toString();
          _logs.add('❌ Критическая ошибка выполнения: $e');
        });
        _scrollToBottom();
      }
    }
  }

  void _stopProcess() {
    _streamingCommand?.cancel();
    _streamingCommand = null;
    _process?.kill(ProcessSignal.sigterm);
    Future.delayed(const Duration(milliseconds: 300), () {
      _process?.kill(ProcessSignal.sigkill);
      _process = null;
    });
    setState(() {
      _isRunning = false;
      _logs.add('🛑 ${AppLocalizations.of(context)!.packageInstallStopped}');
    });
  }

  Widget _statusChip({
    required Color color,
    required String label,
    required Widget child,
  }) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            child,
            const SizedBox(width: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final packageName = PackageDetailsDialog.getPackageName(widget.package, l10n);
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final isDesktop = size.width >= 720;
    final maxHeight = (size.height * 0.88).clamp(320.0, 680.0);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 32 : 16,
        vertical: isDesktop ? 32 : 16,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 680,
          maxHeight: maxHeight,
        ),
        width: isDesktop ? 680 : double.infinity,
        height: isDesktop ? 540 : maxHeight,
        decoration: BoxDecoration(
          color: const Color(0xFF10141D),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isRunning
                ? Colors.cyanAccent.withValues(alpha: 0.3)
                : (_isSuccess ? Colors.greenAccent.withValues(alpha: 0.3) : _alertColor.withValues(alpha: 0.45)),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.6),
              blurRadius: 30,
              spreadRadius: 4,
            ),
          ],
        ),
        child: Column(
          children: [
            // Top Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF161B26),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(widget.package.icon, color: theme.colorScheme.primary, size: 16),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.isUpdate
                              ? l10n.packageUpdatingName(packageName)
                              : l10n.packageInstallingName(packageName),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          PackageDetailsDialog.getPackageDescription(widget.package, l10n),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(fontSize: 11, color: Colors.white60),
                        ),
                        const SizedBox(height: 6),
                        if (_isRunning)
                          _statusChip(
                            color: Colors.cyanAccent,
                            label: l10n.packageRunningStatus,
                            child: const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.cyanAccent),
                            ),
                          )
                        else if (_isSuccess)
                          _statusChip(
                            color: Colors.greenAccent,
                            label: l10n.packageStatusInstalled,
                            child: const Icon(LucideIcons.circle_check, size: 14, color: Colors.greenAccent),
                          )
                        else
                          _statusChip(
                            color: _alertColor,
                            label: l10n.packageErrorStatus,
                            child: const Icon(LucideIcons.circle_alert, size: 14, color: _alertColor),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (_isRunning)
              const LinearProgressIndicator(
                backgroundColor: Color(0xFF161B26),
                valueColor: AlwaysStoppedAnimation<Color>(Colors.cyanAccent),
                minHeight: 2,
              ),

            // Console Log Box
            Expanded(
              child: Container(
                color: const Color(0xFF0D1017),
                padding: const EdgeInsets.all(16),
                child: SelectionArea(
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: _logs.length,
                    itemBuilder: (context, index) {
                      final line = _logs[index];
                      Color color = Colors.white70;
                      if (line.startsWith('🚀') || line.startsWith('📦') || line.startsWith('💻')) {
                        color = Colors.cyanAccent;
                      } else if (line.startsWith('✨') || line.startsWith('✅')) {
                        color = Colors.greenAccent;
                      } else if (line.startsWith('❌') || line.startsWith('⚠️')) {
                        color = _alertColor;
                      } else if (line.startsWith('\$')) {
                        color = Colors.amberAccent;
                      }

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 1.5),
                        child: Text(
                          line,
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 11.5,
                            color: color,
                            height: 1.35,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Bottom Actions Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF161B26),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
                border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_isRunning)
                    TextButton.icon(
                      icon: const Icon(LucideIcons.square, size: 14, color: _stopColor),
                      label: Text(l10n.packageStopAction, style: GoogleFonts.inter(fontSize: 12, color: _stopColor, fontWeight: FontWeight.w600)),
                      onPressed: _stopProcess,
                    )
                  else if (!_isSuccess)
                    TextButton.icon(
                      icon: const Icon(LucideIcons.rotate_ccw, size: 14, color: Colors.cyanAccent),
                      label: Text(l10n.packageRetryAction, style: GoogleFonts.inter(fontSize: 12, color: Colors.cyanAccent, fontWeight: FontWeight.w600)),
                      onPressed: _startProcess,
                    )
                  else
                    const SizedBox.shrink(),

                  Row(
                    children: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isSuccess ? Colors.greenAccent.withValues(alpha: 0.2) : Colors.white12,
                          foregroundColor: _isSuccess ? Colors.greenAccent : Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: _isRunning ? null : () => Navigator.pop(context, _isSuccess),
                        child: Text(
                          _isSuccess ? l10n.keyboardDone : l10n.close,
                          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

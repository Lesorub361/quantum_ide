import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/services/pty/pty_facade.dart';
import 'package:uuid/uuid.dart';
import 'package:path/path.dart' as p;
import 'package:conduit_vt/conduit_vt.dart' as xt;
import 'package:quantum_ide/features/terminal/conduit/conduit_keyboard_controller.dart';

import '../../../../core/services/runtime_service.dart';
import '../../../../core/services/workspace_service.dart';
import '../../../../core/utils/path_mapper.dart';
import '../../../git/presentation/notifiers/git_notifier.dart';
import '../../engine/terminal_output_pipe.dart';

class TerminalSession {
  final String id;
  final String title;
  final Pty pty;
  final String workingDir;
  bool isExited;

  final xt.Terminal xtermTerminal;
  final xt.TerminalController xtermViewController;
  final ConduitKeyboardController keyboardController;

  StreamSubscription<dynamic>? ptyOutSubscription;
  final Utf8Decoder utf8decoder = const Utf8Decoder(allowMalformed: true);

  TerminalSession({
    required this.id,
    required this.title,
    required this.pty,
    required this.workingDir,
    this.isExited = false,
    required this.xtermTerminal,
    required this.xtermViewController,
    ConduitKeyboardController? keyboardController,
    this.ptyOutSubscription,
  }) : keyboardController =
            keyboardController ??
            ConduitKeyboardController(xt.defaultInputHandler);
}

class TerminalTabsNotifier extends StateNotifier<List<TerminalSession>> {
  final Ref _ref;
  int _currentIndex = 0;
  final Set<String> _pendingSessionDirs = {};
  int _lastKnownCols = 80;
  int _lastKnownRows = 24;

  TerminalTabsNotifier(this._ref) : super([]) {
    // Fully lazy: do NOT spawn libproot.so + bash until the user opens the
    // terminal tab or a command is explicitly sent via sendCommand().
    _ref.listen<WorkspaceState>(workspaceProvider, (previous, next) {
      final prevPath = previous?.currentPath;
      final nextPath = next.currentPath;

      if (prevPath != nextPath && nextPath == null) {
        // User closed the workspace (environment).
        closeAllSessions();
      }
    });
  }

  int get currentIndex => _currentIndex;

  set currentIndex(int index) {
    if (index >= 0 && index < state.length) {
      _currentIndex = index;
      state = [...state];
    }
  }

  /// Converts single ASCII characters sent via soft-keyboard `textInput()`
  /// (which bypasses `TerminalInputHandler`) when sticky Ctrl/Alt is armed.
  static String _applyStickyModifiers(
    String data,
    ConduitKeyboardController controller,
  ) {
    if ((!controller.ctrl && !controller.alt) || data.isEmpty) return data;
    if (data.length != 1) return data;
    final code = data.codeUnitAt(0);
    if (code >= 128) return data;
    var out = data;
    if (controller.ctrl) {
      if ((code >= 0x41 && code <= 0x5A) || (code >= 0x61 && code <= 0x7A)) {
        out = String.fromCharCode(code & 0x1F);
      } else if (out == '@' || out == ' ') {
        out = '\x00';
      } else if (out == '[') {
        out = '\x1b';
      } else if (out == '\\') {
        out = '\x1c';
      } else if (out == ']') {
        out = '\x1d';
      } else if (out == '^') {
        out = '\x1e';
      } else if (out == '_') {
        out = '\x1f';
      } else if (out == '?') {
        out = '\x7f';
      }
    }
    if (controller.alt) {
      out = '\x1b$out';
    }
    controller.clearModifiers();
    return out;
  }

  Future<void> createNewSession({
    String? title,
    String? workingDir,
    List<String>? initialArgs,
    bool deduplicate = false,
  }) async {
    final runtime = _ref.read(runtimeServiceProvider);
    final workspace = _ref.read(workspaceProvider);

    String resolvedDir =
        workingDir ?? workspace.currentPath ?? runtime.workingDirectory;
    resolvedDir = PathMapper.mapToGuest(resolvedDir, runtime.appDirectory);

    if (deduplicate) {
      if (_pendingSessionDirs.contains(resolvedDir) ||
          state.any((s) => s.workingDir == resolvedDir && !s.isExited)) {
        return;
      }
    }
    _pendingSessionDirs.add(resolvedDir);

    final id = const Uuid().v4();

    try {
      if (Platform.isAndroid) {
        // Ensure scripts are up to date with latest fixes on Android
        await runtime.updateScripts();
      }

      String dir =
          workingDir ?? workspace.currentPath ?? runtime.workingDirectory;
      dir = PathMapper.mapToGuest(dir, runtime.appDirectory);
      if (!Platform.isAndroid && !Directory(dir).existsSync()) {
        dir = runtime.workingDirectory;
      }

      final String dirName = p.basename(dir);
      final sessionTitle = title ?? (dirName == 'root' ? 'Home' : dirName);

      final env = Map<String, String>.from(runtime.env);

      if (Platform.isAndroid) {
        final sessionTmpDir = p.join(
          runtime.appDirectory,
          'runtime',
          'tmp',
          'session_$id',
        );
        Directory(sessionTmpDir).createSync(recursive: true);
        env['PROOT_TMP_DIR'] = sessionTmpDir;
        env.remove('PROOT_NO_SECCOMP');
        env.remove('LD_PRELOAD');
      }
      env['PWD'] = dir;

      if (workspace.currentPath != null) {
        env['WEBIDE_PROJECT_DIR'] = workspace.currentPath!;
      }

      final shell = Platform.isAndroid
          ? '/system/bin/sh'
          : (Platform.isWindows
              ? 'cmd.exe'
              : (Platform.environment['SHELL'] ?? 'bash'));

      // Desktop Linux/macOS: run interactive shell
      // Android: args are handled by the PRoot wrapper script
      final List<String> args = Platform.isAndroid
          ? [
              runtime.prootCommand,
              runtime.appDirectory,
              dir,
              ...(initialArgs ?? []),
            ]
          : Platform.isWindows
              ? (initialArgs ?? [])
              : (initialArgs ?? ['-i']);

      // Add proper terminal env vars for rich terminal experience and bracketed paste
      final has256Terminfo = !Platform.isAndroid ||
          File(p.join(runtime.appDirectory, 'rootfs', 'ubuntu', 'usr', 'share', 'terminfo', 'x', 'xterm-256color')).existsSync() ||
          File(p.join(runtime.appDirectory, 'rootfs', 'ubuntu', 'lib', 'terminfo', 'x', 'xterm-256color')).existsSync();

      env['TERM'] = has256Terminfo ? 'xterm-256color' : 'xterm';
      env['COLORTERM'] = 'truecolor';
      env['LANG'] = env['LANG'] ?? 'C.UTF-8';
      env['LC_ALL'] = env['LC_ALL'] ?? 'C.UTF-8';
      if (!Platform.isAndroid && !Platform.isWindows) {
        env['HOME'] = env['HOME'] ?? Platform.environment['HOME'] ?? '/root';
        // Ensure PWD is actual host dir for Desktop
        env['PWD'] = dir;
      }

      final pty = Pty.start(
        shell,
        arguments: args,
        environment: env,
        workingDirectory: Platform.isAndroid ? runtime.appDirectory : dir,
        columns: _lastKnownCols.clamp(20, 400),
        rows: _lastKnownRows.clamp(6, 250),
      );

      final xtermVc = xt.TerminalController();
      int lastCols = -1;
      int lastRows = -1;
      Timer? ptyResizeTimer;
      bool ptyClosed = false;
      bool hadUserCommandRecently = false;
      final inputGuard = TerminalInputGuard();

      final keyboardCtrl = ConduitKeyboardController(xt.defaultInputHandler);
      final xtermTerm = xt.Terminal(
        maxLines: 10000,
        inputHandler: keyboardCtrl,
        platform: Platform.isAndroid
            ? xt.TerminalTargetPlatform.android
            : (Platform.isIOS
                ? xt.TerminalTargetPlatform.ios
                : (Platform.isMacOS
                    ? xt.TerminalTargetPlatform.macos
                    : (Platform.isWindows
                        ? xt.TerminalTargetPlatform.windows
                        : xt.TerminalTargetPlatform.linux))),
        onClipboardWrite: (text) {
          Clipboard.setData(ClipboardData(text: text));
        },
        onOutput: (data) {
          if (!inputGuard.accept(data)) return;
          final transformed = _applyStickyModifiers(data, keyboardCtrl);
          if (transformed.contains('\r') || transformed.contains('\n')) {
            hadUserCommandRecently = true;
          }
          pty.write(Uint8List.fromList(utf8.encode(transformed)));
        },
        onResize: (cols, rows, int pixelWidth, int pixelHeight) {
          final safeRows = rows.clamp(6, 250);
          final safeCols = cols.clamp(20, 400);
          _lastKnownRows = safeRows;
          _lastKnownCols = safeCols;
          if (safeRows == lastRows && safeCols == lastCols) return;
          final isFirst = lastRows == -1 || lastCols == -1;
          lastRows = safeRows;
          lastCols = safeCols;
          if (isFirst) {
            try {
              pty.resize(safeRows, safeCols);
            } catch (_) {}
            return;
          }
          // RenderTerminal already debounces at 60 ms; keep a tight 40 ms
          // coalesce so SIGWINCH arrives cleanly without 370 ms layout lag.
          ptyResizeTimer?.cancel();
          ptyResizeTimer = Timer(const Duration(milliseconds: 40), () {
            if (ptyClosed) return;
            try {
              pty.resize(lastRows, lastCols);
            } catch (_) {}
          });
        },
      );

      final session = TerminalSession(
        id: id,
        title: sessionTitle,
        pty: pty,
        workingDir: dir,
        xtermTerminal: xtermTerm,
        xtermViewController: xtermVc,
        keyboardController: keyboardCtrl,
      );

      Timer? gitRefreshDebounceTimer;
      final sub = pty.output
          .cast<List<int>>()
          .transform(terminalOutputTransformer())
          .listen(
        (text) {
          if (text.isEmpty) return;
          try {
            xtermTerm.write(text);
          } catch (_) {
            // Never write the same chunk a second time on parser exception:
            // re-writing causes duplicated words (e.g. "timbtimber_game_page.dart").
          }

          if (hadUserCommandRecently) {
            gitRefreshDebounceTimer?.cancel();
            gitRefreshDebounceTimer = Timer(
              const Duration(milliseconds: 2800),
              () {
                hadUserCommandRecently = false;
                try {
                  _ref.read(gitProvider.notifier).refreshStatus(silent: true);
                } catch (_) {}
              },
            );
          }
        },
        onDone: () {
          ptyClosed = true;
          ptyResizeTimer?.cancel();
          _markSessionAsExited(id);
          xtermTerm.write('\r\n\x1b[1;31m[Process exited]\x1b[0m\r\n');
          try {
            _ref.read(gitProvider.notifier).refreshStatus(silent: true);
          } catch (_) {}
        },
        onError: (e) {
          xtermTerm.write('\r\n\x1b[1;31m[Error: $e]\r\n');
        },
      );

      session.ptyOutSubscription = sub;

      state = [...state, session];
      _currentIndex = state.length - 1;

      // Ensure foreground service is running to prevent OS termination
      runtime.startForegroundSession(
        title: 'Quantum IDE: Терминал активен',
        content: 'Сессия $sessionTitle выполняется в фоне',
      );

      // Initialize session with Ubuntu-style prompt and greeting
      _initializeUbuntuSession(session);
    } catch (e) {
      debugPrint('Failed to start terminal: $e');
    } finally {
      _pendingSessionDirs.remove(resolvedDir);
    }
  }



  void _initializeUbuntuSession(TerminalSession session) {
    // Initialization is now handled via .bashrc for stability
  }

  void _markSessionAsExited(String id) {
    state = [
      for (final s in state)
        if (s.id == id)
          TerminalSession(
            id: s.id,
            title: s.title,
            pty: s.pty,
            workingDir: s.workingDir,
            xtermTerminal: s.xtermTerminal,
            xtermViewController: s.xtermViewController,
            keyboardController: s.keyboardController,
            ptyOutSubscription: s.ptyOutSubscription,
            isExited: true,
          )
        else
          s,
    ];
  }

  Future<void> restartSession(int index) async {
    if (index < 0 || index >= state.length) return;
    final oldSession = state[index];

    oldSession.ptyOutSubscription?.cancel();
    try {
      oldSession.pty.kill();
    } catch (_) {}

    final runtime = _ref.read(runtimeServiceProvider);
    final workspace = _ref.read(workspaceProvider);

    try {
      final dir = oldSession.workingDir;
      final env = Map<String, String>.from(runtime.env);
      env['PWD'] = dir;

      final sessionTmpDir = p.join(
        runtime.appDirectory,
        'runtime',
        'tmp',
        'session_${oldSession.id}',
      );
      Directory(sessionTmpDir).createSync(recursive: true);
      env['PROOT_TMP_DIR'] = sessionTmpDir;

      if (workspace.currentPath != null) {
        env['WEBIDE_PROJECT_DIR'] = workspace.currentPath!;
      }

      final shell = Platform.isAndroid
          ? '/system/bin/sh'
          : (Platform.isWindows ? 'cmd.exe' : (Platform.environment['SHELL'] ?? 'bash'));
      final List<String> args = Platform.isAndroid
          ? [runtime.prootCommand, runtime.appDirectory, dir]
          : [];

      final newPty = Pty.start(
        shell,
        arguments: args,
        environment: env,
        workingDirectory: Platform.isAndroid ? runtime.appDirectory : dir,
        columns: _lastKnownCols.clamp(20, 400),
        rows: _lastKnownRows.clamp(6, 250),
      );

      final term = oldSession.xtermTerminal;
      final xVc = oldSession.xtermViewController;
      term.eraseScrollbackOnly();
      term.eraseDisplay();

      int lastRestartCols = -1;
      int lastRestartRows = -1;
      Timer? restartResizeDebounce;
      final restartInputGuard = TerminalInputGuard();

      term.onOutput = (data) {
        if (!restartInputGuard.accept(data)) return;
        final transformed = _applyStickyModifiers(
          data,
          oldSession.keyboardController,
        );
        newPty.write(Uint8List.fromList(utf8.encode(transformed)));
      };
      term.onResize = (cols, rows, int pixelWidth, int pixelHeight) {
        final safeRows = rows.clamp(6, 250);
        final safeCols = cols.clamp(20, 400);
        restartResizeDebounce?.cancel();
        restartResizeDebounce = Timer(const Duration(milliseconds: 220), () {
          if (safeRows != lastRestartRows || safeCols != lastRestartCols) {
            lastRestartRows = safeRows;
            lastRestartCols = safeCols;
            try {
              newPty.resize(safeRows, safeCols);
            } catch (_) {}
          }
        });
      };

      // Set initial size safely
      try {
        newPty.resize(
          term.viewHeight.clamp(6, 250),
          term.viewWidth.clamp(20, 400),
        );
      } catch (_) {}

      // ignore: cancel_subscriptions
      final ptyOutSub = newPty.output
          .cast<List<int>>()
          .transform(terminalOutputTransformer())
          .listen(
        (text) {
          if (text.isEmpty) return;
          try {
            term.write(text);
          } catch (_) {
            // Never re-write chunk on error to avoid duplicate words.
          }
        },
        onDone: () {
          restartResizeDebounce?.cancel();
          _markSessionAsExited(oldSession.id);
        },
        onError: (_) {
          restartResizeDebounce?.cancel();
        },
      );

      state[index] = TerminalSession(
        id: oldSession.id,
        title: oldSession.title,
        pty: newPty,
        workingDir: oldSession.workingDir,
        xtermTerminal: term,
        xtermViewController: xVc,
        keyboardController: oldSession.keyboardController,
        ptyOutSubscription: ptyOutSub,
        isExited: false,
      );

      state = [...state];
      // Give it a moment to initialize
      await Future.delayed(const Duration(milliseconds: 500));
    } catch (e) {
      oldSession.xtermTerminal.write('Restart failed: $e\r\n');
    }
  }

  void closeSession(int index) {
    if (state.isEmpty) return;

    final session = state[index];
    session.ptyOutSubscription?.cancel();
    try {
      session.pty.kill();
    } catch (_) {}

    // Cleanup temp dir
    final runtime = _ref.read(runtimeServiceProvider);
    final sessionTmpDir = p.join(
      runtime.appDirectory,
      'runtime',
      'tmp',
      'session_${session.id}',
    );
    if (Directory(sessionTmpDir).existsSync()) {
      try {
        Directory(sessionTmpDir).deleteSync(recursive: true);
      } catch (_) {}
    }

    final newState = List<TerminalSession>.from(state);
    newState.removeAt(index);

    if (newState.isEmpty) {
      _currentIndex = 0;
      state = [];
      // Only auto-create if there is an active workspace; otherwise the
      // workspaceProvider listener will create a session when one opens.
      final workspace = _ref.read(workspaceProvider).currentPath;
      if (workspace != null) {
        createNewSession(workingDir: workspace);
      }
    } else {
      if (_currentIndex >= newState.length) {
        _currentIndex = newState.length - 1;
      }
      state = newState;
    }
  }

  void closeAllSessions() {
    for (final session in state) {
      session.ptyOutSubscription?.cancel();
      try {
        session.pty.kill();
      } catch (_) {}

      final runtime = _ref.read(runtimeServiceProvider);
      final sessionTmpDir = p.join(
        runtime.appDirectory,
        'runtime',
        'tmp',
        'session_${session.id}',
      );
      if (Directory(sessionTmpDir).existsSync()) {
        try {
          Directory(sessionTmpDir).deleteSync(recursive: true);
        } catch (_) {}
      }
    }
    _currentIndex = 0;
    state = [];
    _ref.read(runtimeServiceProvider).stopForegroundSession();
    // Do NOT auto-create a session here. When the next workspace opens,
    // the workspaceProvider listener will create one automatically.
  }

  Future<void> sendCommand(
    String command, {
    bool interrupt = false,
    bool createNewTab = false,
  }) async {
    if (state.isEmpty || createNewTab) {
      final runtime = _ref.read(runtimeServiceProvider);
      final guestCmd = Platform.isAndroid
          ? PathMapper.mapToGuest(command, runtime.appDirectory)
          : command;
      final wrappedArgs = Platform.isAndroid
          ? <String>[
              '/bin/bash',
              '-c',
              '$guestCmd; echo ""; exec /bin/bash --rcfile /root/.bashrc -i',
            ]
          : Platform.isWindows
              ? <String>['/k', command]
              : <String>['-c', '$command; exec "\${SHELL:-bash}" -i'];
      await createNewSession(
        title: command.split(' ').take(3).join(' '),
        initialArgs: wrappedArgs,
      );
      return; // Command is handled via initialArgs
    }

    // Защита от выхода за границы
    if (state.isEmpty) return;
    if (_currentIndex < 0 || _currentIndex >= state.length) {
      _currentIndex = state.length - 1;
    }

    var session = state[_currentIndex];
    if (session.isExited && !createNewTab) {
      await restartSession(_currentIndex);
      if (_currentIndex < 0 || _currentIndex >= state.length) return;
      session = state[_currentIndex];
    }

    final runtime = _ref.read(runtimeServiceProvider);
    final String translatedCommand = PathMapper.mapToGuest(
      command,
      runtime.appDirectory,
    );

    if (interrupt) {
      session.pty.write(Uint8List.fromList([3]));
      await Future.delayed(const Duration(milliseconds: 200));
    }

    session.pty.write(Uint8List.fromList(utf8.encode('$translatedCommand\n')));
  }

  void selectGeneralSession() {
    final runtime = _ref.read(runtimeServiceProvider);
    final guestHome = PathMapper.mapToGuest(
      runtime.workingDirectory,
      runtime.appDirectory,
    );

    final index = state.indexWhere((s) => s.workingDir == guestHome);
    if (index != -1) {
      _currentIndex = index;
      state = [...state]; // trigger update
    } else {
      createNewSession(workingDir: runtime.workingDirectory);
    }
  }

  @override
  void dispose() {
    for (final session in state) {
      session.ptyOutSubscription?.cancel();
      try {
        session.pty.kill();
      } catch (_) {}

      // Cleanup temp dir
      final runtime = _ref.read(runtimeServiceProvider);
      final sessionTmpDir = p.join(
        runtime.appDirectory,
        'runtime',
        'tmp',
        'session_${session.id}',
      );
      if (Directory(sessionTmpDir).existsSync()) {
        try {
          Directory(sessionTmpDir).deleteSync(recursive: true);
        } catch (_) {}
      }
    }
    super.dispose();
  }
}

final terminalTabsProvider =
    StateNotifierProvider<TerminalTabsNotifier, List<TerminalSession>>((ref) {
      return TerminalTabsNotifier(ref);
    });

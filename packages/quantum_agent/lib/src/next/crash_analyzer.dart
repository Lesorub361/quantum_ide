/// Android/Flutter/WebView crash analysis for `logcat` text.
///
/// Extracts the failing exception, the app-owned stack frames and a likely
/// root cause so the agent can jump straight to the right file instead of
/// reading hundreds of log lines.
library;

class CrashFinding {
  const CrashFinding({
    required this.kind,
    required this.title,
    required this.message,
    required this.frames,
    required this.hints,
  });

  /// `java`, `native`, `anr`, `flutter`, `webview`.
  final String kind;
  final String title;
  final String message;
  final List<String> frames;
  final List<String> hints;
}

class CrashReport {
  const CrashReport(this.findings, this.errorLines, this.totalLines);

  final List<CrashFinding> findings;
  final int errorLines;
  final int totalLines;

  bool get hasCrash => findings.isNotEmpty;

  String format({int maxFindings = 4}) {
    final b = StringBuffer()
      ..writeln('Crash analysis ($totalLines log lines, $errorLines error-level).');
    if (findings.isEmpty) {
      b.writeln('No crash, ANR or fatal error found in this log.');
      return b.toString().trimRight();
    }
    var i = 1;
    for (final f in findings.take(maxFindings)) {
      b
        ..writeln()
        ..writeln('#$i [${f.kind}] ${f.title}');
      if (f.message.isNotEmpty) b.writeln('  Message: ${f.message}');
      if (f.frames.isNotEmpty) {
        b.writeln('  Top frames:');
        for (final fr in f.frames.take(6)) {
          b.writeln('    at $fr');
        }
      }
      for (final h in f.hints) {
        b.writeln('  → $h');
      }
      i++;
    }
    return b.toString().trimRight();
  }
}

class CrashAnalyzer {
  const CrashAnalyzer._();

  static final _prefix = RegExp(
    r'^(?:\d{2}-\d{2}\s+\d{2}:\d{2}:\d{2}\.\d+\s+\d+\s+\d+\s+)?[VDIWEF]\s+[^:]*:\s?',
  );
  static final _frame = RegExp(r'^\s*at\s+([\w$.<>/]+\([^)]*\))');
  static final _frameworkPrefix = RegExp(
    r'^(android\.|androidx\.|java\.|javax\.|kotlin\.|kotlinx\.|dalvik\.|'
    r'com\.android\.internal\.|libcore\.|org\.chromium\.|sun\.)',
  );
  static final _levelError = RegExp(r'(^|\s)E[/ ]');

  static String _strip(String line) => line.replaceFirst(_prefix, '').trimRight();

  static List<String> _hintsFor(String text) {
    final h = <String>[];
    bool has(String s) => text.toLowerCase().contains(s.toLowerCase());
    if (has('ClassNotFoundException') || has('NoClassDefFoundError')) {
      h.add('Class missing at runtime: check R8/ProGuard keep rules '
          '(add -keep for the class) or a missing dependency in build.gradle.');
    }
    if (has('NoSuchMethodError') || has('AbstractMethodError')) {
      h.add('Binary incompatibility: two library versions clash. Run '
          'dependencyAudit and align versions (AGP/Kotlin/AndroidX).');
    }
    if (has('SecurityException') || has('Permission Denial')) {
      h.add('Missing permission: declare it in AndroidManifest.xml and request '
          'it at runtime (API 23+).');
    }
    if (has('ActivityNotFoundException')) {
      h.add('Intent target not found: register the activity in the manifest '
          'or guard startActivity with resolveActivity.');
    }
    if (has('InflateException') || has('Resources\$NotFoundException')) {
      h.add('Layout/resource problem: check the XML named in the trace and '
          'that the resource exists for this config.');
    }
    if (has('OutOfMemoryError')) {
      h.add('OOM: downscale bitmaps, avoid loading large assets eagerly, check '
          'for leaks.');
    }
    if (has('NetworkOnMainThreadException')) {
      h.add('Network call on the main thread: move it to a coroutine/isolate.');
    }
    if (has('CLEARTEXT communication') || has('net::ERR_CLEARTEXT_NOT_PERMITTED')) {
      h.add('Plain HTTP blocked: use https, or (only if unavoidable) a scoped '
          'network_security_config instead of usesCleartextTraffic=true.');
    }
    if (has('ERR_FILE_NOT_FOUND') || has('net::ERR_FILE_NOT_FOUND')) {
      h.add('WebView asset missing: run syncWebToAndroid and verify the path '
          'under assets/www.');
    }
    if (has('NullPointerException') || has('Null check operator')) {
      h.add('Null dereference: inspect the first app frame below for an '
          'uninitialised view/field (or a missing `!`-guard in Dart).');
    }
    if (has('UnsatisfiedLinkError')) {
      h.add('Native library missing: check ABI filters (arm64-v8a) and that '
          'the .so is packaged.');
    }
    if (has('INSTALL_FAILED') || has('Failed to parse')) {
      h.add('APK did not install: inspect with apkInspect (minSdk, signature, ABI).');
    }
    return h;
  }

  static CrashReport analyze(String logcat, {String? packageName}) {
    final lines = logcat.split('\n').map((l) => l.trimRight()).toList();
    final findings = <CrashFinding>[];
    var errorLines = 0;

    bool isAppFrame(String f) {
      if (packageName != null && packageName.isNotEmpty && f.startsWith(packageName)) {
        return true;
      }
      return !_frameworkPrefix.hasMatch(f);
    }

    for (var i = 0; i < lines.length; i++) {
      final raw = lines[i];
      if (_levelError.hasMatch(raw)) errorLines++;
      final line = _strip(raw);

      // --- Java/Kotlin fatal exception ---------------------------------
      if (line.contains('FATAL EXCEPTION')) {
        final block = <String>[];
        for (var j = i + 1; j < lines.length && block.length < 80; j++) {
          final l = _strip(lines[j]);
          if (l.contains('FATAL EXCEPTION') ||
              (l.isEmpty && block.isNotEmpty && block.length > 3)) {
            break;
          }
          block.add(l);
        }
        final text = block.join('\n');
        final excLine = block.firstWhere(
          (l) => RegExp(r'^[\w.$]+(Exception|Error)\b').hasMatch(l) ||
              l.contains('Exception:') ||
              l.contains('Error:'),
          orElse: () => block.isEmpty ? 'Unknown fatal exception' : block.first,
        );
        final causedBy = block.where((l) => l.startsWith('Caused by:')).toList();
        final root = causedBy.isNotEmpty ? causedBy.last : excLine;
        final frames = <String>[];
        for (final l in block) {
          final m = _frame.firstMatch(l);
          if (m != null && isAppFrame(m.group(1)!)) frames.add(m.group(1)!);
        }
        final colon = root.replaceFirst('Caused by: ', '').split(': ');
        findings.add(CrashFinding(
          kind: 'java',
          title: colon.first,
          message: colon.length > 1 ? colon.sublist(1).join(': ') : '',
          frames: frames,
          hints: _hintsFor(text),
        ));
        continue;
      }

      // --- ANR ----------------------------------------------------------
      if (line.startsWith('ANR in ') || line.contains(' ANR in ')) {
        final reason = i + 1 < lines.length ? _strip(lines[i + 1]) : '';
        findings.add(CrashFinding(
          kind: 'anr',
          title: line.substring(line.indexOf('ANR in')),
          message: reason,
          frames: const [],
          hints: const [
            'Main thread blocked >5s: move disk/network/CPU work off the UI '
                'thread; look for locks and synchronous I/O in onCreate/onResume.',
          ],
        ));
        continue;
      }

      // --- Native crash -------------------------------------------------
      if (line.contains('Fatal signal') || RegExp(r'signal \d+ \(SIG\w+\)').hasMatch(line)) {
        final frames = <String>[];
        for (var j = i + 1; j < lines.length && j < i + 60; j++) {
          final l = _strip(lines[j]);
          final m = RegExp(r'#\d+\s+pc\s+[0-9a-f]+\s+(\S+)(?:\s+\(([^)]*)\))?').firstMatch(l);
          if (m != null) frames.add('${m.group(1)}${m.group(2) != null ? ' (${m.group(2)})' : ''}');
        }
        findings.add(CrashFinding(
          kind: 'native',
          title: RegExp(r'signal \d+ \(SIG\w+\)').stringMatch(line) ?? 'Native crash',
          message: line,
          frames: frames,
          hints: const [
            'Native crash (JNI/engine/WebView): check ABI, native lib versions '
                'and recent plugin updates; symbolicate with ndk-stack if needed.',
          ],
        ));
        continue;
      }

      // --- Flutter framework exception ----------------------------------
      if (line.contains('EXCEPTION CAUGHT BY') || line.contains('Unhandled Exception:')) {
        final block = <String>[];
        for (var j = i; j < lines.length && block.length < 40; j++) {
          block.add(_strip(lines[j]));
        }
        final msg = block.skip(1).firstWhere(
          (l) => l.trim().isNotEmpty && !l.startsWith('═'),
          orElse: () => '',
        );
        final frames = [
          for (final l in block)
            if (RegExp(r'^#\d+\s').hasMatch(l) && !l.contains('dart:') && !l.contains('package:flutter/'))
              l.replaceFirst(RegExp(r'^#\d+\s+'), ''),
        ];
        findings.add(CrashFinding(
          kind: 'flutter',
          title: line.replaceAll('═', '').trim(),
          message: msg,
          frames: frames,
          hints: _hintsFor(block.join('\n')),
        ));
        continue;
      }

      // --- WebView / JS console errors ----------------------------------
      if (line.contains('CONSOLE') && RegExp(r'ERROR|Uncaught|TypeError|ReferenceError').hasMatch(line)) {
        findings.add(CrashFinding(
          kind: 'webview',
          title: 'JavaScript error in WebView',
          message: line.replaceFirst(RegExp(r'^.*?CONSOLE[^\]]*\]\s*'), ''),
          frames: const [],
          hints: _hintsFor(line),
        ));
      }
      if (line.contains('ERR_FILE_NOT_FOUND') || line.contains('ERR_CLEARTEXT_NOT_PERMITTED')) {
        findings.add(CrashFinding(
          kind: 'webview',
          title: 'WebView load error',
          message: line,
          frames: const [],
          hints: _hintsFor(line),
        ));
      }
    }

    // De-duplicate identical findings (logcat often repeats traces).
    final seen = <String>{};
    final unique = <CrashFinding>[];
    for (final f in findings) {
      if (seen.add('${f.kind}|${f.title}|${f.message}')) unique.add(f);
    }
    return CrashReport(unique, errorLines, lines.length);
  }
}

import 'dart:io';

import 'package:path/path.dart' as p;

class SecretFinding {
  final String filePath;
  final int lineNumber;
  final String label;
  final String maskedMatch;

  const SecretFinding({
    required this.filePath,
    required this.lineNumber,
    required this.label,
    required this.maskedMatch,
  });

  String formatLine() => '$filePath:$lineNumber — $label ($maskedMatch)';
}

/// Fast local pre-commit secret scanner that prevents accidental commits of
/// API keys, OAuth tokens, private keys, or cloud credentials.
class SecretScanner {
  static final List<({String label, RegExp regex})> _patterns = [
    (
      label: 'GitHub Classic PAT',
      regex: RegExp(r'\bgh[pousr]_[A-Za-z0-9]{30,}\b'),
    ),
    (
      label: 'GitHub Fine-Grained PAT',
      regex: RegExp(r'\bgithub_pat_[A-Za-z0-9_]{30,}\b'),
    ),
    (
      label: 'HuggingFace Token',
      regex: RegExp(r'\bhf_[A-Za-z0-9]{20,}\b'),
    ),
    (
      label: 'Google API Key',
      regex: RegExp(r'\bAIza[0-9A-Za-z_\-]{30,}\b'),
    ),
    (
      label: 'OpenAI / OpenRouter API Key',
      regex: RegExp(r'\bsk-(?:or-v1-|proj-)?[A-Za-z0-9_\-]{20,}\b'),
    ),
    (
      label: 'Yandex OAuth Token',
      regex: RegExp(r'\by0__[A-Za-z0-9_\-]{20,}\b'),
    ),
    (
      label: 'AWS Access Key ID',
      regex: RegExp(r'\bAKIA[0-9A-Z]{16}\b'),
    ),
    (
      label: 'Private Key Block',
      regex: RegExp(r'-----BEGIN (?:RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----'),
    ),
  ];

  static const Set<String> _ignoredExtensions = {
    '.png',
    '.jpg',
    '.jpeg',
    '.webp',
    '.gif',
    '.ico',
    '.pdf',
    '.zip',
    '.tar',
    '.gz',
    '.apk',
    '.aab',
    '.so',
    '.a',
    '.gguf',
    '.litertlm',
    '.ttf',
    '.otf',
    '.woff',
    '.woff2',
    '.mp3',
    '.mp4',
    '.wasm',
    '.lock',
  };

  static String _mask(String raw) {
    if (raw.length <= 10) return '${raw.substring(0, 3)}…';
    return '${raw.substring(0, 6)}…${raw.substring(raw.length - 4)}';
  }

  /// Scans relative file paths from `git status --porcelain` inside [workspace].
  static List<SecretFinding> scanFiles(
    String workspace,
    Iterable<String> relativePaths, {
    int maxFindings = 12,
    int maxFileBytes = 256 * 1024,
  }) {
    final findings = <SecretFinding>[];
    for (final rawRel in relativePaths) {
      if (findings.length >= maxFindings) break;
      final rel = rawRel.trim();
      if (rel.isEmpty) continue;
      final ext = p.extension(rel).toLowerCase();
      if (_ignoredExtensions.contains(ext)) continue;
      final file = File(p.join(workspace, rel));
      if (!file.existsSync()) continue;
      try {
        final stat = file.statSync();
        if (stat.size <= 0 || stat.size > maxFileBytes) continue;
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (line.length > 4000) continue;
          for (final pat in _patterns) {
            final match = pat.regex.firstMatch(line);
            if (match != null) {
              final token = match.group(0) ?? '';
              // Ignore obvious placeholders/documentation examples.
              final lowerTok = token.toLowerCase();
              if (lowerTok.contains('xxxx') ||
                  lowerTok.contains('example') ||
                  lowerTok.contains('your_') ||
                  lowerTok.contains('123456')) {
                continue;
              }
              findings.add(
                SecretFinding(
                  filePath: rel,
                  lineNumber: i + 1,
                  label: pat.label,
                  maskedMatch: _mask(token),
                ),
              );
              if (findings.length >= maxFindings) return findings;
              break;
            }
          }
        }
      } catch (_) {}
    }
    return findings;
  }

  /// Parses `git status --porcelain` output into workspace-relative file paths.
  static List<String> pathsFromGitStatus(String statusPorcelain) {
    final out = <String>[];
    for (final rawLine in statusPorcelain.split('\n')) {
      if (rawLine.length < 4) continue;
      final status = rawLine.substring(0, 2);
      if (status.contains('D')) continue;
      var pathPart = rawLine.substring(3).trim();
      final arrowIdx = pathPart.indexOf(' -> ');
      if (arrowIdx >= 0) pathPart = pathPart.substring(arrowIdx + 4).trim();
      if (pathPart.startsWith('"') && pathPart.endsWith('"') && pathPart.length >= 2) {
        pathPart = pathPart.substring(1, pathPart.length - 1);
      }
      if (pathPart.isNotEmpty) out.add(pathPart);
    }
    return out;
  }
}

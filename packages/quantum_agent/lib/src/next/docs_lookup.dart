/// Live package/docs lookup so the agent uses real, current versions and APIs
/// instead of recalling them from (possibly stale) training data.
///
/// Parsers are pure functions (unit-tested with fixtures); [DocsLookup.lookup]
/// does the HTTP I/O with strict host allow-listing and size/time limits.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

class DocsLookup {
  const DocsLookup._();

  static const sources = ['pub', 'npm', 'maven', 'gmaven', 'crates', 'pypi', 'url'];

  /// Hosts `source: url` may fetch (documentation sites only).
  static const allowedDocHosts = <String>{
    'developer.android.com',
    'kotlinlang.org',
    'dart.dev',
    'api.dart.dev',
    'api.flutter.dev',
    'docs.flutter.dev',
    'pub.dev',
    'developer.mozilla.org',
    'docs.gradle.org',
    'nodejs.org',
    'docs.rs',
    'doc.rust-lang.org',
    'docs.python.org',
    'pypi.org',
    'www.npmjs.com',
    'raw.githubusercontent.com',
    'tailwindcss.com',
    'react.dev',
    'vuejs.org',
    'riverpod.dev',
  };

  static bool isAllowedDocsHost(String host) {
    final h = host.toLowerCase();
    return allowedDocHosts.contains(h);
  }

  // -------------------------------------------------------------------------
  // Parsers
  // -------------------------------------------------------------------------

  static String parsePubDev(Map<String, dynamic> json) {
    final latest = json['latest'];
    if (latest is! Map) return 'pub.dev: unexpected response (no "latest").';
    final pubspec = latest['pubspec'] is Map
        ? latest['pubspec'] as Map
        : const {};
    final env = pubspec['environment'] is Map
        ? pubspec['environment'] as Map
        : const {};
    final deps = pubspec['dependencies'] is Map
        ? (pubspec['dependencies'] as Map).keys.take(12).join(', ')
        : '';
    final versions = (json['versions'] is List)
        ? (json['versions'] as List)
            .whereType<Map>()
            .map((v) => v['version']?.toString() ?? '')
            .where((v) => v.isNotEmpty)
            .toList()
        : <String>[];
    final recent = versions.reversed.take(5).toList().reversed.join(', ');
    final b = StringBuffer()
      ..writeln('pub.dev package: ${json['name']}')
      ..writeln('Latest: ${latest['version']} (published ${latest['published'] ?? '?'})')
      ..writeln('Description: ${pubspec['description'] ?? ''}'.trim())
      ..writeln('SDK constraint: dart ${env['sdk'] ?? '?'}'
          '${env['flutter'] != null ? ', flutter ${env['flutter']}' : ''}');
    if (deps.isNotEmpty) b.writeln('Key dependencies: $deps');
    if (recent.isNotEmpty) b.writeln('Recent versions: $recent');
    if (pubspec['homepage'] != null || pubspec['repository'] != null) {
      b.writeln('Repo: ${pubspec['repository'] ?? pubspec['homepage']}');
    }
    b.writeln('Add: ${json['name']}: ^${latest['version']}');
    return b.toString().trimRight();
  }

  static String parseNpm(Map<String, dynamic> json) {
    final deps = json['dependencies'] is Map
        ? (json['dependencies'] as Map).keys.take(12).join(', ')
        : '';
    final peers = json['peerDependencies'] is Map
        ? (json['peerDependencies'] as Map)
            .entries
            .map((e) => '${e.key}@${e.value}')
            .join(', ')
        : '';
    final engines = json['engines'] is Map
        ? (json['engines'] as Map)
            .entries
            .map((e) => '${e.key} ${e.value}')
            .join(', ')
        : '';
    final b = StringBuffer()
      ..writeln('npm package: ${json['name']}')
      ..writeln('Latest: ${json['version']}')
      ..writeln('Description: ${json['description'] ?? ''}'.trim());
    if (engines.isNotEmpty) b.writeln('Engines: $engines');
    if (peers.isNotEmpty) b.writeln('Peer dependencies: $peers');
    if (deps.isNotEmpty) b.writeln('Dependencies: $deps');
    if (json['homepage'] != null) b.writeln('Homepage: ${json['homepage']}');
    b.writeln('Install: npm i ${json['name']}@${json['version']}');
    return b.toString().trimRight();
  }

  static String parseMavenCentral(Map<String, dynamic> json) {
    final response = json['response'];
    final docs = response is Map && response['docs'] is List
        ? (response['docs'] as List).whereType<Map>().toList()
        : <Map>[];
    if (docs.isEmpty) return 'Maven Central: no artifacts found.';
    final b = StringBuffer('Maven Central results:\n');
    for (final d in docs.take(6)) {
      b.writeln('- ${d['g']}:${d['a']}:${d['latestVersion'] ?? d['v']}');
    }
    return b.toString().trimRight();
  }

  /// Parses Google Maven `group-index.xml`; returns `artifact: latest stable`.
  /// When [artifact] is given only that artifact is reported (with a version
  /// history tail).
  static String parseGoogleMavenGroupIndex(
    String xml,
    String group, {
    String? artifact,
  }) {
    final re = RegExp(r'<([A-Za-z0-9_.\-]+)\s+versions="([^"]*)"');
    final rows = <String, List<String>>{};
    for (final m in re.allMatches(xml)) {
      rows[m.group(1)!] = m.group(2)!.split(',').map((s) => s.trim()).toList();
    }
    if (rows.isEmpty) return 'Google Maven: group "$group" is empty or unknown.';
    String latestStable(List<String> v) {
      final stable = v.where((x) => !RegExp(r'alpha|beta|rc|dev|SNAPSHOT', caseSensitive: false).hasMatch(x));
      return stable.isNotEmpty ? stable.last : v.last;
    }

    if (artifact != null && artifact.isNotEmpty) {
      final v = rows[artifact];
      if (v == null) {
        final similar = rows.keys.where((k) => k.contains(artifact)).take(8);
        return 'Google Maven: "$group:$artifact" not found.'
            '${similar.isEmpty ? '' : ' Similar: ${similar.join(', ')}'}';
      }
      return 'Google Maven: $group:$artifact\n'
          'Latest stable: ${latestStable(v)}\n'
          'Latest (incl. pre-release): ${v.last}\n'
          'Recent: ${v.reversed.take(6).toList().reversed.join(', ')}\n'
          'Gradle: implementation("$group:$artifact:${latestStable(v)}")';
    }
    final b = StringBuffer('Google Maven group $group (${rows.length} artifacts):\n');
    for (final e in rows.entries.take(40)) {
      b.writeln('- ${e.key}: ${latestStable(e.value)}');
    }
    return b.toString().trimRight();
  }

  static String parseCrates(Map<String, dynamic> json) {
    final c = json['crate'];
    if (c is! Map) return 'crates.io: unexpected response.';
    return 'crates.io: ${c['name']}\n'
        'Latest: ${c['max_stable_version'] ?? c['max_version']}\n'
        'Description: ${c['description'] ?? ''}\n'
        'Add: ${c['name']} = "${c['max_stable_version'] ?? c['max_version']}"';
  }

  static String parsePypi(Map<String, dynamic> json) {
    final info = json['info'];
    if (info is! Map) return 'PyPI: unexpected response.';
    return 'PyPI: ${info['name']}\n'
        'Latest: ${info['version']}\n'
        'Requires Python: ${info['requires_python'] ?? '?'}\n'
        'Summary: ${info['summary'] ?? ''}\n'
        'Install: pip install ${info['name']}==${info['version']}';
  }

  /// Converts an HTML page to readable plain text (no scripts/styles/nav).
  static String htmlToText(String html, {int maxChars = 6000}) {
    var s = html;
    s = s.replaceAll(
      RegExp(r'<(script|style|svg|noscript|nav|footer|header)\b[\s\S]*?</\1>',
          caseSensitive: false),
      ' ',
    );
    s = s.replaceAll(RegExp(r'<!--[\s\S]*?-->'), ' ');
    s = s.replaceAllMapped(
      RegExp(r'<pre\b[^>]*>([\s\S]*?)</pre>', caseSensitive: false),
      (m) => '\n```\n${m.group(1)!.replaceAll(RegExp(r'<[^>]+>'), '')}\n```\n',
    );
    s = s.replaceAll(RegExp(r'<(br|/p|/div|/li|/h[1-6]|/tr)\s*/?>', caseSensitive: false), '\n');
    s = s.replaceAllMapped(
      RegExp(r'<h([1-3])\b[^>]*>', caseSensitive: false),
      (m) => '\n${'#' * int.parse(m.group(1)!)} ',
    );
    s = s.replaceAll(RegExp(r'<li\b[^>]*>', caseSensitive: false), '\n- ');
    s = s.replaceAll(RegExp(r'<[^>]+>'), '');
    s = s
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&');
    s = s.replaceAll(RegExp(r'[ \t]+\n'), '\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
    if (s.length > maxChars) {
      s = '${s.substring(0, maxChars)}\n… [truncated ${s.length - maxChars} chars]';
    }
    return s;
  }

  // -------------------------------------------------------------------------
  // Network
  // -------------------------------------------------------------------------

  static Future<String> _get(
    Uri uri, {
    Duration timeout = const Duration(seconds: 15),
    int maxBytes = 2 * 1024 * 1024,
  }) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final req = await client.getUrl(uri).timeout(timeout);
      req.headers.set('User-Agent', 'QuantumIDE-Agent/2.0 (docsLookup)');
      req.headers.set('Accept', 'application/json, text/html, text/xml, */*');
      final res = await req.close().timeout(timeout);
      if (res.statusCode == 404) {
        throw HttpException('404 not found: $uri');
      }
      if (res.statusCode >= 400) {
        throw HttpException('HTTP ${res.statusCode} from ${uri.host}');
      }
      final bytes = <int>[];
      await for (final chunk in res.timeout(timeout)) {
        bytes.addAll(chunk);
        if (bytes.length > maxBytes) break;
      }
      return utf8.decode(bytes, allowMalformed: true);
    } finally {
      client.close(force: true);
    }
  }

  /// Looks up [name] in [source]. For `maven` pass `group:artifact` or a
  /// keyword; for `gmaven` pass `group[:artifact]` (e.g. `androidx.core:core-ktx`);
  /// for `url` pass a full https URL on an allow-listed docs host.
  /// [fetch] is injectable for tests.
  static Future<String> lookup(
    String source,
    String name, {
    Future<String> Function(Uri uri)? fetch,
    int maxChars = 6000,
  }) async {
    final get = fetch ?? _get;
    final src = source.trim().toLowerCase();
    final q = name.trim();
    if (q.isEmpty) return 'docsLookup: `name` must not be empty.';
    try {
      switch (src) {
        case 'pub':
          final body = await get(Uri.https('pub.dev', '/api/packages/${Uri.encodeComponent(q)}'));
          return parsePubDev(jsonDecode(body) as Map<String, dynamic>);
        case 'npm':
          final enc = q.startsWith('@') ? q.replaceFirst('/', '%2F') : Uri.encodeComponent(q);
          final body = await get(Uri.parse('https://registry.npmjs.org/$enc/latest'));
          return parseNpm(jsonDecode(body) as Map<String, dynamic>);
        case 'maven':
          final query = q.contains(':')
              ? 'g:"${q.split(':').first}" AND a:"${q.split(':')[1]}"'
              : q;
          final body = await get(Uri.https('search.maven.org', '/solrsearch/select', {
            'q': query,
            'rows': '6',
            'wt': 'json',
          }));
          return parseMavenCentral(jsonDecode(body) as Map<String, dynamic>);
        case 'gmaven':
          final parts = q.split(':');
          final group = parts.first;
          final artifact = parts.length > 1 ? parts[1] : null;
          final body = await get(Uri.https(
            'dl.google.com',
            '/dl/android/maven2/${group.replaceAll('.', '/')}/group-index.xml',
          ));
          return parseGoogleMavenGroupIndex(body, group, artifact: artifact);
        case 'crates':
          final body = await get(Uri.https('crates.io', '/api/v1/crates/${Uri.encodeComponent(q)}'));
          return parseCrates(jsonDecode(body) as Map<String, dynamic>);
        case 'pypi':
          final body = await get(Uri.https('pypi.org', '/pypi/${Uri.encodeComponent(q)}/json'));
          return parsePypi(jsonDecode(body) as Map<String, dynamic>);
        case 'url':
          final uri = Uri.tryParse(q);
          if (uri == null || uri.scheme != 'https' || !isAllowedDocsHost(uri.host)) {
            return 'docsLookup: url must be https on an allow-listed docs host '
                '(${allowedDocHosts.take(8).join(', ')}, …).';
          }
          final body = await get(uri);
          return htmlToText(body, maxChars: maxChars);
        default:
          return 'docsLookup: unknown source "$source". Use one of: ${sources.join(', ')}.';
      }
    } on TimeoutException {
      return 'docsLookup: request timed out (offline?). Verify versions manually.';
    } on SocketException catch (e) {
      return 'docsLookup: network error (${e.message}). Verify versions manually.';
    } on HttpException catch (e) {
      return 'docsLookup: ${e.message}';
    } on FormatException catch (e) {
      return 'docsLookup: could not parse response (${e.message}).';
    }
  }
}

import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/services/runtime/resilient_http.dart';
import '../domain/agent_tool.dart';

/// Structured search hit returned by [WebAgentTools.webSearch].
class WebSearchHit {
  const WebSearchHit({
    required this.title,
    required this.url,
    required this.snippet,
  });

  final String title;
  final String url;
  final String snippet;

  String get host {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return '';
    return uri.host.startsWith('www.') ? uri.host.substring(4) : uri.host;
  }
}

/// Real internet access tools for QuantumIDE's AI agent:
/// - `webSearch`: live multi-fallback web search returning titles, URLs and snippets
/// - `fetchWebPage`: fetches and extracts readable text/markdown from a public URL
class WebAgentTools {
  const WebAgentTools._();

  static const _userAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36';

  static Dio _createDio() => createResilientDio(
    options: BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      followRedirects: true,
      maxRedirects: 5,
      validateStatus: (s) => s != null && s < 500,
      headers: const {
        'User-Agent': _userAgent,
        'Accept-Language': 'en-US,en;q=0.9,ru;q=0.8',
      },
    ),
  );

  static AgentTool webSearch({String name = 'webSearch'}) => AgentTool(
    name: name,
    description:
        'Searches the live internet for up-to-date documentation, package versions, '
        'error fixes, APIs, news, and facts. Returns titles, URLs, and snippets.',
    inputSchema: const {
      'type': 'object',
      'properties': {
        'query': {
          'type': 'string',
          'description':
              'Clear search query (e.g. "flutter 3.50 gradle version" or "riverpod AsyncNotifier example").',
        },
        'maxResults': {
          'type': 'integer',
          'description': 'Maximum number of results to return (1-10, default 6).',
        },
      },
      'required': ['query'],
    },
    risk: ToolRisk.safe,
    run: (args) async {
      final query = (args['query'] ?? '').toString().trim();
      if (query.isEmpty) return 'Error: webSearch requires a non-empty `query`.';
      final rawMax = (args['maxResults'] as num?)?.toInt() ?? 6;
      final maxResults = rawMax.clamp(1, 10);

      final dio = _createDio();
      final hits = <WebSearchHit>[];
      final seenUrls = <String>{};

      void addHits(Iterable<WebSearchHit> items) {
        for (final item in items) {
          if (hits.length >= maxResults) break;
          final key = item.url.trim().toLowerCase();
          if (key.isNotEmpty && !seenUrls.add(key)) continue;
          hits.add(item);
        }
      }

      // 1. Primary: DuckDuckGo Lite POST with Referer/Origin (prevents HTTP 202
      // bot challenge and returns clean direct URLs, titles & snippets).
      try {
        final resp = await dio.post<String>(
          'https://lite.duckduckgo.com/lite/',
          data: {'q': query},
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
            responseType: ResponseType.plain,
            headers: const {
              'Referer': 'https://lite.duckduckgo.com/',
              'Origin': 'https://lite.duckduckgo.com',
              'Accept': 'text/html,application/xhtml+xml,*/*;q=0.8',
            },
          ),
        );
        if (resp.statusCode == 200 && resp.data != null) {
          addHits(parseDuckDuckGoLite(resp.data!, maxResults: maxResults));
        }
      } catch (_) {}

      // 2. Fallback: DuckDuckGo HTML POST endpoint with Referer/Origin.
      if (hits.isEmpty) {
        try {
          final resp = await dio.post<String>(
            'https://html.duckduckgo.com/html/',
            data: {'q': query},
            options: Options(
              contentType: Headers.formUrlEncodedContentType,
              responseType: ResponseType.plain,
              headers: const {
                'Referer': 'https://html.duckduckgo.com/',
                'Origin': 'https://html.duckduckgo.com',
                'Accept': 'text/html,application/xhtml+xml,*/*;q=0.8',
              },
            ),
          );
          if (resp.statusCode == 200 && resp.data != null) {
            addHits(parseDuckDuckGoHtml(resp.data!, maxResults: maxResults));
          }
        } catch (_) {}
      }

      // 3. Fallback: Bing RSS search (clean XML with real URLs & snippets).
      if (hits.isEmpty) {
        try {
          final resp = await dio.get<String>(
            'https://www.bing.com/search',
            queryParameters: {'q': query, 'format': 'rss'},
            options: Options(responseType: ResponseType.plain),
          );
          if (resp.statusCode == 200 && resp.data != null) {
            addHits(parseRssItems(resp.data!, maxResults: maxResults));
          }
        } catch (_) {}
      }

      // 4. Fallback: DuckDuckGo Instant Answer JSON API.
      if (hits.isEmpty) {
        try {
          final resp = await dio.get<dynamic>(
            'https://api.duckduckgo.com/',
            queryParameters: {
              'q': query,
              'format': 'json',
              'no_html': '1',
              'skip_disambig': '1',
            },
          );
          final data = resp.data is String
              ? jsonDecode(resp.data as String)
              : resp.data;
          if (data is Map) {
            final abs = data['AbstractText']?.toString().trim() ?? '';
            final absUrl = data['AbstractURL']?.toString().trim() ?? '';
            final heading = data['Heading']?.toString().trim() ?? query;
            if (abs.isNotEmpty) {
              addHits([
                WebSearchHit(
                  title: heading.isNotEmpty ? heading : query,
                  url: absUrl,
                  snippet: abs,
                ),
              ]);
            }
            final related = data['RelatedTopics'];
            if (related is List) {
              for (final item in related) {
                if (hits.length >= maxResults) break;
                if (item is Map) {
                  final text = item['Text']?.toString().trim() ?? '';
                  final firstUrl = item['FirstURL']?.toString().trim() ?? '';
                  if (text.isNotEmpty && firstUrl.isNotEmpty) {
                    addHits([
                      WebSearchHit(
                        title: text.length > 80
                            ? '${text.substring(0, 80)}…'
                            : text,
                        url: firstUrl,
                        snippet: text,
                      ),
                    ]);
                  }
                }
              }
            }
          }
        } catch (_) {}
      }

      // 5. Fallback: Wikipedia full-text search API (RU for Cyrillic, EN otherwise).
      if (hits.isEmpty) {
        final hasCyrillic = RegExp(r'[А-Яа-яЁё]').hasMatch(query);
        final lang = hasCyrillic ? 'ru' : 'en';
        try {
          final resp = await dio.get<dynamic>(
            'https://$lang.wikipedia.org/w/api.php',
            queryParameters: {
              'action': 'query',
              'list': 'search',
              'srsearch': query,
              'srlimit': maxResults,
              'format': 'json',
            },
            options: Options(
              headers: const {
                'User-Agent':
                    'QuantumIDE/1.5 (https://github.com/Lesorub361/quantum_ide)',
              },
            ),
          );
          final data = resp.data is String
              ? jsonDecode(resp.data as String)
              : resp.data;
          final items = (data is Map && data['query'] is Map)
              ? data['query']['search']
              : null;
          if (items is List) {
            for (final raw in items) {
              if (hits.length >= maxResults) break;
              if (raw is! Map) continue;
              final title = raw['title']?.toString().trim() ?? '';
              if (title.isEmpty) continue;
              final slug = Uri.encodeComponent(title.replaceAll(' ', '_'));
              final url = 'https://$lang.wikipedia.org/wiki/$slug';
              final snippet = decodeHtmlEntities(
                _stripTags(raw['snippet']?.toString() ?? ''),
              ).replaceAll(RegExp(r'\s+'), ' ').trim();
              addHits([WebSearchHit(title: title, url: url, snippet: snippet)]);
            }
          }
        } catch (_) {}
      }

      // 6. Fallback: Google News RSS (fresh dated headlines for live queries).
      if (hits.isEmpty) {
        final hasCyrillic = RegExp(r'[А-Яа-яЁё]').hasMatch(query);
        try {
          final resp = await dio.get<String>(
            'https://news.google.com/rss/search',
            queryParameters: {
              'q': query,
              'hl': hasCyrillic ? 'ru' : 'en-US',
              'gl': hasCyrillic ? 'RU' : 'US',
              'ceid': hasCyrillic ? 'RU:ru' : 'US:en',
            },
            options: Options(responseType: ResponseType.plain),
          );
          if (resp.statusCode == 200 && resp.data != null) {
            addHits(parseRssItems(resp.data!, maxResults: maxResults));
          }
        } catch (_) {}
      }

      if (hits.isEmpty) {
        return 'No web search results found for "$query". '
            'Try rephrasing the query or calling fetchWebPage with a direct documentation URL.';
      }

      final buf = StringBuffer(
        'Web search results for "$query" (${hits.length} results):\n\n',
      );
      for (var i = 0; i < hits.length; i++) {
        final h = hits[i];
        buf.writeln(
          '${i + 1}. ${h.url.isNotEmpty ? '[${h.title}](${h.url})' : h.title}',
        );
        if (h.url.isNotEmpty) buf.writeln('   URL: ${h.url}');
        if (h.snippet.isNotEmpty) buf.writeln('   ${h.snippet}');
        buf.writeln();
      }
      return buf.toString().trimRight();
    },
  );

  static AgentTool fetchWebPage({String name = 'fetchWebPage'}) => AgentTool(
    name: name,
    description:
        'Fetches a public web page, documentation URL, GitHub raw file, or JSON API '
        'endpoint over HTTP/HTTPS and returns clean readable text.',
    inputSchema: const {
      'type': 'object',
      'properties': {
        'url': {
          'type': 'string',
          'description': 'Full http:// or https:// URL to fetch.',
        },
        'maxChars': {
          'type': 'integer',
          'description':
              'Optional max characters to return (default 12000, max 24000).',
        },
      },
      'required': ['url'],
    },
    risk: ToolRisk.safe,
    run: (args) async {
      final rawUrl = (args['url'] ?? '').toString().trim();
      final uri = Uri.tryParse(rawUrl);
      if (uri == null ||
          (uri.scheme != 'http' && uri.scheme != 'https') ||
          uri.host.isEmpty) {
        return 'Error: fetchWebPage requires a valid http:// or https:// URL.';
      }
      if (uri.host == '169.254.169.254' || uri.host == 'metadata.google.internal') {
        return 'Error: Access to internal cloud metadata endpoints is blocked.';
      }
      final maxChars = ((args['maxChars'] as num?)?.toInt() ?? 12000).clamp(
        1000,
        24000,
      );

      final dio = _createDio();
      final isGitHubApi = uri.host.toLowerCase() == 'api.github.com';
      try {
        final resp = await dio.get<String>(
          rawUrl,
          options: Options(
            responseType: ResponseType.plain,
            headers: isGitHubApi
                ? const {
                    'Accept': 'application/vnd.github+json',
                    'X-GitHub-Api-Version': '2022-11-28',
                    'User-Agent':
                        'QuantumIDE/1.7 (https://github.com/Lesorub361/quantum_ide)',
                  }
                : const {
                    'Accept':
                        'text/html,application/xhtml+xml,application/json,text/plain;q=0.9,*/*;q=0.8',
                  },
          ),
        );
        final status = resp.statusCode ?? 0;
        if (status < 200 || status >= 400) {
          return 'Error: HTTP $status while fetching $rawUrl';
        }
        final body = resp.data ?? '';
        if (body.trim().isEmpty) {
          return '[Web Page: $rawUrl]\n(empty response body)';
        }
        final contentType =
            (resp.headers.value('content-type') ?? '').toLowerCase();
        final isHtml = contentType.contains('html') ||
            body.trimLeft().toLowerCase().startsWith('<!doctype html') ||
            body.trimLeft().toLowerCase().startsWith('<html');

        String title = '';
        String readable;
        if (isHtml) {
          final titleMatch = RegExp(
            r'<title[^>]*>(.*?)</title>',
            caseSensitive: false,
            dotAll: true,
          ).firstMatch(body);
          if (titleMatch != null) {
            title = decodeHtmlEntities(
              titleMatch.group(1)!.replaceAll(RegExp(r'\s+'), ' ').trim(),
            );
          }
          readable = htmlToReadableText(body);
        } else {
          readable = body.trim();
        }

        var truncatedNote = '';
        if (readable.length > maxChars) {
          final omitted = readable.length - maxChars;
          readable = readable.substring(0, maxChars);
          truncatedNote = '\n\n… [truncated $omitted chars]';
        }

        final header = title.isNotEmpty
            ? '[Web Page: $title]\nURL: $rawUrl\n\n'
            : '[Web Page]\nURL: $rawUrl\n\n';
        return '$header$readable$truncatedNote';
      } on DioException catch (e) {
        final detail = e.error?.toString() ?? e.message ?? e.type.name;
        return 'Error: fetching $rawUrl: $detail';
      } catch (e) {
        return 'Error: fetching $rawUrl: $e';
      }
    },
  );

  static List<({String href, String title})> _extractAnchorsByClass(
    String html,
    String classNeedle,
  ) {
    final out = <({String href, String title})>[];
    final anchorRe = RegExp(
      r'<a\b([^>]*)>(.*?)</a>',
      caseSensitive: false,
      dotAll: true,
    );
    final classRe = RegExp(
      r'''class\s*=\s*(?:"([^"]*)"|'([^']*)')''',
      caseSensitive: false,
    );
    final hrefRe = RegExp(
      r'''href\s*=\s*(?:"([^"]*)"|'([^']*)')''',
      caseSensitive: false,
    );
    for (final m in anchorRe.allMatches(html)) {
      final attrs = m.group(1) ?? '';
      final clsMatch = classRe.firstMatch(attrs);
      final cls = (clsMatch?.group(1) ?? clsMatch?.group(2) ?? '').trim();
      if (!cls.split(RegExp(r'\s+')).contains(classNeedle)) continue;
      final hrefMatch = hrefRe.firstMatch(attrs);
      final rawHref = (hrefMatch?.group(1) ?? hrefMatch?.group(2) ?? '').trim();
      if (rawHref.isEmpty) continue;
      final title = decodeHtmlEntities(
        _stripTags(m.group(2) ?? ''),
      ).replaceAll(RegExp(r'\s+'), ' ').trim();
      out.add((href: decodeHtmlEntities(rawHref), title: title));
    }
    return out;
  }

  /// Parses DuckDuckGo HTML search results into structured [WebSearchHit]s.
  static List<WebSearchHit> parseDuckDuckGoHtml(
    String html, {
    int maxResults = 6,
  }) {
    final hits = <WebSearchHit>[];
    final links = _extractAnchorsByClass(html, 'result__a');
    final snippetRe = RegExp(
      r'''<(?:a|div)[^>]*class\s*=\s*(?:"[^"]*result__snippet[^"]*"|'[^']*result__snippet[^']*')[^>]*>(.*?)</(?:a|div)>''',
      caseSensitive: false,
      dotAll: true,
    );
    final snippetMatches = snippetRe.allMatches(html).toList();

    for (var i = 0; i < links.length && hits.length < maxResults; i++) {
      final url = unwrapDuckDuckGoUrl(links[i].href);
      final title = links[i].title;
      final snippet = i < snippetMatches.length
          ? decodeHtmlEntities(
              _stripTags(snippetMatches[i].group(1) ?? ''),
            ).replaceAll(RegExp(r'\s+'), ' ').trim()
          : '';
      if (title.isEmpty && snippet.isEmpty) continue;
      hits.add(
        WebSearchHit(
          title: title.isNotEmpty ? title : url,
          url: url,
          snippet: snippet,
        ),
      );
    }
    return hits;
  }

  /// Parses DuckDuckGo Lite results table (`<a ... class='result-link'>`).
  static List<WebSearchHit> parseDuckDuckGoLite(
    String html, {
    int maxResults = 6,
  }) {
    final hits = <WebSearchHit>[];
    final links = _extractAnchorsByClass(html, 'result-link');
    final snippetRe = RegExp(
      r'''<td[^>]*class\s*=\s*(?:"[^"]*result-snippet[^"]*"|'[^']*result-snippet[^']*')[^>]*>(.*?)</td>''',
      caseSensitive: false,
      dotAll: true,
    );
    final snippets = snippetRe.allMatches(html).toList();
    for (var i = 0; i < links.length && hits.length < maxResults; i++) {
      final url = unwrapDuckDuckGoUrl(links[i].href);
      final title = links[i].title;
      final snippet = i < snippets.length
          ? decodeHtmlEntities(
              _stripTags(snippets[i].group(1) ?? ''),
            ).replaceAll(RegExp(r'\s+'), ' ').trim()
          : '';
      if (title.isEmpty) continue;
      hits.add(WebSearchHit(title: title, url: url, snippet: snippet));
    }
    return hits;
  }

  /// Parses standard RSS 2.0 `<item>` entries (Bing RSS, Google News RSS, etc.)
  /// into structured [WebSearchHit]s.
  static List<WebSearchHit> parseRssItems(String xml, {int maxResults = 6}) {
    final hits = <WebSearchHit>[];
    final itemRe = RegExp(
      r'<item\b[^>]*>(.*?)</item>',
      caseSensitive: false,
      dotAll: true,
    );
    String readTag(String block, String tag) {
      final m = RegExp(
        '<$tag\\b[^>]*>(.*?)</$tag>',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(block);
      if (m == null) return '';
      var raw = m.group(1) ?? '';
      raw = raw.replaceAll(RegExp(r'^\s*<!\[CDATA\[|\]\]>\s*$'), '');
      return decodeHtmlEntities(_stripTags(raw))
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    }

    for (final m in itemRe.allMatches(xml)) {
      if (hits.length >= maxResults) break;
      final block = m.group(1) ?? '';
      final title = readTag(block, 'title');
      final link = readTag(block, 'link');
      final desc = readTag(block, 'description');
      final pubDate = readTag(block, 'pubDate');
      if (title.isEmpty && desc.isEmpty) continue;
      final snippet = pubDate.isNotEmpty && desc.isNotEmpty
          ? '[$pubDate] $desc'
          : (desc.isNotEmpty ? desc : pubDate);
      hits.add(
        WebSearchHit(
          title: title.isNotEmpty ? title : link,
          url: link,
          snippet: snippet,
        ),
      );
    }
    return hits;
  }

  /// Unwraps DuckDuckGo redirect links (`//duckduckgo.com/l/?uddg=...`) into
  /// the true destination URL.
  static String unwrapDuckDuckGoUrl(String rawHref) {
    var href = rawHref.trim();
    if (href.startsWith('//')) href = 'https:$href';
    final uri = Uri.tryParse(href);
    if (uri != null && uri.queryParameters.containsKey('uddg')) {
      final target = uri.queryParameters['uddg']?.trim() ?? '';
      if (target.isNotEmpty) return target;
    }
    return href;
  }

  /// Extracts unique public URLs referenced in web tool output (used by the UI
  /// to render source domain chips on web search cards).
  static List<String> extractSourceUrls(String output, {int max = 6}) {
    final matches = RegExp(r'https?://[^\s\)\]>"]+').allMatches(output);
    final urls = <String>[];
    final seenHosts = <String>{};
    for (final m in matches) {
      var u = m.group(0) ?? '';
      u = u.replaceAll(RegExp(r'[.,;:]+$'), '');
      final uri = Uri.tryParse(u);
      if (uri == null || uri.host.isEmpty) continue;
      final host = uri.host.startsWith('www.') ? uri.host.substring(4) : uri.host;
      if (seenHosts.add(host)) {
        urls.add(u);
        if (urls.length >= max) break;
      }
    }
    return urls;
  }

  /// Converts an HTML document into clean, readable plain text / markdown,
  /// preferring primary `<main>` / `<article>` content and stripping site
  /// navigation/sidebar boilerplate (such as Wikipedia's 175-language menu).
  static String htmlToReadableText(String html) {
    var text = html;
    // Remove script/style/non-content blocks first so regexes on <main>/<article> stay clean.
    for (final tag in [
      'script',
      'style',
      'noscript',
      'svg',
      'iframe',
      'template',
    ]) {
      text = text.replaceAll(
        RegExp('<$tag\\b[^>]*>.*?</$tag>', caseSensitive: false, dotAll: true),
        ' ',
      );
    }
    text = text.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), ' ');

    // Prefer <main> or <article> when it carries real prose (>= 200 chars),
    // skipping top navigation bars and language sidebars.
    for (final container in ['main', 'article']) {
      final m = RegExp(
        '<$container\\b[^>]*>(.*?)</$container>',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(text);
      if (m != null) {
        final candidate = m.group(1) ?? '';
        if (_stripTags(candidate).trim().length >= 200) {
          text = candidate;
          break;
        }
      }
    }

    // Strip navigation/chrome blocks inside or outside main.
    for (final chrome in ['nav', 'header', 'footer', 'aside', 'form', 'menu']) {
      text = text.replaceAll(
        RegExp(
          '<$chrome\\b[^>]*>.*?</$chrome>',
          caseSensitive: false,
          dotAll: true,
        ),
        ' ',
      );
    }
    // Preserve structure for headings, paragraphs, list items, and line breaks.
    text = text.replaceAll(
      RegExp(r'<br\s*/?>', caseSensitive: false),
      '\n',
    );
    text = text.replaceAll(
      RegExp(r'</(p|div|section|article|main|tr|h[1-6]|pre|blockquote)>', caseSensitive: false),
      '\n\n',
    );
    text = text.replaceAll(
      RegExp(r'<li\b[^>]*>', caseSensitive: false),
      '\n- ',
    );
    text = text.replaceAll(
      RegExp(r'<h[1-6]\b[^>]*>', caseSensitive: false),
      '\n## ',
    );
    text = _stripTags(text);
    text = decodeHtmlEntities(text);
    // Normalize whitespace while preserving paragraph breaks.
    final lines = text
        .split('\n')
        .map((l) => l.replaceAll(RegExp(r'[ \t\r]+'), ' ').trim())
        .toList();
    final out = <String>[];
    var emptyStreak = 0;
    for (final line in lines) {
      if (line.isEmpty) {
        emptyStreak++;
        if (emptyStreak <= 1 && out.isNotEmpty) out.add('');
      } else {
        emptyStreak = 0;
        out.add(line);
      }
    }
    return out.join('\n').trim();
  }

  static String _stripTags(String input) =>
      input.replaceAll(RegExp(r'<[^>]*>', dotAll: true), ' ');

  static String decodeHtmlEntities(String input) {
    var s = input
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&mdash;', '—')
        .replaceAll('&ndash;', '–')
        .replaceAll('&hellip;', '…')
        .replaceAll('&laquo;', '«')
        .replaceAll('&raquo;', '»');
    s = s.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
      final code = int.tryParse(m.group(1) ?? '');
      return (code != null && code > 0 && code <= 0x10FFFF)
          ? String.fromCharCode(code)
          : m.group(0)!;
    });
    s = s.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (m) {
      final code = int.tryParse(m.group(1) ?? '', radix: 16);
      return (code != null && code > 0 && code <= 0x10FFFF)
          ? String.fromCharCode(code)
          : m.group(0)!;
    });
    return s;
  }
}

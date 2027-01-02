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

/// Optional commercial Search API configuration (Tavily or Brave Search)
/// giving clean, reliable documentation results without anti-bot challenges.
class SearchApiConfig {
  const SearchApiConfig({
    this.provider = 'auto',
    this.apiKey = '',
  });

  /// `'auto'`, `'tavily'`, `'brave'`, or `'free'`.
  final String provider;
  final String apiKey;

  bool get isConfigured =>
      provider != 'free' && apiKey.trim().isNotEmpty;

  /// Resolves `'auto'` by key prefix (`tvly-` -> `'tavily'`, else `'brave'`).
  String get resolvedProvider {
    final p = provider.trim().toLowerCase();
    if (p == 'tavily' || p == 'brave') return p;
    if (p == 'free' || apiKey.trim().isEmpty) return 'free';
    return apiKey.trim().startsWith('tvly-') ? 'tavily' : 'brave';
  }
}

/// Real internet access tools for QuantumIDE's AI agent:
/// - `webSearch`: live multi-fallback web search (Tavily/Brave API + DDG/Bing)
/// - `fetchWebPage`: fetches and extracts readable text/markdown from a public URL
/// - `fetchLlmsDocs`: fetches `/llms-full.txt`, `/llms.txt`, or GitHub README
class WebAgentTools {
  const WebAgentTools._();

  static const _userAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36';

  static const _cacheTtl = Duration(minutes: 5);
  static const _maxCacheEntries = 64;
  static const _ddgCooldown = Duration(seconds: 60);

  static final Map<String, ({DateTime storedAt, String output})> _searchCache =
      {};
  static DateTime? _ddgCooldownUntil;

  static const _blockedAdultDomains = <String>{
    'pornhub.com',
    'xvideos.com',
    'xnxx.com',
    'xhamster.com',
    'redtube.com',
    'youporn.com',
    'tube8.com',
    'spankbang.com',
    'eporner.com',
    'hqporner.com',
    'chaturbate.com',
    'stripchat.com',
    'bongacams.com',
    'cam4.com',
    'onlyfans.com',
    'brazzers.com',
    'naughtyamerica.com',
    'rule34.xxx',
    'e-hentai.org',
    'nhentai.net',
    'beeg.com',
    'tnaflix.com',
    'txxx.com',
    'drtuber.com',
    'sunporno.com',
    'motherless.com',
    'xmoviesforyou.com',
  };

  static const _stopWords = <String>{
    'the', 'and', 'for', 'with', 'that', 'this', 'from', 'what', 'how', 'can',
    'you', 'your', 'about', 'new', 'all', 'are', 'was', 'were', 'have', 'has',
    'will', 'not', 'but', 'into', 'our', 'more', 'some', 'site', 'com', 'org',
    'net', 'http', 'https', 'www', 'or', 'in', 'on', 'at', 'to', 'of', 'by',
    'is', 'it', 'as', 'an', 'be', 'do', 'что', 'как', 'для', 'или', 'это',
    'про', 'на', 'по', 'из', 'от', 'до', 'не', 'да', 'же', 'ли', 'но', 'мы',
  };

  /// Clears cached web search responses and DuckDuckGo cooldown (for tests).
  static void clearCache() {
    _searchCache.clear();
    _ddgCooldownUntil = null;
  }

  /// Parses an integer tool argument safely whether the model sends a JSON
  /// number (`8`) or a numeric string (`"8"`).
  static int parseIntArg(Object? value, {required int defaultValue}) {
    if (value is num) return value.toInt();
    if (value is String) {
      final trimmed = value.trim();
      final parsedInt = int.tryParse(trimmed);
      if (parsedInt != null) return parsedInt;
      final parsedDouble = double.tryParse(trimmed);
      if (parsedDouble != null) return parsedDouble.toInt();
    }
    return defaultValue;
  }

  /// Returns true when [url] belongs to a known adult domain or subdomain.
  static bool isBlockedHost(String url) {
    final uri = Uri.tryParse(url);
    final rawHost = (uri?.host ?? '').toLowerCase();
    if (rawHost.isEmpty) return false;
    final host = rawHost.startsWith('www.') ? rawHost.substring(4) : rawHost;
    for (final blocked in _blockedAdultDomains) {
      if (host == blocked || host.endsWith('.$blocked')) return true;
    }
    final parts = host.split('.');
    return parts.any((p) => p == 'pornhub' || p == 'xvideos' || p == 'xnxx');
  }

  /// Filters out blocked adult hits and duplicate URLs.
  static List<WebSearchHit> filterHits(
    Iterable<WebSearchHit> items, {
    int maxResults = 6,
  }) {
    final out = <WebSearchHit>[];
    final seenUrls = <String>{};
    for (final item in items) {
      if (out.length >= maxResults) break;
      if (item.url.isNotEmpty && isBlockedHost(item.url)) continue;
      final key = item.url.trim().toLowerCase();
      if (key.isNotEmpty && !seenUrls.add(key)) continue;
      out.add(item);
    }
    return out;
  }

  /// Extracts a GitHub repository or org target from queries like
  /// `site:github.com/anomalyco blood` or `github.com/anomalyco/blood`.
  static ({String? org, String? repo, String searchTerms})? extractGitHubTarget(
    String query,
  ) {
    final siteMatch = RegExp(
      r'site:github\.com/([A-Za-z0-9_.-]+)(?:/([A-Za-z0-9_.-]+))?',
      caseSensitive: false,
    ).firstMatch(query);
    if (siteMatch != null) {
      final org = siteMatch.group(1);
      final repo = siteMatch.group(2);
      final rest = query.replaceFirst(siteMatch.group(0)!, '').trim();
      return (org: org, repo: repo, searchTerms: rest);
    }
    final repoMatch = RegExp(
      r'(?:https?://)?(?:www\.)?github\.com/([A-Za-z0-9_.-]+)/([A-Za-z0-9_.-]+)',
      caseSensitive: false,
    ).firstMatch(query);
    if (repoMatch != null) {
      final org = repoMatch.group(1);
      final repo = repoMatch.group(2)!.replaceAll(RegExp(r'\.git$'), '');
      final rest = query.replaceFirst(repoMatch.group(0)!, '').trim();
      return (org: org, repo: repo, searchTerms: rest);
    }
    return null;
  }

  /// Returns a direct URL if the entire query is basically a bare URL or domain
  /// (e.g. `blood-lang.org` or `blood.so/examples`).
  static String? extractDirectUrl(String query) {
    final trimmed = query.trim();
    if (trimmed.contains(' ')) return null;
    if (RegExp(r'^https?://\S+$', caseSensitive: false).hasMatch(trimmed)) {
      return trimmed;
    }
    if (RegExp(
      r'^[a-z0-9-]+(?:\.[a-z0-9-]+)+(?:/\S*)?$',
      caseSensitive: false,
    ).hasMatch(trimmed)) {
      return 'https://$trimmed';
    }
    return null;
  }

  /// Checks whether search hits actually match the technical/distinguishing
  /// terms of [query] (catches keyword collisions like medical "blood" results
  /// returned for `"blood programming language anomalyco"`).
  static ({bool lowRelevance, List<String> missingTerms})
  evaluateSearchRelevance(String query, List<WebSearchHit> hits) {
    if (hits.isEmpty) return (lowRelevance: true, missingTerms: const []);
    final cleaned = query
        .toLowerCase()
        .replaceAll(RegExp(r'site:\S+'), ' ')
        .replaceAll(RegExp(r'https?://\S+'), ' ')
        .replaceAll(RegExp(r'[^a-z0-9а-яё_+.-]+'), ' ');
    final tokens = <String>[];
    final seen = <String>{};
    for (final raw in cleaned.split(RegExp(r'\s+'))) {
      final tok = raw.replaceAll(RegExp(r'^[.-]+|[.-]+$'), '');
      if (tok.length < 3 || _stopWords.contains(tok)) continue;
      if (seen.add(tok)) tokens.add(tok);
    }
    if (tokens.length < 2) {
      return (lowRelevance: false, missingTerms: const []);
    }

    final haystack = hits
        .map((h) => '${h.title} ${h.url} ${h.snippet}'.toLowerCase())
        .join('\n');
    final matched = <String>[];
    final missing = <String>[];
    for (final tok in tokens) {
      if (haystack.contains(tok)) {
        matched.add(tok);
      } else {
        missing.add(tok);
      }
    }
    // If only 0-1 tokens matched out of 3+ distinct query terms (classic single
    // common-word collision like medical "blood"), mark low relevance.
    final ratio = matched.length / tokens.length;
    final lowRelevance =
        matched.isEmpty || (tokens.length >= 3 && matched.length <= 1 && ratio < 0.4);
    return (lowRelevance: lowRelevance, missingTerms: missing);
  }

  /// Formats search results consistently with source metadata, relevance
  /// warning when needed, and a `fetchWebPage` tip.
  static String formatSearchResults({
    required String query,
    required List<WebSearchHit> hits,
    required String source,
    bool cached = false,
  }) {
    final directUrl = extractDirectUrl(query);
    if (hits.isEmpty) {
      final extra = directUrl != null
          ? ' You can read it directly via fetchWebPage(url: "$directUrl").'
          : ' Try rephrasing the query or calling fetchWebPage with a direct documentation URL.';
      return 'No web search results found for "$query".$extra';
    }

    final relevance = evaluateSearchRelevance(query, hits);
    final sourceLabel = cached ? '$source, cached' : source;
    final buf = StringBuffer(
      'Web search results for "$query" (${hits.length} results, source: $sourceLabel):\n',
    );
    if (relevance.lowRelevance) {
      final missing = relevance.missingTerms.take(5).join(', ');
      buf.writeln(
        '[Warning: low-relevance search results — missing query terms ($missing). '
        'This usually indicates keyword collision or search engine fallback. '
        'Do NOT repeat similar webSearch queries; call fetchWebPage on known URLs '
        'or summarize what you already found.]',
      );
    }
    buf.writeln();
    for (var i = 0; i < hits.length; i++) {
      final h = hits[i];
      buf.writeln(
        '${i + 1}. ${h.url.isNotEmpty ? '[${h.title}](${h.url})' : h.title}',
      );
      if (h.url.isNotEmpty) buf.writeln('   URL: ${h.url}');
      if (h.snippet.isNotEmpty) buf.writeln('   ${h.snippet}');
      buf.writeln();
    }
    if (directUrl != null) {
      buf.writeln('Tip: to read the page itself, call fetchWebPage(url: "$directUrl").');
    } else if (hits.any((h) => h.url.isNotEmpty)) {
      buf.writeln(
        'Tip: call fetchWebPage(url: "...") on any relevant URL above to read its full content.',
      );
    }
    return buf.toString().trimRight();
  }

  static String _normalizeCacheKey(String query, int maxResults) {
    final norm = query.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    return '$norm::$maxResults';
  }

  static bool _looksLikeBotChallenge(String html) {
    final low = html.toLowerCase();
    return low.contains('anomaly-modal') ||
        low.contains('bots use duckduckgo') ||
        low.contains('captcha') && low.contains('duckduckgo');
  }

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

  static AgentTool webSearch({
    String name = 'webSearch',
    Dio? dioOverride,
    SearchApiConfig? searchApi,
  }) => AgentTool(
    name: name,
    description:
        'Searches the live internet for up-to-date documentation, package versions, '
        'error fixes, APIs, news, and facts. Returns titles, URLs, and snippets. '
        'To read a specific URL in full, use `fetchWebPage` or `fetchLlmsDocs` instead.',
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
      final rawMax = parseIntArg(args['maxResults'], defaultValue: 6);
      final maxResults = rawMax.clamp(1, 10);

      final apiProv = searchApi?.resolvedProvider ?? 'free';
      final cacheKey = '${_normalizeCacheKey(query, maxResults)}::$apiProv';
      final cachedEntry = _searchCache[cacheKey];
      if (cachedEntry != null &&
          DateTime.now().difference(cachedEntry.storedAt) < _cacheTtl) {
        return cachedEntry.output.replaceFirstMapped(
          RegExp(r'source: ([^)]+)\)'),
          (m) => 'source: ${m.group(1)}, cached)',
        );
      }

      final dio = dioOverride ?? _createDio();
      final hits = <WebSearchHit>[];
      final seenUrls = <String>{};
      var source = 'none';

      void addHits(Iterable<WebSearchHit> items, String candidateSource) {
        var added = 0;
        for (final item in filterHits(items, maxResults: maxResults)) {
          if (hits.length >= maxResults) break;
          final key = item.url.trim().toLowerCase();
          if (key.isNotEmpty && !seenUrls.add(key)) continue;
          hits.add(item);
          added++;
        }
        if (added > 0 && source == 'none') {
          source = candidateSource;
        }
      }

      // -1. Optional Search API (Tavily or Brave Search) — clean structured
      // documentation search with zero anti-bot rate limits or keyword spam.
      if (searchApi != null && searchApi.isConfigured) {
        final key = searchApi.apiKey.trim();
        if (apiProv == 'tavily') {
          try {
            final resp = await dio.post<dynamic>(
              'https://api.tavily.com/search',
              data: {
                'api_key': key,
                'query': query,
                'search_depth': 'basic',
                'max_results': maxResults,
                'include_answer': false,
              },
              options: Options(contentType: Headers.jsonContentType),
            );
            final data = resp.data is String
                ? jsonDecode(resp.data as String)
                : resp.data;
            final results = data is Map ? data['results'] : null;
            if (resp.statusCode == 200 && results is List) {
              addHits([
                for (final raw in results)
                  if (raw is Map)
                    WebSearchHit(
                      title: raw['title']?.toString().trim() ?? '',
                      url: raw['url']?.toString().trim() ?? '',
                      snippet: raw['content']?.toString().trim() ?? '',
                    ),
              ], 'tavily-api');
            }
          } catch (_) {}
        } else if (apiProv == 'brave') {
          try {
            final resp = await dio.get<dynamic>(
              'https://api.search.brave.com/res/v1/web/search',
              queryParameters: {
                'q': query,
                'count': maxResults,
                'safesearch': 'strict',
              },
              options: Options(
                headers: {
                  'X-Subscription-Token': key,
                  'Accept': 'application/json',
                },
              ),
            );
            final data = resp.data is String
                ? jsonDecode(resp.data as String)
                : resp.data;
            final web = data is Map ? data['web'] : null;
            final results = web is Map ? web['results'] : null;
            if (resp.statusCode == 200 && results is List) {
              addHits([
                for (final raw in results)
                  if (raw is Map)
                    WebSearchHit(
                      title: raw['title']?.toString().trim() ?? '',
                      url: raw['url']?.toString().trim() ?? '',
                      snippet: raw['description']?.toString().trim() ?? '',
                    ),
              ], 'brave-api');
            }
          } catch (_) {}
        }
      }

      // 0. Specialized GitHub REST API lookup for `site:github.com/...` or
      // explicit `github.com/owner/repo` queries (bypasses brittle HTML scraping).
      final gh = hits.isEmpty ? extractGitHubTarget(query) : null;
      if (gh != null) {
        const ghHeaders = {
          'Accept': 'application/vnd.github+json',
          'X-GitHub-Api-Version': '2022-11-28',
          'User-Agent':
              'QuantumIDE/1.9 (https://github.com/Lesorub361/quantum_ide)',
        };
        if (gh.org != null && gh.repo != null) {
          try {
            final resp = await dio.get<dynamic>(
              'https://api.github.com/repos/${gh.org}/${gh.repo}',
              options: Options(headers: ghHeaders),
            );
            final data = resp.data is String
                ? jsonDecode(resp.data as String)
                : resp.data;
            if (resp.statusCode == 200 && data is Map) {
              final fullName = data['full_name']?.toString() ?? '${gh.org}/${gh.repo}';
              final htmlUrl = data['html_url']?.toString() ??
                  'https://github.com/${gh.org}/${gh.repo}';
              final desc = data['description']?.toString() ?? '';
              final stars = data['stargazers_count'] ?? 0;
              final lang = data['language']?.toString() ?? '';
              final updated = data['pushed_at']?.toString() ?? '';
              final snippet = [
                if (desc.isNotEmpty) desc,
                'Stars: $stars',
                if (lang.isNotEmpty) 'Language: $lang',
                if (updated.isNotEmpty) 'Updated: $updated',
              ].join(' · ');
              addHits([
                WebSearchHit(
                  title: 'GitHub - $fullName',
                  url: htmlUrl,
                  snippet: snippet,
                ),
              ], 'github-api');
            }
          } catch (_) {}
        } else if (gh.org != null) {
          try {
            final q = gh.searchTerms.isNotEmpty
                ? 'org:${gh.org} ${gh.searchTerms}'
                : 'org:${gh.org}';
            final resp = await dio.get<dynamic>(
              'https://api.github.com/search/repositories',
              queryParameters: {'q': q, 'per_page': maxResults},
              options: Options(headers: ghHeaders),
            );
            final data = resp.data is String
                ? jsonDecode(resp.data as String)
                : resp.data;
            final items = data is Map ? data['items'] : null;
            if (resp.statusCode == 200 && items is List) {
              final ghHits = <WebSearchHit>[];
              for (final raw in items) {
                if (raw is! Map) continue;
                final fullName = raw['full_name']?.toString() ?? '';
                final htmlUrl = raw['html_url']?.toString() ?? '';
                final desc = raw['description']?.toString() ?? '';
                final stars = raw['stargazers_count'] ?? 0;
                if (fullName.isEmpty || htmlUrl.isEmpty) continue;
                ghHits.add(
                  WebSearchHit(
                    title: 'GitHub - $fullName',
                    url: htmlUrl,
                    snippet: desc.isNotEmpty ? '$desc (★$stars)' : '★$stars',
                  ),
                );
              }
              addHits(ghHits, 'github-api');
            }
          } catch (_) {}
        }
      }

      // 1. Primary: DuckDuckGo Lite POST with SafeSearch (`kp=1`) and Referer/Origin.
      // Respect cooldown when DDG recently returned a bot challenge (HTTP 202).
      final ddgReady =
          _ddgCooldownUntil == null ||
          DateTime.now().isAfter(_ddgCooldownUntil!);
      if (hits.isEmpty && ddgReady) {
        try {
          final resp = await dio.post<String>(
            'https://lite.duckduckgo.com/lite/',
            data: {'q': query, 'kp': '1'},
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
          final body = resp.data ?? '';
          if (resp.statusCode == 202 || _looksLikeBotChallenge(body)) {
            _ddgCooldownUntil = DateTime.now().add(_ddgCooldown);
          } else if (resp.statusCode == 200 && body.isNotEmpty) {
            addHits(
              parseDuckDuckGoLite(body, maxResults: maxResults),
              'duckduckgo-lite',
            );
          }
        } catch (_) {}
      }

      // 2. Fallback: DuckDuckGo HTML POST endpoint with SafeSearch (`kp=1`).
      final ddgStillReady =
          _ddgCooldownUntil == null ||
          DateTime.now().isAfter(_ddgCooldownUntil!);
      if (hits.isEmpty && ddgStillReady) {
        try {
          final resp = await dio.post<String>(
            'https://html.duckduckgo.com/html/',
            data: {'q': query, 'kp': '1'},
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
          final body = resp.data ?? '';
          if (resp.statusCode == 202 || _looksLikeBotChallenge(body)) {
            _ddgCooldownUntil = DateTime.now().add(_ddgCooldown);
          } else if (resp.statusCode == 200 && body.isNotEmpty) {
            addHits(
              parseDuckDuckGoHtml(body, maxResults: maxResults),
              'duckduckgo-html',
            );
          }
        } catch (_) {}
      }

      // 3. Fallback: Bing RSS search with SafeSearch (`adlt=strict`).
      if (hits.isEmpty) {
        try {
          final resp = await dio.get<String>(
            'https://www.bing.com/search',
            queryParameters: {'q': query, 'format': 'rss', 'adlt': 'strict'},
            options: Options(responseType: ResponseType.plain),
          );
          if (resp.statusCode == 200 && resp.data != null) {
            addHits(
              parseRssItems(resp.data!, maxResults: maxResults),
              'bing-rss-fallback',
            );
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
              ], 'duckduckgo-instant');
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
                    ], 'duckduckgo-instant');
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
              addHits(
                [WebSearchHit(title: title, url: url, snippet: snippet)],
                'wikipedia-fallback',
              );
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
            addHits(
              parseRssItems(resp.data!, maxResults: maxResults),
              'google-news-rss',
            );
          }
        } catch (_) {}
      }

      final output = formatSearchResults(
        query: query,
        hits: hits,
        source: source,
      );
      if (hits.isNotEmpty) {
        if (_searchCache.length >= _maxCacheEntries) {
          _searchCache.remove(_searchCache.keys.first);
        }
        _searchCache[cacheKey] = (storedAt: DateTime.now(), output: output);
      }
      return output;
    },
  );

  /// Fetches `/llms-full.txt`, `/llms.txt`, or a GitHub repository's raw
  /// `README.md` via the GitHub API for clean, LLM-ready documentation of new
  /// frameworks, SDKs, or languages.
  static AgentTool fetchLlmsDocs({
    String name = 'fetchLlmsDocs',
    Dio? dioOverride,
  }) => AgentTool(
    name: name,
    description:
        'Fetches AI-friendly documentation (`llms-full.txt`, `llms.txt`) from a '
        'docs domain OR the raw `README.md` of a GitHub repository (`owner/repo` '
        'or `https://github.com/owner/repo`). Ideal for new languages & SDKs.',
    inputSchema: const {
      'type': 'object',
      'properties': {
        'target': {
          'type': 'string',
          'description':
              'Docs domain/URL (e.g. "blood-lang.org", "https://docs.flutter.dev") '
              'or GitHub repo ("anomalyco/blood" or "https://github.com/anomalyco/blood").',
        },
        'maxChars': {
          'type': 'integer',
          'description':
              'Optional max characters to return (default 14000, max 24000).',
        },
      },
      'required': ['target'],
    },
    risk: ToolRisk.safe,
    run: (args) async {
      final raw = (args['target'] ?? args['url'] ?? '').toString().trim();
      if (raw.isEmpty) {
        return 'Error: fetchLlmsDocs requires `target` (domain, URL, or owner/repo).';
      }
      final maxChars = parseIntArg(args['maxChars'], defaultValue: 14000).clamp(
        1000,
        24000,
      );
      final dio = dioOverride ?? _createDio();

      // Case 1: GitHub repository (`owner/repo` or `https://github.com/owner/repo`)
      final ghRepo = _parseGitHubRepoShorthand(raw);
      if (ghRepo != null) {
        final readme = await _fetchGitHubReadme(
          dio,
          ghRepo.owner,
          ghRepo.repo,
          maxChars: maxChars,
        );
        if (readme != null) return readme;
      }

      // Case 2: Documentation site -> try /llms-full.txt then /llms.txt
      final normalizedUrl = raw.startsWith('http://') || raw.startsWith('https://')
          ? raw
          : 'https://$raw';
      final uri = Uri.tryParse(normalizedUrl);
      if (uri == null || uri.host.isEmpty) {
        return 'Error: invalid target "$raw" for fetchLlmsDocs.';
      }
      if (uri.host == '169.254.169.254' ||
          uri.host == 'metadata.google.internal') {
        return 'Error: Access to internal cloud metadata endpoints is blocked.';
      }

      final origin = '${uri.scheme}://${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
      for (final candidate in ['$origin/llms-full.txt', '$origin/llms.txt']) {
        try {
          final resp = await dio.get<String>(
            candidate,
            options: Options(
              responseType: ResponseType.plain,
              headers: const {'Accept': 'text/plain,text/markdown,*/*;q=0.8'},
            ),
          );
          final body = (resp.data ?? '').trim();
          final looksHtml = body.toLowerCase().startsWith('<!doctype html') ||
              body.toLowerCase().startsWith('<html');
          if (resp.statusCode == 200 && body.length >= 60 && !looksHtml) {
            final clipped = body.length > maxChars
                ? '${body.substring(0, maxChars)}\n\n… [truncated ${body.length - maxChars} chars]'
                : body;
            return '[LLMs Docs]\nURL: $candidate\n\n$clipped';
          }
        } catch (_) {}
      }

      // Fallback: fetch the page itself as readable text.
      return await fetchWebPage(dioOverride: dio).run({
        'url': normalizedUrl,
        'maxChars': maxChars,
      });
    },
  );

  static ({String owner, String repo})? _parseGitHubRepoShorthand(String raw) {
    final trimmed = raw.trim();
    final urlMatch = RegExp(
      r'^(?:https?://)?(?:www\.)?github\.com/([A-Za-z0-9_.-]+)/([A-Za-z0-9_.-]+)/?$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (urlMatch != null) {
      return (
        owner: urlMatch.group(1)!,
        repo: urlMatch.group(2)!.replaceAll(RegExp(r'\.git$'), ''),
      );
    }
    final shortMatch = RegExp(
      r'^([A-Za-z0-9_.-]+)/([A-Za-z0-9_.-]+)$',
    ).firstMatch(trimmed);
    if (shortMatch != null && !shortMatch.group(1)!.contains('.')) {
      return (owner: shortMatch.group(1)!, repo: shortMatch.group(2)!);
    }
    return null;
  }

  static Future<String?> _fetchGitHubReadme(
    Dio dio,
    String owner,
    String repo, {
    required int maxChars,
  }) async {
    try {
      final resp = await dio.get<dynamic>(
        'https://api.github.com/repos/$owner/$repo/readme',
        options: Options(
          headers: const {
            'Accept': 'application/vnd.github+json',
            'X-GitHub-Api-Version': '2022-11-28',
            'User-Agent':
                'QuantumIDE/2.9 (https://github.com/Lesorub361/quantum_ide)',
          },
        ),
      );
      final data = resp.data is String
          ? jsonDecode(resp.data as String)
          : resp.data;
      if (resp.statusCode == 200 && data is Map) {
        final rawB64 = (data['content']?.toString() ?? '').replaceAll('\n', '');
        if (rawB64.isNotEmpty) {
          final decoded = utf8.decode(base64Decode(rawB64), allowMalformed: true).trim();
          final htmlUrl = data['html_url']?.toString() ??
              'https://github.com/$owner/$repo';
          final clipped = decoded.length > maxChars
              ? '${decoded.substring(0, maxChars)}\n\n… [truncated ${decoded.length - maxChars} chars]'
              : decoded;
          return '[GitHub README: $owner/$repo]\nURL: $htmlUrl\n\n$clipped';
        }
      }
    } catch (_) {}
    return null;
  }

  static AgentTool fetchWebPage({
    String name = 'fetchWebPage',
    Dio? dioOverride,
  }) => AgentTool(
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
      final maxChars = parseIntArg(args['maxChars'], defaultValue: 12000).clamp(
        1000,
        24000,
      );

      final dio = dioOverride ?? _createDio();
      // Auto-resolve GitHub repository root URLs via the clean README API so
      // models get crisp markdown docs instead of GitHub HTML chrome.
      final ghRepo = _parseGitHubRepoShorthand(rawUrl);
      if (ghRepo != null) {
        final readme = await _fetchGitHubReadme(
          dio,
          ghRepo.owner,
          ghRepo.repo,
          maxChars: maxChars,
        );
        if (readme != null) return readme;
      }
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

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/features/agent/data/agent_engine.dart';
import 'package:quantum_ide/features/agent/data/web_agent_tools.dart';
import 'package:quantum_ide/features/agent/domain/agent_tool.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_agentic_tools.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._handler);
  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _handler(options);
}

void main() {
  tearDown(WebAgentTools.clearCache);

  group('WebAgentTools hardening', () {
    test('parseIntArg coerces strings, numbers, and falls back safely', () {
      expect(WebAgentTools.parseIntArg(8, defaultValue: 6), 8);
      expect(WebAgentTools.parseIntArg(8.9, defaultValue: 6), 8);
      expect(WebAgentTools.parseIntArg('8', defaultValue: 6), 8);
      expect(WebAgentTools.parseIntArg(' 4 ', defaultValue: 6), 4);
      expect(WebAgentTools.parseIntArg('not-a-num', defaultValue: 6), 6);
      expect(WebAgentTools.parseIntArg(null, defaultValue: 6), 6);
    });

    test('blocks adult domains and subdomains in filterHits', () {
      final hits = WebAgentTools.filterHits([
        const WebSearchHit(
          title: 'Adult',
          url: 'https://es.pornhub.com/video/1',
          snippet: 'blocked',
        ),
        const WebSearchHit(
          title: 'Adult 2',
          url: 'https://www.xvideos.com/test',
          snippet: 'blocked',
        ),
        const WebSearchHit(
          title: 'Blood Lang',
          url: 'https://blood-lang.org/',
          snippet: 'fast systems language',
        ),
        const WebSearchHit(
          title: 'Duplicate',
          url: 'https://blood-lang.org/',
          snippet: 'dup',
        ),
      ]);
      expect(hits.map((h) => h.url).toList(), ['https://blood-lang.org/']);
    });

    test('extractGitHubTarget parses site: and bare github.com repo queries', () {
      final t1 = WebAgentTools.extractGitHubTarget('site:github.com/anomalyco blood');
      expect(t1?.org, 'anomalyco');
      expect(t1?.repo, isNull);
      expect(t1?.searchTerms, 'blood');

      final t2 = WebAgentTools.extractGitHubTarget('github.com/anomalyco/blood');
      expect(t2?.org, 'anomalyco');
      expect(t2?.repo, 'blood');
    });

    test('evaluateSearchRelevance flags medical collision for tech queries', () {
      const medicalHits = [
        WebSearchHit(
          title: 'Blood - Wikipedia',
          url: 'https://en.wikipedia.org/wiki/Blood',
          snippet: 'White blood cells fight infections and platelets clot blood.',
        ),
        WebSearchHit(
          title: 'Blood Basics - Hematology.org',
          url: 'https://www.hematology.org/education/patients/blood-basics',
          snippet: 'Plasma and red blood cells circulate in vessels.',
        ),
      ];
      final res = WebAgentTools.evaluateSearchRelevance(
        'blood programming language anomalyco opencode',
        medicalHits,
      );
      expect(res.lowRelevance, isTrue);
      expect(res.missingTerms, containsAll(['programming', 'anomalyco']));

      const realHits = [
        WebSearchHit(
          title: 'GitHub - anomalyco/blood',
          url: 'https://github.com/anomalyco/blood',
          snippet: 'Blood programming language from Anomaly (OpenCode).',
        ),
      ];
      final good = WebAgentTools.evaluateSearchRelevance(
        'blood programming language anomalyco opencode',
        realHits,
      );
      expect(good.lowRelevance, isFalse);
    });

    test('webSearch accepts string maxResults, uses SafeSearch, caches, and routes GitHub API', () async {
      final requestedUris = <Uri>[];
      final dio = Dio();
      dio.httpClientAdapter = _StubAdapter((opts) async {
        requestedUris.add(opts.uri);
        if (opts.uri.host == 'api.github.com') {
          return ResponseBody.fromString(
            jsonEncode({
              'full_name': 'anomalyco/blood',
              'html_url': 'https://github.com/anomalyco/blood',
              'description': 'A fast language',
              'stargazers_count': 42,
              'language': 'Blood',
            }),
            200,
            headers: {Headers.contentTypeHeader: ['application/json']},
          );
        }
        if (opts.uri.host == 'lite.duckduckgo.com') {
          expect(opts.data, isA<Map>());
          expect((opts.data as Map)['kp'], '1');
          return ResponseBody.fromString('bots use duckduckgo', 202);
        }
        if (opts.uri.host == 'www.bing.com') {
          expect(opts.uri.queryParameters['adlt'], 'strict');
          return ResponseBody.fromString(
            '<rss><channel>'
            '<item><title>Bad</title><link>https://www.pornhub.com/x</link><description>no</description></item>'
            '<item><title>Blood Lang</title><link>https://blood-lang.org/</link><description>Fast language</description></item>'
            '</channel></rss>',
            200,
            headers: {Headers.contentTypeHeader: ['application/xml']},
          );
        }
        return ResponseBody.fromString('', 404);
      });

      final tool = WebAgentTools.webSearch(dioOverride: dio);

      // 1) GitHub repo query routes straight to GitHub REST API.
      final ghOut = await tool.run({'query': 'github.com/anomalyco/blood', 'maxResults': '4'});
      expect(ghOut, contains('anomalyco/blood'));
      expect(ghOut, contains('source: github-api'));
      expect(ghOut, contains('fetchWebPage'));

      // 2) Normal query hits DDG 202 -> cooldown -> Bing RSS with adlt=strict & blocks Pornhub.
      final out1 = await tool.run({'query': 'blood-lang fast', 'maxResults': '3'});
      expect(out1, contains('https://blood-lang.org/'));
      expect(out1, isNot(contains('pornhub')));
      expect(out1, contains('source: bing-rss-fallback'));

      // 3) Repeat query serves from cache with zero new HTTP requests.
      final countBeforeCache = requestedUris.length;
      final out2 = await tool.run({'query': 'blood-lang fast', 'maxResults': '3'});
      expect(out2, contains('cached'));
      expect(requestedUris.length, countBeforeCache);
    });
  });

  group('AppToolAdapter.isExploratory', () {
    test('treats webSearch, fetchWebPage, and docsLookup as exploratory', () {
      for (final name in ['webSearch', 'web_search', 'fetchWebPage', 'docsLookup']) {
        final adapter = AppToolAdapter(
          AgentTool(
            name: name,
            description: name,
            inputSchema: const {'type': 'object', 'properties': {}},
            risk: ToolRisk.safe,
            run: (_) async => '',
          ),
        );
        expect(adapter.isExploratory(const {}), isTrue, reason: name);
      }
    });
  });

  group('RoxumAgenticTools.resolveDiagnosticProjectRoot', () {
    test('finds nested Flutter pubspec.yaml inside a Rust root workspace', () async {
      final tmp = await Directory.systemTemp.createTemp('qide_diag_root_');
      try {
        await File(p.join(tmp.path, 'Cargo.toml')).writeAsString('[package]\nname="root"\n');
        final flutterDir = Directory(p.join(tmp.path, 'browser_app', 'lib'));
        await flutterDir.create(recursive: true);
        await File(p.join(tmp.path, 'browser_app', 'pubspec.yaml')).writeAsString('name: browser_app\n');
        final target = File(p.join(flutterDir.path, 'main.dart'));
        await target.writeAsString('void main() {}');

        final resolved = await RoxumAgenticTools.resolveDiagnosticProjectRoot(
          target.path,
          tmp.path,
        );
        expect(p.normalize(resolved), p.normalize(p.join(tmp.path, 'browser_app')));
      } finally {
        await tmp.delete(recursive: true);
      }
    });
  });
}

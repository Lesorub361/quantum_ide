import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_ide/features/agent/data/web_agent_tools.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_modern_cards.dart';

void main() {
  group('WebAgentTools parsers', () {
    test('unwrapDuckDuckGoUrl decodes uddg redirect links', () {
      const wrapped =
          '//duckduckgo.com/l/?uddg=https%3A%2F%2Fdocs.flutter.dev%2Frelease%2Fwhats-new&rut=abc';
      expect(
        WebAgentTools.unwrapDuckDuckGoUrl(wrapped),
        'https://docs.flutter.dev/release/whats-new',
      );
      expect(
        WebAgentTools.unwrapDuckDuckGoUrl('https://pub.dev/packages/dio'),
        'https://pub.dev/packages/dio',
      );
    });

    test('parseDuckDuckGoHtml extracts titles, real URLs, and decoded snippets', () {
      const html = '''
      <div class="result">
        <a class="result__a" href="//duckduckgo.com/l/?uddg=https%3A%2F%2Fpub.dev%2Fpackages%2Fflutter_riverpod">flutter_riverpod &amp; docs</a>
        <a class="result__snippet">Reactive caching &amp; data-binding framework &#39;v3&#39;.</a>
      </div>
      <div class="result">
        <a class="result__a" href="https://docs.flutter.dev/get-started">Flutter Docs</a>
        <div class="result__snippet">Build apps for any screen.</div>
      </div>
      ''';
      final hits = WebAgentTools.parseDuckDuckGoHtml(html, maxResults: 5);
      expect(hits, hasLength(2));
      expect(hits[0].title, 'flutter_riverpod & docs');
      expect(hits[0].url, 'https://pub.dev/packages/flutter_riverpod');
      expect(hits[0].host, 'pub.dev');
      expect(hits[0].snippet, "Reactive caching & data-binding framework 'v3'.");
      expect(hits[1].host, 'docs.flutter.dev');
    });

    test('parseDuckDuckGoLite handles href-before-class and single-quoted attributes', () {
      const liteHtml = '''
      <tr>
        <td>
          <a rel="nofollow" href="https://pub.dev/packages/flutter_riverpod" class='result-link'>flutter_riverpod | Flutter package - Pub</a>
        </td>
      </tr>
      <tr>
        <td>&nbsp;</td>
        <td class='result-snippet'>
          A reactive caching and data-binding framework. <b>Riverpod</b> makes async easy.
        </td>
      </tr>
      ''';
      final hits = WebAgentTools.parseDuckDuckGoLite(liteHtml, maxResults: 5);
      expect(hits, hasLength(1));
      expect(hits.first.title, 'flutter_riverpod | Flutter package - Pub');
      expect(hits.first.url, 'https://pub.dev/packages/flutter_riverpod');
      expect(hits.first.host, 'pub.dev');
      expect(
        hits.first.snippet,
        'A reactive caching and data-binding framework. Riverpod makes async easy.',
      );
    });

    test('htmlToReadableText strips scripts/styles and preserves headings & list items', () {
      const html = '''
      <html><head><title>Test</title><style>body{color:red;}</style></head>
      <body>
        <script>console.log("noise");</script>
        <h1>QuantumIDE Guide</h1>
        <p>Hello &amp; welcome&#33;</p>
        <ul><li>First item</li><li>Second item</li></ul>
      </body></html>
      ''';
      final text = WebAgentTools.htmlToReadableText(html);
      expect(text, isNot(contains('console.log')));
      expect(text, isNot(contains('color:red')));
      expect(text, contains('## QuantumIDE Guide'));
      expect(text, contains('Hello & welcome!'));
      expect(text, contains('- First item'));
      expect(text, contains('- Second item'));
    });

    test('htmlToReadableText extracts <main> and strips <nav> language sidebars', () {
      final prose = List.filled(10, '2026 is a common year starting on Thursday.').join(' ');
      final html = '''
      <html><body>
        <header><nav>Jump to content Main menu 175 languages Afrikaans</nav></header>
        <main>
          <nav>Table of contents</nav>
          <h1>2026</h1>
          <p>$prose</p>
        </main>
        <footer>Privacy policy</footer>
      </body></html>
      ''';
      final text = WebAgentTools.htmlToReadableText(html);
      expect(text, isNot(contains('Jump to content')));
      expect(text, isNot(contains('175 languages')));
      expect(text, isNot(contains('Table of contents')));
      expect(text, isNot(contains('Privacy policy')));
      expect(text, contains('## 2026'));
      expect(text, contains('common year starting on Thursday'));
    });

    test('parseRssItems parses Bing and Google News RSS items cleanly', () {
      const rss = '''
      <?xml version="1.0" encoding="utf-8"?>
      <rss version="2.0"><channel>
        <item>
          <title>Flutter 3.50 Release</title>
          <link>https://docs.flutter.dev/release</link>
          <description>Latest Flutter release notes &amp; updates.</description>
          <pubDate>Fri, 11 Dec 2026 07:12:00 GMT</pubDate>
        </item>
      </channel></rss>
      ''';
      final hits = WebAgentTools.parseRssItems(rss, maxResults: 5);
      expect(hits, hasLength(1));
      expect(hits.first.title, 'Flutter 3.50 Release');
      expect(hits.first.url, 'https://docs.flutter.dev/release');
      expect(hits.first.host, 'docs.flutter.dev');
      expect(hits.first.snippet, contains('Latest Flutter release notes & updates.'));
    });

    test('extractSourceUrls deduplicates by host and trims trailing punctuation', () {
      const output = '''
      1. [Flutter](https://docs.flutter.dev/release).
      2. [Flutter 2](https://www.docs.flutter.dev/get-started)
      3. [Pub](https://pub.dev/packages/dio),
      ''';
      final urls = WebAgentTools.extractSourceUrls(output);
      expect(urls, [
        'https://docs.flutter.dev/release',
        'https://pub.dev/packages/dio',
      ]);
    });
  });

  group('MCP & Web tool classification helpers', () {
    test('identifies MCP and Web calls accurately', () {
      expect(isMcpServerCall('mcp__preset_context7__query-docs'), isTrue);
      expect(isMcpServerCall('readFile'), isFalse);
      expect(isWebToolName('webSearch'), isTrue);
      expect(isWebToolName('web_search'), isTrue);
      expect(isWebToolName('fetchWebPage'), isTrue);
      expect(isWebToolName('grepInFiles'), isFalse);
    });

    test('parseMcpToolCall resolves DB display names and preset fallbacks', () {
      final preset = parseMcpToolCall('mcp__preset_dart_flutter_mcp__analyze_files');
      expect(preset.serverLabel, 'Dart/Flutter');
      expect(preset.toolName, 'analyze_files');

      final custom = parseMcpToolCall(
        'mcp__srv_42__search_issues',
        serverNamesById: const {'srv_42': 'My GitHub MCP'},
      );
      expect(custom.serverLabel, 'My GitHub MCP');
      expect(custom.toolName, 'search_issues');
    });
  });
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_core_ffi/quantum_core_ffi.dart';
import 'package:quantum_ide/core/theme/bundled_fonts.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

void _copyWithFeedback(BuildContext context, String text) {
  Clipboard.setData(ClipboardData(text: text));
  final l10n = AppLocalizations.of(context)!;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(l10n.devtoolsCopied),
      duration: const Duration(seconds: 1),
    ),
  );
}

class DevToolsPage extends StatefulWidget {
  const DevToolsPage({super.key});

  @override
  State<DevToolsPage> createState() => _DevToolsPageState();
}

class _DevToolsPageState extends State<DevToolsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: cs.surface,
        elevation: 0,
        title: Row(
          children: [
            Icon(LucideIcons.wrench, color: cs.primary, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'DevTools',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: cs.onSurface,
                ),
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: cs.primary,
          indicatorWeight: 2,
          labelColor: cs.primary,
          unselectedLabelColor: cs.onSurfaceVariant,
          labelStyle: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          labelPadding: const EdgeInsets.symmetric(horizontal: 10),
          tabs: const [
            Tab(height: 36, text: 'Regex'),
            Tab(height: 36, text: 'JSON'),
            Tab(height: 36, text: 'JWT'),
            Tab(height: 36, text: 'Base64 & Hash'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _RegexTesterView(),
          _JsonFormatterView(),
          _JwtDecoderView(),
          _Base64HashView(),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 1. REGEX TESTER
// ─────────────────────────────────────────────────────────────────────────────
class _RegexTesterView extends StatefulWidget {
  const _RegexTesterView();

  @override
  State<_RegexTesterView> createState() => _RegexTesterViewState();
}

class _RegexTesterViewState extends State<_RegexTesterView> {
  final _patternController = TextEditingController(
    text: r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}',
  );
  final _testController = TextEditingController(
    text:
        'Hello admin@quantum.ide, contact dev@google.com or support@company.org',
  );
  bool _caseInsensitive = true;
  bool _multiLine = false;
  bool _dotAll = false;
  List<RegExpMatch> _matches = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _patternController.addListener(_evaluate);
    _testController.addListener(_evaluate);
    _evaluate();
  }

  @override
  void dispose() {
    _patternController.dispose();
    _testController.dispose();
    super.dispose();
  }

  void _evaluate() {
    final pattern = _patternController.text;
    final text = _testController.text;
    if (pattern.isEmpty) {
      setState(() {
        _matches = [];
        _error = null;
      });
      return;
    }

    try {
      final regExp = RegExp(
        pattern,
        caseSensitive: !_caseInsensitive,
        multiLine: _multiLine,
        dotAll: _dotAll,
      );
      final found = regExp.allMatches(text).toList();
      setState(() {
        _matches = found;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _matches = [];
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final mono = resolveBundledMonoFont('Fira Code');
    final l10n = AppLocalizations.of(context)!;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _error != null ? cs.error : cs.outlineVariant,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.scrRegularExpression469415,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _patternController,
                style: TextStyle(
                  fontFamily: mono,
                  color: cs.primary,
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  prefixText: '/',
                  suffixText: '/g',
                  prefixStyle: TextStyle(color: cs.onSurfaceVariant),
                  suffixStyle: TextStyle(color: cs.onSurfaceVariant),
                  border: InputBorder.none,
                  hintText: l10n.scrEnterRegexPattern4f16a7,
                  hintStyle: TextStyle(
                    color: cs.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  style: TextStyle(color: cs.error, fontSize: 11),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            FilterChip(
              label: Text(l10n.scrICaseInsensitive618b07),
              selected: _caseInsensitive,
              onSelected: (v) {
                setState(() => _caseInsensitive = v);
                _evaluate();
              },
              backgroundColor: cs.surfaceContainerLow,
              selectedColor: cs.primary.withValues(alpha: 0.18),
              labelStyle: TextStyle(
                color: _caseInsensitive ? cs.primary : cs.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
            FilterChip(
              label: Text(l10n.scrMMultiLine4c31cd),
              selected: _multiLine,
              onSelected: (v) {
                setState(() => _multiLine = v);
                _evaluate();
              },
              backgroundColor: cs.surfaceContainerLow,
              selectedColor: cs.primary.withValues(alpha: 0.18),
              labelStyle: TextStyle(
                color: _multiLine ? cs.primary : cs.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
            FilterChip(
              label: Text(l10n.scrSDotAll6c8dc6),
              selected: _dotAll,
              onSelected: (v) {
                setState(() => _dotAll = v);
                _evaluate();
              },
              backgroundColor: cs.surfaceContainerLow,
              selectedColor: cs.primary.withValues(alpha: 0.18),
              labelStyle: TextStyle(
                color: _dotAll ? cs.primary : cs.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.scrTestStringa5103f,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _matches.isNotEmpty
                          ? const Color(0xFF10B981).withValues(alpha: 0.2)
                          : cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      l10n.devtoolsMatchesCount(_matches.length),
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: _matches.isNotEmpty
                            ? const Color(0xFF10B981)
                            : cs.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _testController,
                maxLines: 4,
                style: TextStyle(
                  fontFamily: mono,
                  color: cs.onSurface,
                  fontSize: 12,
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: l10n.scrEnterTestStringcc7e1a,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_matches.isNotEmpty) ...[
          Text(
            l10n.devtoolsMatchesFound,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          ..._matches.asMap().entries.map((entry) {
            final idx = entry.key;
            final m = entry.value;
            final matchStr = _testController.text.substring(m.start, m.end);
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: cs.primary.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '#${idx + 1}',
                      style: TextStyle(
                        color: cs.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      matchStr,
                      style: TextStyle(
                        fontFamily: mono,
                        color: cs.onSurface,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      LucideIcons.copy,
                      size: 14,
                      color: cs.onSurfaceVariant,
                    ),
                    onPressed: () => _copyWithFeedback(context, matchStr),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. JSON / FORMATTER
// ─────────────────────────────────────────────────────────────────────────────
class _JsonFormatterView extends StatefulWidget {
  const _JsonFormatterView();

  @override
  State<_JsonFormatterView> createState() => _JsonFormatterViewState();
}

class _JsonFormatterViewState extends State<_JsonFormatterView> {
  final _controller = TextEditingController(
    text:
        '{"name":"QuantumIDE","version":"1.6.0","features":["conduit_terminal","code_forge","roxum_ai"],"config":{"theme":"catppuccin","port":8080}}',
  );
  String? _status;
  bool _isSuccess = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _transformJson(String Function(Object?) encoder, String successMsg) {
    final l10n = AppLocalizations.of(context)!;
    try {
      final obj = json.decode(_controller.text);
      setState(() {
        _controller.text = encoder(obj);
        _status = successMsg;
        _isSuccess = true;
      });
    } catch (e) {
      setState(() {
        _status = l10n.devtoolsJsonSyntaxError('$e');
        _isSuccess = false;
      });
    }
  }

  void _formatJson() => _transformJson(
    const JsonEncoder.withIndent('  ').convert,
    AppLocalizations.of(context)!.devtoolsJsonFormatted,
  );

  void _minifyJson() => _transformJson(
    json.encode,
    AppLocalizations.of(context)!.devtoolsJsonMinified,
  );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final mono = resolveBundledMonoFont('Fira Code');

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              FilledButton.icon(
                onPressed: _formatJson,
                icon: const Icon(LucideIcons.code, size: 14),
                label: const Text('Prettify'),
                style: FilledButton.styleFrom(
                  backgroundColor: cs.primary,
                  foregroundColor: cs.onPrimary,
                  textStyle: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _minifyJson,
                icon: const Icon(LucideIcons.minimize_2, size: 14),
                label: const Text('Minify'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: cs.onSurface,
                  side: BorderSide(color: cs.outlineVariant),
                  textStyle: GoogleFonts.inter(fontSize: 12),
                ),
              ),
              const Spacer(),
              IconButton(
                icon: Icon(
                  LucideIcons.copy,
                  size: 18,
                  color: cs.onSurfaceVariant,
                ),
                onPressed: () => _copyWithFeedback(context, _controller.text),
              ),
              IconButton(
                icon: Icon(
                  LucideIcons.trash_2,
                  size: 18,
                  color: cs.onSurfaceVariant,
                ),
                onPressed: () => setState(() => _controller.clear()),
              ),
            ],
          ),
          if (_status != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _isSuccess
                    ? const Color(0xFF10B981).withValues(alpha: 0.15)
                    : cs.error.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _status!,
                style: TextStyle(
                  color: _isSuccess ? const Color(0xFF10B981) : cs.error,
                  fontSize: 12,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: TextField(
                controller: _controller,
                maxLines: null,
                expands: true,
                style: TextStyle(
                  fontFamily: mono,
                  color: cs.primary,
                  fontSize: 12,
                ),
                decoration: const InputDecoration(border: InputBorder.none),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. JWT DECODER
// ─────────────────────────────────────────────────────────────────────────────
class _JwtDecoderView extends StatefulWidget {
  const _JwtDecoderView();

  @override
  State<_JwtDecoderView> createState() => _JwtDecoderViewState();
}

class _JwtDecoderViewState extends State<_JwtDecoderView> {
  final _jwtController = TextEditingController();
  Map<String, dynamic>? _header;
  Map<String, dynamic>? _payload;
  String? _error;
  DateTime? _expiresAt;
  bool _isExpired = false;

  @override
  void dispose() {
    _jwtController.dispose();
    super.dispose();
  }

  void _decodeJwt(String token) {
    final l10n = AppLocalizations.of(context)!;
    final parts = token.trim().split('.');
    if (parts.length != 3) {
      setState(() {
        _header = null;
        _payload = null;
        _error = l10n.devtoolsJwtInvalidFormat;
      });
      return;
    }

    try {
      String normalizeBase64(String str) {
        var output = str.replaceAll('-', '+').replaceAll('_', '/');
        switch (output.length % 4) {
          case 0:
            break;
          case 2:
            output += '==';
            break;
          case 3:
            output += '=';
            break;
          default:
            throw Exception('Illegal base64url string');
        }
        return output;
      }

      final headerStr = utf8.decode(base64Decode(normalizeBase64(parts[0])));
      final payloadStr = utf8.decode(base64Decode(normalizeBase64(parts[1])));

      final h = json.decode(headerStr) as Map<String, dynamic>;
      final p = json.decode(payloadStr) as Map<String, dynamic>;

      DateTime? expDate;
      bool expired = false;
      if (p.containsKey('exp') && p['exp'] is int) {
        expDate = DateTime.fromMillisecondsSinceEpoch((p['exp'] as int) * 1000);
        expired = expDate.isBefore(DateTime.now());
      }

      setState(() {
        _header = h;
        _payload = p;
        _expiresAt = expDate;
        _isExpired = expired;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _header = null;
        _payload = null;
        _error = l10n.devtoolsJwtDecodeError('$e');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final mono = resolveBundledMonoFont('Fira Code');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.devtoolsJwtPasteHint,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _jwtController,
                maxLines: 3,
                style: TextStyle(
                  fontFamily: mono,
                  color: cs.onSurface,
                  fontSize: 11,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  hintText: 'eyJh...',
                ),
                onChanged: _decodeJwt,
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: TextStyle(color: cs.error, fontSize: 12)),
        ],
        if (_expiresAt != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _isExpired
                  ? cs.error.withValues(alpha: 0.15)
                  : const Color(0xFF10B981).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  _isExpired
                      ? LucideIcons.circle_alert
                      : LucideIcons.circle_check,
                  size: 16,
                  color: _isExpired ? cs.error : const Color(0xFF10B981),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _isExpired
                        ? l10n.devtoolsJwtExpired('$_expiresAt')
                        : l10n.devtoolsJwtActiveUntil('$_expiresAt'),
                    style: TextStyle(
                      color: _isExpired ? cs.error : const Color(0xFF10B981),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (_header != null) ...[
          const SizedBox(height: 16),
          Text(
            'Header',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: cs.secondary,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Text(
              const JsonEncoder.withIndent('  ').convert(_header),
              style: TextStyle(
                fontFamily: mono,
                color: cs.secondary,
                fontSize: 12,
              ),
            ),
          ),
        ],
        if (_payload != null) ...[
          const SizedBox(height: 16),
          Text(
            'Payload',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: cs.primary,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Text(
              const JsonEncoder.withIndent('  ').convert(_payload),
              style: TextStyle(
                fontFamily: mono,
                color: cs.primary,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. BASE64 & HASH
// ─────────────────────────────────────────────────────────────────────────────
class _Base64HashView extends StatefulWidget {
  const _Base64HashView();

  @override
  State<_Base64HashView> createState() => _Base64HashViewState();
}

class _Base64HashViewState extends State<_Base64HashView> {
  final _inputController = TextEditingController(
    text: 'QuantumIDE Next-Gen Mobile IDE',
  );
  String _base64Encoded = '';
  String _md5Hash = '';
  String _sha1Hash = '';
  String _sha256Hash = '';

  @override
  void initState() {
    super.initState();
    _inputController.addListener(_recalculate);
    _recalculate();
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _recalculate() {
    final text = _inputController.text;
    final bytes = utf8.encode(text);
    final hashed = QuantumCoreBridge.instance.hashTextSync(text);
    setState(() {
      _base64Encoded = base64Encode(bytes);
      _md5Hash = hashed?.md5 ?? '(native Rust engine required)';
      _sha1Hash = hashed?.sha1 ?? '(native Rust engine required)';
      _sha256Hash = hashed?.sha256 ?? '(native Rust engine required)';
    });
  }

  Widget _hashCard(String title, String value, Color color) {
    final cs = Theme.of(context).colorScheme;
    final mono = resolveBundledMonoFont('Fira Code');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              IconButton(
                icon: Icon(
                  LucideIcons.copy,
                  size: 14,
                  color: cs.onSurfaceVariant,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => _copyWithFeedback(context, value),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SelectableText(
            value,
            style: TextStyle(
              fontFamily: mono,
              fontSize: 11,
              color: cs.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final mono = resolveBundledMonoFont('Fira Code');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.devtoolsSourceText,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _inputController,
                maxLines: 3,
                style: TextStyle(
                  fontFamily: mono,
                  color: cs.onSurface,
                  fontSize: 12,
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: l10n.scrEnterTextf211cc,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _hashCard('Base64 Encoded', _base64Encoded, cs.primary),
        _hashCard('MD5 Hash', _md5Hash, const Color(0xFFF59E0B)),
        _hashCard('SHA-1 Hash', _sha1Hash, cs.secondary),
        _hashCard('SHA-256 Hash', _sha256Hash, const Color(0xFF10B981)),
      ],
    );
  }
}

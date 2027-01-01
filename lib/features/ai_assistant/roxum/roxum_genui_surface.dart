import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

/// Trusted GenUI / A2UI-style interactive surface payload rendered directly
/// inside the Roxum chat timeline from structured JSON emitted by `askUser`
/// or `renderInteractiveUi`.
class RoxumGenUiPayload {
  const RoxumGenUiPayload({
    required this.kind,
    required this.title,
    this.subtitle,
    this.surfaceId,
    this.data = const {},
  });

  /// `choice` (`askUser`), `form`, `checklist`, `metrics`, or `actions`.
  final String kind;
  final String title;
  final String? subtitle;
  final String? surfaceId;
  final Map<String, dynamic> data;

  static final RegExp _markerStartRe = RegExp(
    r'\[(GENUI_SURFACE|ASK_USER_CARD):',
  );

  /// Finds balanced `[GENUI_SURFACE:{...}]` / `[ASK_USER_CARD:{...}]` markers,
  /// safely handling nested JSON objects, arrays (like `[{"a":1}]`), and
  /// quoted braces/brackets inside string literals.
  static Iterable<({int start, int end, String tag, String json})> _findMarkers(
    String raw,
  ) sync* {
    var searchFrom = 0;
    while (searchFrom < raw.length) {
      final match = _markerStartRe.firstMatch(raw.substring(searchFrom));
      if (match == null) break;
      final absStart = searchFrom + match.start;
      final jsonStart = searchFrom + match.end;
      if (jsonStart >= raw.length || raw[jsonStart] != '{') {
        searchFrom = jsonStart;
        continue;
      }
      var depth = 0;
      var inString = false;
      var escaped = false;
      var endBrace = -1;
      for (var i = jsonStart; i < raw.length; i++) {
        final ch = raw[i];
        if (inString) {
          if (escaped) {
            escaped = false;
          } else if (ch == r'\') {
            escaped = true;
          } else if (ch == '"') {
            inString = false;
          }
          continue;
        }
        if (ch == '"') {
          inString = true;
        } else if (ch == '{') {
          depth++;
        } else if (ch == '}') {
          depth--;
          if (depth == 0) {
            endBrace = i;
            break;
          }
        }
      }
      if (endBrace == -1 ||
          endBrace + 1 >= raw.length ||
          raw[endBrace + 1] != ']') {
        searchFrom = jsonStart + 1;
        continue;
      }
      yield (
        start: absStart,
        end: endBrace + 2,
        tag: match.group(1)!,
        json: raw.substring(jsonStart, endBrace + 1),
      );
      searchFrom = endBrace + 2;
    }
  }

  static List<RoxumGenUiPayload> extractFromText(String raw) {
    final out = <RoxumGenUiPayload>[];
    for (final m in _findMarkers(raw)) {
      try {
        final decoded = jsonDecode(m.json);
        if (decoded is! Map) continue;
        final map = Map<String, dynamic>.from(decoded);
        out.add(
          RoxumGenUiPayload(
            kind: m.tag == 'ASK_USER_CARD'
                ? 'choice'
                : (map['kind']?.toString() ?? 'actions'),
            title: map['title']?.toString() ??
                map['question']?.toString() ??
                'Interactive Action',
            subtitle: map['subtitle']?.toString() ?? map['description']?.toString(),
            surfaceId: map['surfaceId']?.toString(),
            data: map,
          ),
        );
      } catch (_) {}
    }
    return out;
  }

  static String stripMarkers(String raw) {
    final markers = _findMarkers(raw).toList();
    if (markers.isEmpty) return raw.trim();
    final buf = StringBuffer();
    var cursor = 0;
    for (final m in markers) {
      buf.write(raw.substring(cursor, m.start));
      cursor = m.end;
    }
    buf.write(raw.substring(cursor));
    return buf.toString().trim();
  }
}

/// Interactive Material 3 / Glass GenUI widget catalog renderer for Roxum chat.
///
/// The agent can only compose from this strictly vetted set of native Flutter
/// controls; user selections/submissions are posted back into the chat loop
/// via [onSubmitResponse].
class RoxumGenUiSurface extends StatefulWidget {
  const RoxumGenUiSurface({
    super.key,
    required this.payload,
    required this.onSubmitResponse,
  });

  final RoxumGenUiPayload payload;
  final ValueChanged<String> onSubmitResponse;

  @override
  State<RoxumGenUiSurface> createState() => _RoxumGenUiSurfaceState();
}

class _RoxumGenUiSurfaceState extends State<RoxumGenUiSurface> {
  final Set<String> _selectedOptions = {};
  final Map<String, TextEditingController> _formControllers = {};
  final Set<int> _checkedIndices = {};
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _initStateForPayload();
  }

  void _initStateForPayload() {
    if (widget.payload.kind == 'form') {
      final fields = widget.payload.data['fields'] as List? ?? const [];
      for (final f in fields) {
        if (f is Map) {
          final key = f['key']?.toString() ?? f['label']?.toString() ?? '';
          if (key.isEmpty) continue;
          _formControllers[key] = TextEditingController(
            text: f['defaultValue']?.toString() ?? '',
          );
        }
      }
    } else if (widget.payload.kind == 'checklist') {
      final items = widget.payload.data['items'] as List? ?? const [];
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        if (item is Map && item['checked'] != false) {
          _checkedIndices.add(i);
        }
      }
    }
  }

  @override
  void dispose() {
    for (final c in _formControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit(String text) {
    if (_submitted) return;
    setState(() => _submitted = true);
    widget.onSubmitResponse(text);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      margin: const .symmetric(vertical: 6),
      padding: const .all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh.withValues(alpha: 0.72),
        borderRadius: .circular(14),
        border: Border.all(color: cs.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        spacing: 10,
        children: [
          Row(
            spacing: 8,
            children: [
              Icon(LucideIcons.sparkles, size: 16, color: cs.primary),
              Expanded(
                child: Text(
                  widget.payload.title,
                  style: tt.titleSmall?.copyWith(fontWeight: .w600),
                ),
              ),
              if (_submitted)
                Chip(
                  label: const Text('Отправлено'),
                  labelStyle: tt.labelSmall,
                  visualDensity: .compact,
                ),
            ],
          ),
          if (widget.payload.subtitle != null &&
              widget.payload.subtitle!.isNotEmpty)
            Text(
              widget.payload.subtitle!,
              style: tt.bodySmall?.copyWith(
                color: cs.onSurface.withValues(alpha: 0.72),
              ),
            ),
          switch (widget.payload.kind) {
            'choice' => _buildChoiceBody(cs),
            'form' => _buildFormBody(cs),
            'checklist' => _buildChecklistBody(cs),
            'metrics' => _buildMetricsBody(cs, tt),
            _ => _buildActionsBody(cs),
          },
        ],
      ),
    );
  }

  Widget _buildChoiceBody(ColorScheme cs) {
    final rawOptions = widget.payload.data['options'] as List? ?? const [];
    final multiSelect = widget.payload.data['multiSelect'] == true;
    final options = [for (final o in rawOptions) o.toString()];

    return Column(
      crossAxisAlignment: .start,
      spacing: 8,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final opt in options)
              ChoiceChip(
                label: Text(opt),
                selected: _selectedOptions.contains(opt),
                onSelected: _submitted
                    ? null
                    : (sel) {
                        if (!multiSelect) {
                          setState(() {
                            _selectedOptions
                              ..clear()
                              ..add(opt);
                          });
                          _submit(opt);
                        } else {
                          setState(() {
                            if (sel) {
                              _selectedOptions.add(opt);
                            } else {
                              _selectedOptions.remove(opt);
                            }
                          });
                        }
                      },
              ),
          ],
        ),
        if (multiSelect && !_submitted)
          Align(
            alignment: .centerRight,
            child: FilledButton.icon(
              onPressed: _selectedOptions.isEmpty
                  ? null
                  : () => _submit('Выбрано: ${_selectedOptions.join(', ')}'),
              icon: const Icon(LucideIcons.check, size: 14),
              label: const Text('Подтвердить выбор'),
            ),
          ),
      ],
    );
  }

  Widget _buildFormBody(ColorScheme cs) {
    final fields = widget.payload.data['fields'] as List? ?? const [];
    final submitLabel =
        widget.payload.data['submitLabel']?.toString() ?? 'Применить';

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        for (final f in fields)
          if (f is Map)
            () {
              final key = f['key']?.toString() ?? f['label']?.toString() ?? '';
              final label = f['label']?.toString() ?? key;
              final ctrl = _formControllers[key];
              if (ctrl == null) return const SizedBox.shrink();
              return TextField(
                controller: ctrl,
                enabled: !_submitted,
                obscureText: f['secret'] == true,
                decoration: InputDecoration(
                  labelText: label,
                  hintText: f['placeholder']?.toString(),
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
              );
            }(),
        if (!_submitted)
          Align(
            alignment: .centerRight,
            child: FilledButton.icon(
              onPressed: () {
                final values = {
                  for (final e in _formControllers.entries)
                    e.key: e.value.text.trim(),
                };
                _submit('Форма "${widget.payload.title}": ${jsonEncode(values)}');
              },
              icon: const Icon(LucideIcons.send, size: 14),
              label: Text(submitLabel),
            ),
          ),
      ],
    );
  }

  Widget _buildChecklistBody(ColorScheme cs) {
    final items = widget.payload.data['items'] as List? ?? const [];
    final submitLabel =
        widget.payload.data['submitLabel']?.toString() ?? 'Применить выбранное';

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 4,
      children: [
        for (var i = 0; i < items.length; i++)
          () {
            final raw = items[i];
            final label = raw is Map
                ? (raw['label']?.toString() ?? raw['id']?.toString() ?? '#$i')
                : raw.toString();
            final detail = raw is Map ? raw['detail']?.toString() : null;
            return CheckboxListTile(
              dense: true,
              contentPadding: .zero,
              value: _checkedIndices.contains(i),
              title: Text(label, maxLines: 2, overflow: .ellipsis),
              subtitle: detail != null && detail.isNotEmpty
                  ? Text(detail, maxLines: 2, overflow: .ellipsis)
                  : null,
              onChanged: _submitted
                  ? null
                  : (v) => setState(() {
                      if (v == true) {
                        _checkedIndices.add(i);
                      } else {
                        _checkedIndices.remove(i);
                      }
                    }),
            );
          }(),
        if (!_submitted)
          Align(
            alignment: .centerRight,
            child: FilledButton.icon(
              onPressed: () {
                final picked = [
                  for (final idx in (_checkedIndices.toList()..sort()))
                    if (idx < items.length)
                      items[idx] is Map
                          ? ((items[idx] as Map)['id'] ??
                                (items[idx] as Map)['label'])
                          : items[idx],
                ];
                _submit(
                  'Подтверждённые пункты (${picked.length}/${items.length}): ${jsonEncode(picked)}',
                );
              },
              icon: const Icon(LucideIcons.check_check, size: 14),
              label: Text(submitLabel),
            ),
          ),
      ],
    );
  }

  Widget _buildMetricsBody(ColorScheme cs, TextTheme tt) {
    final rawMetrics = widget.payload.data['metrics'] as List? ?? const [];
    double maxVal = 1;
    for (final m in rawMetrics) {
      if (m is Map) {
        final v = (m['value'] as num?)?.toDouble() ?? 0;
        if (v > maxVal) maxVal = v;
      }
    }

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        for (final m in rawMetrics)
          if (m is Map)
            () {
              final label = m['label']?.toString() ?? '';
              final display =
                  m['display']?.toString() ?? m['value']?.toString() ?? '';
              final ratio = (((m['value'] as num?)?.toDouble() ?? 0) / maxVal)
                  .clamp(0.0, 1.0);
              return Column(
                crossAxisAlignment: .start,
                spacing: 4,
                children: [
                  Row(
                    mainAxisAlignment: .spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: tt.bodySmall,
                          overflow: .ellipsis,
                        ),
                      ),
                      Text(
                        display,
                        style: tt.labelMedium?.copyWith(
                          fontWeight: .w600,
                          color: cs.primary,
                        ),
                      ),
                    ],
                  ),
                  ClipRRect(
                    borderRadius: .circular(4),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 6,
                      backgroundColor: cs.surfaceContainerHighest,
                    ),
                  ),
                ],
              );
            }(),
      ],
    );
  }

  Widget _buildActionsBody(ColorScheme cs) {
    final actions = widget.payload.data['actions'] as List? ?? const [];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final a in actions)
          () {
            final label = a is Map
                ? (a['label']?.toString() ?? 'Action')
                : a.toString();
            final value = a is Map
                ? (a['value']?.toString() ?? label)
                : a.toString();
            return OutlinedButton(
              onPressed: _submitted ? null : () => _submit(value),
              child: Text(label),
            );
          }(),
      ],
    );
  }
}

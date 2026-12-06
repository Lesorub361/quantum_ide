import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_connection.dart';

Future<void> showAiConnectionsSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => const AiConnectionsSheet(),
  );
}

class AiConnectionsSheet extends ConsumerStatefulWidget {
  const AiConnectionsSheet({super.key});

  @override
  ConsumerState<AiConnectionsSheet> createState() => _AiConnectionsSheetState();
}

class _AiConnectionsSheetState extends ConsumerState<AiConnectionsSheet> {
  final _name = TextEditingController();
  final _base = TextEditingController(text: 'https://api.openai.com/v1');
  final _key = TextEditingController();
  String _kind = 'openai';
  List<String> _found = const [];
  final Set<String> _picked = {};
  bool _loading = false;
  String? _error;
  bool _adding = false;
  bool _images = true;
  bool _tools = true;
  bool _reasoning = false;
  String _effort = 'auto';

  static const _kinds = <(String, String, String)>[
    ('openai', 'OpenAI', 'https://api.openai.com/v1'),
    ('responses', 'Responses', 'https://api.openai.com/v1'),
    ('anthropic', 'Claude', 'https://api.anthropic.com'),
    ('gemini', 'Gemini', 'https://generativelanguage.googleapis.com'),
  ];

  @override
  void dispose() {
    _name.dispose();
    _base.dispose();
    _key.dispose();
    super.dispose();
  }

  List<AiConnection> get _saved =>
      AiConnection.decode(ref.watch(settingsProvider).aiConnectionsJson);

  Future<void> _persist(List<AiConnection> next) {
    return ref.read(settingsProvider.notifier).setAiConnectionsJson(AiConnection.encode(next));
  }

  Future<void> _loadModels() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final base = _base.text.trim().replaceAll(RegExp(r'/+$'), '');
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
      ));
      final headers = <String, dynamic>{
        if (_kind == 'anthropic' && _key.text.trim().isNotEmpty) 'x-api-key': _key.text.trim(),
        if (_kind == 'anthropic') 'anthropic-version': '2023-06-01',
        if (_kind != 'anthropic' && _kind != 'gemini' && _key.text.trim().isNotEmpty)
          'Authorization': 'Bearer ${_key.text.trim()}',
      };
      final url = switch (_kind) {
        'anthropic' => '$base/v1/models',
        'gemini' => '$base/v1beta/models?key=${Uri.encodeQueryComponent(_key.text.trim())}',
        _ => '$base/models',
      };
      final res = await dio.get<dynamic>(url, options: Options(headers: headers));
      final data = res.data;
      final ids = <String>[];
      if (data is Map && data['data'] is List) {
        for (final item in data['data'] as List) {
          if (item is Map && item['id'] != null) ids.add(item['id'].toString());
        }
      } else if (data is Map && data['models'] is List) {
        for (final item in data['models'] as List) {
          if (item is Map) {
            final name = (item['name'] ?? item['id'] ?? '').toString();
            if (name.isEmpty) continue;
            ids.add(name.startsWith('models/') ? name.substring(7) : name);
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _found = ids;
        _picked
          ..clear()
          ..addAll(ids.take(1));
        _loading = false;
        if (ids.isEmpty) {
          _error = 'Сервер не вернул список моделей';
        } else {
          final facts = AiConnection.infer(_kind, ids.first);
          _images = facts.images;
          _tools = facts.tools;
          _reasoning = facts.reasoning;
          _effort = facts.reasoning ? 'auto' : 'off';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  Future<void> _patch(AiConnection item, AiConnection next) {
    final saved = _saved;
    return _persist([
      for (final current in saved)
        if (current.id == item.id) next else current,
    ]);
  }

  Future<void> _saveNew() async {
    final models = _picked.where((m) => m.trim().isNotEmpty).toList();
    if (_base.text.trim().isEmpty || models.isEmpty) {
      setState(() => _error = 'Нужны адрес и хотя бы одна модель');
      return;
    }
    final kind = _kinds.firstWhere((k) => k.$1 == _kind);
    final facts = AiConnection.infer(
      _kind,
      models.isEmpty ? '' : models.first,
    );
    final next = [
      ..._saved,
      AiConnection(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: _name.text.trim().isEmpty ? kind.$2 : _name.text.trim(),
        kind: _kind,
        baseUrl: _base.text.trim(),
        apiKey: _key.text.trim(),
        models: models,
        images: _picked.isEmpty ? facts.images : _images,
        tools: _picked.isEmpty ? facts.tools : _tools,
        reasoning: _picked.isEmpty ? facts.reasoning : _reasoning,
        effort: _effort,
      ),
    ];
    await _persist(next);
    if (!mounted) return;
    setState(() {
      _adding = false;
      _found = const [];
      _picked.clear();
      _error = null;
      _key.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final saved = _saved;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.78,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  const Icon(LucideIcons.plug, size: 16),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Провайдеры',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(LucideIcons.x, size: 18),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'OpenAI-совместимый, Responses API, Claude или Gemini. Адрес, ключ и модели.',
                style: TextStyle(fontSize: 12),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                children: [
                  if (saved.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('Нет подключённых API', style: TextStyle(fontSize: 13)),
                    ),
                  for (final item in saved)
                    _connectionCard(item),
                  const SizedBox(height: 8),
                  if (!_adding)
                    FilledButton.icon(
                      onPressed: () => setState(() => _adding = true),
                      icon: const Icon(LucideIcons.plus, size: 16),
                      label: const Text('Добавить'),
                    )
                  else ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final kind in _kinds)
                          ChoiceChip(
                            label: Text(kind.$2, style: const TextStyle(fontSize: 12)),
                            selected: _kind == kind.$1,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => setState(() {
                              _kind = kind.$1;
                              _base.text = kind.$3;
                              _found = const [];
                              _picked.clear();
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _name,
                      decoration: const InputDecoration(
                        isDense: true,
                        labelText: 'Имя',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _base,
                      decoration: const InputDecoration(
                        isDense: true,
                        labelText: 'Базовый URL',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _key,
                      obscureText: true,
                      decoration: const InputDecoration(
                        isDense: true,
                        labelText: 'API-ключ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: _loading ? null : _loadModels,
                          child: Text(_loading ? '...' : 'Модели'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _saveNew,
                          child: const Text('Сохранить'),
                        ),
                      ],
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(_error!, style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _capabilityEditor(
                        images: _images,
                        tools: _tools,
                        reasoning: _reasoning,
                        effort: _effort,
                        onImages: (v) => setState(() => _images = v),
                        onTools: (v) => setState(() => _tools = v),
                        onReasoning: (v) => setState(() {
                          _reasoning = v;
                          if (!v) _effort = 'off';
                          if (v && _effort == 'off') _effort = 'auto';
                        }),
                        onEffort: (v) => setState(() {
                          _effort = v;
                          _reasoning = v != 'off';
                        }),
                      ),
                    ),
                    if (_found.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final model in _found.take(40))
                              FilterChip(
                                label: Text(model, style: const TextStyle(fontSize: 11)),
                                selected: _picked.contains(model),
                                visualDensity: VisualDensity.compact,
                                onSelected: (on) => setState(() {
                                  if (on) {
                                    _picked.add(model);
                                  } else {
                                    _picked.remove(model);
                                  }
                                }),
                              ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _connectionCard(AiConnection item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(LucideIcons.trash_2, size: 16),
                onPressed: () => _persist(_saved.where((c) => c.id != item.id).toList()),
              ),
            ],
          ),
          Text(
            '${item.kindLabel} · ${item.models.join(', ')}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 6),
          _capabilityEditor(
            images: item.images,
            tools: item.tools,
            reasoning: item.reasoning,
            effort: item.effort,
            onImages: (v) => _patch(item, item.copyWith(images: v)),
            onTools: (v) => _patch(item, item.copyWith(tools: v)),
            onReasoning: (v) => _patch(
              item,
              item.copyWith(
                reasoning: v,
                effort: v ? (item.effort == 'off' ? 'auto' : item.effort) : 'off',
              ),
            ),
            onEffort: (v) => _patch(
              item,
              item.copyWith(effort: v, reasoning: v != 'off'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _capabilityEditor({
    required bool images,
    required bool tools,
    required bool reasoning,
    required String effort,
    required ValueChanged<bool> onImages,
    required ValueChanged<bool> onTools,
    required ValueChanged<bool> onReasoning,
    required ValueChanged<String> onEffort,
  }) {
    Widget cap(String label, bool on, ValueChanged<bool> toggle) {
      return FilterChip(
        label: Text(label, style: const TextStyle(fontSize: 11)),
        selected: on,
        visualDensity: VisualDensity.compact,
        onSelected: toggle,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            cap('Картинки', images, onImages),
            cap('Инструменты', tools, onTools),
            cap('Мышление', reasoning, onReasoning),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Мышление', style: TextStyle(fontSize: 11)),
            for (final level in AiConnection.efforts)
              ChoiceChip(
                label: Text(
                  AiConnection.effortLabel(level),
                  style: const TextStyle(fontSize: 11),
                ),
                selected: effort == level,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onEffort(level),
              ),
          ],
        ),
      ],
    );
  }
}

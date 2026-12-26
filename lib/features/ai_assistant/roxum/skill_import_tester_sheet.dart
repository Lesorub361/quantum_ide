import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/app/theme/glass_tokens.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_skill_loader.dart';
import 'package:quantum_ide/features/local_models/data/model_backend_spec.dart';
import 'package:quantum_ide/shared/widgets/app_icons.dart';

/// Edge Gallery-inspired `SKILL.md` URL/file importer + live Skill Trigger Tester.
Future<void> showSkillImportTesterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const FractionallySizedBox(
      heightFactor: 0.88,
      child: SkillImportTesterSheet(),
    ),
  );
}

class SkillImportTesterSheet extends ConsumerStatefulWidget {
  const SkillImportTesterSheet({super.key});

  @override
  ConsumerState<SkillImportTesterSheet> createState() =>
      _SkillImportTesterSheetState();
}

class _SkillImportTesterSheetState
    extends ConsumerState<SkillImportTesterSheet> {
  final _urlCtrl = TextEditingController();
  final _testPromptCtrl = TextEditingController();
  bool _importing = false;
  String? _statusMsg;
  bool _statusIsError = false;
  String _matchedBlock = '';

  @override
  void dispose() {
    _urlCtrl.dispose();
    _testPromptCtrl.dispose();
    super.dispose();
  }

  String? _resolveTargetSkillsRoot() {
    final managed = RoxumSkillLoader.managedSkillsDir;
    if (managed != null && managed.trim().isNotEmpty) return managed;
    final ws = ref.read(workspaceProvider).currentPath;
    if (ws != null && ws.trim().isNotEmpty) {
      return p.join(ws, '.agents', 'skills');
    }
    return null;
  }

  String _extractSkillSlug(String raw, String fallbackName) {
    final fmMatch = RegExp(r'^---\s*\n([\s\S]*?)\n---').firstMatch(raw);
    if (fmMatch != null) {
      final nameMatch = RegExp(r'^name:\s*(.+)$', multiLine: true)
          .firstMatch(fmMatch.group(1)!);
      if (nameMatch != null) {
        final cleaned = nameMatch
            .group(1)!
            .trim()
            .replaceAll(RegExp('^["\']|["\']\$'), '')
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9_-]+'), '-')
            .replaceAll(RegExp(r'^-+|-+$'), '');
        if (cleaned.isNotEmpty) return cleaned;
      }
    }
    return fallbackName
        .toLowerCase()
        .replaceAll(RegExp(r'\.md$'), '')
        .replaceAll(RegExp(r'[^a-z0-9_-]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }

  Future<void> _saveSkillContent(String raw, String fallbackName) async {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _statusIsError = true;
        _statusMsg = 'Файл SKILL.md пуст.';
      });
      return;
    }
    final root = _resolveTargetSkillsRoot();
    if (root == null) {
      setState(() {
        _statusIsError = true;
        _statusMsg = 'Не найдена папка навыков (откройте проект).';
      });
      return;
    }
    final slug = _extractSkillSlug(trimmed, fallbackName);
    final dir = Directory(p.join(root, slug.isEmpty ? 'custom-skill' : slug));
    await dir.create(recursive: true);
    final target = File(p.join(dir.path, 'SKILL.md'));
    await target.writeAsString(trimmed);
    if (!mounted) return;
    setState(() {
      _statusIsError = false;
      _statusMsg = 'Навык «${p.basename(dir.path)}» импортирован в ${target.path}';
    });
  }

  Future<void> _importFromUrl() async {
    final input = _urlCtrl.text.trim();
    if (input.isEmpty || _importing) return;
    final directUrl = HuggingFaceUrl.normalizeDirectUrl(input);
    setState(() {
      _importing = true;
      _statusMsg = null;
    });
    try {
      final resp = await Dio().get<String>(
        directUrl,
        options: Options(
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      final body = resp.data ?? '';
      await _saveSkillContent(
        body,
        Uri.tryParse(directUrl)?.pathSegments.lastOrNull ?? 'url-skill',
      );
      _urlCtrl.clear();
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusIsError = true;
          _statusMsg = 'Ошибка скачивания SKILL.md: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _importFromFile() async {
    if (_importing) return;
    setState(() {
      _importing = true;
      _statusMsg = null;
    });
    try {
      final files = await FilePicker.pickFiles(type: FileType.any);
      if (files.isEmpty || files.first.path == null) return;
      final file = File(files.first.path!);
      final content = await file.readAsString();
      await _saveSkillContent(content, files.first.name);
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusIsError = true;
          _statusMsg = 'Ошибка чтения файла: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _runTriggerTest() {
    final ws = ref.read(workspaceProvider).currentPath ?? '';
    final block = RoxumSkillLoader.buildMatchedSkillsBlock(
      workspace: ws,
      userPrompt: _testPromptCtrl.text.trim(),
      maxSkills: 3,
    );
    setState(() {
      _matchedBlock = block.trim().isEmpty
          ? 'Ни один навык не сработал на этот запрос. Попробуйте добавить ключевые слова в description/keywords frontmatter.'
          : block.trim();
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final scheme = Theme.of(context).colorScheme;
    final ws = ref.watch(workspaceProvider).currentPath ?? '';
    final allSkills = RoxumSkillLoader.loadAllSkills(ws);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Row(
            children: [
              Icon(AppIcons.layers, size: 18, color: tokens.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Agent Skills (SKILL.md · ${allSkills.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(AppIcons.close, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ИМПОРТ SKILL.MD (URL / ФАЙЛ)',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _urlCtrl,
                      style: const TextStyle(fontSize: 12),
                      decoration: InputDecoration(
                        hintText: 'https://github.com/.../SKILL.md',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            icon: const Icon(AppIcons.download, size: 14),
                            label: Text(_importing ? 'Импорт…' : 'По URL'),
                            onPressed: _importing ? null : _importFromUrl,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(AppIcons.upload, size: 14),
                            label: const Text('С устройства'),
                            onPressed: _importing ? null : _importFromFile,
                          ),
                        ),
                      ],
                    ),
                    if (_statusMsg != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _statusMsg!,
                        style: TextStyle(
                          fontSize: 11,
                          color: _statusIsError
                              ? Colors.redAccent
                              : const Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ТЕСТЕР СРАБАТЫВАНИЯ НАВЫКОВ',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _testPromptCtrl,
                      maxLines: 2,
                      style: const TextStyle(fontSize: 12),
                      decoration: InputDecoration(
                        hintText: 'Например: исправь overflow в Flutter экране',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onSubmitted: (_) => _runTriggerTest(),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(AppIcons.zap, size: 14),
                        label: const Text('Проверить, что подставится в промпт'),
                        onPressed: _runTriggerTest,
                      ),
                    ),
                    if (_matchedBlock.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: SelectableText(
                          _matchedBlock,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontFamily: 'JetBrainsMono',
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

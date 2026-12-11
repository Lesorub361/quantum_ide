import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/code_symbol_index.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_agentic_tools.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_modern_cards.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/smart_model_router.dart';

void main() {
  group('CodeSymbolIndex', () {
    test('extractSymbolsFromText extracts Dart classes, enums, providers, and functions', () {
      const sample = '''
import 'package:flutter/material.dart';

enum HealthStatus { ok, warn }

final healthProvider = Provider((ref) => 42);

class HealthDashboard extends StatelessWidget {
  const HealthDashboard({super.key});

  Future<void> refreshStats() async {}
}

void bootstrapApp() {}
''';
      final symbols = CodeSymbolIndex.extractSymbolsFromText(
        'lib/health_dashboard.dart',
        sample,
      );
      final names = symbols.map((s) => '${s.kind}:${s.name}').toList();
      expect(names, contains('enum:HealthStatus'));
      expect(names, contains('provider:healthProvider'));
      expect(names, contains('class:HealthDashboard'));
    });

    test('findSymbol and findReferences locate definitions and usages on disk', () async {
      final tmp = await Directory.systemTemp.createTemp('qide_sym_test_');
      try {
        await File('${tmp.path}/model.dart').writeAsString(
          'class BloodMetric {\n  final int value;\n  const BloodMetric(this.value);\n}\n',
        );
        await File('${tmp.path}/screen.dart').writeAsString(
          'import "model.dart";\nfinal m = BloodMetric(98);\n',
        );

        final defs = await CodeSymbolIndex.instance.findSymbol(
          tmp.path,
          'BloodMetric',
        );
        expect(defs, isNotEmpty);
        expect(defs.first.name, 'BloodMetric');
        expect(defs.first.kind, 'class');
        expect(defs.first.relativePath, 'model.dart');

        final refs = await CodeSymbolIndex.instance.findReferences(
          tmp.path,
          'BloodMetric',
        );
        expect(refs.length, greaterThanOrEqualTo(2));
        expect(refs.first.isDefinition, isTrue);
        expect(refs.any((r) => r.relativePath == 'screen.dart'), isTrue);
      } finally {
        await tmp.delete(recursive: true);
      }
    });
  });

  group('SmartModelRouter', () {
    RoxumModelOption makeModel({
      required String id,
      required String model,
      String provider = 'OpenRouter',
      bool isFree = false,
      double? promptPrice,
      bool supportsTools = true,
    }) => RoxumModelOption(
      id: id,
      name: model,
      provider: provider,
      url: 'https://openrouter.ai/api/v1',
      apiKey: 'test',
      model: model,
      method: RoxumToolCallingMethod.openAiCompatible,
      isFree: isFree,
      metadata: RoxumModelMetadata(
        contextWindow: 128000,
        supportsTools: supportsTools,
        supportsCoding: true,
        isFree: isFree,
        promptPricePerMillion: promptPrice,
      ),
    );

    test('routes research subagent from expensive flagship to fast model', () {
      final flagship = makeModel(
        id: 'or:claude-opus-4',
        model: 'anthropic/claude-opus-4',
        promptPrice: 15.0,
      );
      final fast = makeModel(
        id: 'or:gemini-2.5-flash',
        model: 'google/gemini-2.5-flash',
        promptPrice: 0.15,
      );

      final picked = SmartModelRouter.pickForSubagent(
        primary: flagship,
        available: [flagship, fast],
        role: 'research',
      );
      expect(picked.id, fast.id);
    });

    test('keeps reviewer subagent on primary flagship model', () {
      final flagship = makeModel(
        id: 'or:claude-opus-4',
        model: 'anthropic/claude-opus-4',
        promptPrice: 15.0,
      );
      final fast = makeModel(
        id: 'or:gemini-2.5-flash',
        model: 'google/gemini-2.5-flash',
        promptPrice: 0.15,
      );

      final picked = SmartModelRouter.pickForSubagent(
        primary: flagship,
        available: [flagship, fast],
        role: 'reviewer',
      );
      expect(picked.id, flagship.id);
    });

    test('keeps free primary model without switching', () {
      final freeModel = makeModel(
        id: 'or:muse:free',
        model: 'meta/muse-ember:free',
        isFree: true,
      );
      final paidFast = makeModel(
        id: 'or:mini',
        model: 'openai/gpt-4o-mini',
        promptPrice: 0.15,
      );

      final picked = SmartModelRouter.pickForSubagent(
        primary: freeModel,
        available: [freeModel, paidFast],
        role: 'research',
      );
      expect(picked.id, freeModel.id);
    });

    test('honors manual preferredModelId override ("primary" and explicit model)', () {
      final flagship = makeModel(
        id: 'or:claude-opus-4',
        model: 'anthropic/claude-opus-4',
        promptPrice: 15.0,
      );
      final fast = makeModel(
        id: 'or:gemini-2.5-flash',
        model: 'google/gemini-2.5-flash',
        promptPrice: 0.15,
      );
      final custom = makeModel(
        id: 'or:deepseek-v3',
        model: 'deepseek/deepseek-chat',
        promptPrice: 0.25,
      );

      expect(
        SmartModelRouter.pickForSubagent(
          primary: flagship,
          available: [flagship, fast, custom],
          role: 'tester',
          preferredModelId: 'primary',
        ).id,
        flagship.id,
      );

      expect(
        SmartModelRouter.pickForSubagent(
          primary: flagship,
          available: [flagship, fast, custom],
          role: 'tester',
          preferredModelId: custom.id,
        ).id,
        custom.id,
      );
    });
  });

  group('Persistent Red/Green Diffs & UI Preview helpers', () {
    test('RoxumTimelineItem preserves savedDiffLines across JSON round-trip', () {
      final edit = RoxumPendingEdit(
        filePath: '/project/lib/main.dart',
        originalContent: 'void main() {\n  print("old");\n}\n',
        updatedContent: 'void main() {\n  print("new");\n  print("extra");\n}\n',
        existedBefore: true,
        addedLines: 2,
        removedLines: 1,
      );
      final item = RoxumTimelineItem(
        id: 'edit_/project/lib/main.dart',
        kind: RoxumTimelineKind.fileEdit,
        fileEdit: edit,
      );

      final restored = RoxumTimelineItem.fromJson(item.toJson());
      expect(restored.fileEdit, isNotNull);
      expect(restored.fileEdit!.restored, isTrue);
      expect(restored.fileEdit!.savedDiffLines, isNotEmpty);
      expect(
        restored.fileEdit!.savedDiffLines.any((l) => l.startsWith('+')),
        isTrue,
      );
      expect(
        restored.fileEdit!.savedDiffLines.any((l) => l.startsWith('-')),
        isTrue,
      );
    });

    test('extractUiPreviewPath parses [UI_PREVIEW_FILE:...] marker', () {
      expect(isUiPreviewToolName('captureUiPreview'), isTrue);
      expect(isUiPreviewToolName('readFile'), isFalse);
      expect(
        extractUiPreviewPath(
          'Captured UI preview\n[UI_PREVIEW_FILE:/proj/.quantum/previews/home.png]\nDone.',
        ),
        '/proj/.quantum/previews/home.png',
      );
      expect(extractUiPreviewPath('No marker here'), isNull);
    });
  });
}

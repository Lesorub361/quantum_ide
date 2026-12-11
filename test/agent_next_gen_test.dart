import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_ide/core/services/quantum_plugin_service.dart';
import 'package:quantum_ide/core/theme/bundled_fonts.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/code_symbol_index.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_agentic_tools.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_modern_cards.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_skill_loader.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_tool_catalog.dart';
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

  group('v1.6.0 Bundled Fonts, Plugins & Roxum Plugin Authoring', () {
    test('resolveBundledMonoFont maps display names and legacy camelCase to real pubspec families', () {
      expect(resolveBundledMonoFont('JetBrains Mono'), 'JetBrainsMono');
      expect(resolveBundledMonoFont('jetBrainsMono'), 'JetBrainsMono');
      expect(resolveBundledMonoFont('Fira Code'), 'FiraCode');
      expect(resolveBundledMonoFont('firaCode'), 'FiraCode');
      expect(resolveBundledMonoFont('AtkynsonMonoNerdFontMono'), 'AtkynsonMonoNerdFontMono');
      expect(resolveBundledMonoFont('Cascadia Code'), 'cascadia');
      expect(resolveBundledMonoFont('Monospace'), 'monospace');
      expect(resolveBundledMonoFont('Unknown Font'), 'JetBrainsMono');
    });

    test('QuantumPluginState merges terminalLayout deterministically with ui_layout_custom precedence', () {
      final other = QuantumPlugin(
        id: 'zzz_other',
        name: 'Other',
        terminalLayout: const TerminalUiLayoutConfig(
          showVirtualKeys: true,
          keyHeight: 34,
          disabledPanelTabs: ['debug'],
        ),
      );
      final custom = QuantumPlugin(
        id: 'ui_layout_custom',
        name: 'Custom',
        terminalLayout: const TerminalUiLayoutConfig(
          showVirtualKeys: false,
          keyHeight: 28,
          disabledPanelTabs: ['deviceMirror'],
        ),
      );
      final state = QuantumPluginState(plugins: [custom, other]);
      final merged = state.terminalLayout!;
      expect(merged.showVirtualKeys, isFalse);
      expect(merged.keyHeight, 28);
      expect(merged.disabledPanelTabs, containsAll(['debug', 'deviceMirror']));
    });

    test('CustomPluginSnippet matches file extensions and round-trips through QuantumPlugin JSON', () {
      const plugin = QuantumPlugin(
        id: 'snip_test',
        name: 'Snippet Test',
        snippets: [
          CustomPluginSnippet(
            prefix: 'qcard',
            label: 'Card',
            body: 'Container()',
            languages: ['dart'],
          ),
        ],
      );
      final restored = QuantumPlugin.fromJson(plugin.toJson());
      expect(restored.snippets, hasLength(1));
      expect(restored.snippets.first.matchesFile('lib/main.dart'), isTrue);
      expect(restored.snippets.first.matchesFile('src/app.ts'), isFalse);
    });

    test('Roxum registers 5 plugin tools and quantum-plugin-author built-in skill', () {
      final names = agenticToolSpecs.map((s) => s.name).toSet();
      expect(
        names,
        containsAll([
          'listPlugins',
          'getPluginSchema',
          'upsertPlugin',
          'togglePlugin',
          'deletePlugin',
        ]),
      );
      expect(
        RoxumSkillLoader.builtinSkills.any((s) => s.id == 'quantum-plugin-author'),
        isTrue,
      );
      expect(QuantumPluginService.schemaDoc['validIcons'], isNotEmpty);
    });
  });
}

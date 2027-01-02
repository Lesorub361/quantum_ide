import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_agent/quantum_agent.dart' as qa;
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_learned_rules.dart';

/// Opens the Memory 2.0 & Agent Intelligence sheet:
/// 1. Episodic recipes (`episodic_memory.json` with provenance, decay & pin/delete)
/// 2. Project memory rules (`.quantum/agent_memory.md`)
/// 3. Global learned rules (`learned_rules.md`)
/// 4. Agent 2.0 settings (Tavily/Brave Search API, Auto model routing,
///    Adversarial reviewer, Red->Green bugfix protocol)
Future<void> showRoxumMemoryAndIntelligenceSheet(
  BuildContext context,
  WidgetRef ref,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _RoxumMemorySheet(),
  );
}

class _RoxumMemorySheet extends ConsumerStatefulWidget {
  const _RoxumMemorySheet();

  @override
  ConsumerState<_RoxumMemorySheet> createState() => _RoxumMemorySheetState();
}

class _RoxumMemorySheetState extends ConsumerState<_RoxumMemorySheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final TextEditingController _projectRuleCtrl;
  late final TextEditingController _globalRuleCtrl;
  late final TextEditingController _searchKeyCtrl;

  List<qa.EpisodicMemoryEntry> _episodes = const [];
  List<String> _projectRules = const [];
  List<String> _globalRules = const [];
  bool _obscureSearchKey = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _projectRuleCtrl = TextEditingController();
    _globalRuleCtrl = TextEditingController();
    _searchKeyCtrl = TextEditingController(
      text: ref.read(settingsProvider).webSearchApiKey,
    );
    _reload();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _projectRuleCtrl.dispose();
    _globalRuleCtrl.dispose();
    _searchKeyCtrl.dispose();
    super.dispose();
  }

  String get _workspace => ref.read(workspaceProvider).currentPath ?? '';

  void _reload() {
    final ws = _workspace;
    final episodes = ws.isNotEmpty
        ? qa.EpisodicMemoryStore(ws).loadAll().reversed.toList()
        : const <qa.EpisodicMemoryEntry>[];
    final projectRules = ws.isNotEmpty
        ? RoxumLearnedRules.listRules(global: false, workspace: ws)
        : const <String>[];
    final globalRules = RoxumLearnedRules.listRules(global: true);
    if (!mounted) return;
    setState(() {
      _episodes = episodes;
      _projectRules = projectRules;
      _globalRules = globalRules;
    });
  }

  String _provenanceLabel(qa.MemoryProvenance p) => switch (p) {
    qa.MemoryProvenance.userRule => 'Пользователь',
    qa.MemoryProvenance.verifiedBuild => 'Проверено сборкой',
    qa.MemoryProvenance.agentInference => 'Агент',
    qa.MemoryProvenance.untrustedWeb => 'Внешний веб',
  };

  Color _provenanceColor(qa.MemoryProvenance p) => switch (p) {
    qa.MemoryProvenance.userRule => const Color(0xFF38BDF8),
    qa.MemoryProvenance.verifiedBuild => const Color(0xFF22C55E),
    qa.MemoryProvenance.agentInference => const Color(0xFFA78BFA),
    qa.MemoryProvenance.untrustedWeb => Colors.orangeAccent,
  };

  Future<void> _addRule({required bool global}) async {
    final ctrl = global ? _globalRuleCtrl : _projectRuleCtrl;
    final text = ctrl.text.trim();
    if (text.isEmpty) return;
    await RoxumLearnedRules.addRule(
      text,
      global: global,
      workspace: _workspace,
      userApproved: true,
    );
    ctrl.clear();
    _reload();
  }

  Future<void> _deleteRule(int index, {required bool global}) async {
    await RoxumLearnedRules.deleteRuleAt(
      index,
      global: global,
      workspace: _workspace,
    );
    _reload();
  }

  void _togglePin(qa.EpisodicMemoryEntry entry) {
    if (_workspace.isEmpty) return;
    qa.EpisodicMemoryStore(_workspace).setPinned(entry.id, !entry.pinned);
    _reload();
  }

  void _deleteEpisode(qa.EpisodicMemoryEntry entry) {
    if (_workspace.isEmpty) return;
    qa.EpisodicMemoryStore(_workspace).deleteById(entry.id);
    _reload();
  }

  void _pruneStale() {
    if (_workspace.isEmpty) return;
    final removed = qa.EpisodicMemoryStore(_workspace).pruneStale();
    _reload();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          removed > 0
              ? 'Удалено устаревших эпизодов: $removed'
              : 'Устаревших записей не найдено',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final screenH = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final settings = ref.watch(settingsProvider);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: (screenH * 0.78).clamp(360.0, 680.0),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: cs.onSurface.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
              child: Row(
                spacing: 8,
                children: [
                  Icon(LucideIcons.brain, size: 18, color: cs.primary),
                  Expanded(
                    child: Text(
                      'Память 2.0 и Интеллект агента',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.x, size: 18),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: 'Эпизоды (${_episodes.length})'),
                Tab(text: 'Проект (${_projectRules.length})'),
                Tab(text: 'Глобально (${_globalRules.length})'),
                const Tab(text: 'Агент 2.0'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildEpisodesTab(cs),
                  _buildRulesTab(cs, global: false),
                  _buildRulesTab(cs, global: true),
                  _buildSettingsTab(cs, settings),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEpisodesTab(ColorScheme cs) {
    if (_workspace.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('Откройте проект, чтобы управлять эпизодической памятью.'),
        ),
      );
    }
    final store = qa.EpisodicMemoryStore(_workspace);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  'Дистиллированные рецепты ошибок и проверенных решений',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _episodes.isEmpty ? null : _pruneStale,
                icon: const Icon(LucideIcons.sparkles, size: 14),
                label: const Text('Очистить старые'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _episodes.isEmpty
              ? Center(
                  child: Text(
                    'Пока нет эпизодов. Они создаются автоматически после успешных правок и исправлений.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                  itemCount: _episodes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final ep = _episodes[idx];
                    final fresh = store.evaluateFreshness(ep);
                    final pColor = _provenanceColor(ep.provenance);
                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest.withValues(
                          alpha: 0.35,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: ep.pinned
                              ? cs.primary.withValues(alpha: 0.45)
                              : cs.outlineVariant.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 5,
                        children: [
                          Row(
                            spacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: pColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _provenanceLabel(ep.provenance),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: pColor,
                                  ),
                                ),
                              ),
                              if (fresh.stale)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'Код изменён',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.amber,
                                    ),
                                  ),
                                ),
                              Text(
                                '${(fresh.confidence * 100).round()}%',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: cs.onSurface.withValues(alpha: 0.55),
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                tooltip: ep.pinned ? 'Открепить' : 'Закрепить',
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 28,
                                  minHeight: 28,
                                ),
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  LucideIcons.pin,
                                  size: 14,
                                  color: ep.pinned
                                      ? cs.primary
                                      : cs.onSurface.withValues(alpha: 0.45),
                                ),
                                onPressed: () => _togglePin(ep),
                              ),
                              IconButton(
                                tooltip: 'Удалить',
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 28,
                                  minHeight: 28,
                                ),
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  LucideIcons.trash_2,
                                  size: 14,
                                  color: Colors.redAccent.withValues(
                                    alpha: 0.85,
                                  ),
                                ),
                                onPressed: () => _deleteEpisode(ep),
                              ),
                            ],
                          ),
                          Text(
                            ep.goal,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (ep.rootCause.isNotEmpty)
                            Text(
                              'Причина: ${ep.rootCause}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.orangeAccent.withValues(
                                  alpha: 0.9,
                                ),
                              ),
                            ),
                          Text(
                            'Решение: ${ep.resolution}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurface.withValues(alpha: 0.82),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRulesTab(ColorScheme cs, {required bool global}) {
    final rules = global ? _globalRules : _projectRules;
    final ctrl = global ? _globalRuleCtrl : _projectRuleCtrl;
    final disabled = !global && _workspace.isEmpty;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: TextField(
                  controller: ctrl,
                  enabled: !disabled,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: global
                        ? 'Добавить глобальное правило…'
                        : 'Добавить правило для проекта…',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onSubmitted: (_) => _addRule(global: global),
                ),
              ),
              FilledButton(
                onPressed: disabled ? null : () => _addRule(global: global),
                child: const Text('Добавить'),
              ),
            ],
          ),
        ),
        Expanded(
          child: rules.isEmpty
              ? Center(
                  child: Text(
                    disabled
                        ? 'Откройте проект для правил проекта.'
                        : 'Список правил пуст.',
                    style: TextStyle(
                      color: cs.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                  itemCount: rules.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (_, idx) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: Text(
                            rules[idx],
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Удалить правило',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            LucideIcons.trash_2,
                            size: 15,
                            color: Colors.redAccent,
                          ),
                          onPressed: () => _deleteRule(idx, global: global),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildSettingsTab(ColorScheme cs, SettingsState settings) {
    final notifier = ref.read(settingsProvider.notifier);
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
      children: [
        Text(
          'Веб-поиск API (опционально)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Ключ Tavily или Brave Search убирает антибот-блокировки и даёт чистую документацию. Без ключа работают бесплатные резервные источники.',
          style: TextStyle(
            fontSize: 11.5,
            color: cs.onSurface.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          children: [
            for (final opt in const [
              ('auto', 'Auto'),
              ('tavily', 'Tavily'),
              ('brave', 'Brave'),
              ('free', 'Бесплатный'),
            ])
              ChoiceChip(
                label: Text(opt.$2),
                selected: settings.webSearchProvider == opt.$1,
                onSelected: (_) => notifier.setWebSearchProvider(opt.$1),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: TextField(
                controller: _searchKeyCtrl,
                obscureText: _obscureSearchKey,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'Tavily (tvly-...) или Brave API Key',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureSearchKey ? LucideIcons.eye : LucideIcons.eye_off,
                      size: 16,
                    ),
                    onPressed: () =>
                        setState(() => _obscureSearchKey = !_obscureSearchKey),
                  ),
                ),
              ),
            ),
            FilledButton(
              onPressed: () async {
                await notifier.setWebSearchApiKey(_searchKeyCtrl.text);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Ключ Search API сохранён в защищённое хранилище'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
        const Divider(height: 28),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Auto-роутинг основной модели'),
          subtitle: const Text(
            'Лёгкие вопросы и поиск → быстрая модель; код и дебаг → основная флагманская.',
          ),
          value: settings.agentAutoModelRouting,
          onChanged: notifier.setAgentAutoModelRouting,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Адверсариал-ревьюер перед ответом'),
          subtitle: const Text(
            'Автоматически проверяет крупные правки (≥3 файлов или ≥80 строк) на утечки и баги.',
          ),
          value: settings.agentAdversarialReview,
          onChanged: notifier.setAgentAdversarialReview,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Протокол Red → Green для багфиксов'),
          subtitle: const Text(
            'Требует воспроизвести ошибку и перепроверить тестом/анализатором после правки.',
          ),
          value: settings.agentRedGreenBugfix,
          onChanged: notifier.setAgentRedGreenBugfix,
        ),
      ],
    );
  }
}

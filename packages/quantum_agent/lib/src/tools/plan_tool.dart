/// Live task plan tool (`updatePlan`) so the agent tracks multi-step work
/// explicitly and the UI can render a real-time checklist.
library;

import '../tool.dart';

enum PlanItemStatus { pending, inProgress, completed, blocked }

class PlanItem {
  const PlanItem({required this.step, required this.status, this.note});

  final String step;
  final PlanItemStatus status;
  final String? note;

  static PlanItemStatus parseStatus(String? raw) => switch (raw?.toLowerCase()) {
    'in_progress' || 'inprogress' || 'active' => PlanItemStatus.inProgress,
    'completed' || 'done' => PlanItemStatus.completed,
    'blocked' || 'failed' => PlanItemStatus.blocked,
    _ => PlanItemStatus.pending,
  };

  String get marker => switch (status) {
    PlanItemStatus.pending => '[ ]',
    PlanItemStatus.inProgress => '[/]',
    PlanItemStatus.completed => '[x]',
    PlanItemStatus.blocked => '[!]',
  };
}

class PlanStore {
  PlanStore({this.onChanged});

  final void Function(List<PlanItem> items)? onChanged;
  List<PlanItem> _items = const [];

  List<PlanItem> get items => List.unmodifiable(_items);

  void update(List<PlanItem> next) {
    _items = List.unmodifiable(next);
    onChanged?.call(_items);
  }

  String render() {
    if (_items.isEmpty) return '(empty plan)';
    final b = StringBuffer();
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      final note = item.note == null || item.note!.isEmpty
          ? ''
          : ' — ${item.note}';
      b.writeln('${i + 1}. ${item.marker} ${item.step}$note');
    }
    return b.toString().trimRight();
  }
}

class UpdatePlanTool extends Tool {
  const UpdatePlanTool(this.store);

  final PlanStore store;

  @override
  ToolSpec get spec => const ToolSpec(
    name: 'updatePlan',
    description:
        'Create or update the checklist of steps for a multi-step task. '
        'Keep one step `in_progress` at a time and mark steps `completed` '
        'immediately after verifying them.',
    parameters: {
      'type': 'object',
      'properties': {
        'items': {
          'type': 'array',
          'items': {
            'type': 'object',
            'properties': {
              'step': {'type': 'string'},
              'status': {
                'type': 'string',
                'enum': ['pending', 'in_progress', 'completed', 'blocked'],
              },
              'note': {'type': 'string'},
            },
            'required': ['step', 'status'],
          },
        },
      },
      'required': ['items'],
    },
  );

  @override
  ToolRisk get risk => ToolRisk.read;

  @override
  bool isExploratory(Map<String, Object?> args) => false;

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext context) async {
    final raw = args['items'];
    if (raw is! List) {
      return const ToolOutcome.error(
        'Argument "items" must be an array of {step, status} objects.',
        hint: 'Pass items: [{"step": "...", "status": "in_progress"}].',
      );
    }
    final next = <PlanItem>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final step = entry['step']?.toString().trim() ?? '';
      if (step.isEmpty) continue;
      next.add(
        PlanItem(
          step: step,
          status: PlanItem.parseStatus(entry['status']?.toString()),
          note: entry['note']?.toString().trim(),
        ),
      );
    }
    store.update(next);
    return ToolOutcome.ok('Plan updated:\n${store.render()}');
  }
}

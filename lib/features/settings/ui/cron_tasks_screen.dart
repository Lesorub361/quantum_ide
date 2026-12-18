import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/app/theme/glass_tokens.dart';
import 'package:quantum_ide/shared/widgets/app_icons.dart';
import 'package:quantum_ide/shared/widgets/glass_button.dart';
import 'package:quantum_ide/features/agent/data/cron_task_store.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

class CronTasksScreen extends ConsumerWidget {
  const CronTasksScreen({super.key});

  void _showAddTaskSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddCronTaskSheet(ref: ref),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.glass;
    final tasks = ref.watch(cronTaskProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Scheduled Tasks & Cron Jobs',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddTaskSheet(context, ref),
        backgroundColor: tokens.accent,
        icon: Icon(Icons.add, color: tokens.onAccent),
        label: Text(AppLocalizations.of(context)!.scrAddTask44e578, style: TextStyle(color: tokens.onAccent, fontWeight: FontWeight.bold)),
      ),
      body: tasks.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.alarm_off, size: 56, color: tokens.textSecondary),
                  const SizedBox(height: 14),
                  Text(AppLocalizations.of(context)!.scrNoActiveTasksOrReminders9e9616,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Say "remind me to drink water in 1 hour"\nor tap + Add Task to create a schedule.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: tokens.textSecondary),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: tasks.length,
              itemBuilder: (context, index) {
                final task = tasks[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: tokens.glassColor,
                    borderRadius: BorderRadius.circular(tokens.radiusSm),
                    border: Border.all(color: tokens.glassBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: tokens.accent.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          task.type == CronTaskType.recurring
                              ? Icons.loop
                              : Icons.notifications_active,
                          color: tokens.accent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task.title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              task.prompt,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 12, color: tokens.textSecondary),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Next Run: ${task.nextRunAt.hour.toString().padLeft(2, "0")}:${task.nextRunAt.minute.toString().padLeft(2, "0")} (${task.type == CronTaskType.recurring ? "Recurring" : "One-Shot"})',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: tokens.accent,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                        onPressed: () =>
                            ref.read(cronTaskProvider.notifier).deleteTask(task.id),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}


class _AddCronTaskSheet extends StatefulWidget {
  const _AddCronTaskSheet({required this.ref});

  final WidgetRef ref;

  @override
  State<_AddCronTaskSheet> createState() => _AddCronTaskSheetState();
}

class _AddCronTaskSheetState extends State<_AddCronTaskSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _promptController = TextEditingController();
  double _delayMinutes = 30;
  bool _isRecurring = false;

  @override
  void dispose() {
    _titleController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.radiusLg),
        ),
        border: Border.all(color: tokens.glassBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            spacing: 8,
            children: [
              Icon(AppIcons.sparkles, color: tokens.accent, size: 20),
              Text(
                AppLocalizations.of(context)!.scrNewTaskCronJob2ce82a,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          TextField(
            controller: _titleController,
            decoration: InputDecoration(
              labelText:
                  AppLocalizations.of(context)!.scrTaskTitleEGDrinkWaterbc0391,
              filled: true,
              fillColor: tokens.glassColor,
            ),
          ),
          TextField(
            controller: _promptController,
            decoration: InputDecoration(
              labelText: AppLocalizations.of(
                context,
              )!.scrPromptInstructionEGRemindMe42bd2d,
              filled: true,
              fillColor: tokens.glassColor,
            ),
          ),
          Row(
            children: [
              Text('Delay (${_delayMinutes.toInt()} mins): '),
              Expanded(
                child: Slider(
                  value: _delayMinutes,
                  min: 5,
                  max: 240,
                  divisions: 47,
                  activeColor: tokens.accent,
                  onChanged: (val) => setState(() => _delayMinutes = val),
                ),
              ),
            ],
          ),
          SwitchListTile(
            title: Text(
              AppLocalizations.of(context)!.scrRecurringDailyCronJob06610e,
            ),
            value: _isRecurring,
            activeThumbColor: Colors.white,
            activeTrackColor: tokens.accent,
            onChanged: (val) => setState(() => _isRecurring = val),
          ),
          GlassButton(
            label: 'Create Scheduled Task',
            icon: AppIcons.plus,
            expanded: true,
            onPressed: () async {
              if (_titleController.text.trim().isEmpty) return;
              final now = DateTime.now();
              final newTask = CronTask(
                id: 'task_${now.millisecondsSinceEpoch}',
                title: _titleController.text.trim(),
                prompt: _promptController.text.trim().isEmpty
                    ? _titleController.text.trim()
                    : _promptController.text.trim(),
                type: _isRecurring
                    ? CronTaskType.recurring
                    : CronTaskType.oneShot,
                nextRunAt: now.add(Duration(minutes: _delayMinutes.toInt())),
                recurringSchedule: _isRecurring ? 'daily_7am' : null,
                createdAt: now,
              );
              await widget.ref.read(cronTaskProvider.notifier).addTask(newTask);
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}

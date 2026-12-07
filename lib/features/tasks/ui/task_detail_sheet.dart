import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/choice_chips.dart';
import '../../../core/widgets/n_checkbox.dart';
import '../providers.dart';
import 'task_tile.dart' show priorityLabels;

Future<void> showTaskDetail(BuildContext context, Task task) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => TaskDetailSheet(task: task),
  );
}

enum _DayChoice { today, tomorrow, pick, none }

class TaskDetailSheet extends ConsumerStatefulWidget {
  const TaskDetailSheet({super.key, required this.task});
  final Task task;

  @override
  ConsumerState<TaskDetailSheet> createState() => _TaskDetailSheetState();
}

class _TaskDetailSheetState extends ConsumerState<TaskDetailSheet> {
  late final _title = TextEditingController(text: widget.task.title);
  late final _notes = TextEditingController(text: widget.task.notes);
  final _newSubtask = TextEditingController();
  late String? _day = widget.task.day;
  late int _priority = widget.task.priority;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _newSubtask.dispose();
    super.dispose();
  }

  _DayChoice _choiceFor(DateTime today) {
    if (_day == null) return _DayChoice.none;
    if (_day == dayKey(today)) return _DayChoice.today;
    if (_day == dayKey(today.add(const Duration(days: 1)))) return _DayChoice.tomorrow;
    return _DayChoice.pick;
  }

  Future<void> _chooseDay(_DayChoice choice, DateTime today) async {
    switch (choice) {
      case _DayChoice.today:
        setState(() => _day = dayKey(today));
      case _DayChoice.tomorrow:
        setState(() => _day = dayKey(today.add(const Duration(days: 1))));
      case _DayChoice.none:
        setState(() => _day = null);
      case _DayChoice.pick:
        final picked = await showDatePicker(
          context: context,
          initialDate: _day == null ? today : parseDay(_day!),
          firstDate: DateTime(today.year - 1),
          lastDate: DateTime(today.year + 5),
        );
        if (picked != null) setState(() => _day = dayKey(picked));
    }
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    await ref.read(taskRepositoryProvider).update(
          widget.task.id,
          TasksCompanion(
            title: Value(title),
            notes: Value(_notes.text.trim()),
            day: Value(_day),
            priority: Value(_priority),
          ),
        );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    await ref.read(taskRepositoryProvider).delete(widget.task.id);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _addSubtask(String text) async {
    final title = text.trim();
    if (title.isEmpty) return;
    _newSubtask.clear();
    await ref.read(taskRepositoryProvider).addSubtask(widget.task.id, title);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final today = ref.watch(todayProvider);
    final repo = ref.read(taskRepositoryProvider);
    final subtasks = ref.watch(subtasksProvider(widget.task.id)).value ?? const <Subtask>[];
    final label = AppText.label.copyWith(color: c.muted);
    const dayLabels = {
      _DayChoice.today: 'Today',
      _DayChoice.tomorrow: 'Tomorrow',
      _DayChoice.pick: 'Pick date',
      _DayChoice.none: 'No date',
    };
    final choice = _choiceFor(today);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                style: AppText.h1.copyWith(color: c.text),
                decoration: const InputDecoration(hintText: 'Task title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notes,
                minLines: 2,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                style: AppText.body.copyWith(color: c.text),
                decoration: const InputDecoration(hintText: 'Notes'),
              ),
              const SizedBox(height: 16),
              Text('DAY', style: label),
              const SizedBox(height: 8),
              ChoiceChips<_DayChoice>(
                options: _DayChoice.values,
                selected: {choice},
                labelOf: (d) => d == _DayChoice.pick && choice == _DayChoice.pick
                    ? _day!
                    : dayLabels[d]!,
                onTap: (d) => _chooseDay(d, today),
              ),
              const SizedBox(height: 16),
              Text('PRIORITY', style: label),
              const SizedBox(height: 8),
              ChoiceChips<int>(
                options: const [0, 1, 2, 3],
                selected: {_priority},
                labelOf: (p) => priorityLabels[p],
                onTap: (p) => setState(() => _priority = p),
              ),
              const SizedBox(height: 16),
              Text('SUBTASKS', style: label),
              for (final s in subtasks)
                Row(children: [
                  NCheckbox(label: s.title, value: s.done, onChanged: (v) => repo.setSubtaskDone(s.id, v)),
                  Expanded(
                    child: Text(
                      s.title,
                      style: AppText.body.copyWith(
                        color: s.done ? c.muted : c.text,
                        decoration: s.done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove subtask',
                    icon: Icon(LucideIcons.x, size: 16, color: c.muted),
                    onPressed: () => repo.deleteSubtask(s.id),
                  ),
                ]),
              Row(children: [
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(LucideIcons.plus, size: 16, color: c.muted),
                ),
                Expanded(
                  child: TextField(
                    controller: _newSubtask,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(hintText: 'Add a subtask'),
                    onSubmitted: _addSubtask,
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              Row(children: [
                TextButton.icon(
                  onPressed: _delete,
                  icon: Icon(LucideIcons.trash2, size: 16, color: c.tag(TagColor.red).foreground),
                  label: Text('Delete',
                      style: AppText.bodyMedium.copyWith(color: c.tag(TagColor.red).foreground)),
                ),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.text,
                    foregroundColor: c.background,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: _save,
                  child: const Text('Save'),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/tasks.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../providers.dart';
import 'task_detail_sheet.dart';

const _statusLabels = {TaskStatus.todo: 'To do', TaskStatus.doing: 'Doing', TaskStatus.done: 'Done'};

/// Tasks as three columns by status. Long-press a card to drag it, or tap the arrow to move it on.
class TaskBoard extends ConsumerWidget {
  const TaskBoard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final weekAgo = DateTime(today.year, today.month, today.day - 7);
    final tasks = ref.watch(allTasksProvider).value ?? const <Task>[];
    List<Task> column(TaskStatus s) => tasks
        .where((t) => t.status == s)
        // Only last week's finished tasks, so Done stays short.
        .where((t) => s != TaskStatus.done || (t.completedAt?.toLocal().isAfter(weekAgo) ?? false))
        .toList();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final s in TaskStatus.values) _Column(status: s, tasks: column(s)),
      ]),
    );
  }
}

class _Column extends ConsumerWidget {
  const _Column({required this.status, required this.tasks});

  final TaskStatus status;
  final List<Task> tasks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return DragTarget<Task>(
      onWillAcceptWithDetails: (d) => d.data.status != status,
      onAcceptWithDetails: (d) => ref.read(taskRepositoryProvider).setStatus(d.data.id, status),
      builder: (context, candidates, _) => Container(
        width: 250,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(8),
        constraints: const BoxConstraints(minHeight: 160),
        decoration: BoxDecoration(
          color: candidates.isNotEmpty ? c.hover : c.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
            child: Text('${_statusLabels[status]!.toUpperCase()}  ${tasks.length}',
                style: AppText.label.copyWith(color: c.muted)),
          ),
          for (final t in tasks)
            LongPressDraggable<Task>(
              data: t,
              feedback: Material(
                color: Colors.transparent,
                child: SizedBox(width: 234, child: _Card(task: t, dragging: true)),
              ),
              childWhenDragging: Opacity(opacity: 0.4, child: _Card(task: t)),
              child: _Card(task: t),
            ),
        ]),
      ),
    );
  }
}

class _Card extends ConsumerWidget {
  const _Card({required this.task, this.dragging = false});

  final Task task;
  final bool dragging;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final next = switch (task.status) {
      TaskStatus.todo => TaskStatus.doing,
      TaskStatus.doing => TaskStatus.done,
      TaskStatus.done => null,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: dragging ? null : () => showTaskDetail(context, task),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 2, 8),
          decoration: BoxDecoration(
            color: c.background,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: c.border),
          ),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(task.title,
                    style: AppText.body.copyWith(
                      color: task.status == TaskStatus.done ? c.muted : c.text,
                      decoration: task.status == TaskStatus.done ? TextDecoration.lineThrough : null,
                    )),
                if (task.day != null)
                  Text(DateFormat('EEE d MMM').format(parseDay(task.day!)),
                      style: AppText.small.copyWith(color: c.muted)),
              ]),
            ),
            if (next != null && !dragging)
              IconButton(
                tooltip: 'Move to ${_statusLabels[next]}',
                visualDensity: VisualDensity.compact,
                icon: Icon(LucideIcons.arrowRight, size: 16, color: c.muted),
                onPressed: () => ref.read(taskRepositoryProvider).setStatus(task.id, next),
              ),
          ]),
        ),
      ),
    );
  }
}

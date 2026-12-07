import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/tasks.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/n_checkbox.dart';
import '../../../core/widgets/tag_chip.dart';
import '../providers.dart';

const priorityLabels = ['None', 'Low', 'Medium', 'High'];
const priorityColors = [TagColor.gray, TagColor.blue, TagColor.orange, TagColor.red];

/// One task row: checkbox, title, and small tags for priority and carry-over.
class TaskTile extends ConsumerWidget {
  const TaskTile({super.key, required this.task, this.today, this.onTap});

  final Task task;

  /// When given, a task planned for an earlier day shows a "Carried over" tag.
  final DateTime? today;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final done = task.status == TaskStatus.done;
    final carried = !done &&
        today != null &&
        task.day != null &&
        parseDay(task.day!).isBefore(dateOnly(today!));
    final subs = ref.watch(subtasksProvider(task.id)).value ?? const [];
    final subsDone = subs.where((s) => s.done).length;

    final tile = InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NCheckbox(
              label: task.title,
              value: done,
              onChanged: (v) => ref
                  .read(taskRepositoryProvider)
                  .setStatus(task.id, v ? TaskStatus.done : TaskStatus.todo),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: AppText.body.copyWith(
                        color: done ? c.muted : c.text,
                        decoration: done ? TextDecoration.lineThrough : null,
                        decorationColor: c.muted,
                      ),
                    ),
                    if (carried || task.priority > 0 || subs.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (task.priority > 0)
                              TagChip(
                                label: priorityLabels[task.priority],
                                color: priorityColors[task.priority],
                              ),
                            if (carried) const TagChip(label: 'Carried over', color: TagColor.yellow),
                            if (subs.isNotEmpty)
                              Text('$subsDone/${subs.length}',
                                  style: AppText.mono.copyWith(color: c.muted, fontSize: 12)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final repo = ref.read(taskRepositoryProvider);
    final DateTime todayDate = today ?? ref.read(todayProvider);
    SlidableAction action(String label, IconData icon, TagColor color, VoidCallback onPressed) => SlidableAction(
          onPressed: (_) => onPressed(),
          backgroundColor: c.tag(color).background,
          foregroundColor: c.tag(color).foreground,
          icon: icon,
          label: label,
        );

    void toggleDone() => repo.setStatus(task.id, done ? TaskStatus.todo : TaskStatus.done);
    void toTomorrow() => repo.schedule(task.id, dayKey(todayDate.add(const Duration(days: 1))));
    void toSomeday() => repo.schedule(task.id, null);

    // Swipe right to complete; swipe left to push it to tomorrow or the backlog.
    // Screen readers cannot swipe rows, so the same actions are offered as custom actions.
    return Slidable(
      key: ValueKey(task.id),
      startActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.25,
        children: [
          action(done ? 'Undo' : 'Done', done ? LucideIcons.undo2 : LucideIcons.check, TagColor.green, toggleDone),
        ],
      ),
      endActionPane: done
          ? null
          : ActionPane(
              motion: const DrawerMotion(),
              extentRatio: 0.5,
              children: [
                action('Tomorrow', LucideIcons.calendarArrowUp, TagColor.blue, toTomorrow),
                action('Someday', LucideIcons.inbox, TagColor.gray, toSomeday),
              ],
            ),
      child: Semantics(
        customSemanticsActions: {
          CustomSemanticsAction(label: done ? 'Mark not done' : 'Mark done'): toggleDone,
          if (!done) ...{
            const CustomSemanticsAction(label: 'Move to tomorrow'): toTomorrow,
            const CustomSemanticsAction(label: 'Move to someday'): toSomeday,
          },
        },
        child: tile,
      ),
    );
  }
}

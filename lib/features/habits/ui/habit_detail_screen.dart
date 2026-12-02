import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/habits.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/heatmap_grid.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../domain/habit_logic.dart';
import '../providers.dart';
import 'habit_form_sheet.dart';

class HabitDetailScreen extends ConsumerWidget {
  const HabitDetailScreen({super.key, required this.habitId});
  final String habitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habit = ref.watch(habitProvider(habitId)).value;
    if (habit == null) {
      return const SubPageScaffold(
        children: [EmptyState(icon: LucideIcons.circleCheck, message: 'This habit no longer exists.')],
      );
    }

    final c = context.colors;
    final today = ref.watch(todayProvider);
    final logs = ref.watch(habitLogsProvider(habitId)).value ?? const <String, double>{};
    final streak = computeStreak(habit, logs, today);
    final rate = completionRate(habit, logs, today);
    final tag = c.tag(TagColor.values[habit.color.clamp(0, TagColor.values.length - 1)]);
    final repo = ref.read(habitRepositoryProvider);
    final archived = habit.archivedAt != null;
    final unit = streak.inWeeks ? 'wk' : 'd';

    final intensity = {
      for (final e in logs.entries) e.key: dayProgress(habit, e.value),
    };

    return SubPageScaffold(
      actions: [
        IconButton(
          tooltip: 'Edit habit',
          icon: const Icon(LucideIcons.pencil, size: 18),
          onPressed: () => showHabitForm(context, habit: habit),
        ),
      ],
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Row(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: tag.background, borderRadius: BorderRadius.circular(10)),
              child: Icon(iconFor(habit.icon), color: tag.foreground, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(child: Text(habit.name, style: AppText.pageTitle.copyWith(color: c.text, fontSize: 26))),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Expanded(child: StatTile(value: '${streak.current}$unit', label: 'Current streak')),
            Expanded(child: StatTile(value: '${streak.best}$unit', label: 'Best streak')),
            Expanded(child: StatTile(value: '${(rate * 100).round()}%', label: 'Last 30 days')),
          ]),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text('Last 20 weeks', style: AppText.h3.copyWith(color: c.text)),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: HeatmapGrid(intensity: intensity, end: today, color: tag.foreground),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            _describe(habit),
            style: AppText.small.copyWith(color: c.muted),
          ),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: OutlinedButton.icon(
            onPressed: () async {
              if (archived) {
                await repo.unarchive(habit.id);
              } else {
                await repo.archive(habit.id);
              }
              if (context.mounted) context.pop();
            },
            icon: Icon(archived ? LucideIcons.archiveRestore : LucideIcons.archive, size: 16),
            label: Text(archived ? 'Restore habit' : 'Archive habit'),
            style: OutlinedButton.styleFrom(
              foregroundColor: c.text,
              side: BorderSide(color: c.border),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
          ),
        ),
      ],
    );
  }

  static String _describe(Habit h) {
    final what = switch (h.type) {
      HabitType.check => 'Yes / no',
      HabitType.count => 'Count to ${h.target.toInt()}${h.unit.isEmpty ? '' : ' ${h.unit}'}',
      HabitType.duration => '${h.target.toInt()} minutes',
      HabitType.avoid => 'Avoid',
    };
    final when = switch (h.frequency) {
      HabitFrequency.daily => 'every day',
      HabitFrequency.weekdays => 'on chosen days',
      HabitFrequency.perWeek => '${h.perWeek} times a week',
    };
    return '$what, $when';
  }
}

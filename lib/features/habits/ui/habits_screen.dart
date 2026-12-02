import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../../core/widgets/toggle_section.dart';
import '../domain/habit_logic.dart';
import '../providers.dart';
import 'habit_form_sheet.dart';

/// Every habit with its streak and 30-day rate. Tap one for its history.
class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(activeHabitsProvider).value ?? const <Habit>[];
    final archived = ref.watch(archivedHabitsProvider).value ?? const <Habit>[];

    return SubPageScaffold(
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add habit',
        onPressed: () => showHabitForm(context),
        child: const Icon(LucideIcons.plus),
      ),
      children: [
        const PageHeader(title: 'Habits', icon: LucideIcons.circleCheck),
        if (habits.isEmpty)
          const EmptyState(
            icon: LucideIcons.circleCheck,
            message: 'No habits yet.\nTap + to create your first one.',
          )
        else
          for (final h in habits) _HabitRow(habit: h),
        if (archived.isNotEmpty)
          ToggleSection(
            title: 'Archived (${archived.length})',
            initiallyOpen: false,
            child: Column(children: [for (final h in archived) _HabitRow(habit: h)]),
          ),
      ],
    );
  }
}

class _HabitRow extends ConsumerWidget {
  const _HabitRow({required this.habit});
  final Habit habit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final today = ref.watch(todayProvider);
    final logs = ref.watch(habitLogsProvider(habit.id)).value ?? const <String, double>{};
    final streak = computeStreak(habit, logs, today);
    final rate = completionRate(habit, logs, today);
    final tag = c.tag(TagColor.values[habit.color.clamp(0, TagColor.values.length - 1)]);

    return InkWell(
      onTap: () => context.push('/track/habits/${habit.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: tag.background, borderRadius: BorderRadius.circular(6)),
            child: Icon(iconFor(habit.icon), size: 18, color: tag.foreground),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(habit.name, style: AppText.bodyMedium.copyWith(color: c.text)),
          ),
          Text(
            '${streak.current}${streak.inWeeks ? 'w' : 'd'} · ${(rate * 100).round()}%',
            style: AppText.mono.copyWith(color: c.muted, fontSize: 12),
          ),
          const SizedBox(width: 6),
          Icon(LucideIcons.chevronRight, size: 16, color: c.muted),
        ]),
      ),
    );
  }
}

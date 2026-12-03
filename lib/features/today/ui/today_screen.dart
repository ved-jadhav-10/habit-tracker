import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/tasks.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/progress_bar.dart';
import '../../../core/widgets/toggle_section.dart';
import '../../habits/domain/habit_logic.dart';
import '../../habits/providers.dart';
import '../../habits/ui/habit_form_sheet.dart';
import '../../habits/ui/habit_tile.dart';
import '../../tasks/providers.dart';
import 'mood_card.dart';
import 'quick_add_sheet.dart';
import 'today_cards.dart';
import '../../tasks/ui/plan_my_day_sheet.dart';
import '../../tasks/ui/quick_add_task.dart';
import '../../tasks/ui/task_tile.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final key = ref.watch(todayKeyProvider);
    final habits = (ref.watch(activeHabitsProvider).value ?? const <Habit>[])
        .where((h) => isScheduled(h, today))
        .toList();
    final values = ref.watch(habitDayLogsProvider(key)).value ?? const <String, double>{};
    final tasks = ref.watch(tasksForDayProvider(key)).value ?? const <Task>[];

    final habitsDone = habits.where((h) => isDayOk(h, values[h.id] ?? 0)).length;
    final tasksDone = tasks.where((t) => t.status == TaskStatus.done).length;
    final total = habits.length + tasks.length;
    final done = habitsDone + tasksDone;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add',
        onPressed: () => showQuickAdd(context),
        child: const Icon(LucideIcons.plus),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            PageHeader(
              title: 'Today',
              icon: LucideIcons.sun,
              subtitle: DateFormat('EEEE, d MMMM').format(today),
              trailing: IconButton(
                tooltip: 'Settings',
                icon: Icon(LucideIcons.settings, size: 20, color: context.colors.muted),
                onPressed: () => context.push('/settings'),
              ),
            ),
            if (total > 0) _Score(done: done, total: total),
            MoodCard(day: key),
            const TodayTimersCard(),
            TodayWorkoutCard(today: today),
            TodayFoodCard(day: key),
            TodaySleepCard(today: today),
            TodayEvents(day: today),
            ToggleSection(
              title: 'Habits',
              trailing: _AddButton(label: 'Add habit', onTap: () => showHabitForm(context)),
              child: habits.isEmpty
                  ? const EmptyState(icon: LucideIcons.circleCheck, message: 'No habits for today.\nTap + to add one.')
                  : Column(
                      children: [
                        for (final h in habits)
                          HabitTile(
                            habit: h,
                            day: today,
                            onTap: () => showHabitForm(context, habit: h),
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 8),
            ToggleSection(
              title: 'Tasks',
              trailing: const PlanMyDayButton(),
              child: Column(
                children: [
                  for (final t in tasks) TaskTile(task: t, today: today),
                  QuickAddTask(day: key),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Score extends StatelessWidget {
  const _Score({required this.done, required this.total});
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('$done/$total', style: AppText.mono.copyWith(color: c.text)),
              const SizedBox(width: 8),
              Text('done today', style: AppText.small.copyWith(color: c.muted)),
            ],
          ),
          const SizedBox(height: 8),
          ProgressBar(value: total == 0 ? 0 : done / total),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(LucideIcons.plus, size: 18, color: context.colors.muted),
        ),
      ),
    );
  }
}

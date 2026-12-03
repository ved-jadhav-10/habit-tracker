import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/progress_bar.dart';
import '../../fasting/domain/fasting_logic.dart';
import '../../fasting/providers.dart';
import '../../focus/domain/focus_logic.dart';
import '../../focus/providers.dart';
import '../../food/domain/nutrition.dart';
import '../../food/providers.dart';
import '../../schedule/domain/event_logic.dart';
import '../../schedule/providers.dart';
import '../../schedule/ui/event_form_sheet.dart';
import '../../sleep/domain/sleep_logic.dart';
import '../../sleep/providers.dart';
import '../../sleep/ui/sleep_form_sheet.dart';
import '../../workouts/domain/workout_logic.dart';
import '../../workouts/providers.dart';

/// A tappable summary box used for the small Today cards.
class _Card extends StatelessWidget {
  const _Card({required this.icon, required this.title, required this.onTap, required this.child});

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: c.border),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 20, color: c.text),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: AppText.small.copyWith(color: c.muted)),
                const SizedBox(height: 2),
                child,
              ]),
            ),
            Icon(LucideIcons.chevronRight, size: 16, color: c.muted),
          ]),
        ),
      ),
    );
  }
}

/// Today's calendar events, one row each.
class TodayEvents extends ConsumerWidget {
  const TodayEvents({super.key, required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final events = eventsOn(ref.watch(allEventsProvider).value ?? const <Event>[], day);
    if (events.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      for (final e in events)
        InkWell(
          onTap: () => showEventForm(context, day: day, existing: e),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(children: [
              Icon(iconFor(e.icon), size: 18, color: c.tag(TagColor.values[e.color]).foreground),
              const SizedBox(width: 12),
              Expanded(child: Text(e.title, style: AppText.body.copyWith(color: c.text))),
              Text(formatRange(e), style: AppText.mono.copyWith(color: c.muted, fontSize: 12)),
            ]),
          ),
        ),
    ]);
  }
}

/// Calories so far today against the goal.
class TodayFoodCard extends ConsumerWidget {
  const TodayFoodCard({super.key, required this.day});

  final String day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final total = totalOf(ref.watch(foodDayProvider(day)).value ?? const <FoodEntry>[]);
    final goals = ref.watch(foodGoalsProvider);
    return _Card(
      icon: LucideIcons.utensils,
      title: 'Food',
      onTap: () => context.push('/track/food'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${whole(total.kcal)} of ${whole(goals.kcal)} kcal',
            style: AppText.bodyMedium.copyWith(color: c.text)),
        const SizedBox(height: 6),
        ProgressBar(value: goals.kcal == 0 ? 0 : total.kcal / goals.kcal, height: 4),
      ]),
    );
  }
}

/// Last night's sleep, or a nudge to log it.
class TodaySleepCard extends ConsumerWidget {
  const TodaySleepCard({super.key, required this.today});

  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final log = ref.watch(sleepForDayProvider(dayKey(today))).value;
    return _Card(
      icon: LucideIcons.bed,
      title: 'Sleep',
      onTap: () => showSleepForm(context, day: today, existing: log),
      child: Text(
        log == null ? 'Log last night' : '${formatHours(sleepHours(log))} last night',
        style: AppText.bodyMedium.copyWith(color: c.text),
      ),
    );
  }
}

/// The routine planned for today, or a workout already in progress.
class TodayWorkoutCard extends ConsumerWidget {
  const TodayWorkoutCard({super.key, required this.today});

  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final routines = ref.watch(routinesProvider).value ?? const [];
    final sessions = ref.watch(recentSessionsProvider).value ?? const <WorkoutSession>[];
    final planned = routines.where((r) => isPlannedOn(r.routine, today)).firstOrNull;
    final inProgress = sessions.where((s) => s.finishedAt == null).firstOrNull;
    final doneToday = sessions.any((s) => s.finishedAt != null && s.day == dayKey(today));

    if (inProgress == null && planned == null) return const SizedBox.shrink();
    final text = inProgress != null
        ? 'Resume ${inProgress.name}'
        : doneToday
            ? '${planned!.routine.name} done'
            : planned!.routine.name;
    return _Card(
      icon: LucideIcons.dumbbell,
      title: inProgress != null ? 'Workout in progress' : 'Workout planned',
      onTap: () => context.push('/track/workouts'),
      child: Text(text, style: AppText.bodyMedium.copyWith(color: c.text)),
    );
  }
}

/// A running fast or focus block, with a live clock. Hidden when neither is running.
class TodayTimersCard extends ConsumerWidget {
  const TodayTimersCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fast = ref.watch(activeFastProvider).value;
    final focus = ref.watch(activeFocusProvider).value;
    if (fast == null && focus == null) return const SizedBox.shrink();
    final c = context.colors;
    final now = currentTime(ref); // only ticks while something is running
    return Column(children: [
      if (focus != null)
        _Card(
          icon: LucideIcons.focus,
          title: focus.label.isEmpty ? 'Focusing' : 'Focusing on ${focus.label}',
          onTap: () => context.push('/track/focus'),
          child: Text('${formatClockLong(focusRemaining(focus, now))} left',
              style: AppText.bodyMedium.copyWith(color: c.text)),
        ),
      if (fast != null)
        _Card(
          icon: LucideIcons.hourglass,
          title: 'Fasting, goal ${fast.targetHours}h',
          onTap: () => context.push('/track/fasting'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(formatClockLong(fastLength(fast, now)), style: AppText.bodyMedium.copyWith(color: c.text)),
            const SizedBox(height: 6),
            ProgressBar(value: fastProgress(fast, now), height: 4),
          ]),
        ),
    ]);
  }
}

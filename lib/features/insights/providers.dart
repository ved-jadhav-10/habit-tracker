import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/settings/app_settings.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/today_provider.dart';
import '../body/providers.dart';
import '../fasting/providers.dart';
import '../focus/providers.dart';
import '../food/domain/nutrition.dart';
import '../food/providers.dart';
import '../habits/providers.dart';
import '../mood/providers.dart';
import '../sleep/providers.dart';
import '../tasks/providers.dart';
import '../workouts/providers.dart';
import 'domain/insights_logic.dart';

/// A week or month to summarise: [offset] periods back (negative) or forward from today's.
typedef PeriodKey = ({bool month, int offset});

final _habitLogsRangeProvider = StreamProvider.family<List<HabitLog>, PeriodKey>((ref, key) {
  final today = ref.watch(todayProvider);
  final range = periodRange(today, month: key.month, offset: key.offset);
  // Streaks need history, so always read back a year and a bit.
  final from = dayKey(DateTime(today.year, today.month, today.day - 400));
  return ref.watch(habitRepositoryProvider).watchRange(from, dayKey(range.to));
});

final _foodRangeProvider = StreamProvider.family<List<FoodEntry>, PeriodKey>((ref, key) {
  final range = periodRange(ref.watch(todayProvider), month: key.month, offset: key.offset);
  return ref.watch(foodRepositoryProvider).watchRange(dayKey(range.from), dayKey(range.to));
});

final _focusRangeProvider = StreamProvider.family<List<FocusSession>, PeriodKey>((ref, key) {
  final range = periodRange(ref.watch(todayProvider), month: key.month, offset: key.offset);
  return ref.watch(focusRepositoryProvider).watchRange(dayKey(range.from), dayKey(range.to));
});

/// Summary of the chosen week or month, rebuilt whenever any underlying data changes.
final insightsProvider = Provider.family<PeriodInsights, PeriodKey>((ref, key) {
  final today = ref.watch(todayProvider);
  final range = periodRange(today, month: key.month, offset: key.offset);
  final logs = ref.watch(_habitLogsRangeProvider(key)).value ?? const <HabitLog>[];
  final values = habitValues(logs);
  return computeInsights(
    from: range.from,
    to: range.to,
    today: today,
    habits: ref.watch(activeHabitsProvider).value ?? const [],
    values: values,
    allValues: values,
    tasks: ref.watch(allTasksProvider).value ?? const [],
    sleep: ref.watch(recentSleepProvider).value ?? const [],
    moods: ref.watch(recentMoodProvider).value ?? const [],
    food: ref.watch(_foodRangeProvider(key)).value ?? const [],
    body: ref.watch(bodyLogsProvider).value ?? const [],
    sessions: ref.watch(recentSessionsProvider).value ?? const [],
    sleepGoal: ref.watch(sleepGoalProvider),
    focus: ref.watch(_focusRangeProvider(key)).value ?? const [],
    fastLog: ref.watch(fastHistoryProvider).value ?? const [],
  );
});

/// Habit completion by day for the heatmap and grids, from the same data as [insightsProvider].
final correlationsProvider = Provider<({Correlation? sleepMood, Correlation? workoutMood})>((ref) {
  final moods = ref.watch(recentMoodProvider).value ?? const <MoodLog>[];
  return (
    sleepMood: sleepMoodCorrelation(ref.watch(recentSleepProvider).value ?? const [], moods),
    workoutMood: workoutMoodCorrelation(ref.watch(recentSessionsProvider).value ?? const [], moods),
  );
});

/// Values by habit and day for the habit grid in the week view.
final habitGridValuesProvider = Provider.family<Map<String, Map<String, double>>, PeriodKey>(
  (ref, key) => habitValues(ref.watch(_habitLogsRangeProvider(key)).value ?? const []),
);

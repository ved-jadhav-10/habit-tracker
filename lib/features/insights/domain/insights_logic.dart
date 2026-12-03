import '../../../core/db/app_database.dart';
import '../../../core/db/tables/tasks.dart';
import '../../../core/utils/dates.dart';
import '../../body/domain/body_logic.dart';
import '../../fasting/domain/fasting_logic.dart';
import '../../focus/domain/focus_logic.dart';
import '../../food/domain/nutrition.dart';
import '../../habits/domain/habit_logic.dart';
import '../../mood/domain/mood_logic.dart';
import '../../sleep/domain/sleep_logic.dart';

/// Everything the insights screen needs for one period, already summarised.
class PeriodInsights {
  const PeriodInsights({
    required this.days,
    required this.dayScores,
    required this.habitDone,
    required this.habitScheduled,
    required this.tasksDone,
    required this.workouts,
    required this.sleep,
    required this.mood,
    required this.avgKcal,
    required this.kcalDays,
    required this.weightChange,
    required this.topStreaks,
    this.focusMinutes = 0,
    this.fasts = 0,
    this.avgFastHours = 0,
  });

  /// The days of the period up to today, oldest first.
  final List<DateTime> days;

  /// Share of scheduled habits completed per day key (0..1). Days with no habits are absent.
  final Map<String, double> dayScores;
  final int habitDone;
  final int habitScheduled;
  final int tasksDone;
  final int workouts;
  final SleepStats sleep;
  final MoodStats mood;

  /// Mean calories over the days that have any food logged, or null.
  final double? avgKcal;
  final int kcalDays;
  final double? weightChange;
  final List<({Habit habit, Streak streak})> topStreaks;

  /// Minutes of finished focus blocks.
  final int focusMinutes;

  /// Fasts that ended in the period, and their average length.
  final int fasts;
  final double avgFastHours;

  double get habitRate => habitScheduled == 0 ? 0 : habitDone / habitScheduled;
}

/// Habit values keyed by habit id, then day key.
Map<String, Map<String, double>> habitValues(List<HabitLog> logs) {
  final out = <String, Map<String, double>>{};
  for (final l in logs) {
    (out[l.habitId] ??= {})[l.day] = l.value;
  }
  return out;
}

/// Summarises [from]..[to] (inclusive). Days after [today] are ignored.
PeriodInsights computeInsights({
  required DateTime from,
  required DateTime to,
  required DateTime today,
  required List<Habit> habits,
  required Map<String, Map<String, double>> values,
  Map<String, Map<String, double>> allValues = const {},
  required List<Task> tasks,
  required List<SleepLog> sleep,
  required List<MoodLog> moods,
  required List<FoodEntry> food,
  required List<BodyLog> body,
  required List<WorkoutSession> sessions,
  double sleepGoal = 8,
  List<FocusSession> focus = const [],
  List<Fast> fastLog = const [],
}) {
  final last = dateOnly(to).isAfter(dateOnly(today)) ? dateOnly(today) : dateOnly(to);
  final days = dateOnly(from).isAfter(last) ? <DateTime>[] : daysBetween(from, last);
  final fromKey = dayKey(from);
  final toKey = dayKey(last);
  bool inRange(String day) => day.compareTo(fromKey) >= 0 && day.compareTo(toKey) <= 0;

  final scores = <String, double>{};
  var done = 0, scheduled = 0;
  for (final d in days) {
    final key = dayKey(d);
    var dayDone = 0, dayScheduled = 0;
    for (final h in habits) {
      // A habit can't be missed before it existed.
      if (dayOnlyOf(h.createdAt).isAfter(d)) continue;
      if (!isScheduled(h, d)) continue;
      dayScheduled++;
      if (isDayOk(h, values[h.id]?[key] ?? 0)) dayDone++;
    }
    if (dayScheduled > 0) {
      scores[key] = dayDone / dayScheduled;
      done += dayDone;
      scheduled += dayScheduled;
    }
  }

  final tasksDone = tasks.where((t) {
    final at = t.completedAt;
    return t.status == TaskStatus.done && at != null && inRange(dayKey(at.toLocal()));
  }).length;

  final foodByDay = <String, double>{};
  for (final e in food) {
    if (inRange(e.log.day)) foodByDay[e.log.day] = (foodByDay[e.log.day] ?? 0) + e.kcal;
  }
  final kcalTotals = foodByDay.values.where((k) => k > 0).toList();

  final periodFasts = fastLog.where((f) => f.endedAt != null && inRange(dayKey(f.endedAt!))).toList();
  final fastHours = [for (final f in periodFasts) fastLength(f, f.endedAt!).inMinutes / 60];

  final streaks = [
    for (final h in habits) (habit: h, streak: computeStreak(h, allValues[h.id] ?? values[h.id] ?? const {}, today)),
  ]..sort((a, b) => b.streak.current.compareTo(a.streak.current));

  return PeriodInsights(
    days: days,
    dayScores: scores,
    habitDone: done,
    habitScheduled: scheduled,
    tasksDone: tasksDone,
    workouts: sessions.where((s) => s.finishedAt != null && inRange(s.day)).length,
    sleep: computeSleepStats(sleep.where((l) => inRange(l.day)).toList(), goalHours: sleepGoal),
    mood: computeMoodStats(moods.where((l) => inRange(l.day)).toList()),
    avgKcal: kcalTotals.isEmpty ? null : kcalTotals.reduce((a, b) => a + b) / kcalTotals.length,
    kcalDays: kcalTotals.length,
    weightChange: weightChange(body.where((l) => inRange(l.day)).toList()),
    topStreaks: streaks.where((s) => s.streak.current > 0).take(3).toList(),
    focusMinutes: totalFocus(focus.where((s) => s.endedAt != null && inRange(s.day))),
    fasts: periodFasts.length,
    avgFastHours: fastHours.isEmpty ? 0 : fastHours.reduce((a, b) => a + b) / fastHours.length,
  );
}

DateTime dayOnlyOf(DateTime utc) => dateOnly(utc.toLocal());

/// A simple "when X, Y" comparison over all history.
class Correlation {
  const Correlation({required this.withValue, required this.withoutValue, required this.withDays, required this.withoutDays});

  final double withValue;
  final double withoutValue;
  final int withDays;
  final int withoutDays;

  double get difference => withValue - withoutValue;
}

/// Average mood on days after a night of at least [hours] of sleep versus shorter nights.
/// Needs at least [minDays] in each group, otherwise null.
Correlation? sleepMoodCorrelation(
  List<SleepLog> sleep,
  List<MoodLog> moods, {
  double hours = 7,
  int minDays = 3,
}) {
  final moodByDay = {for (final m in moods) if (m.mood > 0) m.day: m.mood};
  final good = <int>[], poor = <int>[];
  for (final s in sleep) {
    final mood = moodByDay[s.day];
    if (mood == null) continue;
    (sleepHours(s) >= hours ? good : poor).add(mood);
  }
  if (good.length < minDays || poor.length < minDays) return null;
  double mean(List<int> v) => v.reduce((a, b) => a + b) / v.length;
  return Correlation(
    withValue: mean(good),
    withoutValue: mean(poor),
    withDays: good.length,
    withoutDays: poor.length,
  );
}

/// Average mood on days with a finished workout versus days without.
Correlation? workoutMoodCorrelation(
  List<WorkoutSession> sessions,
  List<MoodLog> moods, {
  int minDays = 3,
}) {
  final trained = {for (final s in sessions) if (s.finishedAt != null) s.day};
  final yes = <int>[], no = <int>[];
  for (final m in moods) {
    if (m.mood == 0) continue;
    (trained.contains(m.day) ? yes : no).add(m.mood);
  }
  if (yes.length < minDays || no.length < minDays) return null;
  double mean(List<int> v) => v.reduce((a, b) => a + b) / v.length;
  return Correlation(withValue: mean(yes), withoutValue: mean(no), withDays: yes.length, withoutDays: no.length);
}

/// Start and end of the week or month that contains [anchor], shifted by [offset] periods.
({DateTime from, DateTime to}) periodRange(DateTime anchor, {required bool month, int offset = 0}) {
  if (month) {
    final first = DateTime(anchor.year, anchor.month + offset, 1);
    return (from: first, to: endOfMonth(first));
  }
  final start = startOfWeek(DateTime(anchor.year, anchor.month, anchor.day + 7 * offset));
  return (from: start, to: DateTime(start.year, start.month, start.day + 6));
}

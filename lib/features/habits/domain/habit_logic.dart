import '../../../core/db/app_database.dart';
import '../../../core/db/tables/habits.dart';
import '../../../core/utils/dates.dart';

/// Streak length in [unit]s (days, or weeks for per-week habits).
class Streak {
  const Streak({required this.current, required this.best, required this.inWeeks});
  final int current;
  final int best;
  final bool inWeeks;
}

/// Is the habit expected on this day? Per-week habits can be done on any day.
bool isScheduled(Habit h, DateTime day) {
  switch (h.frequency) {
    case HabitFrequency.daily:
    case HabitFrequency.perWeek:
      return true;
    case HabitFrequency.weekdays:
      return h.weekdayMask & (1 << (day.weekday - 1)) != 0;
  }
}

/// How much counts as done: 1 for a plain check habit, else the target.
double _goal(Habit h) => h.type == HabitType.check ? 1 : h.target;

/// Did the logged [value] meet the goal for the day?
/// For avoid habits, logging anything means a slip.
bool isDayOk(Habit h, double value) =>
    h.type == HabitType.avoid ? value <= 0 : value >= _goal(h);

/// 0..1 progress for a day, for progress rings and bars.
double dayProgress(Habit h, double value) {
  if (h.type == HabitType.avoid) return value <= 0 ? 1 : 0;
  final goal = _goal(h);
  return goal <= 0 ? 1 : (value / goal).clamp(0.0, 1.0);
}

/// Current and best streaks. [logs] maps day keys to logged values.
Streak computeStreak(Habit h, Map<String, double> logs, DateTime today) {
  final now = dateOnly(today);
  final created = dateOnly(h.createdAt.toLocal());
  var floor = created;
  if (h.type != HabitType.avoid) {
    for (final k in logs.keys) {
      final d = parseDay(k);
      if (d.isBefore(floor)) floor = d;
    }
  }
  return h.frequency == HabitFrequency.perWeek
      ? _weekly(h, logs, now, floor)
      : _daily(h, logs, now, floor);
}

DateTime _prev(DateTime d) => DateTime(d.year, d.month, d.day - 1);

Streak _daily(Habit h, Map<String, double> logs, DateTime today, DateTime floor) {
  bool ok(DateTime d) => isDayOk(h, logs[dayKey(d)] ?? 0);

  // Today still pending does not break the streak.
  var d = today;
  if (h.type != HabitType.avoid && isScheduled(h, d) && !ok(d)) d = _prev(d);
  var current = 0;
  for (; !d.isBefore(floor); d = _prev(d)) {
    if (!isScheduled(h, d)) continue;
    if (!ok(d)) break;
    current++;
  }

  var best = 0, run = 0;
  for (final day in daysBetween(floor, today)) {
    if (!isScheduled(h, day)) continue;
    final pendingToday = isSameDay(day, today) && h.type != HabitType.avoid && !ok(day);
    if (pendingToday) continue;
    if (ok(day)) {
      run++;
      if (run > best) best = run;
    } else {
      run = 0;
    }
  }
  return Streak(current: current, best: best, inWeeks: false);
}

Streak _weekly(Habit h, Map<String, double> logs, DateTime today, DateTime floor) {
  bool weekOk(DateTime monday) {
    var count = 0;
    for (var i = 0; i < 7; i++) {
      final day = DateTime(monday.year, monday.month, monday.day + i);
      if (isDayOk(h, logs[dayKey(day)] ?? 0)) count++;
    }
    return count >= h.perWeek;
  }

  DateTime prevWeek(DateTime m) => DateTime(m.year, m.month, m.day - 7);

  final thisWeek = startOfWeek(today);
  final firstWeek = startOfWeek(floor);

  var w = thisWeek;
  if (!weekOk(w)) w = prevWeek(w); // the current week is still in progress
  var current = 0;
  for (; !w.isBefore(firstWeek) && weekOk(w); w = prevWeek(w)) {
    current++;
  }

  var best = 0, run = 0;
  for (var m = firstWeek; !m.isAfter(thisWeek); m = DateTime(m.year, m.month, m.day + 7)) {
    if (weekOk(m)) {
      run++;
      if (run > best) best = run;
    } else if (!isSameDay(m, thisWeek)) {
      run = 0;
    }
  }
  return Streak(current: current, best: best, inWeeks: true);
}

/// Share of scheduled days in the last [days] days (ending today) that were
/// completed, from 0 to 1. Today is skipped while it is still pending.
/// Per-week habits are measured by how many weeks reached their target.
double completionRate(Habit h, Map<String, double> logs, DateTime today, {int days = 30}) {
  final now = dateOnly(today);
  final created = dateOnly(h.createdAt.toLocal());
  var start = DateTime(now.year, now.month, now.day - (days - 1));
  if (start.isBefore(created)) start = created;
  if (start.isAfter(now)) return 0;

  var scheduled = 0, ok = 0;
  for (final day in daysBetween(start, now)) {
    if (!isScheduled(h, day)) continue;
    final good = isDayOk(h, logs[dayKey(day)] ?? 0);
    if (isSameDay(day, now) && !good && h.type != HabitType.avoid) continue;
    scheduled++;
    if (good) ok++;
  }
  if (h.frequency == HabitFrequency.perWeek) {
    // Compare days done with the number of days the weekly target asks for.
    final weeks = (daysBetween(start, now).length / 7).clamp(1, 1000);
    final wanted = (h.perWeek * weeks).ceil();
    return wanted == 0 ? 0 : (ok / wanted).clamp(0.0, 1.0);
  }
  return scheduled == 0 ? 0 : ok / scheduled;
}

/// How much the + and - buttons change a count or duration habit.
double stepFor(Habit h) {
  if (h.type == HabitType.duration) return h.target >= 60 ? 10 : 5;
  if (h.target >= 5000) return 500;
  if (h.target >= 1000) return 100;
  if (h.target >= 100) return 10;
  if (h.target >= 30) return 5;
  return 1;
}

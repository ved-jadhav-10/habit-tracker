import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/tables/habits.dart';
import 'package:habit_tracker/features/habits/domain/habit_logic.dart';

final _today = DateTime(2026, 12, 2); // a Wednesday

Habit _habit({
  HabitType type = HabitType.check,
  double target = 1,
  HabitFrequency frequency = HabitFrequency.daily,
  int mask = 127,
  int perWeek = 3,
  DateTime? created,
}) {
  final at = created ?? DateTime(2026, 11, 1);
  return Habit(
    id: 'h', createdAt: at.toUtc(), updatedAt: at.toUtc(), name: 'x', icon: 'star',
    color: 0, type: type, target: target, unit: '', frequency: frequency,
    weekdayMask: mask, perWeek: perWeek, sortOrder: 0,
  );
}

Map<String, double> _days(List<String> keys, [double v = 1]) => {for (final k in keys) k: v};

void main() {
  completionRateTests();
  stepTests();
  test('daily streak counts back from today when today is done', () {
    final logs = _days(['2026-12-02', '2026-12-01', '2026-11-30']);
    expect(computeStreak(_habit(), logs, _today).current, 3);
  });

  test('a pending today does not break the streak', () {
    final logs = _days(['2026-12-01', '2026-11-30']);
    expect(computeStreak(_habit(), logs, _today).current, 2);
  });

  test('a missed day resets the streak but keeps the best', () {
    final logs = _days(['2026-12-02', '2026-11-30', '2026-11-29', '2026-11-28']);
    final s = computeStreak(_habit(), logs, _today);
    expect(s.current, 1);
    expect(s.best, 3);
  });

  test('count habits need the target to be reached', () {
    final h = _habit(type: HabitType.count, target: 8);
    expect(isDayOk(h, 7), isFalse);
    expect(isDayOk(h, 8), isTrue);
    expect(dayProgress(h, 4), 0.5);
  });

  test('weekday habits skip unscheduled days', () {
    // Mon, Wed, Fri only: bits 0, 2, 4.
    final h = _habit(frequency: HabitFrequency.weekdays, mask: 1 | 4 | 16);
    // Wed 2 Dec, Mon 30 Nov, Fri 27 Nov done. Tue/Thu not scheduled.
    final logs = _days(['2026-12-02', '2026-11-30', '2026-11-27']);
    expect(computeStreak(h, logs, _today).current, 3);
  });

  test('avoid habits: no log means success, a log is a slip', () {
    final h = _habit(type: HabitType.avoid, created: DateTime(2026, 11, 25));
    expect(computeStreak(h, {}, _today).current, 8); // 25 Nov .. 2 Dec
    expect(computeStreak(h, {'2026-11-30': 1}, _today).current, 2); // 1 and 2 Dec
  });

  test('per-week habits count weeks that reached the target', () {
    final h = _habit(frequency: HabitFrequency.perWeek, perWeek: 2, created: DateTime(2026, 11, 1));
    // Week of 23 Nov: 2 days done. Week of 16 Nov: 2 days done. Current week: 0 so far.
    final logs = _days(['2026-11-23', '2026-11-25', '2026-11-16', '2026-11-18']);
    final s = computeStreak(h, logs, _today);
    expect(s.inWeeks, isTrue);
    expect(s.current, 2);
  });

  test('a habit with no schedule does not loop forever', () {
    final h = _habit(frequency: HabitFrequency.weekdays, mask: 0);
    expect(computeStreak(h, {}, _today).current, 0);
  });
}

void completionRateTests() {
  group('completionRate', () {
    test('counts done days among scheduled days, ignoring a pending today', () {
      final h = _habit(created: DateTime(2026, 11, 25));
      // 25 Nov..1 Dec = 7 days, 4 done; today (2 Dec) pending is skipped.
      final logs = _days(['2026-11-25', '2026-11-26', '2026-11-28', '2026-12-01']);
      expect(completionRate(h, logs, _today), closeTo(4 / 7, 0.001));
    });

    test('unscheduled days are not counted against the habit', () {
      final h = _habit(frequency: HabitFrequency.weekdays, mask: 1, created: DateTime(2026, 11, 23));
      // Only Mondays: 23 Nov and 30 Nov. One done.
      expect(completionRate(h, _days(['2026-11-30']), _today), 0.5);
    });

    test('a habit made today has no history yet', () {
      expect(completionRate(_habit(created: DateTime(2026, 12, 2)), {}, _today), 0);
    });
  });
}

void stepTests() {
  test('step size scales with the target', () {
    expect(stepFor(_habit(type: HabitType.count, target: 8)), 1);
    expect(stepFor(_habit(type: HabitType.count, target: 50)), 5);
    expect(stepFor(_habit(type: HabitType.count, target: 2000)), 100);
    expect(stepFor(_habit(type: HabitType.count, target: 8000)), 500);
    expect(stepFor(_habit(type: HabitType.duration, target: 20)), 5);
    expect(stepFor(_habit(type: HabitType.duration, target: 90)), 10);
  });
}

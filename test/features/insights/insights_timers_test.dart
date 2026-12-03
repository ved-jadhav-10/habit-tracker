import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/features/insights/domain/insights_logic.dart';

final _at = DateTime(2026, 11, 1).toUtc();

void main() {
  test('week insights count focus time and fasts that ended in the week', () {
    FocusSession focus(String day, int h, int minutes) {
      final start = DateTime.parse('$day 0$h:00:00');
      return FocusSession(
        id: '$day$h', createdAt: _at, updatedAt: _at, day: day, startedAt: start,
        endedAt: start.add(Duration(minutes: minutes)), plannedMinutes: 25, label: '',
      );
    }

    Fast fast(DateTime start, int hours) => Fast(
          id: '$start', createdAt: _at, updatedAt: _at, startedAt: start,
          endedAt: start.add(Duration(hours: hours)), targetHours: 16,
        );

    final insights = computeInsights(
      from: DateTime(2026, 11, 30),
      to: DateTime(2026, 12, 6),
      today: DateTime(2026, 12, 2),
      habits: const [],
      values: const {},
      tasks: const [],
      sleep: const [],
      moods: const [],
      food: const [],
      body: const [],
      sessions: const [],
      focus: [focus('2026-12-01', 9, 25), focus('2026-12-02', 9, 10), focus('2026-11-20', 9, 25)],
      fastLog: [fast(DateTime(2026, 11, 30, 20), 16), fast(DateTime(2026, 12, 1, 20), 14), fast(DateTime(2026, 11, 10, 20), 16)],
    );
    expect(insights.focusMinutes, 35);
    expect(insights.fasts, 2);
    expect(insights.avgFastHours, 15);
  });
}

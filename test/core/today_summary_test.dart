import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/tables/events.dart';
import 'package:habit_tracker/core/db/tables/habits.dart';
import 'package:habit_tracker/core/db/tables/tasks.dart';
import 'package:habit_tracker/core/home_widget/today_summary.dart';

final _at = DateTime(2026, 11, 1).toUtc();

Habit _habit(String id) => Habit(
      id: id, createdAt: _at, updatedAt: _at, name: id, icon: 'star', color: 0, type: HabitType.check,
      target: 1, unit: '', frequency: HabitFrequency.daily, weekdayMask: 127, perWeek: 3, sortOrder: 0,
    );

Task _task(String id, TaskStatus status) => Task(
      id: id, createdAt: _at, updatedAt: _at, title: id, notes: '', status: status, priority: 0,
      day: '2026-12-02', sortOrder: 0,
    );

Event _event(String title, int start) => Event(
      id: title, createdAt: _at, updatedAt: _at, title: title, icon: 'calendar', color: 0, day: '2026-12-02',
      startMinute: start, endMinute: null, repeat: EventRepeat.none, repeatUntil: null, notes: '',
    );

void main() {
  test('summarises habits, tasks and the next event', () {
    final s = buildTodaySummary(
      now: DateTime(2026, 12, 2, 12, 30),
      habits: [_habit('a'), _habit('b'), _habit('c')],
      values: {'a': 1, 'b': 1},
      tasks: [_task('x', TaskStatus.done), _task('y', TaskStatus.todo)],
      events: [_event('Standup', 9 * 60), _event('Dentist', 14 * 60), _event('Gym', 18 * 60)],
    );
    expect(s.date, 'Wednesday, 2 December');
    expect(s.habits, '2 of 3 habits done');
    expect(s.tasks, '1 task left');
    expect(s.next, 'Next: 14:00 Dentist');
    expect(s.progress, 60);
  });

  test('empty day', () {
    final s = buildTodaySummary(now: DateTime(2026, 12, 2, 23));
    expect(s.habits, 'No habits today');
    expect(s.tasks, '');
    expect(s.next, '');
    expect(s.progress, 0);
  });
}

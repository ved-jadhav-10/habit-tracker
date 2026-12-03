import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/tables/events.dart';
import 'package:habit_tracker/core/db/tables/habits.dart';
import 'package:habit_tracker/core/db/tables/tasks.dart';
import 'package:habit_tracker/core/notifications/reminder_plan.dart';

final _at = DateTime(2026, 11, 1).toUtc();
// Wednesday 2 December 2026, 08:00.
final _now = DateTime(2026, 12, 2, 8);

Habit _habit(String name, int? reminder,
    {HabitType type = HabitType.check, HabitFrequency freq = HabitFrequency.daily, int mask = 127}) {
  return Habit(
    id: name, createdAt: _at, updatedAt: _at, name: name, icon: 'star', color: 0, type: type,
    target: type == HabitType.count ? 8 : 1, unit: type == HabitType.count ? 'glasses' : '',
    frequency: freq, weekdayMask: mask, perWeek: 3, sortOrder: 0, reminderMinutes: reminder,
  );
}

Event _event(String title, String day, int? start, {EventRepeat repeat = EventRepeat.none}) => Event(
      id: title, createdAt: _at, updatedAt: _at, title: title, icon: 'calendar', color: 0, day: day,
      startMinute: start, endMinute: null, repeat: repeat, repeatUntil: null, notes: '',
    );

Task _task(String title, String? day, int? start, {TaskStatus status = TaskStatus.todo}) => Task(
      id: title, createdAt: _at, updatedAt: _at, title: title, notes: '', status: status,
      priority: 0, day: day, startMinutes: start, sortOrder: 0,
    );

void main() {
  test('habit reminders repeat each scheduled day and skip past times', () {
    final plan = planReminders(now: _now, habits: [_habit('Read', 21 * 60), _habit('Early', 7 * 60)], days: 3);
    expect(plan.where((r) => r.title == 'Read').map((r) => r.at), [
      DateTime(2026, 12, 2, 21),
      DateTime(2026, 12, 3, 21),
      DateTime(2026, 12, 4, 21),
    ]);
    // 07:00 today has passed, so it starts tomorrow.
    expect(plan.where((r) => r.title == 'Early').first.at, DateTime(2026, 12, 3, 7));
  });

  test('habits without a reminder, off days, and ones already done today are left out', () {
    final weekdaysOnly = _habit('Gym', 18 * 60, freq: HabitFrequency.weekdays, mask: 1); // Mondays
    final water = _habit('Water', 12 * 60, type: HabitType.count);
    final plan = planReminders(
      now: _now,
      habits: [_habit('None', null), weekdaysOnly, water],
      todayValues: {'Water': 8},
      days: 7,
    );
    expect(plan.where((r) => r.title == 'None'), isEmpty);
    expect(plan.where((r) => r.title == 'Gym').map((r) => r.at), [DateTime(2026, 12, 7, 18)]);
    final waterTimes = plan.where((r) => r.title == 'Water').map((r) => r.at).toList();
    expect(waterTimes.first, DateTime(2026, 12, 3, 12));
    expect(plan.firstWhere((r) => r.title == 'Water').body, 'Goal: 8 glasses');
  });

  test('timed events and tasks remind ahead; all-day and done ones do not', () {
    final plan = planReminders(
      now: _now,
      events: [_event('Dentist', '2026-12-02', 10 * 60), _event('Holiday', '2026-12-02', null)],
      tasks: [
        _task('Call bank', '2026-12-02', 9 * 60),
        _task('Done already', '2026-12-02', 11 * 60, status: TaskStatus.done),
        _task('Backlog', null, null),
      ],
      eventLead: 30,
      days: 1,
    );
    expect(plan.map((r) => '${r.at.hour}:${r.at.minute} ${r.title}'), ['8:30 Call bank', '9:30 Dentist']);
    expect(plan.last.body, 'Starts at 10:00');
  });

  test('event reminders can be switched off and a check-in added', () {
    final plan = planReminders(
      now: _now,
      events: [_event('Standup', '2026-12-02', 9 * 60, repeat: EventRepeat.daily)],
      eventLead: null,
      checkIn: 21 * 60 + 30,
      days: 2,
    );
    expect(plan.map((r) => r.title), ['How was today?', 'How was today?']);
    expect(plan.first.at, DateTime(2026, 12, 2, 21, 30));
  });

  test('never plans more than the phone can hold, earliest first', () {
    final habits = [for (var i = 0; i < 20; i++) _habit('H$i', 9 * 60 + i)];
    final plan = planReminders(now: _now, habits: habits, days: 7);
    expect(plan.length, maxPendingReminders);
    for (var i = 1; i < plan.length; i++) {
      expect(plan[i].at.isBefore(plan[i - 1].at), isFalse);
    }
  });
}

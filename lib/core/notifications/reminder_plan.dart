import '../../features/fasting/domain/fasting_logic.dart';
import '../../features/focus/domain/focus_logic.dart';
import '../../features/habits/domain/habit_logic.dart';
import '../../features/schedule/domain/event_logic.dart';
import '../db/app_database.dart';
import '../db/tables/habits.dart';
import '../db/tables/tasks.dart';
import '../utils/dates.dart';

/// One notification to show at [at].
class PlannedReminder {
  const PlannedReminder({required this.at, required this.title, required this.body});

  final DateTime at;
  final String title;
  final String body;

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder && other.at == at && other.title == title && other.body == body;

  @override
  int get hashCode => Object.hash(at, title, body);

  @override
  String toString() => '$at $title: $body';
}

/// Most notifications iOS keeps pending at once is 64; stay under it.
const maxPendingReminders = 60;

/// Works out the next [days] days of notifications from the user's data.
///
/// Reminders are scheduled as one-off notifications and re-planned whenever the data
/// changes or the app opens, so edits and completed habits are always reflected.
/// [eventLead] is minutes before a timed event or task; null turns those off.
/// [checkIn] is minutes from midnight for a daily check-in, or null for none.
List<PlannedReminder> planReminders({
  required DateTime now,
  List<Habit> habits = const [],
  Map<String, double> todayValues = const {},
  List<Event> events = const [],
  List<Task> tasks = const [],
  int? eventLead = 10,
  int? checkIn,
  Fast? fast,
  FocusSession? focus,
  int days = 7,
}) {
  final out = <PlannedReminder>[];
  final today = DateTime(now.year, now.month, now.day);

  void add(DateTime at, String title, String body) {
    if (at.isAfter(now)) out.add(PlannedReminder(at: at, title: title, body: body));
  }

  for (var i = 0; i < days; i++) {
    final day = DateTime(today.year, today.month, today.day + i);
    DateTime at(int minutes) => DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60);

    for (final h in habits) {
      final minutes = h.reminderMinutes;
      if (minutes == null || h.archivedAt != null || !isScheduled(h, day)) continue;
      // Today's reminder is dropped once the habit is already done.
      if (i == 0 && h.type != HabitType.avoid && isDayOk(h, todayValues[h.id] ?? 0)) continue;
      add(at(minutes), h.name, _habitBody(h));
    }

    if (eventLead != null) {
      for (final e in eventsOn(events, day)) {
        final start = e.startMinute;
        if (start == null) continue;
        add(at(start).subtract(Duration(minutes: eventLead)), e.title,
            eventLead == 0 ? 'Starting now' : 'Starts at ${formatMinutes(start)}');
      }
      final key = dayKey(day);
      for (final t in tasks) {
        final start = t.startMinutes;
        if (start == null || t.day != key || t.status == TaskStatus.done) continue;
        add(at(start).subtract(Duration(minutes: eventLead)), t.title, 'Planned for ${formatMinutes(start)}');
      }
    }

    if (checkIn != null) add(at(checkIn), 'How was today?', 'Log your mood, sleep and habits.');
  }

  if (fast != null) add(fastGoalTime(fast), 'Fast complete', 'You reached ${fast.targetHours} hours.');
  if (focus != null) {
    add(focusEnd(focus), 'Focus block done', focus.label.isEmpty ? 'Time for a short break.' : focus.label);
  }

  out.sort((a, b) => a.at.compareTo(b.at));
  return out.take(maxPendingReminders).toList();
}

String _habitBody(Habit h) => switch (h.type) {
      HabitType.count => 'Goal: ${_n(h.target)} ${h.unit}'.trim(),
      HabitType.duration => 'Goal: ${_n(h.target)} minutes',
      HabitType.avoid => 'Stay on track today',
      HabitType.check => 'Time for your habit',
    };

String _n(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

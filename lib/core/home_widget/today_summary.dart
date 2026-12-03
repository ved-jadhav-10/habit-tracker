import 'package:intl/intl.dart';

import '../../features/habits/domain/habit_logic.dart';
import '../../features/schedule/domain/event_logic.dart';
import '../db/app_database.dart';
import '../db/tables/tasks.dart';

/// The text shown on the home-screen widget.
class TodaySummary {
  const TodaySummary({
    required this.date,
    required this.habits,
    required this.tasks,
    required this.next,
    required this.progress,
  });

  final String date;
  final String habits;
  final String tasks;
  final String next;

  /// Habits and tasks done today, 0 to 100.
  final int progress;

  Map<String, Object> toMap() => {'date': date, 'habits': habits, 'tasks': tasks, 'next': next, 'progress': progress};

  @override
  bool operator ==(Object other) => other is TodaySummary && other.toMap().toString() == toMap().toString();

  @override
  int get hashCode => toMap().toString().hashCode;
}

TodaySummary buildTodaySummary({
  required DateTime now,
  List<Habit> habits = const [],
  Map<String, double> values = const {},
  List<Task> tasks = const [],
  List<Event> events = const [],
}) {
  final today = DateTime(now.year, now.month, now.day);
  final scheduled = habits.where((h) => isScheduled(h, today)).toList();
  final habitsDone = scheduled.where((h) => isDayOk(h, values[h.id] ?? 0)).length;
  final tasksDone = tasks.where((t) => t.status == TaskStatus.done).length;
  final open = tasks.length - tasksDone;
  final total = scheduled.length + tasks.length;

  final minute = now.hour * 60 + now.minute;
  final upcoming = eventsOn(events, today).where((e) => e.startMinute != null && e.startMinute! >= minute);

  return TodaySummary(
    date: DateFormat('EEEE, d MMMM').format(now),
    habits: scheduled.isEmpty ? 'No habits today' : '$habitsDone of ${scheduled.length} habits done',
    tasks: tasks.isEmpty
        ? ''
        : open == 0
            ? 'All tasks done'
            : '$open ${open == 1 ? 'task' : 'tasks'} left',
    next: upcoming.isEmpty ? '' : 'Next: ${formatMinutes(upcoming.first.startMinute!)} ${upcoming.first.title}',
    progress: total == 0 ? 0 : ((habitsDone + tasksDone) * 100 / total).round(),
  );
}

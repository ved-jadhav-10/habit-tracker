import '../../../core/db/app_database.dart';
import '../../../core/db/tables/tasks.dart';
import '../../../core/utils/dates.dart';

/// Tasks sorted into the sections shown on the Plan tab.
class TaskGroups {
  const TaskGroups({
    required this.overdue,
    required this.today,
    required this.upcoming,
    required this.someday,
    required this.done,
  });

  final List<Task> overdue;
  final List<Task> today;
  final List<Task> upcoming;
  final List<Task> someday;
  final List<Task> done;
}

TaskGroups groupTasks(List<Task> tasks, DateTime today) {
  final todayKey = dayKey(today);
  final overdue = <Task>[], now = <Task>[], upcoming = <Task>[], someday = <Task>[], done = <Task>[];

  for (final t in tasks) {
    if (t.status == TaskStatus.done) {
      done.add(t);
    } else if (t.day == null) {
      someday.add(t);
    } else if (t.day!.compareTo(todayKey) < 0) {
      overdue.add(t);
    } else if (t.day == todayKey) {
      now.add(t);
    } else {
      upcoming.add(t);
    }
  }

  int byDay(Task a, Task b) => a.day!.compareTo(b.day!);
  overdue.sort(byDay);
  upcoming.sort(byDay);
  done.sort((a, b) => (b.completedAt ?? b.updatedAt).compareTo(a.completedAt ?? a.updatedAt));

  return TaskGroups(overdue: overdue, today: now, upcoming: upcoming, someday: someday, done: done);
}

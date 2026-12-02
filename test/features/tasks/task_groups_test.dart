import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/tables/tasks.dart';
import 'package:habit_tracker/features/tasks/domain/task_groups.dart';

Task _task(String title, {String? day, TaskStatus status = TaskStatus.todo, DateTime? completed}) {
  final at = DateTime(2026, 12, 1).toUtc();
  return Task(
    id: title, createdAt: at, updatedAt: at, title: title, notes: '', status: status,
    priority: 0, day: day, completedAt: completed, sortOrder: 0,
  );
}

void main() {
  test('tasks are sorted into overdue, today, upcoming, someday and done', () {
    final groups = groupTasks([
      _task('late', day: '2026-11-28'),
      _task('now', day: '2026-12-02'),
      _task('soon', day: '2026-12-05'),
      _task('sooner', day: '2026-12-03'),
      _task('later'),
      _task('finished', day: '2026-12-02', status: TaskStatus.done),
    ], DateTime(2026, 12, 2));

    expect(groups.overdue.map((t) => t.title), ['late']);
    expect(groups.today.map((t) => t.title), ['now']);
    expect(groups.upcoming.map((t) => t.title), ['sooner', 'soon']);
    expect(groups.someday.map((t) => t.title), ['later']);
    expect(groups.done.map((t) => t.title), ['finished']);
  });

  test('most recently completed tasks come first', () {
    final groups = groupTasks([
      _task('old', status: TaskStatus.done, completed: DateTime(2026, 11, 1)),
      _task('new', status: TaskStatus.done, completed: DateTime(2026, 12, 1)),
    ], DateTime(2026, 12, 2));

    expect(groups.done.map((t) => t.title), ['new', 'old']);
  });
}

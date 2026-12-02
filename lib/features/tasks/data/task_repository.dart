import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/common.dart';
import '../../../core/db/tables/tasks.dart';

class TaskRepository {
  TaskRepository(this._db);

  final AppDatabase _db;

  /// Every live task. Screens group and filter these in memory.
  Stream<List<Task>> watchAll() {
    final q = _db.select(_db.tasks)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);
    return q.watch();
  }

  /// Tasks planned for the day, plus unfinished ones from earlier days that
  /// roll over. Done tasks from earlier days are left out.
  Stream<List<Task>> watchForDay(String day) {
    final q = _db.select(_db.tasks)
      ..where((t) =>
          t.deletedAt.isNull() &
          t.day.isNotNull() &
          (t.day.equals(day) |
              (t.day.isSmallerThanValue(day) & t.status.equals(TaskStatus.done.name).not())))
      ..orderBy([
        (t) => OrderingTerm.asc(t.startMinutes),
        (t) => OrderingTerm.desc(t.priority),
        (t) => OrderingTerm.asc(t.sortOrder),
      ]);
    return q.watch();
  }

  Future<Task> create({
    required String title,
    String notes = '',
    String? day,
    String? dueDay,
    int priority = 0,
    String? listId,
    int? startMinutes,
    int? durationMinutes,
    String? recurrence,
  }) async {
    final last = await (_db.selectOnly(_db.tasks)..addColumns([_db.tasks.sortOrder.max()]))
        .map((r) => r.read(_db.tasks.sortOrder.max()))
        .getSingle();
    return _db.into(_db.tasks).insertReturning(TasksCompanion.insert(
          title: title,
          notes: Value(notes),
          day: Value(day),
          dueDay: Value(dueDay),
          priority: Value(priority),
          listId: Value(listId),
          startMinutes: Value(startMinutes),
          durationMinutes: Value(durationMinutes),
          recurrence: Value(recurrence),
          sortOrder: Value((last ?? -1) + 1),
        ));
  }

  Future<void> update(String id, TasksCompanion changes) {
    return (_db.update(_db.tasks)..where((t) => t.id.equals(id)))
        .write(changes.copyWith(updatedAt: Value(utcNow())));
  }

  Future<void> setStatus(String id, TaskStatus status) => update(
        id,
        TasksCompanion(
          status: Value(status),
          completedAt: Value(status == TaskStatus.done ? utcNow() : null),
        ),
      );

  /// Plans a task for a day; null sends it back to the backlog.
  Future<void> schedule(String id, String? day) => update(id, TasksCompanion(day: Value(day)));

  Future<void> delete(String id) => update(id, TasksCompanion(deletedAt: Value(utcNow())));

  // Subtasks

  Stream<List<Subtask>> watchSubtasks(String taskId) {
    final q = _db.select(_db.subtasks)
      ..where((s) => s.taskId.equals(taskId) & s.deletedAt.isNull())
      ..orderBy([(s) => OrderingTerm.asc(s.sortOrder), (s) => OrderingTerm.asc(s.createdAt)]);
    return q.watch();
  }

  Future<void> addSubtask(String taskId, String title) async {
    final last = await (_db.selectOnly(_db.subtasks)
          ..addColumns([_db.subtasks.sortOrder.max()])
          ..where(_db.subtasks.taskId.equals(taskId)))
        .map((r) => r.read(_db.subtasks.sortOrder.max()))
        .getSingle();
    await _db.into(_db.subtasks).insert(SubtasksCompanion.insert(
          taskId: taskId,
          title: title,
          sortOrder: Value((last ?? -1) + 1),
        ));
  }

  Future<void> setSubtaskDone(String id, bool done) {
    return (_db.update(_db.subtasks)..where((s) => s.id.equals(id)))
        .write(SubtasksCompanion(done: Value(done), updatedAt: Value(utcNow())));
  }

  Future<void> deleteSubtask(String id) {
    return (_db.update(_db.subtasks)..where((s) => s.id.equals(id)))
        .write(SubtasksCompanion(deletedAt: Value(utcNow())));
  }
}

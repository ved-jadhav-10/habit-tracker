import 'package:drift/drift.dart';

import 'common.dart';

enum TaskStatus { todo, doing, done }

/// User-defined lists such as Work or Personal.
class TaskLists extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get icon => text().withDefault(const Constant('list'))();
  IntColumn get color => integer().withDefault(const Constant(0))(); // TagColor index
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class Tasks extends Table with SyncColumns {
  TextColumn get title => text()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get status => textEnum<TaskStatus>().withDefault(Constant(TaskStatus.todo.name))();
  IntColumn get priority => integer().withDefault(const Constant(0))(); // 0 none .. 3 high
  TextColumn get listId => text().nullable().references(TaskLists, #id)();

  /// Day the task is planned for (`yyyy-MM-dd`); null means it sits in the backlog.
  TextColumn get day => text().nullable()();

  /// Optional due date (`yyyy-MM-dd`).
  TextColumn get dueDay => text().nullable()();

  /// Optional time block, minutes from midnight.
  IntColumn get startMinutes => integer().nullable()();
  IntColumn get durationMinutes => integer().nullable()();

  /// JSON recurrence rule, e.g. `{"freq":"weekly","interval":1,"byWeekday":[1,3]}`.
  TextColumn get recurrence => text().nullable()();

  DateTimeColumn get completedAt => dateTime().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class Subtasks extends Table with SyncColumns {
  TextColumn get taskId => text().references(Tasks, #id)();
  TextColumn get title => text()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

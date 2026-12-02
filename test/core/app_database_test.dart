import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/tables/tasks.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('rows get a uuid id, timestamps and default status', () async {
    final task = await db.into(db.tasks).insertReturning(
          TasksCompanion.insert(title: 'Buy milk'),
        );

    expect(task.id, hasLength(36));
    expect(task.status, TaskStatus.todo);
    expect(task.deletedAt, isNull);
    expect(DateTime.now().difference(task.createdAt).inSeconds.abs(), lessThan(5));
  });

  test('a habit can only have one log per day', () async {
    final habit = await db.into(db.habits).insertReturning(
          HabitsCompanion.insert(name: 'Water'),
        );
    await db.into(db.habitLogs).insert(
          HabitLogsCompanion.insert(habitId: habit.id, day: '2026-12-02'),
        );

    expect(
      () => db.into(db.habitLogs).insert(
            HabitLogsCompanion.insert(habitId: habit.id, day: '2026-12-02'),
          ),
      throwsA(anything),
    );
  });
}

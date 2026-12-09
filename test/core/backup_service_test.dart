import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/services/backup_service.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('export then import restores the data', () async {
    final habit = await db.into(db.habits).insertReturning(HabitsCompanion.insert(name: 'Water'));
    await db.into(db.habitLogs).insert(
          HabitLogsCompanion.insert(habitId: habit.id, day: '2026-12-02'),
        );
    await db.into(db.tasks).insert(TasksCompanion.insert(title: 'Call mum'));

    final backup = await BackupService(db).exportJson();

    // Start from an empty database, as after a reinstall.
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    await BackupService(fresh).importJson(backup);

    expect((await fresh.select(fresh.habits).get()).single.name, 'Water');
    expect((await fresh.select(fresh.habitLogs).get()).single.day, '2026-12-02');
    expect((await fresh.select(fresh.tasks).get()).single.title, 'Call mum');
  });

  test('import replaces existing data', () async {
    final backup = await BackupService(db).exportJson(); // empty backup
    await db.into(db.tasks).insert(TasksCompanion.insert(title: 'Old task'));

    await BackupService(db).importJson(backup);

    expect(await db.select(db.tasks).get(), isEmpty);
  });

  test('open screens see restored data without a restart', () async {
    await db.into(db.tasks).insert(TasksCompanion.insert(title: 'In the backup'));
    final backup = await BackupService(db).exportJson();
    await db.delete(db.tasks).go();

    // A screen that is already listening, as the Plan tab is when you restore from Settings.
    final seen = <List<String>>[];
    final sub = db.select(db.tasks).watch().listen((rows) => seen.add([for (final r in rows) r.title]));
    addTearDown(sub.cancel);
    await pumpEventQueue();
    expect(seen.last, isEmpty);

    await BackupService(db).importJson(backup);
    await pumpEventQueue();

    expect(seen.last, ['In the backup']);
  });

  test('a bad file is rejected and leaves data untouched', () async {
    await db.into(db.tasks).insert(TasksCompanion.insert(title: 'Keep me'));
    final service = BackupService(db);

    expect(() => service.importJson('not json'), throwsA(isA<BackupException>()));
    expect(
      () => service.importJson('{"format":1,"tables":{"tasks":[{"evil; DROP TABLE tasks":1}]}}'),
      throwsA(isA<BackupException>()),
    );
    expect(() => service.importJson('{"format":1,"tables":{"nope":[]}}'),
        throwsA(isA<BackupException>()));

    expect((await db.select(db.tasks).get()).single.title, 'Keep me');
  });
}

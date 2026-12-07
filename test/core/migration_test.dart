import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';

import '../generated_migrations/schema.dart';

const _now = 1700000000; // unix seconds, how Drift stores DateTimeColumn

void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  group('every old schema upgrades to the current one', () {
    for (var from = 1; from < 9; from++) {
      test('v$from -> v9', () async {
        final schema = await verifier.schemaAt(from);
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);
        await verifier.migrateAndValidate(db, 9);
      });
    }
  });

  test('v1 -> v9 keeps tasks, habits and settings', () async {
    final schema = await verifier.schemaAt(1);
    final raw = schema.rawDatabase;
    raw.execute(
        "INSERT INTO task_lists (id, created_at, updated_at, name) VALUES ('l1', $_now, $_now, 'Work')");
    raw.execute('INSERT INTO tasks (id, created_at, updated_at, title, list_id, day) '
        "VALUES ('t1', $_now, $_now, 'Buy milk', 'l1', '2026-12-02')");
    raw.execute(
        "INSERT INTO subtasks (id, created_at, updated_at, task_id, title) VALUES ('s1', $_now, $_now, 't1', 'Oat')");
    raw.execute("INSERT INTO habits (id, created_at, updated_at, name) VALUES ('h1', $_now, $_now, 'Water')");
    raw.execute("INSERT INTO habit_logs (id, created_at, updated_at, habit_id, day, value) "
        "VALUES ('hl1', $_now, $_now, 'h1', '2026-12-02', 2.5)");
    raw.execute("INSERT INTO settings (key, value) VALUES ('theme', 'dark')");

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 9);

    final task = await db.select(db.tasks).getSingle();
    expect(task.title, 'Buy milk');
    expect(task.listId, 'l1');
    expect(task.day, '2026-12-02');
    expect((await db.select(db.taskLists).getSingle()).name, 'Work');
    expect((await db.select(db.subtasks).getSingle()).title, 'Oat');
    expect((await db.select(db.habits).getSingle()).name, 'Water');
    expect((await db.select(db.habitLogs).getSingle()).value, 2.5);
    expect((await db.select(db.settings).getSingle()).value, 'dark');

    // Tables added by later versions exist and are empty (exercises are seeded).
    expect(await db.select(db.sleepLogs).get(), isEmpty);
    expect(await db.select(db.fasts).get(), isEmpty);
    expect(await db.select(db.focusSessions).get(), isEmpty);
    expect(await db.select(db.goals).get(), isEmpty);
    expect(await db.select(db.exercises).get(), isNotEmpty);

    // New tables are usable after the upgrade.
    await db.into(db.fasts).insert(FastsCompanion.insert(startedAt: DateTime.utc(2026, 12, 2)));
    expect(await db.select(db.fasts).get(), hasLength(1));
  });

  test('v7 -> v9 keeps workouts and adds the newer tables', () async {
    final schema = await verifier.schemaAt(7);
    final raw = schema.rawDatabase;
    raw.execute("INSERT INTO habits (id, created_at, updated_at, name) VALUES ('h1', $_now, $_now, 'Run')");
    raw.execute("INSERT INTO exercises (id, created_at, updated_at, name, muscle, kind) "
        "VALUES ('e1', $_now, $_now, 'Squat', 'legs', 'strength')");
    raw.execute("INSERT INTO routines (id, created_at, updated_at, name) VALUES ('r1', $_now, $_now, 'Legs')");
    raw.execute('INSERT INTO routine_exercises (id, created_at, updated_at, routine_id, exercise_id, position) '
        "VALUES ('re1', $_now, $_now, 'r1', 'e1', 0)");
    raw.execute('INSERT INTO workout_sessions (id, created_at, updated_at, day, name, routine_id, started_at) '
        "VALUES ('w1', $_now, $_now, '2026-12-02', 'Leg day', 'r1', $_now)");
    raw.execute('INSERT INTO workout_sets (id, created_at, updated_at, session_id, exercise_id, reps, weight, done) '
        "VALUES ('ws1', $_now, $_now, 'w1', 'e1', 5, 100.0, 1)");

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 9);

    expect((await db.select(db.habits).getSingle()).name, 'Run');
    // The existing library must not be reseeded on top of the user's data.
    final exercises = await db.select(db.exercises).get();
    expect(exercises.map((e) => e.name), ['Squat']);
    expect((await db.select(db.routines).getSingle()).name, 'Legs');
    expect((await db.select(db.routineExercises).getSingle()).exerciseId, 'e1');
    final session = await db.select(db.workoutSessions).getSingle();
    expect(session.name, 'Leg day');
    expect(session.routineId, 'r1');
    final set = await db.select(db.workoutSets).getSingle();
    expect(set.reps, 5);
    expect(set.weight, 100.0);
    expect(set.done, isTrue);

    expect(await db.select(db.goals).get(), isEmpty);
    expect(await db.select(db.books).get(), isEmpty);
    expect(await db.select(db.fasts).get(), isEmpty);
    await db.into(db.focusSessions).insert(FocusSessionsCompanion.insert(
        day: '2026-12-02', startedAt: DateTime.utc(2026, 12, 2), plannedMinutes: 25));
    expect(await db.select(db.focusSessions).get(), hasLength(1));
  });
}

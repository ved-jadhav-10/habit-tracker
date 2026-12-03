import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/tables/workouts.dart';
import 'package:habit_tracker/features/workouts/data/workout_repository.dart';
import 'package:habit_tracker/features/workouts/domain/workout_logic.dart';

void main() {
  late AppDatabase db;
  late WorkoutRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = WorkoutRepository(db);
  });
  tearDown(() => db.close());

  Future<Exercise> exercise(String name) async =>
      (await repo.watchExercises().first).firstWhere((e) => e.name == name);

  /// Logs one finished session with the given (weight, reps) sets of [ex].
  Future<String> doSession(Exercise ex, List<(double, int)> sets, {String day = '2026-12-01'}) async {
    final id = await repo.startSession(day: day, name: 'Test');
    for (final s in sets) {
      await repo.addSet(id, ex.id);
      final latest = (await repo.watchSets(id).first).last.set;
      await repo.updateSet(latest.id, weight: s.$1, reps: s.$2, done: true);
    }
    await repo.finishSession(id);
    return id;
  }

  test('the exercise library is seeded on first launch', () async {
    final all = await repo.watchExercises().first;
    expect(all.length, greaterThan(30));
    expect(all.any((e) => e.name == 'Bench press' && e.kind == ExerciseKind.strength), isTrue);
    expect(all.any((e) => e.name == 'Running' && e.kind == ExerciseKind.cardio), isTrue);
  });

  test('custom exercises can be added and removed', () async {
    final e = await repo.createExercise(name: 'Sled push', muscle: 'legs');
    expect((await repo.watchExercises().first).any((x) => x.id == e.id), isTrue);
    await repo.deleteExercise(e.id);
    expect((await repo.watchExercises().first).any((x) => x.id == e.id), isFalse);
  });

  group('routines', () {
    test('save, read back in order, edit and delete', () async {
      final squat = await exercise('Squat');
      final bench = await exercise('Bench press');
      await repo.saveRoutine(
        name: 'Full body',
        weekdayMask: weekdayBit(DateTime.monday) | weekdayBit(DateTime.thursday),
        items: [
          (exerciseId: squat.id, sets: 5, reps: 5),
          (exerciseId: bench.id, sets: 3, reps: 8),
        ],
      );

      var routine = (await repo.watchRoutines().first).single;
      expect(routine.items.map((i) => i.exercise.name), ['Squat', 'Bench press']);
      expect(routine.items.first.item.targetSets, 5);
      expect(isPlannedOn(routine.routine, DateTime(2026, 12, 7)), isTrue); // Monday
      expect(isPlannedOn(routine.routine, DateTime(2026, 12, 8)), isFalse); // Tuesday

      await repo.saveRoutine(
        id: routine.routine.id,
        name: 'Full body v2',
        items: [(exerciseId: bench.id, sets: 4, reps: 6)],
      );
      routine = (await repo.watchRoutines().first).single;
      expect(routine.routine.name, 'Full body v2');
      expect(routine.items.single.item.targetSets, 4);

      await repo.deleteRoutine(routine.routine.id);
      expect(await repo.watchRoutines().first, isEmpty);
    });
  });

  group('sessions', () {
    test('starting from a routine creates its target sets', () async {
      final squat = await exercise('Squat');
      await repo.saveRoutine(name: 'Legs', items: [(exerciseId: squat.id, sets: 3, reps: 5)]);
      final routine = (await repo.watchRoutines().first).single;

      final id = await repo.startSession(day: '2026-12-02', routine: routine);
      final sets = await repo.watchSets(id).first;
      expect(sets, hasLength(3));
      expect(sets.every((s) => s.set.reps == 5 && !s.set.done), isTrue);
      expect((await repo.watchSession(id).first)!.name, 'Legs');
    });

    test('a new session is pre-filled from the last one', () async {
      final squat = await exercise('Squat');
      await doSession(squat, [(100, 5), (100, 5)]);
      await repo.saveRoutine(name: 'Legs', items: [(exerciseId: squat.id, sets: 2, reps: 5)]);
      final routine = (await repo.watchRoutines().first).single;

      final id = await repo.startSession(day: '2026-12-02', routine: routine);
      final sets = await repo.watchSets(id).first;
      expect(sets.map((s) => s.set.weight), [100, 100]);
    });

    test('adding a set copies the previous one', () async {
      final bench = await exercise('Bench press');
      final id = await repo.startSession(day: '2026-12-02');
      await repo.addSet(id, bench.id);
      final first = (await repo.watchSets(id).first).single.set;
      await repo.updateSet(first.id, weight: 60, reps: 8);
      await repo.addSet(id, bench.id);
      final sets = await repo.watchSets(id).first;
      expect(sets.map((s) => s.set.weight), [60, 60]);
      expect(sets.map((s) => s.set.reps), [8, 8]);
    });

    test('finishing keeps ticked sets and drops the rest', () async {
      final bench = await exercise('Bench press');
      final id = await repo.startSession(day: '2026-12-02');
      await repo.addSet(id, bench.id);
      await repo.addSet(id, bench.id);
      final sets = await repo.watchSets(id).first;
      await repo.updateSet(sets.first.set.id, weight: 50, reps: 10, done: true);
      await repo.finishSession(id, note: 'felt good');

      final after = await repo.watchSets(id).first;
      expect(after, hasLength(1));
      expect(volume(after.map((e) => e.set)), 500);
      final session = (await repo.watchSession(id).first)!;
      expect(session.finishedAt, isNotNull);
      expect(session.note, 'felt good');
    });

    test('deleted sessions disappear from history', () async {
      final bench = await exercise('Bench press');
      final id = await doSession(bench, [(60, 8)]);
      await repo.deleteSession(id);
      expect(await repo.watchSessions().first, isEmpty);
      expect(await repo.previousBestWeight(bench.id), isNull);
    });
  });

  group('records', () {
    test('previous best only counts finished sets from other sessions', () async {
      final bench = await exercise('Bench press');
      expect(await repo.previousBestWeight(bench.id), isNull);
      final first = await doSession(bench, [(60, 8), (70, 5)]);
      expect(await repo.previousBestWeight(bench.id), 70);
      expect(await repo.previousBestWeight(bench.id, excludeSessionId: first), isNull);
    });

    test('a set is a record only when it beats a previous best', () {
      expect(isPersonalRecord(weight: 80, previousBest: 70), isTrue);
      expect(isPersonalRecord(weight: 70, previousBest: 70), isFalse);
      expect(isPersonalRecord(weight: 80, previousBest: null), isFalse);
    });
  });

  test('volume and formatting', () {
    expect(formatVolume(1250), '1,250 kg');
    expect(formatVolume(800), '800 kg');
    expect(formatVolume(1234567), '1,234,567 kg');
  });
}

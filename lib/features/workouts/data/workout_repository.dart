import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/common.dart';
import '../../../core/db/tables/workouts.dart';
import '../domain/workout_logic.dart';

class RoutineItem {
  const RoutineItem(this.item, this.exercise);

  final RoutineExercise item;
  final Exercise exercise;
}

class RoutineWithExercises {
  const RoutineWithExercises(this.routine, this.items);

  final Routine routine;
  final List<RoutineItem> items;
}

typedef RoutineDraftItem = ({String exerciseId, int sets, int reps});

class WorkoutRepository {
  WorkoutRepository(this._db);

  final AppDatabase _db;

  // ---- exercises ----

  Stream<List<Exercise>> watchExercises() {
    final q = _db.select(_db.exercises)
      ..where((e) => e.deletedAt.isNull())
      ..orderBy([(e) => OrderingTerm.asc(e.name)]);
    return q.watch();
  }

  Future<Exercise> createExercise({
    required String name,
    String muscle = 'other',
    ExerciseKind kind = ExerciseKind.strength,
  }) {
    return _db.into(_db.exercises).insertReturning(
          ExercisesCompanion.insert(name: name, muscle: Value(muscle), kind: Value(kind)),
        );
  }

  Future<void> deleteExercise(String id) {
    return (_db.update(_db.exercises)..where((e) => e.id.equals(id)))
        .write(ExercisesCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }

  // ---- routines ----

  Stream<List<RoutineWithExercises>> watchRoutines() {
    final q = _db.select(_db.routines).join([
      leftOuterJoin(
        _db.routineExercises,
        _db.routineExercises.routineId.equalsExp(_db.routines.id) & _db.routineExercises.deletedAt.isNull(),
      ),
      leftOuterJoin(_db.exercises, _db.exercises.id.equalsExp(_db.routineExercises.exerciseId)),
    ])
      ..where(_db.routines.deletedAt.isNull())
      ..orderBy([OrderingTerm.asc(_db.routines.name), OrderingTerm.asc(_db.routineExercises.position)]);
    return q.watch().map((rows) {
      final routines = <String, RoutineWithExercises>{};
      for (final r in rows) {
        final routine = r.readTable(_db.routines);
        final entry = routines.putIfAbsent(routine.id, () => RoutineWithExercises(routine, []));
        final item = r.readTableOrNull(_db.routineExercises);
        final exercise = r.readTableOrNull(_db.exercises);
        if (item != null && exercise != null) entry.items.add(RoutineItem(item, exercise));
      }
      return routines.values.toList();
    });
  }

  /// Creates a routine, or replaces the one with [id].
  Future<void> saveRoutine({
    String? id,
    required String name,
    String icon = 'dumbbell',
    int color = 0,
    int weekdayMask = 0,
    required List<RoutineDraftItem> items,
  }) {
    return _db.transaction(() async {
      String routineId;
      if (id == null) {
        final created = await _db.into(_db.routines).insertReturning(
              RoutinesCompanion.insert(
                name: name,
                icon: Value(icon),
                color: Value(color),
                weekdayMask: Value(weekdayMask),
              ),
            );
        routineId = created.id;
      } else {
        routineId = id;
        await (_db.update(_db.routines)..where((r) => r.id.equals(id))).write(
          RoutinesCompanion(
            name: Value(name),
            icon: Value(icon),
            color: Value(color),
            weekdayMask: Value(weekdayMask),
            updatedAt: Value(utcNow()),
          ),
        );
        await (_db.update(_db.routineExercises)..where((r) => r.routineId.equals(id)))
            .write(RoutineExercisesCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
      }
      for (var i = 0; i < items.length; i++) {
        await _db.into(_db.routineExercises).insert(
              RoutineExercisesCompanion.insert(
                routineId: routineId,
                exerciseId: items[i].exerciseId,
                position: Value(i),
                targetSets: Value(items[i].sets),
                targetReps: Value(items[i].reps),
              ),
            );
      }
    });
  }

  Future<void> deleteRoutine(String id) {
    return (_db.update(_db.routines)..where((r) => r.id.equals(id)))
        .write(RoutinesCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }

  // ---- sessions ----

  /// Newest first.
  Stream<List<WorkoutSession>> watchSessions({int? limit}) {
    final q = _db.select(_db.workoutSessions)
      ..where((s) => s.deletedAt.isNull())
      ..orderBy([(s) => OrderingTerm.desc(s.startedAt)]);
    if (limit != null) q.limit(limit);
    return q.watch();
  }

  Stream<WorkoutSession?> watchSession(String id) {
    final q = _db.select(_db.workoutSessions)..where((s) => s.id.equals(id) & s.deletedAt.isNull());
    return q.watchSingleOrNull();
  }

  /// Sets of a session in order, each with its exercise.
  Stream<List<SetEntry>> watchSets(String sessionId) {
    final q = _db.select(_db.workoutSets).join([
      innerJoin(_db.exercises, _db.exercises.id.equalsExp(_db.workoutSets.exerciseId)),
    ])
      ..where(_db.workoutSets.sessionId.equals(sessionId) & _db.workoutSets.deletedAt.isNull())
      ..orderBy([OrderingTerm.asc(_db.workoutSets.position)]);
    return q.watch().map((rows) => [
          for (final r in rows) SetEntry(r.readTable(_db.workoutSets), r.readTable(_db.exercises)),
        ]);
  }

  /// Sets for every session that started on or after [from], for weekly summaries.
  Stream<List<SetEntry>> watchSetsSince(String fromDay) {
    final q = _db.select(_db.workoutSets).join([
      innerJoin(_db.exercises, _db.exercises.id.equalsExp(_db.workoutSets.exerciseId)),
      innerJoin(_db.workoutSessions, _db.workoutSessions.id.equalsExp(_db.workoutSets.sessionId)),
    ])
      ..where(_db.workoutSessions.day.isBiggerOrEqualValue(fromDay) &
          _db.workoutSessions.deletedAt.isNull() &
          _db.workoutSets.deletedAt.isNull());
    return q.watch().map((rows) => [
          for (final r in rows) SetEntry(r.readTable(_db.workoutSets), r.readTable(_db.exercises)),
        ]);
  }

  /// Starts a workout. With a [routine], its exercises are added with their target
  /// sets, pre-filled from what you did last time.
  Future<String> startSession({required String day, String? name, RoutineWithExercises? routine}) {
    return _db.transaction(() async {
      final session = await _db.into(_db.workoutSessions).insertReturning(
            WorkoutSessionsCompanion.insert(
              day: day,
              name: name ?? routine?.routine.name ?? 'Workout',
              routineId: Value(routine?.routine.id),
              startedAt: utcNow(),
            ),
          );
      var position = 0;
      for (final item in routine?.items ?? const <RoutineItem>[]) {
        final last = await lastSets(item.exercise.id);
        for (var i = 0; i < item.item.targetSets; i++) {
          final before = last.isEmpty ? null : last[i < last.length ? i : last.length - 1];
          await _db.into(_db.workoutSets).insert(
                WorkoutSetsCompanion.insert(
                  sessionId: session.id,
                  exerciseId: item.exercise.id,
                  position: Value(position++),
                  reps: Value(item.exercise.kind == ExerciseKind.cardio ? 0 : item.item.targetReps),
                  weight: Value(before?.weight ?? 0),
                  minutes: Value(before?.minutes ?? 0),
                  distanceKm: Value(before?.distanceKm ?? 0),
                ),
              );
        }
      }
      return session.id;
    });
  }

  /// Adds another set of [exerciseId], copying the previous set of it in this session.
  Future<void> addSet(String sessionId, String exerciseId) async {
    final sets = await (_db.select(_db.workoutSets)
          ..where((s) => s.sessionId.equals(sessionId) & s.deletedAt.isNull())
          ..orderBy([(s) => OrderingTerm.asc(s.position)]))
        .get();
    final same = sets.where((s) => s.exerciseId == exerciseId).lastOrNull;
    var weight = same?.weight ?? 0;
    var reps = same?.reps ?? 0;
    var minutes = same?.minutes ?? 0;
    var distance = same?.distanceKm ?? 0;
    if (same == null) {
      final last = await lastSets(exerciseId, excludeSessionId: sessionId);
      if (last.isNotEmpty) {
        weight = last.first.weight;
        reps = last.first.reps;
        minutes = last.first.minutes;
        distance = last.first.distanceKm;
      }
    }
    await _db.into(_db.workoutSets).insert(
          WorkoutSetsCompanion.insert(
            sessionId: sessionId,
            exerciseId: exerciseId,
            position: Value(sets.isEmpty ? 0 : sets.last.position + 1),
            reps: Value(reps),
            weight: Value(weight),
            minutes: Value(minutes),
            distanceKm: Value(distance),
          ),
        );
  }

  Future<void> updateSet(
    String id, {
    int? reps,
    double? weight,
    double? minutes,
    double? distanceKm,
    bool? done,
  }) {
    return (_db.update(_db.workoutSets)..where((s) => s.id.equals(id))).write(
      WorkoutSetsCompanion(
        reps: Value.absentIfNull(reps),
        weight: Value.absentIfNull(weight),
        minutes: Value.absentIfNull(minutes),
        distanceKm: Value.absentIfNull(distanceKm),
        done: Value.absentIfNull(done),
        updatedAt: Value(utcNow()),
      ),
    );
  }

  Future<void> deleteSet(String id) {
    return (_db.update(_db.workoutSets)..where((s) => s.id.equals(id)))
        .write(WorkoutSetsCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }

  /// Ends the workout. Sets you never ticked are dropped.
  Future<void> finishSession(String id, {String note = ''}) {
    return _db.transaction(() async {
      await (_db.update(_db.workoutSets)..where((s) => s.sessionId.equals(id) & s.done.equals(false)))
          .write(WorkoutSetsCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
      await (_db.update(_db.workoutSessions)..where((s) => s.id.equals(id))).write(
        WorkoutSessionsCompanion(finishedAt: Value(utcNow()), note: Value(note), updatedAt: Value(utcNow())),
      );
    });
  }

  Future<void> deleteSession(String id) {
    return (_db.update(_db.workoutSessions)..where((s) => s.id.equals(id)))
        .write(WorkoutSessionsCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }

  // ---- history ----

  /// The finished sets from the most recent other session that included [exerciseId].
  Future<List<WorkoutSet>> lastSets(String exerciseId, {String? excludeSessionId}) async {
    final q = _db.select(_db.workoutSets).join([
      innerJoin(_db.workoutSessions, _db.workoutSessions.id.equalsExp(_db.workoutSets.sessionId)),
    ])
      ..where(_db.workoutSets.exerciseId.equals(exerciseId) &
          _db.workoutSets.done.equals(true) &
          _db.workoutSets.deletedAt.isNull() &
          _db.workoutSessions.deletedAt.isNull() &
          _notSession(excludeSessionId))
      ..orderBy([
        OrderingTerm.desc(_db.workoutSessions.startedAt),
        OrderingTerm.asc(_db.workoutSets.position),
      ])
      ..limit(60);
    final rows = await q.get();
    if (rows.isEmpty) return const [];
    final newest = rows.first.readTable(_db.workoutSets).sessionId;
    return [
      for (final r in rows)
        if (r.readTable(_db.workoutSets).sessionId == newest) r.readTable(_db.workoutSets),
    ];
  }

  Expression<bool> _notSession(String? id) =>
      id == null ? const Constant(true) : _db.workoutSessions.id.equals(id).not();

  /// The heaviest weight ever lifted for [exerciseId] in other sessions, or null if never done.
  Future<double?> previousBestWeight(String exerciseId, {String? excludeSessionId}) async {
    final maxWeight = _db.workoutSets.weight.max();
    final q = _db.selectOnly(_db.workoutSets).join([
      innerJoin(_db.workoutSessions, _db.workoutSessions.id.equalsExp(_db.workoutSets.sessionId)),
    ])
      ..addColumns([maxWeight])
      ..where(_db.workoutSets.exerciseId.equals(exerciseId) &
          _db.workoutSets.done.equals(true) &
          _db.workoutSets.deletedAt.isNull() &
          _db.workoutSessions.deletedAt.isNull() &
          _notSession(excludeSessionId));
    return (await q.getSingle()).read(maxWeight);
  }
}

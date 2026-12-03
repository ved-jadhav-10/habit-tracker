import 'package:drift/drift.dart';

import 'common.dart';

/// strength = weight x reps, cardio = minutes and distance.
enum ExerciseKind { strength, cardio }

/// An exercise in the library: seeded ones plus your own.
class Exercises extends Table with SyncColumns {
  TextColumn get name => text()();

  /// chest, back, legs, shoulders, arms, core, cardio or other.
  TextColumn get muscle => text().withDefault(const Constant('other'))();
  TextColumn get kind => textEnum<ExerciseKind>().withDefault(Constant(ExerciseKind.strength.name))();
}

/// A reusable workout such as "Push day".
class Routines extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get icon => text().withDefault(const Constant('dumbbell'))();
  IntColumn get color => integer().withDefault(const Constant(0))(); // TagColor index

  /// Bitmask of the weekdays it is planned for: bit 0 = Monday ... bit 6 = Sunday.
  IntColumn get weekdayMask => integer().withDefault(const Constant(0))();
}

class RoutineExercises extends Table with SyncColumns {
  TextColumn get routineId => text().references(Routines, #id)();
  TextColumn get exerciseId => text().references(Exercises, #id)();
  IntColumn get position => integer().withDefault(const Constant(0))();
  IntColumn get targetSets => integer().withDefault(const Constant(3))();
  IntColumn get targetReps => integer().withDefault(const Constant(10))();
}

/// One workout you did (or are doing). [day] is yyyy-MM-dd.
class WorkoutSessions extends Table with SyncColumns {
  TextColumn get day => text()();
  TextColumn get name => text()();
  TextColumn get routineId => text().nullable().references(Routines, #id)();
  DateTimeColumn get startedAt => dateTime()();

  /// Null while the workout is still in progress.
  DateTimeColumn get finishedAt => dateTime().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
}

/// One set (strength) or effort (cardio) inside a session.
class WorkoutSets extends Table with SyncColumns {
  TextColumn get sessionId => text().references(WorkoutSessions, #id)();
  TextColumn get exerciseId => text().references(Exercises, #id)();
  IntColumn get position => integer().withDefault(const Constant(0))();
  IntColumn get reps => integer().withDefault(const Constant(0))();
  RealColumn get weight => real().withDefault(const Constant(0))(); // kg
  RealColumn get minutes => real().withDefault(const Constant(0))();
  RealColumn get distanceKm => real().withDefault(const Constant(0))();

  /// Only ticked sets count towards volume and records.
  BoolColumn get done => boolean().withDefault(const Constant(false))();
}

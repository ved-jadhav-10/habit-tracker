import 'package:drift/drift.dart';

import 'common.dart';

/// check = done/not done, count = reach a number, duration = minutes,
/// avoid = a bad habit; logging a value means you slipped.
enum HabitType { check, count, duration, avoid }

/// daily, on chosen weekdays, or a number of times per week.
enum HabitFrequency { daily, weekdays, perWeek }

class Habits extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get icon => text().withDefault(const Constant('circle-check'))();
  IntColumn get color => integer().withDefault(const Constant(0))(); // TagColor index
  TextColumn get type => textEnum<HabitType>().withDefault(Constant(HabitType.check.name))();
  RealColumn get target => real().withDefault(const Constant(1))();
  TextColumn get unit => text().withDefault(const Constant(''))();
  TextColumn get frequency =>
      textEnum<HabitFrequency>().withDefault(Constant(HabitFrequency.daily.name))();

  /// Bitmask for [HabitFrequency.weekdays]: bit 0 = Monday ... bit 6 = Sunday.
  IntColumn get weekdayMask => integer().withDefault(const Constant(127))();
  IntColumn get perWeek => integer().withDefault(const Constant(3))();

  /// Reminder time, minutes from midnight.
  IntColumn get reminderMinutes => integer().nullable()();
  TextColumn get goalId => text().nullable()();
  DateTimeColumn get archivedAt => dateTime().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// One row per habit per day holding the logged value
/// (1 for a check habit, glasses of water, minutes, ...).
class HabitLogs extends Table with SyncColumns {
  TextColumn get habitId => text().references(Habits, #id)();
  TextColumn get day => text()(); // yyyy-MM-dd
  RealColumn get value => real().withDefault(const Constant(1))();

  @override
  List<Set<Column>> get uniqueKeys => [
        {habitId, day},
      ];
}

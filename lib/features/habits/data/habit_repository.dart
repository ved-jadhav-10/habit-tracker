import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/common.dart';
import '../../../core/db/tables/habits.dart';

class HabitRepository {
  HabitRepository(this._db);

  final AppDatabase _db;

  /// Active (not archived, not deleted) habits in display order.
  Stream<List<Habit>> watchActive() {
    final q = _db.select(_db.habits)
      ..where((h) => h.deletedAt.isNull() & h.archivedAt.isNull())
      ..orderBy([(h) => OrderingTerm.asc(h.sortOrder), (h) => OrderingTerm.asc(h.createdAt)]);
    return q.watch();
  }

  Stream<List<Habit>> watchArchived() {
    final q = _db.select(_db.habits)
      ..where((h) => h.deletedAt.isNull() & h.archivedAt.isNotNull())
      ..orderBy([(h) => OrderingTerm.asc(h.name)]);
    return q.watch();
  }

  /// Logged values for one day, keyed by habit id.
  Stream<Map<String, double>> watchDay(String day) {
    final q = _db.select(_db.habitLogs)..where((l) => l.day.equals(day) & l.deletedAt.isNull());
    return q.watch().map((rows) => {for (final r in rows) r.habitId: r.value});
  }

  /// Every log for one habit, keyed by day.
  Stream<Map<String, double>> watchLogs(String habitId) {
    final q = _db.select(_db.habitLogs)
      ..where((l) => l.habitId.equals(habitId) & l.deletedAt.isNull());
    return q.watch().map((rows) => {for (final r in rows) r.day: r.value});
  }

  /// All logs in a day range, for week and month views.
  Stream<List<HabitLog>> watchRange(String fromDay, String toDay) {
    final q = _db.select(_db.habitLogs)
      ..where((l) => l.day.isBetweenValues(fromDay, toDay) & l.deletedAt.isNull());
    return q.watch();
  }

  Future<Habit> create({
    required String name,
    String icon = 'circle-check',
    int color = 0,
    HabitType type = HabitType.check,
    double target = 1,
    String unit = '',
    HabitFrequency frequency = HabitFrequency.daily,
    int weekdayMask = 127,
    int perWeek = 3,
    int? reminderMinutes,
  }) async {
    final last = await (_db.selectOnly(_db.habits)..addColumns([_db.habits.sortOrder.max()]))
        .map((r) => r.read(_db.habits.sortOrder.max()))
        .getSingle();
    return _db.into(_db.habits).insertReturning(HabitsCompanion.insert(
          name: name,
          icon: Value(icon),
          color: Value(color),
          type: Value(type),
          target: Value(target),
          unit: Value(unit),
          frequency: Value(frequency),
          weekdayMask: Value(weekdayMask),
          perWeek: Value(perWeek),
          reminderMinutes: Value(reminderMinutes),
          sortOrder: Value((last ?? -1) + 1),
        ));
  }

  Future<void> update(String id, HabitsCompanion changes) {
    return (_db.update(_db.habits)..where((h) => h.id.equals(id)))
        .write(changes.copyWith(updatedAt: Value(utcNow())));
  }

  Future<void> archive(String id) =>
      update(id, HabitsCompanion(archivedAt: Value(utcNow())));

  Future<void> unarchive(String id) => update(id, const HabitsCompanion(archivedAt: Value(null)));

  /// Soft delete, so a future sync layer can propagate it.
  Future<void> delete(String id) => update(id, HabitsCompanion(deletedAt: Value(utcNow())));

  /// Sets the value for a habit on a day. A value of 0 removes the log.
  Future<void> setValue(String habitId, String day, double value) async {
    if (value <= 0) {
      await (_db.delete(_db.habitLogs)
            ..where((l) => l.habitId.equals(habitId) & l.day.equals(day)))
          .go();
      return;
    }
    await _db.into(_db.habitLogs).insert(
          HabitLogsCompanion.insert(habitId: habitId, day: day, value: Value(value)),
          onConflict: DoUpdate(
            (_) => HabitLogsCompanion(value: Value(value), updatedAt: Value(utcNow())),
            target: [_db.habitLogs.habitId, _db.habitLogs.day],
          ),
        );
  }

  /// One habit by id, including archived ones. Emits null once it is deleted.
  Stream<Habit?> watchOne(String id) {
    final q = _db.select(_db.habits)..where((h) => h.id.equals(id) & h.deletedAt.isNull());
    return q.watchSingleOrNull();
  }
}

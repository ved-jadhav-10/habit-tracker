import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/common.dart';

class BodyRepository {
  BodyRepository(this._db);

  final AppDatabase _db;

  /// Newest first.
  Stream<List<BodyLog>> watchRange({String? from, String? to}) {
    final q = _db.select(_db.bodyLogs)
      ..where((l) {
        var cond = l.deletedAt.isNull();
        if (from != null) cond = cond & l.day.isBiggerOrEqualValue(from);
        if (to != null) cond = cond & l.day.isSmallerOrEqualValue(to);
        return cond;
      })
      ..orderBy([(l) => OrderingTerm.desc(l.day)]);
    return q.watch();
  }

  Stream<BodyLog?> watchDay(String day) {
    final q = _db.select(_db.bodyLogs)..where((l) => l.day.equals(day) & l.deletedAt.isNull());
    return q.watchSingleOrNull();
  }

  /// Creates or replaces the entry for [day].
  Future<void> save({
    required String day,
    double? weight,
    double? bodyFat,
    double? waist,
    double? chest,
    double? hips,
    double? arms,
    String note = '',
  }) {
    return _db.into(_db.bodyLogs).insert(
          BodyLogsCompanion.insert(
            day: day,
            weight: Value(weight),
            bodyFat: Value(bodyFat),
            waist: Value(waist),
            chest: Value(chest),
            hips: Value(hips),
            arms: Value(arms),
            note: Value(note),
          ),
          onConflict: DoUpdate(
            (_) => BodyLogsCompanion(
              weight: Value(weight),
              bodyFat: Value(bodyFat),
              waist: Value(waist),
              chest: Value(chest),
              hips: Value(hips),
              arms: Value(arms),
              note: Value(note),
              deletedAt: const Value(null),
              updatedAt: Value(utcNow()),
            ),
            target: [_db.bodyLogs.day],
          ),
        );
  }

  Future<void> delete(String day) {
    return (_db.update(_db.bodyLogs)..where((l) => l.day.equals(day)))
        .write(BodyLogsCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }
}

import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/common.dart';

class SleepRepository {
  SleepRepository(this._db);

  final AppDatabase _db;

  /// Newest first. Pass a range of day keys to limit the results.
  Stream<List<SleepLog>> watchRange({String? from, String? to}) {
    final q = _db.select(_db.sleepLogs)
      ..where((l) {
        var cond = l.deletedAt.isNull();
        if (from != null) cond = cond & l.day.isBiggerOrEqualValue(from);
        if (to != null) cond = cond & l.day.isSmallerOrEqualValue(to);
        return cond;
      })
      ..orderBy([(l) => OrderingTerm.desc(l.day)]);
    return q.watch();
  }

  Stream<SleepLog?> watchDay(String day) {
    final q = _db.select(_db.sleepLogs)..where((l) => l.day.equals(day) & l.deletedAt.isNull());
    return q.watchSingleOrNull();
  }

  /// Creates or replaces the night that ended on [day].
  Future<void> save({
    required String day,
    required DateTime bedtime,
    required DateTime wakeTime,
    int quality = 0,
    List<String> tags = const [],
    String note = '',
  }) {
    return _db.into(_db.sleepLogs).insert(
          SleepLogsCompanion.insert(
            day: day,
            bedtime: bedtime.toUtc(),
            wakeTime: wakeTime.toUtc(),
            quality: Value(quality),
            tags: Value(tags.join(',')),
            note: Value(note),
          ),
          onConflict: DoUpdate(
            (_) => SleepLogsCompanion(
              bedtime: Value(bedtime.toUtc()),
              wakeTime: Value(wakeTime.toUtc()),
              quality: Value(quality),
              tags: Value(tags.join(',')),
              note: Value(note),
              deletedAt: const Value(null),
              updatedAt: Value(utcNow()),
            ),
            target: [_db.sleepLogs.day],
          ),
        );
  }

  Future<void> delete(String day) {
    return (_db.update(_db.sleepLogs)..where((l) => l.day.equals(day)))
        .write(SleepLogsCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }
}

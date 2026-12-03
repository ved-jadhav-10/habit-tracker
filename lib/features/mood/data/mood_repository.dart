import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/common.dart';

class MoodRepository {
  MoodRepository(this._db);

  final AppDatabase _db;

  /// Newest first. Pass day keys to limit the results.
  Stream<List<MoodLog>> watchRange({String? from, String? to}) {
    final q = _db.select(_db.moodLogs)
      ..where((l) {
        var cond = l.deletedAt.isNull();
        if (from != null) cond = cond & l.day.isBiggerOrEqualValue(from);
        if (to != null) cond = cond & l.day.isSmallerOrEqualValue(to);
        return cond;
      })
      ..orderBy([(l) => OrderingTerm.desc(l.day)]);
    return q.watch();
  }

  Stream<MoodLog?> watchDay(String day) {
    final q = _db.select(_db.moodLogs)..where((l) => l.day.equals(day) & l.deletedAt.isNull());
    return q.watchSingleOrNull();
  }

  /// Creates or replaces the entry for [day].
  Future<void> save({
    required String day,
    int mood = 0,
    int energy = 0,
    List<String> tags = const [],
    String journal = '',
    String gratitude = '',
  }) {
    return _db.into(_db.moodLogs).insert(
          MoodLogsCompanion.insert(
            day: day,
            mood: Value(mood),
            energy: Value(energy),
            tags: Value(tags.join(',')),
            journal: Value(journal),
            gratitude: Value(gratitude),
          ),
          onConflict: DoUpdate(
            (_) => MoodLogsCompanion(
              mood: Value(mood),
              energy: Value(energy),
              tags: Value(tags.join(',')),
              journal: Value(journal),
              gratitude: Value(gratitude),
              deletedAt: const Value(null),
              updatedAt: Value(utcNow()),
            ),
            target: [_db.moodLogs.day],
          ),
        );
  }

  Future<void> delete(String day) {
    return (_db.update(_db.moodLogs)..where((l) => l.day.equals(day)))
        .write(MoodLogsCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }
}

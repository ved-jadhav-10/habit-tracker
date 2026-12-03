import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/common.dart';
import '../../../core/utils/dates.dart';

class FocusRepository {
  FocusRepository(this._db);

  final AppDatabase _db;

  /// The focus block running now, if any.
  Stream<FocusSession?> watchActive() {
    final q = _db.select(_db.focusSessions)
      ..where((s) => s.endedAt.isNull() & s.deletedAt.isNull())
      ..orderBy([(s) => OrderingTerm.desc(s.startedAt)])
      ..limit(1);
    return q.watchSingleOrNull();
  }

  /// Finished blocks between two days, newest first.
  Stream<List<FocusSession>> watchRange(String fromDay, String toDay) {
    final q = _db.select(_db.focusSessions)
      ..where((s) => s.endedAt.isNotNull() & s.deletedAt.isNull() & s.day.isBetweenValues(fromDay, toDay))
      ..orderBy([(s) => OrderingTerm.desc(s.startedAt)]);
    return q.watch();
  }

  Future<FocusSession> start({required DateTime at, required int minutes, String? taskId, String label = ''}) {
    return _db.into(_db.focusSessions).insertReturning(FocusSessionsCompanion.insert(
          day: dayKey(at),
          startedAt: at,
          plannedMinutes: minutes,
          taskId: Value(taskId),
          label: Value(label),
        ));
  }

  Future<void> finish(String id, DateTime at) => _update(id, FocusSessionsCompanion(endedAt: Value(at)));

  Future<void> discard(String id) => _update(id, FocusSessionsCompanion(deletedAt: Value(utcNow())));

  Future<void> _update(String id, FocusSessionsCompanion changes) {
    return (_db.update(_db.focusSessions)..where((s) => s.id.equals(id)))
        .write(changes.copyWith(updatedAt: Value(utcNow())));
  }
}

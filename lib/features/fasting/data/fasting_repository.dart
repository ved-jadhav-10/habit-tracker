import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/common.dart';

class FastingRepository {
  FastingRepository(this._db);

  final AppDatabase _db;

  /// The fast that is running now, if any.
  Stream<Fast?> watchActive() {
    final q = _db.select(_db.fasts)
      ..where((f) => f.endedAt.isNull() & f.deletedAt.isNull())
      ..orderBy([(f) => OrderingTerm.desc(f.startedAt)])
      ..limit(1);
    return q.watchSingleOrNull();
  }

  /// Finished fasts, newest first.
  Stream<List<Fast>> watchHistory({int limit = 90}) {
    final q = _db.select(_db.fasts)
      ..where((f) => f.endedAt.isNotNull() & f.deletedAt.isNull())
      ..orderBy([(f) => OrderingTerm.desc(f.startedAt)])
      ..limit(limit);
    return q.watch();
  }

  Future<Fast> start({required DateTime at, required int targetHours}) {
    return _db.into(_db.fasts).insertReturning(FastsCompanion.insert(startedAt: at, targetHours: Value(targetHours)));
  }

  Future<void> end(String id, DateTime at) => _update(id, FastsCompanion(endedAt: Value(at)));

  Future<void> edit(String id, {DateTime? startedAt, DateTime? endedAt, int? targetHours}) => _update(
        id,
        FastsCompanion(
          startedAt: startedAt == null ? const Value.absent() : Value(startedAt),
          endedAt: endedAt == null ? const Value.absent() : Value(endedAt),
          targetHours: targetHours == null ? const Value.absent() : Value(targetHours),
        ),
      );

  Future<void> delete(String id) => _update(id, FastsCompanion(deletedAt: Value(utcNow())));

  Future<void> _update(String id, FastsCompanion changes) {
    return (_db.update(_db.fasts)..where((f) => f.id.equals(id)))
        .write(changes.copyWith(updatedAt: Value(utcNow())));
  }
}

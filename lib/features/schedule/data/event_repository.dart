import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/common.dart';
import '../../../core/db/tables/events.dart';

class EventRepository {
  EventRepository(this._db);

  final AppDatabase _db;

  /// Every event, since repeats mean any event can show on any later day.
  Stream<List<Event>> watchAll() {
    final q = _db.select(_db.events)
      ..where((e) => e.deletedAt.isNull())
      ..orderBy([(e) => OrderingTerm.asc(e.day), (e) => OrderingTerm.asc(e.startMinute)]);
    return q.watch();
  }

  Future<Event> create({
    required String title,
    required String day,
    String icon = 'calendar',
    int color = 0,
    int? startMinute,
    int? endMinute,
    EventRepeat repeat = EventRepeat.none,
    String? repeatUntil,
    String notes = '',
  }) {
    return _db.into(_db.events).insertReturning(
          EventsCompanion.insert(
            title: title,
            day: day,
            icon: Value(icon),
            color: Value(color),
            startMinute: Value(startMinute),
            endMinute: Value(endMinute),
            repeat: Value(repeat),
            repeatUntil: Value(repeatUntil),
            notes: Value(notes),
          ),
        );
  }

  Future<void> update(
    String id, {
    required String title,
    required String day,
    required String icon,
    required int color,
    int? startMinute,
    int? endMinute,
    required EventRepeat repeat,
    String? repeatUntil,
    String notes = '',
  }) {
    return (_db.update(_db.events)..where((e) => e.id.equals(id))).write(
      EventsCompanion(
        title: Value(title),
        day: Value(day),
        icon: Value(icon),
        color: Value(color),
        startMinute: Value(startMinute),
        endMinute: Value(endMinute),
        repeat: Value(repeat),
        repeatUntil: Value(repeatUntil),
        notes: Value(notes),
        updatedAt: Value(utcNow()),
      ),
    );
  }

  Future<void> delete(String id) {
    return (_db.update(_db.events)..where((e) => e.id.equals(id)))
        .write(EventsCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }
}

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// New row id. Public because Drift copies column defaults into generated code.
String newId() => _uuid.v4();

/// Current time in UTC, used for createdAt / updatedAt.
DateTime utcNow() => DateTime.now().toUtc();

/// Columns every table shares so a sync layer can be added later:
/// a UUID id, timestamps, and soft delete.
mixin SyncColumns on Table {
  TextColumn get id => text().clientDefault(newId)();
  DateTimeColumn get createdAt => dateTime().clientDefault(utcNow)();
  DateTimeColumn get updatedAt => dateTime().clientDefault(utcNow)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

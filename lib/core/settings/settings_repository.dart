import '../db/app_database.dart';

/// Key/value preferences stored in the database.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Stream<Map<String, String>> watchAll() {
    return _db.select(_db.settings).watch().map((rows) => {for (final r in rows) r.key: r.value});
  }

  Future<void> set(String key, String value) {
    return _db.into(_db.settings).insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));
  }

  Future<void> remove(String key) {
    return (_db.delete(_db.settings)..where((s) => s.key.equals(key))).go();
  }
}

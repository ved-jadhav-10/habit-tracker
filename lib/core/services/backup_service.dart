import 'dart:convert';

import 'package:drift/drift.dart';

import '../db/app_database.dart';

class BackupException implements Exception {
  BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Exports every table to JSON and restores it again.
class BackupService {
  BackupService(this._db);

  final AppDatabase _db;

  static const formatVersion = 1;

  Future<String> exportJson() async {
    final tables = <String, List<Map<String, Object?>>>{};
    for (final table in _db.allTables) {
      final rows = await _db.customSelect('SELECT * FROM ${table.actualTableName}').get();
      tables[table.actualTableName] = [for (final r in rows) r.data];
    }
    return jsonEncode({
      'format': formatVersion,
      'schema': _db.schemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'tables': tables,
    });
  }

  /// Replaces all current data with the backup. Nothing changes if it fails.
  Future<void> importJson(String json) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException {
      throw BackupException('This is not a valid backup file.');
    }
    if (decoded is! Map || decoded['format'] != formatVersion || decoded['tables'] is! Map) {
      throw BackupException('This backup file is not supported.');
    }
    if ((decoded['schema'] as int? ?? 0) > _db.schemaVersion) {
      throw BackupException('This backup is from a newer version of the app.');
    }

    final known = {for (final t in _db.allTables) t.actualTableName: t};
    final data = (decoded['tables'] as Map).cast<String, Object?>();

    // Validate every table and column name before touching the database.
    for (final entry in data.entries) {
      final table = known[entry.key];
      if (table == null) throw BackupException('Unknown table "${entry.key}" in backup.');
      final columns = table.$columns.map((c) => c.name).toSet();
      for (final row in entry.value as List) {
        for (final name in (row as Map).keys) {
          if (!columns.contains(name)) {
            throw BackupException('Unknown column "$name" in "${entry.key}".');
          }
        }
      }
    }

    await _db.transaction(() async {
      await _db.customStatement('PRAGMA defer_foreign_keys = ON');
      for (final name in known.keys) {
        await _db.customStatement('DELETE FROM $name');
      }
      for (final entry in data.entries) {
        for (final row in (entry.value as List).cast<Map>()) {
          final cols = row.keys.cast<String>().toList();
          await _db.customInsert(
            'INSERT INTO ${entry.key} (${cols.join(', ')}) '
            'VALUES (${List.filled(cols.length, '?').join(', ')})',
            variables: [for (final c in cols) _toVariable(row[c])],
          );
        }
      }
    });
    // Raw SQL does not tell drift what changed, so screens already open would keep showing the old data.
    _db.markTablesUpdated(_db.allTables);
  }

  Variable _toVariable(Object? v) => switch (v) {
        null => const Variable<Object>(null),
        int i => Variable<int>(i),
        double d => Variable<double>(d),
        String s => Variable<String>(s),
        bool b => Variable<bool>(b),
        _ => throw BackupException('Unsupported value in backup.'),
      };
}

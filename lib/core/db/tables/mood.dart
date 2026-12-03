import 'package:drift/drift.dart';

import 'common.dart';

/// How a day felt, plus an optional journal entry. [day] is yyyy-MM-dd.
class MoodLogs extends Table with SyncColumns {
  TextColumn get day => text()();

  /// 1 (awful) to 5 (great), or 0 when not set.
  IntColumn get mood => integer().withDefault(const Constant(0))();

  /// 1 (drained) to 5 (energised), or 0 when not set.
  IntColumn get energy => integer().withDefault(const Constant(0))();

  /// Comma-separated tags such as `work,family`.
  TextColumn get tags => text().withDefault(const Constant(''))();

  /// Free-form journal text.
  TextColumn get journal => text().withDefault(const Constant(''))();

  /// "3 good things" style prompt.
  TextColumn get gratitude => text().withDefault(const Constant(''))();

  @override
  List<Set<Column>> get uniqueKeys => [
        {day},
      ];
}

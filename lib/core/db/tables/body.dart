import 'package:drift/drift.dart';

import 'common.dart';

/// Weight and body measurements for one day. [day] is yyyy-MM-dd.
/// Weight is in kg and lengths are in cm; any value may be left empty.
class BodyLogs extends Table with SyncColumns {
  TextColumn get day => text()();
  RealColumn get weight => real().nullable()();
  RealColumn get bodyFat => real().nullable()();
  RealColumn get waist => real().nullable()();
  RealColumn get chest => real().nullable()();
  RealColumn get hips => real().nullable()();
  RealColumn get arms => real().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();

  @override
  List<Set<Column>> get uniqueKeys => [
        {day},
      ];
}

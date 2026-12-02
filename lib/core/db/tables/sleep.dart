import 'package:drift/drift.dart';

import 'common.dart';

/// One night of sleep. [day] is the date you woke up (yyyy-MM-dd).
class SleepLogs extends Table with SyncColumns {
  TextColumn get day => text()();
  DateTimeColumn get bedtime => dateTime()();
  DateTimeColumn get wakeTime => dateTime()();

  /// 1 (poor) to 5 (great), or 0 when not rated.
  IntColumn get quality => integer().withDefault(const Constant(0))();

  /// Comma-separated tags such as `caffeine,screens`.
  TextColumn get tags => text().withDefault(const Constant(''))();
  TextColumn get note => text().withDefault(const Constant(''))();

  @override
  List<Set<Column>> get uniqueKeys => [
        {day},
      ];
}

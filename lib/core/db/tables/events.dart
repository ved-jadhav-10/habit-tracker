import 'package:drift/drift.dart';

import 'common.dart';

/// How an event repeats after its first day.
enum EventRepeat { none, daily, weekdays, weekly, monthly }

/// A calendar event. [day] is the first (or only) date, yyyy-MM-dd.
/// Times are minutes from midnight; both null means an all-day event.
class Events extends Table with SyncColumns {
  TextColumn get title => text()();
  TextColumn get icon => text().withDefault(const Constant('calendar'))();
  IntColumn get color => integer().withDefault(const Constant(0))(); // TagColor index
  TextColumn get day => text()();
  IntColumn get startMinute => integer().nullable()();
  IntColumn get endMinute => integer().nullable()();
  TextColumn get repeat => textEnum<EventRepeat>().withDefault(Constant(EventRepeat.none.name))();

  /// Last date a repeating event happens, or null to repeat forever.
  TextColumn get repeatUntil => text().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

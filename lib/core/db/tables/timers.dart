import 'package:drift/drift.dart';

import 'common.dart';
import 'tasks.dart';

/// An intermittent fast. [endedAt] is null while the fast is running.
class Fasts extends Table with SyncColumns {
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  IntColumn get targetHours => integer().withDefault(const Constant(16))();
}

/// A focus block (Pomodoro), optionally for a task. [endedAt] is null while it runs.
class FocusSessions extends Table with SyncColumns {
  TextColumn get day => text()(); // yyyy-MM-dd it started
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  IntColumn get plannedMinutes => integer()();
  TextColumn get taskId => text().nullable().references(Tasks, #id)();
  TextColumn get label => text().withDefault(const Constant(''))();
}

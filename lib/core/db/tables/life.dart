import 'package:drift/drift.dart';

import 'common.dart';

/// A long-term goal with optional target date and a checklist of milestones.
class Goals extends Table with SyncColumns {
  TextColumn get title => text()();
  TextColumn get icon => text().withDefault(const Constant('target'))();
  IntColumn get color => integer().withDefault(const Constant(0))(); // TagColor index
  TextColumn get targetDay => text().nullable()(); // yyyy-MM-dd
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get achievedAt => dateTime().nullable()();
}

class GoalMilestones extends Table with SyncColumns {
  TextColumn get goalId => text().references(Goals, #id)();
  TextColumn get title => text()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer().withDefault(const Constant(0))();
}

/// Money in or out. [amount] is always positive; [isIncome] says which way it went.
class Transactions extends Table with SyncColumns {
  TextColumn get day => text()(); // yyyy-MM-dd
  RealColumn get amount => real()();
  BoolColumn get isIncome => boolean().withDefault(const Constant(false))();
  TextColumn get category => text().withDefault(const Constant('Other'))();
  TextColumn get note => text().withDefault(const Constant(''))();
}

enum ReadStatus { toRead, reading, finished }

class Books extends Table with SyncColumns {
  TextColumn get title => text()();
  TextColumn get author => text().withDefault(const Constant(''))();
  IntColumn get totalPages => integer().withDefault(const Constant(0))();
  IntColumn get pagesRead => integer().withDefault(const Constant(0))();
  TextColumn get status => textEnum<ReadStatus>().withDefault(Constant(ReadStatus.toRead.name))();

  /// 1 to 5, or 0 when not rated.
  IntColumn get rating => integer().withDefault(const Constant(0))();
  TextColumn get note => text().withDefault(const Constant(''))();

  /// Day the book was finished, for books-per-month counts.
  TextColumn get finishedDay => text().nullable()();
}

enum WatchKind { movie, series, documentary, video }

enum WatchStatus { want, watching, watched, dropped }

/// Something on the watchlist.
class WatchItems extends Table with SyncColumns {
  TextColumn get title => text()();
  TextColumn get kind => textEnum<WatchKind>().withDefault(Constant(WatchKind.movie.name))();
  TextColumn get status => textEnum<WatchStatus>().withDefault(Constant(WatchStatus.want.name))();
  IntColumn get season => integer().withDefault(const Constant(0))();
  IntColumn get episode => integer().withDefault(const Constant(0))();
  IntColumn get rating => integer().withDefault(const Constant(0))();
  TextColumn get platform => text().withDefault(const Constant(''))();
  TextColumn get note => text().withDefault(const Constant(''))();
}

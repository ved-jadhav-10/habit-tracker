import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/common.dart';
import 'tables/habits.dart';
import 'tables/settings.dart';
import 'tables/sleep.dart';
import 'tables/tasks.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [TaskLists, Tasks, Subtasks, Habits, HabitLogs, SleepLogs, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'habit_tracker'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          // v2 added sleep logs.
          if (from < 2) await m.createTable(sleepLogs);
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}

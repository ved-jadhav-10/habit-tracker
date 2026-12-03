import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/body.dart';
import 'tables/common.dart';
import 'tables/events.dart';
import 'tables/food.dart';
import 'tables/habits.dart';
import 'tables/mood.dart';
import 'tables/settings.dart';
import 'tables/sleep.dart';
import 'tables/tasks.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [TaskLists, Tasks, Subtasks, Habits, HabitLogs, SleepLogs, MoodLogs, BodyLogs, Events, Foods, FoodLogs, SavedMeals, SavedMealItems, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'habit_tracker'));

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          // v2 added sleep logs.
          if (from < 2) await m.createTable(sleepLogs);
          // v3 added mood and journal entries.
          if (from < 3) await m.createTable(moodLogs);
          // v4 added body measurements.
          if (from < 4) await m.createTable(bodyLogs);
          // v5 added calendar events.
          if (from < 5) await m.createTable(events);
          // v6 added food tracking.
          if (from < 6) {
            await m.createTable(foods);
            await m.createTable(foodLogs);
            await m.createTable(savedMeals);
            await m.createTable(savedMealItems);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}

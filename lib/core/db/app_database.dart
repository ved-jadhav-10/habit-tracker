import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/body.dart';
import 'seed/exercise_seed.dart';
import 'tables/common.dart';
import 'tables/events.dart';
import 'tables/food.dart';
import 'tables/habits.dart';
import 'tables/life.dart';
import 'tables/mood.dart';
import 'tables/settings.dart';
import 'tables/sleep.dart';
import 'tables/tasks.dart';
import 'tables/timers.dart';
import 'tables/workouts.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [TaskLists, Tasks, Subtasks, Habits, HabitLogs, SleepLogs, MoodLogs, BodyLogs, Events, Foods, FoodLogs, SavedMeals, SavedMealItems, Exercises, Routines, RoutineExercises, WorkoutSessions, WorkoutSets, Goals, GoalMilestones, Transactions, Books, WatchItems, Fasts, FocusSessions, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'habit_tracker'));

  @override
  int get schemaVersion => 9;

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
          // v7 added workouts.
          if (from < 7) {
            await m.createTable(exercises);
            await m.createTable(routines);
            await m.createTable(routineExercises);
            await m.createTable(workoutSessions);
            await m.createTable(workoutSets);
          }
          // v8 added goals, finance, books and the watchlist.
          if (from < 8) {
            await m.createTable(goals);
            await m.createTable(goalMilestones);
            await m.createTable(transactions);
            await m.createTable(books);
            await m.createTable(watchItems);
          }
          // v9 added the fasting and focus timers.
          if (from < 9) {
            await m.createTable(fasts);
            await m.createTable(focusSessions);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await _seedExercises();
        },
      );

  /// Fills the exercise library on first launch. Soft-deleted rows count, so a
  /// library you emptied on purpose stays empty.
  Future<void> _seedExercises() async {
    final count = exercises.id.count();
    final existing = await (selectOnly(exercises)..addColumns([count])).map((r) => r.read(count)).getSingle();
    if ((existing ?? 0) > 0) return;
    await batch((b) {
      b.insertAll(exercises, [
        for (final e in seedExercises)
          ExercisesCompanion.insert(name: e.name, muscle: Value(e.muscle), kind: Value(e.kind)),
      ]);
    });
  }
}

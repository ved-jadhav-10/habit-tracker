import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/tables/food.dart';
import 'package:habit_tracker/core/db/tables/habits.dart';
import 'package:habit_tracker/core/db/tables/life.dart';
import 'package:habit_tracker/features/body/data/body_repository.dart';
import 'package:habit_tracker/features/fasting/data/fasting_repository.dart';
import 'package:habit_tracker/features/finance/data/finance_repository.dart';
import 'package:habit_tracker/features/focus/data/focus_repository.dart';
import 'package:habit_tracker/features/food/data/food_repository.dart';
import 'package:habit_tracker/features/goals/data/goal_repository.dart';
import 'package:habit_tracker/features/habits/data/habit_repository.dart';
import 'package:habit_tracker/features/mood/data/mood_repository.dart';
import 'package:habit_tracker/features/reading/data/reading_repository.dart';
import 'package:habit_tracker/features/schedule/data/event_repository.dart';
import 'package:habit_tracker/features/sleep/data/sleep_repository.dart';
import 'package:habit_tracker/features/tasks/data/task_repository.dart';
import 'package:habit_tracker/features/workouts/data/workout_repository.dart';

/// Fills every module with a couple of weeks of realistic data, with long names
/// on purpose so that layouts get stretched. Today is 2 December 2026.
Future<void> seedEverything(AppDatabase db) async {
  final today = DateTime(2026, 12, 2);
  String key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  final days = [for (var i = 13; i >= 0; i--) DateTime(today.year, today.month, today.day - i)];

  final habits = HabitRepository(db);
  final water = await habits.create(name: 'Drink water throughout the whole day', type: HabitType.count, target: 8, unit: 'glasses');
  final read = await habits.create(name: 'Read a chapter of a long novel', type: HabitType.duration, target: 20, reminderMinutes: 21 * 60);
  final sugar = await habits.create(name: 'No sugar', type: HabitType.avoid);
  for (final (i, d) in days.indexed) {
    await habits.setValue(water.id, key(d), (i % 9).toDouble());
    if (i.isEven) await habits.setValue(read.id, key(d), 25);
    if (i % 5 == 0) await habits.setValue(sugar.id, key(d), 1);
  }

  final tasks = TaskRepository(db);
  await tasks.create(title: 'Prepare the quarterly planning presentation for the whole team', day: key(today), priority: 3);
  await tasks.create(title: 'Call the landlord about the heating', day: key(days[10]), priority: 2);
  await tasks.create(title: 'Book dentist', day: key(today.add(const Duration(days: 2))));
  await tasks.create(title: 'Learn to play the guitar properly, with lessons');

  final events = EventRepository(db);
  await events.create(title: 'Very long recurring team standup meeting with everyone', day: key(days[0]), startMinute: 9 * 60 + 30, endMinute: 10 * 60);
  await events.create(title: 'Birthday', day: key(today));

  final sleep = SleepRepository(db);
  final moods = MoodRepository(db);
  final body = BodyRepository(db);
  for (final (i, d) in days.indexed) {
    await sleep.save(
      day: key(d),
      bedtime: DateTime(d.year, d.month, d.day - 1, 22 + i % 3, 15),
      wakeTime: DateTime(d.year, d.month, d.day, 6 + i % 2, 45),
      quality: 1 + i % 5,
    );
    await moods.save(day: key(d), mood: 1 + i % 5, energy: 1 + (i + 2) % 5, tags: ['work', 'family'], journal: 'A long day.');
    if (i % 3 == 0) await body.save(day: key(d), weight: 82.4 - i * 0.2, waist: 88);
  }

  final food = FoodRepository(db);
  final oats = await food.createFood(name: 'Overnight oats with blueberries and honey', brand: 'Homemade', kcal: 420, protein: 18, carbs: 60, fat: 12);
  final chicken = await food.createFood(name: 'Chicken salad', kcal: 1650, protein: 40, carbs: 20, fat: 15);
  await food.logFood(day: key(today), meal: MealType.breakfast, food: oats, servings: 1.5);
  await food.logFood(day: key(today), meal: MealType.lunch, food: chicken);

  final workouts = WorkoutRepository(db);
  final exercises = await workouts.watchExercises().first;
  await workouts.saveRoutine(
    name: 'Upper body strength and conditioning',
    weekdayMask: 127,
    items: [for (final e in exercises.take(3)) (exerciseId: e.id, sets: 3, reps: 8)],
  );
  final session = await workouts.startSession(day: key(days[12]), name: 'Push day');
  await workouts.addSet(session, exercises.first.id);
  await workouts.finishSession(session);

  final goals = GoalRepository(db);
  final goal = await goals.create(title: 'Run a marathon in under four hours next year');
  await goals.addMilestone(goal.id, 'Run 10k without stopping');

  final finance = FinanceRepository(db);
  await finance.add(day: key(today), amount: 123456.78, category: 'Shopping', note: 'A very expensive thing');
  await finance.add(day: key(today), amount: 3200, isIncome: true, category: 'Salary');

  final reading = ReadingRepository(db);
  await reading.saveBook(title: 'The Very Long Title of a Book About Many Things', author: 'Someone With A Long Name', totalPages: 640, pagesRead: 233, status: ReadStatus.reading, rating: 4);
  await reading.saveWatchItem(title: 'A Series With a Long Name', kind: WatchKind.series, status: WatchStatus.watching, season: 12, episode: 24, platform: 'Some Streaming Service', rating: 5);

  final fasting = FastingRepository(db);
  final f = await fasting.start(at: DateTime(2026, 11, 30, 20), targetHours: 16);
  await fasting.end(f.id, DateTime(2026, 12, 1, 13, 10));

  final focus = FocusRepository(db);
  final s = await focus.start(at: DateTime(2026, 12, 2, 9), minutes: 45, label: 'Write the quarterly planning document draft');
  await focus.finish(s.id, DateTime(2026, 12, 2, 9, 45));
}

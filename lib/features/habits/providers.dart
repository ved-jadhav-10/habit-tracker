import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/providers.dart';
import 'data/habit_repository.dart';

final habitRepositoryProvider =
    Provider<HabitRepository>((ref) => HabitRepository(ref.watch(appDatabaseProvider)));

final activeHabitsProvider =
    StreamProvider<List<Habit>>((ref) => ref.watch(habitRepositoryProvider).watchActive());

/// Logged values for a day key, keyed by habit id.
final habitDayLogsProvider = StreamProvider.family<Map<String, double>, String>(
  (ref, day) => ref.watch(habitRepositoryProvider).watchDay(day),
);

/// Every log for a habit, keyed by day.
final habitLogsProvider = StreamProvider.family<Map<String, double>, String>(
  (ref, habitId) => ref.watch(habitRepositoryProvider).watchLogs(habitId),
);

final habitProvider = StreamProvider.family<Habit?, String>(
  (ref, id) => ref.watch(habitRepositoryProvider).watchOne(id),
);

final archivedHabitsProvider =
    StreamProvider<List<Habit>>((ref) => ref.watch(habitRepositoryProvider).watchArchived());

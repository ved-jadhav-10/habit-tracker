import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/providers.dart';
import 'data/task_repository.dart';

final taskRepositoryProvider =
    Provider<TaskRepository>((ref) => TaskRepository(ref.watch(appDatabaseProvider)));

final allTasksProvider =
    StreamProvider<List<Task>>((ref) => ref.watch(taskRepositoryProvider).watchAll());

/// Tasks for a day key, including unfinished ones carried over.
final tasksForDayProvider = StreamProvider.family<List<Task>, String>(
  (ref, day) => ref.watch(taskRepositoryProvider).watchForDay(day),
);

final subtasksProvider = StreamProvider.family<List<Subtask>, String>(
  (ref, taskId) => ref.watch(taskRepositoryProvider).watchSubtasks(taskId),
);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/providers.dart';
import 'data/workout_repository.dart';
import 'domain/workout_logic.dart';

final workoutRepositoryProvider =
    Provider<WorkoutRepository>((ref) => WorkoutRepository(ref.watch(appDatabaseProvider)));

final exercisesProvider = StreamProvider<List<Exercise>>(
  (ref) => ref.watch(workoutRepositoryProvider).watchExercises(),
);

final routinesProvider = StreamProvider<List<RoutineWithExercises>>(
  (ref) => ref.watch(workoutRepositoryProvider).watchRoutines(),
);

final recentSessionsProvider = StreamProvider<List<WorkoutSession>>(
  (ref) => ref.watch(workoutRepositoryProvider).watchSessions(limit: 60),
);

final sessionProvider = StreamProvider.family<WorkoutSession?, String>(
  (ref, id) => ref.watch(workoutRepositoryProvider).watchSession(id),
);

final sessionSetsProvider = StreamProvider.family<List<SetEntry>, String>(
  (ref, id) => ref.watch(workoutRepositoryProvider).watchSets(id),
);

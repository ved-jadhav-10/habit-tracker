import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/providers.dart';
import '../../core/settings/providers.dart';
import 'data/workout_repository.dart';
import 'domain/rest_timer.dart';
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

/// Clock used by the rest timer; overridden in tests.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

class RestTimer extends Notifier<RestState> {
  @override
  RestState build() => const RestState();

  DateTime get _now => ref.read(clockProvider)();

  void start(int seconds) => state = state.start(_now, seconds);
  void adjust(int seconds) => state = state.adjust(_now, seconds);
  void stop() => state = const RestState();
}

final restTimerProvider = NotifierProvider<RestTimer, RestState>(RestTimer.new);

/// Default rest after ticking a set, in seconds. 0 means off.
final restSecondsProvider = Provider<int>((ref) {
  final s = ref.watch(settingsProvider).value ?? const {};
  return int.tryParse(s['rest_seconds'] ?? '') ?? 90;
});

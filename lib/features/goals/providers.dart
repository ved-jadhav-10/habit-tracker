import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import 'data/goal_repository.dart';

final goalRepositoryProvider =
    Provider<GoalRepository>((ref) => GoalRepository(ref.watch(appDatabaseProvider)));

final goalsProvider = StreamProvider<List<GoalWithMilestones>>(
  (ref) => ref.watch(goalRepositoryProvider).watchGoals(),
);

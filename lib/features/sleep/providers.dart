import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/providers.dart';
import 'data/sleep_repository.dart';

final sleepRepositoryProvider =
    Provider<SleepRepository>((ref) => SleepRepository(ref.watch(appDatabaseProvider)));

/// The most recent nights, newest first.
final recentSleepProvider = StreamProvider<List<SleepLog>>(
  (ref) => ref.watch(sleepRepositoryProvider).watchRange(),
);

final sleepForDayProvider = StreamProvider.family<SleepLog?, String>(
  (ref, day) => ref.watch(sleepRepositoryProvider).watchDay(day),
);

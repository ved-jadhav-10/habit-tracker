import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/providers.dart';
import 'data/mood_repository.dart';

final moodRepositoryProvider =
    Provider<MoodRepository>((ref) => MoodRepository(ref.watch(appDatabaseProvider)));

/// All entries, newest first.
final recentMoodProvider = StreamProvider<List<MoodLog>>(
  (ref) => ref.watch(moodRepositoryProvider).watchRange(),
);

final moodForDayProvider = StreamProvider.family<MoodLog?, String>(
  (ref, day) => ref.watch(moodRepositoryProvider).watchDay(day),
);

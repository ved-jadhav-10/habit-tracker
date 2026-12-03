import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/providers.dart';
import '../../core/settings/providers.dart';
import 'data/fasting_repository.dart';

final fastingRepositoryProvider = Provider<FastingRepository>((ref) => FastingRepository(ref.watch(appDatabaseProvider)));

final activeFastProvider = StreamProvider<Fast?>((ref) => ref.watch(fastingRepositoryProvider).watchActive());

final fastHistoryProvider = StreamProvider<List<Fast>>((ref) => ref.watch(fastingRepositoryProvider).watchHistory());

/// Last chosen fasting window in hours, remembered between fasts.
final fastingPlanProvider = Provider<int>((ref) {
  final s = ref.watch(settingsProvider).value ?? const {};
  return int.tryParse(s['fasting_plan'] ?? '') ?? 16;
});

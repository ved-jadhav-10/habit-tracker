import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/providers.dart';
import '../../core/settings/providers.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/today_provider.dart';
import 'data/focus_repository.dart';

final focusRepositoryProvider = Provider<FocusRepository>((ref) => FocusRepository(ref.watch(appDatabaseProvider)));

final activeFocusProvider = StreamProvider<FocusSession?>((ref) => ref.watch(focusRepositoryProvider).watchActive());

/// Finished focus blocks from the last 7 days, newest first.
final recentFocusProvider = StreamProvider<List<FocusSession>>((ref) {
  final today = ref.watch(todayProvider);
  final from = DateTime(today.year, today.month, today.day - 6);
  return ref.watch(focusRepositoryProvider).watchRange(dayKey(from), dayKey(today));
});

/// Last chosen block length in minutes.
final focusLengthProvider = Provider<int>((ref) {
  final s = ref.watch(settingsProvider).value ?? const {};
  return int.tryParse(s['focus_minutes'] ?? '') ?? 25;
});

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../db/providers.dart';
import 'settings_repository.dart';

final settingsRepositoryProvider =
    Provider<SettingsRepository>((ref) => SettingsRepository(ref.watch(appDatabaseProvider)));

/// All settings as a map. Empty until the first read finishes.
final settingsProvider = StreamProvider<Map<String, String>>(
  (ref) => ref.watch(settingsRepositoryProvider).watchAll(),
);

/// A double setting, or [fallback] when unset or not a number.
double settingDouble(Map<String, String> s, String key, double fallback) =>
    double.tryParse(s[key] ?? '') ?? fallback;

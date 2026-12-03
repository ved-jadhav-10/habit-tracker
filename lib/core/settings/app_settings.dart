import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';

/// Light, dark, or follow the phone.
final themeModeProvider = Provider<ThemeMode>((ref) {
  final s = ref.watch(settingsProvider).value ?? const {};
  return switch (s['theme_mode']) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
});

/// Ids of Track pages the user has switched off.
final hiddenModulesProvider = Provider<Set<String>>((ref) {
  final s = ref.watch(settingsProvider).value ?? const {};
  return (s['hidden_modules'] ?? '').split(',').where((m) => m.isNotEmpty).toSet();
});

/// Hours of sleep to aim for each night.
final sleepGoalProvider = Provider<double>((ref) {
  final s = ref.watch(settingsProvider).value ?? const {};
  return settingDouble(s, 'sleep_goal', 8);
});

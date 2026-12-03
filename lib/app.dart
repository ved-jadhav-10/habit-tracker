import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/home_widget/home_widget_sync.dart';
import 'core/notifications/reminder_sync.dart';
import 'core/router/app_router.dart';
import 'core/settings/app_settings.dart';
import 'core/settings/providers.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/ui/onboarding_screen.dart';

class App extends ConsumerStatefulWidget {
  const App({super.key, this.onboarding = false});

  /// Show the first-run welcome until it has been completed. Off in most tests.
  final bool onboarding;

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> {
  /// Decided once from the first settings read, so a later restore cannot bounce back to it.
  bool? _needsOnboarding;

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    if (widget.onboarding && _needsOnboarding == null) {
      final settings = ref.watch(settingsProvider);
      if (settings.hasValue) _needsOnboarding = settings.value![onboardedKey] != '1';
    }
    if (widget.onboarding && _needsOnboarding != false) {
      return MaterialApp(
        title: 'Habit Tracker',
        debugShowCheckedModeBanner: false,
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: themeMode,
        home: _needsOnboarding == null
            ? const Scaffold()
            : OnboardingScreen(onDone: () => setState(() => _needsOnboarding = false)),
      );
    }
    return MaterialApp.router(
      title: 'Habit Tracker',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      routerConfig: appRouter,
      builder: (context, child) => ReminderSync(child: HomeWidgetSync(child: child ?? const SizedBox.shrink())),
    );
  }
}

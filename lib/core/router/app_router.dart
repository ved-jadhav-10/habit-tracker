import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/body/ui/body_screen.dart';
import '../../features/fasting/ui/fasting_screen.dart';
import '../../features/focus/ui/focus_screen.dart';
import '../../features/food/ui/food_screen.dart';
import '../../features/finance/ui/finance_screen.dart';
import '../../features/goals/ui/goals_screen.dart';
import '../../features/habits/ui/habit_detail_screen.dart';
import '../../features/reading/ui/reading_screen.dart';
import '../../features/habits/ui/habits_screen.dart';
import '../../features/insights/ui/insights_screen.dart';
import '../../features/mood/ui/mood_screen.dart';
import '../../features/settings/ui/settings_screen.dart';
import '../../features/sleep/ui/sleep_screen.dart';
import '../../features/workouts/ui/workouts_screen.dart';
import '../../features/plan/ui/plan_screen.dart';
import '../../features/today/ui/today_screen.dart';
import '../../features/track/ui/track_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/today',
  routes: [
    GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _Shell(shell: shell),
      branches: [
        _branch('/today', const TodayScreen()),
        _branch('/plan', const PlanScreen()),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/track',
              builder: (_, _) => const TrackScreen(),
              routes: [
                GoRoute(path: 'fasting', builder: (_, _) => const FastingScreen()),
                GoRoute(path: 'focus', builder: (_, _) => const FocusScreen()),
                GoRoute(
                  path: 'goals',
                  builder: (_, _) => const GoalsScreen(),
                ),
                GoRoute(
                  path: 'finance',
                  builder: (_, _) => const FinanceScreen(),
                ),
                GoRoute(
                  path: 'reading',
                  builder: (_, _) => const ReadingScreen(),
                ),
                GoRoute(
                  path: 'workouts',
                  builder: (_, _) => const WorkoutsScreen(),
                ),
                GoRoute(
                  path: 'food',
                  builder: (_, _) => const FoodScreen(),
                ),
                GoRoute(
                  path: 'body',
                  builder: (_, _) => const BodyScreen(),
                ),
                GoRoute(
                  path: 'mood',
                  builder: (_, _) => const MoodScreen(),
                ),
                GoRoute(
                  path: 'sleep',
                  builder: (_, _) => const SleepScreen(),
                ),
                GoRoute(
                  path: 'habits',
                  builder: (_, _) => const HabitsScreen(),
                  routes: [
                    GoRoute(
                      path: ':id',
                      builder: (_, state) =>
                          HabitDetailScreen(habitId: state.pathParameters['id']!),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        _branch('/insights', const InsightsScreen()),
      ],
    ),
  ],
);

StatefulShellBranch _branch(String path, Widget screen) => StatefulShellBranch(
      routes: [GoRoute(path: path, builder: (_, _) => screen)],
    );

class _Shell extends StatelessWidget {
  const _Shell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: const [
          NavigationDestination(icon: Icon(LucideIcons.sun), label: 'Today'),
          NavigationDestination(icon: Icon(LucideIcons.calendarDays), label: 'Plan'),
          NavigationDestination(icon: Icon(LucideIcons.layoutGrid), label: 'Track'),
          NavigationDestination(icon: Icon(LucideIcons.chartNoAxesColumn), label: 'Insights'),
        ],
      ),
    );
  }
}

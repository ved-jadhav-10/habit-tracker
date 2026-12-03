import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/habits/providers.dart';
import '../../features/schedule/providers.dart';
import '../../features/tasks/providers.dart';
import '../utils/dates.dart';
import '../utils/today_provider.dart';
import 'home_widget_service.dart';
import 'today_summary.dart';

/// Replaced in main() on Android with the real widget.
final homeWidgetServiceProvider = Provider<HomeWidgetService>((_) => const NoopHomeWidgetService());

/// Today's summary for the widget, or null until the data has loaded.
final todaySummaryProvider = Provider<TodaySummary?>((ref) {
  final key = dayKey(ref.watch(todayProvider));
  final habits = ref.watch(activeHabitsProvider);
  final values = ref.watch(habitDayLogsProvider(key));
  final tasks = ref.watch(tasksForDayProvider(key));
  final events = ref.watch(allEventsProvider);
  if (!habits.hasValue || !values.hasValue || !tasks.hasValue || !events.hasValue) return null;
  return buildTodaySummary(
    now: DateTime.now(),
    habits: habits.value!,
    values: values.value!,
    tasks: tasks.value!,
    events: events.value!,
  );
});

/// Keeps the home-screen widget up to date while the app runs.
class HomeWidgetSync extends ConsumerStatefulWidget {
  const HomeWidgetSync({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<HomeWidgetSync> createState() => _HomeWidgetSyncState();
}

class _HomeWidgetSyncState extends ConsumerState<HomeWidgetSync> {
  Timer? _debounce;
  TodaySummary? _pushed;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    if (!ref.read(homeWidgetServiceProvider).enabled) return;
    ref.listenManual(todaySummaryProvider, (_, next) => _queue(next), fireImmediately: true);
    // "Next event" depends on the time, so refresh when the app is opened or left.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(todaySummaryProvider),
      onPause: () => ref.invalidate(todaySummaryProvider),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }

  void _queue(TodaySummary? next) {
    if (next == null) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      if (next == _pushed) return;
      _pushed = next;
      try {
        await ref.read(homeWidgetServiceProvider).push(next);
      } catch (e) {
        debugPrint('Could not update the home-screen widget: $e');
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

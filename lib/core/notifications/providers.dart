import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/fasting/providers.dart';
import '../../features/focus/providers.dart';
import '../../features/habits/providers.dart';
import '../../features/schedule/providers.dart';
import '../../features/tasks/providers.dart';
import '../settings/providers.dart';
import '../utils/dates.dart';
import '../utils/today_provider.dart';
import 'notification_service.dart';
import 'reminder_plan.dart';

/// Replaced in main() with the real service.
final notificationServiceProvider = Provider<NotificationService>((_) => const NoopNotificationService());

/// Choices for reminding before timed events and tasks, in minutes; -1 is off.
const eventLeadOptions = [-1, 0, 10, 30, 60];

String eventLeadLabel(int minutes) => switch (minutes) {
      -1 => 'Off',
      0 => 'At start',
      60 => '1 hour before',
      _ => '$minutes min before',
    };

/// Minutes before timed events and tasks, or -1 for off. Defaults to 10.
final eventLeadProvider = Provider<int>((ref) {
  final s = ref.watch(settingsProvider).value ?? const {};
  return int.tryParse(s['event_reminder'] ?? '') ?? 10;
});

/// Daily check-in time in minutes from midnight, or null when off.
final checkInProvider = Provider<int?>((ref) {
  final s = ref.watch(settingsProvider).value ?? const {};
  return int.tryParse(s['checkin_minutes'] ?? '');
});

/// The next week of reminders, or null until all the data has loaded.
final plannedRemindersProvider = Provider<List<PlannedReminder>?>((ref) {
  ref.watch(todayProvider); // re-plan when the day rolls over
  final now = DateTime.now();
  final habits = ref.watch(activeHabitsProvider);
  final values = ref.watch(habitDayLogsProvider(dayKey(now)));
  final events = ref.watch(allEventsProvider);
  final tasks = ref.watch(allTasksProvider);
  final settings = ref.watch(settingsProvider);
  final fast = ref.watch(activeFastProvider);
  final focus = ref.watch(activeFocusProvider);
  if (!habits.hasValue || !values.hasValue || !events.hasValue || !tasks.hasValue || !settings.hasValue ||
      !fast.hasValue || !focus.hasValue) {
    return null;
  }
  final lead = ref.watch(eventLeadProvider);
  return planReminders(
    now: now,
    habits: habits.value!,
    todayValues: values.value!,
    events: events.value!,
    tasks: tasks.value!,
    eventLead: lead < 0 ? null : lead,
    checkIn: ref.watch(checkInProvider),
    fast: fast.value,
    focus: focus.value,
  );
});

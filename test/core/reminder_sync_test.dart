import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/notifications/notification_service.dart';
import 'package:habit_tracker/core/notifications/providers.dart';
import 'package:habit_tracker/core/notifications/reminder_plan.dart';
import 'package:habit_tracker/core/settings/providers.dart';
import 'package:habit_tracker/features/habits/providers.dart';
import 'package:material_ui/material_ui.dart';

class _FakeService extends NotificationService {
  final scheduled = <List<PlannedReminder>>[];
  int permissionRequests = 0;

  @override
  bool get enabled => true;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> replaceAll(List<PlannedReminder> reminders) async => scheduled.add(reminders);
}

void main() {
  testWidgets('schedules habit reminders and asks for permission once', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final service = _FakeService();
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      notificationServiceProvider.overrideWithValue(service),
    ]);
    addTearDown(() async {
      container.dispose();
      await db.close();
    });

    Future<void> wait() async {
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
        await tester.pump(const Duration(seconds: 1));
      }
    }

    await tester.runAsync(() => container.read(habitRepositoryProvider).create(name: 'Stretch', reminderMinutes: 23 * 60 + 59));
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const App()));
    await wait();

    expect(service.scheduled, isNotEmpty);
    expect(service.scheduled.last.map((r) => r.title).toSet(), {'Stretch'});
    expect(service.permissionRequests, 1);

    // A change re-plans without asking again.
    await tester.runAsync(() => container.read(settingsRepositoryProvider).set('checkin_minutes', '${23 * 60 + 58}'));
    await wait();
    expect(service.scheduled.last.map((r) => r.title), contains('How was today?'));
    expect(service.permissionRequests, 1);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  });
}

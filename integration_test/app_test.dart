import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/home_widget/home_widget_service.dart';
import 'package:habit_tracker/core/home_widget/today_summary.dart';
import 'package:habit_tracker/core/router/app_router.dart';
import 'package:habit_tracker/core/services/backup_service.dart';
import 'package:habit_tracker/core/utils/dates.dart';
import 'package:habit_tracker/features/habits/data/habit_repository.dart';
import 'package:habit_tracker/features/track/modules.dart';
import 'package:home_widget/home_widget.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../test/polish/seed.dart';
import 'support.dart';

/// Runs on a real Android system (emulator or phone) against the real app: real plugins and
/// an on-disk database. Every test wipes the database first, so they can run in any order.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final notifications = FlutterLocalNotificationsPlugin();
  final androidNotifications = notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()!;

  Future<List<PendingNotificationRequest>> pending() => notifications.pendingNotificationRequests();

  Future<List<Habit>> habitRows(AppDatabase db) => db.select(db.habits).get();

  Future<String?> setting(AppDatabase db, String key) async {
    final rows = await db.customSelect('SELECT value FROM settings WHERE key = ?', variables: [Variable<String>(key)]).get();
    return rows.isEmpty ? null : rows.single.read<String>('value');
  }

  Future<Map<String, int>> rowCounts(AppDatabase db) async {
    final counts = <String, int>{};
    for (final table in db.allTables) {
      final name = table.actualTableName;
      if (name == 'settings') continue; // the running app writes its own flags here
      final row = await db.customSelect('SELECT COUNT(*) AS c FROM $name').getSingle();
      counts[name] = row.read<int>('c');
    }
    return counts;
  }

  testWidgets('first run: onboarding through the UI lands on Today and survives a restart', (tester) async {
    await launch(tester, fresh: true);
    await completeOnboarding(tester, habits: ['Drink water']);

    expect(find.text('Drink water'), findsWidgets);
    var db = dbOf(tester);
    expect(await setting(db, 'onboarded'), '1');
    expect((await habitRows(db)).map((h) => h.name), ['Drink water']);

    // Closing and reopening the app must keep the data and skip the welcome.
    await launch(tester);
    await waitFor(tester, () => find.byTooltip('Add').evaluate().isNotEmpty, reason: 'Today after a restart');
    expect(find.text('Welcome'), findsNothing);
    expect(find.text('Drink water'), findsWidgets);
    db = dbOf(tester);
    expect((await habitRows(db)).map((h) => h.name), ['Drink water']);
    await shutdown(tester);
  });

  testWidgets('creating a habit through the UI stores it in the real database', (tester) async {
    await launch(tester, fresh: true);
    await completeOnboarding(tester);
    expect(await habitRows(dbOf(tester)), isEmpty);

    await addHabitThroughUi(tester, 'Stretch every morning');
    var rows = await habitRows(dbOf(tester));
    expect(rows, hasLength(1));
    expect(rows.single.name, 'Stretch every morning');
    expect(rows.single.reminderMinutes, isNull);

    // Reopen the app: the habit comes back from the file on disk.
    await launch(tester);
    expect(find.text('Stretch every morning'), findsWidgets);
    rows = await habitRows(dbOf(tester));
    expect(rows.map((h) => h.name), ['Stretch every morning']);
    await shutdown(tester);
  });

  testWidgets('a habit reminder becomes real pending notifications, and removing it clears them', (tester) async {
    await launch(tester, fresh: true);
    await completeOnboarding(tester);

    // The permission is granted before the run (see tool/run_device_tests.sh): the Android 13+
    // system dialog cannot be tapped from here. Asking again must return at once.
    expect(await androidNotifications.areNotificationsEnabled(), isTrue,
        reason: 'POST_NOTIFICATIONS is not granted; the device script should have run `adb shell pm grant`');
    expect(await androidNotifications.requestNotificationsPermission().timeout(const Duration(seconds: 10)), isTrue);

    // With nothing to remind about, the first sync leaves nothing pending.
    await waitFor(tester, () async => (await pending()).isEmpty, reason: 'no pending notifications on a fresh install');

    await addHabitThroughUi(tester, 'Evening stretch', withReminder: true);
    final habit = (await habitRows(dbOf(tester))).single;
    expect(habit.reminderMinutes, 9 * 60);

    // One notification per upcoming day, at most a week ahead (today's 09:00 may have passed).
    await waitFor(tester, () async => (await pending()).length >= 6, reason: 'the reminder to be scheduled');
    final requests = await pending();
    expect(requests.length, inInclusiveRange(6, 7));
    for (final r in requests) {
      expect(r.title, 'Evening stretch');
      expect(r.body, 'Time for your habit');
    }
    expect(await setting(dbOf(tester), 'notifications_asked'), '1');

    // Editing the habit to drop the reminder re-plans and cancels them all.
    await tester.tap(find.text('Evening stretch').first);
    await settle(tester);
    await tester.ensureVisible(find.byTooltip('Remove reminder'));
    await tester.tap(find.byTooltip('Remove reminder'));
    await tester.pump();
    final save = find.widgetWithText(FilledButton, 'Save');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await settle(tester);
    expect((await habitRows(dbOf(tester))).single.reminderMinutes, isNull);
    await waitFor(tester, () async => (await pending()).isEmpty, reason: 'pending notifications to be cancelled');
    await shutdown(tester);
  });

  testWidgets('backup export writes a real file and restore brings the data back', (tester) async {
    await launch(tester, fresh: true);
    await completeOnboarding(tester);
    final db = dbOf(tester);
    await seedEverything(db);

    final before = await rowCounts(db);
    expect(before['habits'], greaterThan(0));
    expect(before['habit_logs'], greaterThan(0));
    expect(before['exercises'], greaterThan(0));
    final habitNames = (await habitRows(db)).map((h) => h.name).toSet();

    final service = BackupService(db);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/habit_tracker_backup_test.json');
    await file.writeAsString(await service.exportJson());
    expect(file.lengthSync(), greaterThan(1000));
    final decoded = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    expect(decoded['format'], BackupService.formatVersion);
    expect(decoded['schema'], db.schemaVersion);

    // Wipe and change data after the export.
    await db.delete(db.habitLogs).go();
    await db.delete(db.habits).go();
    await db.customStatement("UPDATE settings SET value = 'changed' WHERE key = 'onboarded'");
    expect((await rowCounts(db))['habits'], 0);

    await service.importJson(await file.readAsString());
    expect(await rowCounts(db), before);
    expect((await habitRows(db)).map((h) => h.name).toSet(), habitNames);
    expect(await setting(db, 'onboarded'), '1');

    // The restored habits are visible in the UI again.
    await settle(tester);
    appRouter.go('/track/habits');
    await settle(tester);
    expect(find.text('No sugar'), findsOneWidget);

    // A broken file is rejected without touching the data.
    await expectLater(service.importJson('this is not json'), throwsA(isA<BackupException>()));
    expect(await rowCounts(db), before);

    await file.delete();
    await shutdown(tester);
  });

  testWidgets('home-screen widget sync runs on device and the saved data reads back', (tester) async {
    await launch(tester, fresh: true);
    await completeOnboarding(tester);
    final db = dbOf(tester);

    // The running app pushes the summary by itself shortly after launch.
    await waitFor(tester, () async => await HomeWidget.getWidgetData<String>('habits') == 'No habits today',
        reason: 'the first widget update');
    expect(await HomeWidget.getWidgetData<String>('date'), isNotEmpty);
    expect(await HomeWidget.getWidgetData<int>('progress'), 0);

    final repo = HabitRepository(db);
    final habit = await repo.create(name: 'Widget habit');
    await waitFor(tester, () async => await HomeWidget.getWidgetData<String>('habits') == '0 of 1 habits done',
        reason: 'the widget to show the new habit');

    await repo.setValue(habit.id, dayKey(DateTime.now()), 1);
    await waitFor(tester, () async => await HomeWidget.getWidgetData<String>('habits') == '1 of 1 habits done',
        reason: 'the widget to show the finished habit');
    expect(await HomeWidget.getWidgetData<int>('progress'), 100);

    // Calling the service directly must not throw either, even with no widget on the home screen.
    const service = AndroidHomeWidgetService();
    await service.push(const TodaySummary(date: 'Monday, 1 January', habits: '2 of 3 habits done', tasks: '1 task left', next: 'Next: 9:00 AM Standup', progress: 67));
    expect(await HomeWidget.getWidgetData<String>('habits'), '2 of 3 habits done');
    expect(await HomeWidget.getWidgetData<String>('next'), 'Next: 9:00 AM Standup');
    expect(await HomeWidget.getWidgetData<int>('progress'), 67);
    expect(await HomeWidget.getInstalledWidgets(), isEmpty);
    await shutdown(tester);
  });

  testWidgets('every main screen opens on the device without exceptions', (tester) async {
    await launch(tester, fresh: true);
    await completeOnboarding(tester);
    await seedEverything(dbOf(tester));
    await settle(tester);

    var step = 'start';
    Future<void> check() async {
      await settle(tester);
      expect(tester.takeException(), isNull, reason: 'exception at $step');
    }

    String path() => appRouter.routerDelegate.currentConfiguration.last.matchedLocation;

    await check();
    for (final (tab, route) in [('Plan', '/plan'), ('Insights', '/insights'), ('Today', '/today')]) {
      step = tab;
      await tester.tap(find.text(tab).last);
      await check();
      expect(path(), route);
    }
    await tester.tap(find.text('Plan').last);
    await check();
    for (final view in ['Board', 'Schedule']) {
      step = view;
      await tester.tap(find.text(view));
      await check();
    }

    for (final m in trackModules) {
      await tester.tap(find.text('Track').last);
      await check();
      await tester.scrollUntilVisible(find.text(m.name), 200, scrollable: find.byType(Scrollable).first);
      step = m.name;
      await tester.tap(find.text(m.name));
      await check();
      expect(path(), m.route, reason: 'opening ${m.name}');
      await tester.pageBack();
      await check();
    }

    await tester.tap(find.text('Today').last);
    await check();
    step = 'Settings';
    await tester.tap(find.byTooltip('Settings'));
    await check();
    expect(path(), '/settings');
    await shutdown(tester);
  });
}

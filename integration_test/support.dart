import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/router/app_router.dart';
import 'package:habit_tracker/main.dart' as app;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

/// Lets timers, plugin calls and database streams run for real, then draws the frames.
Future<void> settle(WidgetTester tester, {int ms = 250}) async {
  await Future<void>.delayed(Duration(milliseconds: ms));
  await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 30));
}

/// Polls [condition] (pumping frames in between) until it holds or [timeout] passes.
Future<void> waitFor(
  WidgetTester tester,
  FutureOr<bool> Function() condition, {
  Duration timeout = const Duration(seconds: 30),
  required String reason,
}) async {
  final end = DateTime.now().add(timeout);
  while (!await condition()) {
    if (DateTime.now().isAfter(end)) fail('Timed out after ${timeout.inSeconds}s waiting for: $reason');
    await tester.pump(const Duration(milliseconds: 100));
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }
}

/// Tears the running app down so its database connection is closed.
Future<void> shutdown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  await Future<void>.delayed(const Duration(milliseconds: 400));
}

/// Starts the real app (real `main` setup, real plugins, real on-disk database).
/// With [fresh] the database file is deleted first, as on a first install.
Future<void> launch(WidgetTester tester, {bool fresh = false}) async {
  await shutdown(tester);
  if (fresh) await wipeDatabase();
  appRouter.go('/today'); // the router is global; start every launch on Today
  await tester.pumpWidget(await app.buildApp());
  await settle(tester);
}

/// Deletes the app's database files from the documents directory.
Future<void> wipeDatabase() async {
  final dir = await getApplicationDocumentsDirectory();
  for (final suffix in ['', '-wal', '-shm', '-journal']) {
    final file = File('${dir.path}/habit_tracker.sqlite$suffix');
    if (file.existsSync()) await file.delete();
  }
}

/// The container of the running app.
ProviderContainer containerOf(WidgetTester tester) => ProviderScope.containerOf(tester.element(find.byType(App)));

/// The running app's database.
AppDatabase dbOf(WidgetTester tester) => containerOf(tester).read(appDatabaseProvider);

/// Walks the first-run welcome through the UI. Picks the starter habits named in [habits].
Future<void> completeOnboarding(WidgetTester tester, {List<String> habits = const []}) async {
  await waitFor(tester, () => find.text('Welcome').evaluate().isNotEmpty, reason: 'the welcome screen');
  await settle(tester);
  await tester.tap(find.text('Get started'));
  await settle(tester);
  expect(find.text('What do you want to track?'), findsOneWidget);
  await tester.tap(find.text('Next'));
  await settle(tester);
  expect(find.text('Pick a few habits'), findsOneWidget);
  for (final name in habits) {
    await tester.tap(find.text(name));
    await tester.pump();
  }
  await tester.tap(find.text('Next'));
  await settle(tester);
  expect(find.text('Daily goals'), findsOneWidget);
  await tester.tap(find.text('Start'));
  await waitFor(tester, () => find.byTooltip('Add').evaluate().isNotEmpty, reason: 'the Today screen after onboarding');
  await settle(tester);
}

/// Adds a habit through the "Add habit" form on Today. [withReminder] taps the reminder
/// button and accepts the time picker's default (09:00).
Future<void> addHabitThroughUi(WidgetTester tester, String name, {bool withReminder = false}) async {
  final semantics = tester.ensureSemantics();
  await tester.tap(find.bySemanticsLabel('Add habit'));
  await settle(tester);
  semantics.dispose();

  final nameField = find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == 'Habit name');
  expect(nameField, findsOneWidget);
  await tester.enterText(nameField, name);
  await tester.pump();

  if (withReminder) {
    await tester.ensureVisible(find.text('No reminder'));
    await tester.tap(find.text('No reminder'));
    await settle(tester);
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect(find.text('No reminder'), findsNothing);
  }

  final save = find.widgetWithText(FilledButton, 'Add habit');
  await tester.ensureVisible(save);
  await tester.tap(save);
  await settle(tester);
  expect(find.text(name), findsWidgets);
}

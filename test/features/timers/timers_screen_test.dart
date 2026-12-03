import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/utils/clock.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:habit_tracker/features/fasting/providers.dart';
import 'package:habit_tracker/features/focus/providers.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late StreamController<DateTime> clock;
  final start = DateTime(2026, 12, 2, 8);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = StreamController<DateTime>.broadcast();
    container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      todayProvider.overrideWithValue(DateTime(2026, 12, 2)),
      nowProvider.overrideWith((ref) => clock.stream),
    ]);
    // Keep the fake clock alive so every tick is seen, as a ticking screen would.
    container.listen(nowProvider, (_, _) {});
  });
  tearDown(() async {
    container.dispose();
    await clock.close();
    await db.close();
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }

  Future<void> tick(WidgetTester tester, DateTime time) async {
    clock.add(time);
    await settle(tester);
  }

  Future<void> open(WidgetTester tester, String module) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const App()));
    await tester.pump();
    await tick(tester, start);
    await tester.tap(find.text('Track'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(module), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text(module));
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  }

  testWidgets('fasting: start an 18:6 fast, watch it run and end it', (tester) async {
    await open(tester, 'Fasting');
    expect(find.textContaining('No fasts yet'), findsOneWidget);

    await tester.tap(find.text('18:6'));
    await settle(tester);
    await tester.tap(find.text('Start fast'));
    await settle(tester);
    await tick(tester, start.add(const Duration(hours: 9, minutes: 30)));
    expect(find.text('9:30:00'), findsOneWidget);
    expect(find.text('8h 30m to go'), findsOneWidget);

    await tick(tester, start.add(const Duration(hours: 19)));
    expect(find.text('Goal reached'), findsOneWidget);
    await tester.tap(find.text('End fast'));
    await settle(tester);

    final history = (await tester.runAsync(() => container.read(fastingRepositoryProvider).watchHistory().first))!;
    expect(history.single.targetHours, 18);
    expect(history.single.endedAt, start.add(const Duration(hours: 19)));
    expect(find.text('/ 18h'), findsOneWidget); // history row
    expect(find.text('100%'), findsOneWidget); // reached goal
    await close(tester);
  });

  testWidgets('focus: run a block and stop it early to save the minutes', (tester) async {
    await open(tester, 'Focus');
    await tester.tap(find.text('45 min'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'What are you working on?'), 'Write report');
    await tester.tap(find.text('Start focus'));
    await settle(tester);

    await tick(tester, start.add(const Duration(minutes: 20)));
    expect(find.text('25:00'), findsOneWidget);
    await tester.tap(find.text('Stop and save'));
    await settle(tester);

    final done = (await tester.runAsync(
        () => container.read(focusRepositoryProvider).watchRange('2026-12-02', '2026-12-02').first))!;
    expect(done.single.label, 'Write report');
    expect(done.single.plannedMinutes, 45);
    expect(find.text('20 min'), findsOneWidget); // recent row
    await close(tester);
  });

  testWidgets('focus: a block that runs out saves itself as complete', (tester) async {
    await open(tester, 'Focus');
    await tester.tap(find.text('15 min'));
    await settle(tester);
    await tester.tap(find.text('Start focus'));
    await settle(tester);
    await tick(tester, start.add(const Duration(minutes: 16)));

    final done = (await tester.runAsync(
        () => container.read(focusRepositoryProvider).watchRange('2026-12-02', '2026-12-02').first))!;
    expect(done.single.endedAt, start.add(const Duration(minutes: 15)));
    expect(find.text('Focus block done'), findsOneWidget);
    await close(tester);
  });
}

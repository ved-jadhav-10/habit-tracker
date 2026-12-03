import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/settings/providers.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }

  testWidgets('week and month views summarise the data and the review saves', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.runAsync(() async {
      final h = await db.into(db.habits).insertReturning(HabitsCompanion.insert(name: 'Meditate'));
      await (db.update(db.habits)..where((x) => x.id.equals(h.id)))
          .write(HabitsCompanion(createdAt: Value(DateTime(2026, 1, 1).toUtc())));
      for (final d in ['2026-11-30', '2026-12-01', '2026-12-02']) {
        await db.into(db.habitLogs).insert(HabitLogsCompanion.insert(habitId: h.id, day: d));
      }
    });

    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      todayProvider.overrideWithValue(DateTime(2026, 12, 2)),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const App()));
    await tester.pump();

    await tester.tap(find.text('Insights'));
    await settle(tester);

    expect(find.text('30 Nov - 6 Dec'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget); // 3 of 3 scheduled days done
    expect(find.text('Meditate'), findsWidgets);
    expect(find.text('3 d'), findsOneWidget); // current streak

    // Earlier weeks have nothing done.
    await tester.tap(find.byTooltip('Previous week'));
    await settle(tester);
    expect(find.text('23 Nov - 29 Nov'), findsOneWidget);
    await tester.tap(find.byTooltip('Next week'));
    await settle(tester);

    // The month view.
    await tester.tap(find.text('Month'));
    await settle(tester);
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('2 December, 100 percent')), findsOneWidget);

    // Write the weekly review.
    await tester.tap(find.text('Week'));
    await settle(tester);
    await tester.tap(find.text('Weekly review'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Shipped the habit app');
    await tester.tap(find.text('Save review'));
    await settle(tester);

    final settings = (await tester.runAsync(
        () => container.read(settingsRepositoryProvider).watchAll().first))!;
    expect(settings['review_2026-11-30_wins'], 'Shipped the habit app');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  });
}

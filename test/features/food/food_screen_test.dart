import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:habit_tracker/features/food/providers.dart';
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

  testWidgets('create a food, log it at breakfast, then log it again from recent', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      todayProvider.overrideWithValue(DateTime(2026, 12, 2)),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const App()));
    await tester.pump();

    await tester.tap(find.text('Track'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    expect(find.text('of 2000 kcal'), findsOneWidget);

    // Create a food from the add screen.
    await tester.tap(find.byTooltip('Add to Breakfast'));
    await tester.pumpAndSettle();
    expect(find.textContaining('remembered here'), findsOneWidget);
    await tester.tap(find.text('Create a new food'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Oats');
    await tester.enterText(find.widgetWithText(TextField, 'Calories'), '150');
    await tester.enterText(find.widgetWithText(TextField, 'Protein'), '5');
    await tester.tap(find.text('Save'));
    await settle(tester);

    // The serving sheet opens straight away: take two servings.
    await tester.tap(find.byTooltip('More servings'));
    await tester.tap(find.byTooltip('More servings'));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.text('Add'));
    await settle(tester);

    // Back on the food page with 300 kcal logged.
    expect(find.text('Oats'), findsOneWidget);
    expect(find.text('300'), findsWidgets);
    expect(find.text('1700 left'), findsOneWidget);

    // It is now remembered under recent foods, and can go to lunch.
    await tester.tap(find.byTooltip('Add to Lunch'));
    await settle(tester);
    expect(find.text('RECENT AND FREQUENT'), findsOneWidget);
    await tester.tap(find.text('Oats'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await settle(tester);

    final entries = (await tester.runAsync(
        () => container.read(foodRepositoryProvider).watchDay('2026-12-02').first))!;
    expect(entries, hasLength(2));
    expect(entries.map((e) => e.log.meal.name), containsAll(['breakfast', 'lunch']));
    expect(entries.fold<double>(0, (s, e) => s + e.kcal), 450);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  });
}

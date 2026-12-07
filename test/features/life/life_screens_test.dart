import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:habit_tracker/core/widgets/n_checkbox.dart';
import 'package:habit_tracker/features/finance/providers.dart';
import 'package:habit_tracker/features/goals/providers.dart';
import 'package:habit_tracker/features/reading/providers.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      todayProvider.overrideWithValue(DateTime(2026, 12, 2)),
    ]);
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }

  Future<void> open(WidgetTester tester, String module) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const App()));
    await tester.pump();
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

  testWidgets('goals: create one, add a milestone and tick it', (tester) async {
    await open(tester, 'Goals');
    expect(find.textContaining('No goals yet'), findsOneWidget);

    await tester.tap(find.text('New goal'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Goal, e.g. Run a 10k'), 'Run a 10k');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Run a 10k'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Add a milestone'), 'Run 5k');
    await tester.tap(find.byTooltip('Add milestone'));
    await settle(tester);
    expect(find.text('Run 5k'), findsOneWidget);

    await tester.tap(find.byType(NCheckbox));
    await settle(tester);

    final goals = (await tester.runAsync(() => container.read(goalRepositoryProvider).watchGoals().first))!;
    expect(goals.single.milestones.single.title, 'Run 5k');
    expect(goals.single.milestones.single.done, isTrue);
    expect(find.text('100%'), findsOneWidget);
    await close(tester);
  });

  testWidgets('finance: add an expense and see it in the month', (tester) async {
    await open(tester, 'Finance');
    expect(find.text('Nothing recorded this month.'), findsOneWidget);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    // An empty amount is rejected.
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Enter an amount'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '12.50');
    await tester.tap(find.text('Fun'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await settle(tester);

    expect(find.text('-12.50'), findsWidgets); // the net tile and the row
    expect(find.text('Spending by category'), findsOneWidget);
    final month = (await tester.runAsync(() =>
        container.read(financeRepositoryProvider).watchRange('2026-12-01', '2026-12-31').first))!;
    expect(month.single.category, 'Fun');
    expect(month.single.day, '2026-12-02');
    await close(tester);
  });

  testWidgets('reading: add a book and a series to the watchlist', (tester) async {
    await open(tester, 'Reading & Watchlist');
    expect(find.textContaining('No books yet'), findsOneWidget);

    await tester.tap(find.text('Add book'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Book title'), 'Dune');
    await tester.tap(find.text('Reading'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Dune'), findsOneWidget);

    await tester.tap(find.text('Watchlist'));
    await settle(tester);
    expect(find.textContaining('Nothing on the list yet'), findsOneWidget);
    await tester.tap(find.text('Add to watchlist'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Severance');
    await tester.tap(find.text('Series'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'Season'), '2');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Severance'), findsOneWidget);
    expect(find.textContaining('S2 E0'), findsOneWidget);

    final books = (await tester.runAsync(() => container.read(readingRepositoryProvider).watchBooks().first))!;
    expect(books.single.status.name, 'reading');
    await close(tester);
  });

  testWidgets('finance: set a budget and see spending against it', (tester) async {
    await tester.runAsync(() => container.read(financeRepositoryProvider).add(
          day: '2026-12-02', amount: 80, isIncome: false, category: 'Fun'));
    await open(tester, 'Finance');
    await tester.tap(find.byTooltip('Budgets'));
    await tester.pumpAndSettle();
    final fun = find.descendant(
      of: find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'Fun budget'),
      matching: find.byType(TextField),
    );
    await tester.enterText(fun, '50');
    await tester.tap(find.text('Save'));
    await settle(tester);

    expect(find.text('80 of 50'), findsOneWidget);
    expect(find.text('Over by 30'), findsOneWidget);
    await close(tester);
  });
}

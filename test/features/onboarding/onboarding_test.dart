import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/settings/providers.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:habit_tracker/features/habits/providers.dart';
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

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  }

  testWidgets('first run walks through the welcome and saves choices', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const App(onboarding: true)));
    await settle(tester);

    expect(find.text('Welcome'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('What do you want to track?'), findsOneWidget);
    await tester.tap(find.text('Finance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Pick a few habits'), findsOneWidget);
    await tester.tap(find.text('Drink water'));
    await tester.tap(find.text('Read'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Daily goals'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Calories (kcal)'), '2400');
    await tester.tap(find.text('7h 30m'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await settle(tester);

    // Lands on Today with the picked habits.
    expect(find.text('Drink water'), findsOneWidget);
    expect(find.text('Read'), findsOneWidget);

    final settings = (await tester.runAsync(() => container.read(settingsRepositoryProvider).watchAll().first))!;
    expect(settings['onboarded'], '1');
    expect(settings['hidden_modules'], 'finance');
    expect(settings['goal_kcal'], '2400');
    expect(settings['sleep_goal'], '7.5');
    final habits = (await tester.runAsync(() => container.read(habitRepositoryProvider).watchActive().first))!;
    expect(habits.map((h) => h.name), ['Drink water', 'Read']);
    await close(tester);
  });

  testWidgets('skips the welcome once it has been done', (tester) async {
    await tester.runAsync(() => container.read(settingsRepositoryProvider).set('onboarded', '1'));
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const App(onboarding: true)));
    await settle(tester);
    expect(find.text('Welcome'), findsNothing);
    expect(find.text('Today'), findsWidgets);
    await close(tester);
  });

  testWidgets('the welcome buttons fit a 320 dp wide phone', (tester) async {
    tester.view.physicalSize = const Size(960, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const App(onboarding: true)));
    await settle(tester);
    expect(find.text('Welcome'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await close(tester);
  });
}

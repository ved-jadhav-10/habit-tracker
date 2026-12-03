import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/theme/app_theme.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:habit_tracker/core/widgets/n_checkbox.dart';
import 'package:habit_tracker/features/habits/providers.dart';
import 'package:habit_tracker/features/tasks/providers.dart';
import 'package:habit_tracker/features/today/ui/today_screen.dart';
import 'package:material_ui/material_ui.dart';

final _today = DateTime(2026, 12, 2);

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<ProviderContainer> pumpToday(WidgetTester tester) async {
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      todayProvider.overrideWithValue(_today),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: lightTheme, home: const Scaffold(body: TodayScreen())),
    ));
    await tester.pump();
    return container;
  }

  testWidgets('shows habits and tasks planned for today', (tester) async {
    await tester.runAsync(() async {
      await _Seed.habitAndTask(db);
    });
    await pumpToday(tester);
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await tester.pump();

    expect(find.text('Wednesday, 2 December'), findsOneWidget);
    expect(find.text('Meditate'), findsOneWidget);
    expect(find.text('Call mum'), findsOneWidget);
    expect(find.text('0/2'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  });

  testWidgets('ticking a habit logs it and updates the score', (tester) async {
    tester.view.physicalSize = const Size(800, 2400); // keep the + button clear of the rows
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late String habitId;
    await tester.runAsync(() async {
      habitId = (await _Seed.habitAndTask(db)).id;
    });
    final container = await pumpToday(tester);
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await tester.pump();

    await tester.tap(find.byType(NCheckbox).first);
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pump();

    final logs = await tester.runAsync(
        () => container.read(habitRepositoryProvider).watchDay('2026-12-02').first);
    expect(logs, {habitId: 1.0});
    expect(find.text('1/2'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  });

  testWidgets('quick add creates a task for today', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = await pumpToday(tester);

    await tester.enterText(find.byType(TextField), 'Buy bread');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pump();

    final tasks = await tester.runAsync(
        () => container.read(taskRepositoryProvider).watchForDay('2026-12-02').first);
    expect(tasks!.single.title, 'Buy bread');
    expect(find.text('Buy bread'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  });

  testWidgets('the + menu adds a task and hides switched-off pages', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => db.into(db.settings).insert(SettingsCompanion.insert(key: 'hidden_modules', value: 'finance')));
    final container = await pumpToday(tester);
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await tester.pump();

    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Mood'), findsOneWidget);
    expect(find.text('Expense'), findsNothing);

    await tester.tap(find.text('Task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'What needs doing?'), 'Water plants');
    await tester.tap(find.text('Add').last);
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();

    final tasks = await tester.runAsync(
        () => container.read(taskRepositoryProvider).watchForDay('2026-12-02').first);
    expect(tasks!.single.title, 'Water plants');

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  });
}

class _Seed {
  /// One check habit and one task for today.
  static Future<Habit> habitAndTask(AppDatabase db) async {
    final habit = await db.into(db.habits).insertReturning(HabitsCompanion.insert(name: 'Meditate'));
    await db.into(db.tasks).insert(TasksCompanion.insert(title: 'Call mum', day: const Value('2026-12-02')));
    return habit;
  }
}

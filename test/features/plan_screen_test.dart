import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/theme/app_theme.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:habit_tracker/features/plan/ui/plan_screen.dart';
import 'package:habit_tracker/features/tasks/data/task_repository.dart';
import 'package:material_ui/material_ui.dart';

final _today = DateTime(2026, 12, 2);

void main() {
  late AppDatabase db;
  late TaskRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TaskRepository(db);
  });
  tearDown(() => db.close());

  Future<void> pumpPlan(WidgetTester tester) async {
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      todayProvider.overrideWithValue(_today),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: lightTheme, home: const Scaffold(body: PlanScreen())),
    ));
    await tester.pump();
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  }

  testWidgets('tasks appear under the right headings', (tester) async {
    await tester.runAsync(() async {
      await repo.create(title: 'Pay rent', day: '2026-11-30');
      await repo.create(title: 'Gym bag', day: '2026-12-02');
      await repo.create(title: 'Dentist', day: '2026-12-04');
      await repo.create(title: 'Learn guitar');
    });
    await pumpPlan(tester);

    expect(find.text('Overdue (1)'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Someday'), findsOneWidget);
    for (final title in ['Pay rent', 'Gym bag', 'Dentist', 'Learn guitar']) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.text('Carried over'), findsOneWidget);

    await finish(tester);
  });

  testWidgets('editing a task in the detail sheet saves it', (tester) async {
    await tester.runAsync(() => repo.create(title: 'Draft email', day: '2026-12-02'));
    await pumpPlan(tester);

    await tester.tap(find.text('Draft email'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Draft email'), 'Send email');
    await tester.tap(find.text('High'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();

    final saved = (await tester.runAsync(() => repo.watchAll().first))!.single;
    expect(saved.title, 'Send email');
    expect(saved.priority, 3);

    await finish(tester);
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
    await tester.pumpAndSettle();
  }

  testWidgets('plan my day moves picked backlog tasks to today', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await repo.create(title: 'Learn guitar');
      await repo.create(title: 'Clean garage');
    });
    await pumpPlan(tester);

    await tester.tap(find.text('Plan my day'));
    await settle(tester);
    expect(find.text('Pick some tasks'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Learn guitar')));
    await tester.pump();
    await tester.tap(find.text('Add 1 to today'));
    await settle(tester);

    final tasks = (await tester.runAsync(() => repo.watchAll().first))!;
    expect(tasks.firstWhere((t) => t.title == 'Learn guitar').day, '2026-12-02');
    expect(tasks.firstWhere((t) => t.title == 'Clean garage').day, isNull);
    await finish(tester);
  });

  testWidgets('swiping a task left pushes it to tomorrow', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => repo.create(title: 'Gym bag', day: '2026-12-02'));
    await pumpPlan(tester);

    await tester.drag(find.text('Gym bag'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tomorrow'));
    await settle(tester);

    final tasks = (await tester.runAsync(() => repo.watchAll().first))!;
    expect(tasks.single.day, '2026-12-03');
    await finish(tester);
  });

  testWidgets('board moves a task along and accepts drags', (tester) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await repo.create(title: 'Write essay', day: '2026-12-02');
      await repo.create(title: 'Book flights');
    });
    await pumpPlan(tester);
    await tester.tap(find.text('Board'));
    await settle(tester);
    expect(find.text('TO DO  2'), findsOneWidget);

    await tester.tap(find.byTooltip('Move to Doing').first);
    await settle(tester);
    expect(find.text('DOING  1'), findsOneWidget);

    // Long-press drag the remaining to-do card onto the Done column.
    final todo = (await tester.runAsync(() => repo.watchAll().first))!.firstWhere((t) => t.status.name == 'todo');
    final card = find.text(todo.title);
    final gesture = await tester.startGesture(tester.getCenter(card));
    await tester.pump(const Duration(milliseconds: 700));
    await gesture.moveTo(tester.getCenter(find.text('DONE  0')) + const Offset(0, 60));
    await tester.pump();
    await gesture.up();
    await settle(tester);

    final tasks = (await tester.runAsync(() => repo.watchAll().first))!;
    expect(tasks.map((t) => t.status.name).toSet(), {'doing', 'done'});
    await finish(tester);
  });
}

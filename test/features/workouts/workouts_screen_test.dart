import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:habit_tracker/core/widgets/n_checkbox.dart';
import 'package:habit_tracker/features/workouts/domain/workout_logic.dart';
import 'package:habit_tracker/features/workouts/providers.dart';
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

  testWidgets('build a routine, run it, tick a set and finish', (tester) async {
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
    await tester.tap(find.text('Workouts'));
    await settle(tester);
    expect(find.textContaining('No routines yet'), findsOneWidget);

    // Create a routine with one exercise, planned on Wednesday (today).
    await tester.tap(find.byTooltip('New routine'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Routine name, e.g. Push day'), 'Legs');
    await tester.tap(find.text('Wed'));
    await tester.pump();
    await tester.tap(find.text('Add exercise'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Search exercises'), 'squat');
    await tester.pump();
    await tester.tap(find.text('Squat'));
    await tester.pumpAndSettle();
    expect(find.text('3 sets'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle(tester);

    // It is planned for today, so a card offers to start it.
    expect(find.text('Planned for today'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await settle(tester);

    // Three sets pre-created from the routine's target.
    expect(find.text('Squat'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'kg').first, '100');
    await tester.pump();
    await tester.tap(find.byType(NCheckbox).first);
    await settle(tester);
    expect(find.text('Rest'), findsOneWidget); // the rest timer starts after a ticked set
    await tester.tap(find.text('+15'));
    await tester.pump();

    await tester.tap(find.text('Finish'));
    await settle(tester);

    expect(find.text('History'), findsOneWidget);
    final sessions = (await tester.runAsync(
        () => container.read(workoutRepositoryProvider).watchSessions().first))!;
    expect(sessions.single.finishedAt, isNotNull);
    final sets = (await tester.runAsync(
        () => container.read(workoutRepositoryProvider).watchSets(sessions.single.id).first))!;
    // Only the ticked set survives.
    expect(sets, hasLength(1));
    expect(sets.single.set.weight, 100);
    expect(volume(sets.map((e) => e.set)), 1000); // 100 kg x 10 reps

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  });
}

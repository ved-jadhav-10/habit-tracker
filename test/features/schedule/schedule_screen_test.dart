import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:habit_tracker/features/schedule/providers.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  testWidgets('add an all-day event from Plan > Schedule', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      todayProvider.overrideWithValue(DateTime(2026, 12, 2)),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const App()));
    await tester.pump();

    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Schedule'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing scheduled.'), findsOneWidget);
    expect(find.text('Wednesday, 2 December'), findsOneWidget);

    await tester.tap(find.text('Add event'));
    await tester.pumpAndSettle();

    // An empty title is rejected.
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Give it a title'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Event title'), 'Dentist');
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.text('Weekly'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await tester.pump();

    final events = (await tester.runAsync(
        () => container.read(eventRepositoryProvider).watchAll().first))!;
    expect(events.single.title, 'Dentist');
    expect(events.single.day, '2026-12-02');
    expect(events.single.startMinute, isNull);
    expect(events.single.repeat.name, 'weekly');

    expect(find.text('Dentist'), findsOneWidget);
    expect(find.text('All day'), findsOneWidget);

    // It repeats on the same weekday next week.
    await tester.tap(find.byTooltip('Next week'));
    await tester.pumpAndSettle();
    expect(find.text('Wednesday, 9 December'), findsOneWidget);
    expect(find.text('Dentist'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  });
}

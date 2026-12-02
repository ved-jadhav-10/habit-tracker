import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:habit_tracker/features/habits/data/habit_repository.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  testWidgets('Track > Habits > a habit opens its detail page', (tester) async {
    await tester.runAsync(() async {
      final repo = HabitRepository(db);
      final h = await repo.create(name: 'Stretch');
      await repo.setValue(h.id, '2026-12-02', 1);
      await repo.setValue(h.id, '2026-12-01', 1);
    });

    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        todayProvider.overrideWithValue(DateTime(2026, 12, 2)),
      ],
      child: const App(),
    ));
    await tester.pump();

    await tester.tap(find.text('Track'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Habits'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await tester.pump();

    expect(find.text('Stretch'), findsOneWidget);

    await tester.tap(find.text('Stretch'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await tester.pump();

    expect(find.text('Current streak'), findsOneWidget);
    expect(find.text('Best streak'), findsOneWidget);
    expect(find.text('Last 20 weeks'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  });
}

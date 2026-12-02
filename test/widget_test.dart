import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  testWidgets('shows the four tabs', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        todayProvider.overrideWithValue(DateTime(2026, 12, 2)),
      ],
      child: const App(),
    ));
    await tester.pump();

    for (final label in ['Today', 'Plan', 'Track', 'Insights']) {
      expect(find.text(label), findsWidgets);
    }

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1)); // flush Drift stream cleanup timers
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  });
}

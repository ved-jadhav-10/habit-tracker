import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/settings/app_settings.dart';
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

  testWidgets('switching a page off hides it from Track, and the theme can change', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      todayProvider.overrideWithValue(DateTime(2026, 12, 2)),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const App()));
    await tester.pump();

    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    expect(find.text('Track pages'), findsOneWidget);

    await tester.tap(find.widgetWithText(SwitchListTile, 'Sleep'));
    await settle(tester);
    await tester.tap(find.text('Dark'));
    await settle(tester);
    expect(container.read(themeModeProvider), ThemeMode.dark);
    expect(container.read(hiddenModulesProvider), {'sleep'});

    // Back to Today, then Track: Sleep is gone but the rest remain.
    await tester.pageBack();
    await settle(tester);
    await tester.tap(find.text('Track'));
    await settle(tester);
    expect(find.text('Sleep'), findsNothing);
    expect(find.text('Workouts'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  });
}

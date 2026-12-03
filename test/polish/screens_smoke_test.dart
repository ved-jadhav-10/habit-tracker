import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/router/app_router.dart';
import 'package:habit_tracker/core/settings/providers.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:habit_tracker/features/track/modules.dart';
import 'package:material_ui/material_ui.dart';

import 'seed.dart';

/// Opens every tab and Track page on a small phone, in dark mode with large text,
/// so layout overflows show up as test failures.
void main() {
  for (final (scale, seeded) in [(1.0, false), (1.6, false), (1.0, true), (1.4, true)]) {
    testWidgets('every screen lays out at text scale $scale in dark mode${seeded ? ' with data' : ''}', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final container = ProviderContainer(overrides: [
        appDatabaseProvider.overrideWithValue(db),
        todayProvider.overrideWithValue(DateTime(2026, 12, 2)),
      ]);
      addTearDown(() async {
        container.dispose();
        await db.close();
      });
      await tester.runAsync(() => container.read(settingsRepositoryProvider).set('theme_mode', 'dark'));
      if (seeded) await tester.runAsync(() => seedEverything(db));

      // A small phone: 360 x 690 logical pixels.
      tester.view.physicalSize = const Size(1080, 2070);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      var step = 'start';
      Future<void> settle() async {
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 80)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'layout problem at $step');
      }

      appRouter.go('/today'); // the router is global; start every run on Today
      await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const App()));
      await settle();

      for (final tab in ['Plan', 'Insights', 'Today']) {
        step = tab;
        await tester.tap(find.text(tab).last);
        await settle();
      }
      await tester.tap(find.text('Plan').last);
      await settle();
      step = 'Board';
      await tester.tap(find.text('Board'));
      await settle();
      step = 'Schedule';
      await tester.tap(find.text('Schedule'));
      await settle();

      for (final m in trackModules) {
        await tester.tap(find.text('Track').last);
        await settle();
        await tester.scrollUntilVisible(find.text(m.name), 200, scrollable: find.byType(Scrollable).first);
        step = m.name;
        await tester.tap(find.text(m.name));
        await settle();
        await tester.pageBack();
        await settle();
      }

      await tester.tap(find.text('Today').last);
      await settle();
      step = 'Settings';
      await tester.tap(find.byTooltip('Settings'));
      await settle();

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
    });
  }
}

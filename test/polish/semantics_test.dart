import 'package:drift/native.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/router/app_router.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:habit_tracker/core/widgets/n_checkbox.dart';
import 'package:habit_tracker/features/tasks/ui/task_tile.dart';
import 'package:habit_tracker/features/track/modules.dart';
import 'package:material_ui/material_ui.dart';

import 'seed.dart';

/// Walks the main screens with sample data and checks that every tap target has
/// a label for screen readers.
void main() {
  testWidgets('tap targets are labeled on every screen', (tester) async {
    final handle = tester.ensureSemantics();
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      todayProvider.overrideWithValue(DateTime(2026, 12, 2)),
    ]);
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await tester.runAsync(() => seedEverything(db));

    tester.view.physicalSize = const Size(1080, 2070);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    var step = 'start';
    Future<void> settle() async {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 80)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'layout problem at $step');
    }

    final problems = <String>[];
    Future<void> check(String name) async {
      step = name;
      await settle();
      final result = await labeledTapTargetGuideline.evaluate(tester);
      if (!result.passed) problems.add("$name: ${result.reason}");
    }

    appRouter.go('/today');
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const App()));
    await check('Today');

    // The quick add menu.
    await tester.tap(find.byTooltip('Add'));
    await check('Quick add');
    await tester.tapAt(const Offset(20, 20));
    await settle();

    for (final tab in ['Plan', 'Insights']) {
      await tester.tap(find.text(tab).last);
      await check(tab);
    }
    await tester.tap(find.text('Plan').last);
    await settle();
    // A task opens its detail sheet.
    await tester.tap(find.text('Call the landlord about the heating'));
    await check('Task detail');
    await tester.tapAt(const Offset(20, 20));
    await settle();
    await tester.tap(find.text('Board'));
    await check('Board');
    await tester.tap(find.text('Schedule'));
    await check('Schedule');

    for (final m in trackModules) {
      await tester.tap(find.text('Track').last);
      await settle();
      if (m == trackModules.first) await check('Track');
      await tester.scrollUntilVisible(find.text(m.name), 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text(m.name));
      await check(m.name);
      await tester.pageBack();
      await settle();
    }

    await tester.tap(find.text('Today').last);
    await settle();
    await tester.tap(find.byTooltip('Settings'));
    await check('Settings');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
    handle.dispose();
    expect(problems, isEmpty);
  });

  testWidgets('task rows expose checked state and the swipe actions', (tester) async {
    final handle = tester.ensureSemantics();
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      todayProvider.overrideWithValue(DateTime(2026, 12, 2)),
    ]);
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await tester.runAsync(() => seedEverything(db));
    tester.view.physicalSize = const Size(1080, 2070);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    appRouter.go('/today');
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const App()));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 80)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plan').last);
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 80)));
    await tester.pumpAndSettle();

    final box = tester.getSemantics(find.byType(NCheckbox).first);
    expect(box.label, isNotEmpty);
    // ignore: deprecated_member_use
    expect(box.hasFlag(SemanticsFlag.hasCheckedState), isTrue);

    final row = tester.getSemantics(find.descendant(
      of: find.byType(TaskTile).first,
      matching: find.byWidgetPredicate((w) => w is Semantics && w.properties.customSemanticsActions != null),
    ));
    expect(row.getSemanticsData().customSemanticsActionIds, isNotEmpty);

    handle.dispose();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
  });
}

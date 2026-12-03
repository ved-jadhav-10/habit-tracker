import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:habit_tracker/features/body/data/body_repository.dart';
import 'package:habit_tracker/features/body/domain/body_logic.dart';
import 'package:habit_tracker/features/body/providers.dart';
import 'package:material_ui/material_ui.dart';

BodyLog _log(String day, double? weight) {
  final at = DateTime(2026, 12, 1).toUtc();
  return BodyLog(id: day, createdAt: at, updatedAt: at, day: day, weight: weight, note: '');
}

void main() {
  group('body maths', () {
    test('weight change is last minus first, ignoring entries without weight', () {
      final logs = [_log('2026-12-03', 71.5), _log('2026-12-02', null), _log('2026-12-01', 72.5)];
      expect(weightChange(logs), closeTo(-1, 0.001));
    });

    test('one weigh-in has no change', () {
      expect(weightChange([_log('2026-12-01', 70)]), isNull);
    });

    test('number formatting and parsing', () {
      expect(formatNumber(72), '72');
      expect(formatNumber(72.46), '72.5');
      expect(formatChange(1.2), '+1.2');
      expect(formatChange(-0.5), '-0.5');
      expect(parseNumber('72,4'), 72.4);
      expect(parseNumber(' '), isNull);
      expect(parseNumber('abc'), isNull);
      expect(parseNumber('-3'), isNull);
    });
  });

  group('with a database', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('saving the same day twice replaces the entry', () async {
      final repo = BodyRepository(db);
      await repo.save(day: '2026-12-02', weight: 72, waist: 80);
      await repo.save(day: '2026-12-02', weight: 71.5);
      final logs = await repo.watchRange().first;
      expect(logs, hasLength(1));
      expect(logs.single.weight, 71.5);
      expect(logs.single.waist, isNull);
    });

    testWidgets('log a weigh-in from Track > Body', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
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
      await tester.tap(find.text('Body'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Nothing logged yet'), findsOneWidget);

      await tester.tap(find.text('Log today'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Weight'), '72,4');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump();

      final saved = (await tester.runAsync(
          () => container.read(bodyRepositoryProvider).watchDay('2026-12-02').first))!;
      expect(saved.weight, 72.4);
      expect(find.text('Edit today'), findsOneWidget);
      expect(find.text('72.4 kg'), findsWidgets);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
    });
  });
}

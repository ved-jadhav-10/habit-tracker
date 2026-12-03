import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/app.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/providers.dart';
import 'package:habit_tracker/core/utils/today_provider.dart';
import 'package:habit_tracker/features/mood/data/mood_repository.dart';
import 'package:habit_tracker/features/mood/domain/mood_logic.dart';
import 'package:habit_tracker/features/mood/providers.dart';
import 'package:material_ui/material_ui.dart';

MoodLog _log(String day, int mood, int energy, String tags) {
  final at = DateTime(2026, 12, 1).toUtc();
  return MoodLog(
    id: day, createdAt: at, updatedAt: at, day: day,
    mood: mood, energy: energy, tags: tags, journal: '', gratitude: '',
  );
}

void main() {
  group('mood maths', () {
    test('averages skip unset values and tags are ranked', () {
      final stats = computeMoodStats([
        _log('2026-12-01', 4, 3, 'work,family'),
        _log('2026-12-02', 2, 0, 'work'),
        _log('2026-12-03', 0, 5, ''),
      ]);
      expect(stats.entries, 3);
      expect(stats.averageMood, 3);
      expect(stats.averageEnergy, 4);
      expect(stats.topTags.first, 'work');
    });

    test('no entries gives empty stats', () {
      expect(computeMoodStats([]).entries, 0);
    });
  });

  group('with a database', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('saving the same day twice replaces the entry', () async {
      final repo = MoodRepository(db);
      await repo.save(day: '2026-12-02', mood: 2, journal: 'meh');
      await repo.save(day: '2026-12-02', mood: 5, tags: ['work'], journal: 'great');
      final logs = await repo.watchRange().first;
      expect(logs, hasLength(1));
      expect(logs.single.mood, 5);
      expect(logs.single.tags, 'work');
      expect(logs.single.journal, 'great');
    });

    test('a deleted day can be logged again', () async {
      final repo = MoodRepository(db);
      await repo.save(day: '2026-12-02', mood: 3);
      await repo.delete('2026-12-02');
      expect(await repo.watchDay('2026-12-02').first, isNull);
      await repo.save(day: '2026-12-02', mood: 4);
      expect((await repo.watchDay('2026-12-02').first)!.mood, 4);
    });

    testWidgets('log today from Track > Mood & Journal', (tester) async {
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
      await tester.tap(find.text('Mood & Journal'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Nothing logged yet'), findsOneWidget);

      await tester.tap(find.text('How was today?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Good'));
      await tester.tap(find.text('work'));
      await tester.enterText(find.widgetWithText(TextField, 'Write about your day'), 'solid day');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump();

      final saved = (await tester.runAsync(
          () => container.read(moodRepositoryProvider).watchDay('2026-12-02').first))!;
      expect(saved.mood, 4);
      expect(saved.tags, 'work');
      expect(saved.journal, 'solid day');
      expect(find.text('Edit today'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
    });
  });
}

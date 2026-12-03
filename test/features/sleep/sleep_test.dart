import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/features/sleep/data/sleep_repository.dart';
import 'package:habit_tracker/features/sleep/domain/sleep_logic.dart';

SleepLog _night(DateTime bed, DateTime wake, {int quality = 0}) {
  final at = DateTime(2026, 12, 1).toUtc();
  return SleepLog(
    id: '${bed.microsecondsSinceEpoch}', createdAt: at, updatedAt: at, day: '2026-12-02',
    bedtime: bed.toUtc(), wakeTime: wake.toUtc(), quality: quality, tags: '', note: '',
  );
}

void main() {
  group('sleep maths', () {
    test('duration crosses midnight', () {
      final log = _night(DateTime(2026, 12, 1, 23, 30), DateTime(2026, 12, 2, 7, 0));
      expect(sleepHours(log), 7.5);
      expect(formatHours(7.5), '7h 30m');
      expect(formatHours(8), '8h');
    });

    test('average, debt and rated quality', () {
      final stats = computeSleepStats([
        _night(DateTime(2026, 12, 1, 23, 0), DateTime(2026, 12, 2, 7, 0), quality: 4), // 8h
        _night(DateTime(2026, 11, 30, 1, 0), DateTime(2026, 11, 30, 6, 0), quality: 2), // 5h
        _night(DateTime(2026, 11, 29, 23, 0), DateTime(2026, 11, 30, 5, 0)), // 6h, unrated
      ]);

      expect(stats.nights, 3);
      expect(stats.averageHours, closeTo(19 / 3, 0.001));
      expect(stats.debtHours, closeTo(5, 0.001)); // 0 + 3 + 2
      expect(stats.averageQuality, 3);
    });

    test('bedtimes either side of midnight count as close together', () {
      final steady = computeSleepStats([
        _night(DateTime(2026, 12, 1, 23, 45), DateTime(2026, 12, 2, 7, 0)),
        _night(DateTime(2026, 11, 30, 0, 15), DateTime(2026, 11, 30, 7, 0)),
      ]);
      final erratic = computeSleepStats([
        _night(DateTime(2026, 12, 1, 21, 0), DateTime(2026, 12, 2, 7, 0)),
        _night(DateTime(2026, 11, 30, 2, 0), DateTime(2026, 11, 30, 9, 0)),
      ]);

      expect(steady.consistencyMinutes, closeTo(15, 0.5));
      expect(erratic.consistencyMinutes, greaterThan(100));
    });

    test('no nights gives empty stats', () {
      expect(computeSleepStats([]).nights, 0);
    });
  });

  group('repository', () {
    late AppDatabase db;
    late SleepRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = SleepRepository(db);
    });
    tearDown(() => db.close());

    test('saving the same day twice replaces the night', () async {
      await repo.save(
        day: '2026-12-02',
        bedtime: DateTime(2026, 12, 1, 23, 0),
        wakeTime: DateTime(2026, 12, 2, 6, 0),
        quality: 2,
        tags: ['caffeine'],
      );
      await repo.save(
        day: '2026-12-02',
        bedtime: DateTime(2026, 12, 1, 22, 30),
        wakeTime: DateTime(2026, 12, 2, 7, 0),
        quality: 4,
        tags: ['caffeine', 'screens'],
        note: 'better',
      );

      final logs = await repo.watchRange().first;
      expect(logs, hasLength(1));
      expect(sleepHours(logs.single), 8.5);
      expect(logs.single.quality, 4);
      expect(logs.single.tags, 'caffeine,screens');
    });

    test('deleted nights disappear and can be logged again', () async {
      final bed = DateTime(2026, 12, 1, 23, 0);
      final wake = DateTime(2026, 12, 2, 7, 0);
      await repo.save(day: '2026-12-02', bedtime: bed, wakeTime: wake);
      await repo.delete('2026-12-02');
      expect(await repo.watchDay('2026-12-02').first, isNull);

      await repo.save(day: '2026-12-02', bedtime: bed, wakeTime: wake);
      expect(await repo.watchDay('2026-12-02').first, isNotNull);
    });

    test('range filters by day, newest first', () async {
      for (final d in ['2026-11-30', '2026-12-01', '2026-12-02']) {
        await repo.save(
          day: d,
          bedtime: DateTime(2026, 12, 1, 23),
          wakeTime: DateTime(2026, 12, 2, 7),
        );
      }
      final logs = await repo.watchRange(from: '2026-12-01').first;
      expect(logs.map((l) => l.day), ['2026-12-02', '2026-12-01']);
    });
  });

  test('an existing v1 database upgrades to the latest version and keeps its data', () async {
    final dir = await Directory.systemTemp.createTemp('habit_migration');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/app.db');

    // Build a database, then rewind it to what v1 looked like.
    var db = AppDatabase(NativeDatabase(file));
    await db.into(db.tasks).insert(TasksCompanion.insert(title: 'survives upgrade'));
    await db.customStatement('DROP TABLE sleep_logs');
    await db.customStatement('DROP TABLE mood_logs');
    await db.customStatement('DROP TABLE body_logs');
    await db.customStatement('DROP TABLE events');
    for (final t in [
      'focus_sessions', 'fasts', 'watch_items', 'books', 'transactions', 'goal_milestones', 'goals',
      'workout_sets', 'workout_sessions', 'routine_exercises', 'routines', 'exercises',
      'saved_meal_items', 'saved_meals', 'food_logs', 'foods',
    ]) {
      await db.customStatement('DROP TABLE $t');
    }
    await db.customStatement('PRAGMA user_version = 1');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    await SleepRepository(db).save(
      day: '2026-12-02',
      bedtime: DateTime(2026, 12, 1, 23),
      wakeTime: DateTime(2026, 12, 2, 7),
    );

    expect((await db.select(db.tasks).get()).single.title, 'survives upgrade');
    expect(await db.select(db.sleepLogs).get(), hasLength(1));
  });
}

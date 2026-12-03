import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/utils/clock.dart';
import 'package:habit_tracker/features/fasting/data/fasting_repository.dart';
import 'package:habit_tracker/features/fasting/domain/fasting_logic.dart';
import 'package:habit_tracker/features/focus/data/focus_repository.dart';
import 'package:habit_tracker/features/focus/domain/focus_logic.dart';

final _at = DateTime(2026, 11, 1).toUtc();

Fast _fast(DateTime start, {DateTime? end, int target = 16}) => Fast(
      id: '$start', createdAt: _at, updatedAt: _at, startedAt: start, endedAt: end, targetHours: target,
    );

FocusSession _focus(DateTime start, int planned, {DateTime? end}) => FocusSession(
      id: '$start', createdAt: _at, updatedAt: _at, day: '2026-12-02', startedAt: start, endedAt: end,
      plannedMinutes: planned, label: '',
    );

void main() {
  final start = DateTime(2026, 12, 1, 20);

  group('fasting', () {
    test('length, progress and goal', () {
      final f = _fast(start);
      final now = start.add(const Duration(hours: 8));
      expect(fastLength(f, now), const Duration(hours: 8));
      expect(fastProgress(f, now), 0.5);
      expect(reachedTarget(f, now), isFalse);
      expect(reachedTarget(f, start.add(const Duration(hours: 16))), isTrue);
      expect(fastGoalTime(f), DateTime(2026, 12, 2, 12));
      expect(planLabel(16), '16:8');
      expect(planLabel(24), '24h');
    });

    test('stats cover the last week and month', () {
      final now = DateTime(2026, 12, 10, 12);
      final fasts = [
        _fast(DateTime(2026, 12, 9, 20), end: DateTime(2026, 12, 10, 12)), // 16h, hit
        _fast(DateTime(2026, 12, 7, 20), end: DateTime(2026, 12, 8, 8)), // 12h, missed
        _fast(DateTime(2026, 11, 20, 20), end: DateTime(2026, 11, 21, 14)), // 18h, hit, older than a week
      ];
      final stats = computeFastingStats(fasts, now);
      expect(stats.lastWeek, 2);
      expect(stats.averageHours, closeTo((16 + 12 + 18) / 3, 0.01));
      expect(stats.longestHours, 18);
      expect(stats.hitRate, closeTo(2 / 3, 0.01));
    });

    test('repository keeps one active fast and moves it to history when ended', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = FastingRepository(db);
      final f = await repo.start(at: start, targetHours: 18);
      expect((await repo.watchActive().first)?.targetHours, 18);
      await repo.end(f.id, start.add(const Duration(hours: 18)));
      expect(await repo.watchActive().first, isNull);
      expect((await repo.watchHistory().first).single.endedAt, start.add(const Duration(hours: 18)));
    });
  });

  group('focus', () {
    test('remaining time, progress and minutes focused', () {
      final s = _focus(start, 25);
      final now = start.add(const Duration(minutes: 10));
      expect(focusRemaining(s, now), const Duration(minutes: 15));
      expect(focusProgress(s, now), closeTo(0.4, 0.001));
      expect(focusedMinutes(s, now), 10);
      // Never counts more than planned.
      expect(focusedMinutes(_focus(start, 25, end: start.add(const Duration(hours: 2)))), 25);
      expect(totalFocus([_focus(start, 25, end: start.add(const Duration(minutes: 25))), _focus(start, 45, end: start.add(const Duration(minutes: 30)))]), 55);
    });

    test('repository finishes and discards blocks', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = FocusRepository(db);
      final a = await repo.start(at: DateTime(2026, 12, 2, 9), minutes: 25, label: 'Write report');
      await repo.finish(a.id, DateTime(2026, 12, 2, 9, 25));
      final b = await repo.start(at: DateTime(2026, 12, 2, 10), minutes: 25);
      await repo.discard(b.id);
      final done = await repo.watchRange('2026-12-02', '2026-12-02').first;
      expect(done.single.label, 'Write report');
      expect(await repo.watchActive().first, isNull);
    });
  });

  test('clock formatting', () {
    expect(formatClockLong(const Duration(minutes: 5, seconds: 9)), '5:09');
    expect(formatClockLong(const Duration(hours: 1, minutes: 5, seconds: 9)), '1:05:09');
    expect(formatSpan(const Duration(hours: 15, minutes: 42)), '15h 42m');
    expect(formatSpan(const Duration(minutes: 42)), '42m');
    expect(formatSpan(const Duration(hours: 16)), '16h');
  });
}

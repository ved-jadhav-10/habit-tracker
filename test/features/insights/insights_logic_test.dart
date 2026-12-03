import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/tables/tasks.dart';
import 'package:habit_tracker/features/insights/domain/insights_logic.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  // Week of Mon 30 Nov to Sun 6 Dec 2026; "today" is Wednesday 2 Dec.
  final from = DateTime(2026, 11, 30);
  final to = DateTime(2026, 12, 6);
  final today = DateTime(2026, 12, 2);

  PeriodInsights run({
    List<Habit> habits = const [],
    Map<String, Map<String, double>> values = const {},
    List<Task> tasks = const [],
    List<SleepLog> sleep = const [],
    List<MoodLog> moods = const [],
    List<WorkoutSession> sessions = const [],
  }) {
    return computeInsights(
      from: from, to: to, today: today,
      habits: habits, values: values, tasks: tasks, sleep: sleep, moods: moods,
      food: const [], body: const [], sessions: sessions,
    );
  }

  Future<Habit> habit(String name) async {
    final h = await db.into(db.habits).insertReturning(HabitsCompanion.insert(name: name));
    // Make it old enough to count for the whole week.
    await (db.update(db.habits)..where((x) => x.id.equals(h.id)))
        .write(HabitsCompanion(createdAt: Value(DateTime(2026, 1, 1).toUtc())));
    return (await db.select(db.habits).get()).firstWhere((x) => x.id == h.id);
  }

  test('days stop at today, and an empty period has no scores', () {
    final i = run();
    expect(i.days.length, 3); // Mon, Tue, Wed
    expect(i.dayScores, isEmpty);
    expect(i.habitRate, 0);
  });

  test('day scores are the share of scheduled habits done', () async {
    final a = await habit('Read');
    final b = await habit('Walk');
    final i = run(habits: [a, b], values: {
      a.id: {'2026-11-30': 1, '2026-12-01': 1, '2026-12-02': 1},
      b.id: {'2026-11-30': 1},
    });
    expect(i.dayScores['2026-11-30'], 1.0);
    expect(i.dayScores['2026-12-01'], 0.5);
    expect(i.dayScores['2026-12-02'], 0.5);
    expect(i.habitDone, 4);
    expect(i.habitScheduled, 6);
    expect(i.habitRate, closeTo(4 / 6, 0.001));
  });

  test('a habit created mid-week is not counted before it existed', () async {
    final h = await db.into(db.habits).insertReturning(HabitsCompanion.insert(name: 'New'));
    await (db.update(db.habits)..where((x) => x.id.equals(h.id)))
        .write(HabitsCompanion(createdAt: Value(DateTime(2026, 12, 2, 8).toUtc())));
    final created = (await db.select(db.habits).get()).single;
    final i = run(habits: [created]);
    expect(i.habitScheduled, 1); // only Wednesday
  });

  test('tasks count by completion day inside the period', () async {
    await db.into(db.tasks).insert(TasksCompanion.insert(title: 'a'));
    Future<void> done(String title, DateTime at) async {
      await db.into(db.tasks).insert(TasksCompanion.insert(
          title: title, status: const Value(TaskStatus.done), completedAt: Value(at.toUtc())));
    }
    await done('in', DateTime(2026, 12, 1, 10));
    await done('before', DateTime(2026, 11, 20, 10));
    final tasks = await db.select(db.tasks).get();
    expect(run(tasks: tasks).tasksDone, 1);
  });

  test('top streaks are ranked by current streak', () async {
    final a = await habit('A');
    final b = await habit('B');
    final i = run(habits: [a, b], values: {
      a.id: {'2026-12-02': 1, '2026-12-01': 1, '2026-11-30': 1},
      b.id: {'2026-12-02': 1},
    });
    expect(i.topStreaks.first.habit.id, a.id);
    expect(i.topStreaks.first.streak.current, 3);
  });

  group('period ranges', () {
    test('week runs Monday to Sunday and can move by offset', () {
      final w = periodRange(DateTime(2026, 12, 2), month: false);
      expect(w.from, DateTime(2026, 11, 30));
      expect(w.to, DateTime(2026, 12, 6));
      final prev = periodRange(DateTime(2026, 12, 2), month: false, offset: -1);
      expect(prev.from, DateTime(2026, 11, 23));
    });

    test('month covers the whole month and wraps the year', () {
      final m = periodRange(DateTime(2026, 12, 2), month: true);
      expect(m.from, DateTime(2026, 12, 1));
      expect(m.to, DateTime(2026, 12, 31));
      final next = periodRange(DateTime(2026, 12, 2), month: true, offset: 1);
      expect(next.from, DateTime(2027, 1, 1));
    });
  });

  group('correlations', () {
    SleepLog night(String day, double hours) {
      final at = DateTime(2026, 12, 1).toUtc();
      final wake = DateTime(2026, 12, 2, 7);
      return SleepLog(
        id: day, createdAt: at, updatedAt: at, day: day,
        bedtime: wake.subtract(Duration(minutes: (hours * 60).round())).toUtc(),
        wakeTime: wake.toUtc(), quality: 0, tags: '', note: '',
      );
    }

    MoodLog mood(String day, int m) {
      final at = DateTime(2026, 12, 1).toUtc();
      return MoodLog(id: day, createdAt: at, updatedAt: at, day: day, mood: m, energy: 0, tags: '', journal: '', gratitude: '');
    }

    test('mood after good sleep versus short sleep', () {
      final sleep = [for (var i = 1; i <= 3; i++) night('2026-11-0$i', 8), for (var i = 4; i <= 6; i++) night('2026-11-0$i', 5)];
      final moods = [for (var i = 1; i <= 3; i++) mood('2026-11-0$i', 4), for (var i = 4; i <= 6; i++) mood('2026-11-0$i', 2)];
      final c = sleepMoodCorrelation(sleep, moods)!;
      expect(c.withValue, 4);
      expect(c.withoutValue, 2);
      expect(c.difference, 2);
    });

    test('too little data gives no correlation', () {
      expect(sleepMoodCorrelation([night('2026-11-01', 8)], [mood('2026-11-01', 4)]), isNull);
    });
  });
}

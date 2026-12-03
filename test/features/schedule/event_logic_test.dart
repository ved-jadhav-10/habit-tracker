import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/tables/events.dart';
import 'package:habit_tracker/features/schedule/data/event_repository.dart';
import 'package:habit_tracker/features/schedule/domain/event_logic.dart';

Event _event(String day, EventRepeat repeat, {String? until, int? start, String title = 'e'}) {
  final at = DateTime(2026, 12, 1).toUtc();
  return Event(
    id: '$day$repeat$title', createdAt: at, updatedAt: at, title: title, icon: 'calendar',
    color: 0, day: day, startMinute: start, endMinute: null, repeat: repeat,
    repeatUntil: until, notes: '',
  );
}

void main() {
  // 2026-12-02 is a Wednesday.
  group('occursOn', () {
    test('one-off events happen only on their day', () {
      final e = _event('2026-12-02', EventRepeat.none);
      expect(occursOn(e, DateTime(2026, 12, 2)), isTrue);
      expect(occursOn(e, DateTime(2026, 12, 3)), isFalse);
      expect(occursOn(e, DateTime(2026, 12, 1)), isFalse);
    });

    test('daily repeats start on the first day and never before it', () {
      final e = _event('2026-12-02', EventRepeat.daily);
      expect(occursOn(e, DateTime(2026, 12, 1)), isFalse);
      expect(occursOn(e, DateTime(2026, 12, 25)), isTrue);
    });

    test('weekdays skip the weekend', () {
      final e = _event('2026-11-30', EventRepeat.weekdays);
      expect(occursOn(e, DateTime(2026, 12, 4)), isTrue); // Friday
      expect(occursOn(e, DateTime(2026, 12, 5)), isFalse); // Saturday
      expect(occursOn(e, DateTime(2026, 12, 7)), isTrue); // Monday
    });

    test('weekly repeats on the same weekday', () {
      final e = _event('2026-12-02', EventRepeat.weekly);
      expect(occursOn(e, DateTime(2026, 12, 9)), isTrue);
      expect(occursOn(e, DateTime(2026, 12, 10)), isFalse);
    });

    test('monthly repeats on the same date', () {
      final e = _event('2026-12-02', EventRepeat.monthly);
      expect(occursOn(e, DateTime(2027, 1, 2)), isTrue);
      expect(occursOn(e, DateTime(2027, 1, 3)), isFalse);
    });

    test('repeat until ends the series on that day', () {
      final e = _event('2026-12-02', EventRepeat.daily, until: '2026-12-04');
      expect(occursOn(e, DateTime(2026, 12, 4)), isTrue);
      expect(occursOn(e, DateTime(2026, 12, 5)), isFalse);
    });
  });

  test('eventsOn puts all-day first then sorts by start time', () {
    final list = eventsOn([
      _event('2026-12-02', EventRepeat.none, start: 600, title: 'b'),
      _event('2026-12-02', EventRepeat.none, start: 540, title: 'a'),
      _event('2026-12-02', EventRepeat.none, title: 'all day'),
    ], DateTime(2026, 12, 2));
    expect(list.map((e) => e.title), ['all day', 'a', 'b']);
  });

  test('time formatting', () {
    expect(formatMinutes(570), '09:30');
    expect(formatRange(_event('2026-12-02', EventRepeat.none)), 'All day');
    expect(formatRange(_event('2026-12-02', EventRepeat.none, start: 540)), '09:00');
  });

  group('repository', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('create, update and delete', () async {
      final repo = EventRepository(db);
      final e = await repo.create(title: 'Gym', day: '2026-12-02', startMinute: 1080);
      expect((await repo.watchAll().first).single.title, 'Gym');

      await repo.update(e.id,
          title: 'Gym session', day: '2026-12-02', icon: 'dumbbell', color: 2,
          startMinute: 1090, repeat: EventRepeat.weekly);
      final updated = (await repo.watchAll().first).single;
      expect(updated.title, 'Gym session');
      expect(updated.repeat, EventRepeat.weekly);

      await repo.delete(e.id);
      expect(await repo.watchAll().first, isEmpty);
    });
  });
}

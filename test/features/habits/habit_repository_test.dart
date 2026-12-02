import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/tables/habits.dart';
import 'package:habit_tracker/features/habits/data/habit_repository.dart';

void main() {
  late AppDatabase db;
  late HabitRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = HabitRepository(db);
  });
  tearDown(() => db.close());

  test('new habits are appended in order', () async {
    await repo.create(name: 'Read');
    await repo.create(name: 'Run');

    final habits = await repo.watchActive().first;
    expect(habits.map((h) => h.name), ['Read', 'Run']);
    expect(habits.map((h) => h.sortOrder), [0, 1]);
  });

  test('setValue updates in place and 0 removes the log', () async {
    final h = await repo.create(name: 'Water', type: HabitType.count, target: 8);

    await repo.setValue(h.id, '2026-12-02', 3);
    await repo.setValue(h.id, '2026-12-02', 5);
    expect(await repo.watchDay('2026-12-02').first, {h.id: 5});
    expect(await db.select(db.habitLogs).get(), hasLength(1));

    await repo.setValue(h.id, '2026-12-02', 0);
    expect(await repo.watchDay('2026-12-02').first, isEmpty);
  });

  test('archived and deleted habits leave the active list', () async {
    final a = await repo.create(name: 'A');
    final b = await repo.create(name: 'B');
    await repo.create(name: 'C');

    await repo.archive(a.id);
    await repo.delete(b.id);

    expect((await repo.watchActive().first).map((h) => h.name), ['C']);
    expect((await repo.watchArchived().first).map((h) => h.name), ['A']);

    await repo.unarchive(a.id);
    expect((await repo.watchActive().first).map((h) => h.name), ['A', 'C']);
  });
}

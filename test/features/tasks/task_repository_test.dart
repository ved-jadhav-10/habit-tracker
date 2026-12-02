import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/tables/tasks.dart';
import 'package:habit_tracker/features/tasks/data/task_repository.dart';

void main() {
  late AppDatabase db;
  late TaskRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TaskRepository(db);
  });
  tearDown(() => db.close());

  test('day view shows today and carries over unfinished earlier tasks', () async {
    await repo.create(title: 'today', day: '2026-12-02');
    await repo.create(title: 'missed', day: '2026-12-01');
    final done = await repo.create(title: 'finished yesterday', day: '2026-12-01');
    await repo.setStatus(done.id, TaskStatus.done);
    await repo.create(title: 'tomorrow', day: '2026-12-03');
    await repo.create(title: 'backlog');

    final tasks = await repo.watchForDay('2026-12-02').first;

    expect(tasks.map((t) => t.title).toSet(), {'today', 'missed'});
  });

  test('completing sets completedAt and reopening clears it', () async {
    final t = await repo.create(title: 'a');

    await repo.setStatus(t.id, TaskStatus.done);
    var row = (await repo.watchAll().first).single;
    expect(row.status, TaskStatus.done);
    expect(row.completedAt, isNotNull);

    await repo.setStatus(t.id, TaskStatus.todo);
    row = (await repo.watchAll().first).single;
    expect(row.completedAt, isNull);
  });

  test('deleted tasks disappear and scheduling moves them out of the backlog', () async {
    final a = await repo.create(title: 'a');
    final b = await repo.create(title: 'b');

    await repo.delete(a.id);
    await repo.schedule(b.id, '2026-12-05');

    final all = await repo.watchAll().first;
    expect(all.map((t) => t.title), ['b']);
    expect(all.single.day, '2026-12-05');
  });

  test('subtasks keep order and can be ticked off', () async {
    final t = await repo.create(title: 'trip');
    await repo.addSubtask(t.id, 'passport');
    await repo.addSubtask(t.id, 'tickets');

    var subs = await repo.watchSubtasks(t.id).first;
    expect(subs.map((s) => s.title), ['passport', 'tickets']);

    await repo.setSubtaskDone(subs.first.id, true);
    await repo.deleteSubtask(subs.last.id);
    subs = await repo.watchSubtasks(t.id).first;
    expect(subs.single.done, isTrue);
  });
}

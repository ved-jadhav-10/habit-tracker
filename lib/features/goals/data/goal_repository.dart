import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/common.dart';

class GoalWithMilestones {
  const GoalWithMilestones(this.goal, this.milestones);

  final Goal goal;
  final List<GoalMilestone> milestones;

  int get doneCount => milestones.where((m) => m.done).length;

  /// 0..1. A goal marked achieved is complete; otherwise the share of milestones ticked.
  double get progress {
    if (goal.achievedAt != null) return 1;
    return milestones.isEmpty ? 0 : doneCount / milestones.length;
  }
}

class GoalRepository {
  GoalRepository(this._db);

  final AppDatabase _db;

  Stream<List<GoalWithMilestones>> watchGoals() {
    final q = _db.select(_db.goals).join([
      leftOuterJoin(
        _db.goalMilestones,
        _db.goalMilestones.goalId.equalsExp(_db.goals.id) & _db.goalMilestones.deletedAt.isNull(),
      ),
    ])
      ..where(_db.goals.deletedAt.isNull())
      ..orderBy([OrderingTerm.asc(_db.goals.createdAt), OrderingTerm.asc(_db.goalMilestones.position)]);
    return q.watch().map((rows) {
      final goals = <String, GoalWithMilestones>{};
      for (final r in rows) {
        final goal = r.readTable(_db.goals);
        final entry = goals.putIfAbsent(goal.id, () => GoalWithMilestones(goal, []));
        final m = r.readTableOrNull(_db.goalMilestones);
        if (m != null) entry.milestones.add(m);
      }
      return goals.values.toList();
    });
  }

  Future<Goal> create({
    required String title,
    String icon = 'target',
    int color = 0,
    String? targetDay,
    String note = '',
    List<String> milestones = const [],
  }) {
    return _db.transaction(() async {
      final goal = await _db.into(_db.goals).insertReturning(
            GoalsCompanion.insert(
              title: title,
              icon: Value(icon),
              color: Value(color),
              targetDay: Value(targetDay),
              note: Value(note),
            ),
          );
      for (var i = 0; i < milestones.length; i++) {
        await _db.into(_db.goalMilestones).insert(
              GoalMilestonesCompanion.insert(goalId: goal.id, title: milestones[i], position: Value(i)),
            );
      }
      return goal;
    });
  }

  Future<void> update(
    String id, {
    required String title,
    required String icon,
    required int color,
    String? targetDay,
    String note = '',
  }) {
    return (_db.update(_db.goals)..where((g) => g.id.equals(id))).write(
      GoalsCompanion(
        title: Value(title),
        icon: Value(icon),
        color: Value(color),
        targetDay: Value(targetDay),
        note: Value(note),
        updatedAt: Value(utcNow()),
      ),
    );
  }

  Future<void> setAchieved(String id, bool achieved) {
    return (_db.update(_db.goals)..where((g) => g.id.equals(id))).write(
      GoalsCompanion(achievedAt: Value(achieved ? utcNow() : null), updatedAt: Value(utcNow())),
    );
  }

  Future<void> delete(String id) {
    return (_db.update(_db.goals)..where((g) => g.id.equals(id)))
        .write(GoalsCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }

  Future<void> addMilestone(String goalId, String title) async {
    final existing = await (_db.select(_db.goalMilestones)
          ..where((m) => m.goalId.equals(goalId) & m.deletedAt.isNull()))
        .get();
    final next = existing.isEmpty ? 0 : existing.map((m) => m.position).reduce((a, b) => a > b ? a : b) + 1;
    await _db.into(_db.goalMilestones).insert(
          GoalMilestonesCompanion.insert(goalId: goalId, title: title, position: Value(next)),
        );
  }

  Future<void> setMilestoneDone(String id, bool done) {
    return (_db.update(_db.goalMilestones)..where((m) => m.id.equals(id)))
        .write(GoalMilestonesCompanion(done: Value(done), updatedAt: Value(utcNow())));
  }

  Future<void> deleteMilestone(String id) {
    return (_db.update(_db.goalMilestones)..where((m) => m.id.equals(id)))
        .write(GoalMilestonesCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }
}

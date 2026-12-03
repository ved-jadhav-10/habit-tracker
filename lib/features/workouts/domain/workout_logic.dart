import '../../../core/db/app_database.dart';
import '../../../core/db/tables/workouts.dart';

/// A set together with the exercise it belongs to.
class SetEntry {
  const SetEntry(this.set, this.exercise);

  final WorkoutSet set;
  final Exercise exercise;
}

/// Weight x reps added up over the finished sets.
double volume(Iterable<WorkoutSet> sets) =>
    sets.where((s) => s.done).fold(0.0, (sum, s) => sum + s.weight * s.reps);

/// Sets grouped by exercise, in the order exercises first appear.
List<({Exercise exercise, List<WorkoutSet> sets})> groupByExercise(List<SetEntry> entries) {
  final groups = <String, ({Exercise exercise, List<WorkoutSet> sets})>{};
  for (final e in entries) {
    groups.putIfAbsent(e.exercise.id, () => (exercise: e.exercise, sets: <WorkoutSet>[])).sets.add(e.set);
  }
  return groups.values.toList();
}

/// Bit for a weekday (Monday = bit 0 ... Sunday = bit 6).
int weekdayBit(int weekday) => 1 << (weekday - DateTime.monday);

bool isPlannedOn(Routine routine, DateTime date) => routine.weekdayMask & weekdayBit(date.weekday) != 0;

/// Whether a set beats everything lifted before: more weight than [previousBest].
/// Needs a previous record to beat, so a first session never counts as a PR.
bool isPersonalRecord({required double weight, required double? previousBest}) =>
    previousBest != null && previousBest > 0 && weight > previousBest;

/// How long a finished session took, in minutes.
int sessionMinutes(WorkoutSession s) {
  final end = s.finishedAt;
  if (end == null) return 0;
  return end.difference(s.startedAt).inMinutes;
}

/// "1,250 kg" for a volume; large values get a thousands separator.
String formatVolume(double kg) {
  final n = kg.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < n.length; i++) {
    if (i > 0 && (n.length - i) % 3 == 0) buf.write(',');
    buf.write(n[i]);
  }
  return '$buf kg';
}

/// One line describing a set: "60 kg x 8", "25 min, 4.2 km".
String describeSet(WorkoutSet s, ExerciseKind kind) {
  String n(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
  if (kind == ExerciseKind.cardio) {
    return [
      if (s.minutes > 0) '${n(s.minutes)} min',
      if (s.distanceKm > 0) '${n(s.distanceKm)} km',
    ].join(', ');
  }
  return s.weight > 0 ? '${n(s.weight)} kg x ${s.reps}' : '${s.reps} reps';
}

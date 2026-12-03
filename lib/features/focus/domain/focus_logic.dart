import 'dart:math' as math;

import '../../../core/db/app_database.dart';

/// Block lengths on offer, in minutes.
const focusLengths = [15, 25, 45, 60, 90];

DateTime focusEnd(FocusSession s) => s.startedAt.add(Duration(minutes: s.plannedMinutes));

Duration focusRemaining(FocusSession s, DateTime now) {
  final left = focusEnd(s).difference(now);
  return left.isNegative ? Duration.zero : left;
}

double focusProgress(FocusSession s, DateTime now) =>
    (1 - focusRemaining(s, now).inSeconds / (s.plannedMinutes * 60)).clamp(0.0, 1.0);

/// Minutes actually focused: time until it ended (or [now]), capped at the plan.
int focusedMinutes(FocusSession s, [DateTime? now]) {
  final end = s.endedAt ?? now ?? DateTime.now();
  final m = end.difference(s.startedAt).inMinutes;
  return math.max(0, math.min(m, s.plannedMinutes));
}

int totalFocus(Iterable<FocusSession> sessions) => sessions.fold(0, (sum, s) => sum + focusedMinutes(s));

import '../../../core/db/app_database.dart';

/// Common fasting windows, in hours.
const fastingPlans = [12, 14, 16, 18, 20, 24];

/// "16:8" style label, or "24h" for a full day.
String planLabel(int hours) => hours >= 24 ? '${hours}h' : '$hours:${24 - hours}';

Duration fastLength(Fast f, DateTime now) {
  final d = (f.endedAt ?? now).difference(f.startedAt);
  return d.isNegative ? Duration.zero : d;
}

double fastProgress(Fast f, DateTime now) =>
    (fastLength(f, now).inSeconds / (f.targetHours * 3600)).clamp(0.0, 1.0);

bool reachedTarget(Fast f, DateTime now) => fastLength(f, now) >= Duration(hours: f.targetHours);

DateTime fastGoalTime(Fast f) => f.startedAt.add(Duration(hours: f.targetHours));

class FastingStats {
  const FastingStats({required this.lastWeek, required this.averageHours, required this.longestHours, required this.hitRate});

  /// Fasts finished in the last 7 days.
  final int lastWeek;

  /// Average length over the last 30 days.
  final double averageHours;
  final double longestHours;

  /// Share of the last 30 days' fasts that reached their target, 0 to 1.
  final double hitRate;
}

FastingStats computeFastingStats(List<Fast> finished, DateTime now) {
  double hours(Fast f) => fastLength(f, now).inMinutes / 60;
  bool within(Fast f, int days) => now.difference(f.endedAt ?? now).inDays < days;
  final month = finished.where((f) => within(f, 30)).toList();
  return FastingStats(
    lastWeek: finished.where((f) => within(f, 7)).length,
    averageHours: month.isEmpty ? 0 : month.map(hours).reduce((a, b) => a + b) / month.length,
    longestHours: finished.isEmpty ? 0 : finished.map(hours).reduce((a, b) => a > b ? a : b),
    hitRate: month.isEmpty ? 0 : month.where((f) => reachedTarget(f, now)).length / month.length,
  );
}

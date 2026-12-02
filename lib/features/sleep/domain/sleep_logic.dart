import 'dart:math' as math;

import '../../../core/db/app_database.dart';

/// Hours slept for one night.
double sleepHours(SleepLog log) => log.wakeTime.difference(log.bedtime).inMinutes / 60;

/// Bedtime as minutes since noon-the-day-before, so 23:30 and 00:30 sit close
/// together instead of 23 hours apart.
double _bedtimeMinutes(DateTime bedtime) {
  final local = bedtime.toLocal();
  final m = local.hour * 60 + local.minute;
  return m < 12 * 60 ? m + 24 * 60 : m.toDouble();
}

class SleepStats {
  const SleepStats({
    required this.nights,
    required this.averageHours,
    required this.consistencyMinutes,
    required this.debtHours,
    required this.averageQuality,
  });

  final int nights;
  final double averageHours;

  /// Standard deviation of bedtime in minutes. Lower is steadier.
  final double consistencyMinutes;

  /// Hours short of the goal, added up over the logged nights.
  final double debtHours;

  /// Mean of the rated nights, or 0 if none were rated.
  final double averageQuality;

  static const empty = SleepStats(
    nights: 0, averageHours: 0, consistencyMinutes: 0, debtHours: 0, averageQuality: 0,
  );
}

/// Summarises a set of nights (usually the last 7 or 30).
SleepStats computeSleepStats(List<SleepLog> logs, {double goalHours = 8}) {
  if (logs.isEmpty) return SleepStats.empty;

  final hours = logs.map(sleepHours).toList();
  final average = hours.reduce((a, b) => a + b) / hours.length;

  final bed = logs.map((l) => _bedtimeMinutes(l.bedtime)).toList();
  final bedMean = bed.reduce((a, b) => a + b) / bed.length;
  final variance = bed.map((m) => math.pow(m - bedMean, 2)).reduce((a, b) => a + b) / bed.length;

  final debt = hours.fold<double>(0, (sum, h) => sum + math.max(0, goalHours - h));

  final rated = logs.where((l) => l.quality > 0).toList();
  final quality =
      rated.isEmpty ? 0.0 : rated.map((l) => l.quality).reduce((a, b) => a + b) / rated.length;

  return SleepStats(
    nights: logs.length,
    averageHours: average,
    consistencyMinutes: math.sqrt(variance),
    debtHours: debt,
    averageQuality: quality,
  );
}

/// "7h 30m" for a number of hours.
String formatHours(double hours) {
  final totalMinutes = (hours * 60).round();
  final h = totalMinutes ~/ 60;
  final m = totalMinutes % 60;
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}

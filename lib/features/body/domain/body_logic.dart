import '../../../core/db/app_database.dart';

/// Weights (oldest first) for the entries that have one.
List<BodyLog> weighIns(List<BodyLog> logs) =>
    (logs.where((l) => l.weight != null).toList()..sort((a, b) => a.day.compareTo(b.day)));

/// Latest weight minus the first weight in [logs], or null with fewer than 2 weigh-ins.
double? weightChange(List<BodyLog> logs) {
  final w = weighIns(logs);
  if (w.length < 2) return null;
  return w.last.weight! - w.first.weight!;
}

/// "72.4" style label, dropping a trailing .0.
String formatNumber(double v) {
  final s = v.toStringAsFixed(1);
  return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}

/// "+1.2" or "-0.5" for a change, with the sign always shown.
String formatChange(double v) => '${v > 0 ? '+' : ''}${formatNumber(v)}';

/// Parses a typed number, accepting a comma decimal. Null for empty or invalid text.
double? parseNumber(String text) {
  final t = text.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  final v = double.tryParse(t);
  return (v == null || v < 0) ? null : v;
}

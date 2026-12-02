import 'package:intl/intl.dart';

final _dayFmt = DateFormat('yyyy-MM-dd');

/// Local calendar day as a sortable key, e.g. `2026-12-02`.
String dayKey(DateTime d) => _dayFmt.format(d);

/// Parses a day key back to local midnight.
DateTime parseDay(String key) => _dayFmt.parse(key);

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Monday of the week containing [d].
DateTime startOfWeek(DateTime d) =>
    dateOnly(d).subtract(Duration(days: d.weekday - DateTime.monday));

DateTime endOfWeek(DateTime d) => startOfWeek(d).add(const Duration(days: 6));

DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month);

DateTime endOfMonth(DateTime d) => DateTime(d.year, d.month + 1, 0);

/// Every day from [from] to [to], inclusive.
List<DateTime> daysBetween(DateTime from, DateTime to) {
  final start = dateOnly(from);
  final end = dateOnly(to);
  return [
    for (var d = start; !d.isAfter(end); d = DateTime(d.year, d.month, d.day + 1)) d,
  ];
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

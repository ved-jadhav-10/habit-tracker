import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The current time, ticking every second while something watches it.
/// Only live timers should watch this; tests override it with a fixed time.
final nowProvider = StreamProvider<DateTime>(
  (ref) => Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()),
);

/// The latest tick, or the real time before the first one arrives.
DateTime currentTime(WidgetRef ref) => ref.watch(nowProvider).value ?? DateTime.now();

/// "1:05:09" for a live timer, or "5:09" when under an hour.
String formatClockLong(Duration d) {
  final s = d.isNegative ? 0 : d.inSeconds;
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(sec)}' : '$m:${two(sec)}';
}

/// "15h 42m", "42m" or "16h".
String formatSpan(Duration d) {
  final total = d.isNegative ? 0 : d.inMinutes;
  final h = total ~/ 60, m = total % 60;
  if (h == 0) return '${m}m';
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}

/// Same as [currentTime] but for callbacks, where watching is not allowed.
DateTime readTime(WidgetRef ref) => ref.read(nowProvider).value ?? DateTime.now();

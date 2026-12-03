import 'dart:math' as math;

/// A countdown between sets. Inactive when [endsAt] is null.
class RestState {
  const RestState({this.endsAt, this.total = 0});

  final DateTime? endsAt;

  /// Length of the current rest in seconds, for the progress bar.
  final int total;

  bool get active => endsAt != null;

  Duration remaining(DateTime now) {
    final ends = endsAt;
    if (ends == null) return Duration.zero;
    final left = ends.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  /// Fraction of the rest still to go, from 1 down to 0.
  double fractionLeft(DateTime now) =>
      total <= 0 ? 0 : (remaining(now).inMilliseconds / (total * 1000)).clamp(0.0, 1.0);

  RestState start(DateTime now, int seconds) =>
      RestState(endsAt: now.add(Duration(seconds: seconds)), total: seconds);

  /// Add or take away time; never goes below zero left.
  RestState adjust(DateTime now, int seconds) {
    final ends = endsAt;
    if (ends == null) return this;
    var next = ends.add(Duration(seconds: seconds));
    if (next.isBefore(now)) next = now;
    return RestState(endsAt: next, total: math.max(total + seconds, 1));
  }
}

/// "1:05" for 65 seconds.
String formatClock(Duration d) {
  final s = d.inSeconds + (d.inMilliseconds % 1000 > 0 ? 1 : 0); // round up so 0:00 means done
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// Choices for the default rest length; 0 turns the automatic timer off.
const restOptions = [0, 60, 90, 120, 180];

String restLabel(int seconds) => switch (seconds) {
      0 => 'Off',
      < 60 => '${seconds}s',
      _ when seconds % 60 == 0 => '${seconds ~/ 60} min',
      _ => '${seconds ~/ 60}m ${seconds % 60}s',
    };

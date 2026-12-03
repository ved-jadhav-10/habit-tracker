import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/features/workouts/domain/rest_timer.dart';

void main() {
  final now = DateTime(2026, 12, 2, 10);

  test('counts down and stops at zero', () {
    final rest = const RestState().start(now, 90);
    expect(rest.active, isTrue);
    expect(rest.remaining(now), const Duration(seconds: 90));
    expect(rest.remaining(now.add(const Duration(seconds: 30))), const Duration(seconds: 60));
    expect(rest.remaining(now.add(const Duration(minutes: 5))), Duration.zero);
    expect(rest.fractionLeft(now.add(const Duration(seconds: 45))), closeTo(0.5, 0.001));
  });

  test('adjusting adds time but never goes below zero', () {
    final rest = const RestState().start(now, 60);
    expect(rest.adjust(now, 15).remaining(now), const Duration(seconds: 75));
    expect(rest.adjust(now, -90).remaining(now), Duration.zero);
    expect(const RestState().adjust(now, 15).active, isFalse);
  });

  test('formats the clock rounding up', () {
    expect(formatClock(const Duration(seconds: 65)), '1:05');
    expect(formatClock(const Duration(milliseconds: 59100)), '1:00');
    expect(formatClock(Duration.zero), '0:00');
    expect(restLabel(0), 'Off');
    expect(restLabel(90), '1m 30s');
    expect(restLabel(120), '2 min');
  });
}

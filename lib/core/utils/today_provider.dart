import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dates.dart';

/// Today's date at midnight. Refreshes itself when the day changes.
final todayProvider = Provider<DateTime>((ref) {
  final now = DateTime.now();
  final nextMidnight = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(nextMidnight.difference(now), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return dateOnly(now);
});

/// Today's day key, e.g. 2026-12-02.
final todayKeyProvider = Provider<String>((ref) => dayKey(ref.watch(todayProvider)));

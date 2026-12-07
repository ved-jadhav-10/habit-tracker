import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../settings/providers.dart';
import 'providers.dart';
import 'reminder_plan.dart';

/// Keeps the phone's scheduled notifications in step with the data.
/// Re-plans on every change (debounced) and whenever the app comes back to the front.
class ReminderSync extends ConsumerStatefulWidget {
  const ReminderSync({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ReminderSync> createState() => _ReminderSyncState();
}

class _ReminderSyncState extends ConsumerState<ReminderSync> {
  Timer? _debounce;
  List<PlannedReminder>? _scheduled;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    if (!ref.read(notificationServiceProvider).enabled) return;
    ref.listenManual(plannedRemindersProvider, (_, next) => _queue(next), fireImmediately: true);
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(plannedRemindersProvider));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }

  void _queue(List<PlannedReminder>? next) {
    if (next == null) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 1), () => _apply(next));
  }

  Future<void> _apply(List<PlannedReminder> next) async {
    if (_scheduled != null && listEquals(_scheduled, next)) return;
    final service = ref.read(notificationServiceProvider);
    try {
      if (next.isNotEmpty) await _askOnce(service.requestPermission);
      await service.replaceAll(next);
      _scheduled = next;
    } catch (e) {
      // Left unset so the next change or app resume tries again.
      debugPrint('Could not schedule reminders: $e');
    }
  }

  /// Asks for permission the first time there is something to remind about.
  Future<void> _askOnce(Future<bool> Function() request) async {
    final settings = ref.read(settingsProvider).value ?? const {};
    if (settings['notifications_asked'] == '1') return;
    await ref.read(settingsRepositoryProvider).set('notifications_asked', '1');
    await request();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

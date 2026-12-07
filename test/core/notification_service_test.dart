import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/notifications/notification_service.dart';
import 'package:habit_tracker/core/notifications/reminder_plan.dart';
import 'package:timezone/timezone.dart' as tz;

class _Scheduled {
  _Scheduled(this.id, this.title, this.body, this.at, this.details, this.mode);
  final int id;
  final String title;
  final String body;
  final tz.TZDateTime at;
  final NotificationDetails details;
  final AndroidScheduleMode mode;
}

class _FakeBackend implements NotificationBackend {
  final calls = <String>[];
  final scheduled = <_Scheduled>[];
  InitializationSettings? settings;
  final channels = <AndroidNotificationChannel>[];
  bool permission = true;
  int permissionRequests = 0;
  Set<String> failTitles = {};

  @override
  Future<void> initialize(InitializationSettings settings) async {
    calls.add('initialize');
    this.settings = settings;
  }

  @override
  Future<void> createAndroidChannel(AndroidNotificationChannel channel) async {
    calls.add('channel');
    channels.add(channel);
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permission;
  }

  @override
  Future<void> cancelAllPending() async {
    calls.add('cancel');
    scheduled.clear();
  }

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime at,
    required NotificationDetails details,
    required AndroidScheduleMode mode,
  }) async {
    if (failTitles.contains(title)) throw StateError('refused');
    calls.add('schedule');
    scheduled.add(_Scheduled(id, title, body, at, details, mode));
  }
}

// Wednesday 2 December 2026, 08:00 local.
final _now = DateTime(2026, 12, 2, 8);
final _stamp = DateTime(2026, 11, 1).toUtc();

PlannedReminder _r(String title, DateTime at) => PlannedReminder(at: at, title: title, body: '$title body');

Future<(LocalNotificationService, _FakeBackend)> _ready({String zone = 'America/New_York'}) async {
  final backend = _FakeBackend();
  final service = LocalNotificationService(backend: backend, localTimezone: () async => zone, clock: () => _now);
  await service.init();
  return (service, backend);
}

void main() {
  group('init', () {
    test('sets up the plugin, the channel and the time zone', () async {
      final (service, backend) = await _ready();
      expect(service.enabled, isTrue);
      expect(backend.calls, ['initialize', 'channel']);
      expect(tz.local.name, 'America/New_York');

      final settings = backend.settings!;
      expect(settings.android!.defaultIcon, 'ic_stat_check');
      // Permission is asked for later, not on launch.
      expect(settings.iOS!.requestAlertPermission, isFalse);
      expect(settings.iOS!.requestBadgePermission, isFalse);
      expect(settings.iOS!.requestSoundPermission, isFalse);

      final channel = backend.channels.single;
      expect(channel.id, LocalNotificationService.channelId);
      expect(channel.importance, Importance.high);
      // Scheduled notifications must use the channel that was created.
      expect(LocalNotificationService.details.android!.channelId, channel.id);
    });

    test('carries on in UTC when the time zone cannot be read', () async {
      final backend = _FakeBackend();
      final service = LocalNotificationService(
          backend: backend, localTimezone: () async => throw StateError('no zone'), clock: () => _now);
      await service.init();
      expect(service.enabled, isTrue);
      expect(backend.calls, ['initialize', 'channel']);
    });

    test('is not enabled and does nothing when the plugin fails to start', () async {
      final service = LocalNotificationService(backend: _ThrowingBackend(), localTimezone: () async => 'UTC');
      await expectLater(service.init(), throwsStateError);
      expect(service.enabled, isFalse);
      expect(await service.requestPermission(), isFalse);
      await service.replaceAll([_r('x', DateTime(2030))]); // no throw, nothing to check
    });
  });

  group('permission', () {
    test('asks the platform and passes the answer on', () async {
      final (service, backend) = await _ready();
      expect(await service.requestPermission(), isTrue);
      backend.permission = false;
      expect(await service.requestPermission(), isFalse);
      expect(backend.permissionRequests, 2);
    });

    test('does not ask before init', () async {
      final backend = _FakeBackend();
      final service = LocalNotificationService(backend: backend);
      expect(await service.requestPermission(), isFalse);
      expect(backend.permissionRequests, 0);
    });
  });

  group('replaceAll', () {
    test('cancels pending first, then schedules each reminder in the local zone', () async {
      final (service, backend) = await _ready();
      final first = DateTime(2026, 12, 2, 9, 30);
      final second = DateTime(2026, 12, 3, 7);
      await service.replaceAll([_r('Read', first), _r('Stretch', second)]);

      expect(backend.calls.skip(2), ['cancel', 'schedule', 'schedule']);
      final a = backend.scheduled[0], b = backend.scheduled[1];
      expect([a.id, b.id], [0, 1]);
      expect([a.title, b.title], ['Read', 'Stretch']);
      expect(a.body, 'Read body');
      expect(a.at.location.name, 'America/New_York');
      // Same instant as planned, whatever zone the phone is in.
      expect(a.at.isAtSameMomentAs(first), isTrue);
      expect(b.at.isAtSameMomentAs(second), isTrue);
      for (final s in backend.scheduled) {
        expect(s.details, LocalNotificationService.details);
        expect(s.details.android!.channelId, LocalNotificationService.channelId);
        expect(s.mode, AndroidScheduleMode.inexactAllowWhileIdle);
      }
    });

    test('replacing again cancels what was there and leaves only the new set', () async {
      final (service, backend) = await _ready();
      await service.replaceAll([_r('Old', DateTime(2026, 12, 3)), _r('Older', DateTime(2026, 12, 4))]);
      await service.replaceAll([_r('New', DateTime(2026, 12, 5))]);
      expect(backend.scheduled.map((s) => s.title), ['New']);
      expect(backend.calls.where((c) => c == 'cancel'), hasLength(2));
    });

    test('an empty plan just cancels everything', () async {
      final (service, backend) = await _ready();
      await service.replaceAll([_r('Old', DateTime(2026, 12, 3))]);
      await service.replaceAll(const []);
      expect(backend.scheduled, isEmpty);
    });

    test('never schedules a time that has already passed', () async {
      final (service, backend) = await _ready();
      await service.replaceAll([
        _r('Past', _now.subtract(const Duration(minutes: 1))),
        _r('Now', _now),
        _r('Soon', _now.add(const Duration(seconds: 1))),
      ]);
      expect(backend.scheduled.map((s) => s.title), ['Soon']);
    });

    test('one refused reminder does not drop the rest', () async {
      final (service, backend) = await _ready();
      backend.failTitles = {'Bad'};
      await service.replaceAll([
        _r('Good', DateTime(2026, 12, 3)),
        _r('Bad', DateTime(2026, 12, 4)),
        _r('Fine', DateTime(2026, 12, 5)),
      ]);
      expect(backend.scheduled.map((s) => s.title), ['Good', 'Fine']);
    });

    test('does nothing before init', () async {
      final backend = _FakeBackend();
      final service = LocalNotificationService(backend: backend, clock: () => _now);
      await service.replaceAll([_r('x', DateTime(2030))]);
      expect(backend.calls, isEmpty);
    });
  });

  group('planned reminders end to end', () {
    Fast fast(DateTime start, int hours) => Fast(
        id: 'f', createdAt: _stamp, updatedAt: _stamp, startedAt: start, targetHours: hours);
    FocusSession focus(DateTime start, int minutes, String label) => FocusSession(
        id: 's', createdAt: _stamp, updatedAt: _stamp, day: '2026-12-02', startedAt: start,
        plannedMinutes: minutes, label: label);

    test('a running fast and focus block get timer-ended notifications at the right time', () async {
      final (service, backend) = await _ready();
      final plan = planReminders(
        now: _now,
        fast: fast(DateTime(2026, 12, 1, 20), 16), // ends 12:00 today
        focus: focus(DateTime(2026, 12, 2, 7, 50), 25, 'Write'), // ends 08:15
      );
      await service.replaceAll(plan);

      expect(backend.scheduled.map((s) => s.title), ['Focus block done', 'Fast complete']);
      expect(backend.scheduled[0].body, 'Write');
      expect(backend.scheduled[0].at.isAtSameMomentAs(DateTime(2026, 12, 2, 8, 15)), isTrue);
      expect(backend.scheduled[1].body, 'You reached 16 hours.');
      expect(backend.scheduled[1].at.isAtSameMomentAs(DateTime(2026, 12, 2, 12)), isTrue);
      expect(backend.scheduled.map((s) => s.id), [0, 1]);
    });

    test('a fast or focus block that already ended schedules nothing', () async {
      final (service, backend) = await _ready();
      final plan = planReminders(
        now: _now,
        fast: fast(DateTime(2026, 12, 1, 8), 16),
        focus: focus(DateTime(2026, 12, 2, 6), 25, ''),
      );
      await service.replaceAll(plan);
      expect(backend.scheduled, isEmpty);
    });

    test('a focus block without a label says time for a break', () async {
      final plan = planReminders(now: _now, focus: focus(DateTime(2026, 12, 2, 7, 50), 25, ''));
      expect(plan.single.body, 'Time for a short break.');
    });

    test('a plan at the cap keeps unique ids for every reminder', () async {
      final (service, backend) = await _ready();
      final many = [for (var i = 0; i < maxPendingReminders; i++) _r('r$i', _now.add(Duration(hours: i + 1)))];
      await service.replaceAll(many);
      expect(backend.scheduled.map((s) => s.id).toSet(), hasLength(maxPendingReminders));
    });
  });
}

class _ThrowingBackend extends _FakeBackend {
  @override
  Future<void> initialize(InitializationSettings settings) async => throw StateError('no plugin');
}

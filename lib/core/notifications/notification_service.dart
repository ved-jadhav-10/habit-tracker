import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_plan.dart';

/// Shows reminders on the phone. The default does nothing, which keeps tests quiet.
abstract class NotificationService {
  const NotificationService();

  /// False for the do-nothing service, so nothing gets planned.
  bool get enabled;

  /// Asks the user to allow notifications. Returns whether they are allowed.
  Future<bool> requestPermission();

  /// Cancels every pending reminder and schedules [reminders] instead.
  Future<void> replaceAll(List<PlannedReminder> reminders);
}

class NoopNotificationService extends NotificationService {
  const NoopNotificationService();

  @override
  bool get enabled => false;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> replaceAll(List<PlannedReminder> reminders) async {}
}

/// The few plugin calls the service needs, so tests can stand in for the phone.
abstract class NotificationBackend {
  Future<void> initialize(InitializationSettings settings);
  Future<void> createAndroidChannel(AndroidNotificationChannel channel);

  /// Asks for notification permission on whichever platform this is.
  Future<bool> requestPermission();

  /// Cancels scheduled notifications but leaves ones already showing.
  Future<void> cancelAllPending();

  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime at,
    required NotificationDetails details,
    required AndroidScheduleMode mode,
  });
}

class PluginNotificationBackend implements NotificationBackend {
  final _plugin = FlutterLocalNotificationsPlugin();

  @override
  Future<void> initialize(InitializationSettings settings) => _plugin.initialize(settings: settings);

  @override
  Future<void> createAndroidChannel(AndroidNotificationChannel channel) async {
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  @override
  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) return await android.requestNotificationsPermission() ?? false;
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) return await ios.requestPermissions(alert: true, badge: true, sound: true) ?? false;
    return false;
  }

  @override
  Future<void> cancelAllPending() => _plugin.cancelAllPendingNotifications();

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime at,
    required NotificationDetails details,
    required AndroidScheduleMode mode,
  }) =>
      _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: at,
        notificationDetails: details,
        androidScheduleMode: mode,
      );
}

/// Real notifications through flutter_local_notifications.
class LocalNotificationService extends NotificationService {
  LocalNotificationService({
    NotificationBackend? backend,
    Future<String> Function()? localTimezone,
    DateTime Function()? clock,
  })  : _backend = backend ?? PluginNotificationBackend(),
        _localTimezone = localTimezone ?? _deviceTimezone,
        _clock = clock ?? DateTime.now;

  final NotificationBackend _backend;
  final Future<String> Function() _localTimezone;
  final DateTime Function() _clock;
  bool _ready = false;

  static Future<String> _deviceTimezone() async => (await FlutterTimezone.getLocalTimezone()).identifier;

  static const channelId = 'reminders';
  static const smallIcon = 'ic_stat_check';

  static const channel = AndroidNotificationChannel(
    channelId,
    'Reminders',
    description: 'Habit, calendar and check-in reminders',
    importance: Importance.high,
  );

  static const initSettings = InitializationSettings(
    android: AndroidInitializationSettings(smallIcon),
    // Permission is asked for later, when there is something to remind about.
    iOS: DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    ),
  );

  static const details = NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      'Reminders',
      channelDescription: 'Habit, calendar and check-in reminders',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// Inexact alarms need no special permission; they can run a few minutes late in Doze.
  static const scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;

  @override
  bool get enabled => _ready;

  Future<void> init() async {
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation(await _localTimezone()));
    } catch (e) {
      // Times are converted from absolute instants, so UTC still fires at the right moment.
      debugPrint('Could not read the time zone: $e');
    }
    await _backend.initialize(initSettings);
    await _backend.createAndroidChannel(channel);
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    return _backend.requestPermission();
  }

  @override
  Future<void> replaceAll(List<PlannedReminder> reminders) async {
    if (!_ready) return;
    await _backend.cancelAllPending();
    final now = _clock();
    for (var i = 0; i < reminders.length; i++) {
      final r = reminders[i];
      // The plugin throws for times that have passed, e.g. during the sync debounce.
      if (!r.at.isAfter(now)) continue;
      try {
        await _backend.schedule(
          id: i,
          title: r.title,
          body: r.body,
          at: tz.TZDateTime.from(r.at, tz.local),
          details: details,
          mode: scheduleMode,
        );
      } catch (e) {
        // One bad reminder (or iOS refusing without permission) should not drop the rest.
        debugPrint('Could not schedule "${r.title}": $e');
      }
    }
  }
}

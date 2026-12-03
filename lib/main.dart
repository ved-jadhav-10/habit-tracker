import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/home_widget/home_widget_service.dart';
import 'core/home_widget/home_widget_sync.dart';
import 'core/notifications/notification_service.dart';
import 'core/notifications/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final notifications = LocalNotificationService();
  try {
    await notifications.init();
  } catch (e) {
    debugPrint('Notifications are unavailable: $e');
  }
  runApp(ProviderScope(
    overrides: [
      notificationServiceProvider.overrideWithValue(notifications),
      // The iOS widget needs a widget extension built in Xcode; Android only for now.
      if (Platform.isAndroid) homeWidgetServiceProvider.overrideWithValue(const AndroidHomeWidgetService()),
    ],
    child: const App(onboarding: true),
  ));
}

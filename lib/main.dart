import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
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
    overrides: [notificationServiceProvider.overrideWithValue(notifications)],
    child: const App(onboarding: true),
  ));
}

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/home_widget/home_widget_service.dart';
import 'core/home_widget/home_widget_sync.dart';
import 'core/notifications/notification_service.dart';
import 'core/notifications/providers.dart';

Future<void> main() async {
  // Lets release builds trim the unused Lucide weight fonts (about 3 MB); no-op at runtime.
  LucideIcons.forceCompileTimeTreeShaking();
  runApp(await buildApp());
}

/// The real app with the real plugins and the on-disk database. The on-device tests
/// pump this instead of calling [main].
Future<Widget> buildApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  final notifications = LocalNotificationService();
  try {
    await notifications.init();
  } catch (e) {
    debugPrint('Notifications are unavailable: $e');
  }
  return ProviderScope(
    overrides: [
      notificationServiceProvider.overrideWithValue(notifications),
      // The iOS widget needs a widget extension built in Xcode; Android only for now.
      if (Platform.isAndroid) homeWidgetServiceProvider.overrideWithValue(const AndroidHomeWidgetService()),
    ],
    child: const App(onboarding: true),
  );
}

import 'package:home_widget/home_widget.dart';

import 'today_summary.dart';

/// Writes the home-screen widget. The default does nothing (tests, iOS for now).
abstract class HomeWidgetService {
  const HomeWidgetService();

  bool get enabled;
  Future<void> push(TodaySummary summary);
}

class NoopHomeWidgetService extends HomeWidgetService {
  const NoopHomeWidgetService();

  @override
  bool get enabled => false;

  @override
  Future<void> push(TodaySummary summary) async {}
}

/// The Android widget, drawn by TodayWidgetProvider.kt from these saved values.
class AndroidHomeWidgetService extends HomeWidgetService {
  const AndroidHomeWidgetService();

  @override
  bool get enabled => true;

  @override
  Future<void> push(TodaySummary summary) async {
    for (final e in summary.toMap().entries) {
      await HomeWidget.saveWidgetData(e.key, e.value);
    }
    await HomeWidget.updateWidget(qualifiedAndroidName: 'com.dailyos.habit_tracker.TodayWidgetProvider');
  }
}

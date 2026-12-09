#!/usr/bin/env bash
# Runs the integration tests on the connected Android device or emulator and collects
# logcat, a screenshot and some system dumps into build/device-artifacts.
#
# The Android 13+ notification permission dialog cannot be tapped from integration_test, so the
# permission is granted over adb before the tests start: the APK is installed with -g, granted
# again explicitly, and a background loop keeps granting it in case the test runner reinstalls.
set -uo pipefail

PKG=com.dailyos.habit_tracker
OUT=build/device-artifacts
APK=build/app/outputs/flutter-apk/app-debug.apk
mkdir -p "$OUT"

adb wait-for-device
adb logcat -c || true
adb logcat -v threadtime > "$OUT/logcat.txt" &
LOGCAT_PID=$!

grant_loop() {
  while true; do
    if adb shell pm list packages 2>/dev/null | grep -q "package:$PKG"; then
      adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS >/dev/null 2>&1 || true
    fi
    sleep 1
  done
}
grant_loop &
GRANT_PID=$!

status=0
{
  echo "== build"
  flutter build apk --debug --target integration_test/app_test.dart --target-platform android-x64 &&
  echo "== install" &&
  adb install -r -g "$APK" &&
  adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS &&
  adb shell dumpsys package "$PKG" | grep -E "POST_NOTIFICATIONS.*granted" &&
  echo "== test" &&
  timeout 25m flutter test integration_test --no-uninstall --timeout 300s --reporter expanded
} 2>&1 | tee "$OUT/run.txt"
status=${PIPESTATUS[0]}

kill "$GRANT_PID" 2>/dev/null || true

adb exec-out screencap -p > "$OUT/screen.png" 2>/dev/null || true
adb shell dumpsys notification > "$OUT/dumpsys-notification.txt" 2>&1 || true
adb shell dumpsys alarm > "$OUT/dumpsys-alarm.txt" 2>&1 || true
adb shell dumpsys appwidget > "$OUT/dumpsys-appwidget.txt" 2>&1 || true
adb shell dumpsys package "$PKG" > "$OUT/dumpsys-package.txt" 2>&1 || true

if [ "$status" -eq 0 ]; then
  # The widget provider must be registered with the system (the app stays installed: --no-uninstall).
  if grep -q "TodayWidgetProvider" "$OUT/dumpsys-package.txt"; then
    echo "OK: TodayWidgetProvider is registered"
  else
    echo "FAIL: TodayWidgetProvider is not registered with the system"
    status=1
  fi
  if grep -q "TodayWidgetProvider" "$OUT/dumpsys-appwidget.txt"; then
    echo "OK: appwidget service lists the provider"
  else
    echo "note: appwidget service does not list the provider (checked only for information)"
  fi
fi

kill "$LOGCAT_PID" 2>/dev/null || true
exit "$status"

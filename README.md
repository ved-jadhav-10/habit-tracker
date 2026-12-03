# Habit Tracker

A simple, Notion-style habit and life tracker for Android and iOS, built with Flutter. Everything is stored on the phone.

## What it does

- **Today**: habits, tasks, mood, meals, sleep, running timers and a "+" menu to add anything.
- **Plan**: a task list (with swipe actions and "Plan my day"), a To do / Doing / Done board, and a calendar.
- **Track**: habits, food (Open Food Facts search, barcode scanning, saved meals), workouts (routines, live logging, rest timer), sleep, fasting, mood and journal, body, focus timer, goals, finance (with monthly budgets), and reading plus a watchlist. Pages you don't use can be switched off.
- **Insights**: week and month summaries, streaks, a habit heatmap, correlations and a weekly review.
- **Reminders**: per-habit times, before timed events and tasks, a daily check-in, and when a fast or focus block ends.
- **Android home-screen widget** showing today's progress.
- **Backup**: export to a file and restore from one in Settings.

## Building

Needs Flutter 3.50 or later.

```sh
flutter pub get
flutter test
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. iOS builds need a Mac with Xcode.

Generated code (Drift) is committed. After changing a table, run:

```sh
dart run build_runner build --delete-conflicting-outputs
```

To redraw the app icon and splash: `dart run tool/make_icon.dart`, then `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`.

## Layout

- `lib/core`: database (Drift), theme, router, shared widgets, notifications, backup, home widget.
- `lib/features/<module>`: `data` (repository), `domain` (plain logic), `providers.dart` (Riverpod), `ui`.
- `test`: logic, repository and widget tests. `test/polish` opens every screen on a small phone with large text to catch layout problems.

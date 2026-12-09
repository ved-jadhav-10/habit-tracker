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
flutter build apk --release --split-per-abi --split-debug-info=build/symbols
```

This writes one small APK per chip type to `build/app/outputs/flutter-apk/`. Almost every current phone wants `app-arm64-v8a-release.apk`; `armeabi-v7a` is for old 32-bit phones and `x86_64` for emulators. Keep `build/symbols` to decode crash stack traces (`flutter symbolize`). For the Play Store, `flutter build appbundle` does the per-device split automatically. iOS builds need a Mac with Xcode.

Generated code (Drift) is committed. After changing a table, run:

```sh
dart run build_runner build --delete-conflicting-outputs
```

Schema changes also need a migration. Bump `schemaVersion` in `lib/core/db/app_database.dart`, add the `onUpgrade` step, then save the new schema and refresh the migration test helpers:

```sh
dart run drift_dev schema dump lib/core/db/app_database.dart drift_schemas/
dart run drift_dev schema generate drift_schemas/ test/generated_migrations/
```

Commit the new `drift_schemas/drift_schema_vN.json` and the regenerated files. `test/core/migration_test.dart` upgrades every old version to the current one and checks the result; extend it with a data check when the new step does more than add a table.

To redraw the app icon and splash: `dart run tool/make_icon.dart`, then `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`.

## Device tests

`integration_test/` runs the real app (real startup, real plugins, an on-disk database) on an Android system and checks:

- first-run onboarding through the UI, landing on Today, and the data surviving a restart
- creating a habit through the UI and finding it in the database
- a habit reminder producing real pending notifications (and removing it cancelling them), with notification permission granted
- backup export to a real file, then wiping the data and restoring it
- the home-screen widget sync running and its saved data reading back
- every main screen opening without exceptions

On GitHub: Actions tab, **Device tests**, **Run workflow** (it also runs nightly). It uses an API 34 emulator. The notification permission dialog cannot be tapped from a test, so `tool/run_device_tests.sh` grants it over `adb` first.

Locally, with a device or emulator connected (and `POST_NOTIFICATIONS` granted, e.g. `adb shell pm grant com.dailyos.habit_tracker android.permission.POST_NOTIFICATIONS` after the first install):

```sh
flutter test integration_test
```

The tests wipe the app's database, so use a test device rather than one with data you care about. A plain `flutter test` only runs `test/`.

## Release signing

Without any setup, release builds are signed with the debug key, which is fine for sideloading but not for the Play Store. To sign with your own upload key, create a keystore once:

```sh
keytool -genkey -v -keystore android/app/upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then create `android/key.properties` (git-ignored, never commit it or the `.jks`):

```properties
storePassword=<password you chose>
keyPassword=<password you chose>
keyAlias=upload
storeFile=upload-keystore.jks
```

`storeFile` is relative to `android/app`; an absolute path also works. When `key.properties` exists, `flutter build apk` and `flutter build appbundle` sign the release build with it.

Back up the keystore and both passwords somewhere safe (a password manager plus an offline copy). If you lose the key you can no longer publish updates to the same app: every install would have to be replaced by a new app with a new signing key. Note that APKs signed with the debug key cannot be updated in place by APKs signed with the upload key, so uninstall first when switching.

## Layout

- `lib/core`: database (Drift), theme, router, shared widgets, notifications, backup, home widget.
- `lib/features/<module>`: `data` (repository), `domain` (plain logic), `providers.dart` (Riverpod), `ui`.
- `test`: logic, repository and widget tests. `test/polish` opens every screen on a small phone with large text to catch layout problems.

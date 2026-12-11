# Changelog

All notable changes to **Daylog** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.1] - 2026-12-11

### Changed
- Prepared repository for F-Droid from-source release builds (`fdroid/com.daylog.daylog.yml` and Fastlane metadata)
- Removed redundant EOL `sqlite3_flutter_libs` dependency and configured `sqlite3` Dart build hook to compile Public Domain SQLite `3.52.0` (`third_party/sqlite3/sqlite3.c`) from source via Android NDK instead of downloading prebuilt binaries
- Upgraded Android toolchain to Gradle `9.1.0`, AGP `9.0.1`, and Kotlin `2.3.20`, committed full Gradle Wrapper files, removed debug signing from `release` builds (with optional `android/key.properties`), removed deprecated Jetifier, and disabled Google Play `dependenciesInfo` metadata block
- Pinned Flutter `3.47.7` and Java `21` in GitHub Actions CI with strict formatting (`dart format`), `flutter analyze`, `flutter test`, and release APK artifact upload
- Replaced unnecessary `package:flutter/material.dart` imports in `lib/main.dart`, `lib/core/theme/app_shapes.dart`, and `lib/core/router/app_router.dart`
- Fixed Drift stream teardown in `test/widget_test.dart` so all unit and widget tests pass cleanly

## [1.0.0] - 2026-12-10

### Added
- **Home overview** with daily check-in status, quick hydration logging, 7-day summary, highlights, and recent entries
- **Daily Journal** editor supporting optional mood, sleep duration & quality, hydration, multi-session physical activity, customizable habits, optional weight/height measurements, and personal notes
- **History** with interactive monthly calendar highlighting logged days, day detail viewer, searchable chronological list, and edit/delete support
- **Analytics** with weekly, monthly, 90-day, and yearly charts powered by `fl_chart`, preserving true missing-data gaps without fabricating zeros
- **Settings** with System/Light/Dark themes, Android Monet Dynamic Color toggle, configurable metric/imperial units, habit management, JSON export/import, and SQLite database backup/restore
- **Material 3 Expressive** design, Android adaptive & Material You monochrome launcher icons, Privacy screen, and About screen

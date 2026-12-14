# Contributing to Daylog

Thank you for your interest in contributing to **Daylog**! Every bug report, translation refinement, documentation improvement, test, and pull request helps make Daylog a better offline-first personal journal.

By participating in this project, you agree to abide by the [Code of Conduct](CODE_OF_CONDUCT.md).

---

## Core Design Principles

Before proposing features or submitting changes, please make sure your contribution respects Daylog's foundational rules:

1. **100% Offline-First & Private:** Strictly zero `INTERNET` permission, zero accounts, zero analytics/telemetry, zero ads, and `android:allowBackup="false"`. Never introduce network calls or cloud SDKs.
2. **Neutral Health Philosophy:** Never add body-shaming language, ideal-weight targets, BMI verdicts/classifications, calorie-restriction prompts, or competitive comparisons. Keep all personal fields optional and all calorie figures clearly labeled as rough non-medical estimates.
3. **Honest Data Representation:** Never invent missing data or treat unrecorded days as zero in charts, summaries, or reading/activity statistics.
4. **Material 3 Expressive Craft:** Keep UI consistent with Daylog's Material 3 Expressive design across Light mode, Dark mode, **AMOLED Pure Black (`#000000`)**, Monet Dynamic Color, and all 6 custom color palettes.
5. **100% From-Source SQLite:** Never reintroduce `sqlite3_flutter_libs` or prebuilt native binaries. SQLite (`3.52.0`, Public Domain) is compiled from C source in `third_party/sqlite3/` via Android NDK.

---

## Toolchain & Development Setup

Daylog pins its build toolchain for clean, reproducible Android builds:

- **Flutter:** `3.47.7` (Dart `3.13.5`)
- **Java:** JDK `21` (required by Gradle `9.1.0` / AGP `9.0.1`)
- **Android SDK:** `compileSdk 36`, `targetSdk 35`, `minSdk 24`, Android NDK `28.2.13676358`

### Getting Started

1. Fork the repository and clone your fork locally.
2. Install Dart/Flutter dependencies:
   ```bash
   flutter pub get
   ```
3. Run the full validation suite before making changes and before opening a PR:
   ```bash
   dart format --output=none --set-exit-if-changed .
   flutter analyze
   flutter test
   ```

### Database Changes (Drift / SQLite)

Current SQLite schema version is **`3`** (`DailyEntries`, `ActivityLogs`, `FoodItems`, `FoodLogs`, `Habits`, `HabitLogs`, `Books`, `BookReadingLogs`).

If you modify tables in `lib/core/database/app_database.dart`:

1. Increment `schemaVersion` and add a clean, non-destructive migration inside `onUpgrade`.
2. Update `AppVersionInfo.currentDatabaseSchemaVersion` in `lib/core/version/app_version.dart`.
3. Update `BackupService` in `lib/features/settings/data/backup_service.dart` so JSON export/import preserves the new data while staying backward-compatible with older exports.
4. Regenerate Drift code:
   ```bash
   dart run build_runner build --force-jit --build-filter="lib/core/database/**" --delete-conflicting-outputs
   ```
5. Add unit tests verifying persistence, migration safety, and JSON backup round-trip.

### Localization (`EN` / `SK` / `DE`)

Daylog ships with a lightweight, zero-codegen offline translation system supporting **English (`en`)**, **Slovenčina (`sk`)**, and **Deutsch (`de`)**:

- Whenever you add or change user-facing text, update all three files together:
  - `lib/core/l10n/translations_en.dart`
  - `lib/core/l10n/translations_sk.dart`
  - `lib/core/l10n/translations_de.dart`
- `test/localization_test.dart` automatically verifies 100% key parity across all three dictionaries.

---

## Code Organization & Style

- Follow the feature-based layout under `lib/`:
  - `lib/core/` — database, router, theme, localization, units/validators, version metadata
  - `lib/features/` — `dashboard/`, `journal/`, `suggestions/`, `history/`, `analytics/`, `onboarding/`, `settings/`, `security/`, `widgets/`
  - `lib/shared/` — domain models and reusable Material 3 Expressive widgets
- Keep domain logic (e.g., `AnalyticsCalculator`, `ReadingAnalyticsCalculator`, `ActivitySuggestionEngine`, `DashboardSummary`, `UnitConverter`, `DaylogValidators`) decoupled from Flutter UI widgets so it stays fast and easy to unit test.
- Store canonical metric values in SQLite (`kg`, `cm`, `ml`, `minutes`) and convert to the user's preferred units in the UI via `UnitConverter`.
- Never commit signing files (`android/key.properties`, `*.jks`, `*.keystore`).

---

## Submitting a Pull Request

1. Create a focused branch from `main` (e.g., `fix/widget-midnight-sync` or `feat/csv-export`).
2. Keep pull requests focused on a single concern.
3. Describe the problem, your approach, and how you tested it. Include screenshots in **Light**, **Dark**, and **AMOLED** modes for UI changes when applicable.
4. Confirm `dart format --output=none --set-exit-if-changed .`, `flutter analyze`, and `flutter test` all pass with zero issues.

---

## Reporting Bugs & Requesting Features

Please use the provided GitHub issue templates:

- [Report a Bug](.github/ISSUE_TEMPLATE/bug_report.md)
- [Request a Feature](.github/ISSUE_TEMPLATE/feature_request.md)
- For security or privacy vulnerabilities, please follow [SECURITY.md](SECURITY.md) instead of opening a public issue.

Thank you for helping improve Daylog!

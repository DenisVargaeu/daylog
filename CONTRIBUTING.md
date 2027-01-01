# Contributing to Daylog

Thank you for your interest in contributing to **Daylog**! Every bug report, translation refinement, `.dlmod` extension pack, documentation improvement, test, and pull request helps make Daylog a better offline-first personal journal.

By participating in this project, you agree to abide by the [Code of Conduct](CODE_OF_CONDUCT.md).

---

## Core Design Principles

Before proposing features or submitting changes, please make sure your contribution respects Daylog's foundational rules:

1. **100% Offline-First & Private:** Strictly zero `INTERNET` permission, zero accounts, zero analytics/telemetry, zero ads, and `android:allowBackup="false"`. Never introduce network calls or cloud SDKs.
2. **Neutral Health Philosophy:** Never add body-shaming language, ideal-weight targets, calorie-restriction prompts, or competitive comparisons. Keep all personal fields optional and clearly label rough estimates (calories, activity burn, caffeine, adult-only BMI reference, trend projections, and optical/BLE pulse readings) as non-medical personal reference information only.
3. **Honest Data Representation:** Never invent missing data or treat unrecorded days as zero in charts, summaries, trend projections, or reading/activity statistics.
4. **Material 3 Expressive Craft:** Keep UI consistent with Daylog's flat tonal Material 3 Expressive design (`DaylogVisualStyle` + `DaylogMotion`) across Light mode, Dark mode, **AMOLED Pure Black (`#000000`)**, Monet Dynamic Color, all **8 custom color palettes**, Corner Styles, Crisp Outlines, and Layout Density.
5. **100% From-Source SQLite:** Never reintroduce `sqlite3_flutter_libs` or prebuilt native binaries. SQLite (`3.52.0`, Public Domain) is compiled from C source in `third_party/sqlite3/` via Android NDK.

---

## Toolchain & Development Setup

Daylog pins its build toolchain for clean, reproducible Android builds:

- **Flutter:** `3.47.7` (Dart `3.13.5`)
- **Java:** JDK `21` (required by Gradle `9.1.0` / AGP `9.0.1` / Kotlin `2.3.20`)
- **Android SDK:** `compileSdk 36`, `targetSdk 35`, `minSdk 24`, Android NDK `28.2.13676358`

### Getting Started

1. Fork the repository and clone your fork locally (include the `modules/` submodule with `--recurse-submodules` if working on official `.dlmod` packs).
2. Install Dart/Flutter dependencies:
   ```bash
   flutter pub get
   ```
3. Run the full validation suite before making changes and before opening a PR:
   ```bash
   dart format --output=none --set-exit-if-changed .
   flutter analyze
   flutter test --coverage
   ```
4. When verifying locally built release APKs, run:
   ```bash
   ./scripts/verify_release_apks.sh
   ```

### Database Changes (Drift / SQLite)

Current SQLite schema version is **`9`** (**12 tables** + **9 secondary foreign-key indexes**):
`DailyEntries` (incl. `steps`, `screenTimeMinutes`, `pulseBpm`, `dayTagsCsv`), `ActivityLogs`, `FoodItems`, `FoodLogs`, `Habits`, `HabitLogs`, `Books`, `BookReadingLogs`, `MedicationItems`, `MedicationLogs`, `CaffeineLogs`, and `InstalledModules`.

If you modify tables in `lib/core/database/app_database.dart`:

1. Increment `schemaVersion` and add a clean, non-destructive migration inside `onUpgrade`.
2. Add any new foreign-key column indexes to `_ensurePerformanceIndexes()` and `performanceIndexNames`.
3. Update `AppVersionInfo.currentDatabaseSchemaVersion` in `lib/core/version/app_version.dart`.
4. Update `BackupService` in `lib/features/settings/data/backup_service.dart` (`currentExportVersion`) so JSON export/import preserves the new data while staying backward-compatible with older `v1–vN` exports.
5. Regenerate Drift code:
   ```bash
   dart run build_runner build --force-jit --build-filter="lib/core/database/**" --delete-conflicting-outputs
   ```
6. Extend `test/database_migration_test.dart` and backup round-trip tests to verify real SQLite upgrade paths, indexes, and `checkIntegrity()`.

### Localization (`EN` / `SK` / `DE`)

Daylog ships with a lightweight, zero-codegen offline translation system supporting **English (`en`)**, **Slovenčina (`sk`)**, and **Deutsch (`de`)**:

- Whenever you add or change user-facing text, update all three files together:
  - `lib/core/l10n/translations_en.dart`
  - `lib/core/l10n/translations_sk.dart`
  - `lib/core/l10n/translations_de.dart`
- `test/localization_test.dart` automatically verifies 100% key parity across all three dictionaries.

### Contributing `.dlmod` Extension Modules

Official `.dlmod` packs live in the companion repository **[DenisVargaeu/daylog-modules](https://github.com/DenisVargaeu/daylog-modules)** (linked here as the `modules/` Git submodule):

- Every `.dlmod` file is pure UTF-8 JSON (`format: "daylog.module"`, `schemaVersion: 1`, max 2 MB, max 300 items/category, zero code) and **must provide non-empty `en`, `sk`, and `de` translations** for the module name, optional description, and every item.
- You can author or edit packs visually in **ModEdit Studio** (`https://denisvarga.eu/daylog/modedit.html`) and validate via `python3 scripts/validate_modules.py --write-registry` in `daylog-modules`.

---

## Code Organization & Style

- Follow the feature-based layout under `lib/`:
  - `lib/app/` — root `DaylogApp` setup (themes, Monet, `AppLockGate`, `HomeWidgetSyncGate`)
  - `lib/core/` — `database/` (Drift Schema v9 + 9 FK indexes + `PRAGMA quick_check`), `l10n/`, `motion/` (`DaylogMotion`), `router/` (`AppShell` tonal floating dock), `theme/`, `utils/`, `version/`
  - `lib/features/` (**17 feature modules**):
    - `analytics/`, `breathing/`, `dashboard/`, `history/`, `journal/`, `medications/`, `modules/`, `more/`, `onboarding/`, `pulse/`, `screen_time/`, `security/`, `settings/`, `smart_log/`, `steps/`, `suggestions/`, `widget/`
  - `lib/shared/` — immutable domain models (`DailyRecord`, `UserPreferences`) and reusable Material 3 Expressive widgets
- Native Android bridges live under `android/app/src/main/kotlin/com/daylog/daylog/` (**14 Kotlin files**):
  - `MainActivity.kt`, `DaylogChannelBridge.kt`, `PulseCameraManager.kt`, `BleHeartRateManager.kt`, `StepCounterManager.kt`, `ScreenTimeManager.kt`, `MedicationReminderScheduler.kt`, `WeightGoalReminderScheduler.kt`, `DaylogQuickSettingsTiles.kt`, `DaylogHomeWidgetStore.kt`, and the 4 Home Widget providers.
- Keep domain logic (e.g., `SmartLogParser`, `DaylogModuleParser`, `OfflineInsightsCalculator`, `EncryptedBackupService`, `WeightGoalCalculator`, `PpgSignalProcessor`, `BleHeartRatePacketDecoder`, `AnalyticsCalculator`, `ReadingAnalyticsCalculator`, `ActivitySuggestionEngine`, `DashboardSummary`, `UnitConverter`, `DaylogValidators`) decoupled from Flutter UI widgets so it stays fast and easy to unit test.
- Never dispose a `TextEditingController` synchronously after `await showDialog(...)`; own dialog controllers inside a dedicated `StatefulWidget` dialog class so disposal runs safely after the closing animation unmounts.
- Store canonical metric values in SQLite (`kg`, `cm`, `ml`, `minutes`) and convert to the user's preferred units in the UI via `UnitConverter`.
- Never commit signing files (`android/key.properties`, `*.jks`, `*.keystore`) or local credential files.

---

## Submitting a Pull Request

1. Create a focused branch from `main` (e.g., `fix/widget-midnight-sync` or `feat/csv-export`).
2. Keep pull requests focused on a single concern.
3. Describe the problem, your approach, and how you tested it. Include screenshots in **Light**, **Dark**, and **AMOLED** modes for UI changes when applicable.
4. Confirm `dart format --output=none --set-exit-if-changed .`, `flutter analyze`, and `flutter test` (`31` test suites) all pass with zero issues.

---

## Reporting Bugs & Requesting Features

Please use the provided GitHub issue templates:

- [Report a Bug](.github/ISSUE_TEMPLATE/bug_report.md)
- [Request a Feature](.github/ISSUE_TEMPLATE/feature_request.md)
- For security or privacy vulnerabilities, please follow [SECURITY.md](SECURITY.md) instead of opening a public issue.

Thank you for helping improve Daylog!

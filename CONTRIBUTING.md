# Contributing to Daylog

Thank you for your interest in contributing to **Daylog**! Every bug report, documentation improvement, test, and pull request helps make Daylog a better offline-first journal.

By participating in this project, you agree to abide by the [Code of Conduct](CODE_OF_CONDUCT.md).

---

## Core Design Principles

Before proposing features or submitting changes, please keep Daylog's foundational principles in mind:

1. **Offline-First & Private**: Never introduce mandatory accounts, telemetry, third-party tracking SDKs, or silent network calls.
2. **Neutral Health Journaling**: Avoid body-shaming language, ideal-weight targets, BMI classifications, calorie restriction prompts, or competitive comparisons. All fields should remain optional where appropriate.
3. **Honest Data Representation**: Never invent missing data or treat unrecorded days as zero in charts, summaries, or statistics.
4. **Material 3 Expressive**: Keep UI components consistent with Daylog's Material 3 Expressive themes, tonal surfaces, typography, and dynamic color support in both light and dark modes.

---

## Development Setup

1. Fork the repository and clone your fork locally.
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. If you modify Drift database tables in `lib/core/database/app_database.dart`, bump `schemaVersion`, add a clean migration in `onUpgrade`, and regenerate code:
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```
4. Verify everything passes before opening a pull request:
   ```bash
   flutter analyze
   flutter test
   ```

---

## Code Organization & Style

- Follow the feature-based structure under `lib/features/`, keeping shared primitives in `lib/shared/` and infrastructure in `lib/core/`.
- Keep business logic and calculations (e.g., `AnalyticsCalculator`, `DashboardSummary`, `UnitConverter`, `DaylogValidators`) decoupled from Flutter widgets so they remain easy to unit test.
- Store canonical metric values in SQLite (`kg`, `cm`, `ml`, `minutes`) and convert to the user's preferred display units in the presentation layer via `UnitConverter`.
- Ensure `flutter analyze` reports zero issues and add unit or widget tests for new behavior or bug fixes.

---

## Submitting a Pull Request

1. Create a descriptive branch from `main` (for example, `fix/calendar-month-jump` or `feat/csv-export`).
2. Keep pull requests focused on a single concern.
3. Describe the problem, your approach, and how you tested it (include screenshots for UI changes in both light and dark themes when applicable).
4. Ensure all tests and static checks pass.

---

## Reporting Bugs & Requesting Features

When opening an issue, please include:
- Steps to reproduce (for bugs) or the user need (for enhancements)
- Expected vs. actual behavior
- Android version / device info and Daylog version

Thank you for helping improve Daylog!

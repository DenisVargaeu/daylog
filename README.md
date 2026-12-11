<div align="center">

<img src="assets/branding/daylog_icon.svg" alt="Daylog App Icon" width="112" height="112" />

# Daylog

### A calm, offline-first daily health & lifestyle journal for Android.

Built with **Flutter**, **Material 3 Expressive**, **Riverpod**, and **SQLite (Drift)** — zero accounts, zero cloud lock-in, zero tracking.

<p>
  <img src="https://img.shields.io/badge/Platform-Android%20(API%2024%E2%80%9335)-2B6A58?style=for-the-badge&logo=android&logoColor=white" alt="Android API 24-35" />
  <img src="https://img.shields.io/badge/Flutter-Material%203%20Expressive-357F6A?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter Material 3 Expressive" />
  <img src="https://img.shields.io/badge/Storage-Offline%20SQLite%20(Drift)-215546?style=for-the-badge&logo=sqlite&logoColor=white" alt="Offline SQLite via Drift" />
  <a href="https://gitlab.com/fdroid/fdroiddata/-/merge_requests/61763"><img src="https://img.shields.io/badge/F--Droid-Pending%20Review%20(MR%20!61763)-1976D2?style=for-the-badge&logo=f-droid&logoColor=white" alt="F-Droid Pending Review" /></a>
  <a href="https://github.com/DenisVargaeu/daylog/releases"><img src="https://img.shields.io/badge/GitHub-Releases-2B6A58?style=for-the-badge&logo=github&logoColor=white" alt="GitHub Releases" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-5EB89C?style=for-the-badge" alt="MIT License" /></a>
</p>

<p>
  <a href="#download">Download</a> •
  <a href="#why-daylog">Why Daylog</a> •
  <a href="#features">Features</a> •
  <a href="#design-system">Design System</a> •
  <a href="#architecture">Architecture</a> •
  <a href="#database--data-model">Database</a> •
  <a href="#backup--data-portability">Portability</a> •
  <a href="#getting-started">Getting Started</a> •
  <a href="#contributing">Contributing</a>
</p>

</div>

---

## Download

- **F-Droid:** Currently **pending maintainer review** in [`fdroid/fdroiddata!61763`](https://gitlab.com/fdroid/fdroiddata/-/merge_requests/61763) (official F-Droid CI pipeline passed). Once merged, Daylog will be published directly in the F-Droid catalog.
- **GitHub Releases:** Source releases and release notes are available on the [GitHub Releases](https://github.com/DenisVargaeu/daylog/releases) page (latest: [`v1.0.1`](https://github.com/DenisVargaeu/daylog/releases/tag/v1.0.1)).

---

## Why Daylog?

Most health apps treat daily life like a leaderboard — pushing subscriptions, accounts, calorie guilt, and broken charts that punish missed days by dropping to zero. **Daylog takes the opposite approach.**

| Principle | What Daylog Does | What Daylog Never Does |
| --- | --- | --- |
| **Privacy by Architecture** | Stores every entry locally in an app-private SQLite database with one-tap JSON and `.sqlite` backups. | No accounts, no forced cloud sync, no ads, no telemetry, no third-party trackers. |
| **Neutral Self-Reflection** | Keeps every single journal field optional and uses calm, factual language throughout. | No body-shaming copy, no BMI judgments, no ideal-weight targets, no calorie restriction prompts. |
| **Honest Analytics** | Computes averages strictly over recorded days and renders true visual gaps (`nullSpot`) for unrecorded days. | Never invents missing entries or treats unlogged days as `0`. |
| **First-Party Android Craft** | Embraces Material 3 Expressive shapes, Android Monet dynamic color, edge-to-edge UI, and themed monochrome icons. | No generic dashboard card soup, glassmorphism, neon gradients, or web-app chrome. |

---

## Features

### 1. Home Overview
- **Context-aware daily greeting** with today's formatted date and instant check-in status.
- **Today's Journal Hero** summarizing everything logged so far today (mood, sleep, hydration, movement, habits) with one-tap jump to edit.
- **Instant Hydration Action** (`+250 ml` or `+8 fl oz`) that writes directly to SQLite from Home.
- **7-Day Snapshot** showing days logged, average sleep across recorded sleep nights, and active time across active days.
- **Historical Highlights & Recent Entries** surfaced strictly from real local entries.

### 2. Daily Journal
- **Flexible Date Navigation** with previous/next day stepping and native Material date picker.
- **Optional, Validated Fields**:
  - **Mood** — 5-point neutral scale (`Very low`, `Low`, `Steady`, `Good`, `Great`), toggleable & clearable.
  - **Sleep** — 15-minute stepped duration slider/controls (`1m`–`24h`) + optional 5-point subjective sleep quality (`Restless` to `Restorative`).
  - **Hydration** — Quick-add presets (`+250/500/750 ml` or `+8/16 fl oz`) plus validated custom entry.
  - **Physical Activity** — Log zero, one, or multiple sessions per day across 10 activity types (`Walk`, `Run`, `Cycling`, `Strength`, `Yoga`, `Swimming`, `Mobility`, `Hike`, `Sport`, `Other`) with duration, optional effort level (`Light`, `Moderate`, `Vigorous`), and session notes.
  - **Daily Habits** — Toggle starter or custom habits, and add new habits inline without leaving the journal.
  - **Body Measurements (Optional & Collapsible)** — Neutral weight and occasional height fields (with subtle last-recorded height context), stored canonically in metric and displayed in your chosen units.
  - **Personal Notes** — Distraction-free freeform daily reflection.
- **Live Sync** — External quick updates (such as adding water from Home) automatically sync into the editor without overwriting unsaved typing.

### 3. History
- **Expressive Monthly Calendar** highlighting days with records via tonal pills and mood-accented markers.
- **Day Detail Panel** displaying all recorded metrics, activity sessions, completed habits (including archived habits so history never breaks), and personal notes with direct **Edit** and **Delete** actions.
- **Searchable All-Entries View** grouped chronologically by month — search across notes, moods, activities, and dates.

### 4. Analytics
- **Four Time Ranges**: **Week (7D)**, **Month (30D)**, **90D**, and **Year (12-Month Overview)** with backward/forward period navigation.
- **Interactive `fl_chart` Visualizations** with touch tooltips and strict missing-data handling:
  - **Sleep Duration & Quality** line chart with min/avg/max range and true missing-day breaks.
  - **Physical Activity** bar chart showing active days only, plus activity-type time breakdown.
  - **Mood Trend & Distribution** timeline paired with proportional tonal frequency bars.
  - **Hydration Trend** respecting `ml / L` and `fl oz` preferences.
  - **Habit Consistency** completion rates across recorded days.
  - **Weight Log** neutral measurement chart (shown only when weight records exist in the selected range).

### 5. Settings, Units & Portability
- **Appearance** — System, Light, and Dark themes + **Android Monet Dynamic Color** toggle.
- **Units** — Instant unit conversion across the entire app:
  - Weight: `kg` / `lb`
  - Height: `cm` / `ft & in`
  - Hydration: `ml / L` / `fl oz`
- **Habit Manager** — Create, rename, pick icons, archive, and restore habits.
- **Full Backup & Restore** — Versioned **JSON export/import** (Merge or Replace) + atomic **SQLite `.sqlite` backup/restore**.
- **Privacy & About Screens** — Transparent local-storage overview, database size stats, open-source licenses, and creator info.

<details>
<summary><strong>Full Input Validation & Canonical Storage Rules</strong></summary>

| Field | Stored Unit | Valid Range | Required? |
| --- | --- | --- | --- |
| Date | `YYYY-MM-DD` (local calendar day) | Any valid calendar date up to today | Yes (auto-filled) |
| Mood | `INTEGER` (`1..5`) | `1` – `5` | Optional |
| Sleep Duration | `INTEGER` (minutes) | `1` – `1440` min (`24h`) | Optional |
| Sleep Quality | `INTEGER` (`1..5`) | `1` – `5` | Optional |
| Hydration | `INTEGER` (milliliters) | `0` – `15000` ml | Optional |
| Activity Session | `INTEGER` (minutes) | `1` – `1440` min per session | Optional (0..N) |
| Weight | `REAL` (kilograms) | `10.0` – `500.0` kg | Optional |
| Height | `REAL` (centimeters) | `50.0` – `280.0` cm | Optional |
| Personal Notes | `TEXT` | Up to `5000` characters | Optional |

</details>

---

## Design System

Daylog implements **Material 3 Expressive** principles inspired by modern Android 16:

- **Dynamic Color (Android Monet)**: Automatically derives light and dark `ColorScheme`s from the user's wallpaper on Android 12+, with a calm botanical sage (`#2B6A58`) fallback palette when disabled or unavailable.
- **Adaptive & Themed Launcher Icon**: Includes Android adaptive vector foreground/background layers, Android 13+ Material You `<monochrome>` themed icon support, and high-DPI PNG mipmaps (`mdpi` through `xxxhdpi`).
- **Tonal Layering & Expressive Grouping**: Uses Android 16 grouped-surface geometry (`22dp` outer radii, `6dp` inner radii, `3dp` gaps) and tonal surface hierarchy instead of heavy borders or stacked cards.
- **Tabular Typography**: Numeric metrics, durations, calendar cells, and chart axes use `FontFeature.tabularFigures()` for crisp alignment.
- **Responsive Navigation**: Uses a 5-destination Material 3 `NavigationBar` on phones and automatically adapts to a `NavigationRail` with centered content (`840dp` max width) on tablets and foldables.
- **Edge-to-Edge & Predictive Back**: Transparent system bars and `android:enableOnBackInvokedCallback="true"`.

---

## Architecture

Daylog uses a clean, feature-first organization with strict separation between presentation widgets, pure domain logic, and persistence:

```mermaid
flowchart LR
    UI["Material 3 Expressive UI<br/>(Home · Journal · History · Analytics · Settings)"]
    Router["GoRouter<br/>(StatefulShellRoute + Deep Routes)"]
    State["Riverpod Providers<br/>(Reactive Streams & Preferences)"]
    Domain["Pure Domain Layer<br/>(AnalyticsCalculator · DashboardSummary · UnitConverter · Validators)"]
    Data["Repositories & Services<br/>(JournalRepository · PreferencesRepository · BackupService)"]
    Storage["Local Persistence<br/>(Drift SQLite + SharedPreferences)"]

    Router --> UI
    UI <--> State
    State --> Domain
    State --> Data
    Data <--> Storage
```

```text
lib/
├── main.dart                          # Edge-to-edge init & ProviderScope bootstrap
├── app/
│   └── daylog_app.dart                # DynamicColorBuilder + ThemeMode + MaterialApp.router
├── core/
│   ├── database/                      # Drift schema, migrations, VACUUM INTO backup, epoch reload
│   ├── router/                        # GoRouter configuration & responsive AppShell
│   ├── theme/                         # AppTheme, AppTypography, AppShapes tokens
│   └── utils/                         # DaylogDateUtils, UnitConverter, DaylogValidators
├── features/
│   ├── dashboard/                     # DashboardSummary & Home screen
│   ├── journal/                       # JournalRepository, Daily Journal editor, Activity & Sleep pickers
│   ├── history/                       # ExpressiveCalendarGrid, RecordDetailPanel, HistoryScreen
│   ├── analytics/                     # Missing-data-safe AnalyticsCalculator & fl_chart widgets
│   └── settings/                      # Preferences, BackupService, Habits, Privacy & About screens
└── shared/
    ├── models/                        # Immutable DailyRecord, ActivityItem, HabitDefinition, enums
    └── widgets/                       # ExpressiveGroup, ExpressiveSurface, DaylogLogo, MetricPill, EmptyStateView
```

---

## Database & Data Model

Local persistence is powered by **SQLite through Drift** with `PRAGMA foreign_keys = ON`, transactional writes, cascade deletes, and structured `MigrationStrategy` versioning.

```mermaid
erDiagram
    DAILY_ENTRIES ||--o{ ACTIVITY_LOGS : "has (CASCADE)"
    DAILY_ENTRIES ||--o{ HABIT_LOGS : "records (CASCADE)"
    HABITS ||--o{ HABIT_LOGS : "tracked in (CASCADE)"

    DAILY_ENTRIES {
        int id PK
        string date_key UK "YYYY-MM-DD"
        real weight_kg "nullable"
        real height_cm "nullable"
        int sleep_minutes "nullable"
        int sleep_quality "1..5 nullable"
        int hydration_ml "nullable"
        int mood_score "1..5 nullable"
        string notes "nullable"
        datetime created_at
        datetime updated_at
    }

    ACTIVITY_LOGS {
        int id PK
        int entry_id FK
        string activity_type
        int duration_minutes
        int intensity "1..3 nullable"
        string note "nullable"
    }

    HABITS {
        int id PK
        string name
        string icon_key
        int sort_order
        bool is_archived
        datetime created_at
    }

    HABIT_LOGS {
        int id PK
        int entry_id FK
        int habit_id FK
        bool completed
    }
```

---

## Backup & Data Portability

Your data always belongs to you. Daylog supports two complementary offline backup formats:

1. **Versioned JSON Export / Import** — Human-readable archive (`schemaVersion: 1`) validated before import, with choice of **Merge** (keep untouched existing dates) or **Replace all**.
2. **Complete SQLite Snapshot (`.sqlite`)** — Created atomically using SQLite `VACUUM INTO` (flushing WAL journals cleanly) and validated on restore (SQLite magic header + Daylog table verification) before live database reload.

<details>
<summary><strong>Example JSON Export Format</strong></summary>

```json
{
  "app": "daylog",
  "schemaVersion": 1,
  "exportedAt": "2026-12-10T18:30:00.000Z",
  "habits": [
    { "name": "Morning stretch", "iconKey": "stretch", "isArchived": false },
    { "name": "Time outdoors", "iconKey": "walk", "isArchived": false }
  ],
  "entries": [
    {
      "dateKey": "2026-12-10",
      "sleepMinutes": 465,
      "sleepQuality": 4,
      "hydrationMl": 2100,
      "moodScore": 4,
      "notes": "Quiet morning walk and focused afternoon.",
      "activities": [
        { "type": "walk", "durationMinutes": 35, "intensity": 2, "note": "Park loop" }
      ],
      "completedHabits": ["Morning stretch", "Time outdoors"]
    }
  ]
}
```

</details>

---

## Tech Stack

| Category | Packages |
| --- | --- |
| **UI & Theme** | Flutter Material 3, `dynamic_color` |
| **State Management** | `flutter_riverpod` |
| **Navigation** | `go_router` |
| **Database & Storage** | `drift`, `sqlite3` (compiled from C source), `shared_preferences`, `path_provider`, `path` |
| **Charts** | `fl_chart` |
| **Backup, Files & Links** | `file_picker`, `share_plus`, `url_launcher`, `intl` |
| **Codegen & Testing** | `drift_dev`, `build_runner`, `flutter_test`, `sqlite3` |

---

## Getting Started

### Prerequisites

- **Flutter SDK** `3.47.7` (pinned stable version used in CI & F-Droid)
- **Dart SDK** `3.13.5` (bundled with Flutter `3.47.7`)
- **Android SDK** (`compileSdk 36`, `targetSdk 35`, `minSdk 24`), **Android NDK** `28.2.13676358` (to compile SQLite from C source), and **JDK 21** (or 17)
- **Linux/macOS C toolchain** (`clang` / `build-essential`) for running native SQLite unit tests

### 1. Install Dependencies

```bash
flutter pub get
```

### 2. Run Code Generation (when modifying Drift tables)

```bash
dart run build_runner build --force-jit --build-filter="lib/core/database/**"
```

### 3. Run the App

```bash
flutter run
```

### 4. Verify Formatting, Analysis, Tests & Android Release Build

```bash
# Check formatting
dart format --output=none --set-exit-if-changed .

# Static analysis (zero issues)
flutter analyze

# Unit, database, analytics, backup & widget tests
flutter test

# Build unsigned Android release APK (compiles SQLite from third_party/sqlite3/sqlite3.c)
flutter build apk --release

# Or invoke the committed Gradle Wrapper directly
cd android && ./gradlew assembleRelease
```

### Release Signing (Optional for Maintainers)

Release builds intentionally omit debug signing and do **not** require private credentials so CI and F-Droid can build unsigned release APKs cleanly. To produce a signed release APK locally, create a gitignored `android/key.properties`:

```properties
storePassword=<store-password>
keyPassword=<key-password>
keyAlias=<key-alias>
storeFile=/absolute/path/to/upload-keystore.jks
```

---

## F-Droid & Reproducible Source Builds

Daylog is structured for clean from-source F-Droid builds:

- **100% FOSS dependencies** (MIT, BSD, Apache-2.0, Public Domain SQLite) — no proprietary SDKs, no Google Play Services, no Firebase, no telemetry, and no `INTERNET` permission.
- **SQLite compiled from source** — `third_party/sqlite3/sqlite3.c` (unmodified SQLite 3.52.0 Public Domain amalgamation; checksums in [third_party/sqlite3/README.md](third_party/sqlite3/README.md)) is compiled via Android NDK by `sqlite3`'s Dart build hook (`hooks.user_defines.sqlite3` in `pubspec.yaml`), with zero prebuilt `.so` downloads.
- **No Play dependency blob** — `android/app/build.gradle` sets `dependenciesInfo { includeInApk = false; includeInBundle = false }`.
- **Committed Gradle Wrapper** — `android/gradlew`, `android/gradlew.bat`, `android/gradle/wrapper/gradle-wrapper.jar`, and `gradle-wrapper.properties` (Gradle `9.1.0`, AGP `9.0.1`, Kotlin `2.3.20`) are tracked in Git.
- **F-Droid Metadata & Status** — Submitted in [`fdroid/fdroiddata!61763`](https://gitlab.com/fdroid/fdroiddata/-/merge_requests/61763) (**pending F-Droid review**, official F-Droid CI pipeline passed). Metadata recipe: [fdroid/com.daylog.daylog.yml](fdroid/com.daylog.daylog.yml), Fastlane store listing under `fastlane/metadata/android/en-US/`.

---

## Testing Coverage

Automated tests under `test/` verify:

- **Unit Conversions & Validation** (`test/unit_converter_and_validators_test.dart`) — `kg`/`lb`, `cm`/`ft-in`, `ml`/`fl oz`, optional blank handling, range rejection, calendar grid layout.
- **SQLite CRUD & Backup Round-Trips** (`test/database_and_backup_test.dart`) — In-memory Drift SQLite starter habits, entry/activity/habit persistence, cascade deletes, validation errors, quick hydration increments, and JSON export/import round-trips.
- **Missing-Data Analytics Integrity** (`test/analytics_calculator_test.dart`) — Guarantees unrecorded days stay `null` in buckets and averages divide strictly by recorded days across weekly and yearly windows.
- **End-to-End Navigation & UI Flow** (`test/widget_test.dart`) — Boots `DaylogApp`, navigates Home, Journal, History, Analytics, Settings, and About, saves an entry, and verifies live state persistence.

---

## Community & Project Policies

- **[CONTRIBUTING.md](CONTRIBUTING.md)** — Architecture guidelines, database migration workflow, and PR checklist.
- **[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)** — Community standards (Contributor Covenant v2.1).
- **[SECURITY.md](SECURITY.md)** — Privacy model and responsible disclosure instructions.
- **[CHANGELOG.md](CHANGELOG.md)** — Release history and version notes.
- **[LICENSE](LICENSE)** — MIT License.

---

<div align="center">

Made with care by **Denis Varga** · **[denisvarga.eu](https://denisvarga.eu)**

</div>

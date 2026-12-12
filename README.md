<div align="center">

<img src="assets/branding/daylog_icon.svg" alt="Daylog App Icon" width="112" height="112" />

# Daylog

### A calm, offline-first daily health & lifestyle journal for Android.

Built with **Flutter**, **Material 3 Expressive**, **Riverpod**, and **SQLite (Drift)** — zero accounts, zero cloud lock-in, zero tracking.

<p>
  <a href="https://github.com/DenisVargaeu/daylog/releases"><img src="https://img.shields.io/badge/Version-1.7.0-2B6A58?style=for-the-badge&logo=github&logoColor=white" alt="Version 1.7.0" /></a>
  <a href="https://denisvargaeu.github.io/daylog/"><img src="https://img.shields.io/badge/Website-Docs%20%26%20Gallery-2B6A58?style=for-the-badge&logo=githubpages&logoColor=white" alt="Daylog Website" /></a>
  <img src="https://img.shields.io/badge/Platform-Android%20(API%2024%E2%80%9335)-2B6A58?style=for-the-badge&logo=android&logoColor=white" alt="Android API 24-35" />
  <img src="https://img.shields.io/badge/Flutter-Material%203%20Expressive-357F6A?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter Material 3 Expressive" />
  <img src="https://img.shields.io/badge/Storage-Offline%20SQLite%20(Drift)-215546?style=for-the-badge&logo=sqlite&logoColor=white" alt="Offline SQLite via Drift" />
  <a href="https://gitlab.com/fdroid/fdroiddata/-/merge_requests/61763"><img src="https://img.shields.io/badge/F--Droid-Pending%20Review%20(MR%20!61763)-1976D2?style=for-the-badge&logo=f-droid&logoColor=white" alt="F-Droid Pending Review" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-5EB89C?style=for-the-badge" alt="MIT License" /></a>
</p>

<p>
  <a href="#screenshots">Screenshots</a> •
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

## Screenshots

<div align="center">
<table>
  <tr>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124352.png" alt="Home overview with quick-log buttons and 2x2 bento grid" width="230" /><br />
      <strong>Home Overview</strong>
    </td>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124405.png" alt="Daily Journal with focused category tabs and semantic colors" width="230" /><br />
      <strong>Daily Journal</strong>
    </td>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124418.png" alt="Activity Ideas suggesting approximate movement options" width="230" /><br />
      <strong>Activity Ideas</strong>
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124430.png" alt="History calendar with monthly highlights and daily energy estimate" width="230" /><br />
      <strong>History & Calendar</strong>
    </td>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124441.png" alt="Analytics overview with color-coded tiles and category filters" width="230" /><br />
      <strong>Analytics</strong>
    </td>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124500.png" alt="Settings with Monet dynamic color, units, and offline managers" width="230" /><br />
      <strong>Settings</strong>
    </td>
  </tr>
</table>
</div>

<details>
<summary><strong>More screenshots (Day Report, Search, Charts, Habits & About)</strong></summary>
<br />
<div align="center">
<table>
  <tr>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124437.png" alt="Day detail report with food logs, activities, and non-medical disclaimer" width="230" /><br />
      <strong>Day Report Detail</strong>
    </td>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124434.png" alt="Searchable chronological All Entries list" width="230" /><br />
      <strong>All Entries & Search</strong>
    </td>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124448.png" alt="Physical activity bar chart and energy estimates summary" width="230" /><br />
      <strong>Activity & Energy Charts</strong>
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124452.png" alt="Mood overview trend and frequency distribution" width="230" /><br />
      <strong>Mood Overview</strong>
    </td>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124455.png" alt="Neutral weight log and teal habit consistency" width="230" /><br />
      <strong>Weight & Habits</strong>
    </td>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124503.png" alt="About Daylog screen with version diagnostics" width="230" /><br />
      <strong>About Daylog</strong>
    </td>
  </tr>
</table>
</div>
</details>

---

## Download

- **Website & Docs:** [denisvargaeu.github.io/daylog](https://denisvargaeu.github.io/daylog/) (Home, 12-screen Gallery, full Documentation, and Releases).
- **GitHub Releases (Latest — [`v1.7.0`](https://github.com/DenisVargaeu/daylog/releases/tag/v1.7.0)):** Signed release APKs and SHA-256 verification checksums are published on [GitHub Releases](https://github.com/DenisVargaeu/daylog/releases).
  - Direct APK: [`daylog-v1.7.0-android.apk`](https://github.com/DenisVargaeu/daylog/releases/download/v1.7.0/daylog-v1.7.0-android.apk)
  - APK SHA-256: `99639351b4f62446f06e545ea67302360ceb8cf0f5a6721c856f9452a1712b19`
  - Signing Certificate SHA-256: `0a6257a0a0381b150e848353bdc3fd534c636304036d190bad98fe3737d9f1db`
- **F-Droid:** Currently **pending maintainer review** in [`fdroid/fdroiddata!61763`](https://gitlab.com/fdroid/fdroiddata/-/merge_requests/61763) (official F-Droid CI pipeline passed). Major releases are submitted to F-Droid, while all updates are published directly on GitHub Releases.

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
- **Expressive Daily Header** with today's formatted date pill, context-aware greeting, and quick Daylog emblem access.
- **Today's Journal Hero** featuring a Material 3 Expressive wavy progress indicator summarizing how many sections you've logged today.
- **One-Tap Quick Logging** right from Home: **`+250 ml` / `+8 fl oz`**, **`+ Food`**, and **`+ Activity`** save directly to SQLite without extra navigation.
- **2×2 Today Bento Grid** displaying Mood, Sleep, Hydration, and Energy estimates at a glance.
- **Interactive 7-Day Rhythm Strip** showing logged days as tactile rounded pills (tap any day to jump directly into its entry), paired with 7-day sleep & activity averages.
- **Historical Highlights & Recent Entries** with mood pills and compact icon metrics surfaced strictly from real local entries.

### 2. Daily Journal
- **Flexible Date Navigation** with tonal prev/next stepping, native Material date picker, and wavy completion progress.
- **Focused Category Tabs** (`All`, `Check-in`, `Food`, `Activity`, `Habits & Notes`) plus a live horizontal summary strip so you can jump straight to logging a snack or workout with zero scrolling.
- **Optional, Validated Fields**:
  - **Mood** — 5-point neutral scale (`Very low`, `Low`, `Steady`, `Good`, `Great`) with spring tactile feedback.
  - **Sleep** — 15-minute stepped duration slider/controls (`1m`–`24h`) + optional 5-point subjective sleep quality (`Restless` to `Restorative`).
  - **Hydration** — Quick-add presets (`+250/500/750 ml` or `+8/16 fl oz`) plus validated custom entry.
  - **Food & Snacks (Offline Catalog)** — Pick from 24 pre-seeded everyday foods & snacks or create your own custom items (name, serving size, category, approx. kcal), choose servings (`0.5×`, `1×`, `1.5×`, `2×`, `3×`, or custom), and track approximate daily intake.
  - **Physical Activity & Burn Estimates** — Log zero, one, or multiple sessions per day across 10 activity types (`Walk`, `Run`, `Cycling`, `Strength`, `Yoga`, `Swimming`, `Mobility`, `Hike`, `Sport`, `Other`) with automatic rough calorie burn estimates based on type, duration, and optional effort level (`Light`, `Moderate`, `Vigorous`), plus optional custom kcal override and notes.
  - **Daily Energy Estimate** — Neutral 3-tile overview (**Intake**, **Burned**, **Est. net**) displayed whenever food or activity is logged, paired everywhere with a clear **non-medical disclaimer** reminding users that calorie figures are rough estimates only and are never exact.
  - **Daily Habits** — Toggle starter or custom habits, and add new habits inline without leaving the journal.
  - **Body Measurements (Optional & Collapsible)** — Neutral weight and occasional height fields (with subtle last-recorded height context), stored canonically in metric and displayed in your chosen units.
  - **Personal Notes** — Distraction-free freeform daily reflection.
- **Live Sync** — External quick updates (such as logging water, food, or activity from Home) automatically sync into the editor without overwriting unsaved typing.

### 3. Activity Ideas (Optional Tab)
- **Smart Movement Suggestions** — Based on today's logged food & snacks, automatically subtracting physical activities you already logged today.
- **Sport, Effort & Duration** — Displays achievable rough movement equivalents across Walk, Cycling, Run, Swimming, Strength, Sport, Hike, Yoga, and Mobility with effort filters (`Recommended pace`, `Light`, `Moderate`, `Vigorous`) and **one-tap `Log`**.
- **Configurable Modes in Settings** — Choose **Balance** (`~0` net), **Extra active** (`-100`, `-200`, or `-300 kcal` margin), or **Off** (hides the `Ideas` tab completely).

### 4. History
- **Expressive Monthly Calendar** with animated squircle day selection, tonal highlights, and mood-accented markers.
- **Structured Day Detail Report** displaying recorded metrics, Daily Energy Estimate card, structured Food & Snacks and Physical Activity rows with right-aligned `~kcal`, completed habits (including archived habits so history never breaks), and personal notes with direct **Edit** and **Delete** actions.
- **Searchable All-Entries View** grouped chronologically by month — search across notes, moods, foods, activities, and dates.

### 5. Analytics
- **Four Time Ranges**: **Week (7D)**, **Month (30D)**, **90D**, and **Year (12-Month Overview)** with backward/forward period navigation.
- **2×2 Tonal Bento Overview & Category Filter Chips** (`All`, `Sleep`, `Activity & Energy`, `Mood`, `Habits & Body`) for fast, focused exploration.
- **Interactive `fl_chart` Visualizations** with touch tooltips and strict missing-data handling:
  - **Sleep Duration & Quality** line chart with min/avg/max range and true missing-day breaks.
  - **Physical Activity** bar chart showing active days only, plus activity-type time breakdown.
  - **Energy Estimates (Approx.)** grouped bar chart comparing rough food intake vs. activity burn (leaving unrecorded days blank, with clear non-medical disclaimer).
  - **Mood Trend & Distribution** timeline paired with proportional tonal frequency bars.
  - **Hydration Trend** respecting `ml / L` and `fl oz` preferences.
  - **Habit Consistency** completion rates with Material 3 Expressive wavy progress bars.
  - **Weight Log** neutral measurement chart (shown only when weight records exist in the selected range).

### 6. Settings, Units & Portability
- **Branded App Status Card** showing current version, total entries, and local database size.
- **First-Time Setup Guide & Multi-Language Support (`EN` / `SK` / `DE`)** — 4-step Material 3 Expressive onboarding wizard on first launch (with one-tap Skip and anytime replay from Settings) starting with live language selection (**English** default, **Slovenčina**, **Deutsch**), plus theme, Monet Dynamic Color, units, Activity Ideas mode, and starter/custom habits.
- **Appearance & Language** — Live language switcher (**English**, **Slovenčina**, **Deutsch**), System/Light/Dark themes, and **Android Monet Dynamic Color** toggle.
- **Units** — Instant unit conversion across the entire app (`kg`/`lb`, `cm`/`ft & in`, `ml / L`/`fl oz`).
- **Journal Managers** — Manage **Daily Habits** and the offline **Food & Snack Database** (add custom items, edit approx. kcal/servings, archive/restore without altering past entries).
- **Full Backup & Restore** — Versioned **JSON export/import** (`schemaVersion: 2`, backward-compatible with v1; Merge or Replace) + atomic **SQLite `.sqlite` backup/restore**.
- **Privacy & About Screens** — Transparent local-storage overview, database stats, open-source licenses, and creator info.

> **Disclaimer:** Daylog is a neutral personal journal and is **not** a medical or nutritional advice tool. All calorie intake and exercise burn numbers are rough estimates only and are never exact.

<details>
<summary><strong>Full Input Validation & Canonical Storage Rules</strong></summary>

| Field | Stored Unit | Valid Range | Required? |
| --- | --- | --- | --- |
| Date | `YYYY-MM-DD` (local calendar day) | Any valid calendar date up to today | Yes (auto-filled) |
| Mood | `INTEGER` (`1..5`) | `1` – `5` | Optional |
| Sleep Duration | `INTEGER` (minutes) | `1` – `1440` min (`24h`) | Optional |
| Sleep Quality | `INTEGER` (`1..5`) | `1` – `5` | Optional |
| Hydration | `INTEGER` (milliliters) | `0` – `15000` ml | Optional |
| Food Catalog Item | `INTEGER` (approx. kcal/serving) | `0` – `5000` kcal | Optional (customizable) |
| Food Log Entry | `REAL` servings (`0.1`–`50`) | `0` – `50000` total kcal | Optional (0..N) |
| Activity Session | `INTEGER` (minutes + est. kcal) | `1` – `1440` min · `0` – `10000` kcal | Optional (0..N) |
| Weight | `REAL` (kilograms) | `10.0` – `500.0` kg | Optional |
| Height | `REAL` (centimeters) | `50.0` – `280.0` cm | Optional |
| Personal Notes | `TEXT` | Up to `5000` characters | Optional |

</details>

---

## Design System

Daylog implements **Material 3 Expressive** principles inspired by modern Android 16:

- **Dynamic Color (Android Monet)**: Automatically derives light and dark `ColorScheme`s from the user's wallpaper on Android 12+, with a calm botanical sage (`#2B6A58`) fallback palette when disabled or unavailable.
- **Branded Startup Loading & Organic Motion**: Features an animated Material 3 Expressive launch screen (`DaylogLaunchOverlay`), morphing scalloped loading indicators (`ExpressiveLoadingIndicator`), wavy progress bars (`ExpressiveWavyProgress`), and spring press feedback (`ExpressiveTapScale`) with subtle haptics.
- **Adaptive & Themed Launcher Icon**: Includes Android adaptive vector foreground/background layers, Android 13+ Material You `<monochrome>` themed icon support, and high-DPI PNG mipmaps (`mdpi` through `xxxhdpi`).
- **Tonal Layering & Semantic Category Colors**: Uses Android 16 grouped-surface geometry (`22dp` outer radii, `6dp` inner radii), consistent `ExpressiveIconBadge`s, and distinct harmonious light/dark category colors (`SectionColors`: Water blue, Sport green, Food warm orange, Sleep indigo, Mood amber, Habits teal, Body slate, Notes rose).
- **Tabular Typography**: Numeric metrics, durations, calorie estimates, calendar cells, and chart axes use `FontFeature.tabularFigures()` for crisp alignment.
- **Floating Pill Navigation & Responsive Rail**: Uses a floating rounded pill navigation dock on phones and automatically adapts to a branded `NavigationRail` with centered content (`840dp` max width) on tablets and foldables.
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
│   └── daylog_app.dart                # DynamicColorBuilder + ThemeMode + DaylogLaunchOverlay + GoRouter
├── core/
│   ├── database/                      # Drift schema v2, migrations, VACUUM INTO backup, epoch reload
│   ├── router/                        # GoRouter configuration & floating M3 Expressive AppShell
│   ├── theme/                         # AppTheme, AppTypography, AppShapes tokens
│   ├── utils/                         # DaylogDateUtils, UnitConverter, DaylogValidators
│   └── version/                       # Runtime semantic version metadata via package_info_plus
├── features/
│   ├── dashboard/                     # DashboardSummary, Home bento grid, 7-day rhythm & quick-log actions
│   ├── journal/                       # JournalRepository, focused Daily Journal, Food/Activity/Sleep pickers
│   ├── history/                       # ExpressiveCalendarGrid, RecordDetailPanel, HistoryScreen
│   ├── analytics/                     # Missing-data-safe AnalyticsCalculator, category filters & fl_chart widgets
│   └── settings/                      # Preferences, BackupService v2, Habits & Food Catalog managers, Privacy & About
└── shared/
    ├── models/                        # Immutable DailyRecord, ActivityItem, FoodCatalogItem, FoodLogItem, HabitDefinition
    └── widgets/                       # ExpressiveGroup, ExpressiveSurface, ExpressiveLoadingScreen, WavyProgress, DaylogLogo
```

---

## Database & Data Model

Local persistence is powered by **SQLite through Drift** (`schemaVersion = 2`, with automatic `v1 → v2` migration) with `PRAGMA foreign_keys = ON`, transactional writes, cascade deletes, and structured `MigrationStrategy` versioning.

```mermaid
erDiagram
    DAILY_ENTRIES ||--o{ ACTIVITY_LOGS : "has (CASCADE)"
    DAILY_ENTRIES ||--o{ FOOD_LOGS : "logs (CASCADE)"
    FOOD_ITEMS ||--o{ FOOD_LOGS : "referenced by (SET NULL)"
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
        int estimated_calories "nullable"
        string note "nullable"
    }

    FOOD_ITEMS {
        int id PK
        string name
        string category
        string serving_label
        int calories_per_serving
        bool is_custom
        bool is_archived
        datetime created_at
    }

    FOOD_LOGS {
        int id PK
        int entry_id FK
        int food_item_id FK "nullable"
        string food_name
        string serving_label
        real servings
        int calories_per_serving
        int total_calories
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

1. **Versioned JSON Export / Import** — Human-readable archive (`schemaVersion: 2`, fully backward-compatible with `v1` exports) validated before import, preserving habits, custom food items, food logs, and activity calorie estimates, with choice of **Merge** (keep untouched existing dates) or **Replace all**.
2. **Complete SQLite Snapshot (`.sqlite`)** — Created atomically using SQLite `VACUUM INTO` (flushing WAL journals cleanly) and validated on restore (SQLite magic header + Daylog table verification) before live database reload.

<details>
<summary><strong>Example JSON Export Format</strong></summary>

```json
{
  "app": "daylog",
  "schemaVersion": 2,
  "exportedAt": "2026-12-12T10:30:00.000Z",
  "habits": [
    { "name": "Morning stretch", "iconKey": "stretch", "isArchived": false },
    { "name": "Time outdoors", "iconKey": "walk", "isArchived": false }
  ],
  "foodItems": [
    {
      "name": "Dark chocolate",
      "category": "sweet",
      "servingLabel": "1 bar (40 g)",
      "caloriesPerServing": 220,
      "isCustom": false,
      "isArchived": false
    }
  ],
  "entries": [
    {
      "dateKey": "2026-12-12",
      "sleepMinutes": 465,
      "sleepQuality": 4,
      "hydrationMl": 2100,
      "moodScore": 4,
      "notes": "Quiet morning walk and focused afternoon.",
      "activities": [
        {
          "type": "walk",
          "durationMinutes": 35,
          "intensity": 2,
          "estimatedCalories": 140,
          "note": "Park loop"
        }
      ],
      "foodLogs": [
        {
          "foodName": "Dark chocolate",
          "servingLabel": "1 bar (40 g)",
          "servings": 1.0,
          "caloriesPerServing": 220,
          "totalCalories": 220
        }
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

Automated tests (`22` tests under `test/`) verify:

- **Unit Conversions & Validation** (`test/unit_converter_and_validators_test.dart`) — `kg`/`lb`, `cm`/`ft-in`, `ml`/`fl oz`, optional blank handling, range rejection, calendar grid layout.
- **SQLite CRUD & Backup Round-Trips** (`test/database_and_backup_test.dart`) — In-memory Drift SQLite starter habits & starter food catalog, custom food CRUD, entry/activity/food/habit persistence, energy net balance calculation, cascade deletes, validation errors, quick hydration increments, JSON `v2` export/import round-trips, and backward-compatible `v1` imports.
- **Missing-Data Analytics Integrity** (`test/analytics_calculator_test.dart`) — Guarantees unrecorded days stay `null` in buckets (including food intake & activity burn) and averages divide strictly by recorded days across weekly and yearly windows.
- **End-to-End Navigation & UI Flow** (`test/widget_test.dart`) — Boots `DaylogApp` (through the startup loading screen), navigates Home, Journal, History, Analytics, Settings, and About, saves an entry, and verifies live state persistence.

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

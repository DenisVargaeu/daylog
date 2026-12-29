<div align="center">

<a href="https://denisvargaeu.github.io/daylog/">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/branding/readme_hero_dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="assets/branding/readme_hero_light.svg" />
    <img src="assets/branding/readme_hero_light.svg" alt="Daylog — Calm, privacy-first daily health and lifestyle journal for Android" width="100%" />
  </picture>
</a>

<br /><br />

<p>
  <a href="https://github.com/DenisVargaeu/daylog/releases/download/v3.0.0/daylog-v3.0.0-arm64-v8a.apk"><img src="https://img.shields.io/badge/Download_APK-v3.0.0_Clarity-2B6A58?style=for-the-badge&logo=android&logoColor=white" alt="Download Daylog v3.0.0 Clarity APK" /></a>
  <a href="https://denisvargaeu.github.io/daylog/"><img src="https://img.shields.io/badge/Website-Docs_%26_Gallery-357F6A?style=for-the-badge&logo=githubpages&logoColor=white" alt="Daylog Website" /></a>
  <a href="https://github.com/DenisVargaeu/daylog/releases"><img src="https://img.shields.io/badge/Releases-GitHub_%2B_Obtainium-215546?style=for-the-badge&logo=github&logoColor=white" alt="GitHub Releases" /></a>
  <a href="PRIVACY_POLICY.txt"><img src="https://img.shields.io/badge/Internet_Permission-Zero-0D4E73?style=for-the-badge&logo=shield&logoColor=white" alt="Zero Internet Permission" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-5EB89C?style=for-the-badge" alt="MIT License" /></a>
</p>

<p>
  <a href="#download">Download</a> ·
  <a href="#screenshots">Screenshots</a> ·
  <a href="#android-home-screen-widgets">4 Widgets</a> ·
  <a href="#material-3-expressive--theme-studio">Themes</a> ·
  <a href="#what-you-can-track">Features</a> ·
  <a href="#privacy--neutral-philosophy">Privacy</a> ·
  <a href="#architecture--build-from-source">Developers</a>
</p>

</div>

---

## Why Daylog?

Most health apps turn everyday life into a noisy leaderboard — demanding accounts, subscriptions, cloud uploads, and guilt-inducing calorie pressure while breaking charts by turning unlogged days into `0`. **Daylog is built to be the calm opposite.**

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>100% Offline &amp; Zero Cloud</h3>
      No accounts, no ads, no analytics, and strictly <strong>zero <code>INTERNET</code> permission</strong>. Android OS cloud Auto Backup is explicitly disabled (<code>allowBackup="false"</code>) so your SQLite journal never leaves your phone.
    </td>
    <td width="50%" valign="top">
      <h3>Neutral Health Philosophy</h3>
      Every field is optional. Zero body-shaming, zero BMI verdicts, zero diet pressure, and honest charts that render real gaps for unlogged days instead of faking zeroes.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>Native Android 16 Craft</h3>
      Designed around <strong>Material 3 Expressive</strong> geometry, wavy progress bars, floating pill navigation, <strong>6 custom color themes + AMOLED Pure Black</strong>, Monet wallpaper colors, and <strong>4 native home screen widgets</strong>.
    </td>
    <td width="50%" valign="top">
      <h3>Private &amp; Portable</h3>
      Lock Daylog locally with a salted SHA-256 <strong>4-digit PIN + Fingerprint/Face unlock</strong>, switch live between <strong>English, Slovenčina, and Deutsch</strong>, and export anytime as <strong>JSON</strong> or raw <strong><code>.sqlite</code></strong>.
    </td>
  </tr>
</table>

---

## Download

> [!TIP]
> **Automatic Android Updates:** Add `https://github.com/DenisVargaeu/daylog` to **[Obtainium](https://github.com/ImranR98/Obtainium)** to receive signed GitHub Releases automatically without any app store.

| Detail | Value |
| --- | --- |
| **Latest Release** | [**`v3.0.0` — "Clarity"** (`versionCode 38` / split `2038`)](https://github.com/DenisVargaeu/daylog/releases/tag/v3.0.0) |
| **Direct Signed APK** | [`daylog-v3.0.0-arm64-v8a.apk`](https://github.com/DenisVargaeu/daylog/releases/download/v3.0.0/daylog-v3.0.0-arm64-v8a.apk) *(25.0 MB · `armeabi-v7a`, `x86_64` & [Universal `71.2 MB`](https://github.com/DenisVargaeu/daylog/releases/download/v3.0.0/daylog-v3.0.0-universal.apk) on GitHub Releases)* |
| **APK SHA-256 (`arm64-v8a`)** | `d06365de591f36f8217504cd0b5a07eb83f881f4506860059b3fe3d91a516c67` |
| **APK SHA-256 (`universal`)** | `e653540c03e23d7760905133182bcf46a69b81e1f560512691dd017274d725e0` |
| **Signing Cert SHA-256** | `0a6257a0a0381b150e848353bdc3fd534c636304036d190bad98fe3737d9f1db` |
| **Website & Full Docs** | [denisvargaeu.github.io/daylog](https://denisvargaeu.github.io/daylog/) |
| **Distribution** | Signed **GitHub Releases**, **Obtainium**, and open-source self-builds *(not on F-Droid or Google Play)* |

All releases from `v1.0.1` onward share the same release signing certificate and monotonic `versionCode`, so newer APKs install cleanly over older versions without losing local data.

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
      <strong>History &amp; Calendar</strong>
    </td>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124441.png" alt="Analytics overview with color-coded tiles and category filters" width="230" /><br />
      <strong>Analytics</strong>
    </td>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124500.png" alt="Settings with Theme Studio, units, widgets, and offline backups" width="230" /><br />
      <strong>Settings</strong>
    </td>
  </tr>
</table>
</div>

<details>
<summary><strong>Explore 6 more screens (Day Report, Search, Charts, Mood, Weight &amp; About)</strong></summary>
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
      <strong>All Entries &amp; Search</strong>
    </td>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124448.png" alt="Physical activity bar chart and energy estimates summary" width="230" /><br />
      <strong>Activity &amp; Energy Charts</strong>
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124452.png" alt="Mood overview trend and frequency distribution" width="230" /><br />
      <strong>Mood Overview</strong>
    </td>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124455.png" alt="Neutral weight log and teal habit consistency" width="230" /><br />
      <strong>Weight &amp; Habits</strong>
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

## Android Home Screen Widgets

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/branding/readme_widgets_dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="assets/branding/readme_widgets_light.svg" />
    <img src="assets/branding/readme_widgets_light.svg" alt="Daylog 4 Native Android Material 3 Home Screen Widgets" width="100%" />
  </picture>
</div>

<br />

Pin any of Daylog's **4 native Kotlin Material 3 widgets** directly from **Settings → Home screen widget** (Android 8+) or your launcher's widget picker. Every widget adapts to **Android 12+ Material You wallpaper colors**, resets cleanly after midnight, stays cross-synced in real time, and respects **App Lock privacy masking (`•••`)**.

| Widget | Size | What It Does Offline |
| --- | :---: | --- |
| **Today Overview** | `4×2` | Live Water, Mood, Activity, and Habits summary + instant `+250 ml` (`+8 fl oz`) tap & `Log today` shortcut. |
| **Quick Hydration** | `2×2` | Big daily water total with two instant offline tap buttons: **`+250 ml`** and **`+500 ml`** (`+8` / `+16 fl oz`). |
| **Quick Mood** | `4×1` | 5 tactile neutral mood buttons right on your launcher — log mood in 1 tap even while Daylog is closed. |
| **Energy & Habits** | `4×2` | At-a-glance rough food intake, activity burn, and habit progress + 1-tap **Ideas** (`/ideas`) and **Log today** pills. |

---

## Material 3 Expressive & Theme Studio

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/branding/readme_themes_dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="assets/branding/readme_themes_light.svg" />
    <img src="assets/branding/readme_themes_light.svg" alt="Daylog Material 3 Theme Studio with 6 handcrafted color palettes and AMOLED Pure Black" width="100%" />
  </picture>
</div>

<br />

- **6 Handcrafted Color Palettes**: Switch live between **Forest**, **Ocean**, **Clay (Terracotta)**, **Indigo**, **Sage**, and **Amber** from Settings, the 4-step Setup Guide, or the 1-tap **Quick Theme Sheet** right in the Home header.
- **Android Monet Dynamic Color**: Automatically harmonizes with your wallpaper on Android 12+.
- **AMOLED Pure Black Dark Mode**: Optional true `#000000` OLED dark surface with crisp tonal card separation.
- **Organic Expressive Motion**: Branded startup launch overlay, morphing scalloped loading indicators, wavy progress bars (`ExpressiveWavyProgress`), Android 16 grouped-card geometry (`22dp` outer / `6dp` inner radii), floating pill dock (adapting to a `NavigationRail` on tablets), tabular numbers, and edge-to-edge predictive back.
- **Distinct Semantic Category Colors (`SectionColors`)**:

| Water | Activity | Food & Snacks | Sleep | Mood | Habits | Body | Notes |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| Ocean Blue | Emerald Green | Terracotta | Calm Indigo | Warm Amber | Crisp Teal | Neutral Slate | Soft Rose |

---

## What You Can Track

<table>
  <tr>
    <td width="50%" valign="top">
      <strong>Home &amp; 1-Tap Quick Actions</strong><br />
      Greeting header, wavy daily progress hero, <strong>1-tap Water / Food / Activity / Mood logging</strong>, 2×2 today bento grid, interactive 7-day rhythm strip, and recent entries.
    </td>
    <td width="50%" valign="top">
      <strong>Focused Daily Journal</strong><br />
      Category focus chips (<code>All</code>, <code>Check-in</code>, <code>Food</code>, <code>Activity</code>, <code>Habits &amp; Notes</code>), unsaved-change protection when switching dates, and live sync from quick actions.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong>Offline Food &amp; Snack Database</strong><br />
      24 pre-seeded everyday foods &amp; snacks + unlimited custom items, quick serving multipliers (<code>0.5×</code>–<code>3×</code>), and neutral daily energy summaries.
    </td>
    <td width="50%" valign="top">
      <strong>Activities, MET Scaling &amp; Ideas</strong><br />
      10 activity types with optional weight-adjusted rough MET burn estimates, plus an optional <strong>Activity Ideas</strong> tab (<code>Balance</code>, <code>Extra active</code>, or <code>Off</code>).
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong>History &amp; Honest Analytics</strong><br />
      Monthly calendar, full-text local search across notes/foods/activities, and <code>7D / 30D / 90D / Year</code> interactive <code>fl_chart</code> graphs that never zero-fill missing days.
    </td>
    <td width="50%" valign="top">
      <strong>Security, Languages &amp; Portability</strong><br />
      4-digit salted SHA-256 PIN + Fingerprint/Face unlock, live <strong>English / Slovenčina / Deutsch</strong> switching, instant unit conversion (<code>kg/lb</code>, <code>cm/ft-in</code>, <code>ml/fl oz</code>), JSON v2 &amp; atomic <code>.sqlite</code> backups.
    </td>
  </tr>
</table>

> [!NOTE]
> **Non-Medical Disclaimer:** Daylog is a calm personal lifestyle journal and is **not** a medical or nutritional advice tool. All calorie intake and exercise burn numbers are rough personal estimates only and are never exact.

---

## Privacy & Neutral Philosophy

| Principle | What Daylog Does | What Daylog Never Does |
| --- | --- | --- |
| **Strict Zero-Network** | Declares zero `INTERNET` permission and disables OS cloud backup (`allowBackup="false"`). | Never connects to servers, clouds, ad networks, or analytics SDKs. |
| **Local Security** | Hashes optional 4-digit PINs with a random 16-byte salt + SHA-256; delegates biometrics to Android `BiometricPrompt`. | Never stores plaintext PINs or accesses raw biometric data. |
| **Neutral Tone** | Keeps every metric optional with calm, factual copy and non-medical disclaimers. | Never shows body-shaming labels, BMI verdicts, or diet restriction advice. |
| **Honest Data** | Leaves unrecorded days blank (`nullSpot`) and calculates averages strictly over logged days. | Never fabricates missing entries or treats unlogged days as `0`. |

Read the full plain-English [PRIVACY_POLICY.txt](PRIVACY_POLICY.txt).

---

## Architecture & Build From Source

Daylog uses a clean, feature-first Flutter + native Android architecture with **100% FOSS dependencies** and **SQLite `3.52.0` compiled directly from C source** (`third_party/sqlite3/sqlite3.c`) via Android NDK — zero prebuilt native SQLite binaries and zero Play Services.

```mermaid
flowchart LR
    Widgets["4 Native Android Widgets<br/>(Kotlin RemoteViews + SharedPrefs)"]
    UI["Material 3 Expressive UI<br/>(Home · Journal · Ideas · History · Analytics · Settings)"]
    State["Riverpod + GoRouter<br/>(AppLockGate · HomeWidgetSyncGate · EN/SK/DE)"]
    Data["Repositories & Services<br/>(Journal · Preferences · Backup v2 · AppLock)"]
    Storage["Local Storage<br/>(Drift SQLite 3.52.0 from C source)"]

    Widgets <-->|MethodChannel| State
    State <--> UI
    State --> Data
    Data <--> Storage
```

<details>
<summary><strong>Project Structure, SQLite Schema &amp; Input Validation Rules</strong></summary>

```text
lib/
├── main.dart                     # Edge-to-edge init & ProviderScope bootstrap
├── app/daylog_app.dart           # DynamicColorBuilder, Custom Themes, AMOLED, AppLockGate, WidgetSyncGate
├── core/
│   ├── database/                 # Drift schema v2, migrations, VACUUM INTO backup, epoch reload
│   ├── l10n/                     # Offline EN / SK / DE dictionaries & localization engine
│   ├── router/                   # GoRouter & floating Material 3 Expressive AppShell
│   ├── theme/                    # AppTheme, AppTypography, AppShapes, SectionColors
│   ├── utils/                    # DaylogDateUtils, UnitConverter, DaylogValidators
│   └── version/                  # Runtime semantic version metadata
├── features/
│   ├── dashboard/                # Home overview, 1-tap quick actions & mood check-in
│   ├── onboarding/               # 4-step First-Time Setup Guide (Language, Theme, Ideas, Habits)
│   ├── journal/                  # Daily Journal editor, unsaved-change guard, Food & Activity sheets
│   ├── suggestions/              # Activity Ideas engine & weight-adjusted MET scaling
│   ├── history/                  # Monthly calendar, day detail report & local full-text search
│   ├── analytics/                # Missing-data-safe AnalyticsCalculator & fl_chart visualizations
│   ├── security/                 # Salted SHA-256 PIN & Biometric App Lock
│   ├── widget/                   # Native Android 4-widget MethodChannel sync bridge
│   └── settings/                 # Theme Studio, Quick-Jump Settings, JSON/SQLite Backup & About
└── shared/
    ├── models/                   # Immutable domain models & UserPreferences
    └── widgets/                  # ExpressiveGroup, ExpressiveSurface, WavyProgress, DaylogLogo

android/app/src/main/kotlin/com/daylog/daylog/
├── MainActivity.kt               # FlutterFragmentActivity + MethodChannel widget bridge
├── DaylogHomeWidgetStore.kt      # Unified offline store & pending water/mood queues
├── DaylogHomeWidgetProvider.kt   # 4×2 Today Summary widget + pin helper
├── DaylogWaterWidgetProvider.kt  # 2×2 Quick Hydration widget (+250/+500 ml)
├── DaylogMoodWidgetProvider.kt   # 4×1 Quick Mood 1-tap widget
└── DaylogEnergyWidgetProvider.kt # 4×2 Energy & Habits widget

third_party/sqlite3/              # Unmodified Public Domain SQLite 3.52.0 C amalgamation
```

**Canonical SQLite Storage (`schemaVersion = 2`, `PRAGMA foreign_keys = ON`):**

| Field | Stored Unit | Valid Range | Required? |
| --- | --- | --- | --- |
| Date | `YYYY-MM-DD` (local day) | Any valid date up to today | Yes (auto-filled) |
| Mood | `INTEGER` (`1..5`) | `1` – `5` | Optional |
| Sleep Duration / Quality | `INTEGER` min / `1..5` | `1` – `1440` min · `1` – `5` | Optional |
| Hydration | `INTEGER` (ml) | `0` – `15000` ml | Optional |
| Food Catalog / Log | `INTEGER` kcal / `REAL` servings | `0`–`5000` kcal/serv · `0.1`–`50`× | Optional (0..N) |
| Activity Session | `INTEGER` min + est. kcal | `1`–`1440` min · `0`–`10000` kcal | Optional (0..N) |
| Weight / Height | `REAL` kg / cm | `10`–`500` kg · `50`–`280` cm | Optional |
| Personal Notes | `TEXT` | Up to `5000` characters | Optional |

</details>

<details>
<summary><strong>Build From Source &amp; Automated Testing (50 Tests)</strong></summary>

### Prerequisites
- **Flutter `3.47.7`** / **Dart `3.13.5`** (pinned in CI)
- **Android SDK** (`compileSdk 36`, `targetSdk 35`, `minSdk 24`), **Android NDK `28.2.13676358`**, **JDK 21**
- **Gradle `9.1.0` Wrapper** (`AGP 9.0.1`, `Kotlin 2.3.20`) committed under `android/`

### Build & Validation Commands

```bash
# Install dependencies
flutter pub get

# Check formatting & static analysis (0 issues)
dart format --output=none --set-exit-if-changed .
flutter analyze

# Run all 50 unit, database, backup, localization, lock, theme, widget & E2E tests
flutter test

# Build release APK (compiles SQLite 3.52.0 from third_party/sqlite3/sqlite3.c)
flutter build apk --release
```

*(When modifying Drift tables, run `dart run build_runner build --force-jit --build-filter="lib/core/database/**" --delete-conflicting-outputs`. For local release signing, create a gitignored `android/key.properties` with `storePassword`, `keyPassword`, `keyAlias`, and `storeFile`.)*

### Test Suite Coverage (`110` passing tests under `test/`)
- `test/unit_converter_and_validators_test.dart` — Unit conversions, input range validation & calendar grids
- `test/database_and_backup_test.dart` & `test/backup_and_bugfixes_test.dart` — SQLite CRUD, JSON v1/v2/v3 round-trips, atomic backup validation, `setMood`
- `test/book_reading_tracker_test.dart` — Book CRUD, daily page logging, reading progress deltas, missing-day gaps & JSON v3 round-trip
- `test/journal_sliders_test.dart` — Wavy sliders for hydration/weight/height, previous-day measurement defaults & exact-value dialog lifecycle
- `test/analytics_calculator_test.dart` — Missing-data guarantees across weekly & yearly buckets
- `test/activity_suggestion_engine_test.dart` — Activity Ideas & weight-adjusted MET scaling
- `test/app_lock_test.dart` — Salted SHA-256 PIN hashing, constant-time verification & lifecycle auto-lock
- `test/custom_themes_test.dart` — All 6 Material 3 palettes, AMOLED `#000000` dark surfaces, swatch rendering & persistence
- `test/home_widget_test.dart` — 4-widget snapshot formatting, privacy masking & `MethodChannel` sync
- `test/localization_test.dart` — 100% key parity across `EN`, `SK`, and `DE`
- `test/widget_test.dart` — Full E2E navigation, Setup Guide, live language switching & PIN lock screen

</details>

---

## Community & License

- **[CHANGELOG.md](CHANGELOG.md)** — Full version history from `v1.0.0` to `v3.0.0`
- **[PRIVACY_POLICY.txt](PRIVACY_POLICY.txt)** — Plain-English zero-collection privacy policy
- **[CONTRIBUTING.md](CONTRIBUTING.md)** — Architecture guidelines and PR workflow
- **[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)** — Contributor Covenant v2.1
- **[SECURITY.md](SECURITY.md)** — Local security model, APK verification & vulnerability disclosure
- **[LICENSE](LICENSE)** — MIT License (`Copyright (c) 2026 Denis Varga`)
- **[THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md)** — Public Domain SQLite `3.52.0` & open-source dependency attributions

---

<div align="center">

Built with calm craft by **Denis Varga** · **[denisvarga.eu](https://denisvarga.eu)**

</div>

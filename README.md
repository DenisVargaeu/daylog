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
  <a href="https://github.com/DenisVargaeu/daylog/releases/download/v3.6.0/daylog-v3.6.0-arm64-v8a.apk"><img src="https://img.shields.io/badge/Download_APK-v3.6.0-2B6A58?style=for-the-badge&logo=android&logoColor=white" alt="Download Daylog v3.6.0 APK" /></a>
  <a href="https://denisvargaeu.github.io/daylog/docs.html"><img src="https://img.shields.io/badge/Docs-5_Multi--Page_Guides-357F6A?style=for-the-badge&logo=readthedocs&logoColor=white" alt="Daylog Multi-Page Documentation" /></a>
  <a href="https://github.com/DenisVargaeu/daylog-modules"><img src="https://img.shields.io/badge/Modules_.dlmod-Official_Repo-1D6F5B?style=for-the-badge&logo=github&logoColor=white" alt="Daylog Official .dlmod Modules Repository" /></a>
  <a href="https://github.com/DenisVargaeu/daylog/releases"><img src="https://img.shields.io/badge/Releases-GitHub_%2B_Obtainium-215546?style=for-the-badge&logo=github&logoColor=white" alt="GitHub Releases" /></a>
  <a href="PRIVACY_POLICY.txt"><img src="https://img.shields.io/badge/Internet_Permission-Zero-0D4E73?style=for-the-badge&logo=shield&logoColor=white" alt="Zero Internet Permission" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-5EB89C?style=for-the-badge&logoColor=white" alt="MIT License" /></a>
</p>

<p>
  <a href="#download">Download</a> ·
  <a href="#offline-smart-log-new-in-v300">Smart Log</a> ·
  <a href="#what-you-can-track">Features</a> ·
  <a href="#android-widgets--quick-settings-tiles">Widgets &amp; Tiles</a> ·
  <a href="#screenshots">Screenshots</a> ·
  <a href="#material-3-expressive-theme-studio--daylogmotion">Themes</a> ·
  <a href="#privacy--neutral-philosophy">Privacy</a> ·
  <a href="#architecture--build-from-source">Developers</a>
</p>

</div>

---

## Why Daylog?

Most health apps turn everyday life into a noisy leaderboard — demanding accounts, subscriptions, cloud uploads, and guilt-inducing calorie pressure while distorting charts by turning unlogged days into `0`. **Daylog 3.6 is built to be the calm, 100% offline opposite.**

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>100% Offline &amp; Zero Cloud</h3>
      No accounts, no ads, no analytics, and strictly <strong>zero <code>INTERNET</code> permission</strong>. Android OS cloud Auto Backup is explicitly disabled (<code>allowBackup="false"</code>) so your SQLite v9 journal never leaves your phone.
    </td>
    <td width="50%" valign="top">
      <h3>15/15 Smart Log &amp; Pulse Check (Camera + BLE)</h3>
      Log all 15 tracking domains in one natural sentence (<strong>SK / EN / DE</strong>) locally in <code>&lt; 2 ms</code> — or measure resting BPM offline via rear camera PPG or standard <strong>Bluetooth LE watches</strong> (Huawei Watch, Garmin, Polar).
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>Native Android 16 Craft</h3>
      Built with <strong>Material 3 Expressive</strong> geometry, <strong>DaylogMotion</strong> spring animations, <strong>8 custom themes + AMOLED Pure Black</strong>, Monet wallpaper colors, <strong>4 Home Widgets</strong>, and <strong>5 Control Center Quick Tiles</strong>.
    </td>
    <td width="50%" valign="top">
      <h3>Private, Encrypted &amp; Portable</h3>
      Lock Daylog with a <strong>PBKDF2-HMAC-SHA256</strong> (100k iterations) <strong>4- or 6-digit PIN + Biometric</strong> UI lock, export password-protected <strong>Encrypted <code>.dlbak</code> Backups</strong> (AES-256-CTR + PBKDF2 200k + HMAC-SHA256), switch live between <strong>English, Slovenčina, and Deutsch</strong>, or export open <strong>JSON v9</strong> / raw <strong><code>.sqlite</code></strong>.
    </td>
  </tr>
</table>

---

## Download

> [!TIP]
> **Automatic Android Updates:** Add `https://github.com/DenisVargaeu/daylog` to **[Obtainium](https://github.com/ImranR98/Obtainium)** to receive signed GitHub Releases automatically without any app store.

| Detail | Value |
| --- | --- |
| **Latest Release** | [**`v3.6.0`** (`versionCode 48` / split `2048`)](https://github.com/DenisVargaeu/daylog/releases/tag/v3.6.0) |
| **Recommended APK (`arm64-v8a`)** | [`daylog-v3.6.0-arm64-v8a.apk`](https://github.com/DenisVargaeu/daylog/releases/download/v3.6.0/daylog-v3.6.0-arm64-v8a.apk) *(24.5 MB · modern 64-bit Android phones)* |
| **Other Architectures** | [`armeabi-v7a` (`22.5 MB`)](https://github.com/DenisVargaeu/daylog/releases/download/v3.6.0/daylog-v3.6.0-armeabi-v7a.apk) · [`x86_64` (`25.9 MB`)](https://github.com/DenisVargaeu/daylog/releases/download/v3.6.0/daylog-v3.6.0-x86_64.apk) · [`universal` (`69.9 MB`)](https://github.com/DenisVargaeu/daylog/releases/download/v3.6.0/daylog-v3.6.0-universal.apk) |
| **APK SHA-256 (`arm64-v8a`)** | `2795338ddda3e29f06a4648661312fe06646400c86b9b613b481a7fe0c00a609` |
| **APK SHA-256 (`universal`)** | `aada44854168ef70b999c4e56151a2916f59ff926eb99ea726fba013f328d73f` |
| **Signing Cert SHA-256** | `0a6257a0a0381b150e848353bdc3fd534c636304036d190bad98fe3737d9f1db` |
| **Website & Multi-Page Docs** | [denisvargaeu.github.io/daylog](https://denisvargaeu.github.io/daylog/) · [5-Guide Documentation Portal](https://denisvargaeu.github.io/daylog/docs.html) |
| **Official `.dlmod` Modules** | [**`DenisVargaeu/daylog-modules`**](https://github.com/DenisVargaeu/daylog-modules) · [Web `.dlmod` Library](https://denisvarga.eu/daylog/modules.html) *(mandatory EN/SK/DE packs)* |
| **Distribution** | Signed **GitHub Releases**, **Obtainium**, and open-source self-builds *(Google Play planned by end of 2027 · not on F-Droid)* |

All releases from `v1.0.1` onward share the exact same release signing certificate and monotonic `versionCode`, so newer APKs install cleanly over older versions while Drift automatically migrates your local SQLite database (`v1 → v9`) with zero data loss.

---

## Offline Smart Log (15/15 Full Coverage in v3.1.0)

Type or voice-dictate a single natural sentence in **Slovak** (with or without diacritics & common typos), **English**, or **German** — e.g.:

> *"Slept 7.5h well, drank 2L water, 2 espressos at 9:00 and 14:30, pulse 66 bpm, screen time 2h 15m, ran 35 min, ate 2 apples, took Magnesium, good mood, slight headache"*

Daylog's deterministic local parser extracts structured entries in **`< 2 ms`** (`< 0.1 MB`, zero cloud/LLM bloat, zero `INTERNET` permission):

- **All 15 Tracking Domains:** Hydration (`L/ml/dl/fl oz`, glasses/bottles, or generic water), Sleep (duration + quality), Mood (with negation handling like *"not good mood"*), Caffeine (all 7 drinks, cup counts, custom mg & single/multiple timestamps), Physical Activities (9 sports + duration, effort & weight-scaled kcal), Foods (matched directly against your local SQLite catalog + serving multipliers), 12 Day Tags, Weight, Height, Steps, **Heart Rate (BPM)**, **Screen Time**, **Active Daily Habits**, **Scheduled Medications** (auto-picks next un-taken slot with negation guard), and active Book Reading pages.
- **Live Interactive Preview:** Every detected item renders immediately as a color-coded chip you can **tap to exclude** before saving, plus an optional toggle to append the raw sentence to today's notes.
- **100% Optional:** Accessible from a clean bar on **Home** and the sparkle button in **Daily Journal**, or completely hidden anytime via **Settings → Smart Log**.

---

## What You Can Track

<table>
  <tr>
    <td width="50%" valign="top">
      <strong>Customizable Dashboard &amp; Daily Target Rings</strong><br />
      Choose from <strong>10 Today's stats</strong> (Mood, Sleep, Water, Caffeine, Energy, Activity, Habits, Weight, Steps, Screen time), toggle &amp; drag-reorder <strong>12 Home sections</strong>, apply <strong>4 Quick Presets</strong> (All, Minimal, Active, Wellness), and track 4 concentric target rings (Water, Sleep, Steps, Habits).
    </td>
    <td width="50%" valign="top">
      <strong>Focused Daily Journal, Weight / BMI Goal &amp; Sliders</strong><br />
      Category tabs (<code>All</code>, <code>Check-in</code>, <code>Food</code>, <code>Activity</code>, <code>Habits &amp; Notes</code>), Material 3 wavy sliders, smart previous-day measurement defaults (without inventing logs), optional <strong>Weight / adult BMI trend goal</strong> with dashed chart line, instant post-weigh-in pace summary, and optional offline Android daily summary notification.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong>Caffeine Tracker &amp; 12 Neutral Day Tags</strong><br />
      1-tap &amp; custom caffeine logging (Espresso, Coffee, Latte, Tea, Matcha, Energy drink, Cola) with local timestamps (<code>HH:mm</code>), <strong>12 built-in neutral tags</strong> (Headache, Fatigue, Soreness, Cold/Illness, Stressed, Great focus, Outdoors…) + custom tags, History 1-tap tag filtering, and Analytics <strong>late caffeine (&ge; 14:00) vs. sleep</strong> comparison.
    </td>
    <td width="50%" valign="top">
      <strong>Food Catalog, Activities &amp; Activity Ideas</strong><br />
      Offline SQLite food catalog (24 seeded + unlimited custom foods), 10 activity types with optional weight-adjusted rough MET burn estimates, and live-updating <strong>Activity Ideas</strong> (<code>Balance</code>, <code>Extra active</code>, or <code>Off</code>).
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong>Medications, Temporary Courses &amp; Book Tracker</strong><br />
      Schedule regular supplements or short-term illness/antibiotic courses (3–14 days, auto-completes), get offline Android <code>AlarmManager</code> pre-dose notifications (default 20 min before, survives reboots), and track reading progress across active books with a collapsible &gt;3-book drawer.
    </td>
    <td width="50%" valign="top">
      <strong>Pulse Check (Camera PPG &amp; BLE Watch), Steps &amp; Screen Time</strong><br />
      Measure resting BPM offline via rear camera + LED flash (15s on-device DSP, zero photos saved) or stream live BPM from <strong>Huawei Watch</strong>, Garmin, Polar &amp; Wahoo via standard Bluetooth LE (<code>0x180D</code>), alongside automatic hardware <code>TYPE_STEP_COUNTER</code> steps, <code>UsageStatsManager</code> Screen Time, direct Journal editing for all three, and honest <code>fl_chart</code> graphs (<code>nullSpot</code> gaps).
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong>7-Step Setup Guide &amp; 5-Slot Navbar</strong><br />
      Clean center-<code>+</code> bottom bar (Home, History, Center <code>+</code> Journal, Analytics, More hub), plus a calm 7-step First-Time Setup Guide including a dedicated <strong>Step 7 Optional Permissions Hub</strong>.
    </td>
    <td width="50%" valign="top">
      <strong>Security, Languages &amp; Full Portability</strong><br />
      <strong>PBKDF2-HMAC-SHA256</strong> 4- or 6-digit PIN + Biometric App Lock, live <strong>English / Slovenčina / Deutsch</strong> switching, independent metric/imperial units (<code>kg/lb</code>, <code>cm/ft-in</code>, <code>ml/fl oz</code>), backward-compatible <strong>JSON v9</strong> (v1–v9), and atomic <code>VACUUM INTO</code> <strong><code>.sqlite</code></strong> backups.
    </td>
  </tr>
</table>

> [!NOTE]
> **Non-Medical Disclaimer:** Daylog is a calm personal lifestyle journal and is **not** a medical, clinical, or nutritional advice tool. All calorie intake estimates, activity burn numbers, caffeine estimates, and adult-only BMI reference ranges are rough approximations only and are never exact.

---

## Android Widgets & Quick Settings Tiles

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/branding/readme_widgets_dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="assets/branding/readme_widgets_light.svg" />
    <img src="assets/branding/readme_widgets_light.svg" alt="Daylog 4 Native Android Material 3 Home Screen Widgets" width="100%" />
  </picture>
</div>

<br />

### 4 Native Material 3 Home Screen Widgets
Pin directly from **Settings → Home screen widgets** (Android 8+) or your launcher picker. All 4 adapt to **Android 12+ Monet wallpaper colors**, reset cleanly at midnight, stay live-synced, and honor **App Lock privacy masking (`•••`)**.

| Widget | Size | Offline Capabilities |
| --- | :---: | --- |
| **Today Overview** | `4×2` | Live Water, Mood, Activity, and Habits summary + instant `+250 ml` (`+8 fl oz`) tap & `Log today` shortcut. |
| **Quick Hydration** | `2×2` | Big daily water total with instant offline **`+250 ml`** and **`+500 ml`** (`+8` / `+16 fl oz`) buttons. |
| **Quick Mood** | `4×1` | 5 tactile neutral mood buttons right on your launcher — log mood in 1 tap while Daylog is closed. |
| **Energy & Habits** | `4×2` | Rough food intake, activity burn, and habit completion + 1-tap **Activity Ideas** and **Log today** pills. |

### 5 Android Control Center Quick Settings Tiles (`TileService`)
Pin in 1 tap from **Settings → Quick Settings Tiles** (Android 13+) or via the Android Quick Settings edit button (Android 7–12):

| Tile | What It Does Offline |
| --- | --- |
| **`+ Water`** | Instant 1-tap `+250 ml` (`+8 fl oz`) hydration increment from the notification shade with live total subtitle. |
| **`− Water`** | Instant 1-tap `−250 ml` adjustment (safely clamped at `0 ml`). |
| **`Add Sleep`** | Shows today's logged sleep duration and jumps straight into Today's Journal. |
| **`Daylog Entry`** | Displays today's logged status and opens Today's Journal in 1 tap. |
| **`Daylog Steps`** | Displays today's hardware step count and opens `More → Steps`. |

---

## Screenshots

<div align="center">
<table>
  <tr>
    <td align="center">
      <img src="screenshots/screenshot-20261212-124352.png" alt="Home overview with quick-log buttons and stats grid" width="230" /><br />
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

## Material 3 Expressive, Theme Studio & DaylogMotion

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/branding/readme_themes_dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="assets/branding/readme_themes_light.svg" />
    <img src="assets/branding/readme_themes_light.svg" alt="Daylog Material 3 Theme Studio with 8 handcrafted color palettes and AMOLED Pure Black" width="100%" />
  </picture>
</div>

<br />

- **8 Handcrafted Color Palettes**: Switch live between **Forest**, **Ocean**, **Terracotta**, **Indigo**, **Sage**, **Amber**, **Rose**, and **Slate** from Settings, the 7-Step Setup Guide, or the 1-tap **Quick Theme Sheet** on Home.
- **Android 12+ Monet Dynamic Color & AMOLED Pure Black**: Wallpaper color harmonization + optional true `#000000` OLED dark surfaces + configurable corner radius style.
- **DaylogMotion Animation System**: Centralized motion library blending Xiaomi HyperOS-inspired spring physics, subtle Apple Liquid Glass translucent accents, and Material 3 Expressive choreography (animated counters, progressive chart reveals, wavy progress bars, tactile press feedback, and full Android **Reduced Motion** compliance).
- **Distinct Semantic Category Colors (`SectionColors`)**:

| Water | Activity | Food & Snacks | Sleep | Mood | Habits | Body | Notes |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| Ocean Blue | Emerald Green | Terracotta | Calm Indigo | Warm Amber | Crisp Teal | Neutral Slate | Soft Rose |

---

## Privacy & Neutral Philosophy

| Principle | What Daylog Does | What Daylog Never Does |
| --- | --- | --- |
| **Strict Zero-Network** | Declares zero `INTERNET` permission and disables OS cloud backup (`allowBackup="false"`). | Never connects to servers, clouds, ad networks, LLMs, or analytics SDKs. |
| **Local App Lock** | Derives optional 4- or 6-digit PINs with **PBKDF2-HMAC-SHA256** (`100,000` iterations + 16-byte CSPRNG salt, constant-time check + bounded iteration range `[1,000 .. 1,000,000]` + restart-persistent cooldown) and delegates biometrics to `BiometricPrompt`. | Never stores plaintext PINs or accesses raw biometric data. *(Note: App Lock is a UI barrier and does not separately encrypt `daylog.sqlite`; storage encryption relies on Android FBE.)* |
| **Neutral Tone** | Keeps every metric optional with calm, factual copy and explicit non-medical notices. | Never shows body-shaming labels, guilt streaks, or diet restriction advice. |
| **Honest Data** | Leaves unrecorded days blank (`FlSpot.nullSpot`) and computes averages strictly over logged days. | Never fabricates missing entries or treats unlogged days as `0`. |

Verify any downloaded APK yourself locally:

```bash
sha256sum daylog-v3.6.0-arm64-v8a.apk
apksigner verify --print-certs daylog-v3.6.0-arm64-v8a.apk
aapt2 dump permissions daylog-v3.6.0-arm64-v8a.apk
```

Read the full plain-English [PRIVACY_POLICY.txt](PRIVACY_POLICY.txt).

---

## Architecture & Build From Source

Daylog uses a clean, feature-first Flutter + native Android architecture with **100% FOSS dependencies** and **SQLite `3.52.0` compiled directly from C source** (`third_party/sqlite3/sqlite3.c`) via Android NDK — zero prebuilt native SQLite binaries and zero Play Services.

```mermaid
flowchart LR
    Android["Native Android Bridges<br/>(4 Widgets · 5 Quick Tiles · Camera PPG · BLE HR · AlarmManager · Steps · UsageStats)"]
    UI["Material 3 Expressive UI + DaylogMotion<br/>(Home · History · + Journal · Analytics · More · Smart Log · Pulse)"]
    State["Riverpod + GoRouter<br/>(AppLockGate · HomeWidgetSyncGate · EN/SK/DE)"]
    Data["Repositories & Engines<br/>(Journal · SmartLogParser · .dlmod Parser · PpgDSP · Backup v9 · WeightGoal · AppLock)"]
    Storage["Local Storage<br/>(Drift SQLite Schema v9 · 12 Tables + 9 FK Indexes · SQLite 3.52.0 from C source)"]

    Android <-->|MethodChannel| State
    State <--> UI
    State --> Data
    Data <--> Storage
```

<details>
<summary><strong>Project Structure &amp; SQLite Schema v9 (12 Tables + 9 FK Indexes)</strong></summary>

```text
lib/
├── main.dart                     # Edge-to-edge init & ProviderScope bootstrap
├── app/daylog_app.dart           # DynamicColor, Custom Themes, AMOLED, AppLockGate, WidgetSyncGate
├── core/
│   ├── database/                 # Drift AppDatabase (schemaVersion 9, 9 FK indexes, quick_check), VACUUM INTO
│   ├── l10n/                     # Offline EN / SK / DE dictionaries (100% key parity)
│   ├── motion/                   # DaylogMotion spring physics & Reduced Motion helpers
│   ├── router/                   # GoRouter + 5-slot center-plus tonal floating dock AppShell
│   ├── theme/                    # AppTheme, AppShapes & SectionColors
│   ├── utils/                    # DaylogDateUtils, UnitConverter, DaylogValidators, BMI calculator
│   └── version/                  # Runtime PackageInfo + compile-time fallback (3.6.0+48)
├── features/
│   ├── breathing/                # Full-screen blue landscape Breathing Studio + live BLE HR graph & manual log
│   ├── dashboard/                # Customizable Home (10 stats, 12 sections, 4 presets, Rings)
│   ├── smart_log/                # Offline SK/EN/DE NLP parser (15/15 domains + .dlmod aliases, < 2 ms)
│   ├── pulse/                    # Optical Camera PPG DSP + Bluetooth LE Heart Rate (0x180D)
│   ├── journal/                  # Daily Journal editor, wavy sliders, Steps/Pulse/ScreenTime/Caffeine
│   ├── history/                  # Monthly calendar, day detail report, search & 1-tap tag filters
│   ├── analytics/                # Missing-data-safe calculators, Offline Patterns & Correlations, fl_chart, Weight/BMI Goal
│   ├── modules/                  # Offline .dlmod Extension Modules (mandatory EN/SK/DE, ACTION_VIEW import)
│   ├── more/                     # Organized More hub routing to secondary modules
│   ├── suggestions/              # Activity Ideas engine & weight-adjusted MET scaling
│   ├── medications/              # Regular & temporary courses + offline AlarmManager bridge
│   ├── steps/                    # Hardware TYPE_STEP_COUNTER daily sync screen & repository
│   ├── screen_time/              # Offline UsageStatsManager screen time screen & repository
│   ├── onboarding/               # 7-step First-Time Setup Guide (incl. Step 7 Permissions Hub)
│   ├── security/                 # PBKDF2-HMAC-SHA256 4/6-digit PIN & Biometric App Lock (UI barrier)
│   ├── widget/                   # Native 4-widget & 5-Quick-Tile MethodChannel sync bridge
│   └── settings/                 # Theme Studio, Encrypted .dlbak (AES-256-CTR), JSON v9 & SQLite Backup/Restore, Privacy & About
└── shared/
    ├── models/                   # Immutable domain models & UserPreferences
    └── widgets/                  # ExpressiveWavyProgress, DailyTargetRings, DaylogLogo, etc.

android/app/src/main/kotlin/com/daylog/daylog/
├── MainActivity.kt               # FlutterFragmentActivity lifecycle, sensor & permission dispatch
├── DaylogChannelBridge.kt        # Modular MethodChannel & EventChannel handlers + safe error bridge
├── PulseCameraManager.kt         # Camera2 YUV_420_888 optical PPG ROI & LED torch bridge
├── BleHeartRateManager.kt        # Standard BLE Heart Rate Profile (0x180D / 0x2A37) receiver
├── DaylogHomeWidgetStore.kt      # Unified offline store & pending water/mood queues
├── DaylogHomeWidgetProvider.kt   # 4×2 Today Overview widget + pin helper
├── DaylogWaterWidgetProvider.kt  # 2×2 Quick Hydration widget (+250/+500 ml)
├── DaylogMoodWidgetProvider.kt   # 4×1 Quick Mood 1-tap widget
├── DaylogEnergyWidgetProvider.kt # 4×2 Energy & Habits widget
├── DaylogQuickSettingsTiles.kt   # 5 native Control Center TileService tiles
├── MedicationReminderScheduler.kt# Offline AlarmManager pre-dose reminders + boot receiver
├── WeightGoalReminderScheduler.kt# Offline AlarmManager daily Weight/BMI trend check-in reminder
├── StepCounterManager.kt         # Hardware TYPE_STEP_COUNTER sensor reader
└── ScreenTimeManager.kt          # Local UsageStatsManager daily usage reader

modules/                          # Git submodule -> DenisVargaeu/daylog-modules (22 official .dlmod packs)
third_party/sqlite3/              # Unmodified Public Domain SQLite 3.52.0 C amalgamation
```

**Canonical SQLite Schema v9 (`PRAGMA foreign_keys = ON`, 12 Tables + 9 FK Indexes):**

| Table | Purpose |
| --- | --- |
| `daily_entries` | Primary daily record keyed by local `date_key` (`YYYY-MM-DD`): sleep, mood, hydration, weight, height, steps, screen time, `pulse_bpm`, notes, `day_tags_csv`. |
| `activity_logs` | 0..N physical activity sessions per day with type, duration, intensity & rough kcal estimate. |
| `food_items` / `food_logs` | Offline food catalog (24 seeded + custom) and 0..N logged foods per day with serving multipliers. |
| `habits` / `habit_logs` | Custom archivable habits and unique daily completion links. |
| `books` / `book_reading_logs` | Tracked books (title, total pages) and unique daily page progress logs. |
| `medication_items` / `medication_logs` | Regular & temporary medication schedules, pre-dose reminder config, and unique slot check-offs. |
| `caffeine_logs` | 0..N caffeinated drinks per day with drink type, approximate mg, local time (`HH:mm`), and note. |
| `installed_modules` | Installed offline `.dlmod` extension packs (`module_id`, metadata, enabled flag & validated UTF-8 JSON payload). |

</details>

<details>
<summary><strong>Build From Source &amp; Automated Testing (31 Suites · 170+ Passing Tests + Real-Device Matrix)</strong></summary>

### Pinned Toolchain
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

# Run all 31 unit, migration, encrypted backup, insights, breathing, parser, .dlmod, PPG/BLE, PBKDF2 lock, backup, localization & E2E suites
flutter test

# Build release APKs (compiles SQLite 3.52.0 from third_party/sqlite3/sqlite3.c)
flutter build apk --release
flutter build apk --release --split-per-abi

# Strictly verify all 4 built APKs (versionCode, 0 INTERNET permission, signing cert & SHA-256)
./scripts/verify_release_apks.sh
```

*(When modifying Drift tables, run `dart run build_runner build --force-jit --build-filter="lib/core/database/**" --delete-conflicting-outputs`. For local release signing, create a gitignored `android/key.properties` with `storePassword`, `keyPassword`, `keyAlias`, and `storeFile`.)*

### Test Suite Coverage (`31` files under `test/`)
- `encrypted_backup_test.dart` — Official NIST FIPS-197 Appendix C.3 AES-256 test vector, full SQLite JSON v9 `.dlbak` encrypt/decrypt round-trip, wrong password, 1-bit tamper & DoS iteration bounds
- `offline_insights_test.dart` — Missing-data-safe Offline Patterns & Correlations (steps, sleep, late caffeine, screen time, breathing/pulse, tags) & Slovak widget rendering
- `breathing_test.dart` — Box / 4-7-8 / Coherent / Physiological Sigh cadence engine, BLE HR drop summary, landscape blue full-screen E2E, manual breathing journal logging & 5-permission Setup Step 7
- `database_migration_test.dart` — Real SQLite upgrade paths (`v1 → v9`, `v4 → v9`, `v7 → v9`, `v8 → v9`), all 9 FK indexes, `PRAGMA quick_check` integrity & `ON DELETE CASCADE`
- `modules_test.dart` — `.dlmod` trilingual EN/SK/DE validator, negative bounds/duplicates/size-limit tests, SQLite persistence, JSON v9 round-trip & Smart Log alias integration
- `weight_goal_test.dart` — Optional Weight & adult BMI trend projection (OLS, missing-data-safe), dashed chart target line & offline `AlarmManager` payload
- `pulse_test.dart` — Pure-Dart PPG DSP (60/74/112 BPM, anti-clipping green fallback, finger-lift reset), BLE `0x2A37` packet decoder, SQLite/JSON v9 round-trip, PulseScreen Camera & Huawei BLE E2E, and Journal Steps/Pulse/ScreenTime E2E
- `smart_log_test.dart` — Offline SK/EN/DE Smart Log parser (15/15 domains incl. pulse, screen time, habits & meds) + full Home → Sheet → exclude chip → SQLite E2E & optional toggle
- `caffeine_and_tags_test.dart` — Caffeine logging, 12 day tags, History tag filters, Analytics late-caffeine vs. sleep & JSON round-trip
- `customizable_dashboard_test.dart` — Home stat picker (10 metrics), 12 section toggles/reordering & 4 presets
- `quick_tiles_and_setup_test.dart` — 5 Android Quick Settings Tiles & Step 7 Permissions Hub
- `activity_ideas_live_update_test.dart` & `activity_suggestion_engine_test.dart` — Live Activity Ideas updates, midnight rollover & weight-adjusted MET scaling
- `medications_test.dart` & `book_reading_tracker_test.dart` — Medications, temporary courses, dose check-offs, book page tracking & collapsible >3-book drawer
- `step_counter_test.dart` & `screen_time_test.dart` — Hardware step sync & offline Screen Time summaries
- `daily_targets_test.dart` & `bmi_test.dart` — 4 Daily Target Rings & 6-tier adult-only BMI reference + non-medical disclaimer
- `daylog_motion_test.dart`, `custom_themes_test.dart` & `journal_sliders_test.dart` — DaylogMotion reduced motion, palettes + AMOLED `#000000`, wavy sliders & previous-day defaults
- `database_and_backup_test.dart` & `backup_and_bugfixes_test.dart` — SQLite CRUD, JSON v1–v9 round-trips, corrupted/incomplete JSON rejection, non-destructive restore & `setMood`
- `analytics_calculator_test.dart` & `unit_converter_and_validators_test.dart` — Missing-data-safe charts, metric/imperial conversions & input validation
- `app_lock_test.dart`, `home_widget_test.dart`, `localization_test.dart`, `profile_setup_test.dart` & `widget_test.dart` — PBKDF2-HMAC-SHA256 4/6-digit PIN lock + iteration bounds `[1,000 .. 1,000,000]` + restart-persistent cooldown + legacy migration, 4-widget sync/masking, 100% EN/SK/DE parity, onboarding & E2E navigation

### Verified Real-Device Hardware Testing (PPG, BLE, Sensors, Widgets & Tiles)
In addition to automated unit/widget tests, Daylog's hardware integrations (Optical Camera PPG, Bluetooth LE Heart Rate `0x180D`, `TYPE_STEP_COUNTER`, `UsageStatsManager` Screen Time, 4 Home Widgets, and 5 Quick Settings Tiles) are verified on real physical Android devices:

| Device | Android Version | Verified Modules |
| --- | :---: | --- |
| **CMF Phone 2 Pro** | Android 16 | Camera PPG, BLE Heart Rate, Steps, Screen Time, Widgets, Quick Tiles, App Lock |
| **Samsung Galaxy A56** | Android 16 | Camera PPG, BLE Heart Rate, Steps, Screen Time, Widgets, Quick Tiles, App Lock |

</details>

---

## Multi-Page Documentation & Community

Explore the full searchable **5-guide web documentation portal**:
- **[Documentation Hub & Search](https://denisvargaeu.github.io/daylog/docs.html)**
  - [01 · Getting Started, 7-Step Setup & Customizable Dashboard](https://denisvargaeu.github.io/daylog/docs-getting-started.html)
  - [02 · Offline Smart Log, Daily Journal & All Modules](https://denisvargaeu.github.io/daylog/docs-features.html)
  - [03 · Android Widgets, Quick Settings Tiles, Sensors & UI](https://denisvargaeu.github.io/daylog/docs-android.html)
  - [04 · Privacy Audit, App Lock, Backups & Portability](https://denisvargaeu.github.io/daylog/docs-privacy-backup.html)
  - [05 · Architecture, SQLite v9 Schema & Build From Source](https://denisvargaeu.github.io/daylog/docs-developer.html)

Repository documents:
- **[CHANGELOG.md](CHANGELOG.md)** — Full version history from `v1.0.0` to `v3.6.0`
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

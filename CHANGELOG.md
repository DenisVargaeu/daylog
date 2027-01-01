# Changelog

All notable changes to **Daylog** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [3.6.0] - 2027-01-01

### Added
- **Password-Protected Encrypted Backups (`.dlbak` — 100% Offline):**
  - Added **Export / Restore encrypted backup (`.dlbak`)** under **Settings → Data & Backup** so users can safely store backups on cloud drives, USB sticks, or NAS without exposing journal text
  - Uses RFC 2898 **PBKDF2-HMAC-SHA256** (`200,000` iterations, random 16-byte CSPRNG salt, 64-byte split key) + **FIPS-197 AES-256-CTR** (random 16-byte IV) + **Encrypt-then-MAC (`HMAC-SHA256`)** + gzip compression, verified in a background isolate (`compute`) with constant-time MAC verification and safe iteration bounds (`[10,000 .. 1,000,000]`)
  - Verified bit-exact against official **NIST FIPS-197 Appendix C.3 AES-256** test vectors; wrong passwords or 1-bit tampering fail closed before decryption without touching existing database records
- **Offline Patterns & Correlations (`Analytics → Patterns & Correlations`):**
  - Added a 100% local, deterministic, missing-data-safe statistical engine (`OfflineInsightsCalculator`) surfacing personal associations across **Steps → Mood**, **Sleep → Mood**, **Late Caffeine (≥15:00) → Sleep**, **Screen Time → Sleep**, **Activity → Mood**, **Hydration → Mood**, **Breathing → Resting Pulse BPM**, and strongest **Day Tags**
  - Requires at least 3 real logged days in each compared group (never inventing missing days or turning unlogged days into zero), displays clear sample sizes (`n = X vs. Y`), and maintains Daylog's calm, neutral, non-medical philosophy
- **Full EN / SK / DE Localization & Automated Tests:**
  - Added complete English, Slovak, and German translations and two new test suites (`test/encrypted_backup_test.dart`, `test/offline_insights_test.dart`)

## [3.5.0] - 2026-12-31

### Added
- **Full-Screen Blue Landscape Breathing Studio (`More → Breathing Studio`, 100% Offline):**
  - **Immersive Ocean-Blue Full-Screen Landscape Mode:** Automatically rotates into landscape (`immersiveSticky`, screen kept gently awake via native `FLAG_KEEP_SCREEN_ON`) with a serene breathing deep-blue canvas, concentric liquid-glass breathing orb, large countdown & phase guidance, pause/resume, and optional gentle tactile haptics for eyes-closed relaxation
  - **4 Curated Breathing Cadences:** **Box Breathing (`4 · 4 · 4 · 4`)**, **4-7-8 Relax (`4 · 7 · 8`)**, **Coherent Rhythm (`5 · 5`)**, and **Physiological Sigh (`3 + 1 · 6`)** across `1 / 2 / 3 / 5 min` presets
  - **Live Mini Heart Rate Graph at Bottom (Bluetooth LE `0x180D`):** Optionally pairs directly with Bluetooth LE watches and chest straps (Huawei Watch HR Broadcast, Garmin, Polar, Wahoo) to render a smooth 60 FPS live cyan-blue BPM sparkline, real-time BPM, and calming BPM delta (`−X BPM`) along the bottom of the full-screen canvas
  - **Manual Breathing Logging Everywhere & 1-Tap Save:** Log breathing exercises (`ActivityType.breathing`) completely manually without starting the timer or pairing a watch — directly from **Breathing Studio**, from **Daily Journal → Activity**, or via **Offline Smart Log** (*"breathing 10 min"* / *"dýchal som 5 min"*), with technique, minutes (`1–180`), optional resting BPM, and note
  - **Complete 5-Permission Setup Guide (Step 7):** Added **Camera (`CAMERA` for Optical PPG Pulse)** and **Bluetooth (`BLUETOOTH_SCAN` / `BLUETOOTH_CONNECT` for BLE HR watches)** alongside Notifications, Steps, and Screen Time in First-Time Setup Step 7 (including **Allow All**), covering 100% of optional Android permissions
  - **Full EN / SK / DE Localization & Automated Tests:** Complete trilingual support and unit/E2E test suite (`test/breathing_test.dart`)

## [3.4.1] - 2026-12-30

### Security, Testing & Release Tooling
- **Bounded PBKDF2 Iteration Verification (`AppLockService`):**
  - Added a strict safe upper bound (`pbkdf2MaxIterations = 1,000,000`, alongside `pbkdf2MinIterations = 1,000`) in `_verifyAgainstStored` and `_isCurrentPbkdf2Format` so corrupted or tampered stored verifiers with extreme iteration counts fail closed immediately without CPU exhaustion
  - Added boundary security unit tests (`999`, `1,000`, `1,000,001`, `999,999,999` iterations) in `test/app_lock_test.dart`
- **Complete SQLite Migration Test Coverage (`test/database_migration_test.dart`):**
  - Added dedicated real SQLite migration tests for **`v4 → v9`** (foods, books, medications preserved) and **`v7 → v9`** (steps, screen time, caffeine, day tags preserved) in addition to `v1 → v9` and `v8 → v9`
- **Strict Fail-Fast APK Release Verifier (`scripts/verify_release_apks.sh`):**
  - Enforced that both `aapt2` and `apksigner` must be present and executable (fails immediately if missing instead of skipping checks)
  - Enforced that all 4 release APKs (`arm64-v8a`, `armeabi-v7a`, `x86_64`, `universal`) must be present and pass version, zero-`INTERNET`, and signing certificate checks

## [3.4.0] - 2026-12-30

### Security, Architecture, Database & Quality
- **Optional 6-Digit App Lock PIN (1,000,000 Combinations):**
  - Users can now choose between a **4-digit** or **6-digit** PIN when enabling or changing App Lock (`PinSetupSheet`), with 100% backward compatibility for existing 4-digit PINs
  - Hardened PIN verifier fails closed on tampered/corrupted hashes and rejects invalid PIN formats; verified restart-persistent lockout cooldowns in automated negative security tests
- **SQLite Performance Indexes, Integrity Checks & Migration Tests:**
  - Automatically ensures 9 secondary foreign-key indexes across all child log tables (`activity_logs`, `food_logs`, `habit_logs`, `book_reading_logs`, `medication_logs`, `caffeine_logs`) via idempotent `CREATE INDEX IF NOT EXISTS` on database open — zero risky schema version bump required
  - Added `AppDatabase.checkIntegrity()` (`PRAGMA quick_check`) and real SQLite migration tests (`test/database_migration_test.dart`) migrating genuine legacy `v1` and `v8` SQLite databases to `v9` with full data-preservation and cascade verification
- **Modularized Android Native Channel Bridges (`DaylogChannelBridge.kt`):**
  - Extracted MethodChannel & EventChannel handlers out of `MainActivity.kt` into `DaylogChannelBridge.kt` with uniform `try/catch` native error propagation (`NATIVE_ERROR`) while preserving every channel name, method, and behavior identically
- **CI Coverage, Privacy Gate & Release Verification:**
  - Upgraded `.github/workflows/ci.yml` to run `flutter test --coverage`, publish a Dart line-coverage summary in GitHub Actions, and enforce a strict `aapt2` zero-`INTERNET`-permission gate on every built APK
  - Added `scripts/verify_release_apks.sh` to verify `versionName`/`versionCode`, official signing certificate SHA-256, zero `INTERNET` permission, and generate Markdown SHA-256 checksum tables for all 4 release APKs
  - Updated `SECURITY.md` and `CONTRIBUTING.md` to `v3.4.x`, SQLite/JSON Schema `v9` (12 tables + 9 FK indexes), `.dlmod` data-only security model, and `DenisVargaeu/daylog-modules`

## [3.3.0] - 2026-12-30

### Added
- **Offline `.dlmod` Extension Modules (`More → Modules (.dlmod)` — 100% Data-Only, Zero Internet Permission):**
  - **5 Supported Extension Categories (Mandatory EN / SK / DE Translations):** Expand Daylog's local catalogs with community or official `.dlmod` JSON packs for **Foods** (localized name & serving label, rough kcal & Smart Log aliases), **Sports / Activities** (localized name, icon, approximate kcal/min MET rate & aliases), **Habits**, **Caffeine Drinks**, and **Day Tags** — strictly validated so every module header and item provides English (`en`), Slovak (`sk`), and German (`de`) translations and automatically adapts to the app's live language
  - **Safe Preview, Toggle, Update & Uninstall:** Inspect exact item counts and sample entries before installing; update modules in-place by `id` without duplicates; toggle any module on/off or uninstall anytime while keeping past journal records 100% intact
  - **Seamless Integration Across the App:** Enabled module items appear automatically inside **Food Picker**, **Activity Editor**, **Caffeine Quick Chips**, **Day Tags**, and **Offline Smart Log** (matching SK/EN/DE aliases)
  - **Direct Android `.dlmod` File Opening (`ACTION_VIEW`) + Custom Export:** Tap any downloaded `.dlmod` file in Android Downloads/Files to preview & install directly in Daylog, or export your own custom foods, habits, and active module extras into a shareable `.dlmod` pack
  - **SQLite Schema v9 & JSON Backup v9:** Added `InstalledModules` table with clean `v1 → v9` migration and full JSON backup/restore round-trip support (100% backward-compatible with v1–v8 backups)
  - **Official Web `.dlmod` Library (`docs/modules.html`):** Curated official `.dlmod` packs (*Slovak & Central European Kitchen*, *Winter & Mountain Sports*, *Specialty Coffee & Tea Bar*, *Gym, Martial Arts & Recovery*, *Student & Deep Focus Pack*) available for direct download on the Daylog website
  - **Full Localization & Tests:** Complete English, Slovak, and German translations and dedicated unit/widget test suite

## [3.2.0] - 2026-12-30

### Added
- **Optional Weight / BMI Trend Goal & Daily Offline Summary (`Analytics`, `Daily Journal`, `Settings`):**
  - **Personal Target Weight or Adult BMI (`18.5–40.0`):** Choose either a target weight (`kg`/`lb`) or a target adult BMI (automatically resolved using today's logged height or falling back cleanly to the latest recorded height)
  - **Missing-Data-Safe Linear Pace Projection (`WeightGoalCalculator`):** Uses ordinary least squares (OLS) over real logged weigh-ins from the last 14 days (expanding to 30 days if fewer than 3 entries exist; unlogged days are never invented or treated as zero) to estimate approximate days and target date — with calm, neutral, non-medical messaging when stagnating or trending in another direction
  - **Dashed Target Line on Weight Chart (`WeightLogChart`):** Renders a labeled dashed target line directly on the Analytics Weight chart whenever a Weight or BMI goal is active, expanding chart bounds so the line is always visible
  - **Instant Post-Weigh-In Summary in Daily Journal:** Displays a live compact trend summary card right below Body Measurements as soon as weight is logged for the day
  - **100% Offline Daily Notification (`WeightGoalReminderScheduler.kt`):** Optional native Android `AlarmManager` notification at any user-chosen time (e.g., `08:00`, `20:00`, `21:00`, or custom `HH:mm`) showing today's latest trend summary or a calm check-in prompt — survives reboots & timezone changes with zero `INTERNET` permission
  - **Full Localization:** Complete English, Slovak, and German translations and unit/widget test coverage

## [3.1.3] - 2026-12-29

### Security & Documentation
- **Hardened App Lock PIN Derivation (PBKDF2-HMAC-SHA256):**
  - Upgraded local 4-digit PIN storage from single-pass salted SHA-256 to RFC 2898 **PBKDF2-HMAC-SHA256** (`100,000` iterations, random 16-byte CSPRNG salt, 32-byte key, self-describing `pbkdf2_sha256$<iterations>$<hex>` format, constant-time verification)
  - Existing pre-`v3.1.3` PIN hashes continue to unlock seamlessly and automatically upgrade in-place to PBKDF2-HMAC-SHA256 on first successful unlock
  - Added persistent escalating failed-attempt cooldown on the lock screen (30 s after 5 wrong attempts, 60 s after 8, 5 min after 10)
  - Added an explicit notice in **Settings → Security**, `SECURITY.md`, and docs clarifying that App Lock is a local UI access barrier and does not separately encrypt `daylog.sqlite` (storage encryption at rest relies on Android File-Based Encryption / FBE)
- **Updated `SECURITY.md` & `CONTRIBUTING.md`:**
  - Synced `SECURITY.md` to `v3.1.x`, SQLite/JSON schema `v8`, current per-ABI APK filenames, and explicit App Lock vs. database encryption disclosure
  - Synced `CONTRIBUTING.md` to SQLite `schemaVersion 8` (11 tables), all 15 Flutter feature modules, 12 native Kotlin bridges, and 25 test suites

## [3.1.2] - 2026-12-29

### Changed
- **Native Tonal Floating Dock (`AppShell`):**
  - Re-styled the floating bottom dock to match Daylog's flat Material 3 Expressive design system: zero drop shadows, flat `surfaceContainer` tonal surface, subtle `outlineVariant` border, live alignment with user-selected Corner Style, Crisp Outlines & Layout Density (`DaylogVisualStyle`), classic StadiumBorder icon pills, and a clean flat primary `+` button

## [3.1.1] - 2026-12-29

### Changed
- **Floating Bottom Dock Navigation (`AppShell`):**
  - Redesigned the mobile bottom navigation bar into a detached floating rounded Liquid Glass capsule dock (`30px` pill radius, ambient floating shadow, specular rim border, and unified pill selection highlights around each tab + glowing centered `+` Journal orb)

## [3.1.0] - 2026-12-29

### Added
- **Optical Camera Pulse Check & Bluetooth LE Heart Rate (`More → Pulse Check` — 100% Offline):**
  - **Bluetooth LE Heart Rate Receiver (`BleHeartRateManager.kt` · Standard `0x180D` / `0x2A37`):** Connect directly offline to watches and straps broadcasting standard BLE Heart Rate — including **Huawei Watch ("Share heart rate to 3rd-party apps")**, Garmin, Polar, Wahoo, and Coospo — using Android 12+ `BLUETOOTH_SCAN` (`neverForLocation`, zero location prompt) + `BLUETOOTH_CONNECT`, streaming live BPM every second with live sparkline, session Min/Avg/Max, and 1-tap save to today's journal
  - **Optical Camera PPG (`PulseCameraManager.kt` + `PpgSignalProcessor`):** Place your fingertip gently over the rear camera & LED flash for 15 seconds to measure an approximate resting pulse (BPM) strictly on-device — zero photos saved, zero cloud APIs, and zero `INTERNET` permission
  - **Pure-Dart PPG DSP Engine:** Automatic anti-clipping green-channel fallback on bright torches, uniform 30 Hz resampling, bandpass detrending (`~0.65–3.5 Hz`), normalized autocorrelation with fundamental-period guard (resistant to dicrotic notch doubling), and parabolic sub-sample interpolation
  - **Live Waveform & Pulsing Heart UI (`PulseScreen`):** Mode switcher (**Camera PPG** / **Bluetooth HR**), smooth Bezier live curves, beat-synchronized heart animation, explicit non-medical disclaimer, manual BPM fallback, and recent recorded pulse history
  - **Direct Daily Journal Entry for Steps, Heart Rate & Screen Time:** Log or edit **Steps** (with quick `+1k/+2.5k/+5k` chips), **Heart Rate (BPM)** (with 1-tap *Measure* shortcut to Camera/Watch), and **Screen Time (`h/m`)** directly inside **Add to Journal**, while live automatic sensor/UsageStats totals display with an `Auto` badge when active
  - **Smart Log 15/15 Full Coverage:** Extended offline SK/EN/DE **Smart Log** to also parse **Heart Rate (BPM)** (*"tep 66 bpm"*, *"heart rate 71"*, *"Puls 62"*), **Screen Time** (*"na mobile 2h 40m"*, *"screen time 3.5h"*, *"Bildschirmzeit 90 min"*), **Active Daily Habits** (custom names + starter aliases), and **Scheduled Medications** (auto-picks next un-taken slot with negation guard)
  - **SQLite Schema v8 & JSON Backup v8:** Added optional `DailyEntries.pulseBpm` (`35–220 BPM`) with clean migration from v1–v7 and full JSON v8 export/import round-trip compatibility
  - **Full Localization:** Complete English, Slovak, and German translations

## [3.0.0] - 2026-12-29 — "Clarity"

**Daylog 3.0 "Clarity"** marks the full major release milestone — uniting natural-language offline Smart Log, Customizable Dashboard, DaylogMotion animations, Caffeine & Day Tags, hardware Steps & Screen Time, Android Quick Settings Tiles, and 100% local SQLite privacy with zero `INTERNET` permission.

### Added
- **Smart Log — 100% Offline Natural-Language Quick Entry (Optional):**
  - Type or voice-dictate a single natural sentence in **Slovak** (with or without diacritics), **English**, or **German** — e.g. *"Slept 7.5h, drank 2L water, 2 espressos at 9:00 and 14:30, ran 35 min, ate 2 apples, good mood, slight headache"* — and Daylog deterministically extracts structured journal entries in milliseconds (< 2 ms, zero cloud/LLM bloat, zero `INTERNET` permission)
  - Supports **Hydration** (liters, ml, dl, fl oz, glasses/bottles, or generic water mention), **Sleep** (duration + quality), **Caffeine** (all 7 drinks with counts, custom mg, and timestamps), **Physical Activities** (all 9 sports + duration & effort), **Foods & Snacks** (matched against your offline food catalog + SK/EN/DE aliases & serving counts), **Mood** (with negation handling), **12 Day Tags / Feelings**, **Weight**, **Height**, **Steps**, and **Book reading page progress**
  - **Live Interactive Preview:** Every detected item appears in real time as a color-coded chip you can tap to exclude before saving, plus an optional toggle to attach the original text to today's notes
  - **100% Optional:** Accessible from a clean bar on **Home** and the sparkle button in **Daily Journal**, and can be completely toggled off/on anytime in **Settings → Smart Log**

## [2.19.0] - 2026-12-29

### Added
- **Caffeine Tracker & Feelings / Day Tags (100% Offline):**
  - **1-Tap & Custom Caffeine Logging (`Daily Journal`):** Quickly log Espresso (65 mg), Coffee (95 mg), Latte (80 mg), Tea (40 mg), Matcha (70 mg), Energy drink (115 mg), Cola (35 mg), or any custom drink with local time (`HH:mm`), approximate mg, and optional note — persisted immediately to SQLite
  - **Neutral Feelings & Day Tags (`Daily Journal`):** Tag any day with 12 built-in non-medical presets (*Headache, Fatigue, Soreness, Cold / Illness, Digestion, Stressed, Great focus, High energy, Calm, Social, Travel, Outdoors*) plus unlimited short custom tags
  - **History Tag Filtering & Search:** Filter `History → All Entries` by any recorded tag with 1-tap tag chips, search across tags and caffeine logs, and inspect caffeine totals & tags in day details
  - **Analytics Caffeine vs. Sleep & Tag Frequency:** View average daily caffeine, late-caffeine days (`≥ 14:00`), a neutral average sleep comparison between late-caffeine days and other sleep days (strictly from real recorded days), and proportional top day-tag frequency bars
  - **Customizable Dashboard Stat:** Added optional **Caffeine** tile (`~mg` + latest time) to the Home Today's Stats picker (now 10 selectable metrics)
  - **SQLite Schema v7 & JSON Backup v7:** Added `CaffeineLogs` table and `DailyEntries.dayTagsCsv` column with clean migration from v1–v6 and full JSON v7 export/import round-trip compatibility
  - **Full Localization:** Complete English, Slovak, and German translations

## [2.18.1] - 2026-12-28

### Fixed
- **Activity Ideas (`More → Activity Ideas`) Live Updates after Logging Food:**
  - Fixed `todayRecordProvider` keeping a stale calendar date key across midnight rollovers and running redundant parallel DB stream watchers — it now derives directly from `allRecordsProvider` + reactive `currentDateKeyProvider` (automatically refreshed on app resume and screen entry)
  - Fixed a stream race condition in `JournalRepository.watchAllRecords()` where concurrent table notifications from a single SQLite transaction could emit out-of-order snapshots; added microtask coalescing and a monotonic generation counter
  - Food & activity additions/edits/removals in **Daily Journal** (`Add to day` / `Add`) now persist immediately to SQLite so **Activity Ideas**, **Home**, and **History** update instantaneously even without tapping *Save entry* first (while preserving any other unsaved draft fields)
  - Added error handling to Activity Ideas quick-log actions so write issues never fail silently

## [2.18.0] - 2026-12-23

### Added
- **Customizable Dashboard (`Home`):**
  - Every user can now choose exactly which **statistics** appear in the Home **Today's stats grid** from **9 metrics**: **Mood**, **Sleep**, **Water**, **Energy**, **Activity**, **Habits**, **Weight** (today's or latest recorded), **Steps**, and **Screen time** — rendered in a clean, adaptive flat 2-column grid
  - Toggle any of the **12 Home sections** on or off (Today's overview, Quick log buttons, Daily target rings, Quick mood check-in, Today's stats grid, Steps bar, Screen time bar, Today's medications, Currently reading, 7-day rhythm, 30-day highlights, and Recent entries) and **drag-to-reorder** them freely
  - Added **4 one-tap Quick Presets** (*All (Default)*, *Minimal*, *Active*, *Wellness*) plus one-tap **Reset** to restore the default layout anytime
  - Accessible directly from the new **Customize dashboard** icon button in the Home header, from the bottom of Home, and from **Settings → Customize dashboard**
  - Fully persisted locally offline via `SharedPreferences` and localized in **English, Slovenčina, and Deutsch**

## [2.17.0] - 2026-12-22

### Added
- **Android Quick Settings Tiles (Control Center):**
  - Added **5 native Android Quick Settings Tiles** (`TileService`) right in your Android notification shade / Control Center alongside Wi-Fi and Bluetooth — 100% offline with zero `INTERNET` permission:
    - **`+ Water`:** Instant 1-tap offline `+250 ml` (`+8 fl oz`) hydration increment with live today total in the tile subtitle (no app launch needed)
    - **`− Water`:** Instant 1-tap offline `−250 ml` (`−8 fl oz`) hydration adjustment clamped cleanly at `0 ml`
    - **`Add Sleep`:** Displays today's logged sleep duration and jumps directly to Today's Journal in 1 tap
    - **`Daylog Entry`:** Instant shortcut to Today's Journal showing today's logged status
    - **`Daylog Steps`:** Displays today's hardware step count and opens `More → Steps`
  - Added a dedicated **Quick Settings Tiles** section in **Settings** with 1-tap tile addition via Android 13+ `StatusBarManager.requestAddTileService` (and manual edit guidance on Android 7–12)
  - Respects App Lock privacy masking (`Hide details when App Lock is on`) and stays synchronized with all 4 Android Home Screen Widgets
- **Step 7 — Optional Permissions Hub in First-Time Setup Guide:**
  - Expanded the First-Time Setup Guide to **7 steps**, adding a clean **Step 7: Optional permissions** screen to grant Notifications (offline medication reminders), Physical Activity Sensor (automatic step counter), and Usage Access (offline Screen Time) individually or with one **Allow all permissions** button — with automatic status refresh on returning from Android Settings and clear 100% offline reassurance

## [2.16.0] - 2026-12-22

### Added
- **Offline Screen Time (`More → Screen Time`):**
  - Added a dedicated **Screen Time** page under **More** (`/more/screen-time`) backed by Android's native `UsageStatsManager` (`UsageEvents` per local calendar day — the same system data source as Digital Wellbeing), 100% offline with strictly zero `INTERNET` permission
  - Automatically syncs the last 7 days of daily screen time directly into each day's SQLite journal entry (`DailyEntries.screenTimeMinutes`) on app launch and resume (including right after granting Usage Access in Android Settings)
  - Displays an animated daily screen time ring, **Top Apps today** with proportional bars, **Night-time usage (22:00–05:00)**, **screen wakeups**, an optional neutral daily reference slider, an honest 7-day bar chart, and a 30-day history list
  - Integrated automatically into **More** (paired with Steps at top of Quick Tools), **Home** (compact Today's Screen Time strip), **Daily Journal**, and **History** day details
  - **SQLite Schema v6 & JSON Backup v6:** Added `DailyEntries.screenTimeMinutes` with seamless v1–v5 migration and full JSON export/import round-trip compatibility
  - **Full Localization:** Complete English, Slovak, and German translations

## [2.15.0] - 2026-12-22

### Added
- **Offline Hardware Step Counter (`More → Steps`):**
  - Added a dedicated **Steps** screen under **More** (`/more/steps`) powered by Android's native hardware pedometer (`Sensor.TYPE_STEP_COUNTER`) with zero external dependencies and strictly zero `INTERNET` permission
  - Automatically counts steps and syncs each day's step total directly into that day's SQLite journal entry (`DailyEntries.steps`) on launch, resume, live foreground walking, and lightweight background periodic / pre-midnight snapshots (`AlarmManager` + `BOOT_COMPLETED`)
  - Includes a prominent **phone-only counting warning** clearly explaining that steps are only counted while carrying the phone (steps taken without the phone or on a separate watch are not included)
  - Features an animated daily step ring, approximate distance estimate (`km` / `mi`), optional daily step goal slider, honest 7-day bar chart (never fabricating unrecorded days), and 30-day step history list
  - Integrated automatically into **Home** (compact Today's Steps bar), **Daily Journal** (Activity section), and **History** day details
  - **SQLite Schema v5 & JSON Backup v5:** Added `DailyEntries.steps` with seamless v1–v4 migration and full JSON export/import round-trip support
  - **Full Localization:** Complete English, Slovak, and German translations

## [2.14.0] - 2026-12-22

### Added
- **DaylogMotion — Centralized Advanced Animation System:**
  - Introduced `DaylogMotion` (`lib/core/motion/daylog_motion.dart`) and reusable motion primitives (`lib/shared/widgets/daylog_motion_widgets.dart`) unifying HyperOS-inspired real `SpringSimulation` physics, Material 3 Expressive emphasized curves, and tasteful Apple Liquid Glass translucent accents with zero external dependencies
  - **Page & Navigation Motion:** Upgraded all `GoRouter` transitions (`sharedAxisHorizontal`, `modalVertical`, `fadeScale`) and `AnimatedBranchContainer` with fluid parallax & scale depth while preserving full tab state, plus a translucent Liquid Glass bottom navigation bar with spring-animated selection pills and a specular center `+` orb
  - **Dashboard, Analytics & BMI Motion:** Added staggered entrance reveals on Home and More, animated numeric metric counters (`DaylogAnimatedMetricText`, `DaylogAnimatedNumber`), continuous previous→new interpolation on concentric Daily Target Rings, gradual chart reveals, animated progress bars, and animated BMI figures with a sliding adult-reference indicator bar
  - **Record Management, Loading & Feedback:** Added smooth AnimatedSize transitions for History detail panels, record deletions, and Journal food/activity edits, subtle `DaylogShimmer` loading skeletons, calm empty-state reveals, and animated floating feedback banners (`showDaylogFeedback`)
  - **Accessibility First:** Every animation, spring, blur, and shimmer strictly respects system reduced-motion settings (`disableAnimations` / `accessibleNavigation`)

## [2.13.0] - 2026-12-22

### Added
- **Expanded Appearance Studio (`Settings` & Quick Theme Picker):**
  - Added **2 new Material 3 color palettes** (**Rose** and **Slate**, now 8 handcrafted palettes in a spacious 4×2 grid alongside Monet Dynamic Color and AMOLED Pure Black)
  - Added live **Corner style** selector (`Soft`, `Balanced`, `Crisp`), **Text size** scale (`Small`, `Default`, `Large`, `XL`), **Layout density** (`Airy`, `Compact`), and **Crisp outlines** toggle via a unified `DaylogVisualStyle` theme extension applied across the entire app
- **Daily Goals Step in First-Time Setup Guide:**
  - Added a dedicated **Step 4: Set your daily rings** screen in the 6-step First-Time Setup Guide with live concentric rings preview, toggle, and unit-aware sliders for Hydration, Sleep, and Activity targets (plus Corner style customization in Step 3)

### Changed
- **Redesigned & Organized `More` Hub:**
  - Replaced the plain vertical list with a structured Material 3 Expressive layout featuring a **Profile & Status Hero Card** (offline status, daily rings summary, PIN lock indicator, quick theme shortcut), a **2×2 Quick Tools Grid** (Medications, Activity Ideas, Daily Targets & Rings, Appearance), and crisp grouped **Catalogs & Setup** and **App & Preferences** containers

## [2.12.0] - 2026-12-21

### Added
- **Personal Daily Targets & Concentric Progress Rings (Apple Health / Google Fit Style):**
  - Added smooth animated 3-ring concentric progress visualization (**Hydration** outer ring, **Sleep** middle ring, **Activity** inner ring) with live completion count (`0/3`–`3/3`) on **Home** and **Analytics** (period averages across recorded days only)
  - Added subtle dashed **target reference lines** on the **Sleep**, **Activity**, and **Hydration** charts in **Analytics**
  - Added a Material 3 Expressive **Personal daily targets** editor sheet (accessible directly from the Home/Analytics tune button or **Settings → Daily targets & rings**) with sliders for Hydration, Sleep, and Activity, unit-aware formatting (`ml / fl oz`), Reset Defaults, and a master toggle to hide rings completely
  - Fully localized in **English, Slovak, and German** while preserving Daylog's neutral, optional-everything philosophy

## [2.11.1] - 2026-12-21

### Fixed
- **Collapsible Book List Drawer (> 3 Books):**
  - When more than 3 books are tracked, **Analytics → Reading** and **Daily Journal → Reading** now display the top 3 most relevant books directly and neatly tuck the remaining books into a smooth expandable dropdown drawer (`Show X more books` / `Zobraziť ďalšie knihy (X)` / `Weitere Bücher anzeigen (X)`)
  - Prioritized actively reading / unfinished books first in **Daily Journal** and **Home → Currently reading** so large libraries stay clean and easy to navigate

## [2.11.0] - 2026-12-20

### Changed
- **Center Circular `+` ("Add to journal") Bottom Navigation Bar:**
  - Redesigned the bottom navigation bar around a prominent Material 3 circular **`+`** button in the exact center labeled **Add to journal** (`Pridať do denníka` / `Ins Tagebuch`)
  - Balanced left and right navigation slots: **Home** and **History** on the left, **Analytics** and **More** on the right (with `/history` promoted back to a top-level branch and `/more/history` redirecting cleanly)
  - Streamlined the **More** hub by removing the redundant History row so Activity Ideas, Medications & Supplements, Catalogs, and Settings are immediately accessible

## [2.10.0] - 2026-12-20

### Added
- **Informational BMI Calculation with Adult Reference Categories (Strictly Non-Medical):**
  - Automatically computes **BMI** (`weight / height²`, in `kg/m²`) and displays the standard rough adult-only reference category (`< 18.5` Underweight, `18.5 – 24.9` Normal weight, `25.0 – 29.9` Overweight, `30.0 – 34.9` Obesity class I, `35.0 – 39.9` Obesity class II, `≥ 40.0` Obesity class III) live in **Daily Journal → Body Measurements**, **History**, and **Analytics**
  - Never invents missing measurements and always pairs the value with a prominent warning that the scale is approximate, for adults only, not exact, and not medical information or advice (**English, Slovak, and German**)

## [2.9.0] - 2026-12-19

### Added
- **Medications & Supplements with Offline Pre-Dose Reminders:**
  - Dedicated flat **Medications & supplements** hub in **More** (`/more/medications`) plus seamless 1-tap check-offs on **Home** and inside the **Daily Journal** (`Meds` tab & section)
  - Flexible scheduling: pick multiple times of day (`Morning 08:00`, `Noon 13:00`, `Evening 20:00`, `Bedtime 22:00`, or any custom time) and choose specific days of the week (e.g. Monday only or every day)
  - **Temporary Course Mode (`Temporary course` toggle):** Ideal for short-term illness or antibiotics (quick `3`, `5`, `7`, `10`, `14` day presets or custom start/end dates) — shows live progress (`Day X of Y`), stops appearing in daily schedules automatically after the end date, and stops reminders once completed
  - **100% Offline Android Notifications (`AlarmManager`):** Native Kotlin pre-dose reminder scheduler (defaults to **20 minutes before** each dose, configurable from exact time up to 60 min before) with automatic reboot recovery (`BOOT_COMPLETED`) and strictly zero `INTERNET` permission
  - **SQLite Schema v4 & JSON Backup v4:** Added `MedicationItems` and `MedicationLogs` tables with automatic v1–v3 migration and full JSON v4 export/import round-trip compatibility
  - **Full Localization:** Complete English, Slovak, and German translations for all medication schedules, temporary courses, and reminder notifications

## [2.8.0] - 2026-12-19

### Added
- **Optional Profile Setup (Name & Gender):**
  - First-time onboarding (dedicated Step 2) and **Settings → Profile** now let users optionally enter their name (used for a personal greeting on Home) and gender (`Prefer not to say`, `Female`, `Male`, `Other`) — stored 100% locally on device
  - Complete English, Slovak, and German translations for the profile fields and editor

## [2.7.0] - 2026-12-19

### Changed
- **Streamlined 4-Tab Bottom Navigation Bar & Dedicated `More` Hub:**
  - Simplified the bottom navigation bar from 6 crowded tabs down to **4 clean, spacious destinations**: **Home**, **Journal**, **Analytics**, and **More**
  - Added a flat Material 3 Expressive **More** screen (`MoreScreen`) organizing all secondary tools into three hairline-divided groups:
    - **Explore:** History & Calendar (with live entry count) and Activity Ideas (with today's live balance summary)
    - **Customize & catalogs:** Manage Daily Habits, Food & Snack Database, and Quick Theme & Colors switcher
    - **App & preferences:** Full Settings, Privacy & Data, and About Daylog
  - Nested `/more/history`, `/more/ideas`, and `/more/settings` inside the `More` branch with automatic smooth slide transitions, Back navigation, and legacy route redirects (`/history`, `/ideas`, `/settings`) so Home shortcuts and Android Home Widgets keep working seamlessly
  - Added full English, Slovak, and German translations for the new `More` tab and menu sections

## [2.6.0] - 2026-12-17

### Changed
- **Complete True-Flat Canvas Redesign Across Every Screen:**
  - Eliminated card-on-card boxing across the entire app: `ExpressiveSurface` and `ExpressiveGroup` now render directly on the clean flat canvas separated by crisp `1px` hairline dividers (`FlatSectionDivider`) with zero drop shadows or gray card stacks
  - **Home (`DashboardScreen`):** Rebuilt into an editorial flat dashboard featuring a streamlined Today status bar directly on canvas, a cross-divided 2×2 hairline metrics grid (`FlatCrossGrid` — Mood, Sleep, Water, Energy), circular 7-day timeline dots, inline weekly stats, and full-width flat entry rows
  - **Daily Journal (`JournalScreen`):** Rebuilt into a distraction-free, full-width flat notebook with hairline-separated sections and edge-to-edge Android 16 wavy sliders for Sleep, Hydration, Weight, and Height
  - **Ideas, History, Analytics & Settings:** Replaced boxed KPI cards and chart frames with hairline-divided `FlatCrossGrid` summaries, full-width canvas charts, borderless calendar/detail views, and flush-aligned flat Settings rows

## [2.5.0] - 2026-12-17

### Changed
- **App-Wide Flat Material 3 Expressive Layout Overhaul:**
  - Removed card borders, drop shadows, and nested inner boxes across the entire app (`ExpressiveSurface` now borderless & flat with `elevation: 0`, `ExpressiveGroup` redesigned into a single unified flat tonal surface with crisp inset hairline dividers, borderless tonal chips & zero-elevation buttons/dialogs/sheets)
  - Replaced the raised floating bottom dock in `AppShell` with a sleek, edge-to-edge flat Material 3 bottom navigation bar with a subtle top hairline and pill active indicator — giving more breathing room to content across Light, Dark, and AMOLED Pure Black themes
  - Streamlined **Home** (`DashboardScreen`), **Daily Journal** (`JournalScreen`), **Activity Ideas**, **History**, **Analytics**, **Settings**, and **First-Time Setup** with tighter vertical rhythm, cleaner editorial headers, borderless 2×2 bento tiles, and zero visual clutter

## [2.4.2] - 2026-12-16

### Improved
- **Material 3 Expressive Wavy Sliders (`ExpressiveWavySlider`):** Upgraded all 4 Daily Journal sliders (Sleep, Hydration, Weight, Height) with Android 16-inspired Material 3 Expressive wavy active tracks, crisp vertical pill handle thumbs, clean breathing gaps, and straight inactive tracks with end-stop indicator dots

## [2.4.1] - 2026-12-16

### Fixed
- **Exact-Value Dialog Controller Lifecycle (`HydrationSectionEditor`, `BodyMeasurementsSectionEditor`):** Moved `TextEditingController` ownership inside dedicated `StatefulWidget` dialogs so closing an exact hydration, weight, or height input dialog never throws `A TextEditingController was used after being disposed` during the exit animation

## [2.4.0] - 2026-12-16

### Added & Improved
- **Sleep-Style Expressive Sliders for Hydration, Weight & Height in Daily Journal:**
  - Replaced raw text fields for **Hydration**, **Weight**, and **Height** with the same tactile Material 3 Expressive slider design used for Sleep — featuring large tabular value displays, fine `-` / `+` tonal buttons, quick preset/increment chips, and tap-to-type exact value entry across metric (`ml`, `kg`, `cm`) and imperial (`fl oz`, `lb`, `ft/in`) units
  - **Smart Previous-Day Slider Default for Weight & Height:** When you record your weight or height on a previous day, the slider on the next day automatically rests at that exact previous value with a 1-tap confirmation pill — making daily logging effortless while strictly keeping unlogged days blank until you interact

## [2.3.0] - 2026-12-14

### Added
- **Book Reading Tracker (SQLite Schema v3, Journal, Analytics, History & Home):**
  - Add any book with its title and total page count directly inside the Daily Journal (new **Reading** focus chip and dedicated book section)
  - Log which page you reached each day via an interactive page picker with live `%` wavy progress preview, quick `+10` / `+25` bumps, or instant **Finished** shortcut
  - Track reading progress in **Analytics** (new **Reading** filter chip + section in **All**): per-book progress bars, completion `%`, pages remaining, total pages read in the selected period, a **Pages read per day** bar chart, and per-book **Page progression** line charts with honest missing-data gaps
  - Includes a compact **Currently reading** card on Home, book-title search & reading badges in History, full **EN / SK / DE** localization, and full **JSON v3 Backup/Import** round-trip support

### Changed
- **Smooth Material 3 Expressive Sliding Animations:** Replaced instant tab swaps in `AppRouter` / `AppShell` with directional horizontal slide + subtle scale & fade transitions (`AnimatedBranchContainer`), added horizontal Shared-Axis slide transitions (`buildExpressiveSlidePage`) for pushed detail & settings pages, and added smooth directional `ExpressiveSlideSwitcher` card transitions across Journal focus tabs, Analytics categories/periods, and History views

## [2.2.0] - 2026-12-14

### Changed
- **Material 3 Expressive First-Time Setup Redesign (`SetupGuideScreen`):** Completely reimagined the 4-step onboarding experience with organic painted hero banners, animated multi-pill step indicators + wavy progress bar, a floating rounded bottom action dock, tactile `EN / SK / DE` language cards, a live real-time theme & AMOLED mini-preview on Step 2, spring-pressable Activity Ideas cards, and icon-badged starter habits

### Fixed
- **Color Theme Swatch Fill (`ThemePalettePicker`):** Fixed an issue where the 6 color palette swatches (Forest, Ocean, Terracotta, Indigo, Sage, Amber) rendered empty/unfilled inside Settings, Quick Theme Sheet, and First-Time Setup due to zero-width `ColoredBox` layout collapse — replaced with a custom diagonal two-tone circular painter (`CustomPaint`) with active pill highlight and elevated checkmark badge

## [2.1.0] - 2026-12-14

### Added
- **Expanded Android Home Screen Widget Suite (4 Native Material 3 Widgets):** Added 3 brand-new home screen widgets alongside Today Summary (`4×2`), all supporting Android 12+ Monet wallpaper colors, Light/Dark themes, and App Lock privacy masking:
  - **Quick Hydration (`2×2`):** Compact daily water total with instant offline **`+250 ml`** and **`+500 ml`** (or `+8 fl oz` / `+16 fl oz`) buttons
  - **Quick Mood (`4×1`):** 5 neutral mood buttons right on your Android home screen — tap any mood to log offline immediately and sync cleanly into local SQLite
  - **Energy & Habits (`4×2`):** At-a-glance rough food intake, activity burn, and daily habit progress with 1-tap shortcuts to **Activity Ideas** (`/ideas`) and **Log today** (`/journal`)
- **Cross-Widget Live Sync & 1-Tap Pinning in Settings:** Tapping water or mood on any widget instantly updates all placed Daylog widgets together, and *Settings → Home screen widget* now lets you pin each of the 4 widgets directly in one tap (EN / SK / DE)

## [2.0.0] - 2026-12-13

### Highlights (Major Milestone Release)
Daylog **2.0.0** consolidates the complete Material 3 Expressive experience — 6 custom color themes + AMOLED Pure Black dark mode, native Android Home Screen Widget with Monet colors & offline `+250 ml` logging, salted-PIN & Biometric App Lock, weight-adjusted MET calorie estimates, offline **EN / SK / DE** localization, Activity Ideas, 4-step First-Time Setup Guide, and 100% from-source SQLite — with critical privacy, data-safety, and localization fixes.

### Fixed & Hardened
- **Strict Zero-Cloud Android Backup (`AndroidManifest.xml`):** Explicitly disabled Android Auto Backup (`android:allowBackup="false"`, `android:fullBackupContent="false"`) so your local SQLite journal and salted PIN hash are never uploaded to cloud backups by the OS
- **Unsaved Journal Changes Protection:** Switching dates or navigating back on a standalone entry page while edits are unsaved now asks for confirmation (*Discard unsaved changes?*) instead of silently losing input
- **Crash-Safe Atomic SQLite Backup Validation & Restore:** SQLite backup validation now runs on an isolated temporary copy (never modifying the user's original backup file), and restoring stages the file before closing and atomically swapping `daylog.sqlite`
- **Home Screen Widget Midnight Rollover Sync:** Resuming Daylog after midnight now immediately refreshes the Android Home Screen Widget snapshot for the new day even when the app remained warm in memory
- **Complete Localization Pass (`EN` / `SK` / `DE`):** Localized all remaining dialogs and snackbars across Backup/Import/Restore, Daily Journal validation, Food Picker, Habits Manager, and Food Catalog

## [1.10.0] - 2026-12-13

### Added
- **6 Custom Material 3 Expressive Color Themes (`AppColorTheme`)**: Choose from **Forest**, **Ocean**, **Terracotta**, **Indigo**, **Sage**, and **Amber** via a visual two-tone swatch picker in Settings, First-Time Setup, and a new **Quick Theme Sheet** right in the Home header — tapping any palette switches live immediately
- **AMOLED Pure Black Dark Mode**: Optional true `#000000` OLED dark background with subtle elevated tonal containers under *Settings → Appearance & language* and the Quick Theme Sheet
- **1-Tap Home Mood Check-In**: Log today's mood in a single tap straight from Home whenever today's mood hasn't been recorded yet
- **Quick-Jump Settings Navigation**: Added one-tap section chips (`Units`, `Journal`, `Security`, `Widget`, `Backup`) at the top of Settings to jump straight to any preference without scrolling

### Changed
- **Refined Material 3 Expressive Polish**: Cleaner compact Settings layout with distinct semantic icon badges for every section, softer floating dock elevation in `AppShell`, and sharper list typography across all screens

## [1.9.0] - 2026-12-13

### Added
- **Android Home Screen Widget (Material 3 Expressive + Monet Dynamic Color)**: Native resizable home screen widget displaying today's hydration, mood, activity duration, and habit progress — automatically adapting to Android 12+ Material You wallpaper colors (with Daylog Forest Green light/dark theme on Android 7–11)
- **One-Tap Offline Water Logging & Deep Link**: Tap **`+250 ml`** (or **`+8 fl oz`**) directly from the Android home screen even while Daylog is closed — the widget updates immediately and syncs cleanly into local SQLite on next launch/resume, and tapping **Log today** opens today's Daily Journal (still protected by App Lock when enabled)
- **Home Screen Widget Controls in Settings**: Added a **Home screen widget** section in Settings with one-tap widget pinning (`requestPinAppWidget` on Android 8+) and a **Hide details when App Lock is on** privacy toggle, fully localized in **English**, **Slovenčina**, and **Deutsch**

## [1.8.0] - 2026-12-12

### Added
- **App Lock (4-Digit PIN + Biometrics)**: Protect your private Daylog journal locally with a 4-digit PIN (stored strictly offline as a randomly salted SHA-256 hash — never plaintext) and optional Fingerprint/Face unlock (`local_auth`). Automatically locks on launch and whenever Daylog moves to the background, with controls under *Settings → Security* to enable, disable, toggle biometrics, or change your PIN
- **Weight-Adjusted Activity Burn Estimates (Neutral MET Scaling)**: Rough physical activity burn estimates and Activity Ideas durations now optionally scale using your latest logged body weight (`MET × weight_kg`, calibrated to a 70 kg reference and toggleable under *Settings → Journal*). Stays strictly neutral with clear non-medical approximate disclaimers and zero ideal-weight judgments

## [1.7.0] - 2026-12-12

### Added
- **Multi-Language Translation System (`EN` / `SK` / `DE`)**: Built-in offline localization engine (`AppLocalizations`) with full support for **English** (default), **Slovenčina** (Slovak), and **Deutsch** (German), including locale-aware Material widgets and date formatting via `flutter_localizations` & `intl`
- **Language Picker in First-Time Setup Guide**: Step 1 of the onboarding wizard now asks for your preferred language (defaulting to **English**) and translates the entire setup guide live on selection
- **Live Language Switcher in Settings**: Switch between **English**, **Slovenčina**, and **Deutsch** anytime under *Settings → Appearance & language*

## [1.6.0] - 2026-12-12

### Added
- **First-Time Setup Guide (`SetupGuideScreen`)**: Interactive 4-step Material 3 Expressive onboarding wizard shown on first launch (with one-tap **Skip** and live wavy progress) to configure Theme & Android Monet Dynamic Color, preferred units (`kg`/`lb`, `cm`/`ft & in`, `ml`/`fl oz`), Activity Ideas mode (`Balance`, `Extra active`, or `Off` with non-medical disclaimer), and starter/custom daily habits
- **Replay Setup Guide in Settings**: Added a **First-time setup guide** entry under *Privacy & app info* in Settings so preferences and starter habits can be reviewed anytime

## [1.5.0] - 2026-12-12

### Added
- **Activity Ideas Navigation Tab (`Ideas`)**: New bottom-navigation destination that suggests approximate physical activities (sport type, effort level, and rounded duration) based on today's logged food & snacks while automatically subtracting physical activity already recorded today
- **Configurable Activity Ideas Modes in Settings**: Choose between **Balance** (roughly match logged intake, `~0` net), **Extra active** (add an optional `-100`, `-200`, or `-300 kcal` active margin), or **Off** (hides the `Ideas` tab from navigation completely)
- **One-Tap Suggestion Logging & Effort Filter**: Filter movement options by effort (`Recommended pace`, `Light`, `Moderate`, `Vigorous`) and tap **Log** on any suggestion to pre-fill and save directly to today's journal, accompanied by a clear non-medical approximate disclaimer

## [1.4.0] - 2026-12-12

### Added
- **Distinct Semantic Category Colors (`SectionColors`)**: Every journal category now has its own harmonious light/dark Material 3 Expressive color identity across Daily Journal, Home, History, Analytics, and Settings:
  - **Hydration / Water** — Ocean Blue
  - **Physical Activity / Sport** — Emerald Green
  - **Food & Snacks** — Warm Terracotta Orange
  - **Sleep** — Calm Indigo
  - **Mood** — Warm Amber (plus per-mood accents)
  - **Daily Habits** — Crisp Teal
  - **Body Measurements** — Neutral Slate
  - **Personal Notes** — Soft Rose

## [1.3.0] - 2026-12-12

### Added
- **Material 3 Expressive Loading Screen & Indicators**: Added an animated branded startup loading screen (`DaylogLaunchOverlay`), Android 16-inspired morphing scalloped `ExpressiveLoadingIndicator`, wavy `ExpressiveWavyProgress` bars, and tactile spring press feedback (`ExpressiveTapScale`)
- **One-Tap Quick Logging on Home**: Added quick-log action pills (`+250 ml`, `+ Food`, `+ Activity`) directly below the Home hero card so meals, snacks, water, and movement can be logged in a single tap
- **Focused Daily Journal Tabs**: Added category focus chips (`All`, `Check-in`, `Food`, `Activity`, `Habits & Notes`) with a wavy completion progress bar so users can jump straight to what they want to log without scrolling

### Changed
- **Floating Material 3 Expressive Navigation Dock**: Redesigned compact bottom navigation into a floating rounded pill dock with spring-animated indicators and haptic selection feedback
- **Redesigned Home Layout**: Added a 2×2 today bento overview grid (Mood, Sleep, Hydration, Energy), an interactive 7-day rhythm strip where tapping any day opens its journal entry, and a branded greeting header
- **Polished History, Analytics & Settings**: Upgraded calendar selection animations, added color-coded tonal 2×2 overview tiles and wavy habit progress bars in Analytics, and added a branded summary banner at the top of Settings

## [1.2.0] - 2026-12-12

### Changed
- **UI Clarity & Visual Hierarchy Overhaul**:
  - Added consistent tinted icon badges (`ExpressiveIconBadge`), clearer section headers, and subtle hairline borders on surface containers for crisp separation in both light and dark themes
  - Organized **Daily Journal** into clear chapters (`Daily check-in`, `Food & movement`, `Habits, body & notes`) with a live horizontal summary strip at the top and live status subtitles on every section
  - Decluttered **Home** with structured 7-day metric tiles and clean icon-metric badges in recent entries instead of truncated dot-separated text
  - Enhanced **History** with structured food and activity report tiles and added food name/note matching to history search
  - Added **Analytics** category filter chips (`All`, `Sleep`, `Activity & Energy`, `Mood`, `Habits & Body`) and a spacious 2×2 overview tile grid
  - Unified **Settings** rows with consistent icon badges for effortless scanning

## [1.1.1] - 2026-12-12

### Fixed
- Fixed a `TextEditingController` lifecycle exception (`used after being disposed`) when dismissing the Add/Edit food item and Add/Edit habit dialogs during Android exit and soft-keyboard animations by moving dialog controllers into dedicated stateful dialog widgets

## [1.1.0] - 2026-12-12

### Added
- **Offline Food & Snack Database**: Local SQLite catalog seeded with 24 everyday foods and snacks, with full support for adding, editing, and archiving custom items from both the Daily Journal picker and Settings (`schemaVersion = 2` with automatic migration from v1)
- **Daily Food & Snack Logging**: Pick items from your local food list, choose serving quantities (`0.5×`, `1×`, `1.5×`, `2×`, or custom), and log approximate calorie intake per day
- **Activity Calorie Burn Estimates**: Automatic rough calorie burn estimates for each physical activity based on type, duration, and optional effort level, with optional custom override
- **Daily Energy Estimate Summary & Analytics**: Neutral intake, activity burn, and estimated net overview across Daily Journal, History, Home, and a new **Energy estimates** chart in Analytics (never zero-filling unrecorded days), paired with a clear non-medical approximate estimate disclaimer everywhere calorie figures appear
- **Backup v2 Support**: JSON export/import now preserves custom food catalog entries, daily food logs, and activity burn estimates while staying backward-compatible with v1 exports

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

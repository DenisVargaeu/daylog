# Security & Privacy Policy

## Supported Versions

Security, privacy, and data-integrity updates are provided for the latest official **GitHub Release** of Daylog:

| Version | Supported |
| --- | --- |
| `3.6.x` (Latest) | ✅ Yes |
| `< 3.6.0` | ❌ No — please update to the latest release |

Official releases are published directly on [GitHub Releases](https://github.com/DenisVargaeu/daylog/releases) (with automatic Android updates via [Obtainium](https://github.com/ImranR98/Obtainium); Google Play distribution is planned by the end of 2027).

---

## Privacy & Security Architecture

Daylog is built from the ground up as a **100% offline-first, privacy-first** Android application:

- **Zero Network Access:** `AndroidManifest.xml` declares **no `android.permission.INTERNET`**. Daylog cannot transmit journal entries, analytics, crash logs, or telemetry over the network. Both CI (`.github/workflows/ci.yml`) and `scripts/verify_release_apks.sh` enforce an automated `aapt2 dump permissions` gate on release APKs.
- **Zero OS Cloud Backup:** `android:allowBackup="false"` and `android:fullBackupContent="false"` are explicitly enforced so Android never uploads your private SQLite journal or lock preferences to third-party cloud backups.
- **Local App Lock (UI Access Barrier) & Biometrics:**
  - Users can configure either a **4-digit** (10,000 combinations) or **6-digit** (1,000,000 combinations) numeric PIN. PINs are never stored in plaintext.
  - PINs are derived locally using RFC 2898 **PBKDF2-HMAC-SHA256** (`100,000` iterations, random 16-byte CSPRNG salt, 32-byte derived key, constant-time verification) and stored in self-describing format (`pbkdf2_sha256$<iterations>$<hex>`). Corrupted or tampered stored verifiers — including out-of-range iteration counts outside `[1,000 .. 1,000,000]` — fail closed immediately without CPU exhaustion.
  - Legacy pre-`v3.1.3` salted SHA-256 PIN verifiers remain accepted for backward compatibility and are transparently upgraded in-place to PBKDF2-HMAC-SHA256 on the first successful unlock.
  - Repeated wrong PIN attempts trigger a **restart-persistent** escalating local cooldown stored in `SharedPreferences` (30 s after 5 wrong attempts, 60 s after 8, 5 min after 10).
  - Optional Fingerprint / Face unlock delegates entirely to Android's native `BiometricPrompt`. Daylog never accesses, reads, or stores biometric templates or raw sensor data.
  - When both App Lock and **Hide details when App Lock is on** are enabled, all 4 Android Home Screen Widgets and 5 Quick Settings Tiles mask personal metrics (`•••`).
- **Clear Distinction — App Lock vs. Database Encryption at Rest:**
  - **App Lock is a local UI access barrier only** — it protects against casual on-device access when someone picks up your unlocked phone, and masks widgets/tiles.
  - **Enabling App Lock does NOT separately encrypt the SQLite database file (`daylog.sqlite`).** Inside the device, `daylog.sqlite` is protected by Android's application sandbox and hardware-backed **File-Based Encryption (FBE)** while your device is locked, but is not additionally wrapped in SQLCipher or application-layer database encryption (an attacker with root/physical unlocked sandbox access could read `daylog.sqlite` directly).
  - Application-layer encryption for sensitive SQLite data is tracked as a future security consideration.
- **From-Source SQLite & Integrity:**
  - Daylog compiles unmodified Public Domain **SQLite `3.52.0`** (`third_party/sqlite3/sqlite3.c`) directly from C source via Android NDK — shipping zero prebuilt third-party native database binaries.
  - `PRAGMA foreign_keys = ON` and 9 secondary foreign-key indexes are enforced on every open, and `AppDatabase.checkIntegrity()` exposes `PRAGMA quick_check` for structural verification.
- **Offline `.dlmod` Extension Modules (Data-Only Security Model):**
  - `.dlmod` packs (`format: "daylog.module"`, `schemaVersion: 1`) are **100% static UTF-8 JSON data** — zero scripts, zero bytecode, zero executable code, and zero network fetching.
  - Both Android `ACTION_VIEW` streaming ingestion and Dart parsing strictly enforce a **2 MB maximum file size**, **max 300 items per category**, numeric bounds validation, and mandatory non-empty `en`, `sk`, and `de` translations.
  - Official packs are maintained in the open-source companion repository [DenisVargaeu/daylog-modules](https://github.com/DenisVargaeu/daylog-modules) and validated in CI.
- **Hardware Sensors & Optical / BLE Heart Rate (Strictly On-Device):**
  - Camera PPG pulse checks compute RGB region-of-interest averages strictly in RAM — zero images or video frames are saved.
  - Bluetooth LE Heart Rate (`0x180D` / `0x2A37`) declares `BLUETOOTH_SCAN` with `neverForLocation` on Android 12+ (zero location permission required) and communicates locally with paired/broadcasting watches and chest straps only.
  - Hardware step counting (`TYPE_STEP_COUNTER`) and Screen Time (`UsageStatsManager`) are 100% optional and never leave the device.
- **Crash-Safe Backups, Encrypted `.dlbak` & Restores:**
  - **Password-Protected Encrypted `.dlbak` Backups (v3.6.0+):** Optional local encrypted export/restore (`daylog-backup-YYYY-MM-DD.dlbak`) using gzip-compressed JSON v9 encrypted with **FIPS-197 AES-256-CTR**, **PBKDF2-HMAC-SHA256** (`200,000` iterations, bounded `[10,000 .. 1,000,000]`, random 16-byte CSPRNG salt, 64-byte split key), and **Encrypt-then-MAC (`HMAC-SHA256`)** with constant-time verification — running in a background isolate with zero extra native dependencies. Ideal for safely archiving backups off-device or moving to a new phone.
  - Plaintext JSON (`schemaVersion 9`, backward-compatible with `v1–v9`) and raw SQLite (`.sqlite` via `VACUUM INTO`) backups remain available for direct inspection and portability, created only on explicit user action.
  - SQLite restore validation runs against an isolated temporary copy (never mutating the original backup file) and swaps `daylog.sqlite` atomically.
  - **Important:** Plaintext JSON and `.sqlite` exports are **unencrypted** — use **Encrypted Backup (`.dlbak`)** whenever storing a backup in cloud storage or transferring it off-device.

---

## Verifying Official Release APKs

Every official GitHub Release publishes per-ABI and universal APKs:

- `daylog-vX.Y.Z-arm64-v8a.apk` *(recommended for modern 64-bit Android phones)*
- `daylog-vX.Y.Z-armeabi-v7a.apk`
- `daylog-vX.Y.Z-x86_64.apk`
- `daylog-vX.Y.Z-universal.apk`

All official APKs are signed locally by Denis Varga with the same persistent release certificate (since `v1.0.1`) and verified before upload via `./scripts/verify_release_apks.sh`, shipping with published SHA-256 checksums on GitHub Releases and the website.

Before installing, you can verify both the APK checksum and signing certificate locally (example using `v3.6.0`):

```bash
# 1. Verify file SHA-256 matches the checksum published on GitHub Releases / docs
sha256sum daylog-v3.6.0-arm64-v8a.apk

# 2. Verify APK signing certificate
apksigner verify --print-certs daylog-v3.6.0-arm64-v8a.apk
```

Expected **Signing Certificate SHA-256**:

```text
0a6257a0a0381b150e848353bdc3fd534c636304036d190bad98fe3737d9f1db
```

You can also confirm that the APK requests zero internet permission:

```bash
aapt2 dump permissions daylog-v3.6.0-arm64-v8a.apk
```

---

## Reporting a Vulnerability

If you discover a security, privacy, or data-integrity issue (for example: App Lock bypass, backup/import or `.dlmod` parsing bugs, unintended data exposure in widgets/tiles or exports, or database corruption), please report it responsibly instead of opening a public issue:

1. Use **GitHub Private Vulnerability Reporting** (`Security → Advisories → Report a vulnerability` on this repository), or contact the maintainer privately via [https://denisvarga.eu](https://denisvarga.eu).
2. Include a clear description of the issue, reproduction steps, affected Daylog & Android version, and potential impact.
3. Please allow reasonable time for investigation and a fix before public disclosure.

Thank you for helping keep Daylog safe, private, and trustworthy.

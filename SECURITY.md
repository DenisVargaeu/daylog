# Security & Privacy Policy

## Supported Versions

Security, privacy, and data-integrity updates are provided for the latest official **GitHub Release** of Daylog:

| Version | Supported |
| --- | --- |
| `2.15.x` (Latest) | ✅ Yes |
| `< 2.15.0` | ❌ No — please update to the latest release |

Official releases are published exclusively on [GitHub Releases](https://github.com/DenisVargaeu/daylog/releases) (and can be auto-updated via [Obtainium](https://github.com/ImranR98/Obtainium)).

---

## Privacy & Security Architecture

Daylog is built from the ground up as a **100% offline-first, privacy-first** Android application:

- **Zero Network Access:** `AndroidManifest.xml` declares **no `android.permission.INTERNET`**. Daylog cannot transmit journal entries, analytics, crash logs, or telemetry over the network.
- **Zero OS Cloud Backup:** `android:allowBackup="false"` and `android:fullBackupContent="false"` are explicitly enforced so Android never uploads your private SQLite journal or lock preferences to third-party cloud backups.
- **Local App Lock & Biometrics:**
  - When enabled, your 4-digit PIN is never stored in plaintext. It is hashed locally with a random 16-byte cryptographic salt using **SHA-256**.
  - Optional Fingerprint / Face unlock delegates entirely to Android's native `BiometricPrompt`. Daylog never accesses, reads, or stores biometric templates or raw sensor data.
  - When both App Lock and **Hide details when App Lock is on** are enabled, all 4 Android Home Screen Widgets mask personal metrics.
- **From-Source SQLite:** Daylog compiles unmodified Public Domain **SQLite `3.52.0`** (`third_party/sqlite3/sqlite3.c`) directly from C source via Android NDK — shipping zero prebuilt third-party native database binaries.
- **Crash-Safe Backups & Restores:**
  - Exported JSON (`schemaVersion 5`) and SQLite (`.sqlite`) backups are created only on explicit user action and saved wherever the user chooses.
  - SQLite restore validation runs against an isolated temporary copy (never mutating the original backup file) and swaps `daylog.sqlite` atomically.
  - Users are responsible for protecting any backup files they export or share outside the app.

---

## Verifying Official Release APKs

Every official GitHub Release APK (`daylog-vX.Y.Z-android.apk`) is signed locally by Denis Varga with the same persistent release certificate (since `v1.0.1`) and ships with a published SHA-256 file checksum.

Before installing, you can verify both the APK checksum and signing certificate locally:

```bash
# 1. Verify file SHA-256 matches the checksum published on GitHub Releases / docs
sha256sum daylog-v2.15.0-arm64-v8a.apk

# 2. Verify APK signing certificate
apksigner verify --print-certs daylog-v2.15.0-arm64-v8a.apk
```

Expected **Signing Certificate SHA-256**:

```text
0a6257a0a0381b150e848353bdc3fd534c636304036d190bad98fe3737d9f1db
```

You can also confirm that the APK requests zero internet permission:

```bash
aapt2 dump permissions daylog-v2.15.0-arm64-v8a.apk
```

---

## Reporting a Vulnerability

If you discover a security, privacy, or data-integrity issue (for example: App Lock bypass, backup/import parsing bugs, unintended data exposure in widgets or exports, or database corruption), please report it responsibly instead of opening a public issue:

1. Use **GitHub Private Vulnerability Reporting** (`Security → Advisories → Report a vulnerability` on this repository), or contact the maintainer privately via [https://denisvarga.eu](https://denisvarga.eu).
2. Include a clear description of the issue, reproduction steps, affected Daylog & Android version, and potential impact.
3. Please allow reasonable time for investigation and a fix before public disclosure.

Thank you for helping keep Daylog safe, private, and trustworthy.

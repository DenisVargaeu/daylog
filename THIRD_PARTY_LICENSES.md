# Third-Party Licenses & Attributions

**Daylog** itself is licensed under the [MIT License](LICENSE) (`Copyright (c) 2026 Denis Varga`).

Daylog builds on open-source software and Public Domain components listed below. Every direct dependency is open source and ships with zero proprietary tracking or advertising SDKs.

---

## Vendored Native Source

| Component | Version | License | Location |
| --- | --- | --- | --- |
| **SQLite** (C Amalgamation) | `3.52.0` | **Public Domain** | `third_party/sqlite3/sqlite3.c`, `sqlite3.h` |

SQLite is compiled directly from unmodified Public Domain C source via the Android NDK during the build (`hooks.user_defines.sqlite3` in `pubspec.yaml`).

---

## Direct Flutter & Dart Dependencies

| Package | License | Purpose |
| --- | --- | --- |
| [Flutter SDK](https://flutter.dev) | BSD-3-Clause | Cross-platform UI framework |
| [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) | MIT | Reactive state management |
| [go_router](https://pub.dev/packages/go_router) | BSD-3-Clause | Declarative navigation & shell routing |
| [drift](https://pub.dev/packages/drift) | MIT | Type-safe reactive SQLite persistence |
| [sqlite3](https://pub.dev/packages/sqlite3) | MIT | Dart FFI bindings for from-source SQLite |
| [dynamic_color](https://pub.dev/packages/dynamic_color) | Apache-2.0 | Android 12+ Monet wallpaper dynamic color |
| [fl_chart](https://pub.dev/packages/fl_chart) | MIT | Offline analytics charts |
| [shared_preferences](https://pub.dev/packages/shared_preferences) | BSD-3-Clause | Local preference storage |
| [path_provider](https://pub.dev/packages/path_provider) | BSD-3-Clause | Application-private storage paths |
| [path](https://pub.dev/packages/path) | BSD-3-Clause | Cross-platform path manipulation |
| [intl](https://pub.dev/packages/intl) | BSD-3-Clause | Offline date and number formatting |
| [collection](https://pub.dev/packages/collection) | BSD-3-Clause | Collection utilities |
| [crypto](https://pub.dev/packages/crypto) | BSD-3-Clause | Local salted SHA-256 PIN hashing |
| [local_auth](https://pub.dev/packages/local_auth) | BSD-3-Clause | Native Android `BiometricPrompt` unlock |
| [file_picker](https://pub.dev/packages/file_picker) | MIT | Local JSON / SQLite backup import picker |
| [share_plus](https://pub.dev/packages/share_plus) | BSD-3-Clause | User-initiated local backup export/share |
| [package_info_plus](https://pub.dev/packages/package_info_plus) | BSD-3-Clause | Runtime app version metadata |

---

## Android Native Libraries

| Library | License | Purpose |
| --- | --- | --- |
| AndroidX (`core`, `appcompat`, `biometric`, `fragment`) | Apache-2.0 | Native Android support & Material 3 home screen widgets |

You can also view full runtime licenses directly inside Daylog under **Settings → About → Open-source licenses**.

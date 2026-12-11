# SQLite Amalgamation Source

This directory contains the unmodified upstream SQLite C amalgamation source code so Daylog compiles `libsqlite3.so` completely from source via the `sqlite3` Dart native build hook (`pubspec.yaml` `hooks.user_defines.sqlite3`), avoiding any prebuilt native binary downloads during Android, Linux, CI, or F-Droid builds.

- **Upstream version:** SQLite 3.52.0 (`sqlite-amalgamation-3520000.zip`)
- **Upstream URL:** https://sqlite.org/2026/sqlite-amalgamation-3520000.zip
- **Archive SHA-256:** `45d0fea15971dd1300e5b509f48ca134621e10d9297713b64618fbca21b325fa`
- **`sqlite3.c` SHA-256:** `a503acc9fe98f628eed36eb2aa2116a26f2541270d757f9b7cdbc2f19eb72b8f`
- **`sqlite3.h` SHA-256:** `37537d6131c1d2e507b34a6cee5590e27cedb7d82f543f257afbc72c0cbbcc22`
- **License:** Public Domain (https://sqlite.org/copyright.html)

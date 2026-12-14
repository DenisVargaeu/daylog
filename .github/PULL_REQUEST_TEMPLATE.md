## Summary
Describe the changes in this pull request and why they are needed.

## Verification Checklist
- [ ] `dart format --output=none --set-exit-if-changed .` passes with 0 changes
- [ ] `flutter analyze` passes with zero issues
- [ ] `flutter test` passes (including localization parity and unit/widget tests)
- [ ] Updated all 3 languages (`EN`, `SK`, `DE`) if user-facing strings were added/changed
- [ ] Verified in Light, Dark, and AMOLED Pure Black modes (if UI changed)
- [ ] Updated Drift schema migration + `BackupService` JSON round-trip (if DB tables changed)
- [ ] Preserves zero `INTERNET` permission, `allowBackup="false"`, from-source SQLite, and missing-data integrity

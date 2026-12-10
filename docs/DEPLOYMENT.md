# Deployment & Release Status — TaskNext

This document records the **current verified build state** and what remains before any store release. Nothing here has been signed for production, uploaded, or published.

## 1. Current Build State (verified Phase 13)

| Artifact | Command | Status |
|---|---|---|
| Debug APK | `flutter build apk --debug` | Builds; used for all device verification |
| Profile APK | `flutter build apk --profile` | Builds (65.8 MB); used for Phase 13 measurements |
| Release APK | `flutter build apk --release` | Builds (47.4 MB) — **signed with debug keys** |
| Release AAB | `flutter build appbundle --release` | Not yet built/verified |

Release merged manifest verified: **no permissions**, `allowBackup="false"`, `dataExtractionRules` present, no `debuggable` flag.

## 2. Repository & CI State

- Remote: `https://github.com/asib-research/TaskNext.git`, default branch `main`.
- CI (`.github/workflows/ci.yml`): triggers on push/PR to `main` + manual dispatch; pinned Flutter 3.50.2 via `subosito/flutter-action`; gates = pub get, generated-code drift check, format, analyze, `flutter test --coverage`, LCOV artifact upload. Hosted execution status is reported in TESTING.md §9 — do not assume green until a run is observed.

## 3. Pending Before Release (Phase 16 scope)

- **Application identifiers** — `com.example.task_next` (Android) / `com.example.taskNext` (iOS) are placeholders; final IDs require approval.
- **Production signing** — generate upload keystore, `key.properties` (git-ignored), wire `signingConfigs`; never commit credentials.
- **AAB build + validation** — `flutter build appbundle --release`, bundletool/APK analyzer check.
- **Play Console preparation** — store listing, privacy policy, Data Safety form (backup exclusion documented in TD-17), content rating, screenshots (assets now exist under `docs/screenshots/`).
- **Dependency advisory recheck** — no automated advisory scan has been run; recheck all deps before submission.
- **iOS** — no macOS verification performed; iOS release is out of scope unless a Mac environment is provided.

## 4. Explicit Non-Claims

- The debug-signed release APK is **not** a production artifact.
- No Google Play upload, review, or publication has occurred.
- Android backup exclusion is configuration-verified, not transfer-tested on physical devices.
- iOS backup behavior is unverified.

## 5. Rollback / Maintenance Notes

- All persistence is a single Hive box; uninstalling the app deletes all data (no export in scope).
- Schema changes require new `@HiveField` ids only — see DATABASE.md §7.
- Dependency upgrades: check pub.dev age (>7 days) and rerun the full suite + integration tests.

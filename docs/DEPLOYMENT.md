# Deployment & Release Status — TaskNext

This document records the **current verified build state** and what remains before any store release. Nothing here has been signed for production, uploaded, or published.

## 1. Current Build State (verified Phase 16)

| Artifact | Command | Status |
|---|---|---|
| Debug APK | `flutter build apk --debug` | Builds; used for all device verification |
| Profile APK | `flutter build apk --profile` | Builds (65.8 MB); used for Phase 13 measurements |
| Release APK | `flutter build apk --release` | Builds (47.7 MB) — **signed with production upload key** |
| Release AAB | `flutter build appbundle --release` | Builds (47.5 MB) — signed with production upload key |

Release identity (verified via aapt2/apksigner): package `com.asibresearch.tasknext`, versionCode 1, versionName 1.0.0, targetSdk 36, compileSdk 36, minSdk 24, label `TaskNext`, ABIs arm64-v8a/armeabi-v7a/x86_64, V2 signature (upload key, cert SHA-256 `1d831d5f…611e41`).

Release-mode device verification (Phase 16, signed APK on TECNO KF8 + tablet_api36): create/update/delete CRUD via real UI interaction, task persistence across `am force-stop` + relaunch, delete-confirmation dialog, light/dark themes (system night-mode, screenshot brightness-verified on emulator), portrait/landscape rotation. Play listing metadata: `docs/PLAY_LISTING.md`.

Release merged manifest verified: **no permissions**, `allowBackup="false"`, `dataExtractionRules` present, no `debuggable` flag.

## 2. Repository & CI State

- Remote: `https://github.com/asib-research/TaskNext.git`, default branch `main`.
- CI (`.github/workflows/ci.yml`): triggers on push/PR to `main` + manual dispatch; pinned Flutter 3.50.2 via `subosito/flutter-action`; gates = pub get, generated-code drift check, format, analyze, `flutter test --coverage`, 95% non-generated coverage gate, LCOV artifact upload.
- Remote sync/hosted CI verification is **deferred to Phase 17** — the remote repository was recreated empty after an earlier verified-green run; see HANDOVER.md.

## 3. Pending Before Submission (owner actions in Play Console)

- ~~Application identifiers~~ — done: `com.asibresearch.tasknext` (Android, verified in release artifacts) and iOS bundle IDs `com.asibresearch.tasknext` / `.RunnerTests` (structural edit only — no Xcode build available).
- ~~Production signing~~ — done: upload keystore `android/app/upload-keystore.jks` + `android/key.properties` (both git-ignored); owner must back them up offline.
- ~~AAB build + validation~~ — done: `app-release.aab` built and signed; final bundletool validation optional before upload.
- **Play Console submission** — create app, enroll Play App Signing, upload AAB, complete listing/Data Safety/content rating per `docs/PLAY_LISTING.md`, supply store graphics.
- ~~Dependency advisory recheck~~ — done (Phase 16): OSV `querybatch` against all 95 locked packages → 0 known vulnerabilities.
- **iOS** — no macOS verification performed; iOS release is out of scope unless a Mac environment is provided.

## 4. Explicit Non-Claims

- The signed release artifacts are **build-verified but not store-verified** — no Google Play upload, review, or publication has occurred.
- Release-mode CRUD/persistence/themes were verified by direct UI automation on the signed APK (both devices); the full 10-case integration suite remains debug/profile-build evidence.
- AAB verified: jarsigner-valid signature (upload key), bundle structure intact, 64-bit ABIs, all `.so` LOAD segments 16 KB-aligned (Play 16 KB requirement met).
- Android backup exclusion is configuration-verified, not transfer-tested on physical devices.
- iOS backup behavior and iOS build are unverified.

## 5. Rollback / Maintenance Notes

- All persistence is a single Hive box; uninstalling the app deletes all data (no export in scope).
- Schema changes require new `@HiveField` ids only — see DATABASE.md §7.
- Dependency upgrades: check pub.dev age (>7 days) and rerun the full suite + integration tests.

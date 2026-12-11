# Installation & Development Setup — TaskNext

Verified on Windows 11 (PowerShell). All commands below were executed during development.

## 1. Prerequisites

| Requirement | Version | Notes |
|---|---|---|
| Flutter SDK | **3.50.2** stable | Pinned by `.fvmrc`; Dart **3.14.2** |
| FVM | any recent (4.x used) | Optional but recommended — enforces the pinned SDK |
| JDK | 17 | Used by the Android Gradle build |
| Android SDK | API 36 platform + build-tools | `flutter doctor` verifies |
| Git | any | CRLF warnings are cosmetic |

> **Windows note:** run all `flutter`/`dart` commands in **PowerShell or CMD**. The Git Bash Flutter wrapper fails on this machine (`shared.sh` CRLF issue, verified Phase 01).

## 2. Install the SDK

```powershell
# Option A — FVM (recommended)
# install fvm, then inside the repo:
fvm install        # reads .fvmrc -> Flutter 3.50.2
fvm flutter --version

# Option B — manual
# install Flutter 3.50.2 stable and put its bin/ on PATH
flutter --version  # must report 3.50.2 / Dart 3.14.2
```

## 3. Project Setup

```powershell
cd task_next
flutter pub get
```

Dependencies are pinned by the committed `pubspec.lock`. There are no `dependency_overrides`.

## 4. Code Generation

Hive type adapters are generated and committed (`lib/features/todo/data/models/todo_model.g.dart`, `lib/hive_registrar.g.dart`). Regenerate only after schema changes:

```powershell
dart run build_runner build --delete-conflicting-outputs
```

## 5. Devices

Verified devices used during development:

- **TECNO KF8** — physical, Android 11 (API 30), id `066622515I101039`, 720×1600 @320dpi, 90 Hz.
- **`tablet_api36` emulator** — Android 16 (API 36), id `emulator-5554`, 2560×1600 @320dpi (1280×800 dp logical).
- Any `flutter emulators` AVD works for additional coverage.

```powershell
flutter devices          # list connected devices/emulators
flutter emulators        # list available AVDs
flutter emulators --launch tablet_api36
```

For `adb` access to app-private files on debuggable builds: `adb shell run-as com.reflexit.asibtesting ...` (used for test-data injection during verification only).

## 6. Run the App

```powershell
flutter run -d 066622515I101039          # physical device
flutter run -d emulator-5554             # tablet emulator
flutter run -d windows                  # desktop (dev convenience only)
```

## 7. Test & Verify

```powershell
flutter analyze                                   # must be clean
dart format --output=none --set-exit-if-changed . # must report 0 changed
flutter test                                      # 233 tests
flutter test --coverage                           # writes coverage/lcov.info
flutter test integration_test -d <device-id>      # 10 real-Hive E2E tests
flutter build apk --debug                         # debug APK
```

See [TESTING.md](TESTING.md) for the full suite description and [TEST_CASES.md](TEST_CASES.md) for the catalog.

## 8. Android Build Notes

- `applicationId`: `com.reflexit.asibtesting`; `namespace`: `com.asibresearch.tasknext`.
- `minSdk`/`targetSdk`/`compileSdk` come from `flutter.*Version` (API 24 / 36 / 36 on this SDK).
- Release builds sign with the upload key via `android/key.properties` (git-ignored); without that file the release build fails rather than falling back to debug signing.
- `key.properties` and `*.keystore` are git-ignored; never commit credentials.

## 9. Troubleshooting (verified issues)

| Symptom | Cause | Fix |
|---|---|---|
| `shared.sh $'\r'` error running flutter in Git Bash | CRLF line endings break the FVM wrapper | Use PowerShell/CMD |
| `flutter devices` misses the phone | transient adb enumeration | Re-run `flutter devices`; confirm `adb devices` shows it |
| Gradle build slow on first run | dependency download | One-time; subsequent builds are incremental |
| `run-as` permission denied | app not debuggable | Only works on debug/profile installs |
| Tests fail with Hive lock errors | leftover temp dirs | Tests use unique `Directory.systemTemp` dirs; rerun |

## 10. What Is NOT Required

- No backend, accounts, API keys, or environment variables.
- No Firebase/Google services configuration.
- No signing keystore for development or testing.

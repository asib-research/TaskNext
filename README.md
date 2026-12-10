<p align="center">
  <img src="docs/branding/play_store_512.png" width="96" alt="TaskNext app icon">
</p>

<h1 align="center">TaskNext</h1>

<p align="center">
  <a href="https://github.com/asib-research/TaskNext/actions/workflows/ci.yml"><img src="https://github.com/asib-research/TaskNext/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
</p>

A professional, fully offline todo management application built with Flutter — created as a technical assessment demonstrating production-grade engineering: clean architecture, comprehensive testing, and release preparation.

## Overview

TaskNext lets users create, read, update, and delete personal tasks with title, optional description, and completion status. All data is stored locally in a Hive CE database — no account, no network, no cloud dependency. The app targets Android (iOS-compatible source maintained) and adapts cleanly from phones to tablets.

## Key Features

- **Full CRUD** — create, view, edit, and delete tasks with a confirmation-guarded delete flow.
- **Completion tracking** — toggle tasks complete from the list or the edit form.
- **Offline-first persistence** — Hive CE on-device storage; data survives process restarts.
- **Light, dark, and system themes** — Material 3, centralized design tokens.
- **Responsive layouts** — compact/medium/expanded breakpoints for phone and tablet, portrait and landscape, large-text scaling.
- **Unsaved-changes protection** — dirty forms warn before discarding edits.
- **Stale-form safety** — concurrent edits merge at field level; only intentionally changed fields are written.

## Screenshots

Actual captures from the running app — TECNO KF8 (Android 11) and the `tablet_api36` emulator (1280×800 dp logical).

**Mobile — light theme**

| Task list | Add task | Update task |
|---|---|---|
| ![Task list](docs/screenshots/mobile/light/list_populated.png) | ![Add task](docs/screenshots/mobile/light/add_task.png) | ![Update task](docs/screenshots/mobile/light/update_task.png) |

Empty state, delete confirmation, and landscape:

![Empty state](docs/screenshots/mobile/light/list_empty.png)
![Delete confirmation](docs/screenshots/mobile/light/delete_dialog.png)
![Landscape](docs/screenshots/mobile/light/list_landscape.png)

**Mobile — dark theme**

| Task list | Add task | Update task | Delete dialog |
|---|---|---|---|
| ![Dark task list](docs/screenshots/mobile/dark/list_populated.png) | ![Dark add task](docs/screenshots/mobile/dark/add_task.png) | ![Dark update task](docs/screenshots/mobile/dark/update_task.png) | ![Dark delete dialog](docs/screenshots/mobile/dark/delete_dialog.png) |

**Tablet — `tablet_api36` emulator** (2560×1600, landscape-native)

| Task list | Add task | Update task |
|---|---|---|
| ![Tablet list](docs/screenshots/tablet/light/list_populated.png) | ![Tablet add](docs/screenshots/tablet/light/add_task.png) | ![Tablet update](docs/screenshots/tablet/light/update_task.png) |

![Tablet dark](docs/screenshots/tablet/dark/list_populated.png)
![Tablet portrait](docs/screenshots/tablet/light/list_portrait.png)

Process-restart verification captures: [`docs/screenshots/verification/`](docs/screenshots/verification/).

## Technology Stack

| Layer | Choice |
|---|---|
| Framework | Flutter 3.50.2 / Dart 3.14.2 (FVM-pinned) |
| State management, DI, routing | GetX 4.7.3 |
| Local database | Hive CE 2.24.0 + `hive_ce_flutter` 2.3.4 |
| Code generation | `build_runner` + `hive_ce_generator` |
| IDs | `uuid` 4.6.0 |
| Validation | `characters` (grapheme-cluster counting) |
| Testing | `flutter_test`, `integration_test`, `mocktail` |
| Linting | `flutter_lints` 6.0.0 |

## Software Architecture

Feature-First Clean Architecture with MVVM. Dependencies point inward: presentation → domain, data → domain; only the composition root (`lib/app/`) wires layers together.

```mermaid
graph LR
    subgraph Presentation
        V[Views] --> VM[ViewModels]
        VM --> UC[Use Cases]
    end
    subgraph Domain
        UC --> R[TodoRepository contract]
        E[TodoEntity]
    end
    subgraph Data
        RI[Repository Impl] --> DS[Hive Data Source]
        RI --> R
    end
    DS --> H[(Hive CE box)]
```

Details: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)

## Project Structure

```text
lib/
├── main.dart                  # entry point
├── app/                       # composition root: bootstrap, bindings, routes
├── core/                      # theme, responsive, widgets, errors, database
└── features/todo/
    ├── data/                  # Hive models, data source, repository impl, mapper
    ├── domain/                # entity, repository contract, six use cases
    └── presentation/          # viewmodels, states, views, feature widgets
```

Full annotated tree: [docs/ARCHITECTURE.md §5](docs/ARCHITECTURE.md).

## Engineering Principles

Clean Architecture, MVVM, SOLID, DRY, KISS, YAGNI — enforced by convention and verified by an architecture-compliance test that scans all sources for prohibited stateful patterns. **Zero project-owned `StatefulWidget`/`setState`/`StatefulBuilder`** — all mutable UI state lives in GetX controllers.

## State Management & Dependency Injection

GetX only. `InitialBinding` registers the app-scoped graph (`TodoLocalDataSource` → `TodoRepository` → six use cases) with `fenix: true` so dependencies survive route pops. Route bindings register fresh, route-scoped ViewModels per screen. ViewModels hold immutable Rx state and own disposable resources (`TextEditingController`s disposed in `onClose`).

## Local Database & Persistence

Single Hive CE box (`todos`, typeId 1) storing `TodoModel` records with UTC epoch-millisecond timestamps. Deterministic ordering (`createdAt` desc, `id` asc), awaited writes, reactive `box.watch()` observation, serialized update queue, no-op write prevention, and field-level stale-form merging. Schema and benchmarks: [docs/DATABASE.md](docs/DATABASE.md).

## Theme & Responsive Design

Material 3 with centralized `AppTheme.lightTheme`/`darkTheme` and `ThemeMode.system`. Width-class breakpoints (compact <600, medium 600–839, expanded ≥840) with adaptive padding and content-width caps (form 560 dp, content 840 dp). All styling flows through `Theme.of(context)` and design tokens — no hardcoded values. Details: [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md).

## Installation & Prerequisites

- Flutter **3.50.2** / Dart **3.14.2** via [FVM](https://fvm.app) (`.fvmrc` pins the version)
- Android SDK + JDK 17 for Android builds
- Windows: run Flutter/Dart commands in **PowerShell or CMD** (Git Bash cannot execute the FVM wrapper)

```powershell
fvm flutter pub get        # or: flutter pub get with a 3.50.2 SDK on PATH
```

Full setup guide: [docs/INSTALLATION.md](docs/INSTALLATION.md)

## Running the Application

```powershell
flutter devices                          # pick a device
flutter run -d <device-id>               # debug build
flutter run --profile -d <device-id>     # profile build
```

## Code Generation

Hive adapters are generated and committed:

```powershell
dart run build_runner build --delete-conflicting-outputs
```

Regenerate only when `TodoModel` schema changes.

## Testing & Quality Assurance

```powershell
flutter analyze                            # static analysis — clean
dart format --set-exit-if-changed lib test integration_test
flutter test                               # 233 unit/widget/architecture tests
flutter test --coverage                    # coverage/lcov.info
flutter test integration_test -d <id>      # 10 on-device Hive E2E scenarios
flutter build apk --debug|--profile|--release
```

GitHub Actions CI runs the same gates on every push/PR to `main`: pinned Flutter 3.50.2 setup, `pub get`, generated-code drift check (`build_runner` + `git diff`), format check, `flutter analyze`, `flutter test --coverage`, and an LCOV artifact upload. Workflow: [`.github/workflows/ci.yml`](.github/workflows/ci.yml).

Latest verified results: **233/233 unit+widget tests pass**; **10/10 integration tests** on TECNO KF8 (Android 11) and `tablet_api36` emulator; line coverage **98.9% non-generated** (787/796), 97.9% raw. Test catalog: [docs/TEST_CASES.md](docs/TEST_CASES.md); strategy: [docs/TESTING.md](docs/TESTING.md).

## Verified Performance (profile build, TECNO KF8)

| Metric | Result |
|---|---|
| Cold start | ≈1.0 s (989–1082 ms, n=5) |
| Resume from background | ≈116 ms |
| Memory, 200-item list | ≈131 MB PSS |
| CPU during fling scrolling | ≈0.76 cores avg |
| Hive read+map+sort | 4.4 ms @1.2k → 18.7 ms @5.2k records |

Frame-time percentiles, heap/GC, and energy are **unmeasured** (tooling limitations — see TESTING.md §8). Methodology and full tables: [docs/TESTING.md §8](docs/TESTING.md), [docs/DATABASE.md §8](docs/DATABASE.md).

## Security & Privacy

- Zero network access; release manifest declares **no permissions**.
- All data stays in the app sandbox; Android backup and device-to-device transfer are explicitly excluded (`allowBackup="false"` + `dataExtractionRules`).
- Storage is **not encrypted at rest** — documented residual risk (TD-18).
- No secrets in the repository; sanitized error messages; no todo content in logs.

Details: [docs/TECHNICAL_DECISIONS.md](docs/TECHNICAL_DECISIONS.md) (TD-15, TD-17, TD-18), [docs/DATABASE.md §6](docs/DATABASE.md).

## Android Build

```powershell
flutter build apk --debug     # debug APK
flutter build apk --profile   # profile APK (for measurement)
flutter build apk --release   # release APK — signed with the upload key
flutter build appbundle --release   # signed AAB for Google Play
```

Release identity: `com.asibresearch.tasknext`, versionName 1.0.0, targetSdk 36, signed with a dedicated upload key (`android/app/upload-keystore.jks` + `android/key.properties`, both git-ignored — back them up offline). Play listing prep: `docs/PLAY_LISTING.md`; release status: `docs/DEPLOYMENT.md`.

## Supported Platforms & Verification Status

| Platform | Status |
|---|---|
| Android (API 21+, tested API 30 device + API 36 emulator) | Verified — unit/widget/integration/device tests pass |
| iOS | Source-compatible; **not built or runtime-verified** (requires macOS) |
| Windows/Linux/macOS/Web | Scaffold present; not a target |

## Documentation Index

| Document | Contents |
|---|---|
| [PROJECT_ANALYSIS.md](docs/PROJECT_ANALYSIS.md) | Background, objectives, feasibility, risks |
| [REQUIREMENTS.md](docs/REQUIREMENTS.md) | FR-001–004, NFRs, business rules, traceability |
| [ARCHITECTURE.md](docs/ARCHITECTURE.md) | Layers, GetX wiring, concurrency, structure |
| [TECHNICAL_DECISIONS.md](docs/TECHNICAL_DECISIONS.md) | TD-01–TD-19 decision records |
| [DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) | Theme, tokens, components, responsive, a11y |
| [DATABASE.md](docs/DATABASE.md) | Hive schema, benchmarks, security, evolution |
| [TESTING.md](docs/TESTING.md) | Strategy, coverage, performance, device evidence |
| [TEST_CASES.md](docs/TEST_CASES.md) | Test catalog with requirement traceability |
| [INSTALLATION.md](docs/INSTALLATION.md) | Environment setup and troubleshooting |
| [DEPLOYMENT.md](docs/DEPLOYMENT.md) | Build/release status and pending release work |
| [HANDOVER.md](docs/HANDOVER.md) | Project status, maintenance guide, open items |

## Known Limitations

- iOS unverified (no macOS environment); iOS backup inclusion unresolved.
- Frame-time percentiles, Dart heap/GC, and energy unmeasured.
- TalkBack bound and semantics verified; spoken output not audited.
- Hive storage unencrypted at rest (accepted risk, TD-18).
- Android release signed with upload key but not yet store-verified; Play submission pending.
- Android 12+ backup exclusion is configuration-verified, not transfer-tested.
- Dependency security advisories not machine-checked (recheck in Phase 16).

## License

TaskNext is licensed under the [MIT License](LICENSE). Third-party dependencies retain their own licenses (see `pubspec.lock`).

## Development Environment

Developed with Devin (AI pair-programmer) in the Devin IDE on Windows 11, using the FVM-pinned Flutter SDK. All commands, tests, and device verifications were executed and recorded in the phase documentation.

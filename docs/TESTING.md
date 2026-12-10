# Testing Strategy — TaskNext

## 1. Overview

TaskNext uses a layered automated test suite built on `flutter_test`,
`mocktail` (repository mocking in use-case tests only), and real
Hive CE databases in isolated temporary directories for all
persistence-path verification. Widget tests drive the real widget tree
with `GetMaterialApp` and route bindings.

## 2. Test Architecture

Tests mirror the production Clean Architecture layout:

| Directory | Scope |
| --- | --- |
| `test/architecture/` | Source-level compliance scans |
| `test/core/` | Theme, responsive, validators, widgets, utilities |
| `test/unit/todo/` | Entity, validation, use cases, concurrency |
| `test/unit/todo/presentation/` | ViewModels, DI graph, lifecycle |
| `test/database/` | Real Hive CE: database, data source, repository, mapper |
| `test/presentation/` | ViewModels wired to real Hive |
| `test/widget/` | Screen-level widget tests |
| `test/helpers/` | `InMemoryTodoRepository` test double only |

## 3. Test Doubles Policy

- `InMemoryTodoRepository` (test-only) is used exclusively for
  isolated unit tests of use cases and ViewModels. It implements the
  full `TodoRepository` contract with failure-injection hooks
  (`getAllError`, `updateError`, `streamError`, …) and call counters.
- Database, data-source, repository, and Hive-backed ViewModel tests
  always use real Hive CE in `Directory.systemTemp` directories —
  never the in-memory double.

## 4. Determinism

- Injected clocks (`now:`) and ID generators make use-case tests
  fully deterministic.
- No `sleep`-based synchronization; `pumpEventQueue()` and stream
  listeners are used instead.
- Hive tests create and delete a unique temp directory per test.

## 5. Commands

```powershell
flutter pub get
flutter test                 # full suite
dart format --set-exit-if-changed .
flutter analyze
flutter test --coverage      # writes coverage/lcov.info
```

## 6. Coverage Methodology

`flutter test --coverage` produces `coverage/lcov.info` (git-ignored
transient artifact). Per-layer percentages are computed by summing
`LF`/`LH` records per `SF:` file path. Generated sources
(`*.g.dart`) are excluded from the adjusted total but included in the
raw total. Widget tests contribute to coverage because they execute
the real widget tree.

### Measured results (Phase 12 run, 233 unit/widget tests)

| Layer | Covered/Executable | Coverage |
| --- | --- | --- |
| Domain (entity, validation, use cases) | 90/90 | 100% |
| Data (non-generated) | 56/56 | 100% |
| Data incl. generated adapter | 81/87 | 93.1% |
| ViewModels | 137/139 | 98.6% |
| Presentation (all) | 388/391 | 99.2% |
| Core | 225/230 | 97.8% |
| App | 28/28 | 100% |
| **Non-generated total** | **787/796** | **98.9%** |
| Raw total (incl. generated) | 814/831 | 97.9% |

Targets: domain ≥95%, data ≥90%, viewmodels ≥90%, presentation ≥95%,
TodoListView ≥90%, overall ≥85% — all met. These are **line-coverage**
figures; branch coverage is not measured by lcov.

`main.dart` records no executable lines (bootstrap stub) and
`*.g.dart`/`hive_registrar.g.dart` generated sources are excluded from
the adjusted total but included in the raw total.

### Coverage history note

Earlier reports cited 96.5% (Phase 11 handover) and 93.9% (an
intermediate Phase 12 working-tree measurement in this file). Both were
line-coverage snapshots taken at different points while the widget-test
suite was still being expanded; denominators also shifted as files
changed. The Phase 12 figures above are the fresh, authoritative
measurement (`flutter test --coverage`, 233 tests).

### Known uncovered lines (Phase 12)

- `responsive_utils.dart` (2), `app_database.dart` (2),
  `responsive_layout.dart` (1), `unsaved_changes_guard.dart` (1),
  `todo_list_viewmodel.dart` (2), `todo_form_state.dart` (1) — residual
  defensive/platform branches.
- Generated sources (`todo_model.g.dart` 6, `hive_registrar.g.dart` 2)
  excluded from the adjusted total.

## 7. Reliability

The suite is deterministic and order-independent: each test builds
fresh repositories, fresh Hive temp dirs, and fresh controllers.
`Get.reset()`/`Get.delete` patterns in DI tests prevent cross-test
registration leakage.

## 8. Performance Profiling (Phase 13)

Device: **TECNO KF8** (Android 11, API 30, 720×1600 @320dpi, 90 Hz
panel — frame budget ≈11.1 ms). Build: `flutter build apk --profile`.
Dataset: 200 real Hive CE records (199 perf + 1 probe) injected into the
app's real `app_flutter/todos.hive` via `run-as` on the debuggable
install. All figures are single-device, single-run samples — indicative,
not statistically rigorous.

| Metric | Method | Result |
| --- | --- | --- |
| Cold start | `am force-stop` + `am start -W`, n=5 | 989–1082 ms (median ≈1028 ms) |
| Resume from background | HOME → `am start -W`, n=3 | ≈116 ms |
| Warm re-foreground | `am start -W` on running task | ~0 ms (singleTop, no recreation — expected) |
| Memory (200-item list) | `dumpsys meminfo` TOTAL PSS | ≈131 MB PSS / ≈226 MB RSS (incl. Flutter engine) |
| CPU during fling scrolling | `/proc/<pid>/stat` jiffies over 48.5 s of continuous swipes | ≈0.76 cores average |
| DB open (empty/persisted) | Dart VM benchmark, isolated Hive | ~5–50 ms |
| DB create/update/delete | same, n=100/1k/5k | ~105–345 µs/op create; ~102–618 µs update; ~102–384 µs delete |
| Read+map+sort (repo path) | same | 4.4 ms @1.2k entities; 18.7 ms @5.2k entities |
| `box.watch()` event latency | same | p50 ≈0 µs, p95 ≈1 ms (put→listener wake) |
| Storage growth | file size on disk | ~54 KiB @300 rec; ~1.6 MiB @5.2k rec |

**Unverified metrics:** UI/raster frame times and frame-time
percentiles — `dumpsys gfxinfo` reports 0 frames for Flutter's
Impeller/Skia pipeline on this device, and DevTools timeline capture
was not scriptable headless. Dart heap/GC behavior likewise unmeasured.
Scrolling smoothness was assessed indirectly (no ANR, responsive input,
modest CPU). Debug-mode numbers were not used for any claim.

**Interpretation:** at realistic personal-todo scale (<500 records) all
data-layer operations are single-digit milliseconds; even at 5,000
records the full read+map+sort stays within ~one 60 Hz frame budget.
No pagination/caching/indexing justified — no production optimization
was applied (no demonstrated bottleneck).

## 9. Device & Lifecycle Verification (Phase 13)

- **Process-restart persistence (real OS kill):** debug build seeded
  with a Hive CE box containing probe record
  `P13-PROBE-<epoch>` (title/description/isCompleted/createdAt/
  updatedAt) plus 199 records. App launched (PID 10730), probe rendered
  first via semantics dump; `am force-stop` (process gone), relaunched
  (PID 10846) — probe record still present with identical fields.
  Verified data removed afterwards (`pm clear` + uninstall).
- **Rotation:** `user_rotation` 0→1→0 on KF8 — app survived in-process
  (`configChanges` handled it; PID unchanged), no crash.
- **Integration suite:** 10/10 on TECNO KF8 and 10/10 on
  `tablet_api36` emulator (Phase 12, unchanged since).

## 10. Security & Accessibility Audit (Phase 13)

**Security:** no `INTERNET` or other permissions in the release merged
manifest (debug-only `INTERNET` absent in release); no secrets/keys in
repo (grep-verified); diagnostics gated behind `kDebugMode`
(`logDiagnostic`); sanitized `Failure` messages; strict `TodoLimits`
validation; duplicate-submit and stale-form protections verified;
destructive delete requires confirmation dialog.

**Android backup:** see TD-17 — `allowBackup="false"` +
`dataExtractionRules` exclude all app data from cloud backup and D2D
transfer; verified in merged debug+release manifests. Configuration
verified; actual backup/restore transfer not device-tested.

**Accessibility:** semantics tree verified rich on-device via
uiautomator dump — every `TodoCard` exposes `Mark "<title>" as
completed/…` checkbox labels, `Edit`/`Delete` buttons carry titled
labels, FAB labelled `Add task`; checked state is non-color-only.
TalkBack (`com.google.android.marvin.talkback`) was enabled on the KF8,
bound to the app window, and touch exploration activated; settings were
restored afterwards. Spoken-announcement quality and VoiceOver remain
unverified (headless environment).

**Dependencies:** 5 package deps (`get`, `hive_ce`, `hive_ce_flutter`,
`uuid`, `characters`) + Flutter SDK, all used, all ≥7 days old at
pin time, no overrides, lockfile committed. No automated advisory DB
check was run (no `osv-scanner`/`pub audit` tooling available) — manual
review found no known issues; re-check before release (Phase 16).

## 9. Continuous Integration

.github/workflows/ci.yml runs on push/PR to `main` and manual dispatch, on `ubuntu-latest` with least-privilege `contents: read` permissions and per-ref concurrency cancellation. It pins Flutter **3.50.2** via `subosito/flutter-action` and executes the same gates verified locally:

1. `flutter pub get` (lockfile-resolved)
2. `dart run build_runner build --delete-conflicting-outputs` + `git diff --exit-code` — generated-code drift gate
3. `dart format --output=none --set-exit-if-changed lib test integration_test`
4. `flutter analyze`
5. `flutter test --coverage`
6. LCOV raw/non-generated summary printed to the job summary with a hard gate: non-generated coverage must be ≥95% or the job fails; `coverage/lcov.info` uploaded as an artifact

Coverage methodology is unchanged (see `§6`): raw total includes `*.g.dart`; the adjusted total excludes it; target remains `>=95%` non-generated line coverage. On-device integration tests remain manual/local verifications (Phase 12 evidence) — no emulator job is configured.

**Hosted execution status:** an earlier hosted run on this workflow completed successfully (all gates green, ~2 min, coverage artifact uploaded) — that run applied to a repository instance that was subsequently recreated empty. The remote currently awaits a fresh owner push; treat prior hosted results as historical evidence only. Every CI command above is reproduced and verified locally (Phase 17: 233/233 tests, 98.9% non-generated coverage).

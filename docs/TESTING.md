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

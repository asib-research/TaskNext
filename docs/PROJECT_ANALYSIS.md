# TaskNext — Project Analysis

## 1. Background and Problem Statement

TaskNext is a professional Flutter technical assessment for an internationally operating software development company. The assessment evaluates end-to-end engineering capability: architecture, implementation, testing, documentation, and release preparation.

The problem domain is personal task management. A minimal, offline todo application is selected deliberately: it is small enough to complete reliably within the assessment window, yet exercises every core engineering discipline — persistence, state management, forms, navigation, validation, testing, and release packaging — without scope creep.

## 2. Objectives

- Demonstrate professional Flutter engineering: clean architecture, maintainable code, modern UI/UX.
- Deliver a fully offline todo manager with complete CRUD (create, read, update, delete).
- Demonstrate state management, dependency injection, and routing via GetX.
- Demonstrate local persistence via Hive with type-safe adapters.
- Demonstrate automated testing across unit, database, repository, view-model, widget, and integration levels.
- Produce professional documentation and prepare an Android release for Google Play submission.

## 3. Target Users and Stakeholders

| Stakeholder | Interest |
|---|---|
| Assessment evaluators | Code quality, architecture, testing rigor, documentation, release readiness |
| End users (theoretical) | Simple, fast, offline todo management |
| Development team | Maintainable, extensible codebase |

No external stakeholder interviews were conducted; requirements are derived from the supplied project specification.

## 4. Proposed Solution

A single Android application (iOS-compatible source) built with:

- **Flutter 3.50.2 / Dart 3.14.2** (stable channel, verified in Phase 01).
- **Feature-First Clean Architecture with MVVM** — presentation depends on domain; data depends on domain; the composition root wires everything.
- **GetX** for state management, dependency injection, routing, and bindings.
- **Hive CE** for local, offline persistence with generated type adapters (community-maintained Hive v2 continuation — see TD-01).
- **Material Design 3** with centralized light/dark/system theming.
- Three screens: todo list, add todo, update todo.

## 5. Feasibility Assessment

| Dimension | Assessment |
|---|---|
| Technical | Flutter 3.50.2, Dart 3.14.2, GetX, and Hive are mutually compatible; verified SDK matches mandatory configuration. Android SDK 37.0.0, JDK 17, and Gradle wrapper are installed and licensed. Feasible. |
| Operational | Fully offline; no backend, accounts, or network dependency. Feasible. |
| Economic | No paid services required. Feasible. |
| Schedule | Scope is intentionally minimal (4 FRs, 3 screens). Feasible within the target window subject to verification. |

## 6. Scope and Constraints

**In scope:** offline CRUD todos, Hive persistence, three screens, themes, tests, docs, CI, Android release preparation.

**Out of scope:** authentication, backend, cloud sync, notifications, categories/tags/priority/due dates, search, analytics, payments, onboarding/settings, additional screens.

**Constraints:** mandatory SDK versions; GetX and Hive are required and not replaceable without approval; Flutter commands must run under PowerShell/CMD on this machine (Git Bash cannot execute the FVM wrapper scripts); Google Play submission requires external approvals.

## 7. Technology Selection Rationale

| Technology | Rationale |
|---|---|
| Flutter 3.50.2 / Dart 3.14.2 | Mandated SDK; verified installed via FVM. |
| GetX | Mandated; provides state management, DI, routing, bindings in one coherent stack. |
| Hive | Mandated; lightweight, fast, NoSQL local store suited to simple key-value entities; type adapters give compile-time safety. |
| build_runner + Hive generator | Required for adapter code generation; reproducible via committed configuration. |
| flutter_test + integration_test | Mandated; covers unit/widget/integration levels. |
| mocktail | Lightweight mocking for unit/view-model tests without code generation. |
| flutter_lints | Standard static analysis baseline. |

Alternatives (Riverpod, BLoC, Provider, GoRouter, Freezed, Drift, SQLite, Isar) are excluded per specification absent demonstrated need and approval.

## 8. Risks and Mitigation

| Risk | Impact | Mitigation |
|---|---|---|
| SDK/dependency version incompatibility | Blocks build | Pin versions; verify against Flutter 3.50.2 before adoption; no dependency overrides. |
| Hive schema evolution needs | Future migrations | Stable adapter/field IDs; documented schema; minimal fields reduce churn. |
| Git Bash cannot run Flutter wrappers | Blocks commands | Use PowerShell/CMD for all Flutter/Dart commands (verified Phase 01). |
| Application ID not approved | Blocks release config | Placeholder `com.example.task_next` retained until approval; flagged in Phase 16. |
| Device/emulator availability for screenshots | Blocks visual deliverables | Physical TECNO KF8 (Android 11) plus `phone_api36`/`tablet_api36` emulators verified available. |
| Play Store review is external | Submission delay | Prepare all listing materials; submission itself requires authorized console access. |
| Scope creep | Schedule slip | Strict 4-FR/3-screen scope; change requests require approval. |

## 9. Milestones

Aligned to the 17-phase workflow: environment verification (done) → requirements/analysis → planning/architecture → initialization → infrastructure/design system → domain → data → state management → UI/navigation → CRUD integration → unit/db/repo/VM tests → widget/integration tests → quality review → docs/screenshots → GitHub/CI → Android release/Play prep → final cleanup/handover.

## 10. Production Readiness Criteria

- All FR-001–FR-004 verified by automated tests.
- `flutter analyze` clean; `dart format` clean.
- Coverage report generated; meaningful (not superficial) tests.
- Release APK and AAB build successfully with approved signing.
- No secrets in repository; `.gitignore` covers build artifacts and keystores.
- Documentation complete, accurate, and synchronized with implementation.
- Screenshots captured from the running app.
- CI workflow configured and, where possible, executed.

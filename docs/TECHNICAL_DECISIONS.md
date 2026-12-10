# TaskNext — Technical Decisions

Decisions are recorded as: context → decision → alternatives → rationale → trade-offs.

## TD-01 — Persistence engine: Hive CE instead of `package:hive`

- **Context:** Mandatory spec requires Hive + TypeAdapters. Verified against pub.dev (Phase 03): `hive` latest stable is 2.2.3 with SDK constraint `>=2.12.0 <3.0.0` — incompatible with Dart 3.14.2. Only `4.0.0-dev.2` (Aug 2023 dev prerelease) allows Dart 3.x. `hive_flutter` stable (1.1.0) and `hive_generator` (2.0.1, depends on `hive ^2.0.4`) are likewise Dart 2-only.
- **Decision:** Use **Hive CE** (`hive_ce` 2.24.0 + `hive_ce_flutter` 2.3.4 + `hive_ce_generator` 1.12.1) — the community-maintained continuation of Hive v2 with the same box/adapter API and Dart `^3.4.0` support.
- **Alternatives:** `hive 4.0.0-dev.2` (stale 2023 prerelease — rejected); manual `TypeAdapter` classes with an unsupported engine (rejected); Drift/SQLite/Isar (excluded by spec).
- **Rationale:** Only maintained, Dart-3-compatible realization of the mandated Hive technology.
- **Trade-offs:** Package name differs from `package:hive`; community rather than original-author stewardship. Mitigated by identical API surface and active maintenance.
- **Approval flag:** RESOLVED — Hive CE (`hive_ce`) explicitly approved as satisfying the "Hive" mandate (Phase 12).

## TD-02 — GetX version 4.7.3

- **Context:** GetX mandatory. pub.dev: `get` 4.7.3 requires Dart `>=2.15.0 <4.0.0`, Flutter `>=3.13.0` — compatible with Dart 3.14.2 / Flutter 3.50.2. Published 2025-11-24 (>7 days old).
- **Decision:** `get: ^4.7.3`.
- **Alternatives:** none — mandated.
- **Trade-offs:** GetX is a broad framework; scope limited to state/DI/routing/bindings usage only.

## TD-03 — Route-scoped form ViewModel shared by Add and Update

- **Context:** Two form screens share fields and validation; spec suggests `TodoListViewModel` + `TodoFormViewModel` and permits shared form VM when lifecycle justifies.
- **Decision:** One `TodoFormViewModel` with an `isEditing` mode and route-scoped instances via separate `Bindings` per route (`/todos/add`, `/todos/update/:id`).
- **Alternatives:** two separate form VMs (more duplication); one global VM (state leakage — rejected).
- **Rationale:** DRY without leakage; each route gets a fresh controller via `Get.put` in its binding.
- **Trade-offs:** mode branching inside the VM; contained by a single `submit()` dispatch.

## TD-04 — UTC timestamps persisted as epoch milliseconds

- **Context:** Timestamps must be deterministic, timezone-safe, and adapter-friendly.
- **Decision:** Store `createdAt`/`updatedAt` as UTC epoch-millis `int` fields; expose UTC `DateTime` on the entity; format to local time in the UI layer.
- **Alternatives:** store ISO-8601 strings (larger, parsing cost); store local time (timezone bugs — rejected).
- **Rationale:** integer fields are trivially serializable in Hive adapters and immune to DST/local-time issues.

## TD-05 — Deterministic sort: `createdAt` desc, `id` asc

- **Context:** FR-002 requires deterministic ordering.
- **Decision:** Sort in the repository/data-source boundary by `createdAt` descending with `id` ascending tiebreak.
- **Alternatives:** insertion order (not deterministic across edits); alphabetical (less useful).
- **Trade-offs:** newest-first may surprise users expecting oldest-first; acceptable and documented.

## TD-06 — Typed failures over exceptions for domain errors

- **Context:** Missing records, validation errors, and storage failures must reach the UI predictably.
- **Decision:** `Failure` sealed-ish types (`ValidationFailure`, `NotFoundFailure`, `StorageFailure`) returned/thrown at layer boundaries and mapped in the data source.
- **Alternatives:** raw exceptions (leaks implementation details); `dartz` Either (extra dependency — rejected, YAGNI).
- **Trade-offs:** slightly more types; better testability and UI mapping.

## TD-07 — Completion toggle on both list and update screen

- **Context:** FR-003 includes completion-status modification.
- **Decision:** `TodoCompletionToggle`/checkbox on `TodoCard` (list) plus a control in `TodoForm` (update); both route through `ToggleTodoStatus`/`UpdateTodo` use cases.
- **Rationale:** matches approved business rule; single use-case path keeps behavior consistent.

## TD-08 — `hive_ce_flutter` 2.3.4 (not latest)

- **Context:** Latest `hive_ce_flutter` (2.4.0+) requires Flutter ≥3.44 and pulls a transitive `material_ui` dependency (also `native_toolchain_c`/`code_assets` in 2.6.x).
- **Decision:** Pin `hive_ce_flutter: ^2.3.4` (2026-01-09) — clean deps (`hive_ce`, `path_provider`, `path`), sdk `^3.4.0`, Flutter `>=3.27.0`.
- **Rationale:** provides `Hive.initFlutter()` without dragging unrelated UI/native dependencies; satisfies "Hive Flutter integration."
- **Trade-offs:** older minor line; API surface used (`initFlutter`, box open/close) is stable across versions.

## TD-09 — UUID package for identifiers

- **Context:** FR-001 requires unique IDs.
- **Decision:** `uuid: ^4.6.0` (v4 random UUIDs). v4.7.0 published 2026-12-09 (<7 days) — skipped per dependency-age policy.
- **Alternatives:** timestamp+random custom IDs (more code, weaker uniqueness); `uuid` is standard.

## TD-10 — Material widgets via `package:flutter/material.dart` (supersedes Phase 04 revision)

- **Context:** Flutter 3.50.2 deprecates `package:flutter/material.dart` in favour of `package:material_ui/material_ui.dart`. However, `material_ui` is a standalone copy of the Material library with **incompatible types**: its `ThemeData`/`ThemeMode` are distinct classes, and GetX's `GetMaterialApp` only accepts the in-SDK material types. The two cannot coexist in one widget tree.
- **Decision:** Standardize on `package:flutter/material.dart` for all UI code. `material_ui` dependency removed. `deprecated_member_use` is set to `ignore` in `analysis_options.yaml` (documented inline) because the in-SDK library remains fully functional on the pinned SDK and is the only option compatible with mandated GetX routing.
- **Alternatives:** material_ui everywhere + drop GetMaterialApp (violates GetX routing mandate — rejected); mix both (type conflicts at runtime — rejected); wait for GetX material_ui support (unavailable — get latest is 4.7.3, Nov 2025).
- **Trade-offs:** deprecated-API usage suppressed by config rather than eliminated; revisit when GetX supports material_ui or the SDK removes the old library.
- **Risk:** future Flutter versions may remove the old material implementation — mitigated by pinned SDK 3.50.2 and CI pin.

## TD-11 — Testing stack: flutter_test + integration_test + mocktail + build_runner/hive_ce_generator

- **Context:** Spec requires unit, DB, repository, VM, widget, integration tests and coverage.
- **Decision:** `flutter_test`/`integration_test` (SDK), `mocktail: ^1.0.5` for fakes, `build_runner: ^2.17.1` + `hive_ce_generator: ^1.12.1` for adapters. Coverage via `flutter test --coverage` (lcov.info).
- **Alternatives:** mockito (codegen-heavy — rejected), very_good_analysis (unnecessary — flutter_lints suffices).

## TD-12 — FVM-pinned SDK, committed lockfile

- **Context:** Mandatory SDK Flutter 3.50.2 / Dart 3.14.2.
- **Decision:** Use the existing FVM installation (`D:\FlutterDevelopment\fvm\versions\3.50.2`); commit `pubspec.lock`; pin the same version in CI (`subosito/flutter-action` with `flutter-version: 3.50.2`).
- **Trade-offs:** contributors must use FVM or an equivalent 3.50.2 install — documented in INSTALLATION.md.

- **Phase 06 review:** per-file `// ignore_for_file` was evaluated as the narrower alternative but rejected — it would require the suppression on every UI file (~15+) and is easier to accidentally lose. The global `analysis_options.yaml` entry is documented inline and will be revisited in Phase 13 (remove when GetX supports `material_ui` or migrate imports then).

## TD-13 — Serialized `UpdateTodo` read-modify-write (Phase 08)

- **Context:** `UpdateTodo` performs `getById` → `entity.update` → `repository.update`. Two concurrent calls (e.g. rapid completion toggles, overlapping form submits) could interleave between the read and write and lose each other's changes.
- **Decision:** `UpdateTodo` chains calls onto an internal `Future` queue, serializing all updates through the app-scoped use-case instance. No locks, no repository contract changes. Update-vs-delete races are already safe: `TodoLocalDataSource` re-checks key existence synchronously at write time, so a stale update fails with `NotFoundFailure` rather than resurrecting a deleted record.
- **Alternatives:** per-id locks (more complexity for negligible gain at todo scale); optimistic concurrency tokens (over-engineering for a single-user local app); repository-level transactions (Hive CE offers none).
- **Trade-offs:** all updates serialize globally — acceptable for a personal todo app; throughput is bounded by local disk writes anyway.

## TD-14 — Strict stateless widgets + GetX-owned UI resources (Phase 10)

- **Context:** Phase 10 mandates zero project-owned `StatefulWidget`/`setState`/`StatefulBuilder`; all state via GetX.
- **Decision:** `TodoFormViewModel` owns the `TextEditingController`s, `allowPop` Rx flag, and disposes them in `onClose`. `TodoForm`, `AddTodoView`, `UpdateTodoView` are `StatelessWidget`/`GetView`. Unsaved-change handling is centralized in the stateless `UnsavedChangesGuard` widget (shared `PopScope` + discard dialog); `closeFormRoute` defers `Get.back` one frame so `canPop` sees the rebuilt flag. Enforced by `test/architecture/stateless_architecture_test.dart` (regex scan of `lib/`+`test/`).
- **Alternatives:** keeping controllers in views via `GetxController` per-field (more classes, no benefit); `StatefulBuilder` (prohibited).

## TD-15 — Android `allowBackup="false"` (Phase 10)

- **Context:** The manifest had no backup attribute, so Android Auto Backup / device-to-device transfer was enabled by default — todo content could leave the device unencrypted.
- **Decision:** `android:allowBackup="false"` on `<application>`: no app data is backed up or transferred. Privacy-conservative default consistent with the offline, no-network design. Also corrected `android:label` to `TaskNext`.
- **Trade-offs:** users forfeit backup/restore of todos — acceptable for this app's scope; restoring would require re-entry. iOS: no `UIFileSharingEnabled`; the Hive file lives in the app sandbox and would be included in standard iOS backups — flagged as residual risk (no iOS runtime verification performed).
- **Note:** encryption-at-rest decision (DATABASE.md §6) unchanged.

## TD-16 — Selective-field form submission prevents stale overwrites (Phase 12)

- **Context:** `TodoFormViewModel` holds a snapshot (`original`) of the record loaded when the update screen opened. While the form is open, other paths (the list completion toggle, a second edit session) can mutate the same record through the serialized `UpdateTodo` queue. Submitting every form field would let a stale snapshot silently overwrite those newer values.
- **Decision:** On update submit, the ViewModel diffs each field against `original` and forwards only intentionally changed fields to `UpdateTodo` (`title`/`isCompleted` as null-when-unchanged, `description` via the `todoFieldUnset` sentinel). `UpdateTodo` re-reads the latest persisted entity inside the serialized queue and applies just those fields, so untouched fields always reflect the newest persisted state. Same-field conflicts resolve deterministically last-write-wins (the submitted value is the user's intentional edit). Concurrent deletion surfaces `NotFoundFailure` as a form error; unchanged stale submits remain persistence-free no-ops.
- **Alternatives:** whole-entity replace (rejected — stale overwrite); optimistic concurrency tokens/version fields (over-engineering for a single-user local app, schema change); blocking edits while a form is open (poor UX).
- **Trade-offs:** a user editing field A cannot see that field B changed underneath them — the form does not auto-refresh `original` mid-session; last-write-wins on same-field conflicts is documented behavior.
- **Guarantees:** identity/`createdAt` immutable, `updatedAt` only on real mutation, no-op writes skipped, serialized queue preserved, typed failures unchanged.

## TD-17 — Explicit Android data-extraction rules (Phase 13)

- **Context:** TD-15 set `android:allowBackup="false"`, but per current Android documentation this does not reliably suppress device-to-device (D2D) transfers on Android 12+ (API 31+) across OEM builds. Apps targeting API 31+ are governed by `android:dataExtractionRules`, which was absent — leaving D2D behavior to OEM defaults.
- **Decision:** Added `android/app/src/main/res/xml/data_extraction_rules.xml` referenced via `android:dataExtractionRules`, excluding all app-private domains (`root`, `file`, `database`, `sharedpref`, `external`) under **both** `<cloud-backup>` and `<device-transfer>`. `allowBackup="false"` retained for API ≤30 Auto Backup. Hive data lives in `getApplicationDocumentsDirectory()` (`app_flutter/`), fully inside the excluded root domain.
- **Verification:** merged debug and release manifests both show `allowBackup="false"` + `dataExtractionRules`; release manifest has no `INTERNET` permission and no `debuggable` flag.
- **Trade-offs/limitations:** this is configuration verification only — no physical D2D transfer or cloud-backup/restore test was performed (requires two devices / Google account). OEM behavior may vary; rules are the documented mechanism. iOS backup inclusion remains a separate open item (TD-18 context).

## TD-18 — Hive encryption-at-rest: remain unencrypted, document residual risk (Phase 13)

- **Context:** Todo content may be private. Options reviewed: Hive CE AES encryption (`HiveAesCipher`/`encrypted box` in hive_ce), secure key storage (flutter_secure_storage/Keychain+Keystore — new dependency), migration of existing plaintext boxes, key-loss data-loss risk.
- **Decision:** **Do not encrypt at rest at this stage.** Rationale: (1) data is confined to the app sandbox; (2) TD-15/TD-17 now exclude the data from cloud backup and D2D transfer, removing the primary exfiltration path; (3) encryption requires a new dependency for secure key storage plus a migration path — a material storage-policy change that needs explicit authorization per phase rules; (4) a lost/rotated key means unrecoverable data loss for a personal todo app.
- **Residual risks (documented, accepted):** physical device compromise or rooted access can read the box; iOS documents-directory data is included in standard iCloud backups unless excluded (no iOS runtime verification performed — pending macOS).
- **Trigger to revisit:** if the app ever stores highly sensitive content, syncs data, or ships a threat model requiring at-rest encryption, implement `hive_ce` encrypted boxes + `flutter_secure_storage` key management with an explicit migration plan.

## TD-19 — Analyzer suppression scope verified (Phase 13)

- **Context:** `analysis_options.yaml` globally sets `deprecated_member_use: ignore` (TD-10/TD-12).
- **Verification:** suppression temporarily removed and `flutter analyze` re-run. Result: 24 `deprecated_member_use` infos — **all** are the `package:flutter/material.dart` import deprecation in UI/test files — plus unrelated `avoid_print` infos only in temporary benchmark tooling (since deleted). No other deprecation warnings were being hidden.
- **Decision:** **Retain** the global suppression. Narrowing to per-file `ignore_for_file` would require ~24 annotations with no benefit; `material_ui` remains incompatible with GetX (TD-10). Suppression is precisely scoped to one diagnostic and documented inline.
- **Limitation:** the suppression would also hide any *future* unrelated `deprecated_member_use` — accepted; analyzer output is reviewed each phase.

## Resolved Versions (Phase 04 verification)

`pubspec.lock` preserves: get 4.7.3, hive_ce 2.24.0 (exact pin), hive_ce_flutter 2.3.4 (exact pin), uuid 4.6.0 (exact pin), hive_ce_generator 1.12.1 (exact pin), build_runner 2.17.1, mocktail 1.0.5, flutter_lints 6.0.0. `material_ui` was added in Phase 04 then removed in Phase 05 (TD-10). `flutter pub deps` confirms no `native_toolchain_c`/`code_assets`/`hooks` in the app dependency path beyond Flutter SDK test-tooling transitives.

## Open Approval Items

1. **Application ID** — `com.example.task_next` placeholder needs an approved final ID before Phase 16.
3. Sort order and length limits — adopted from Phase 02 proposals; flag only if evaluators object.

# TaskNext — Test Case Catalog

Legend: **A** = automated, **M** = manual/device, **P** = pending.
Requirement IDs refer to `docs/REQUIREMENTS.md` FR-001..FR-004 and NFRs.

## Unit — Domain & Validation

| ID | Req | Objective | Status | Reference |
| --- | --- | --- | --- | --- |
| UT-01 | FR-001/§7 | Title required; whitespace rejected | A | `todo_validation_test.dart`, `todo_entity_test.dart` |
| UT-02 | §7 | Title 99/100/101 grapheme boundary | A | `todo_validation_test.dart` |
| UT-03 | §7 | Description 499/500/501 grapheme boundary | A | `todo_validation_test.dart` |
| UT-04 | §7 | Emoji/combining/multilingual grapheme counting | A | `todo_validation_test.dart`, `todo_entity_test.dart` |
| UT-05 | §6 | Blank description normalizes to null | A | `todo_validation_test.dart` |
| UT-06 | §6 | Entity equality, hashCode, copyWith, explicit-null clear | A | `todo_entity_test.dart` |
| UT-07 | §6 | `update()` no-op returns identical instance | A | `todo_entity_test.dart` |
| UT-08 | §6 | `updatedAt` refreshes only on real mutation; `createdAt`/id immutable | A | `todo_entity_test.dart`, `todo_usecases_test.dart` |
| UT-09 | §6 | Deterministic createdAt-desc/id-asc ordering | A | `todo_entity_test.dart`, `todo_usecases_test.dart` |
| UT-10 | §9 | UTC timestamp storage on create | A | `todo_entity_test.dart` |
| UT-11 | §12 | Corrupted persisted record rejected (reconstitute validation) | A | `todo_data_layer_test.dart` |

## Unit — Use Cases

| ID | Req | Objective | Status | Reference |
| --- | --- | --- | --- | --- |
| UC-01 | FR-001 | Create: generated id, UTC timestamps, defaults, normalization | A | `todo_usecases_test.dart` |
| UC-02 | FR-001 | Create: unique IDs per call; validation failure writes nothing | A | `todo_usecases_test.dart` |
| UC-03 | FR-002 | GetTodos deterministic sort; GetTodoById found/missing/blank | A | `todo_usecases_test.dart` |
| UC-04 | FR-003 | Update preserves identity/createdAt, refreshes updatedAt | A | `todo_usecases_test.dart` |
| UC-05 | FR-003 | No-op update skips persistence; missing id → NotFound | A | `todo_usecases_test.dart` |
| UC-06 | FR-003 | Update propagates repository Failure unchanged | A | `todo_usecases_test.dart` |
| UC-07 | FR-004 | Delete removes record; missing/blank id → NotFound | A | `todo_usecases_test.dart` |
| UC-08 | FR-002 | WatchTodos emits sorted snapshots, propagates errors, cancels cleanly | A | `todo_usecases_test.dart` |

## Unit — Concurrency

| ID | Req | Objective | Status | Reference |
| --- | --- | --- | --- | --- |
| CC-01 | §8 | Serialized update queue: same-field conflicts ordered | A | `update_todo_concurrency_test.dart` |
| CC-02 | §8 | Concurrent updates across records and fields | A | `update_todo_concurrency_test.dart` |
| CC-03 | §8 | Queue recovers after a failed update | A | `update_todo_concurrency_test.dart` |
| CC-04 | §8 | Update-after-delete → NotFound; rapid toggles deterministic | A | `update_todo_concurrency_test.dart` |
| CC-05 | §8 | Concurrent no-op updates skip all writes | A | `update_todo_concurrency_test.dart` |

## Database / Data Source / Repository (real Hive CE, temp dirs)

| ID | Req | Objective | Status | Reference |
| --- | --- | --- | --- | --- |
| DB-01 | §9 | Idempotent init, adapter registration, typed box | A | `todo_data_layer_test.dart` |
| DB-02 | FR-001/002 | Create + getById round-trip; getAll deterministic order | A | `todo_data_layer_test.dart` |
| DB-03 | §9 | Persistence across box close/reopen (not process restart — see M-02) | A | `todo_data_layer_test.dart` |
| DB-04 | FR-003 | Update persists; createdAt preserved; updatedAt refreshed | A | `todo_data_layer_test.dart` |
| DB-05 | FR-003 | Description clears to and stays null | A | `todo_data_layer_test.dart`, `todo_local_data_source_test.dart` |
| DB-06 | FR-004 | Delete removes record | A | `todo_data_layer_test.dart`, `todo_local_data_source_test.dart` |
| DB-07 | §8 | Duplicate id → ConflictFailure without overwrite | A | `todo_data_layer_test.dart`, `todo_local_data_source_test.dart` |
| DB-08 | §8 | Missing get/update/delete → NotFoundFailure | A | `todo_data_layer_test.dart`, `todo_local_data_source_test.dart` |
| DB-09 | §8 | Corrupted record → ValidationFailure (no silent discard) | A | `todo_data_layer_test.dart` |
| DB-10 | §10 | Storage errors map to sanitized StorageFailure | A | `todo_data_layer_test.dart` |
| DB-11 | FR-002 | watchAll emits per-mutation snapshots in order | A | `todo_data_layer_test.dart`, `todo_local_data_source_test.dart` |
| DB-12 | §9 | Mapper round-trip; adapter typeId=1, field ids 0–5 stable | A | `todo_data_layer_test.dart` |
| DB-13 | §9 | Millisecond timestamp precision documented/enforced | A | `todo_data_layer_test.dart` |
| DB-14 | NFR-perf | CRUD timing with dataset (informational, not a gate) | A | `todo_performance_test.dart` |

## ViewModels & DI

| ID | Req | Objective | Status | Reference |
| --- | --- | --- | --- | --- |
| VM-01 | FR-002 | List: loading→ready, empty, populated, deterministic order | A | `todo_viewmodels_test.dart` |
| VM-02 | FR-003/004 | List: toggle/delete persist; pending IDs; duplicate ops ignored | A | `todo_viewmodels_test.dart` |
| VM-03 | §10 | List: Failure and non-Failure errors → sanitized states; retry recovers | A | `todo_viewmodels_test.dart` |
| VM-04 | FR-002 | List: stream error → error state; resubscribe on retry; cancel on close | A | `todo_viewmodels_test.dart` |
| VM-05 | FR-001 | Form add: create persists; validation blocks write; dup submit ignored | A | `todo_viewmodels_test.dart` |
| VM-06 | §10 | Form: Failure/non-Failure submit errors; retry succeeds; input preserved | A | `todo_viewmodels_test.dart` |
| VM-07 | FR-003 | Form update: load fields, edit, clear description, preserve identity | A | `todo_viewmodels_test.dart` |
| VM-08 | §8 | Form update: no-op submit skips persistence; missing record → failure | A | `todo_viewmodels_test.dart` |
| VM-09 | §8 | Form instances isolated; pending submit survives onClose | A | `todo_viewmodels_test.dart` |
| VM-10 | §3 | Lifecycle: controllers disposed, mutations no-op after close, no sync loops | A | `todo_viewmodels_test.dart` |
| VM-11 | §4 | DI graph: lazy singletons, route bindings, instance isolation, cleanup | A | `dependency_injection_test.dart` |
| VM-12 | FR-001..004 | ViewModels wired to real Hive end-to-end | A | `todo_viewmodels_hive_test.dart` |
| VM-13 | §8 | Stale form: external toggle/description edits survive submit; same-field last-write-wins; explicit clear preserved | A | `todo_viewmodels_test.dart` (stale-form concurrency) |
| VM-14 | §8 | Stale form: concurrent delete → NotFound; queue recovery after failure; unchanged stale no-op; pending submit after onClose | A | `todo_viewmodels_test.dart` (stale-form concurrency) |

## Widget / UI

| ID | Req | Objective | Status | Reference |
| --- | --- | --- | --- | --- |
| WT-01 | §5 | List: empty state, populated render, toggle, error+retry | A | `todo_screens_test.dart` |
| WT-02 | FR-004 | Delete confirmation required; cancel safe | A | `todo_screens_test.dart` |
| WT-03 | FR-001 | Add: end-to-end create, validation error, unsaved-changes guard | A | `todo_screens_test.dart` |
| WT-04 | FR-003 | Update: load+save, missing record, no-op back navigation | A | `todo_screens_test.dart` |
| WT-05 | §10 | Responsive matrix: 320px→tablet, portrait/landscape, dark theme, large text | A | `todo_screens_test.dart`, `responsive_utils_test.dart` |
| WT-06 | §9 | Reusable components: AppButton/AppTextField/states/dialog row layout | A | `core_widgets_test.dart` |
| WT-07 | §2 | Zero stateful widgets / setState / StatefulBuilder in project sources | A | `stateless_architecture_test.dart` |
| WT-08 | §10 | Stream-error path, mutation-failure snackbars, per-card pending isolation, deterministic multi-record order, delete-cancel | A | `todo_screens_test.dart` |
| WT-09 | §10 | Component depth: AppTextField obscure/keyboard/maxLength/readOnly/suffix/external sync; dialog barrier-dismiss; optional-state variants; custom semantics | A | `core_widgets_test.dart` |
| WT-10 | §10 | TodoCard dedicated suite: content, completion styling, semantics, pending disable, overflow, dark theme | A | `todo_card_test.dart` |
| WT-11 | §10 | Extended matrix: breakpoint boundaries 599/600 & 839/840, phone landscape, 2.0 text scale, system theme, keyboard insets | A | `todo_screens_test.dart` |

## Manual / Device Verification

| ID | Req | Objective | Status | Evidence |
| --- | --- | --- | --- | --- |
| M-01 | FR-001..004 | Full CRUD on TECNO KF8 (Android 11) via adb | A-device | Phase 09/10 runs, `docs/screenshots/` |
| M-02 | §9 | Persistence across **process restart** (force-stop → relaunch) | A-device | Phase 10 verification |
| M-03 | §10 | Tablet runtime on `tablet_api36` emulator (2560×1600) | A-device | `docs/screenshots/tablet/light/list_populated.png`, `add_task.png`, `update_task.png` |
| M-04 | §10 | Light/dark theme, portrait/landscape on device | A-device | Phase 09/10 runs |
| IT-01 | §12 | `integration_test/` on-device suite | A-device | `app_test.dart` — TECNO KF8 + tablet_api36 (Phase 12) |
| IT-02 | FR-001..004 | E2E: full CRUD, no-op `updatedAt`, per-record isolation, rapid double-submit, route-controller disposal, discard-cancel, Hive close/reopen | A | `app_test.dart` |
| M-05 | §3 | Record-level persistence across **OS process kill**: seeded Hive box with identifiable probe record, `am force-stop`, relaunch, probe fields verified via semantics dump (PIDs 10730→10846) | A-device | Phase 13, TESTING.md §9 |
| M-06 | §3 | Profile-mode startup/resume/scroll/CPU/memory on TECNO KF8 (90 Hz, 200-record dataset) | A-device | TESTING.md §8 |
| M-07 | §12 | TalkBack bound to app window + semantics labels verified via uiautomator; spoken output unverified headless | P-device | TESTING.md §10 |
| M-08 | §7 | Android backup/D2D exclusion: `allowBackup=false` + `dataExtractionRules` in merged debug+release manifests | A | TD-17, TESTING.md §10 |

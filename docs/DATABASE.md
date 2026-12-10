# TaskNext — Database

## 1. Engine and Rationale

Local persistence uses **Hive CE 2.24.0** (`hive_ce`) with `hive_ce_flutter` 2.3.4 for Flutter storage-directory integration and `hive_ce_generator` 1.12.1 + `build_runner` for TypeAdapter code generation. Rationale and the Dart 3 compatibility constraint are documented in `docs/TECHNICAL_DECISIONS.md` (TD-01).

## 2. Initialization and Lifecycle

`lib/core/database/app_database.dart` (`AppDatabase`) is the single composition point:

- `initialize({String? path})` — called once from `app/bootstrap.dart` before `runApp`. Uses `Hive.initFlutter()` (application documents directory) in production; an explicit `path` selects an isolated directory for tests.
- Adapter registration goes through the generated `Hive.registerAdapters()` extension (`lib/hive_registrar.g.dart`, produced by `hive_ce_generator`), guarded by `Hive.isAdapterRegistered` so repeated initialization is safe.
- The typed box is opened once via `Hive.openBox<TodoModel>('todos')`; consumers read it through `AppDatabase.todos` — no per-operation box opening.
- `close()` closes all boxes and resets state; used by tests and app shutdown. It is never called while consumers are active.
- Initialization failures are logged (sanitized) and rethrown so bootstrap surfaces them rather than silently continuing with a broken store.

## 3. Schema

Single box `todos` (`DatabaseConstants.todoBoxName`), key = todo `id` (UUID v4 string).

`TodoModel` (`features/todo/data/models/todo_model.dart`), `@HiveType(typeId: 1)`:

| Field ID | Name | Type | Notes |
|---|---|---|---|
| 0 | id | String | primary key |
| 1 | title | String | normalized, ≤100 chars |
| 2 | description | String? | null when absent/blank |
| 3 | isCompleted | bool | default false |
| 4 | createdAtMs | int | UTC epoch milliseconds, immutable |
| 5 | updatedAtMs | int | UTC epoch milliseconds, mutation-only |

TypeAdapter `TodoModelAdapter` is generated (`todo_model.g.dart`) — do not edit by hand; regenerate with `dart run build_runner build --delete-conflicting-outputs`.

## 4. Mapping and Data Flow

`TodoMapper` converts `TodoEntity` ↔ `TodoModel`:

- `DateTime` ↔ epoch-millis `int`; entities always carry UTC `DateTime` (`isUtc: true` on read).
- `TodoEntity.reconstitute` re-validates persisted data — a corrupted record (e.g. blank title) surfaces as `ValidationFailure` rather than silently entering the domain or being discarded.
- `TodoLocalDataSource` performs awaited box operations keyed by id: `getById`, `getAll`, `create` (rejects duplicate ids with `ConflictFailure`), `update` (rejects missing ids with `NotFoundFailure` — prevents accidental overwrites), `delete` (same), `watchAll` (`box.watch()` → full sorted model list).
- `TodoRepositoryImpl` maps models→entities, sorts by `compareTodoEntities` (`createdAt` desc, `id` asc), and translates non-domain exceptions into `StorageFailure` with sanitized messages. Domain `Failure`s pass through untouched.

## 5. CRUD Behavior and Integrity

- All writes are awaited before returning; the UI never sees un-persisted state.
- Duplicate-id creation and missing-record update/delete are rejected at the data-source boundary.
- Concurrent updates to the same record are serialized by `UpdateTodo`'s internal queue (TD-13), so read-modify-write cycles cannot lose each other's changes; the data-source existence check additionally ensures an update racing a delete fails with `NotFoundFailure` instead of resurrecting the record.
- No-op updates never reach the box (Phase 06 entity returns `this`; use case skips the write).

## 6. Security and Privacy Assessment

| Threat | Assessment |
|---|---|
| Local confidentiality of todo content | Data sits in the app sandbox; other apps cannot read it on a non-rooted device. **No encryption at rest implemented** — residual risk accepted: content is personal todos, not credentials. |
| Encryption at rest (Hive CE supports AES-256 with a key) | Evaluated and **deferred**: would require a secure key store (e.g. `flutter_secure_storage` — new dependency needing approval) plus key-loss recovery semantics. Not justified for this threat model; revisiting requires approval. |
| Key management | N/A — no keys stored or generated. |
| Data integrity | Typed-box schema, stable typeId/fieldIds, awaited writes, duplicate/missing guards, corruption surfaced as failure. |
| Unauthorized access | No permissions declared beyond defaults; no network access; no content logging. |
| Platform backup | **Resolved (Phases 10+13):** `android:allowBackup="false"` plus `android:dataExtractionRules` (`res/xml/data_extraction_rules.xml`) explicitly exclude all app-private domains from both cloud backup and Android 12+ device-to-device transfer — verified in merged debug and release manifests. iOS: Hive file sits in the app sandbox and would be included in standard iOS device backups (no `NSURLIsExcludedFromBackupKey` set) — residual risk documented; iOS runtime unverified. Actual transfer/restore not device-tested. |
| Dependency risk | `hive_ce` family pinned to exact versions ≥7 days old; `pubspec.lock` committed. |

## 7. Schema Evolution

- Never reuse or renumber existing `typeId`/field ids. New fields get new ids with defaults; removed fields keep their ids reserved.
- A future field addition requires a new `@HiveField(n)` plus mapper/default handling — no migration framework needed at this schema size.
- Box name and typeId are centralized in `DatabaseConstants`.

## 8. Performance Measurements (actual)

Environment: Windows 11 dev machine, Dart VM via `flutter test`, Hive CE file storage in temp dir, dataset = 1,000 todos. Reproduce with `flutter test test/database/todo_performance_test.dart`.

| Operation | Measured |
|---|---|
| Seed 1,000 creates | ~302 ms (~0.3 ms/write) |
| `getAll` (1,000 records, map + sort) | ~6 ms |
| `getById` | <1 ms |
| `update` | ~2 ms |
| `delete` | ~1 ms |

Design choices supporting this: single typed box reused (no reopen per op), key-based access, awaited writes, `watch()` mapped to full-list emissions (acceptable at this scale; revisit with pagination only if datasets grow large). Timings are VM-level.

### Phase 13 extended benchmark (Dart VM, isolated Hive, 100/1,000/5,000 records)

| Dataset | openBox | create/op | update/op | delete/op | read+map+sort | storage |
|---|---|---|---|---|---|---|
| 100 (+200 transient) | ~50 ms (cold) | ~345 µs | ~618 µs | ~384 µs | ~21 ms @300 entities | 54 KiB |
| 1,000 | ~6 ms | ~151 µs | ~241 µs | ~180 µs | ~4.4 ms @1,200 | 325 KiB |
| 5,000 | ~6 ms | ~115 µs | ~123 µs | ~102 µs | ~18.7 ms @5,200 | 1.6 MiB |

`box.watch()` put→listener latency p50 ≈0 µs, p95 ≈1 ms. Populated-box
reopen ~20–61 ms. Even at 5,000 records the full read+map+sort path
stays within roughly one 60 Hz frame budget — no pagination, caching,
or indexing warranted. Methodology: temporary Dart harness driving the
real `TodoModel` box (deleted after use; not part of the suite).

## 9. Testing

`test/database/todo_data_layer_test.dart` — real Hive CE in per-test temp directories: idempotent init, adapter registration, CRUD round-trips, close/reopen persistence, deterministic ordering, null-description clearing, completion toggles, duplicate rejection, missing records, corrupted-record failure, storage-error mapping, `watchAll` emissions, entity↔model round-trip. `test/database/todo_performance_test.dart` — reproducible benchmark above.

Database close/reopen tests verify file-level persistence; they are distinct from full application-restart verification (covered by integration tests in Phase 12).

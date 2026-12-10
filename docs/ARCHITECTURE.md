# TaskNext — Architecture

## 1. Architectural Style

**Feature-First Clean Architecture with MVVM**, implemented with GetX.

- **Feature-First:** all todo functionality is self-contained under `lib/features/todo/`.
- **Clean Architecture:** dependencies point inward — presentation → domain, data → domain.
- **MVVM:** Views observe ViewModels; ViewModels expose immutable state and delegate to use cases.

## 2. Layer Responsibilities and Dependency Direction

```mermaid
graph TD
    subgraph Presentation
        V[Views / Screens]
        VM[ViewModels - GetxController]
        W[Reusable Widgets]
        B[Bindings]
    end
    subgraph Domain
        E[TodoEntity]
        F[Failures]
        R[TodoRepository contract]
        UC[Use Cases]
    end
    subgraph Data
        M[Hive Persistence Model]
        TA[Generated TypeAdapter]
        DS[Local Data Source]
        RI[Repository Implementation]
        MP[Entity/Model Mapper]
    end
    subgraph Core
        TH[Theme]
        VA[Validators]
        WT[Global Widgets]
        CF[Constants]
    end
    V --> VM
    VM --> UC
    VM --> W
    B --> VM
    UC --> R
    RI --> R
    RI --> DS
    DS --> M
    DS --> TA
    RI --> MP
    MP --> E
    V --> WT
    VM --> VA
    V --> TH
```

Rules:

- Domain imports nothing from Flutter, GetX, Hive, or data-layer types.
- Presentation never imports Hive, persistence models, or data sources.
- Data never imports presentation.
- Only the composition root (`app/`) imports all layers.

## 3. Runtime Data Flow

```mermaid
sequenceDiagram
    participant U as User
    participant V as View
    participant VM as ViewModel
    participant UC as Use Case
    participant R as Repository (contract)
    participant RI as Repository Impl
    participant DS as Data Source
    participant H as Hive Box

    U->>V: Tap "Add" / edit / delete / toggle
    V->>VM: invoke command
    VM->>VM: set isSubmitting = true (duplicate guard)
    VM->>UC: execute(params)
    UC->>R: call contract method
    R->>RI: dispatch
    RI->>DS: persistence operation
    DS->>H: awaited write/read
    H-->>DS: result
    DS-->>RI: model(s)
    RI->>MP: model → entity
    RI-->>UC: entity / failure
    UC-->>VM: result
    VM->>VM: update Rx state, isSubmitting = false
    VM-->>V: Obx rebuild
    V-->>U: feedback (snackbar / dialog)
```

The list ViewModel holds the authoritative in-memory list; every mutation flows through the repository and the list is reloaded/refreshed from the single source of truth (the Hive box via the data source).

## 4. Application Composition and GetX Wiring

```mermaid
graph TD
    A[main.dart] --> B[bootstrap.dart]
    B --> C[Hive.init + adapter registration]
    B --> D[InitialBinding]
    D --> E[Repositories / DataSources - lazyPut]
    D --> F[Use Cases - lazyPut]
    G[GetMaterialApp] --> H[AppRoutes.pages]
    H --> I[/todos - InitialBinding + TodoListBinding/]
    H --> J[/todos/add - TodoFormBinding/]
    H --> K[/todos/update/:id - TodoFormBinding/]
    I --> VM1[TodoListViewModel]
    J --> VM2[TodoFormViewModel - add mode]
    K --> VM3[TodoFormViewModel - update mode]
```

- **InitialBinding** registers app-scoped dependencies via `Get.lazyPut(..., fenix: true)`: `TodoLocalDataSource` (wrapping the `AppDatabase.todos` box opened during bootstrap), `TodoRepository` → `TodoRepositoryImpl`, and the six use cases (`GetTodos`, `WatchTodos`, `GetTodoById`, `CreateTodo`, `UpdateTodo`, `DeleteTodo`). `fenix: true` is required: GetX `SmartManagement.full` disposes non-permanent dependencies when a route pops, which would otherwise break later routes that still need the use-case graph (e.g. add → back → update). The data-source → repository → use-case chain resolves lazily on first `Get.find`.
- **Route Bindings** (`TodoListBinding`, `TodoFormBinding`) register screen-scoped ViewModels with `Get.put`, so each route gets a fresh controller and state cannot leak between Add and Update.
- ViewModels receive dependencies via constructor injection; `Get.find` is used only inside bindings.
- `onClose()` disposes controllers, text controllers, focus nodes, and workers.

## 5. Project Structure

```text
lib/
├── main.dart                     # entry point → bootstrap
├── app/
│   ├── app.dart                  # GetMaterialApp, theme, routes
│   ├── bootstrap.dart            # async init: Hive, bindings, error zone
│   ├── bindings/                 # InitialBinding
│   └── routes/                   # AppRoutes, AppPages
├── core/
│   ├── constants/                # routes, box names, adapter/field IDs, limits, messages
│   ├── database/                 # Hive init + adapter registration
│   ├── errors/                   # Failure types, exception mapping
│   ├── extensions/               # e.g. DateTime display formatting
│   ├── responsive/               # breakpoints, screen-class utils, ResponsiveContainer
│   ├── theme/                    # AppTheme: light/dark/system, tokens, component themes
│   ├── utils/                    # logDiagnostic and small shared helpers
│   ├── validators/               # shared input validators
│   └── widgets/                  # AppButton, AppTextField, AppLoadingIndicator,
│                                 # AppEmptyState, AppErrorState, AppConfirmationDialog
└── features/
    └── todo/
        ├── data/
        │   ├── datasources/      # TodoLocalDataSource (Hive box access)
        │   ├── models/           # TodoModel (@HiveType) + generated adapter
        │   ├── mappers/          # TodoMapper: model ↔ entity
        │   └── repositories/     # TodoRepositoryImpl
        ├── domain/
        │   ├── entities/         # TodoEntity (immutable)
        │   ├── repositories/     # TodoRepository contract
        │   └── usecases/         # GetTodos, WatchTodos, GetTodoById, CreateTodo, UpdateTodo, DeleteTodo
        └── presentation/
            ├── bindings/         # TodoListBinding, TodoFormBinding
            ├── states/           # immutable state snapshots if needed beyond Rx fields
            ├── viewmodels/       # TodoListViewModel, TodoFormViewModel
            ├── widgets/          # TodoCard, TodoForm, completion indicator
            └── views/
                ├── todo_list/    # TodoListView
                ├── add_todo/     # AddTodoView
                └── update_todo/  # UpdateTodoView
```

No barrel files; no empty directories. Files are created only when they carry a responsibility.

## 6. Domain Layer

- `TodoEntity`: immutable; fields `id`, `title`, `description?`, `isCompleted`, `createdAt`, `updatedAt` (UTC `DateTime`); value equality; `copyWith`.
- `TodoRepository` contract: `getAll`, `watchAll`, `getById`, `create`, `update`, `delete` — async methods throwing typed `Failure`s (`ValidationFailure`, `NotFoundFailure`, `StorageFailure`); no storage types cross the boundary.
- Use cases (no generic base class): `GetTodos`, `WatchTodos`, `GetTodoById`, `CreateTodo`, `UpdateTodo`, `DeleteTodo`. Completion changes flow through `UpdateTodo`; `GetTodos` applies the deterministic sort (`createdAt` desc, `id` asc).
- Validation rules live in domain: title required/≤100 after trim; description optional/≤500, blank→null; timestamps in UTC; sort `createdAt` desc, `id` asc. `validateTodoFields` exposes the same rules as per-field messages for presentation feedback, so UI and domain validation cannot diverge.
- `UpdateTodo` serializes its read-modify-write cycle through an internal future queue (see §11).

## 7. Data Layer and Hive Schema

| Item | Value |
|---|---|
| Engine | Hive CE (`hive_ce` 2.24.0) — Dart 3 compatible continuation of Hive |
| Flutter integration | `hive_ce_flutter` (`Hive.initFlutter()`), initialized in `app/bootstrap.dart` via `AppDatabase` |
| Codegen | `hive_ce_generator` + `build_runner`; generated `TodoModelAdapter` and `hive_registrar.g.dart` (checked in) |
| Box name | `todos` (`DatabaseConstants.todoBoxName`) |
| Adapter | `TodoModelAdapter`, typeId **1** (`DatabaseConstants.todoTypeId`) |
| Model fields | field 0 `id` String, 1 `title` String, 2 `description` String?, 3 `isCompleted` bool, 4 `createdAt` int (msSinceEpoch UTC), 5 `updatedAt` int |
| Storage | app documents directory via `Hive.initFlutter()` |
| Lifecycle | opened once at bootstrap; closed only on app termination; never closed while consumers active |
| Reactivity | `box.watch()` stream for list observation where appropriate |

Timestamps persist as UTC epoch milliseconds for adapter simplicity and timezone independence; entities expose UTC `DateTime`; UI formats to local time.

**Schema evolution:** stable typeId/fieldIds; new fields get new IDs with defaults; no migration framework needed for this schema size (documented in `docs/DATABASE.md`).

## 8. Presentation Layer

- **State:** immutable snapshots — `TodoListState` (`initial`/`loading`/`ready`/`error`, `todos`, `errorMessage`, `pendingIds`, `operationErrorMessage`) and `TodoFormState` (`initial`/`loading`/`ready`/`submitting`/`success`/`failure`, field values, `original`, per-field errors, `submitErrorMessage`, `isDirty`). Held in `Rx<>` fields; `Obx` scopes rebuilds narrowly.
- `TodoListViewModel` (`GetxController`): subscribes once to `WatchTodos` in `onInit` (single authoritative stream), performs an initial `GetTodos` read that is discarded if the stream already delivered newer data, exposes `toggleCompletion`/`deleteTodo` returning `Future<bool>` with per-id `pendingIds` guards, `retry()` for recovery, and cancels the subscription in `onClose`.
- `TodoFormViewModel` (`GetxController`): shared by Add and Update via isolated route-scoped instances (`todoId == null` → add mode). Loads the existing todo via `GetTodoById` in update mode, owns the `TextEditingController`s and `allowPop` flag (all UI is stateless), populates fields, detects dirty state, validates through `validateTodoFields`, prevents duplicate submits via `isSubmitting`, and returns typed `bool` outcomes with failure details in state. No `BuildContext` or widget types retained.
- **Stale-form safety (TD-16):** on update submit, the ViewModel diffs each field against the `original` snapshot loaded at open time and forwards only intentionally changed fields to `UpdateTodo` (`todoFieldUnset` sentinel for untouched description). Untouched fields always reflect the newest persisted state, so a stale form cannot silently overwrite concurrent changes (e.g. a list completion toggle); same-field conflicts resolve last-write-wins.
- **Strict stateless policy (Phase 10):** zero project-owned `StatefulWidget`/`State<T>`/`setState`/`StatefulBuilder`. All mutable UI resources (text controllers, focus, pop-allowance, workers) live in GetX controllers and are disposed in `onClose`. `UnsavedChangesGuard` (feature widget) centralizes the `PopScope` dirty-check + discard dialog for both form routes; `closeFormRoute` defers `Get.back` one frame so `canPop` observes the rebuilt flag. Enforced by `test/architecture/stateless_architecture_test.dart`.
- Routes:

| Route | Binding | Notes |
|---|---|---|
| `/todos` | InitialBinding + TodoListBinding | initial route |
| `/todos/add` | TodoFormBinding | form mode = create |
| `/todos/update/:id` | TodoFormBinding | resolves `id` param; invalid/missing → safe pop + snackbar |

Navigation uses `Get.toNamed`/`Get.back`; no mutable Hive objects passed between routes (ID only).

## 9. Reusable Components

- **Global (`core/widgets/`):** `AppButton` (`AppButtonVariant.primary`/`secondary`/`destructive`, loading/disabled states, optional icon, responsive width), `AppTextField` (optional `errorText`), `AppLoadingIndicator`, `AppEmptyState`, `AppErrorState` (retry), `showAppConfirmationDialog` (single implementation; horizontal `Row` of two `AppButton`s — secondary Cancel left, primary/destructive confirm right, inside bounded dialog content), `showAppSnackBar`. Feature-independent.
- **Feature (`features/todo/presentation/widgets/`):** `TodoCard` (single implementation for all records/themes/orientations; accessible checkbox semantics, completed strikethrough + muted color — not color-only, edit/delete `IconButton`s with tooltips, per-item pending guard), `TodoForm` (single shared add/edit form: fields, live grapheme counters, completion toggle for update mode, error display, single `AppButton` submit configured by `submitLabel`), and `UnsavedChangesGuard` (shared `PopScope` guard for both form routes).
- **Screens (`views/`):** `TodoListView`, `AddTodoView`, `UpdateTodoView` — exactly three primary screens. Form views wrap content in `PopScope` for unsaved-change confirmation and constrain width to `AppSizes.formMaxWidth` on expanded layouts.

## 10. Error Handling

- Domain/data throw typed `Failure`s (`ValidationFailure`, `NotFoundFailure`, `StorageFailure`) mapped from Hive exceptions at the data-source boundary.
- ViewModels convert failures into UI state/snackbar messages; raw exceptions never reach users.
- Logging limited to diagnostics without todo content.

## 11. Concurrency and Duplicate-Action Prevention

- **Serialized updates:** `UpdateTodo` chains every call onto an internal `Future` queue, so concurrent read-modify-write cycles (form edits, rapid completion toggles) cannot interleave and lose each other's changes. The queue lives on the app-scoped use-case instance, covering all update paths.
- **Existence checks at write time:** `TodoLocalDataSource.create/update/delete` re-check key presence synchronously before writing, so an update racing a delete fails with `NotFoundFailure` instead of resurrecting the record.
- **Duplicate-action prevention:** `TodoFormViewModel.submit` ignores re-entry while `submitting`; `TodoListViewModel` tracks `pendingIds` and ignores concurrent mutations of the same todo. Delete confirmation disables actions while in flight (Phase 09).
- **No-op write prevention:** unchanged submissions short-circuit in the form ViewModel (`isDirty`), and `TodoEntity.update`/`UpdateTodo` skip persistence when nothing changed.
- Hive box operations are awaited; single-isolate access avoids races.

## 12. Testing Architecture

| Level | Approach |
|---|---|
| Unit | Plain `flutter test`/`test` on entities, validation, use cases — deterministic injected clocks/IDs; `InMemoryTodoRepository` (test-only) with failure injection |
| Database/Repository | Real Hive CE in a temporary directory (`Directory.systemTemp` + `AppDatabase.initialize(path:)`), adapter registered, box closed per test |
| ViewModel | Manual construction with use cases over `InMemoryTodoRepository`; plus `test/presentation/` ViewModel tests wired to real Hive |
| Widget | `pumpWidget` with `GetMaterialApp` + test bindings; real Hive in temp dirs |
| Architecture | Source-level scan forbidding `StatefulWidget`/`State<`/`setState`/`StatefulBuilder` |

GetX registrations are isolated per test via fresh `GetMaterialApp` instances and explicit `Get.delete`/`Get.reset` cleanup. See `docs/TESTING.md` for strategy and measured coverage.

## 13. Theme and Design System

`core/theme/app_theme.dart` exposes `lightTheme`, `darkTheme`; `ThemeMode.system` default. Centralizes `ColorScheme`, `TextTheme`, spacing/radii/dimens, button/input/card/dialog/appbar/FAB styles. Screens consume `Theme.of(context)` only — no hardcoded colors.

## 14. Offline Privacy and Platform Backup

- Zero network usage; release manifest declares no permissions.
- Android backup fully excluded: `android:allowBackup="false"` plus `android:dataExtractionRules` excluding all app-private domains from cloud backup and Android 12+ device-to-device transfer (TD-17, verified in merged manifests). Storage is **not encrypted at rest** — residual risk documented in TD-18/DATABASE.md §6. iOS backup inclusion remains an open item pending macOS verification.

## 15. Reproducibility

- FVM Flutter 3.50.2 pinned; `pubspec.lock` committed; `build_runner` generation reproducible; CI pins the same SDK.

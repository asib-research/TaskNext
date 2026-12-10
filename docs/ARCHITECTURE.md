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

- **InitialBinding** registers app-scoped dependencies once: data source, repository implementation, and shared use cases via `Get.lazyPut` (created on first `Get.find`).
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
│   ├── helpers/                  # small shared helpers (id gen if not via uuid pkg)
│   ├── responsive/               # breakpoints, screen-class utils, ResponsiveContainer
│   ├── services/                 # app-scoped services if justified
│   ├── theme/                    # AppTheme: light/dark/system, tokens, component themes
│   ├── utils/                    # Result/Either-style helpers if needed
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
        │   └── usecases/         # GetTodos, CreateTodo, UpdateTodo, DeleteTodo, ToggleTodo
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
- Use cases (no generic base class): `GetTodos`, `CreateTodo`, `GetTodoById`, `UpdateTodo`, `DeleteTodo`. Completion changes flow through `UpdateTodo`; `GetTodos` applies the deterministic sort (`createdAt` desc, `id` asc).
- Validation rules live in domain: title required/≤100 after trim; description optional/≤500, blank→null; timestamps in UTC; sort `createdAt` desc, `id` asc.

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

- `TodoListViewModel` (`GetxController`): `RxList<TodoEntity>` or state object, loading/error flags, commands `refresh`, `delete`, `toggle`. Listens to box changes or reloads after mutations — single source of truth.
- `TodoFormViewModel` (`GetxController`): shared by Add and Update via isolated route-scoped instances; mode flag (`isEditing`), prefilled values for update, `TextEditingController`s, `isSubmitting` guard, validation, `submit()` dispatching to `CreateTodo` or `UpdateTodo`.
- States: immutable snapshots where practical; `Obx` scoped to minimal widgets.
- Routes:

| Route | Binding | Notes |
|---|---|---|
| `/todos` | InitialBinding + TodoListBinding | initial route |
| `/todos/add` | TodoFormBinding | form mode = create |
| `/todos/update/:id` | TodoFormBinding | resolves `id` param; invalid/missing → safe pop + snackbar |

Navigation uses `Get.toNamed`/`Get.back`; no mutable Hive objects passed between routes (ID only).

## 9. Reusable Components

- **Global (`core/widgets/`):** `AppButton` (loading state), `AppTextField`, `AppLoadingIndicator`, `AppEmptyState`, `AppErrorState`, `AppConfirmationDialog`.
- **Feature (`features/todo/presentation/widgets/`):** `TodoCard` (completion indicator + edit/delete), `TodoForm` (shared by add/update), `TodoCompletionToggle`.
- **Screen-specific:** kept inside each view folder only when truly exclusive.

## 10. Error Handling

- Domain/data throw typed `Failure`s (`ValidationFailure`, `NotFoundFailure`, `StorageFailure`) mapped from Hive exceptions at the data-source boundary.
- ViewModels convert failures into UI state/snackbar messages; raw exceptions never reach users.
- Logging limited to diagnostics without todo content.

## 11. Concurrency and Duplicate-Action Prevention

- `isSubmitting` flag in form ViewModels disables buttons and ignores re-entry.
- Delete confirmation dialog disables actions while a delete is in flight.
- Hive box operations are awaited; single isolate access avoids races.

## 12. Testing Architecture

| Level | Approach |
|---|---|
| Unit | Plain `flutter test`/`test` on entities, validation, use cases, mappers — no Flutter binding needed where possible |
| Database/Repository | Real Hive CE in a temporary directory (`Directory.systemTemp` + `Hive.init(path)`), adapter registered, box opened/closed per test |
| ViewModel | `Get.testMode`/manual `Get.put` overrides with mocktail fakes; reset registrations in `tearDown` |
| Widget | `pumpWidget` with `GetMaterialApp` + test bindings; fake repositories |
| Integration | `integration_test` on device/emulator against real Hive in app sandbox |

GetX registrations are isolated per test via `Get.reset()`/fresh `GetMaterialApp` instances.

## 13. Theme and Design System

`core/theme/app_theme.dart` exposes `lightTheme`, `darkTheme`; `ThemeMode.system` default. Centralizes `ColorScheme`, `TextTheme`, spacing/radii/dimens, button/input/card/dialog/appbar/FAB styles. Screens consume `Theme.of(context)` only — no hardcoded colors.

## 14. Offline Privacy and Platform Backup

- Zero network usage; no permissions beyond defaults.
- Android `allowBackup`/`fullBackupContent` reviewed in Phase 16; disclosed in Play Data Safety. Todo data may be included in platform backup — documented, not encrypted (no false encryption claims).

## 15. Reproducibility

- FVM Flutter 3.50.2 pinned; `pubspec.lock` committed; `build_runner` generation reproducible; CI pins the same SDK.

# TaskNext — Requirements

## 1. Requirements Gathering Summary

Requirements were supplied as a master project specification for a Flutter technical assessment. No stakeholder interviews were conducted; all requirements below are derived from that specification. Items marked **(A)** are engineering assumptions proposed by the development team pending approval; all others are confirmed requirements.

## 2. Stakeholders and User Stories

**Primary stakeholder:** assessment evaluators reviewing architecture, code quality, testing, and release readiness.

**User stories:**

- As a user, I want to create a todo with a title and optional description so I can capture tasks quickly.
- As a user, I want to see all my todos so I can review what needs doing.
- As a user, I want to edit a todo's title, description, and completion status so I can keep tasks accurate.
- As a user, I want to delete a todo with confirmation so I don't lose tasks by accident.
- As a user, I want my todos to persist across restarts without an account or internet connection.

## 3. Functional Requirements

### FR-001 — Create Todo

- Required title; optional description.
- Input validated and normalized (trimmed; empty/whitespace rejected).
- Unique ID generated; `createdAt`/`updatedAt` set; `isCompleted = false`.
- Persisted via Hive; duplicate submissions prevented; success/failure handled; list refreshed.

**Acceptance criteria:**
- AC-001.1: Submitting a valid title creates a persisted todo visible in the list. *(Planned test: UT/DB/VM/WT/IT)*
- AC-001.2: Empty or whitespace-only title shows validation error and creates nothing.
- AC-001.3: Rapid double-tap on create produces exactly one todo.
- AC-001.4: Title/description exceeding limits are rejected with a clear message.
- AC-001.5: Created todo survives application restart.

### FR-002 — Read Todo

- All persisted todos retrieved and displayed with title, optional description, completion status.
- Deterministic ordering; loading, empty, success, and error states handled; retry supported.

**Acceptance criteria:**
- AC-002.1: List renders todos in deterministic order (proposed: `createdAt` descending, ID tiebreak — **(A)**).
- AC-002.2: Empty database shows a meaningful empty state, not a blank screen.
- AC-002.3: Persistence errors surface an error state with retry.
- AC-002.4: Data persists across application restarts.

### FR-003 — Update Todo

- Todo retrieved by stable ID; form prepopulated; title, description, and completion status editable.
- Validation applied; `createdAt` preserved; `updatedAt` refreshed; persisted; duplicates prevented.
- Missing records handled gracefully.

**Acceptance criteria:**
- AC-003.1: Update form shows existing title/description and completion control.
- AC-003.2: Saving updates fields, preserves `createdAt`, refreshes `updatedAt`, and persists.
- AC-003.3: Toggling completion status persists without opening the full edit flow being mandatory.
- AC-003.4: Invalid ID or deleted record navigates safely back with feedback; no crash.
- AC-003.5: Rapid double-tap on save produces a single update.

### FR-004 — Delete Todo

- Delete action requires confirmation; cancellation supported; confirmed deletion persists; list updates; duplicates prevented.

**Acceptance criteria:**
- AC-004.1: Delete shows a confirmation dialog; cancel leaves the todo intact.
- AC-004.2: Confirming removes the todo from storage and the list.
- AC-004.3: Rapid repeated delete requests cannot double-delete or error.
- AC-004.4: Deleting an already-missing record is handled gracefully.

## 4. Non-Functional Requirements

| ID | Requirement |
|---|---|
| NFR-01 | Maintainability: feature-first clean architecture; no business logic in views; no Flutter/Hive imports in domain. |
| NFR-02 | Scalability: structure supports additional features without restructuring; avoid overengineering. |
| NFR-03 | Reliability: awaited Hive writes; no swallowed exceptions; predictable error states. |
| NFR-04 | Performance: lazy list rendering; narrow `Obx` scopes; no blocking UI work. |
| NFR-05 | Accessibility: sufficient contrast, ≥48dp touch targets, semantics, non-color-only completion indicators. |
| NFR-06 | Responsiveness: portrait/landscape, phone/tablet, SafeArea, large text scaling. |
| NFR-07 | Security/privacy: no secrets, no permissions beyond defaults, no network calls, no analytics, no todo content transmitted. |
| NFR-08 | Testability: constructor-injected dependencies; domain logic independent of Flutter/GetX/Hive. |
| NFR-09 | Platform compatibility: Android primary; iOS-compatible source maintained (iOS build not verified unless performed). |
| NFR-10 | Reproducibility: `pubspec.lock` committed; build_runner code generation reproducible; CI pins Flutter 3.50.2. |
| NFR-11 | Production readiness: release signing via secure local config; no credentials in repo; store materials prepared. |

## 5. Screens (exactly three primary screens)

| Screen | Route (planned) | Responsibilities |
|---|---|---|
| Todo List | `/todos` | Header, todo list, completion indicators, edit/delete actions, add action, empty/loading/error states, retry. |
| Add Todo | `/todos/add` | Title + optional description inputs, validation, create action, submission progress, feedback, safe back. |
| Update Todo | `/todos/update/:id` | Prepopulated form, completion control, validation, save action, progress, feedback, safe back. |

Deletion uses a confirmation dialog (not a screen). Dialogs, snackbars, and native launch screens are not primary screens.

## 6. Data Model and Business Rules

**TodoEntity** (immutable):

| Field | Type | Rule |
|---|---|---|
| id | String | UUID v4 generated at creation; stable identifier. |
| title | String | Required; trimmed; 1–100 chars **(A)**. |
| description | String? | Optional; trimmed; empty → null; max 500 chars **(A)**. |
| isCompleted | bool | Default false; toggled via update. |
| createdAt | DateTime | Set once at creation; never modified. |
| updatedAt | DateTime | Set at creation; refreshed on every update. |

**Business rules:**
- BR-01: Title must be non-empty after trimming.
- BR-02: Description, when present, is trimmed; blank becomes null.
- BR-03: Sorting is deterministic: `createdAt` descending, `id` ascending tiebreak **(A)**.
- BR-04: `updatedAt` changes only when mutable fields change.
- BR-05: Missing record on update/delete returns a typed failure, not a crash.
- BR-06: All persistence writes are awaited before UI state commits.

## 7. Validation, Normalization, Limits

- Validation occurs in domain (business rules) and is surfaced in presentation.
- Normalization: `trim()` title and description before persistence.
- Length limits (proposed, adjustable): title ≤ 100 chars, description ≤ 500 chars, enforced with user-facing messages.
- Input is single-line for title; description may be multiline.

## 8. CRUD Edge-Case Behavior

| Case | Expected behavior |
|---|---|
| Empty/whitespace title | Inline validation error; nothing persisted. |
| Oversized input | Validation error with limit message. |
| Invalid/missing ID on update route | Safe navigation back + snackbar feedback. |
| Record deleted between open and save | Graceful failure; no crash; list stays consistent. |
| DB write failure | Error surfaced; state not optimistically corrupted. |
| Unsaved form changes + back | Confirmation or safe discard (decided in Phase 09). |
| Navigation during submission | Submission state prevents conflicting actions; controller lifecycle safe. |

## 9. Offline Persistence

- Hive local database; no network dependency anywhere in the app.
- Data survives process death and device reboot.
- No cloud sync, backup, or export in scope.

## 10. UI/UX, Accessibility, Responsiveness, Theme

- Material Design 3; centralized light, dark, and system themes (system default).
- Clear hierarchy, consistent spacing/typography/radii from `core/theme/`.
- Meaningful empty state; loading and error states with retry.
- Duplicate-action prevention via submission flags.
- Keyboard-aware forms, focus management, safe back navigation.
- Responsive layouts for phone and tablet, both orientations, large text scaling.
- Accessibility: contrast-checked palette, semantic labels, completion shown via icon + text/strikethrough (not color alone).

## 11. Security and Privacy

- No secrets or keys in source or repo.
- No permissions beyond platform defaults.
- No analytics, tracking, ads, or network calls.
- Todo content never leaves the device.
- Platform auto-backup behavior **resolved (Phases 10+13)**: `allowBackup="false"` + `dataExtractionRules` exclude all app data from cloud backup and device-to-device transfer (TD-15/TD-17); Play Data Safety disclosure still pending in Phase 16.

## 12. Testing, Documentation, Release Requirements

- Meaningful automated tests: unit, database, repository, view-model, widget, integration — with real coverage output.
- Test case catalog (`docs/TEST_CASES.md`) with IDs UT/DB/RT/VM/WT/IT and requirement traceability.
- Full documentation set per specification; actual runtime screenshots.
- GitHub-ready repo, conventional commits, GitHub Actions CI pinning Flutter 3.50.2.
- Android release APK + AAB; Play Store submission preparation (listing, privacy policy draft, data safety guidance) — external submission requires approval.

## 13. Scope Exclusions

Authentication, user profiles, backend/REST, Firebase/cloud sync, internet-dependent features, notifications/reminders, categories/tags/priorities/due dates, search/filtering, analytics/ads, payments, social features, onboarding/settings screens, additional screens, custom splash screens, unrelated integrations.

## 14. Assumptions, Constraints, Dependencies

**Assumptions (A):**
- Title limit 100 chars; description limit 500 chars.
- Sort order: `createdAt` descending, `id` tiebreak.
- Single shared form ViewModel for add/update is acceptable if lifecycle separation is clean (decide Phase 08).
- Completion toggle lives on the list item and/or update screen (both permitted by FR-003).

**Constraints:**
- Mandatory SDK: Flutter 3.50.2 / Dart 3.14.2 / DevTools 2.61.0 (verified Phase 01).
- GetX and Hive mandatory; no substitutes without approval.
- Flutter/Dart commands must run in PowerShell/CMD (Git Bash wrapper incompatibility, Phase 01).
- Application ID requires approval before release configuration.

**Dependencies:** FVM Flutter 3.50.2, Android SDK 37.0.0, JDK 17, physical device TECNO KF8 + emulators phone_api36/tablet_api36 (all verified Phase 01). Selected package versions and the Hive CE substitution are documented in `docs/TECHNICAL_DECISIONS.md` (pending approval).

## 15. Requirements Traceability Matrix (planned references)

| Req | Implementation (planned) | Tests (planned) |
|---|---|---|
| FR-001 | `features/todo` add flow, `CreateTodo` use case, `TodoFormViewModel` | UT-*, DB-*, VM-*, WT-*, IT-* |
| FR-002 | `TodoListViewModel`, `GetTodos` use case, list view | UT-*, DB-*, VM-*, WT-*, IT-* |
| FR-003 | `UpdateTodo` use case, update view, completion toggle | UT-*, DB-*, VM-*, WT-*, IT-* |
| FR-004 | `DeleteTodo` use case, confirmation dialog | UT-*, DB-*, VM-*, WT-*, IT-* |
| NFR-01..11 | Architecture, theme, tests, CI, release config | Review + automated checks |

Implementation and test references are planned until verified in later phases.

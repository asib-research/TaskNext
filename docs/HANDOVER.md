# Handover — TaskNext

Audience: engineers taking over this repository. Read [README.md](../README.md) first, then [ARCHITECTURE.md](ARCHITECTURE.md) and [TECHNICAL_DECISIONS.md](TECHNICAL_DECISIONS.md).

## 1. Project Status (end of Phase 14)

| Area | State |
|---|---|
| Implementation | Complete — FR-001–004, exactly 3 screens, all layers verified |
| Tests | 233/233 unit+widget pass; 10/10 integration on 2 device classes |
| Coverage | 98.9% non-generated line coverage (787/796); 97.9% raw |
| Builds | debug/profile/release APKs build; release is debug-signed |
| Docs | Complete set in `docs/`; README rewritten in Phase 14 |
| Git | `main`, conventional commits, `origin` → `https://github.com/asib-research/TaskNext.git` |

## 2. Architecture in One Paragraph

Feature-First Clean Architecture + MVVM + GetX. `lib/app/` is the composition root; `features/todo/{domain,data,presentation}` is the only feature. Domain is pure Dart (no Flutter/GetX/Hive imports). Presentation holds GetX ViewModels with immutable Rx state; **zero project-owned StatefulWidgets** — enforced by `test/architecture/stateless_architecture_test.dart`. Persistence is one Hive CE box; writes are serialized through `UpdateTodo`'s queue; form submits merge only changed fields (TD-16).

## 3. Everyday Commands

```powershell
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # only after schema change
flutter analyze && dart format --set-exit-if-changed . && flutter test
flutter test --coverage
flutter test integration_test -d <device-id>
flutter build apk --debug
```

Use PowerShell/CMD on Windows — Git Bash breaks the FVM wrapper.

## 4. Key Invariants (do not break)

- Exactly one each of `TodoCard`, `AppTextField`, `AppButton`, `TodoForm`, confirmation dialog, `UnsavedChangesGuard`, `ResponsiveContainer`.
- Cancel left / Delete right in one horizontal `Row`, both `AppButton`.
- Validation limits live only in `TodoLimits` (`todo_validation.dart`).
- Timestamps are UTC epoch-millis; ordering is `createdAt` desc, `id` asc.
- `UpdateTodo` serialization queue and `todoFieldUnset` sentinel semantics are load-bearing.
- No `BuildContext` in ViewModels; all disposal in `onClose`.

## 5. Known Limitations & Open Items

Carried forward deliberately — see also README "Known Limitations":

- **Phase 15:** remote `origin` configured (`github.com/asib-research/TaskNext`); CI workflow defined locally (`.github/workflows/ci.yml`). Remote repo was recreated empty after an earlier verified-green hosted run — re-push and hosted CI re-verification deferred to Phase 17; prior run is historical evidence only (TESTING.md §9).
- **Phase 16:** Android release prepared — `com.asibresearch.tasknext`, upload-key signing (git-ignored), signed APK+AAB verified, Play listing content in `docs/PLAY_LISTING.md`. Play Console submission is an owner action.
- **Phase 17:** final cleanup and handover verification.
- iOS never built/run (needs macOS); iOS backup exclusion undecided.
- Hive unencrypted at rest (TD-18); Android backup/D2D excluded but not transfer-tested.
- Frame timing/heap/energy unmeasured; TalkBack audio unverified.
- `deprecated_member_use` globally suppressed for `material.dart` (TD-10/TD-19) — revisit when GetX supports `material_ui`.

## 6. If Something Breaks

1. `flutter analyze` + `flutter test` first — 233 tests cover nearly all behavior.
2. Hive issues → check `DatabaseConstants` (box name, typeId) before touching adapters; never renumber field ids.
3. GetX lifecycle issues → check route `Bindings` and `fenix: true` on `InitialBinding`.
4. Device test flakes → integration suite uses real Hive in temp dirs; rerun sequentially per device.

# Google Play Listing Preparation — TaskNext

Submission-ready metadata for `com.asibresearch.tasknext` (versionName 1.0.0, versionCode 1). All declarations below reflect **actual verified app behavior** — no assumptions. Owner must review before entering into Play Console.

## 1. Store Listing

| Field | Value |
|---|---|
| App title | TaskNext |
| Short description (≤80 chars) | Manage your tasks offline — simple, fast, private. |
| Category | Productivity |
| Tags | To-Do, Task Manager, Offline |
| Content rating | Everyone (no objectionable content; see §5) |
| Price | Free |
| Ads declaration | **No ads** — app contains no advertising SDKs or ad units |
| In-app purchases | None |
| Target audience | General audience; not directed at children |

### Full description (≤4000 chars)

```
TaskNext is a clean, offline-first task manager that keeps your to-dos private and fast — no account, no cloud, no tracking.

CREATE, ORGANIZE, FINISH
• Add tasks in seconds with a title and optional notes
• Check off completed tasks with a satisfying tap
• Edit any task anytime — update the title, notes, or completion state
• Delete tasks you no longer need, with a confirmation step so nothing is lost by accident

PRIVATE BY DESIGN
• Everything stays on your device — your tasks never leave your phone
• Works fully offline: no internet connection required, ever
• No sign-up, no account, no personal data collected

BUILT FOR FOCUS
• Clean Material 3 design in light and dark themes
• Responsive layout that adapts to phones and tablets, portrait and landscape
• Fast and lightweight — opens instantly and stays out of your way

TaskNext does exactly what a todo app should do: help you remember what matters and check it off.
```

## 2. Release Notes (first release, versionCode 1)

```
Initial release.
• Create, read, update, and delete tasks
• Offline-first: all data stored locally on device
• Light and dark themes, phone and tablet layouts
• No account or internet connection required
```

## 3. Graphics Checklist (owner-supplied assets — validate before upload)

Play Console requires:

| Asset | Requirement | Status |
|---|---|---|
| App icon | 512×512 PNG, 32-bit, ≤1024 KB | Owner to supply/validate |
| Feature graphic | 1024×500 JPEG or PNG | Owner to supply/validate |
| Phone screenshots | ≥2, 1080–3840 px, 16:9 or 9:16 | `docs/screenshots/mobile/` has actual captures — confirm resolution/format suitability |
| Tablet screenshots | Optional but recommended | `docs/screenshots/tablet/` available |
| Promo video | Optional | N/A |

Do not upload `docs/screenshots/` debug captures directly without checking Play's min/max dimension rules.

## 4. Data Safety Form answers (based on actual behavior)

| Question | Answer |
|---|---|
| Does the app collect or share user data? | **No** — all data stored locally in an on-device database (Hive CE); no network permissions, no analytics, no crash-reporting SDK, no ads |
| Data stored on device | User-generated task content (titles, notes, completion state, timestamps) |
| Data encrypted in transit | N/A — no data transmitted |
| Data deletion | Uninstalling the app deletes all local data; in-app delete removes individual tasks |
| Committed to Play Families policy | N/A — not a children's app |

## 5. Other Console Declarations

- **App access:** All functionality available without login — declare "All or some functionality is restricted" = **No**.
- **Content rating (IARC questionnaire):** No violence, no user-generated content sharing, no location, no personal info → expected **Everyone**.
- **Target audience:** 18+ / general — not designed for children.
- **News/health/finance declarations:** N/A.
- **Government/health apps:** N/A.
- **Permissions declaration:** Release manifest contains no runtime permissions (verified via aapt — only auto-generated `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`).

## 6. Privacy Policy

Play requires a privacy policy URL for all apps. TaskNext collects no data, but a policy URL is still mandatory. Suggested minimal policy content (host anywhere static, e.g. GitHub Pages):

```
TaskNext Privacy Policy

TaskNext stores all task data exclusively on your device. The app has
no internet permission, collects no personal information, contains no
analytics or advertising SDKs, and never transmits data off your device.

Deleting a task or uninstalling the app permanently removes its data
from your device. No backups are created (Android backup and device
transfer are disabled in the app configuration).

Contact: asib.research@gmail.com
```

## 7. Signing & Submission Notes

- Upload `app-release.aab` (signed with the upload key; Google Play App Signing will re-sign with Google's managed key — enroll during first upload).
- Upload key certificate SHA-256: `1d831d5f75ebd3238086ab5250e824aea9e06f01bc20fdc81471b6f739611e41` — record this fingerprint; it identifies the upload key for reset requests.
- Never lose `android/app/upload-keystore.jks` + `android/key.properties` (both git-ignored). Store an offline backup.

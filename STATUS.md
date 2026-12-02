# STATUS.md: task ledger

The agent updates this file. It is the memory of the project across sessions. Status values: PENDING, BLOCKED (reason), IN PROGRESS (write-ahead note), DONE (commit and gate result), REVIEWED, VERIFIED (owner).

**Documentation set v0.1 (November 27, 2026): DRAFT.** Nothing is approved yet. No application code exists. The first action is the owner's review of `PROJECT_DOCUMENTATION/` and `DECISIONS.md` (open questions Q-001 onward).

| Task | Title | Status | Notes |
| --- | --- | --- | --- |
| T-00 | Project skeleton, lints, CI, flavors | IN PROGRESS | Owner approved T-00/T-01 (chat, 2026-12-01). Write-ahead: `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `lib/main.dart`, `lib/app.dart`, `lib/core/config/app_config.dart`, `test/core/config/app_config_test.dart`, `test/app_test.dart`, `README.md`, delete `test/widget_test.dart`. Blocked parts deferred: Q-001 platform/orientation, CI workflow, env URL files. |
| T-01 | Core network, envelope, error mapping | IN PROGRESS | Owner approved T-00/T-01 (chat, 2026-12-01). Write-ahead: `lib/core/{error,money,time,logging,network}/*.dart`, `test/core/{error,money,time,logging,network}/*_test.dart`, `test/helpers/*.dart`, `test/fixtures/api/{errors,envelope}/*.json`, `pubspec.yaml`, `pubspec.lock`. Protected modules created with owner approval. |
| T-02 | Secure storage and auth (login, sessions) | PENDING | |
| T-03 | App shell: router, theme, localization | PENDING | Theme waits for Q-029 (design inputs) |
| T-04 | Profile and availability | PENDING | `PATCH /availability` shape is PENDING_SHAPE |
| T-05 | Active job read, polling, local cache | PENDING | Active-job response shape is PENDING_SHAPE |
| T-06 | Outbox (offline queue) core | PENDING | |
| T-07 | Delivery flow (slice 1) | PENDING | Delivery route shapes are PENDING_SHAPE |
| T-08 | Ride flow and elder fare (slice 2) | PENDING | `confirm-elder-fare` is PENDING_SHAPE |
| T-09 | Offline payment record | PENDING | |
| T-10 | Unreachable customer and proof photo | PENDING | |
| T-11 | SOS | PENDING | Ride-only on the backend; see Q-009 |
| T-12 | Customer report | PENDING | |
| T-13 | Push device registration (FCM) | PENDING | The `driver_job_assigned` push (I-24) triggers a refresh |
| T-14 | Contact shortcuts | PENDING | Dispatch number source is Q-010 |
| T-15 | Device testing and release readiness | PENDING | |
| T-16 | History and work records | BLOCKED | No backend route exists (Q-008); pay records out of v1 (D-166) |

Session log, December 1, 2026 (planning only, no code written):

- Baseline: `flutter analyze` → "No issues found!"; `flutter test` → 1 test passed (the Flutter counter sample).
- `git status` / `git log` cannot run: the working directory is not a git repository. No write-ahead commit trail exists.
- Owner answers received in the planning conversation but **not yet recorded in `DECISIONS.md`**: package stack approved (P-01), polling 15 seconds (Q-002), neutral Material 3 theme (Q-029). `STATUS.md` is not the place for these; they need an owner entry in `DECISIONS.md`.
- Q-001 was supplied as a placeholder (`[target devices and OS, orientation]`), so it is still unanswered.
- Nothing may enter implement-task until the documents are APPROVED and P-01 is approved (`IMPLEMENTATION_ORDER.md` gate 1).

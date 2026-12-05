# STATUS.md: task ledger

The agent updates this file. It is the memory of the project across sessions. Status values: PENDING, BLOCKED (reason), IN PROGRESS (write-ahead note), DONE (commit and gate result), REVIEWED, VERIFIED (owner).

**Documentation set v0.1 (November 27, 2026): DRAFT.** Nothing is approved yet. No application code exists. The first action is the owner's review of `PROJECT_DOCUMENTATION/` and `DECISIONS.md` (open questions Q-001 onward).

| Task | Title | Status | Notes |
| --- | --- | --- | --- |
| T-00 | Project skeleton, lints, CI, flavors | DONE | Split A done and committed (`7c0fa11`): strict lints, `AppConfig`, bootstrap + placeholder app, README, gate commands. Splits B, C and D remain BLOCKED: B waits on Q-001 (platforms, minimum OS, orientation), C on the CI provider and which workflows are allowed, D on the dev/staging/prod `API_BASE_URL` values. No manifest, gradle or CI file was touched. |
| T-01 | Core network, envelope, error mapping | DONE | Committed `c8506d7` and pushed. Owner approved T-00/T-01 (chat, 2026-12-01). `core/network` and `core/error` created with owner approval. Gate: analyze clean, 57 tests. |
| T-02 | Secure storage and auth (login, sessions) | DONE | Committed `8ae90a4` (domain `567b49b`, core `9edfa57`, data `4e2b7cb`, blocs `a5d5bbb`). Gate: format clean, `flutter analyze` "No issues found!", `flutter test --coverage` 129 passed. Token store, auth interceptor, session signals, full `auth_session` feature behind the UI, DI, async bootstrap. Protected modules created (plan approval = review). Pages and guard stay in T-03 (O-7). Deviations reported in the session log below: pending-revoke key in secure storage (not preferences, so `shared_preferences` was not kept), pass-through use-case tests vs. ordering assertions in repository tests, extra tests beyond the 56 planned. |
| T-03 | App shell: router with guard, theme, localization, tablet layout, F01 pages | DONE | Owner approved the plan with "draft, approve, use proposal for OQ, execute" (chat, December 2, 2026); O-8 to O-16 answered (`DECISIONS.md` section 4c). Committed: plan/ledger `65d2eed`, foundations (theme, l10n, width classes, Iqaluit time, `pubspec.yaml` with approved `go_router`, `flutter_localizations`, `intl`, `timezone`), shell (router + guard + refresh bridge + DI) and the F01 pages. Gate: `flutter gen-l10n` clean, `dart format --set-exit-if-changed .` 0 changed, `flutter analyze` "No issues found!", `flutter test --coverage` 174 passed, `coverage/lcov.info` written. Generated localization is gitignored and regenerated (O-13). Deviations in the session log below. |
| T-04 | Profile and availability | PENDING | Contract answered (owner, December 4, 2026; `DECISIONS.md` section 4e): profile and availability DTOs, `PATCH` body, 409 handling, offline-while-active rule. `DRV-F02`/`DRV-F03` still DRAFT: the owner must approve them, then a plan. |
| T-05 | Active job read, polling, local cache | PENDING | Contract answered (owner, December 4, 2026): active-job DTO and no audible alert. `DRV-F04` still DRAFT: owner approval, then a plan. |
| T-06 | Outbox (offline queue) core | DONE | Owner approved the plan and O-17 to O-24 (chat, December 3, 2026); `DECISIONS.md` section 4d. Committed: packages `2bda105`, engine `f957674`, interceptor `cbef07f`, auth keys `9eb35c6`, DI `b28a80b`, docs in the ledger commit. Gate: `flutter gen-l10n` clean, `dart run build_runner build` clean, `dart format --set-exit-if-changed .` 0 changed, `flutter analyze` "No issues found!", `flutter test --coverage` 224 passed (174 baseline + 51 new - the one T-02 no-key test replaced by O-23), `coverage/lcov.info` written. Deviations in the session log below. Worker registered but not started (O-18). |
| T-07 | Delivery flow (slice 1) | PENDING | Contract answered (owner, December 4, 2026): `advance`/`complete` request and response, tips, no client time, driver account shape. `DRV-F06` still DRAFT: owner approval, then a plan. Starting the worker needs the driver id persisted at sign-in (Q-012 answer) - T-07's plan must include that T-02 extension. |
| T-08 | Ride flow and elder fare (slice 2) | PENDING | Contract answered (owner, December 4, 2026): refreshed-job responses, completion only via `/complete`, elder-fare shape and states, no maps. `DRV-F05` still DRAFT: owner approval, then a plan. |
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

Session log, December 1, 2026 (implementation of T-00 split A and T-01):

- Owner approved T-00 and T-01 in chat. The approval, and the owner's answers to P-01, Q-002 and Q-029, are now recorded in `DECISIONS.md` section 4a. A new question, O-1 (unknown code on 409), is in section 6.
- Git was initialised, the remote `https://github.com/Ishakbzd/cobrago_driver.git` added, and `7c0fa11 T-00: project skeleton, strict lints, build-time config` committed. Nothing is pushed yet.
- Gate after T-01: `dart format --set-exit-if-changed .` → 30 files, 0 changed, exit 0; `flutter analyze` → "No issues found!"; `flutter test --coverage` → 57 tests passed.
- T-01 also created the protected modules `lib/core/network` and `lib/core/error`; the owner's plan approval is the review for them.
- Deliberate deviations from the T-01 plan, both reported: the `Clock` interface gained `since(DateTime)` because the analyzer's `one_member_abstracts` rule rejected a one-method interface, and test 26 (unknown code on 409) asserts `UnknownFailure` instead of being left unwritten, because the mapper still has to return something for that case. O-1 records the question.
- Still DRAFT: every document under `PROJECT_DOCUMENTATION/`, and `DECISIONS.md`. Implementation continues on the owner's chat approval only; nothing is owner-VERIFIED.
- Not enforced: the coverage floor (no approved lcov tool), and the `core/storage` token store, `core/sync` outbox and `core/error` mapper final review do not exist beyond the mapper.

Session log, December 1, 2026 (planning of T-02; no code written):

- Baseline re-verified before planning: tree clean and in sync with `origin/main`; `flutter analyze` → "No issues found!"; `flutter test` → 57 tests passed.
- Drafted `PROJECT_DOCUMENTATION/05_IMPLEMENTATION_PLAN/tasks/T-02_auth_session.md` (plan-task mode): token store, auth interceptor, session signals, the `auth_session` feature behind the UI, DI, 56 named tests, contract rows 1 to 4.
- The plan puts the F01 pages and the router guard into T-03 (O-7), because localization and the router are T-03's scope and `AGENTS.md` forbids hard-coded text.
- New open questions for the owner: O-2 (any-403 as deactivated), O-3 (device_name omitted), O-4 (revoke retry at next app start), O-5 (sign-out-everywhere offline), O-6 (hand-written parsing until Q-012), O-7 (the page split).
- T-00 B, C, D remain blocked on Q-001, the CI provider, and the environment URL values.

Session log, December 2, 2026 (implementation of T-02):

- Owner approved the T-02 plan and chose the proposed answers for O-2 to O-7 (recorded in `DECISIONS.md` section 4b). TDD red then green for every layer: domain 18 tests, core 11, data 25, blocs 15, DI 3, plus the 57 existing tests.
- Gate: `dart format --set-exit-if-changed .` → 68 files, 0 changed; `flutter analyze` → "No issues found!"; `flutter test --coverage` → 129 passed; `coverage/lcov.info` written.
- Deliberate deviations, all reported to the owner:
  1. The pending sign-out revoke token (O-4) is kept in secure storage under `auth_pending_revoke_token`, not in a `shared_preferences` flag. The value is a token, and `ARCHITECTURE.md` section 6 keeps tokens in secure storage only. `shared_preferences` was therefore not kept as a dependency (the plan had added it).
  2. Use-case tests are pass-through tests: `SignOut` cannot prove clear-before-revoke without reaching into the repository, so the ordering assertions ("clear before revoke", "server-first", "retry then clear") live in `auth_repository_impl_test.dart`. Test names were adjusted to the behaviour actually proven.
  3. Extra tests beyond the 56 planned: an empty-token reject, `listSessions` mapping, sign-out success vs. pending, sign-out-everywhere order, the repository expiry-clears-token case, and the initial `AuthUnknown` state.
  4. DI order follows the dependency direction: the Bloc tests (plan layer 4) were written before the DI tests (layer 3), because registration of the blocs needs the bloc classes.
- Test 24 still records the agreed temporary gap: the two auth DELETEs carry no `Idempotency-Key` until T-06's interceptor exists.
- Still DRAFT: every document under `PROJECT_DOCUMENTATION/` and `DECISIONS.md`. Implementation continues on chat approval only; nothing is owner-VERIFIED.
- Next: T-03 (router, theme, localization) mounts the F01 pages and the guard; it waits on Q-029 for theme inputs and on Q-001 for tablets/orientation.

Session log, December 2, 2026 (implementation of T-03):

- Owner approved the plan and chose the proposed answers O-8 to O-16 (recorded in `DECISIONS.md` section 4c). TDD red then green per group: foundations (theme, l10n scan, width classes, Iqaluit time), router guard (pure functions), shell, pages.
- Gate: `flutter gen-l10n` → generated cleanly into the gitignored `lib/core/l10n/generated/`; `dart format --set-exit-if-changed .` → 94 files, 0 changed; `flutter analyze` → "No issues found!"; `flutter test --coverage` → 174 passed (129 baseline + 45 net new); `coverage/lcov.info` written.
- Deliberate deviations, all reported to the owner:
  1. A 401 answering the sign-in form shows the calm `signInInvalid` text, not the mapper's expiry message; a 401 on a protected route still arrives as `AuthSessionExpired` (`DRV-F01` sections 3.4 and 8). The page owns that one distinction, the mapper is unchanged.
  2. A 422 marks both fields with the localized "check this field": `ValidationFailure` carries no field identity (the envelope has no field list in the approved contract), so the plan's "offending field" is read as "the form's fields".
  3. Widget tests create their blocs inside the test body and close them fire-and-forget in `tearDown`: under `testWidgets` fake async, an awaited `bloc.close()` (bloc 9.2.2) never completes, and a bloc created in `setUp` never finishes its restore. The awaited-close coverage stays in the plain `test`/`blocTest` suites.
  4. The sessions page shows its progress state for `SessionsInitial` as well as `SessionsLoading`, because the router dispatches `LoadSessions` at bloc creation and a page entered before that dispatch must not look empty.
  5. Test count differs slightly from the plan's 46: the nine shell tests replace T-00's two placeholder app tests, and the DI assertion for `IqaluitTime` extends an existing registration test instead of adding a new one.
  6. `main.dart` passes `container.get<SessionsBloc>()` inside a lambda: the tear-off alternatives trip `implicit_call_tearoffs` or `unnecessary_lambdas` under `very_good_analysis`.
- `pubspec.yaml` changed as planned and approved: `go_router`, `flutter_localizations` (SDK), `intl` (0.20.2, the SDK-pinned version), `timezone`, and `generate: true`.
- Still DRAFT: every document under `PROJECT_DOCUMENTATION/` and `DECISIONS.md`. Implementation continues on chat approval only; nothing is owner-VERIFIED.
- Next: T-04 (profile and availability) is blocked on its PENDING_SHAPE route; T-06 (outbox) and T-02's idempotency gap are the nearest unblocked work, and T-00 B/C/D still wait on Q-001, the CI provider and the environment URLs.

Session log, December 3, 2026 (implementation of T-06):

- Owner approved the plan and O-17 to O-24 (recorded in `DECISIONS.md` section 4d). TDD red then green per group: toolchain 1, retry policy 2 to 3, failure policy 4 to 13, id generator 14, registry 15 to 16, facade 17 to 20, store 21 to 29, worker 30 to 41, ticker 42, media 43, interceptor 44 to 47, auth keys 48 to 49, DI 50 to 51.
- Toolchain risk 1 cleared first: sqlite3 3.5.2 build hooks run under `flutter test` on this Windows host (test 1 green before any schema work).
- Gate: `flutter gen-l10n` clean; `dart run build_runner build` clean; `dart format --set-exit-if-changed .` 120 files, 0 changed; `flutter analyze` "No issues found!"; `flutter test --coverage` 224 passed (174 baseline + 51 new - the T-02 "no auth call carries an Idempotency-Key" test replaced by O-23); `coverage/lcov.info` written. The coverage floor is still unenforceable (T-00 open question).
- Deliberate deviations, all reported to the owner:
  1. O-17's newest proposed versions do not resolve against the pinned Flutter SDK (`sqlite3 3.9.2` -> `hooks 2.2` -> `record_use` -> `meta ^1.19` vs the SDK's `meta 1.17.0`; `drift_dev 2.35.x`/`build_runner 2.17.1` need `analyzer >=13` -> `meta ^1.18.3`). Shipped inside O-17's intent: `sqlite3 ">=3.5.2 <3.6.0"`, `drift ^2.34.0` (2.34.4), `drift_dev 2.34.0`, `build_runner 2.15.1`. Recorded in `DECISIONS.md` section 4d.
  2. Drift's generated super constructor names its executor parameter `e`, so `OutboxDatabase` takes `super.e` (the plan's `QueryExecutor executor` tripped `matching_super_parameters`/`use_super_parameters`); drift also rejects a custom `primaryKey` beside `autoIncrement`, so `sequence` is the implicit primary key and `id` is `text().unique()`, as the plan's row shape already implied.
  3. `MediaFiles` is a one-method port and carries an inline `// ignore: one_member_abstracts`: deleting is the whole approved port; a second member would be invented API. (Same class of deviation as T-01's `Clock.since`.)
  4. `build_runner 2.15.1` removed the plan's `--delete-conflicting-outputs` flag; the gate runs the plain build, which prints a one-line notice that the flag no longer exists.
  5. `LocalMediaFiles.delete` catches `FileSystemException` instead of `exists()` + `delete()` (`avoid_slow_async_io`); a missing file is already deleted.
- Drift prints a debug-only "database created multiple times" warning in the two file-reopen tests, which deliberately construct a second instance to prove restart recovery (tests 21 and 22). Harmless; no `driftRuntimeOptions` global was touched.
- The worker stays registered and unstarted in production (O-18/O-21): nothing enqueues until T-07, and no driver id exists until Q-012 is answered.
- Still DRAFT: every document under `PROJECT_DOCUMENTATION/` and `DECISIONS.md`. Implementation continues on chat approval only; nothing is owner-VERIFIED.
- Next: T-04, T-05, T-07 and T-08 wait on PENDING_SHAPE routes; T-00 B/C/D wait on Q-001, the CI provider and the environment URLs; O-1 still blocks only later 409 routes.

Session log, December 4, 2026 (no code, task selection only):

- Baseline re-verified on a clean tree: `flutter analyze` → "No issues found!"; `flutter test` → 224 passed.
- `main` pushed to `origin/main` (`5d49d81..dafe879`), so all six T-06 commits are now shared.
- No task started: every remaining task is blocked (PENDING_SHAPE, an open question, or a DRAFT feature spec that the owner has not approved). The owner was asked to choose between T-09, T-12, T-13, answering Q-004/Q-005/Q-006 first, or pushing; the owner chose the push.

Session log, December 4, 2026 (contract answers for T-04, T-05, T-07 and T-08; no application code):

- The owner answered every blocking question for the four tasks in one sitting: Q-004 (profile, availability, active job, ride advance, complete), Q-005 (`advance`, `complete`), Q-006, Q-007, Q-011, Q-012, Q-017, Q-022, Q-023, Q-024, Q-026 and O-1. Recorded in `DECISIONS.md` section 4e with the exact owner approval.
- `API_CONTRACT_MAP.md`: 16 routes are now APPROVED_SHAPE, 3 PARTIAL (sessions abilities, offline payment, SOS), 1 PENDING_SHAPE (`unreachable`). Section 4 now carries the approved DTOs (profile, availability, job, driver account).
- Specs updated to match the answers (all still DRAFT, none approved): F01 (account reference), F02, F03, F04, F05, F06, F09, F11. F06 keeps `unreachable` and the countdown/photo limits for T-10. No feature spec is approved, so no task may start yet.
- Consequences to plan for: T-04 is the first 409 route, so the `ErrorMapper` change for O-1 lands there; T-07 must persist the driver id from the approved login account (extending T-02) before it starts the outbox worker.
- Gate not rerun: no `lib/`, `test/` or package change in this pass. Last verified gate is the December 4 baseline above (analyze clean, 224 tests passed).


# STATUS.md: task ledger

The agent updates this file. It is the memory of the project across sessions. Status values: PENDING, BLOCKED (reason), IN PROGRESS (write-ahead note), DONE (commit and gate result), REVIEWED, VERIFIED (owner).

**Documentation set v0.1 (November 27, 2026): DRAFT.** Nothing is approved yet. No application code exists. The first action is the owner's review of `PROJECT_DOCUMENTATION/` and `DECISIONS.md` (open questions Q-001 onward).

| Task | Title | Status | Notes |
| --- | --- | --- | --- |
| T-00 | Project skeleton, lints, CI, flavors | DONE | Split A done and committed (`7c0fa11`): strict lints, `AppConfig`, bootstrap + placeholder app, README, gate commands. Splits B, C and D remain BLOCKED: B waits on Q-001 (platforms, minimum OS, orientation), C on the CI provider and which workflows are allowed, D on the dev/staging/prod `API_BASE_URL` values. No manifest, gradle or CI file was touched. |
| T-01 | Core network, envelope, error mapping | DONE | Committed `c8506d7` and pushed. Owner approved T-00/T-01 (chat, 2026-12-01). `core/network` and `core/error` created with owner approval. Gate: analyze clean, 57 tests. |
| T-02 | Secure storage and auth (login, sessions) | DONE | Committed `8ae90a4` (domain `567b49b`, core `9edfa57`, data `4e2b7cb`, blocs `a5d5bbb`). Gate: format clean, `flutter analyze` "No issues found!", `flutter test --coverage` 129 passed. Token store, auth interceptor, session signals, full `auth_session` feature behind the UI, DI, async bootstrap. Protected modules created (plan approval = review). Pages and guard stay in T-03 (O-7). Deviations reported in the session log below: pending-revoke key in secure storage (not preferences, so `shared_preferences` was not kept), pass-through use-case tests vs. ordering assertions in repository tests, extra tests beyond the 56 planned. |
| T-03 | App shell: router with guard, theme, localization, tablet layout, F01 pages | DONE | Owner approved the plan with "draft, approve, use proposal for OQ, execute" (chat, December 2, 2026); O-8 to O-16 answered (`DECISIONS.md` section 4c). Committed: plan/ledger `65d2eed`, foundations (theme, l10n, width classes, Iqaluit time, `pubspec.yaml` with approved `go_router`, `flutter_localizations`, `intl`, `timezone`), shell (router + guard + refresh bridge + DI) and the F01 pages. Gate: `flutter gen-l10n` clean, `dart format --set-exit-if-changed .` 0 changed, `flutter analyze` "No issues found!", `flutter test --coverage` 174 passed, `coverage/lcov.info` written. Generated localization is gitignored and regenerated (O-13). Deviations in the session log below. |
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


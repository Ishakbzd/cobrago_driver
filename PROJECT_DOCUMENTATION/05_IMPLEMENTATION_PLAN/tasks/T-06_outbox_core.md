# T-06: outbox core (local database, queue, worker, registry, idempotency)

| Property | Value |
| --- | --- |
| ID | T-06 |
| Version | 0.1 |
| Date | December 3, 2026 |
| Owner | Tech Lead |
| Status | proposed (awaits the owner's approval) |
| Mode | plan-task output. No application code written. |
| Sources | `01_ARCHITECTURE/OFFLINE_AND_SYNC.md` sections 2 to 11, `01_ARCHITECTURE/ARCHITECTURE.md` sections 3, 4, 6, 8, 9, 11, 12, 15, `01_ARCHITECTURE/TDD_STRATEGY.md` sections 2 to 7, `01_ARCHITECTURE/TECH_STACK.md` sections 2 to 4, `03_API/ERROR_MAP.md` sections 1 and 2, `03_API/API_CONTRACT_MAP.md` (no route shape is needed), `DECISIONS.md` I-12, I-14, I-22, I-24, P-02, P-06, Q-012, Q-023, `05_IMPLEMENTATION_PLAN/IMPLEMENTATION_ORDER.md` row T-06 |
| Depends on | T-00 (gate), T-01 (`Result`, `AppFailure`, `ErrorMapper`, `Dio`, logger), T-02 (`TokenStore`, `SessionSignals`, auth repository/data source), T-03 (none of its UI; the gate commands) |
| Blocks | T-07 (delivery steps), T-08 (ride steps), T-09 (offline payment), T-10 (unreachable + photo), T-12 (report); the T-02 idempotency gap |

## 1. Preconditions and approvals

- Every document used here is **DRAFT**; the owner's approval of this plan in conversation is the
  authorization, recorded in `DECISIONS.md` section 4d, exactly as sections 4a to 4c did for T-00 to
  T-03. Nothing under `PROJECT_DOCUMENTATION/` is edited by this task.
- **Q-023 (client "occurred at").** `DECISIONS.md` lists T-06 among the tasks Q-023 blocks. It does
  not: the outbox freezes whatever payload the producing feature hands it, and the only time the
  outbox itself records is `created_at`, which `OFFLINE_AND_SYNC.md` section 3 defines as "for
  display and ordering only, never for business rules". No route, field or time is invented. O-24
  records this reading; the per-route "occurred at" question stays with T-07, T-08 and T-10.
- **Q-012 (driver account shape).** The outbox row needs the driver who created it (section 3), but
  the app cannot read a driver id until Q-012 is answered. T-06 therefore takes the driver id from
  the caller and never invents one, and the production worker is registered **but not started**:
  nothing enqueues an action until T-07. O-18 records this.
- **Q-001** has no effect here: no manifest, platform or orientation file is touched.
- **Protected-file notice.** `pubspec.yaml`, `core/sync` and `core/network` are protected. This plan
  creates `core/sync`, adds the idempotency interceptor to `core/network`, and adds packages
  approved in `TECH_STACK.md` plus two companion packages (O-17). Approving the plan is the owner
  review of those changes. `core/error` and `core/storage` do not change.

## 2. Scope

In scope:

- `core/sync`: the persisted outbox (drift database and store), the enqueue facade, the failure and
  retry policies, the action registry, the worker (single in-flight, ordering, pause, retries,
  blocking) and the media cleanup for the proof photo.
- `core/network`: the Idempotency-Key interceptor and the injectable key generator. The interceptor
  slot already exists in `DioFactory`; it is filled in the composition root.
- The two auth `DELETE`s start sending a key, closing the gap recorded at T-02.
- DI registration for the database, store, registry, worker, retry policy, clock and key generator.
- Tests 1 to 51 below, all written first.

Out of scope, on purpose:

- Any producer (ride, delivery, payment, report, unreachable): T-07 to T-12. No use case, model or
  data source enqueues anything yet.
- Starting the worker in production, and the connectivity, app-resume and sign-in triggers that
  start it. They belong with the first producer (O-21); T-06 delivers the engine and its triggers
  (`start`, `stop`, `wake`, the ticker).
- UI: the pending indicator, the "waiting to sync" overlay, the rejected-action screen, the
  sign-out warning and the account-switch keep/discard prompt (sections 8 and 11). T-06 exposes the
  counts and streams those screens will read.
- The `connectivity_plus` adapter. T-06 keeps the trigger surface timer- and call-driven; the hint
  arrives with the first producer (O-21), so the package is not added now.
- Background execution (section 12, OPEN) and any client "occurred at" field (Q-023).
- Any route shape. No data source and no model is written; the registry's handlers are supplied by
  features later, and T-06 proves the engine with fake handlers.

## 3. Acceptance criteria covered

From `TDD_STRATEGY.md` section 7, `OFFLINE_AND_SYNC.md` sections 4 to 11 and `DRV-F01`:

| ID | Acceptance criterion | Proven by |
| --- | --- | --- |
| T06-AC-1 | An action taken with no connection is persisted and survives an app restart, and a row interrupted mid-send is pending again after the restart (T-OFF-01). | Tests 21, 22 |
| T06-AC-2 | Queued actions are sent in order, one request at a time, never overtaking an earlier action on the same job (T-OFF-02). | Tests 23, 25, 37 |
| T06-AC-3 | A retried action reuses its original Idempotency-Key and body, and the mutating call carries the key (T-IDEM-01). | Tests 26, 31, 44, 45, 46, 48, 49 |
| T06-AC-4 | A 409 INVALID_STATE that shows the server is already past the target removes the action quietly (T-OFF-03). | Tests 10, 34 |
| T06-AC-5 | A rejected action is surfaced, blocks the later actions of its job only, and is never rewritten (T-OFF-04). | Tests 8, 9, 11, 12, 25, 33 |
| T06-AC-6 | A 401 pauses the whole outbox, preserves every row untouched, and a later session drains them (T-SEC-02, outbox half; F01 section 10). | Tests 7, 36 |
| T06-AC-7 | Each outcome row of section 7 is applied: 2xx remove, no response/timeout/5xx retry with backoff, 429 retries, 403 pauses and rejects, 404 rejects, 409 CONFLICT retries with the same key, 422 rejects. | Tests 4 to 13 |
| T06-AC-8 | The proof photo is deleted after a confirmed upload and kept after a rejection (section 10). | Tests 38, 43 |
| T06-AC-9 | Rows belong to the driver who created them; another driver's rows are never sent or deleted (section 11). | Tests 27, 28 |
| T06-AC-10 | The backend `message` is never stored or shown; only the failure type is kept. | Tests 13, 29, 35 |

## 4. Design fixed by this plan

| Item | Value used | Source |
| --- | --- | --- |
| Database | `drift` over `sqlite3` 3.x, one file `outbox.sqlite` in the app support directory; in-memory database in tests; schema version 1 | `TECH_STACK.md` section 2, O-17 |
| Row | `id` (uuid), `sequence` (autoincrement, FIFO), `driver_id`, `job_type`, `job_id`, `action_type`, `payload` (frozen JSON text), `media_path`, `idempotency_key`, `status`, `attempts`, `next_attempt_at`, `created_at` (UTC ms), `last_failure` (failure type only) | section 3 |
| Status | `pending`, `sending`, `rejected`, `blocked`; `done` and `superseded` remove the row | section 4 |
| Enqueue | `Outbox.enqueue(draft)` creates the id and the key once, freezes the payload, validates the action type against the registry, and wakes the worker | sections 3, 5; `ARCHITECTURE.md` section 8 |
| Ordering | One request in flight; the next action is the oldest *due* `pending` row by `sequence`; a `rejected` row blocks later rows of the same job, never another job's | section 5 |
| Retry | Exponential from 2 s, doubling, capped at 5 min, with ±20 % jitter from an injected `Random`; attempts are bookkeeping on the row; a 429 follows the same schedule (no `Retry-After` parsing until the backend documents the header) | section 7, O-19 |
| 401 | Release the in-flight row to `pending` without counting an attempt and pause the outbox until a new session `start`s | section 7, I-23 |
| 403 | Pause the outbox, reject the row, announce it; the deactivated screen is already driven by the auth interceptor's signal (O-2) | section 7, O-20 |
| 409 | `INVALID_STATE`: ask the registered handler whether the server is already past the target; yes removes the row, no rejects it. `CONFLICT`: retry the same key | sections 5, 7, I-22 |
| Unknown failure | Keep and retry, and log it as a defect: an action is never dropped on an unknown answer | O-20 |
| Registry | One handler per action type (`send` returning `Result<void>`, plus `alreadyApplied`); a duplicate or missing handler is refused | sections 5, 7; `ARCHITECTURE.md` sections 6, 11 |
| Worker triggers | `start(driverId)` drains at once and then on every ticker tick (15 s), `stop()` ends the session, `wake()` drains on demand (enqueue); timers via an injectable ticker so tests push ticks | sections 6, 7, O-19 |
| Events | A broadcast stream announces `applied` and `rejected` actions; the active-job refresh (I-24) and the rejected-action screen subscribe later | sections 7, 8 |
| Idempotency | The interceptor adds `Idempotency-Key` from the caller's request options and never invents one; GET carries none; an explicit header is left alone | `TECH_STACK.md`, I-14, I-22, P-06 |
| Key generator | `IdGenerator` interface over `uuid` v4 (36 characters, under the backend's 100-character limit), injected; it also creates outbox ids | I-22, `TDD_STRATEGY.md` section 5 |
| Media | A `MediaFiles` port deletes the photo after a confirmed send, a supersede or an explicit delete; a rejection keeps it for the driver's later retry | section 10 |
| Generated code | drift's `.g.dart` is not committed (follows O-13); the gate runs `dart run build_runner build` first | `TECH_STACK.md` section 4, O-22 |
| DI | Database, store, registry, worker, retry policy, `Clock` and the key generator are registered; the database directory is injectable so tests never touch a platform channel; the worker stays stopped | `ARCHITECTURE.md` section 15, O-18 |

## 5. Tests to write first, in order

Every test is written before its code and run to see it fail for the right reason, then the least
code, then refactor (`TDD_STRATEGY.md` sections 1 and 2). Order: toolchain, pure policies, facade,
store, worker, network, auth keys, DI.

### Toolchain and generated code

`test/core/sync/drift/outbox_database_test.dart`

1. `"the drift outbox database opens in memory and creates the schema"` (proves codegen and the
   sqlite binary work under `flutter test` before anything is built on them)

### Pure policies

`test/core/sync/outbox_retry_policy_test.dart`

2. `"the retry delay doubles from two seconds and stops at five minutes"`
3. `"the jitter stays within twenty percent of the scheduled delay"`

`test/core/sync/outbox_failure_policy_test.dart`

4. `"no response and a server failure ask for a later retry"`
5. `"a rate limit retries on the backoff schedule"`
6. `"a still-running conflict retries with the same key later"`
7. `"an unauthenticated answer pauses the outbox and keeps the action"` (T-SEC-02)
8. `"a forbidden answer pauses the outbox and rejects the action"`
9. `"a not-found answer rejects the action"`
10. `"an invalid state that the server is already past is superseded"` (T-OFF-03)
11. `"an invalid state that the server is not past is rejected"`
12. `"a validation failure and an idempotency mismatch reject the action"`
13. `"an unknown failure is retried and never dropped"` (O-20)

`test/core/sync/id_generator_test.dart`

14. `"every generated id and key is distinct, non-empty and under a hundred characters"` (I-22)

### Enqueue facade and registry

`test/core/sync/outbox_action_registry_test.dart`

15. `"a second handler for the same action type is refused"`
16. `"an action type without a handler is refused"`

`test/core/sync/outbox_test.dart`

17. `"enqueuing stores one pending action with an id, a key and the frozen payload"`
18. `"enqueuing refuses an action type with no registered handler"`
19. `"enqueuing for a job that already has a rejected action starts blocked"`
20. `"enqueuing wakes the worker at once"`

### Store (real drift database)

`test/core/sync/drift/drift_outbox_store_test.dart`

21. `"an action survives closing and reopening the file database"` (T-OFF-01)
22. `"a row left sending by a crash is pending again when the database opens"`
23. `"the next due action is the oldest pending one across two jobs"` (T-OFF-02)
24. `"an action scheduled for later is not offered before its time"`
25. `"rejecting an action blocks its later siblings on the same job only"` (T-OFF-04)
26. `"a retry changes bookkeeping only, never the payload or the key"` (T-IDEM-01)
27. `"another driver's actions are never offered, counted or deleted"` (O-18)
28. `"the pending count covers pending and sending rows only"`
29. `"the rejected list carries the failure type and no server text"`

### Worker

`test/core/sync/outbox_worker_test.dart`

30. `"a due action is sent once, removed and announced"` (2xx)
31. `"a retried action reuses its original key and body"` (T-IDEM-01)
32. `"the next attempt waits for the scheduled delay"`
33. `"a rejected action blocks its later siblings and is announced to the driver"` (T-OFF-04)
34. `"a superseded action is removed without an announcement"` (T-OFF-03)
35. `"an idempotency mismatch is logged as a defect and rejected"`
36. `"a 401 pauses every row, and a new session drains the preserved rows"` (T-SEC-02)
37. `"only one send is in flight even when a drain is asked for twice"`
38. `"a successful send deletes the photo and a rejection keeps it"`
39. `"starting a session sends at once and then on every tick"`
40. `"stopping the session sends nothing more"`
41. `"a row that is not due is skipped without a handler call"`

`test/core/sync/outbox_ticker_test.dart`

42. `"the ticker emits every fifteen seconds while started and stops when stopped"` (with
    `fake_async`; the only test of the real timer)

`test/core/sync/local_media_files_test.dart`

43. `"the local media store deletes a file that exists and ignores one that does not"`

### Network (protected module)

`test/core/network/idempotency_interceptor_test.dart`

44. `"a mutating call sends the key the caller supplies"`
45. `"a retried call sends the same key again"` (T-IDEM-01)
46. `"no key is invented, and a GET never carries one"` (P-06)
47. `"an explicit header is left untouched"`

### Auth keys (closes the T-02 gap)

`test/features/auth_session/data/auth_remote_data_source_test.dart` (changed)

48. `"the two sign-out calls carry a distinct key each, and sign-in and the session list carry
    none"` (replaces T-02's `"no auth call carries an Idempotency-Key"`, by design)

`test/features/auth_session/data/auth_repository_impl_test.dart` (changed)

49. `"each sign-out action gets its own key from the generator"`

### DI

`test/core/di/injector_test.dart` (changed)

50. `"bootstrap registers the outbox, its worker, the retry policy and the key generator"`
51. `"the registered Dio carries the idempotency interceptor between auth and envelope"`

## 6. Files

Create:

```text
lib/core/sync/outbox_action.dart
lib/core/sync/outbox_store.dart
lib/core/sync/outbox.dart
lib/core/sync/outbox_event.dart
lib/core/sync/outbox_retry_policy.dart
lib/core/sync/outbox_failure_policy.dart
lib/core/sync/outbox_action_registry.dart
lib/core/sync/outbox_worker.dart
lib/core/sync/outbox_ticker.dart
lib/core/sync/id_generator.dart
lib/core/sync/media_files.dart
lib/core/sync/drift/outbox_database.dart
lib/core/sync/drift/outbox_database.g.dart          (generated, gitignored)
lib/core/sync/drift/drift_outbox_store.dart
lib/core/network/idempotency_interceptor.dart
test/core/sync/drift/outbox_database_test.dart
test/core/sync/drift/drift_outbox_store_test.dart
test/core/sync/outbox_retry_policy_test.dart
test/core/sync/outbox_failure_policy_test.dart
test/core/sync/outbox_action_registry_test.dart
test/core/sync/outbox_test.dart
test/core/sync/outbox_worker_test.dart
test/core/sync/outbox_ticker_test.dart
test/core/sync/id_generator_test.dart
test/core/sync/local_media_files_test.dart
test/core/network/idempotency_interceptor_test.dart
```

Change:

- `pubspec.yaml` **(protected)** and `pubspec.lock`: add `drift`, `sqlite3`, `uuid`, `path_provider`,
  `path`; add `drift_dev`, `build_runner`, `fake_async` as dev dependencies (O-17). No version
  upgrade of an existing package.
- `.gitignore`: ignore the generated drift file (O-22).
- `lib/core/di/injector.dart`: register `Clock`, the id generator, the database/store, the registry,
  the retry policy and the worker; pass the idempotency interceptor to `DioFactory`; pass the id
  generator to `AuthRepositoryImpl`; add the injectable outbox directory.
- `lib/features/auth_session/data/auth_remote_data_source.dart`: the two sign-out calls take and
  send an idempotency key.
- `lib/features/auth_session/data/auth_repository_impl.dart`: creates one key per sign-out action.
- `test/core/di/injector_test.dart`: registrations and the real interceptor chain (tests 49, 50).
- `test/features/auth_session/data/auth_remote_data_source_test.dart`: replaces the no-key test
  (test 47).
- `test/features/auth_session/data/auth_repository_impl_test.dart`: constructor and key test
  (test 48).

Protected files that must not change: `AGENTS.md`, `.agents/skills/**`, `lib/core/error/**`,
`lib/core/storage/**`, `analysis_options.yaml`, CI files, all APPROVED documents, `DECISIONS.md`
(this plan records approvals in section 4d). `lib/core/network/**` and `lib/core/sync/**` change
only as listed above. `pubspec.yaml` changes only as listed and is covered by the plan approval.

## 7. Commands that prove done

```powershell
flutter gen-l10n
flutter pub get
dart run build_runner build --delete-conflicting-outputs
dart format --set-exit-if-changed .
flutter analyze
flutter test --coverage
```

Expected: generation and codegen clean; format clean; analyze "No issues found!"; every T-06 test
green alongside the 174 existing ones; `coverage/lcov.info` written. The coverage floor is still not
enforceable (T-00 open question).

## 8. API contract impact

No route is added, changed or called. No model and no data source is written: every queueable route
is PARTIAL or PENDING_SHAPE (`API_CONTRACT_MAP.md` rows 9 to 15), so the registry's handlers stay
feature-owned. The idempotency interceptor changes two existing calls: the auth `DELETE`s (rows 3
and 4, APPROVED_SHAPE) start carrying an `Idempotency-Key`, sent by the caller, which P-06 and I-14
allow and T-02 recorded as a gap. No PENDING_SHAPE route is touched; no error code is added.

## 9. Risks

1. **SQLite toolchain.** `sqlite3` 3.x bundles SQLite with build hooks and downloads the binary at
   build time; `flutter test` on this Windows host must run those hooks. Test 1 proves it before
   any schema work. If it fails, the session stops and reports rather than inventing a fallback
   (the alternative would be a different database package, which needs a new owner decision).
2. **Generated drift code.** Not committed (O-22); a fresh clone, CI and the gate must run
   `dart run build_runner build` before analyze. `analysis_options.yaml` already excludes `*.g.dart`
   from analysis, so a stale generation shows up as a compile error, not a lint.
3. **Editing a T-02 test.** Closing the idempotency gap deliberately changes the agreed T-02
   expectation (`no auth call carries an Idempotency-Key`). The plan records it; the test is
   rewritten to the new approved behaviour, never weakened.
4. **Native database on the UI isolate.** `NativeDatabase` is synchronous; outbox rows are tiny and
   written rarely, so T-06 keeps it simple. If T-15 shows jank, the fix is
   `NativeDatabase.createInBackground`, which is local to the store.
5. **Unencrypted local file.** The outbox stores request payloads (statuses, amounts, ids, report
   text) and a photo path, not the token (`ARCHITECTURE.md` section 6). No address or phone is
   queued by any approved route. If a later payload carries personal data at rest, encryption is a
   new owner decision.
6. **No production start (O-18, O-21).** Until T-07 the worker and the interceptor's mutating keys
   exist but nothing enqueues. Tests prove the engine; the end-to-end offline flow is T-07's
   acceptance test, and the account-switch and sign-out prompts are later UI work.
7. **Blocked rows have no resolution path yet.** T-06 blocks siblings and exposes the rejected list;
   the screen that lets the driver refresh or discard arrives with the first producer. A rejected
   row therefore keeps its siblings blocked until then, which is the safe direction.
8. **Q-012.** No driver id exists until the owner answers, so the production worker cannot start.
   The store and worker are id-parameterised, so the answer only fills the caller's field.

## 10. Open questions and the proposed answers

Numbering continues `DECISIONS.md` section 6 (O-1) and sections 4b and 4c (O-2 to O-16).

| ID | Question | Blocks | Proposal |
| --- | --- | --- | --- |
| O-17 | `TECH_STACK.md` names `sqlite3_flutter_libs`, which is end-of-life after `sqlite3` 3.x, and the database needs a directory from `path_provider` plus `path`; timer tests need `fake_async`. Which packages may be added? | Tests 1 to 51, `pubspec.yaml` | `drift ^2.35.4`, `sqlite3 ^3.9.2` (replacing the EOL `sqlite3_flutter_libs`), `uuid ^4.6.0`, `path_provider ^2.1.5`, `path ^1.9.1`; dev: `drift_dev ^2.35.3`, `build_runner ^2.17.1`, `fake_async ^1.3.3` (already shipped inside `flutter_test`). |
| O-18 | Section 11 defers the account-switch rule to T-06, but Q-012 leaves no driver id in the app. How are rows scoped? | Tests 17, 19, 27; the worker's start | The driver id is a required input from the producing feature; the worker only sends the started driver's rows; another driver's rows are never sent, counted or deleted. The production worker is registered and not started until the first producer exists (T-07). |
| O-19 | Section 7 names exponential backoff with jitter but no values; section 6 says "on a timer". Which timings? | Tests 2, 3, 36, 39 | 2 s base, double, 5 min cap, ±20 % jitter from an injected `Random`; a 15 s tick while a session is started; no attempt limit; 429 uses the same schedule (no `Retry-After` parsing until the backend documents it). |
| O-20 | Section 7 says a 403 pauses and the deactivated/job cases are told apart by later features, and it does not say what an unknown answer does. What does T-06 do? | Tests 8, 13, 33 | 403 pauses the outbox, rejects the in-flight row and announces it; the deactivated screen is already driven by the auth interceptor (O-2). An unknown failure is kept and retried, and logged as a defect: an action is never dropped on an unknown answer. |
| O-21 | Which triggers and screens does T-06 include? | Tests 20, 39, 40 | The engine only: enqueue wake-up, ticker, `start`/`stop`. The connectivity hint, app resume and sign-in start land with the first producer, along with the pending indicator, overlay, sign-out warning and rejected-action screen. T-SEC-02 is proven at the engine level. |
| O-22 | Is drift's generated file committed? | The gate, `.gitignore` | No, following O-13: gitignored, regenerated by `dart run build_runner build` in the gate. |
| O-23 | T-02 recorded that the two auth `DELETE`s carry no `Idempotency-Key` "until T-06's interceptor exists". Does T-06 close it? | Test 48, the auth data source and repository | Yes: the interceptor is wired, and each sign-out action gets one key from the generator. T-02's no-key test is rewritten to the new approved behaviour. |
| O-24 | `DECISIONS.md` lists T-06 as blocked by Q-023 (client "occurred at"). Does T-06 need the answer? | The scope | No: the outbox freezes the producer's payload and records only `created_at` for display and ordering (section 3). Whether a payload carries a client time is decided per route in T-07, T-08 and T-10. |

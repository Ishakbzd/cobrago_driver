# T-02: secure token store, sign-in, sign-out, sessions

| Property | Value |
| --- | --- |
| ID | T-02 |
| Version | 0.1 |
| Date | December 1, 2026 |
| Owner | Tech Lead |
| Status | approved |
| Mode | plan-task output. No application code written. |
| Sources | `02_FEATURES/DRV-F01_auth_session.md`, `01_ARCHITECTURE/ARCHITECTURE.md` sections 3, 6, 9, 10, 11, 14, `03_API/API_CONTRACT_MAP.md` rows 1 to 4, `03_API/ERROR_MAP.md`, `04_STATE_MACHINES/STATE_MACHINES.md` section 4, `01_ARCHITECTURE/OFFLINE_AND_SYNC.md` (auth not queued; 401 pauses the outbox), `01_ARCHITECTURE/TDD_STRATEGY.md` sections 1 to 7, `01_ARCHITECTURE/TECH_STACK.md`, `DECISIONS.md` I-18, I-22, I-23, Q-012, Q-021 |
| Depends on | T-00 (config, lints, gate), T-01 (Dio factory, `Result`, failures, logger, interceptor chain) |
| Blocks | T-03 (router guard and the F01 pages), T-04 onward (every authenticated route), T-06 (session-expiry pause), T-13 (signed-in signal) |

## 1. Preconditions

Same standing state as T-00 and T-01: every document used here is **DRAFT** and the owner's approval of the plan in conversation is the authorization, recorded in `DECISIONS.md` section 4a. `DRV-F01` is the feature spec for this task; it is DRAFT, and approving this plan approves its use for T-02.

**Protected-file notice.** `AGENTS.md` protects `core/storage` (the token store) and the auth interceptor inside `core/network`. T-02 creates both. Approving this plan is the owner review of those modules, exactly as T-01's approval was the review of `core/network` and `core/error`. `DioFactory` needs **no change**: T-01 already left the auth slot in the chain.

## 2. Scope, and the split the owner must approve

In scope (split A, unblocked): the token store (`core/storage`); the auth interceptor and the session signals (`core/network`); the `auth_session` feature behind the UI: `AuthState`, `DeviceSession`, `AuthRepository` contract, the six use cases (`SignIn`, `SignOut`, `SignOutEverywhere`, `ListSessions`, `RestoreSession`, `ObserveAuthState`), the login and session models, the remote data source, the repository implementation, `AuthBloc` and `SessionsBloc`; a minimal `core/di` injector; `pubspec.yaml` packages; the fixtures and helpers.

Out of scope, moved into T-03 (split B, **needs owner approval**): the F01 **pages** — sign-in, sessions, deactivated — and the router guard. `IMPLEMENTATION_ORDER.md` assigns localization setup (English ARB) and the router to T-03, and `AGENTS.md` forbids hard-coded user-facing text, so T-02 cannot write a page without borrowing T-03's localization. The pages are also unusable before the router exists. T-02 therefore delivers the whole feature behind the UI; T-03 mounts it. Consequence to accept: F01 section 9's "sign-in page widget states" tests run in T-03, not T-02.

Also out of scope: the idempotency interceptor and its keys (T-06; see risk 6), the outbox (T-06), `device_info_plus` (no approved package; see O-3), any driver-id parsing (Q-012), any profile or availability route, and `go_router`.

## 3. Stories and acceptance criteria

F01 section 10, split across this task and T-03:

| ID | Acceptance criterion | Proven by | When |
| --- | --- | --- | --- |
| T02-AC-1 | A valid sign-in stores the token in secure storage only and reports signed in; the token never enters the domain, a log line, or non-secure storage (T-SEC-01). | `auth_repository_impl_test`, `token_store_test`, `auth_interceptor_test` | T-02 |
| T02-AC-2 | A deactivated driver may sign in; any Driver endpoint's 403 flips the app to `signedInDeactivated` (I-18, Q-021). | `auth_interceptor_test`, `auth_bloc_test` (T-SEC-03, state half) | T-02 (state); the screen and "sends nothing further" at T-03 |
| T02-AC-3 | A 401 on a protected route clears the stored token and emits session expired (T-SEC-02, session half). | `auth_bloc_test` | T-02; the "keeps the outbox" half at T-06 |
| T02-AC-4 | Sign-out with no connection clears the local session at once; the server revoke is best effort and retried once (O-4). | `sign_out_test`, `auth_repository_impl_test` | T-02 |
| T02-AC-5 | Session restore at start-up reports signed in or signed out without touching the network. | `restore_session_test` | T-02 |
| T02-AC-6 | The home screen shows after sign-in; the deactivated screen is the only reachable screen when deactivated; unsent actions survive a re-sign-in. | Router guard, pages, outbox | T-03 and T-06 |
| T02-AC-7 | Gate green; no dependency outside `TECH_STACK.md`; no page, no ARB, no route beyond rows 1 to 4. | Gate commands, file listing | T-02 |

## 4. Naming resolution (needs owner confirmation with the plan)

`DRV-F01` fixes every name in section 5 and 6 except two, which this plan proposes:

1. **`AuthBloc` initial state.** F01 says the states "mirror `AuthState` plus `Submitting` and failure". A guard cannot route on a lie while restore is still reading the store, so an initial `AuthUnknown` state exists until `AppStarted` completes. Proposed name: `AuthUnknown`.
2. **`SessionSignals`.** `ARCHITECTURE.md` section 6 says "on 401 it emits a session-expired signal" without naming the mechanism. Proposed: `SessionSignals`, a pure-Dart broadcast stream class in `core/network` (`session_signals.dart`), fed by the auth interceptor and exposed to the feature through `ObserveAuthState`. The domain may consume pure-Dart core abstractions (`ARCHITECTURE.md` section 3, layer table), so no layer rule is bent.

## 5. Tests to write first, in order

Each test is written before its code and run to see it fail for the right reason, then the minimum code, then refactor. Domain against a fake repository; models against fixtures; data source against a stubbed adapter; repository against fakes; Blocs with `bloc_test` (`TDD_STRATEGY.md` sections 1 and 2).

### Fixtures and helpers first

- `test/fixtures/api/auth/login_success.json` — envelope per I-17; `data.token` set; `data.account` deliberately an opaque object (`{"id": 7, "type": "customer"}`), because the account shape is Q-012 and must be shown to be ignored, not guessed.
- `test/fixtures/api/auth/sessions.json` — envelope whose `data` is the documented array (`id`, `name`, `abilities`, `created_at`, `last_used_at`); `abilities` carries the wrong customer enum on purpose (Q-012) so the test proves it is ignored.
- Error envelopes are reused from T-01 (`test/fixtures/api/errors/`); no new error codes exist for these routes.
- `test/helpers/fake_auth_repository.dart` — a hand-rolled fake for the use-case tests.

### Layer 1 — domain, pure Dart

**`test/features/auth_session/domain/auth_state_test.dart`**

1. `"AuthState has exactly the four documented states and is sealed"` (signedOut, signedInActivated, signedInDeactivated, sessionExpired; exhaustive switch)
2. `"AuthState cases compare by value"`

**`test/features/auth_session/domain/device_session_test.dart`**

3. `"DeviceSession keeps id, name and the created and last-used instants as UTC"`
4. `"DeviceSession compares by value"`

**`test/features/auth_session/domain/sign_in_test.dart`**

5. `"SignIn passes the identifier and password to the repository unchanged"`
6. `"SignIn returns the repository failure unchanged and stores nothing itself"` (the use case holds no store; the fake asserts nothing was written through it)

**`test/features/auth_session/domain/sign_out_test.dart`**

7. `"SignOut clears the local session before the revoke attempt"`
8. `"SignOut succeeds locally even when the revoke attempt fails"`

**`test/features/auth_session/domain/sign_out_everywhere_test.dart`**

9. `"SignOutEverywhere clears the local session only after the server succeeds"` (O-5)
10. `"SignOutEverywhere returns the failure and keeps the session when offline"` (O-5)

**`test/features/auth_session/domain/list_sessions_test.dart`**

11. `"ListSessions returns the sessions unchanged"`
12. `"ListSessions returns the failure unchanged"`

**`test/features/auth_session/domain/restore_session_test.dart`**

13. `"RestoreSession reports signed in when the repository holds a token"`
14. `"RestoreSession reports signed out when it holds none"`

**`test/features/auth_session/domain/observe_auth_state_test.dart`**

15. `"ObserveAuthState forwards an expiry signal as session expired"`
16. `"ObserveAuthState forwards a deactivation signal as deactivated"`

### Layer 2 — data

**`test/features/auth_session/data/sign_in_response_model_test.dart`**

17. `"the sign-in model reads the token and ignores the account object"` (Q-012)
18. `"the sign-in model rejects a body without a token"`

**`test/features/auth_session/data/device_session_model_test.dart`**

19. `"the session model parses id, name and both instants as UTC"`
20. `"the session model ignores abilities and tolerates an absent last_used_at"` (Q-012; nullable field)

**`test/features/auth_session/data/auth_remote_data_source_test.dart`** (stubbed adapter)

21. `"sign-in posts identifier and password to /auth/login and nothing else"` (device_name omitted, O-3)
22. `"the stored token is attached as the bearer header on GET /auth/sessions"`
23. `"sign-out calls DELETE /auth/sessions/current and sign-out-everywhere calls DELETE /auth/sessions"`
24. `"no auth call carries an Idempotency-Key"` (I-22 exempts sign-in; the DELETEs wait for T-06 — this test records the agreed gap)

**`test/features/auth_session/data/auth_repository_impl_test.dart`** (fake data source, mocked token store)

25. `"a successful sign-in stores the token in the token store and reports signed in"`
26. `"a 401 on sign-in maps to UnauthenticatedFailure and stores nothing"`
27. `"a 422 maps to ValidationFailure with the field errors"`
28. `"a 429 maps to RateLimitedFailure"`
29. `"sign-out clears the stored token first and marks the revoke pending when it fails"` (O-4)
30. `"a pending revoke is retried once at the next bootstrap and cleared either way"` (O-4)
31. `"restore reads the token store only and never the network"`
32. `"no token value ever reaches a log line"` (T-SEC-01)

### Layer 3 — core modules (the protected ones)

**`test/core/storage/token_store_test.dart`** (mock secure storage)

33. `"the token store writes and reads through flutter_secure_storage"`
34. `"clear removes the token"`
35. `"the token store writes nothing to non-secure storage"` (T-SEC-01: a shared_preferences mock receives nothing)

**`test/core/network/auth_interceptor_test.dart`**

36. `"a stored token is attached as the Authorization bearer header"`
37. `"no Authorization header is attached to POST /auth/login"`
38. `"a 401 on a protected route emits the session-expired signal"`
39. `"a 401 on POST /auth/login emits nothing"` (F01 section 8: a 401 there means wrong details)
40. `"a 403 emits the deactivated signal"` (O-2)
41. `"the token never appears in the log output on a full roundtrip"` (T-SEC-01)

**`test/core/di/injector_test.dart`**

42. `"bootstrap registers the token store, Dio, the auth repository and both blocs"`
43. `"the registered Dio keeps the documented base URL and interceptor order"`

### Layer 4 — presentation (no pages yet; T-03 mounts them)

**`test/features/auth_session/presentation/auth_bloc_test.dart`** (`bloc_test`)

44. `"AppStarted emits unknown then signed in when a token exists"`
45. `"AppStarted emits unknown then signed out when the store is empty"`
46. `"SignInSubmitted emits submitting then signed in on success"`
47. `"SignInSubmitted emits submitting then a failure carrying UnauthenticatedFailure on wrong details"`
48. `"a second SignInSubmitted tap while submitting is dropped"` (droppable, `bloc_concurrency`)
49. `"a 429 emits the failure state carrying RateLimitedFailure"`
50. `"SignOutRequested emits signed out even when the revoke fails"`
51. `"SignOutEverywhereRequested emits the failure state when offline and signed out on success"` (O-5)
52. `"SessionExpiredSignalled emits session expired and clears the stored token"` (T-SEC-02, session half; the outbox half is T-06)
53. `"DeactivatedSignalled emits signed in deactivated"` (T-SEC-03, state half; the screen is T-03)
54. `"expiry and deactivation signals stream into the bloc without a fresh event"`

**`test/features/auth_session/presentation/sessions_bloc_test.dart`**

55. `"LoadSessions emits loading then the list"`
56. `"LoadSessions emits loading then the failure on a network error"`

## 6. Design fixed by this plan (values need approval)

| Item | Value used | Source status |
| --- | --- | --- |
| AuthState | Sealed: `signedOut`, `signedInActivated`, `signedInDeactivated`, `sessionExpired`; const, value equality | `DRV-F01` section 5 |
| Activation after sign-in or restore | Optimistic `signedInActivated` until any Driver endpoint answers 403; the app adds no probe call | I-18 ("the Driver endpoints then answer 403"); avoids inventing a bootstrap route |
| AuthBloc states | `AuthUnknown`, `signedOut`, `submitting`, `signedInActivated`, `signedInDeactivated`, `sessionExpired`, `AuthFailed(AppFailure)` | `DRV-F01` section 6; `AuthUnknown` proposed here (section 4) |
| Token store | `TokenStore` wrapping `flutter_secure_storage`; token only. The driver id slot in `ARCHITECTURE.md` section 6 is **not** created: the id can only come from the Q-012 account object | `ARCHITECTURE.md` section 6, Q-012 |
| Auth interceptor | Adds `Authorization: Bearer` from the store, never on `/auth/login`; on error, 401 (protected routes) → expired signal, 403 → deactivated signal; never logs the token | `ARCHITECTURE.md` sections 6 and 14, F01 section 8 |
| Sign-in request | `identifier`, `password`; `device_name` omitted in v1 (O-3) | `API_CONTRACT_MAP.md` row 1 (optional, max 100); no approved package reads the device model |
| Sign-out | Clear the store first (always succeeds locally), then attempt `DELETE /auth/sessions/current`; a failure sets `revoke_pending` in `shared_preferences` (non-secret) and is retried once at the next bootstrap | `DRV-F01` section 7, O-4 |
| Sign-out everywhere | Server-first: success clears the local session; a network failure keeps the session and surfaces the failure | O-5 (the spec covers only plain sign-out) |
| Login model | Reads `token` only; `account` ignored (Q-012); hand-written `fromJson` (O-6); codegen arrives with the first stable DTO |
| Session model | `id`, `name`, `created_at`, `last_used_at` (nullable) parsed as UTC; `abilities` ignored (Q-012) | `API_CONTRACT_MAP.md` row 2 |
| Bloc concurrency | `SignInSubmitted` droppable; no client-side field validation in the Bloc (the server's 422 drives field errors; the T-03 form disables the empty button) | `TECH_STACK.md` (`bloc_concurrency`), F01 section 8 |
| DI | `get_it` in `core/di` only; registers config, logger, token store, `SessionSignals`, Dio (with auth interceptor), repository, use cases, both blocs; `main.dart` becomes an async bootstrap | `ARCHITECTURE.md` section 3 (`core/di`), `TECH_STACK.md` |

## 7. Files

Create:

```text
lib/core/storage/token_store.dart
lib/core/network/auth_interceptor.dart
lib/core/network/session_signals.dart
lib/core/di/injector.dart
lib/features/auth_session/domain/auth_state.dart
lib/features/auth_session/domain/device_session.dart
lib/features/auth_session/domain/auth_repository.dart
lib/features/auth_session/domain/sign_in.dart
lib/features/auth_session/domain/sign_out.dart
lib/features/auth_session/domain/sign_out_everywhere.dart
lib/features/auth_session/domain/list_sessions.dart
lib/features/auth_session/domain/restore_session.dart
lib/features/auth_session/domain/observe_auth_state.dart
lib/features/auth_session/data/sign_in_response_model.dart
lib/features/auth_session/data/device_session_model.dart
lib/features/auth_session/data/auth_remote_data_source.dart
lib/features/auth_session/data/auth_repository_impl.dart
lib/features/auth_session/presentation/auth_bloc.dart
lib/features/auth_session/presentation/sessions_bloc.dart
test/features/auth_session/domain/*_test.dart (8 files)
test/features/auth_session/data/*_test.dart (4 files)
test/features/auth_session/presentation/*_test.dart (2 files)
test/core/storage/token_store_test.dart
test/core/network/auth_interceptor_test.dart
test/core/di/injector_test.dart
test/helpers/fake_auth_repository.dart
test/fixtures/api/auth/login_success.json
test/fixtures/api/auth/sessions.json
```

Change:

- `pubspec.yaml` **(protected)**: add `flutter_bloc`, `bloc`, `bloc_concurrency`, `get_it`, `flutter_secure_storage`, `shared_preferences`; dev `bloc_test`, `mocktail`. Every one is an approved `TECH_STACK.md` entry; nothing else. `pubspec.lock` follows.
- `lib/main.dart`: bootstrap only — ensure bindings, build the injector from `AppConfig`, run the app. No other edit.

Protected files that must not change: `AGENTS.md`, `.agents/skills/**`, `lib/core/error/**`, `lib/core/network/{envelope,envelope_interceptor,logging_interceptor,dio_factory,api_exception,dio_error_mapper}.dart`, `lib/core/sync/**` (does not exist yet), `analysis_options.yaml`, CI files, all APPROVED documents, `DECISIONS.md`.

`lib/core/storage`, `lib/core/network/auth_interceptor.dart`, `lib/core/network/session_signals.dart` and `lib/core/di` are created here; approving this plan is the owner review of those modules.

## 8. Commands that prove done

```powershell
dart format --set-exit-if-changed .
flutter analyze
flutter test --coverage
flutter test test/features/auth_session test/core/storage test/core/network test/core/di
```

Expected: format clean; analyze "No issues found!"; all 56 tests of this task green alongside the 57 existing ones; `coverage/lcov.info` written. The coverage floor is still not enforced (T-00 open question).

## 9. API contract impact

| Route | Shape status | What T-02 builds |
| --- | --- | --- |
| `POST /auth/login` (row 1) | PARTIAL | Full request (identifier, password; device_name omitted, O-3). Response: **token only**; the `account` object is ignored (Q-012), as `IMPLEMENTATION_ORDER.md` directs. This limited parsing is what the owner approves with this plan. |
| `GET /auth/sessions` (row 2) | PARTIAL | The four documented display fields; `abilities` ignored (Q-012). Same approval basis as row 1. |
| `DELETE /auth/sessions` (row 3) | APPROVED_SHAPE | Full stack (`SignOutEverywhere`). |
| `DELETE /auth/sessions/current` (row 4) | APPROVED_SHAPE | Full stack (`SignOut`). |

No queued action, no offline write, no PENDING_SHAPE route, no new error code, no field name beyond those listed in the contract map. When Q-012 is answered, the two models grow their real fields and the fixtures are rewritten first.

## 10. Risks

1. **Protected modules.** `core/storage` and the auth interceptor are created here; a mistake is felt by every later task. Mitigation: the token touches exactly one class, and tests 32, 35 and 41 pin the no-logging, no-non-secure-storage halves of T-SEC-01.
2. `flutter_secure_storage` has no Windows backend. Tests use the mock and are unaffected (the gate runs them); running the app on a Windows desktop target would fail. Targets are tablets (Q-001 still open), so this is a note, not a blocker.
3. Duplicate signals: later polling can produce several 401s in flight. The stream is broadcast and the Bloc's transition is idempotent (already in the target state), so a storm is a no-op. Test 54 covers the stream path.
4. The 403 ambiguity (O-2): F01's acceptance treats any 403 as deactivation, while `ERROR_MAP.md` also assigns 403 to "not your job". Following F01 can strand a driver on the deactivated screen after a job-level 403, until T-04+ separates the cases with the real error codes.
5. PARTIAL parsing before Q-012: limited to the documented fields; the models are small and rewritten when the account shape is approved. Nothing else consumes them yet.
6. The two DELETEs carry no `Idempotency-Key` until T-06's interceptor exists, although `AGENTS.md` wants one on every mutating call. The factory slot is ready; T-06 covers these calls automatically. This is the agreed temporary gap recorded by test 24.
7. A restored deactivated driver sees `signedInActivated` until the first protected call 403s (I-18). At T-02 nothing visible happens either way; T-03's guard and T-04's first screen turn it into the deactivated screen.
8. `get_it` registrations have no consumer until T-03; test 42 and 43 keep the wiring honest until then.

## 11. Open questions that block parts of this task

Numbering continues `DECISIONS.md` section 6 (O-1 exists there already).

| ID | Question | Blocks | Proposal (not chosen) |
| --- | --- | --- | --- |
| O-2 | F01 treats any 403 as "deactivated"; `ERROR_MAP.md` also gives 403 the meaning "not your job". Confirm any-403 for now, or name the routes that count? | Test 40 only (the signal path) | Follow F01 (any 403 signals deactivated) and revisit with the T-04 screens. |
| O-3 | `device_name` (optional, max 100) on login: omit, send a constant, or add `device_info_plus` (not in `TECH_STACK.md`)? | The exact body of test 21 | Omit in v1: no new package, no privacy review to run; the sessions list then shows the server's default name. |
| O-4 | F01 wants a failed sign-out revoke "retried once on reconnect". The reconnect signal arrives with connectivity wiring (T-06 era). Retried once at next app start via a non-secret flag, or left to T-06? | Tests 29 and 30 | Next-app-start retry with `shared_preferences` (approved package). |
| O-5 | Sign-out everywhere while offline: F01 does not say. Fail and keep the session, or clear locally like plain sign-out? | Tests 9, 10, 51 | Server-first: fail and keep the session (silently not revoking other devices would mislead). |
| O-6 | The two PARTIAL models: hand-written `fromJson` now, or start `json_serializable` + `build_runner` (approved stack) immediately? | The two model files | Hand-written until Q-012, because both shapes will change; codegen starts with the first stable DTO. |
| O-7 | Is the scope split of section 2 acceptable: T-02 headless, the F01 pages and guard in T-03 with localization? | The whole task's shape | As written; the alternative (l10n pulled into T-02) contradicts `IMPLEMENTATION_ORDER.md`. |

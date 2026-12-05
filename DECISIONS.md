# DECISIONS.md: decisions and open questions (Driver app)

| Property | Value |
| --- | --- |
| Version | 0.2 |
| Date | November 29, 2026 |
| Status | DRAFT. Only the owner marks an entry APPROVED. |

How to use: the agent never edits an APPROVED entry. A change is proposed as a new entry. An open question stays OPEN until the owner answers it; the answer is copied here with the date. A question answered by a backend decision is moved to section 4 with the decision number.

## 0. Reconciliation with the backend decisions (November 29, 2026)

The backend file received on November 29 is identical to the earlier `DECISIONS.md` (no new entries), so this pass re-read all of D-001 to D-189 and the backend questions against every open question of this app. Four questions were answered (Q-003, Q-013, Q-016, Q-019, moved to section 4), seven were narrowed (Q-002, Q-007, Q-008, Q-011, Q-020, Q-021, Q-027), three were annotated with the finding that their paths were approved but are missing from the files received (Q-004 to Q-006), and ten new inherited decisions (I-22 to I-31) were added. Section 5 lists where the decisions and the files received disagree.

## 1. Inherited decisions (binding, from the backend and product documentation)

Sources are in `PROJECT_DOCUMENTATION/00_PROJECT_DEFINITION/SOURCES.md`.

| ID | Decision | Source |
| --- | --- | --- |
| I-01 | Dispatch is manual by radio. The app never offers, accepts, declines, claims or self-assigns a job. | BR-050, BR-052, story D-3 |
| I-02 | Driver accounts are created and activated by admins. The driver cannot edit car or licence; the profile is read-only. | BR-053, D-148 |
| I-03 | The driver sets availability (online or offline). Account status is set by an admin. Work status is derived and never stored. | BR-054, D-032 |
| I-04 | A driver has at most one active job, a ride or a delivery. | BR-051 |
| I-05 | Ride steps in order: on the way to pickup, arrived at pickup, on the way to drop-off, completed. | BR-024 |
| I-06 | Delivery steps in order: on the way to restaurant, picked up, on the way to customer, delivered. | BR-036 |
| I-07 | Unreachable customer: wait 5 minutes, call dispatch, leave the food with a proof photo, then deliver with outcome "left in safe place". | BR-037 |
| I-08 | Elder fare is 9.49 CAD, regular is 9.99 CAD. The driver confirms elder eligibility. | BR-027, D-034 |
| I-09 | Tips are fixed dollars: presets 500, 1000, 1500 cents or a custom value in cents, recorded at completion. | BR-065, D-036 |
| I-10 | Terminal and cash payments exist for rides only, never for Eats. The driver records method and amount. | BR-038, BR-070, D-060, D-150 |
| I-11 | Alerts use HTTP polling. No WebSockets, no live GPS, no location storage in v1. | ADR-016, D-061 |
| I-12 | Offline actions queue locally and sync with idempotency on reconnect. | ADR-021, D-062 |
| I-13 | Push is FCM, in-app only otherwise. No transactional SMS in v1. | ADR-020, D-067 |
| I-14 | Idempotency-Key on state-changing POST calls: stored per user for 24 hours; the same key with a different body gives 422 IDEMPOTENCY_MISMATCH. | API_CONVENTIONS section 6 |
| I-15 | The Driver token carries the `driver` ability only. A token of another app is refused. | BR-091 |
| I-16 | The backend returns English text and stable `error_code` values. The client maps codes to its own text. | ADR-017, API_CONVENTIONS section 7 |
| I-17 | Response envelope: `success`, `message`, `data`, `meta` (collections), `error_code`, `errors`. Money is `{cents, currency}`. | API_CONVENTIONS section 2 |
| I-18 | A deactivated driver may sign in; activation gates the Driver endpoints. | driver.yaml `/auth/login` |
| I-19 | The Driver app is English only (owner, November 27, 2026). | Owner |
| I-20 | The Driver app is a fully separate project: nothing is shared with the Customer or Restaurant apps (owner, November 27, 2026). | Owner |
| I-21 | Stack direction: Dart and Flutter, Bloc, clean architecture, TDD (owner, November 27, 2026). | Owner |
| I-22 | A repeated Idempotency-Key with the same user, method, path and body returns the stored successful response unchanged. A request still running under that key gets 409 `CONFLICT` (a lock of about 60 seconds): wait and retry with the same key. Only 2xx responses are stored, so after a failure the key can be reused. The same key with a different body gives 422 `IDEMPOTENCY_MISMATCH`; a key over 100 characters gives 422 `VALIDATION_ERROR`. The sign-in endpoints do not use it. | D-105, D-024 |
| I-23 | The token lives 30 days with no refresh in v1; a 401 means sign in again. Failed sign-in is throttled to 5 attempts per identifier and IP per minute. Deactivated, blocked, unverified and pending accounts may sign in; the protected endpoints refuse them, not the sign-in. The sign-in identifier is one field: an email or an E.164 phone. | D-095 |
| I-24 | When a driver is assigned, the backend sends a push and in-app notification `driver_job_assigned`: "New job assigned" / "You have been assigned a new job. Open the driver app for details." Polling stays the fallback. This is the only driver push defined. | D-150 (8), D-174, D-061 |
| I-25 | Drivers are salaried. No earnings or pay records exist or are built in v1 (the admin sees only activity summaries). Licence number, licence expiry and driver documents are deferred and are not shown in the app. | D-166, D-167, D-128, D-036 |
| I-26 | The offline payment record has its own route, `POST /driver/rides/{ride}/offline-payment` (terminal or cash, rides only), and may be recorded any time after assignment; it feeds the weekly cash handover check. Online ride payments are captured at completion only; there is no ride-time hold. | D-150 (5), (6), D-041 |
| I-27 | SOS: one alert per raise; raising again while it is open is idempotent. SOS rows are purged after 90 days. | D-150, D-043 |
| I-28 | The driver confirming an elder fare writes `elder_fare_confirmed_at`; the action is audited and the admin side is read-only. | D-134 (S2-04), D-131 |
| I-29 | CompleteRide and CompleteDelivery record the tip as part of the completion call. There is no separate tip route. Tips are fixed dollars (500, 1000, 1500 cents) or custom, chosen at completion. | D-129, D-036 |
| I-30 | Real provider integrations (FCM, Stripe, Firebase, SMTP) are the owner's final phase. Until then the backend runs on fakes, so a push may not reach a real tablet and a real payment terminal is not involved. | D-149, D-150 (9) |
| I-31 | Extra stops are ordered waypoints, not driver steps, and cost 4.99 CAD each. | D-039 |

## 2. Proposed client decisions (need owner approval)

| ID | Proposal | Reason |
| --- | --- | --- |
| P-01 | Adopt the package set in `01_ARCHITECTURE/TECH_STACK.md`. | Agents may not add dependencies without approval. |
| P-02 | A persisted outbox (local SQLite) holds queueable actions; see `OFFLINE_AND_SYNC.md`. | Implements I-12 for a tablet on Bell Mobility data. |
| P-03 | Location is read once at SOS time, never in the background. | Respects I-11 while filling the SOS coordinates. |
| P-04 | Availability changes are not queued offline; the toggle requires a connection. | A queued "online" could surface long after the driver left the vehicle. |
| P-05 | Slice order mirrors the backend: Eats delivery first, then rides. | Same dependency order as the backend implementation plan. |
| P-06 | The Driver app sends an Idempotency-Key on every mutating call, including ride advance, even where the backend does not require it. | A repeat is harmless and uniform handling is simpler. |
| P-07 | SOS is not queued. It is sent at once and retried while the SOS screen stays open; if there is no connection the screen says so and offers the dispatch call shortcut. | A silently delayed emergency alert is misleading and unsafe. |

## 3. Open questions

Status OPEN unless stated. "Narrowed" means a backend decision answered part of it; only the remainder is still asked. "Blocks" lists the tasks in `STATUS.md` that cannot finish without the answer.

| ID | Question | Blocks | Source of the gap |
| --- | --- | --- | --- |
| Q-001 | Which tablets and OS (Android, iOS, both), minimum OS versions, and orientation (landscape, portrait, both)? | T-00, T-03 | No document says. FCM supports both platforms. |
| Q-002 | Polling interval for `GET /active-job`, and does the app poll while offline with no job? Proposal: 15 seconds in the foreground when online or holding a job (the backend's own dispatch board polls every 15 seconds, D-185); none otherwise. The assignment push (I-24) also triggers an immediate refresh. Narrowed. | T-05 | ADR-016 chose polling without an interval. |
| Q-004 | Response shapes are still undefined for `POST /rides/{ride}/offline-payment` and `POST /sos` (`data` is an unspecified object). The rest of the original question (profile, availability, active job, ride advance and ride complete) was answered on December 4, 2026 (section 4e). | T-09, T-11 | `driver.yaml` |
| Q-005 | The delivery `unreachable` route still has no approved shape: the multipart field for the proof photo and the response. `advance` and `complete` were answered on December 4, 2026 (section 4e). | T-10 | `driver.yaml`, D-129 |
| Q-008 | Pay and earnings records are out of v1 (D-166, drivers are salaried) and work records are the admin-only availability log (D-033). Remaining question: is a ride and delivery history for the driver in v1? No route exists (the OpenAPI declares a history tag with no path). Narrowed. | T-16 | `driver.yaml` tags |
| Q-009 | SOS is specified for rides only (`ride_id` required; alert job type is ride). Story D-7 does not restrict SOS to rides. Should SOS exist during a delivery? | T-11 | `RaiseSos.md`, `driver.yaml` |
| Q-010 | Where do the dispatch phone number and the emergency-services shortcut come from (build config, backend, or profile)? Do the tablets place voice calls and send SMS through the Bell SIM? | T-14 | Story D-7 |
| Q-014 | Unreachable customer: the backend refuses before 5 minutes. For the countdown the app needs the `on_the_way_to_customer_at` timestamp in the delivery DTO. Which error code is returned (VALIDATION_ERROR or WAIT_NOT_ELAPSED)? | T-10 | `RecordUnreachableCustomer.md` |
| Q-015 | Proof photo limits (file types, maximum size) and whether the app should compress it before upload. | T-10 | L3 says "max size, allowed types" without values |
| Q-018 | Crash reporting and analytics provider, if any (backend ADR-022 monitoring is open). | T-15 | ADR-022 |
| Q-020 | Offline payment `amount_cents`: is it the fare the job shows (regular 9.99 or elder 9.49, with or without tax)? May the driver edit it? The record is allowed any time after assignment (I-26). Narrowed. | T-09 | Story D-4, `RecordOfflinePayment.md` |
| Q-021 | A deactivated driver may sign in and the protected endpoints refuse them (I-23). Confirm the proposed screen: "account deactivated, contact dispatch", with sign-out as the only action. Narrowed. | T-02 | I-18 |
| Q-025 | SOS body: `driver.yaml` has `ride_id`, `latitude`, `longitude` (strings); the `RaiseSos` spec's validation text still mentions a free-text `location`. Which fields are final? | T-11 | `driver.yaml` vs `RaiseSos.md` |
| Q-027 | May an offline payment be recorded more than once for a ride, or corrected? What does the server return on a second record? (Recording is allowed any time after assignment, I-26.) Narrowed. | T-09 | `driver.yaml` |
| Q-028 | A customer report needs a ride or delivery assigned to the driver. Until history exists, only the active job can be the context. Is reporting after completion needed? | T-12 | Story D-9, Q-008 |
| Q-029 | No design inputs exist. Please decide: brand colors (a seed color or palette), dark theme in v1, dynamic color (proposed off), Material 3 Expressive (proposed off), the icon set. Until answered the app uses a neutral Material 3 theme. | T-03 and every screen | `DESIGN_SYSTEM.md` |

## 4. Resolved questions (answered by backend decisions)

| ID | Answer | Backend decision | Effect on this project |
| --- | --- | --- | --- |
| Q-003 | Yes. When a driver is assigned the backend sends a push and in-app notification `driver_job_assigned` ("New job assigned"). Polling remains the fallback. | D-150 (8), D-174, D-147 (7) | `ARCHITECTURE.md` section 12, DRV-F04, DRV-F10, T-13 note. The app refreshes the active job when this push arrives; the job shown always comes from the server. |
| Q-013 | A repeat with the same key and body returns the stored success response; a request still running under the key returns 409 `CONFLICT` (retry the same key); a failure releases the key; a different body gives 422 `IDEMPOTENCY_MISMATCH`. | D-105, D-024 | `OFFLINE_AND_SYNC.md` section 7, `ERROR_MAP.md`, DRV-F03. |
| Q-016 | Stops are ordered waypoints, not driver steps. Whether the job screen lists them depends only on the job DTO (Q-004). | D-039 | DRV-F05. |
| Q-019 | The token lives 30 days and is never refreshed in v1. A 401 means sign in again. | D-095 (4) | `ARCHITECTURE.md` section 6, DRV-F01. |

### 4a. Answers given by the owner in conversation (December 1, 2026)

The owner answered in the planning conversation. The answers are copied here so the repository is the record; the entries above stay unchanged.

| ID | Answer | Effect on this project |
| --- | --- | --- |
| P-01 | Approved. The package set in `01_ARCHITECTURE/TECH_STACK.md` may be used. | T-00 added `very_good_analysis`; T-01 added `dio`, `logger`, `equatable` and `http_mock_adapter`. Nothing outside that list may be added. |
| Q-002 | Poll `GET /active-job` every 15 seconds in the foreground while online or holding a job; not otherwise. The assignment push also triggers an immediate refresh. | T-05. The interval belongs to the polling Bloc, not to `core`. |
| Q-029 | Neutral Material 3 theme until design inputs arrive. Brand colors, dark theme and dynamic color stay open. | T-03. No colors or theme values are invented before then. |

| Task | Plan approved |
| --- | --- |
| T-00 | Owner approved (chat, December 1, 2026). Splits B, C and D stay deferred (Q-001, CI provider, environment URLs). |
| T-01 | Owner approved (chat, December 1, 2026), including the `AppFailure` base-class name. |

## 5. Findings: decisions versus the files received

| ID | Finding | Action |
| --- | --- | --- |
| F-1 | The decisions say several Driver paths were approved into `driver.yaml` (availability and profile D-128, advance, complete, unreachable and proof upload D-129, offline payment and SOS D-150), but the `driver.yaml` and route table received still show them as undocumented or with unspecified `data`. The backend's own question Q-038 notes the same gap (92 live routes, 35 documented paths). | Owner supplies the current `driver.yaml`. Until then the contract map stays as written (Q-004 to Q-006). |
| F-2 | `DECISIONS_1.md` is byte-for-byte identical to the earlier `DECISIONS.md` (189 decision entries, D-001 to D-189, plus the backend's Q-030 to Q-040). It contains no decision newer than November 26, 2026. | None. This pass reviewed all of it against every open question. |
| F-3 | Story D-8 asks for "tracked work and pay records". D-166 and D-033 limit this to an admin-only activity view and the availability log. | DRV-F12 narrows to history only (Q-008). |
| F-4 | Story D-1 mentions a licence number and document on the profile. D-128 and D-167 defer and hide licence data. | DRV-F02 shows no licence data. |
| F-5 | Real FCM, Stripe, Firebase and SMTP are the owner's final phase (D-149, D-150). End-to-end device tests before then run against fakes. | Plan T-15 with a fake push; repeat against the real provider before release. |

### 4b. T-02 plan answers (owner, December 2, 2026)

The owner approved the T-02 plan and chose the proposed answer for O-2 to O-7. These are plan-approval answers recorded here; the protected modules and the scope split they enable are reviewed by the plan approval.

| ID | Answer | Effect |
| --- | --- | --- |
| O-2 | Follow F01: any 403 on a protected Driver route signals deactivation; revisit when T-04+ separates job-level 403 cases. | `auth_interceptor.dart` emits the deactivated signal on any 403 (except none: login has no 403 case in scope). |
| O-3 | Omit `device_name` from login in v1. | No `device_info_plus`; request sends `identifier` and `password` only. |
| O-4 | Retry a failed sign-out revoke once at the next app start, using a non-secret `shared_preferences` flag. | `AuthRepositoryImpl` records/clears `revoke_pending`; bootstrap retries it once. |
| O-5 | Sign-out everywhere while offline fails and keeps the session. | Server-first: the local session clears only on success. |
| O-6 | Hand-written `fromJson` for the two PARTIAL auth models until Q-012. | No `json_serializable`/`build_runner` codegen in T-02; models are small and will change. |
| O-7 | T-02 is headless: pages and router guard move to T-03 with localization. | No sign-in/sessions/deactivated pages, no ARB, no `go_router` in T-02. |

### 4c. T-03 plan answers (owner, December 2, 2026)

The owner approved the T-03 plan with the instruction "next task: draft, approve, use proposal for
OQ, execute" and chose every proposed answer. These are plan-approval answers; the `pubspec.yaml`
change they enable is reviewed by the same approval.

| ID | Answer | Effect |
| --- | --- | --- |
| O-8 | The route table and guard live in `lib/app/router.dart`, not `core/router`. | `core` keeps its no-feature rule; the composition root imports pages. |
| O-9 | A minimal app-level home placeholder at `/` until T-05. | `lib/app/pages/home_page.dart`; the real home is T-05's. |
| O-10 | `AuthSubmitting` and `AuthFailed` never redirect. | A failure (for example an offline "sign out everywhere", O-5) keeps the driver on the page. |
| O-11 | `IqaluitTime` in `core/time` using the approved `timezone` and `intl` packages. | Session times display in America/Iqaluit, never the device zone. |
| O-12 | One documented placeholder seed in `core/theme` until Q-029 is answered. | No brand value is invented; screens read colour roles only. |
| O-13 | Generated localization is not committed; the gate runs `flutter gen-l10n`. | The output directory is gitignored and regenerated. |
| O-14 | T-03 includes the sign-in, sessions and deactivated pages plus the shell. | No other feature screen is built. |
| O-15 | The sign-in page carries the "no password recovery" note. | One calm line under the form (F01 section 2). |
| O-16 | The Q-021 deactivated screen shape is final: message plus sign-out only. | Tests 36 and 37 pin it. |

Q-001 remains open and does not block this task: T-03 touches no manifest, locks no orientation and
adapts to every width. Q-029 remains answered as neutral until design inputs arrive.

### 4d. T-06 plan answers (owner, December 3, 2026)

The owner approved the T-06 plan and chose every proposed answer. These are plan-approval answers;
the `pubspec.yaml` additions, the new `core/sync` module and the change to `core/network` are
reviewed by the same approval.

| ID | Answer | Effect |
| --- | --- | --- |
| O-17 | Add `drift ^2.35.4`, `sqlite3 ^3.9.2` (replaces the end-of-life `sqlite3_flutter_libs` named in `TECH_STACK.md`), `uuid ^4.6.0`, `path_provider ^2.1.5` and `path ^1.9.1`; dev `drift_dev ^2.35.3`, `build_runner ^2.17.1` and `fake_async ^1.3.3`. | The outbox uses drift over SQLite 3.x; SQLite is bundled by the package's build hooks. |
| O-18 | The driver id is a required caller input. The worker only sends the started driver's rows; another driver's rows are never sent, counted or deleted. The production worker is registered and not started until the first producer (T-07). | Rows are driver-scoped without inventing the Q-012 account shape. |
| O-19 | Retry: 2 s base, doubling, 5 min cap, +/-20 % jitter from an injected `Random`; a 15 s tick while a session is started; no attempt limit; 429 follows the same schedule, no `Retry-After` parsing until the backend documents the header. | Deterministic policy with an injectable random for tests. |
| O-20 | A 403 pauses the outbox, rejects the in-flight row and announces it; the deactivated screen stays driven by the auth interceptor (O-2). An unknown failure is kept, retried and logged as a defect, never dropped. | No action is silently lost. |
| O-21 | T-06 ships the engine and its triggers only: enqueue wake-up, ticker, `start`/`stop`. Connectivity, app resume and sign-in starts, the pending indicator, the overlay, the sign-out warning and the rejected-action screen land with the first producer. | Engine is proven with fake handlers; no UI. |
| O-22 | drift's generated file is not committed; the gate runs `dart run build_runner build`. | Same rule as O-13. |
| O-23 | The two auth `DELETE`s now carry one `Idempotency-Key` per sign-out action, closing the T-02 gap. T-02's "no auth call carries a key" test is rewritten to the approved behaviour. | Every mutating call carries a key (P-06, I-14). |
| O-24 | T-06 does not need Q-023: the outbox freezes the producer's payload and records only `created_at` for display and ordering. | Q-023 stays with the routes that carry a client time (T-07, T-08, T-10). |

Implementation deviation on O-17's versions, reported rather than silently applied: the newest proposed
versions do not resolve against the pinned Flutter SDK. `sqlite3 3.9.2` pulls `hooks 2.2` ->
`record_use` -> `meta ^1.19`, incompatible with the SDK's pinned `meta 1.17.0`; `drift_dev 2.35.x`
and `build_runner 2.17.1` need `analyzer >=13`, which needs `meta ^1.18.3`. Resolved and shipped:
`sqlite3 ">=3.5.2 <3.6.0"`, `drift ^2.34.0` (2.34.4), `drift_dev 2.34.0`, `build_runner 2.15.1`;
`uuid 4.6.0`, `path_provider 2.1.6`, `path 1.9.1` and `fake_async 1.3.3` as proposed. Same
packages, same purpose; the pins stay inside O-17's intent and the build hooks are proven green by
test 1.

### 4e. T-04, T-05, T-07 and T-08 answers (owner, December 4, 2026)

The owner answered the blocking contract and product questions for the four tasks so their feature
specs can be approved and planned. The approved request and response shapes are written into
`PROJECT_DOCUMENTATION/03_API/API_CONTRACT_MAP.md` section 4; they are the contract until the backend
publishes a `driver.yaml` that differs, and a difference is a new question here.

| ID | Answer | Effect |
| --- | --- | --- |
| Q-004 (profile, availability, active job, ride advance, ride complete) | Approved one DTO per route as written in `API_CONTRACT_MAP.md` section 4. `GET /active-job` returns `data: null` or one job with a `ride` or `delivery` block; every job mutation returns the refreshed job in the same shape. | Models, fixtures and repositories may be written for T-04, T-05, T-07 and T-08. Offline payment and SOS stay open (same row, new scope). |
| Q-005 (`advance`, `complete`) | `advance` body `{ "status": <target status> }`, `complete` body `{ "outcome": "handed_to_customer"|"left_in_safe_place", "tip_cents": 0 }`; both return the refreshed job DTO. | T-07 data layer may be written. `unreachable` stays open for T-10. |
| Q-006 | `PATCH /availability` body `{ "status": "online"|"offline" }` with the Idempotency-Key; response and `GET /availability` both return `{ "status", "changed_at" }`. | T-04 `SetAvailability` data source may be written. |
| Q-007 | `POST /rides/{ride}/confirm-elder-fare` takes an empty body `{}`, returns the refreshed job with `elder_fare_confirmed_at`; allowed from `assigned` until `on_the_way_to_dropoff`; repeating is idempotent. The button shows only for an elder fare that is not yet confirmed. | T-08 `ConfirmElderFare` data layer and UI rule. |
| Q-011 | The driver enters the tip at completion for rides and deliveries; optional, presets 500, 1000, 1500 cents or a custom amount, 0 allowed, sent as `tip_cents`. | T-07 and T-08 completion screens. |
| Q-012 | Driver account in `POST /auth/login`: `{ "id", "name", "email", "phone", "type": "driver", "account_status": "active"|"deactivated" }`. | T-02 keeps ignoring `account` for now; the driver id is persisted at sign-in by the first task that needs it (T-07, to start the outbox worker). |
| Q-017 | No audible or repeating in-app alert in v1: the `driver_job_assigned` push plays the system notification sound and the screen changes. | T-05. |
| Q-022 | No map integration and no new dependency in v1: address text with the building number first, plus copy. No coordinates in the job DTO. | T-07 and T-08 screens. "Open in maps" would need an approved `url_launcher`. |
| Q-023 | The app sends no client `occurred_at` in v1; the server stamps receipt. Queued actions show locally as queued/sent, never a claimed server time. | T-06 already built to this (O-24); T-07, T-08, T-10 use it. |
| Q-024 | Completion only through `/complete`; the app never sends `completed` to `/advance`. | T-08. |
| Q-026 | The app blocks switching to offline while holding an active job and explains why. | T-04 toggle. |
| O-1 | An unknown or absent `error_code` on 409 maps to `ConflictFailure` (retry the same key). Documented `INVALID_STATE` keeps "The job has changed". | `ErrorMapper` change lands with T-04, the first 409 route. |
| Q-002 | Already answered December 1, 2026 (section 4a): poll every 15 s while online or holding a job. | T-05 polling Bloc. |

## 6. Questions raised while implementing (agent, awaiting the owner)

No question is open. O-1 was answered on December 4, 2026 (section 4e).

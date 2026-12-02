# Driver app: architecture

| Property | Value |
| --- | --- |
| ID | DRV-ARCH |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Related | `TECH_STACK.md`, `TDD_STRATEGY.md`, `OFFLINE_AND_SYNC.md`, `../03_API/API_CONTRACT_MAP.md`, `../../DECISIONS.md` |

Anything not supported by an approved source is marked OPEN or PROPOSED. Nothing here may be implemented until the status is APPROVED.

## 1. Purpose and scope

This document fixes the rules every feature of the Driver app follows, so that no session invents its own approach. It covers structure, layering, state management, error handling, session handling and the data flow. Product behavior is in `02_FEATURES/`.

## 2. Principles

1. Clean architecture with a strict dependency rule: dependencies point inward, toward the domain.
2. TDD: tests are written first and drive the design (see `TDD_STRATEGY.md`).
3. Bloc is the only state management mechanism for screen state.
4. The server is the authority. The app guides the driver but never decides a business outcome.
5. The app keeps working offline: actions are queued, never lost, never applied twice.
6. Features are vertical slices. One feature, one folder, three layers.
7. Fewer packages, each justified (`TECH_STACK.md`).
8. A tablet in a car, used with one hand and gloves: large targets, one primary action per screen, few screens.

## 3. Layers and dependency rule

| Layer | Contains | May depend on | Must not depend on |
| --- | --- | --- | --- |
| Presentation | Pages, widgets, Blocs (events, states) | Domain (use cases, entities), `core` | Data layer, Dio, storage |
| Domain | Entities, value objects, repository contracts, use cases | Dart core, `equatable`, `core` abstractions that are pure Dart | Flutter, Dio, JSON, storage, any other layer |
| Data | Models (DTOs), data sources (remote, local), repository implementations, mappers | Domain, `core` | Presentation |
| Core | Network, error mapping, storage, sync (outbox), DI, router, l10n, theme, config, logging | Packages | Any feature |

Direction of a call:

```
Widget -> Bloc -> UseCase -> Repository (contract, domain)
                                  ^
                     RepositoryImpl (data) -> RemoteDataSource -> Dio
                                           -> LocalDataSource  -> database / secure storage
```

Rules:
- A use case does one thing, has one public method, and returns `Result<T>`.
- A Bloc calls use cases only. It never builds a request, parses JSON or touches storage.
- A repository implementation maps models to entities and exceptions to failures. Nothing outside `data/` sees a model.
- Entities are immutable and compared by value.

## 4. Folder layout

Feature-first, as in the project's reference layout:

```
lib/
  main.dart                      environment bootstrap only
  app.dart                       MaterialApp.router, theme, localization, global listeners
  core/
    config/                      environment values from build-time defines
    di/                          service registration (one file per feature, one composition root)
    error/                       Failure types, Result, error_code mapper
    network/                     Dio factory, envelope parser, auth and idempotency interceptors
    storage/                     secure token store, key-value preferences
    sync/                        outbox: queue, worker, reachability, action handlers registry
    l10n/                        ARB files, localization helpers
    router/                      route table, auth guard
    theme/                       colors, typography, tablet-sized components
    time/                        Clock abstraction, Iqaluit time zone formatting
    money/                       Money value object, formatting
    logging/                     logger with redaction
  features/
    <feature>/
      data/
        datasources/
        models/
        repositories/
      domain/
        entities/
        repositories/
        usecases/
      presentation/
        bloc/
        pages/
        widgets/
test/                            mirrors lib/ exactly; fixtures in test/fixtures/
integration_test/                full-flow tests
```

## 5. Features

| ID | Feature folder | Purpose |
| --- | --- | --- |
| DRV-F01 | `auth_session` | Sign in, sign out, sessions, session expiry, deactivated account |
| DRV-F02 | `profile` | Read-only profile and car |
| DRV-F03 | `availability` | Online and offline toggle |
| DRV-F04 | `active_job` | Read the assigned job, refresh, local cache |
| DRV-F05 | `ride_job` | Ride steps, elder fare, completion |
| DRV-F06 | `delivery_job` | Delivery steps, completion, unreachable customer |
| DRV-F07 | `offline_payment` | Record terminal or cash for a ride |
| DRV-F08 | `sos` | Raise an SOS |
| DRV-F09 | `customer_report` | Report a customer, list own reports |
| DRV-F10 | `push_devices` | FCM token registration and revocation |
| DRV-F11 | `contact_shortcuts` | Call the customer, call or text dispatch, emergency shortcut |
| DRV-F12 | `history` | Ride and delivery history (BLOCKED, Q-008) |

## 6. Core modules

**Network (`core/network`).** One Dio instance built by a factory. Base URL from build-time config, path prefix `/api/v1/driver`. HTTPS only. Interceptors, in order: (1) auth: adds the bearer token; (2) idempotency: adds `Idempotency-Key` to mutating calls from the key given by the caller (never invents one for a retry); (3) envelope: unwraps `success`, `data`, `meta`, converts an error envelope to a typed exception carrying `error_code`, `errors`, HTTP status; (4) logging with redaction. Timeouts are explicit and short enough for a weak mobile link (values proposed at T-01). The client sends no language header the server uses (the server ignores it in v1).

**Error (`core/error`).** See section 9.

**Storage (`core/storage`).** The Sanctum token and the driver id live in secure storage only. Non-secret UI preferences use key-value preferences. The outbox and the job cache live in the local database (`OFFLINE_AND_SYNC.md`).

**Sync (`core/sync`).** The persisted outbox, its worker, and a registry where each feature registers how its queued actions are sent and how to tell whether an action is already applied. Features enqueue; they do not run their own retry loops.

**Session.** The auth interceptor never refreshes a token (tokens live 30 days with no refresh in v1, I-23). On 401 it emits a session-expired signal; the app returns to sign-in, keeps the outbox and cache, and does not send queued actions until the same driver signs in again.

**Router (`core/router`).** `go_router`. A guard redirects unauthenticated users to sign-in and deactivated drivers to the deactivated screen. Deep links are not used in v1.

**Localization (`core/l10n`).** ARB files with English only. Every string, including error messages and button labels, comes from `AppLocalizations`. No string is built by concatenating translated fragments.

**Time (`core/time`).** A `Clock` abstraction injected wherever "now" is needed, so tests control time. Server timestamps are ISO 8601 UTC. Display uses the America/Iqaluit zone.

**Money (`core/money`).** `Money(cents, currency)`; currency is CAD. Formatting only at the widget edge.

**Logging (`core/logging`).** Levels, no tokens, passwords, phone numbers, addresses or photo data.

## 7. Bloc conventions

- One Bloc per screen flow, not per widget. Naming: `<Feature>Bloc`, `<Feature>Event`, `<Feature>State` in the same folder.
- Events and states are sealed classes with value equality. A state carries everything the screen needs to render; the screen holds no business state.
- Loading, success and failure are explicit states or an explicit status field. A failure state carries a domain `Failure`, never a string.
- Submit-style events (advance step, complete, record payment) use a droppable transformer so a double tap is ignored while one is in flight.
- A Bloc has no `BuildContext`, no navigation call, no snackbar. The widget reacts with `BlocListener`.
- A Bloc never calls another Bloc. Cross-feature reactions go through a use case or a domain stream exposed by a repository.
- The `ActiveJobBloc` is the single owner of "what job do I hold". Ride and delivery Blocs act on the job it provides.

## 8. Example data flow: advance a delivery step

1. The driver taps "Picked up". The page adds `DeliveryStepRequested(target: pickedUp)` to `DeliveryJobBloc`.
2. The Bloc checks nothing about rules; it calls `AdvanceDelivery` (use case) with the delivery id and the target.
3. The use case asks `DeliveryRepository.advance(...)`. The repository implementation creates an outbox action with a new Idempotency-Key and tries to send it at once.
4. On success the outbox row is removed and the repository returns the refreshed delivery entity. On a network failure the row stays, the repository returns "queued", and the screen shows the new step with a "waiting to sync" marker. On a server refusal (for example INVALID_STATE) the failure is mapped and the job is refreshed.
5. The Bloc emits a new state; the page renders it.

## 9. Error model

`Result<T>` is a sealed type with `Success(value)` and `Failure(failure)`. Domain failures (all immutable, no message text):

| Failure | Comes from |
| --- | --- |
| `NetworkFailure` (offline, timeout) | No response |
| `UnauthenticatedFailure` | 401 `UNAUTHENTICATED` |
| `ForbiddenFailure` | 403 `FORBIDDEN` (not your job, or deactivated account) |
| `NotFoundFailure` | 404 `NOT_FOUND` |
| `InvalidStateFailure` | 409 `INVALID_STATE` |
| `ConflictFailure` | 409 `CONFLICT` |
| `ValidationFailure(fields)` | 422 `VALIDATION_ERROR` with `errors` |
| `IdempotencyMismatchFailure` | 422 `IDEMPOTENCY_MISMATCH` |
| `RateLimitedFailure` | 429 |
| `ServerFailure` | 5xx |
| `UnknownFailure` | Anything else |

The mapper reads `error_code` first and uses the HTTP status only as a fallback (the full table is `../03_API/ERROR_MAP.md`). The presentation layer maps each failure to a localized message key. The backend `message` is never displayed.

## 10. Navigation and session

States of the app session: signed out, signed in and activated, signed in and deactivated, session expired.

- Signed out: sign-in screen only.
- Activated: home shows the availability toggle and the active job area.
- Deactivated (403 from any Driver endpoint after sign-in, Q-021): one screen with the message and sign-out. No other action.
- Session expired: returns to sign-in with the outbox preserved.

## 11. Feature dependency map

Allowed dependencies between features (domain entities and contracts only):

| Feature | May depend on |
| --- | --- |
| `auth_session` | none |
| `profile` | none |
| `availability` | none |
| `active_job` | none |
| `ride_job` | `active_job` (ActiveJob entity) |
| `delivery_job` | `active_job` (ActiveJob entity) |
| `offline_payment` | `active_job`, `ride_job` (ride entity) |
| `sos` | `active_job` |
| `customer_report` | `active_job` |
| `contact_shortcuts` | `active_job` |
| `push_devices` | `auth_session` (signed-in signal) |
| `history` | none (blocked) |

No cycles. `core/sync` knows nothing about features; features register handlers into it at start-up.

## 12. Active-job refresh

The backend sends one driver push, `driver_job_assigned` (I-24), and otherwise relies on HTTP polling (ADR-016, D-061). The app refreshes `GET /active-job`:
- on a timer while the driver is online or holds a job (interval is Q-002; proposal 15 seconds in the foreground),
- when the app resumes,
- after any successful step or queue sync,
- when the `driver_job_assigned` push arrives.

The timer lives in the `active_job` feature, can be paused when the screen is off, and uses the injected `Clock` so tests control it.

## 13. Time and money

Parse timestamps as UTC. Never compare device time with server time to enforce a rule; the unreachable-customer 5-minute countdown is a display aid, and the server decides (Q-014). Money is integer cents in `Money`; never a `double`.

## 14. Security

HTTPS only. Token in secure storage. No secrets in source. Logs are redacted. Proof photos are kept in an app-private directory and removed after a confirmed upload. Screens that show customer phone numbers and addresses are not exposed to the OS app switcher preview (proposed, T-03). Runtime permissions are requested only when needed: camera at the proof photo step, location at the SOS step.

## 15. Dependency injection

`get_it` with one registration function per feature, called from one composition root in `core/di`. Blocs are created in the widget tree and receive use cases from the container. Tests build their own containers or pass fakes directly; no test depends on global state.

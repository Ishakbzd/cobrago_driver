# Driver app: TDD strategy

| Property | Value |
| --- | --- |
| ID | DRV-TDD |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |

## 1. The loop

Red, green, refactor, for every behavior: write a failing test that states the behavior, watch it fail for the right reason, write the least code that passes, then clean up with the tests green. A task ends only with tests that were actually run. Tests are never edited, skipped or deleted to make a build pass.

## 2. Order of work inside a feature

1. **Domain first.** Entities and value objects, then each use case against a fake repository. These tests are pure Dart and fast.
2. **Data next.** Model parsing against JSON fixtures; data source against a stubbed Dio; repository implementation (mapping, failures, outbox decisions) against fake data sources.
3. **Bloc.** `bloc_test` for every event and state transition, with fake use cases.
4. **Presentation.** Widget tests for states a driver can see: loading, empty, content, failure, offline, pending sync.
5. **Integration.** One flow test per vertical slice, with Dio stubbed at the adapter and an in-memory database.

## 3. What each layer proves

| Layer | Must prove | Does not test |
| --- | --- | --- |
| Domain entities | Value equality, derived values (legal next step, countdown remaining), no invalid states | Anything with Flutter |
| Use cases | Parameters passed, failures returned unchanged, queueable versus immediate | The network |
| Models | Parse every field of the approved fixture; tolerate absent optional fields; reject malformed required fields | Business rules |
| Data sources | Correct path, method, headers (bearer, Idempotency-Key), body, multipart | Mapping to entities |
| Repositories | Model to entity, `error_code` to failure, outbox enqueue on network failure, refresh after success | UI |
| Blocs | Every event produces the expected state sequence, double taps are dropped, failure states carry the right failure | Widgets |
| Widgets | Each state renders the right controls, large targets, localized text, disabled actions while in flight | Business rules |
| Outbox | Ordering, retry with backoff, idempotency key reuse, conflict handling, restart persistence | UI |

## 4. Contract fixtures

- Each approved route has a JSON fixture in `test/fixtures/api/<route>/` copied from the approved OpenAPI example or written to match its schema. The fixture is the contract in test form.
- Routes marked PENDING_SHAPE in `03_API/API_CONTRACT_MAP.md` have no fixture and no data source. Their use cases and Blocs are tested with fake repositories. When the owner approves a shape, add the fixture first, then the model and data source (red, green).
- Error fixtures exist for every `error_code` in `03_API/ERROR_MAP.md`.

## 5. Time, randomness and ids

Never call `DateTime.now()`, `Random` or `Uuid` directly in code under test. Inject `Clock` and an id generator. Timer-based behavior (polling, backoff, the 5-minute countdown) is tested with `fakeAsync`.

## 6. Naming and structure

`test/` mirrors `lib/`. File `foo.dart` has `foo_test.dart`. A test name states behavior: `"advance rejects a step that is not the legal next one"`. Builders create test objects (`aRide()`, `aDelivery()`), so tests show only the fields that matter.

## 7. Critical test list (named, mandatory)

| ID | Test |
| --- | --- |
| T-SEC-01 | The token is never written to logs or non-secure storage |
| T-SEC-02 | A 401 clears the session but keeps the outbox |
| T-SEC-03 | A 403 shows the deactivated screen and sends nothing further |
| T-RULE-01 | No decline, claim or accept control exists on any job screen |
| T-RULE-02 | Only the legal next step is offered for rides and deliveries |
| T-RULE-03 | The offline payment record is available for rides only |
| T-RULE-04 | Profile and car fields have no edit control |
| T-IDEM-01 | A retried action reuses its original Idempotency-Key and body |
| T-IDEM-02 | A double tap creates one action |
| T-OFF-01 | An action taken offline is persisted and survives an app restart |
| T-OFF-02 | Queued actions are sent in order, one at a time, per job |
| T-OFF-03 | A 409 INVALID_STATE that shows the server is already past the target drops the action quietly |
| T-OFF-04 | A rejected action blocks the actions that depend on it and is shown to the driver |
| T-L10N-01 | No user-visible string is hard-coded (a lint or test scans widgets) |
| T-MONEY-01 | Money never uses floating point |
| T-UI-01 to 06 | The UI tests in `DESIGN_SYSTEM.md` |

## 8. Definition of done (per task)

Acceptance criteria met; tests written first and passing; `flutter analyze` clean; format clean; coverage floor held; no hard-coded text; no new dependency; no change to a protected file without an approved decision; STATUS.md updated; final report written with real command output.

## 9. Device testing

Before release: a pass on real tablets over the Bell Mobility network (weak signal, airplane mode, signal loss mid-step, app killed mid-queue). This corresponds to the backend plan's device test item H-01.

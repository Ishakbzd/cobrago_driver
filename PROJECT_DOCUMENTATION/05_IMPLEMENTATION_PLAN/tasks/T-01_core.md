# T-01: core network, envelope, error mapping, Result, Clock, Money, redacting logger

| Property | Value |
| --- | --- |
| ID | T-01 |
| Version | 0.1 |
| Date | December 1, 2026 |
| Owner | Tech Lead |
| Status | DRAFT (plan for approval; implementation not started) |
| Mode | plan-task output. No application code written. |
| Sources | `01_ARCHITECTURE/ARCHITECTURE.md` sections 3, 6, 9, 13, 14, `03_API/ERROR_MAP.md`, `03_API/API_CONTRACT_MAP.md` (envelope only), `TDD_STRATEGY.md` sections 1–7, `TECH_STACK.md`, `AGENTS.md` |
| Depends on | T-00 (config, lints, gate) |
| Blocks | T-02 (token, auth interceptor), T-05 to T-12 (every data layer), T-06 (idempotency key handling) |

## 1. Preconditions

Same gate as T-00: every document used here is **DRAFT**, P-01 is unapproved, and the repository is not a git repository. No feature spec is needed: T-01 uses only the architecture, the stack, the TDD strategy and the error map, so no `DRV-Fxx` document blocks it.

**Protected-file notice.** `core/network` and `core/error` are protected modules (`AGENTS.md`): "the envelope parser, auth interceptor, idempotency interceptor" and "the `error_code` mapper". T-01 creates both. Approving this plan is the owner review of those modules. T-01 does not create the auth or idempotency interceptor bodies (T-02 and T-06); it only reserves their place in the interceptor chain, in the order `ARCHITECTURE.md` section 6 fixes.

## 2. Scope

In scope: `Result` and the domain failure set; the `error_code` mapper; the response envelope parser and the interceptor that applies it; the Dio factory with explicit timeouts and the fixed interceptor order; `Clock`; `Money`; the redacting logger and the redacting request logger.

Out of scope and left deliberately untouched: the auth interceptor body, the idempotency interceptor body, the token store, the outbox, DI registration (T-02, when there is a consumer), ARB/localization, theme, router, Iqaluit time **formatting** (needs `intl`/`timezone` and belongs with presentation, T-03+), any route model or data source, and any `meta` pagination consumer (T-12).

## 3. Stories and acceptance criteria

| ID | Acceptance criterion | Proven by |
| --- | --- | --- |
| T01-AC-1 | `Result<T>` is a sealed type with `Success(value)` and `Failure(failure)`; the failure set is exactly `ARCHITECTURE.md` section 9. Failures carry no message text and compare by value. | `result_test.dart`, `failure_test.dart` |
| T01-AC-2 | The mapper reproduces `ERROR_MAP.md` section 1 exactly: `error_code` first, HTTP status as the fallback, unknown code → the failure of its status class. | `error_mapper_test.dart` |
| T01-AC-3 | A JSON fixture exists for every `error_code` in `ERROR_MAP.md` and for the status-only cases. | `test/fixtures/api/errors/` |
| T01-AC-4 | One Dio instance comes from a factory: HTTPS origin plus `/api/v1/driver`, explicit connect/receive/send timeouts, interceptor order auth → idempotency → envelope → logging. A success envelope is unwrapped for the caller; an error envelope reaches the mapper with its `error_code`, `errors` and status. | `dio_factory_test.dart` |
| T01-AC-5 | Money is integer cents in a `Money` value object; no floating point exists in `core/money` (T-MONEY-01). | `money_test.dart` |
| T01-AC-6 | "Now" comes from an injected `Clock`; the system implementation returns UTC. A `FakeClock` test helper exists for later tasks. | `clock_test.dart` |
| T01-AC-7 | The logger redacts tokens, passwords and phone numbers, and the request logger never emits bodies, headers or query values (T-SEC-01, logs half). | `redactor_test.dart`, `logging_interceptor_test.dart` |
| T01-AC-8 | Gate green: format, analyze, tests. No dependency outside `TECH_STACK.md`. | Gate commands |
| T01-AC-9 | No feature, no route, no Bloc, no data source is created. | File listing |

T-SEC-01 is only half proven here: the "never written to non-secure storage" half needs the token store (T-02).

## 4. Naming resolution (needs owner confirmation with the plan)

`ARCHITECTURE.md` section 9 says `Result<T>` has cases `Success(value)` and `Failure(failure)`, and also calls the domain error types "failures" (`NetworkFailure`, …) without naming their base class. Using `Failure` for both is a Dart name clash.

Resolution used by this plan, which does not depart from the document because the base class is unnamed: the base class is **`AppFailure`**; the concrete types keep their documented names; the `Result` cases stay `Success<T>` and `Failure<T>` exactly as written. If the owner prefers another name, say so at approval and the plan is corrected before any code exists.

## 5. Tests to write first, in order

Each test is written before its code and run to see it fail for the right reason (missing file or member), then the minimum code, then refactor. Fixtures come before the model or mapper that reads them (`TDD_STRATEGY.md` section 4).

### Layer 1 — pure Dart

**`test/core/error/result_test.dart`**

1. `"Success carries its value"`
2. `"Failure carries the domain failure and exposes no value"`
3. `"Result cases compare by value"`

**`test/core/error/failure_test.dart`**

4. `"every failure type compares by value, including its field errors"`
5. `"ValidationFailure keeps the field map it was given"`
6. `"failures carry no user-facing text"` (source check over `lib/core/error/failure.dart` for a `message` member; the string stays out of the domain)

**`test/core/money/money_test.dart`**

7. `"Money holds integer cents and CAD by default"`
8. `"two Money values are equal when cents and currency are equal"`
9. `"Money values differ when the currency differs"`
10. `"core/money uses no floating point type"` (T-MONEY-01, source check)

**`test/core/time/clock_test.dart`**

11. `"the system clock returns a UTC instant"`
12. `"a fake clock returns the instant it was given and advances by the requested duration"`

**`test/core/error/error_mapper_test.dart`** (one test per `ERROR_MAP.md` row, each fed its fixture)

13. `"VALIDATION_ERROR maps to ValidationFailure and keeps the field errors"`
14. `"UNAUTHENTICATED maps to UnauthenticatedFailure"`
15. `"FORBIDDEN maps to ForbiddenFailure"` (the deactivated-account wording is presentation, Q-021)
16. `"NOT_FOUND maps to NotFoundFailure"`
17. `"INVALID_STATE maps to InvalidStateFailure"`
18. `"CONFLICT maps to ConflictFailure"` (the retry with the same key is T-06)
19. `"IDEMPOTENCY_MISMATCH maps to IdempotencyMismatchFailure"`
20. `"WAIT_NOT_ELAPSED maps to ValidationFailure with its field errors"`
21. `"a 429 without a code maps to RateLimitedFailure"`
22. `"a 5xx without a code maps to ServerFailure"`
23. `"no response maps to NetworkFailure"`
24. `"an unknown code falls back to the failure of its HTTP status"` (403, 404, 422, 429, 500)
25. `"VALIDATION_ERROR without an errors object maps to ValidationFailure with an empty field map"`
26. `"an unknown code on 409 maps to the documented failure"` — **blocked by O-1 below until the owner answers; the test name is filled in when it is answered.**

**`test/core/network/envelope_test.dart`**

27. `"a success envelope returns its data"`
28. `"a success envelope with null data returns null"`
29. `"a collection envelope keeps its meta"`
30. `"an error envelope becomes an ApiException with its code, status and field errors"`
31. `"an error envelope without an error_code becomes an ApiException with no code"`
32. `"a body that is not an object becomes an ApiException with no code"`
33. `"unknown envelope fields are ignored"`

**`test/core/logging/redactor_test.dart`**

34. `"a bearer token is replaced by the redaction marker"`
35. `"token and password map entries are redacted"`
36. `"an E.164 phone number is redacted"`
37. `"a log line below the configured level is not emitted"`

### Layer 2 — Dio and HTTP (stubbed adapter)

**`test/core/network/dio_factory_test.dart`**

38. `"the base URL is the configured HTTPS origin plus /api/v1/driver"`
39. `"the connect, receive and send timeouts are the documented values"`
40. `"the interceptor chain is auth, idempotency, envelope, logging, in that order"`
41. `"a success envelope is unwrapped before the caller sees it"`
42. `"an error envelope surfaces an ApiException carrying the code and the field errors"`
43. `"a transport failure with no response surfaces an ApiException with no status"`

**`test/core/error/dio_error_mapper_test.dart`**

44. `"a timeout maps to NetworkFailure"`
45. `"a 409 INVALID_STATE through the factory maps to InvalidStateFailure"`

**`test/core/network/logging_interceptor_test.dart`**

46. `"the request logger records method, path, status and duration only"`
47. `"no header, body or query value reaches the output"`
48. `"a token sent on a request never appears in the output"` (T-SEC-01, logs half)

### Test helpers and fixtures created with this task

- `test/helpers/fake_clock.dart` (frozen instant, `advance`)
- `test/helpers/capturing_log_output.dart` (a `LogOutput` that keeps lines)
- `test/fixtures/api/errors/`: `validation_error.json`, `unauthenticated.json`, `forbidden.json`, `not_found.json`, `invalid_state.json`, `conflict.json`, `idempotency_mismatch.json`, `wait_not_elapsed.json`, `too_many_requests.json`, `server_error.json`
- `test/fixtures/api/envelope/`: `success_object.json`, `success_null_data.json`, `collection_meta.json`, `not_an_object.json`

Fixtures carry the envelope shape of I-17 only (`success`, `message`, `data`, `meta`, `error_code`, `errors`). They deliberately contain **no route DTO**: every route is PARTIAL or PENDING_SHAPE (`API_CONTRACT_MAP.md`), so no route field may be invented. `wait_not_elapsed.json` is labelled in the fixture as the possible code from Q-014 and adds no new behaviour: the generic 422 fallback already produces `ValidationFailure`.

## 6. Design fixed by this plan (values need approval)

| Item | Value used | Source status |
| --- | --- | --- |
| Base URL | `AppConfig` origin + `/api/v1/driver` | `ARCHITECTURE.md` section 6 |
| Connect timeout | 10 seconds | Proposed here (`ARCHITECTURE.md`: "values proposed at T-01") |
| Receive timeout | 20 seconds | Proposed here |
| Send timeout | 20 seconds | Proposed here |
| Interceptor order | auth → idempotency → envelope → logging | `ARCHITECTURE.md` section 6 (fixed); bodies of auth/idempotency land in T-02/T-06 |
| Factory slots | the factory takes an optional auth interceptor and an optional idempotency interceptor and always inserts them ahead of envelope and logging | Derived from the fixed order |
| Redaction | `Bearer …`, `Authorization` values, `token`, `password`, `secret` keys, E.164 phone numbers → `[REDACTED]`; request logging = method, path, status, duration, attempt only | `ARCHITECTURE.md` section 14, `AGENTS.md` logging rule |
| Envelope→caller contract | `onResponse` replaces the body with `data`; an error envelope rejects with a DioException whose `error` is the `ApiException` | Derived from I-17 and `ERROR_MAP.md` |
| Money | `Money({required int cents, String currency = 'CAD'})`, const, value equality, no formatting, no validation of amount (the server decides; tips and amounts are route rules) | `ARCHITECTURE.md` section 6, section 13 |
| Clock | `abstract Clock { DateTime now(); }` + `SystemClock` returning `DateTime.now().toUtc()`; no `clock` package added | `ARCHITECTURE.md` section 6, `TDD_STRATEGY.md` section 5 |

## 7. Files

Create:

```text
lib/core/error/result.dart
lib/core/error/failure.dart
lib/core/error/error_mapper.dart
lib/core/error/dio_error_mapper.dart
lib/core/money/money.dart
lib/core/time/clock.dart
lib/core/logging/redactor.dart
lib/core/logging/app_logger.dart
lib/core/network/api_exception.dart
lib/core/network/envelope.dart
lib/core/network/envelope_interceptor.dart
lib/core/network/logging_interceptor.dart
lib/core/network/dio_factory.dart
test/core/error/result_test.dart
test/core/error/failure_test.dart
test/core/error/error_mapper_test.dart
test/core/error/dio_error_mapper_test.dart
test/core/money/money_test.dart
test/core/time/clock_test.dart
test/core/logging/redactor_test.dart
test/core/network/envelope_test.dart
test/core/network/dio_factory_test.dart
test/core/network/logging_interceptor_test.dart
test/helpers/fake_clock.dart
test/helpers/capturing_log_output.dart
test/fixtures/api/errors/*.json
test/fixtures/api/envelope/*.json
```

Change:

- `pubspec.yaml` **(protected)**: add `dio`, `logger`, `equatable`; dev `http_mock_adapter`. Nothing else. `pubspec.lock` follows.
- `analysis_options.yaml`: only if a lint must be relaxed for generated-level noise; no rule is disabled to make a test pass.

Protected files that must not change: `AGENTS.md`, `.agents/skills/**`, `lib/core/sync/**`, `lib/core/storage/**`, `lib/core/network/auth_interceptor.dart` and `idempotency_interceptor.dart` (they do not exist yet; created by T-02/T-06), `pubspec.yaml` beyond the four packages above, all APPROVED documents, `DECISIONS.md`.

`lib/core/network` and `lib/core/error` are created here; that is the protected-file change this plan asks the owner to approve.

## 8. Commands that prove done

```powershell
dart format --set-exit-if-changed .
flutter analyze
flutter test --coverage
flutter test test/core
```

Expected: format clean; analyze "No issues found!"; all tests green; `coverage/lcov.info` written. The coverage floor is not enforced yet (T-00 open question O-4).

## 9. API contract impact

No route is implemented. The envelope and error shape follow I-17 and `ERROR_MAP.md` only. No request or response DTO, no field name and no enum value is introduced, so no PENDING_SHAPE route is touched. `API_CONTRACT_MAP.md` needs no change (the envelope is not a route row).

## 10. Risks

1. **Protected module.** A mistake here is felt by every later task. Mitigation: pure mapping functions with a fixture per code, and the factory tested against a stubbed adapter before any repository exists.
2. `http_mock_adapter` matches on the request path; if it does not see the `baseUrl` prefix the test asserts `Dio.options.baseUrl` directly instead. Either way the prefix is proven, not assumed.
3. The Dio interceptor error contract (an `ApiException` inside a `DioException`) is easy to get wrong; the mapper is the single place that unwraps it, and test 45 exercises the full path once.
4. A 409 without a known code is genuinely ambiguous in `ERROR_MAP.md` (O-1). Test 26 stays unwritten until the owner answers; nothing else in the task depends on it.
5. Redaction by pattern cannot prove that an address is never logged. Mitigation: the request logger does not log bodies at all, which is stronger than pattern matching; field-error values are logged as keys only.
6. Adding `timezone`/`intl` now would be unrequested; Iqaluit display formatting is deferred to the task that first shows a timestamp, with no dependency added here.
7. `Money` deliberately accepts any integer, including a negative one. Business rules (amount ≥ 1, tip ≥ 0) live on the routes; putting them in the value object would duplicate the contract.

## 11. Open questions that block parts of this task

| ID | Question | Blocks | Proposal (not chosen) |
| --- | --- | --- | --- |
| O-1 | `ERROR_MAP.md` says an unknown `error_code` maps to "the failure of its HTTP status class", but 409 has two documented failures (`INVALID_STATE`, `CONFLICT`). Which one applies to an unknown code on 409? | Test 26 only | `ConflictFailure`: retrying is safe, whereas `InvalidStateFailure` makes the app infer the job moved. |
| O-2 | Are the timeout values (10 / 20 / 20 seconds) approved? `ARCHITECTURE.md` says T-01 proposes them. | Values, not structure | The values above. |
| O-3 | Is the `AppFailure` base-class name acceptable (section 4)? | Every file in `core/error` | `AppFailure`, as written. |
| O-4 | Do the documents get APPROVED before this plan is implemented? All are DRAFT and P-01 is unapproved. | The whole task | None. |

# Driver app: error map

| Property | Value |
| --- | --- |
| ID | DRV-ERR |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Related | `API_CONTRACT_MAP.md`, `../01_ARCHITECTURE/ARCHITECTURE.md` section 9, `../01_ARCHITECTURE/OFFLINE_AND_SYNC.md` section 7 |

The app reads `error_code` first, then the HTTP status as a fallback, and never shows the backend `message`. An unknown `error_code` is not an error in the app: it maps to the failure of its HTTP status class.

## 1. Mapping

| `error_code` | HTTP | Failure | Driver sees (localization key, meaning) | Behavior |
| --- | --- | --- | --- | --- |
| `VALIDATION_ERROR` | 422 | `ValidationFailure` | `error.validation`: "Check the highlighted fields." Field errors come from `errors` and are shown by field | Stay on the form |
| `UNAUTHENTICATED` | 401 | `UnauthenticatedFailure` | `error.session_expired`: "Please sign in again." | Clear session, keep outbox, go to sign-in |
| `FORBIDDEN` | 403 | `ForbiddenFailure` | `error.forbidden` or, for a deactivated account, `error.account_deactivated` | See Q-021; pause the outbox |
| `NOT_FOUND` | 404 | `NotFoundFailure` | `error.not_found`: "This job is no longer available to you." | Refresh the active job |
| `INVALID_STATE` | 409 | `InvalidStateFailure` | `error.invalid_state`: "The job has changed. Showing the latest." | Refresh the active job |
| `CONFLICT` | 409 | `ConflictFailure` | `error.conflict` | The same request is still running: wait and retry with the same key (I-22) |
| `IDEMPOTENCY_MISMATCH` | 422 | `IdempotencyMismatchFailure` | `error.unexpected` | Log as an app defect |
| `WAIT_NOT_ELAPSED` (possible, Q-014) | 422 | `ValidationFailure` | `error.wait_not_elapsed`: "Wait until the 5 minutes are over." | Keep the countdown |
| (none) | 429 | `RateLimitedFailure` | `error.try_again_soon` | Back off |
| (none) | 5xx | `ServerFailure` | `error.server` | Retry later |
| (none, no response) | n/a | `NetworkFailure` | `error.offline` | Queue if the action is queueable |
| anything else | any | `UnknownFailure` | `error.unexpected` | Log |

Codes in the backend base set that a driver should not meet (`PAYMENT_DECLINED`, coupon codes, `REFUND_AMOUNT_EXCEEDS`, `DRIVER_UNAVAILABLE`) fall to `UnknownFailure` by status.

## 2. Expected errors per route (from the approved specs)

| Route | Expected codes |
| --- | --- |
| `PATCH /availability` | 403 inactive driver, 404 no driver profile, 409 same availability (no change), 409 CONFLICT while the same key is still being processed (I-22) |
| Ride `advance` | 403 not your ride, 404, 409 illegal step, 422 invalid status |
| Ride `complete` | 403, 404, 409, 422 |
| `offline-payment` | 403 not your ride, 404, 409, 422 (for example, Eats, or invalid amount) |
| Delivery `advance` | 403 not your delivery, 404, 409 illegal step |
| Delivery `complete` | 403, 404, 409 not in `on_the_way_to_customer`, 422 invalid outcome |
| Delivery `unreachable` | 403, 404, 409 wrong state, 422 wait not elapsed or invalid photo |
| `POST /sos` | 403 not your ride, 404, 422 |
| `POST /reports` | 404 foreign context, 422 |
| `POST /devices` | 401, 422 |
| `DELETE /devices/{token}` | 401, 404 |

## 3. Localization keys

Every key above exists in the ARB file with an English value. The set is fixed by this table; adding a key needs a line here first.

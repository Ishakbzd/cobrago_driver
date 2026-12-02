# Push device registration: feature specification

| Property | Value |
| --- | --- |
| ID | DRV-F10 |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Folder | `lib/features/push_devices/` |
| Related | `../01_ARCHITECTURE/ARCHITECTURE.md`, `../03_API/API_CONTRACT_MAP.md`, `../04_STATE_MACHINES/STATE_MACHINES.md`, `../../DECISIONS.md` |

Anything not supported by an approved source is an OPEN QUESTION. Nothing here invents a business rule.

## 1. Purpose and stories covered
Cross-cutting. The tablet registers its FCM token so the backend can push to it (ADR-020). The only driver push defined is `driver_job_assigned` (I-24).

## 2. Actors and rules
Driver, signed in. Platform values: `ios` or `android`. FCM runs on fake credentials in the backend until the real provider phase (D-150).

## 3. Screens and flow
No dedicated screen. A settings row shows whether notifications are allowed. The permission is requested at a sensible moment after sign-in (not on first launch before sign-in).

## 4. Routes used
Rows 19 and 20 (APPROVED_SHAPE).

## 5. Domain
Contract `DeviceRepository`; use cases `RegisterDevice`, `RevokeDevice`; port `PushTokenProvider`.

## 6. Presentation
`PushBloc` (or a plain service) listens to token refresh and to the sign-in and sign-out signals. An incoming `driver_job_assigned` push triggers an immediate refresh of the active job (the job shown always comes from the server).

## 7. Offline behavior
Registration retries when the connection returns. Revocation on sign-out is best effort.

## 8. Errors
422 and 404 are logged, not shown.

## 9. Tests
Use cases; request body; token refresh triggers a new registration once; sign-out triggers revocation; failure does not block sign-out.

## 10. Acceptance criteria
- Given a signed-in driver with a token, when the app starts, then the token is registered once.
- Given sign-out, when the driver confirms, then revocation is attempted and sign-out completes even if it fails.

## 11. Open questions
None.

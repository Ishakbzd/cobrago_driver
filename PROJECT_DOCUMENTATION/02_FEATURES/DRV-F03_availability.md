# Availability: feature specification

| Property | Value |
| --- | --- |
| ID | DRV-F03 |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Folder | `lib/features/availability/` |
| Related | `../01_ARCHITECTURE/ARCHITECTURE.md`, `../03_API/API_CONTRACT_MAP.md`, `../04_STATE_MACHINES/STATE_MACHINES.md`, `../../DECISIONS.md` |

Anything not supported by an approved source is an OPEN QUESTION. Nothing here invents a business rule.

## 1. Purpose and stories covered
Story D-2. The driver goes online or offline; the dispatcher sees it in the admin panel.

## 2. Actors and rules
Driver sets availability; admins set account status; work status is derived and never sent (BR-054, I-03). Dispatch assigns only to activated, online, free drivers (BR-021). The change is logged on the server; no audit entry for self-service.

## 3. Screens and flow
A large toggle on the home screen with the current state and when it last changed. While a request is in flight the toggle is disabled and shows progress. No optimistic switching: the toggle follows the server answer.

## 4. Routes used
Row 6 (`PATCH`) and row 7 (`GET`), both APPROVED_SHAPE (section 4.2 of the API contract map). The `PATCH` needs an Idempotency-Key (component spec).

## 5. Domain
Entity `Availability` (online, offline, changedAt); contract `AvailabilityRepository`; use cases `GetAvailability`, `SetAvailability`.

## 6. Presentation
`AvailabilityBloc`: `AvailabilityRequested`, `AvailabilityToggled`; droppable toggle handler; states loading, loaded, changing, failure.

## 7. Offline behavior
Not queued (P-04). Offline, the toggle is disabled with an explanation. The last known value is shown from the cache. While a job is active the app blocks switching to offline and explains why (Q-026 answer).

## 8. Errors
403 inactive driver: deactivated screen. 409 same state: refresh and show the current value silently. Others standard.

## 9. Tests
Use cases; `Availability` entity; Bloc ignores a second toggle while one is in flight; refuses when offline; handles 409 by refreshing; widget disabled states.

## 10. Acceptance criteria
- Given an activated driver who is offline, when they toggle online and the server accepts, then the screen shows online.
- Given no connection, when the driver looks at the toggle, then it is disabled and says why.
- Given the server already holds the requested value, when the driver toggles, then the screen shows the current value without an error.

## 11. Open questions
None. Q-006 and Q-026 were answered on December 4, 2026 (`DECISIONS.md` section 4e).

# SOS: feature specification

| Property | Value |
| --- | --- |
| ID | DRV-F08 |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Folder | `lib/features/sos/` |
| Related | `../01_ARCHITECTURE/ARCHITECTURE.md`, `../03_API/API_CONTRACT_MAP.md`, `../04_STATE_MACHINES/STATE_MACHINES.md`, `../../DECISIONS.md` |

Anything not supported by an approved source is an OPEN QUESTION. Nothing here invents a business rule.

## 1. Purpose and stories covered
Story D-7, SOS part. The driver alerts the dispatcher, who sees it with sound and details until it is handled (BR-059).

## 2. Actors and rules
Driver, on their own ride. Raising the same open alert again is idempotent (D-150). Dispatch sees the alert on the admin panel's polling feed; the driver gets no "handled" signal (no driver route returns it). The server keeps SOS coordinates for 90 days (D-043). Location is read once, at this moment (I-11, P-03). SOS during a delivery is OPEN (Q-009).

## 3. Screens and flow
A clearly separate SOS button, always visible on the ride screen, designed to avoid accidental presses (proposal: press and hold for two seconds). The flow: locating, sending, raised. If the location is denied or unavailable the alert is sent without coordinates. The raised screen offers the emergency-services and dispatch call shortcuts (DRV-F11).

## 4. Routes used
Row 16 (PARTIAL, Q-025). Body: `ride_id`, optional `latitude` and `longitude` as strings.

## 5. Domain
Entity `SosAlert` (rideId, optional position, raised state). Contract `SosRepository`; port `LocationProvider` in the domain (implemented in data). Use case `RaiseSos`.

## 6. Presentation
`SosBloc`: `SosPressed`, `SosLocationResolved`, `SosRetryRequested`; states idle, locating, sending, raised, failed.

## 7. Offline behavior
Not queued (P-07). With no connection the screen says so plainly, keeps retrying while it stays open, and offers the dispatch call shortcut and the emergency shortcut, which use the phone network.

## 8. Errors
403 or 404: the ride is no longer the driver's; show the standard notice and the call shortcuts. 422 standard.

## 9. Tests
Press-and-hold logic with `fakeAsync`; use case with a fake location provider (granted, denied, timeout); request body with and without coordinates; retry while the screen is open; Bloc raised state; no background location call anywhere (T-SEC rule: asserted by a test on the provider usage).

## 10. Acceptance criteria
- Given a ride in progress, when the driver holds the SOS button, then an alert is sent with the last position and the screen shows it was raised.
- Given location permission denied, when the driver raises SOS, then the alert is sent without coordinates.
- Given no connection, when the driver raises SOS, then the screen says it was not sent and shows the call shortcuts.

## 11. Open questions
Q-009, Q-025, P-07.

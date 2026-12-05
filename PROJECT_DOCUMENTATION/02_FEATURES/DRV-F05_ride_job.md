# Ride job: feature specification

| Property | Value |
| --- | --- |
| ID | DRV-F05 |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Folder | `lib/features/ride_job/` |
| Related | `../01_ARCHITECTURE/ARCHITECTURE.md`, `../03_API/API_CONTRACT_MAP.md`, `../04_STATE_MACHINES/STATE_MACHINES.md`, `../../DECISIONS.md` |

Anything not supported by an approved source is an OPEN QUESTION. Nothing here invents a business rule.

## 1. Purpose and stories covered
Story D-4 (ride job: pickup page, steps, elder fare, completion) and D-4's payment part, which is in DRV-F07.

## 2. Actors and rules
Driver, on the ride assigned to them. Steps in order (BR-024, I-05). Elder fare 9.49 CAD confirmed by the driver (BR-027). Extra stops are waypoints, not steps (BR-028, D-039). Completion captures online fares on the server (BR-069); terminal and cash rides settle through the payment record (BR-070). Cancel is never a driver step.

## 3. Screens and flow
1. **Pickup page:** pickup address (building number first), details, instructions, passenger note, phone of the person riding, payment method, fare. Primary button: the single legal next step.
2. **On the way to pickup, arrived at pickup, on the way to drop-off:** same page, the button changes. At arrival the page offers "Confirm elder fare" for an unconfirmed elder fare (Q-007 answer).
3. **Drop-off page:** address and instructions; primary button "Complete ride".
4. **Completion:** shows the fare and, for terminal or cash, the recorded payment (DRV-F07). Tip entry: the completion call records the tip (I-29), so the driver enters it (Q-011 answer), with presets 500, 1000, 1500 cents and a custom amount.
5. **Summary:** the completed ride, then back to the no-job screen.
The screen offers only the next legal step; no button for any other step exists (T-RULE-02).

## 4. Routes used
Rows 9, 10 and 11, all APPROVED_SHAPE (section 4.3 of the API contract map). A call to `/advance` with `completed` is not used (Q-024 answer); completion uses `/complete`.

## 5. Domain
Entities: `Ride`, `RideStatus`, `RideStep`, `FareKind` (regular, elder), `Tip` (non-negative cents). Pure function `nextLegalStep(RideStatus)`. Contract `RideRepository`. Use cases `AdvanceRide`, `CompleteRide`, `ConfirmElderFare`.

## 6. Presentation
`RideJobBloc`: `RideStepRequested`, `ElderFareConfirmed`, `RideCompleteRequested(tip)`; droppable handlers; states for each confirmed status, in-flight, pending-sync overlay, failure.

## 7. Offline behavior
All three actions are queueable. The screen shows the overlay state with a "waiting to sync" mark and offers the next legal step from the overlay.

## 8. Errors
409 refreshes the job and shows "The job has changed"; 403 or 404 shows "no longer assigned to you" through the active-job logic; 422 on a tip shows a field error.

## 9. Tests
`nextLegalStep` for every status; use cases; models; repository enqueue on network failure and Idempotency-Key reuse (T-IDEM-01); Bloc double tap (T-IDEM-02); widget shows exactly one primary step button per status (T-RULE-02); tip validation.

## 10. Acceptance criteria
- Given an assigned ride, when the driver taps "On the way to pickup", then the status becomes `on_the_way_to_pickup` and the next button is "Arrived at pickup".
- Given a ride at `on_the_way_to_dropoff`, when the driver completes it, then the ride shows completed and the job screen clears.
- Given no connection, when the driver taps a step, then the step shows as waiting to sync and survives an app restart.
- Given a ride, when the screen is open, then no decline, cancel or accept control exists.

## 11. Open questions
None. Q-004, Q-007, Q-011, Q-022 and Q-024 were answered on December 4, 2026 (`DECISIONS.md` section 4e).

# Delivery job: feature specification

| Property | Value |
| --- | --- |
| ID | DRV-F06 |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Folder | `lib/features/delivery_job/` |
| Related | `../01_ARCHITECTURE/ARCHITECTURE.md`, `../03_API/API_CONTRACT_MAP.md`, `../04_STATE_MACHINES/STATE_MACHINES.md`, `../../DECISIONS.md` |

Anything not supported by an approved source is an OPEN QUESTION. Nothing here invents a business rule.

## 1. Purpose and stories covered
Stories D-5 (delivery job) and D-6 (unreachable customer).

## 2. Actors and rules
Driver, on the delivery assigned to them. Steps in order (BR-036, I-06). Capture happened at restaurant acceptance, so the driver handles no money for Eats (BR-038, D-041). Unreachable customer: wait 5 minutes, call dispatch, leave the food with a proof photo, then deliver with `left_in_safe_place` (BR-037, I-07). The proof photo is private on the server (BR-098).

## 3. Screens and flow
1. **Restaurant pickup page:** restaurant name, address, phone, order reference. Buttons: "On the way to restaurant", then "Order picked up".
2. **Delivery page:** customer name, building number, instructions, phone. Buttons: "On the way to customer", then "Delivered".
3. **Delivered:** outcome "handed to customer" by default; optional tip as in DRV-F05 (I-29; Q-011 answer: the driver enters it).
4. **Unreachable:** from the delivery page when the customer does not answer. A 5-minute countdown (display aid only, Q-014), a "Call dispatch" shortcut, then "Take proof photo". After the photo is stored and queued or sent, "Deliver, left in safe place".
Only the next legal step is offered (T-RULE-02).

## 4. Routes used
Rows 13 and 14 are APPROVED_SHAPE (section 4.3 of the API contract map). Row 15 (`unreachable`) is still PENDING_SHAPE (Q-005), so its request, response and data layer wait for T-10; its domain, use case and Bloc are built against a fake repository.

## 5. Domain
Entities: `Delivery`, `DeliveryStatus`, `DeliveryOutcome`, `ProofPhoto` (local file reference, no bytes in domain), `Countdown` (pure, uses the injected `Clock`). Pure function `nextLegalStep(DeliveryStatus)`. Contract `DeliveryRepository`. Use cases `AdvanceDelivery`, `CompleteDelivery`, `ReportUnreachableCustomer`.

## 6. Presentation
`DeliveryJobBloc`: `DeliveryStepRequested`, `DeliveryCompleteRequested(outcome, tip)`, `UnreachablePhotoCaptured(file)`, `CountdownTicked`; states per status, countdown, photo pending, in-flight, overlay, failure.

## 7. Offline behavior
All three actions are queueable. The photo is copied to the app-private directory first and referenced by the outbox row (`OFFLINE_AND_SYNC.md` section 10). The countdown continues offline using the device clock as a display aid; the server rule is authoritative and can refuse (Q-014). Queued actions carry no client time (Q-023 answer).

## 8. Errors
409 refreshes; 422 for the wait or an invalid photo shows the localized message and keeps the countdown or lets the driver retake the photo; 403 or 404 show "no longer assigned".

## 9. Tests
`nextLegalStep`; `Countdown` with `fakeAsync`; use cases; repository advance and complete (models for rows 13 and 14 are approved); multipart request and key reuse wait for T-10; Bloc: photo flow, double tap, offline overlay; widget: the delivered button is disabled until the unreachable path is complete when that path is chosen; photo file removed after confirmed upload.

## 10. Acceptance criteria
- Given an assigned delivery, when the driver advances through the three steps, then each shows its status in order and the last button is "Delivered".
- Given the customer cannot be reached, when 5 minutes have passed and the driver sends a proof photo, then "Deliver, left in safe place" becomes available.
- Given no connection at the delivery page, when the driver takes the photo, then it is saved locally and sent when the connection returns.
- Given a delivery, when the screen is open, then no cash or payment control exists.

## 11. Open questions
Q-005 (the `unreachable` shape only), Q-014 and Q-015 remain for T-10. Q-011, Q-022 and Q-023 were answered on December 4, 2026 (`DECISIONS.md` section 4e).

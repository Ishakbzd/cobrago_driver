# Record terminal or cash payment: feature specification

| Property | Value |
| --- | --- |
| ID | DRV-F07 |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Folder | `lib/features/offline_payment/` |
| Related | `../01_ARCHITECTURE/ARCHITECTURE.md`, `../03_API/API_CONTRACT_MAP.md`, `../04_STATE_MACHINES/STATE_MACHINES.md`, `../../DECISIONS.md` |

Anything not supported by an approved source is an OPEN QUESTION. Nothing here invents a business rule.

## 1. Purpose and stories covered
Story D-4, the part "I record payment (terminal or cash)".

## 2. Actors and rules
Driver, for their own ride only (BR-038, BR-070, D-150). Nothing is processed in the app. The driver records the method and the amount; the amount is the fare, 9.99 CAD or the elder 9.49 CAD (I-08). Cash is handed over weekly and checked against these records (BR-082), so accuracy matters.

## 3. Screens and flow
From the ride job screen: "Record payment". Choose "Terminal" or "Cash". The amount is prefilled from the job fare (Q-020). A confirmation shows method and amount in large text before sending. After sending, the ride screen shows the recorded method and amount. The option does not exist on a delivery (T-RULE-03). It does not appear when the ride is paid online.

## 4. Routes used
Row 12 (PARTIAL). Body: `method` (`terminal` or `cash`), `amount_cents` (1 or more).

## 5. Domain
Entities: `PaymentMethodOffline` (terminal, cash), `OfflinePaymentRecord` (method, `Money`). Contract `OfflinePaymentRepository`. Use case `RecordOfflinePayment`. Validation: amount greater than zero.

## 6. Presentation
`OfflinePaymentBloc`: `MethodSelected`, `AmountChanged`, `RecordConfirmed`; states idle, confirming, sending, recorded, failure.

## 7. Offline behavior
Queueable. The amount is frozen when confirmed. The ride screen shows "recorded, waiting to sync" until the server confirms.

## 8. Errors
409 or 422 show a localized message ("This payment cannot be recorded for this ride"); a second record follows Q-027.

## 9. Tests
Use case rejects zero and negative; the option is absent for deliveries and online rides (T-RULE-03); request body (method and cents); queue on network failure with a fixed payload (T-IDEM-01); confirmation step cannot be skipped; money formatting.

## 10. Acceptance criteria
- Given a cash ride, when the driver confirms 999 cents as cash, then a record is sent once and the ride shows it.
- Given a delivery job, when the screen is open, then no payment recording is offered.
- Given no connection, when the driver confirms, then the record is queued and survives a restart.

## 11. Open questions
Q-020, Q-027.

# Contact shortcuts: feature specification

| Property | Value |
| --- | --- |
| ID | DRV-F11 |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Folder | `lib/features/contact_shortcuts/` |
| Related | `../01_ARCHITECTURE/ARCHITECTURE.md`, `../03_API/API_CONTRACT_MAP.md`, `../04_STATE_MACHINES/STATE_MACHINES.md`, `../../DECISIONS.md` |

Anything not supported by an approved source is an OPEN QUESTION. Nothing here invents a business rule.

## 1. Purpose and stories covered
Story D-7, contact part: call the customer, call or text dispatch, and an emergency-services shortcut.

## 2. Actors and rules
Driver. Dispatch by radio is the primary channel; these shortcuts are a convenience. The app stores no phone numbers beyond what the job carries.

## 3. Screens and flow
A row of large buttons on the job screens: "Call customer" (number from the job), "Call dispatch", "Text dispatch", and "Emergency" (separate, with a confirmation). A button is shown only when its number is known. The unreachable flow highlights "Call dispatch" (DRV-F06).

## 4. Routes used
None. The customer number comes from the approved job DTO (`API_CONTRACT_MAP.md` section 4.3). The dispatch and emergency numbers come from a source to be decided (Q-010).

## 5. Domain
Entity `PhoneNumber` (E.164 value object). Port `Dialer` (call, text). Use case `OpenDialer`.

## 6. Presentation
A small stateless widget set; no Bloc beyond the job's.

## 7. Offline behavior
Works without data if the SIM supports voice or SMS (Q-010).

## 8. Errors
If the device cannot place a call or text, show a localized message and the number as text.

## 9. Tests
`PhoneNumber` validation; the use case calls the dialer port with the right scheme; buttons hidden when the number is missing; emergency requires confirmation.

## 10. Acceptance criteria
- Given a job with a customer number, when the driver taps "Call customer", then the phone dialer opens with that number.
- Given no dispatch number configured, when the job screen is open, then no dispatch buttons appear.

## 11. Open questions
Q-010.

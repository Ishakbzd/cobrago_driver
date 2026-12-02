# Driver app: API contract map

| Property | Value |
| --- | --- |
| ID | DRV-API |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Related | `ERROR_MAP.md`, `../../DECISIONS.md`, `../00_PROJECT_DEFINITION/SOURCES.md` |

Base URL: `/api/v1/driver`. Authentication: bearer token with the `driver` ability, on every route except `POST /auth/login`. Response envelope and error envelope: inherited decision I-17.

## 1. Shape status

| Status | Meaning | What the app may implement |
| --- | --- | --- |
| APPROVED_SHAPE | Request and response are defined in the approved OpenAPI | Everything: model, data source, repository |
| PARTIAL | The request is defined; the response `data` is an unspecified object, or the response reuses a wrong schema | Request side and use case; the response model waits for the owner (Q-004) |
| PENDING_SHAPE | The route exists in code but has no approved request or response shape | Domain, use case and Bloc against a fake repository only; no data source, no model |

There are 20 routes: 6 APPROVED_SHAPE, 9 PARTIAL, 5 PENDING_SHAPE (listed after the table in section 2). D-128, D-129 and D-150 say several of these paths were approved into `driver.yaml`, but the file received does not show them (`DECISIONS.md` finding F-1).

## 2. Routes

| # | Method and path | Feature | Use case (proposed) | Request | Response | Key | Queued offline | Status |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `POST /auth/login` | F01 | `SignIn` | `identifier` (email or E.164 phone), `password`, `device_name` (optional, max 100) | `token`, `account` (schema reuses the customer account: Q-012) | n/a | No | PARTIAL |
| 2 | `GET /auth/sessions` | F01 | `ListSessions` | none | Array of sessions: `id`, `name`, `abilities`, `created_at`, `last_used_at` (abilities enum lists only `customer`: Q-012) | n/a | No | PARTIAL |
| 3 | `DELETE /auth/sessions` | F01 | `SignOutEverywhere` | none | Success envelope | n/a | No | APPROVED_SHAPE |
| 4 | `DELETE /auth/sessions/current` | F01 | `SignOut` | none | Success envelope | n/a | No | APPROVED_SHAPE |
| 5 | `GET /profile` | F02 | `GetProfile` | none | `data` object, unspecified (includes car fields per the route description) | n/a | Cached read | PARTIAL |
| 6 | `PATCH /availability` | F03 | `SetAvailability` | PENDING (the spec's input: online or offline) | PENDING | Yes (spec requires it) | No (P-04) | PENDING_SHAPE |
| 7 | `GET /availability` | F03 | `GetAvailability` | none | `data` object, unspecified | n/a | Cached read | PARTIAL |
| 8 | `GET /active-job` | F04 | `GetActiveJob` | none | One job (ride or delivery) or `data: null`; contents unspecified | n/a | Cached read | PARTIAL |
| 9 | `POST /rides/{ride}/advance` | F05 | `AdvanceRide` | `status`: `on_the_way_to_pickup`, `arrived_at_pickup`, `on_the_way_to_dropoff` (and `completed`, Q-024) | Refreshed ride, unspecified | Sent (P-06) | Yes | PARTIAL |
| 10 | `POST /rides/{ride}/complete` | F05 | `CompleteRide` | `tip_cents` (integer, optional, 0 or more, default 0) | Completed ride, unspecified | Sent (P-06) | Yes | PARTIAL |
| 11 | `POST /rides/{ride}/confirm-elder-fare` | F05 | `ConfirmElderFare` | PENDING | PENDING | PENDING | Yes | PENDING_SHAPE |
| 12 | `POST /rides/{ride}/offline-payment` | F07 | `RecordOfflinePayment` | `method`: `terminal` or `cash`; `amount_cents` (integer, 1 or more) | Recorded transaction, unspecified | Sent | Yes | PARTIAL |
| 13 | `POST /deliveries/{delivery}/advance` | F06 | `AdvanceDelivery` | PENDING (target status; transitions in section 3) | PENDING | Yes (spec) | Yes | PENDING_SHAPE |
| 14 | `POST /deliveries/{delivery}/complete` | F06 | `CompleteDelivery` | PENDING (outcome `handed_to_customer` or `left_in_safe_place`, optional tip in cents) | PENDING | Yes (spec) | Yes | PENDING_SHAPE |
| 15 | `POST /deliveries/{delivery}/unreachable` | F06 | `ReportUnreachableCustomer` | PENDING (proof photo upload) | PENDING | Yes (spec) | Yes | PENDING_SHAPE |
| 16 | `POST /sos` | F08 | `RaiseSos` | `ride_id` (required), `latitude`, `longitude` (optional strings; Q-025) | 201, alert with status open, unspecified | Re-raising is idempotent | No (P-07) | PARTIAL |
| 17 | `GET /reports` | F09 | `ListMyReports` | `page`, `per_page` | Paginated array of reports, `meta` | n/a | Cached read | APPROVED_SHAPE |
| 18 | `POST /reports` | F09 | `ReportCustomer` | `customer_id`, `context_type` (`ride` or `delivery`), `context_id`, `reason` (1 to 100 chars), `description` (optional) | 201, report: `id`, `customer_id`, `context_type`, `context_id`, `reason`, `description`, `status` (`open` or `reviewed`) | Sent | Yes | APPROVED_SHAPE |
| 19 | `POST /devices` | F10 | `RegisterDevice` | `platform` (`ios` or `android`), `token` | 201, success envelope | n/a | Own retry | APPROVED_SHAPE |
| 20 | `DELETE /devices/{token}` | F10 | `RevokeDevice` | path `token` | Success envelope | n/a | Own retry | APPROVED_SHAPE |

Counts: APPROVED_SHAPE 6 (rows 3, 4, 17, 18, 19, 20), PARTIAL 9 (rows 1, 2, 5, 7, 8, 9, 10, 12, 16), PENDING_SHAPE 5 (rows 6, 11, 13, 14, 15).

## 3. State transitions the server enforces

| Job | Allowed steps (the app offers only the next one) |
| --- | --- |
| Ride | `assigned` to `on_the_way_to_pickup` to `arrived_at_pickup` to `on_the_way_to_dropoff` to `completed` (via `/complete`). Cancel is never a driver step. |
| Delivery | `assigned` to `on_the_way_to_restaurant` to `picked_up` to `on_the_way_to_customer` to `delivered` (via `/complete`). |

Full diagrams: `../04_STATE_MACHINES/STATE_MACHINES.md`.

## 4. Fields the screens need from PARTIAL and PENDING responses

The owner approves one DTO per route (Q-004, Q-005). The screens need at least:

| Job screen | Needed |
| --- | --- |
| Any job | Job type, id, current status, driver snapshot (name, car make, colour, plate: BR-013) |
| Ride | Pickup building number, details, instructions, optional coordinates; drop-off the same; extra stops in order, if the DTO carries them (D-039); passenger note; contact phone for the person riding; payment method (online, terminal, cash); fare (regular or elder) with tax; whether elder fare is already confirmed; scheduled time if any |
| Delivery | Restaurant name, address and phone; customer name, building number, instructions, phone; order reference and item count; the time the driver entered `on_the_way_to_customer` (for the 5-minute display, Q-014); outcome and tip once delivered |
| Profile | Name, phone or email, licence number display (read-only), car make, model, colour, plate, account status |
| Availability | Current value and when it changed |

This table is a request to the owner, not a contract.

## 5. Rules for adding or changing a route entry

A route entry changes only through an approved decision. When a shape is approved, update this file first (status, request, response), add the fixture, then follow the TDD order.

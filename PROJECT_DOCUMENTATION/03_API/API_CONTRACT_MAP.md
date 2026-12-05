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

There are 20 routes: 16 APPROVED_SHAPE, 3 PARTIAL, 1 PENDING_SHAPE (listed after the table in section 2). The driver DTOs for profile, availability, the active job and the ride and delivery steps were approved by the owner on December 4, 2026 (section 4). D-128, D-129 and D-150 say several of these paths were approved into `driver.yaml`, but the file received does not show them (`DECISIONS.md` finding F-1).

## 2. Routes

| # | Method and path | Feature | Use case (proposed) | Request | Response | Key | Queued offline | Status |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `POST /auth/login` | F01 | `SignIn` | `identifier` (email or E.164 phone), `password`, `device_name` (optional, max 100) | `token`, `account` (driver shape, section 4.4) | n/a | No | APPROVED_SHAPE |
| 2 | `GET /auth/sessions` | F01 | `ListSessions` | none | Array of sessions: `id`, `name`, `abilities`, `created_at`, `last_used_at` (abilities enum lists only `customer`: Q-012) | n/a | No | PARTIAL |
| 3 | `DELETE /auth/sessions` | F01 | `SignOutEverywhere` | none | Success envelope | n/a | No | APPROVED_SHAPE |
| 4 | `DELETE /auth/sessions/current` | F01 | `SignOut` | none | Success envelope | n/a | No | APPROVED_SHAPE |
| 5 | `GET /profile` | F02 | `GetProfile` | none | Profile DTO (section 4.1) | n/a | Cached read | APPROVED_SHAPE |
| 6 | `PATCH /availability` | F03 | `SetAvailability` | `status`: `online` or `offline` | Availability DTO (section 4.2) | Yes (spec requires it) | No (P-04) | APPROVED_SHAPE |
| 7 | `GET /availability` | F03 | `GetAvailability` | none | Availability DTO (section 4.2) | n/a | Cached read | APPROVED_SHAPE |
| 8 | `GET /active-job` | F04 | `GetActiveJob` | none | `data: null` or one Job DTO (section 4.3) | n/a | Cached read | APPROVED_SHAPE |
| 9 | `POST /rides/{ride}/advance` | F05 | `AdvanceRide` | `status`: `on_the_way_to_pickup`, `arrived_at_pickup`, `on_the_way_to_dropoff` | Refreshed Job DTO (section 4.3) | Sent (P-06) | Yes | APPROVED_SHAPE |
| 10 | `POST /rides/{ride}/complete` | F05 | `CompleteRide` | `tip_cents` (integer, optional, 0 or more, default 0) | Refreshed Job DTO, ride `completed` (section 4.3) | Sent (P-06) | Yes | APPROVED_SHAPE |
| 11 | `POST /rides/{ride}/confirm-elder-fare` | F05 | `ConfirmElderFare` | empty object `{}` | Refreshed Job DTO with `elder_fare_confirmed_at` (section 4.3) | Sent | Yes | APPROVED_SHAPE |
| 12 | `POST /rides/{ride}/offline-payment` | F07 | `RecordOfflinePayment` | `method`: `terminal` or `cash`; `amount_cents` (integer, 1 or more) | Recorded transaction, unspecified | Sent | Yes | PARTIAL |
| 13 | `POST /deliveries/{delivery}/advance` | F06 | `AdvanceDelivery` | `status`: `on_the_way_to_restaurant`, `picked_up`, `on_the_way_to_customer` | Refreshed Job DTO (section 4.3) | Yes (spec) | Yes | APPROVED_SHAPE |
| 14 | `POST /deliveries/{delivery}/complete` | F06 | `CompleteDelivery` | `outcome`: `handed_to_customer` or `left_in_safe_place`; `tip_cents` (integer, optional, default 0) | Refreshed Job DTO, delivery `delivered` (section 4.3) | Yes (spec) | Yes | APPROVED_SHAPE |
| 15 | `POST /deliveries/{delivery}/unreachable` | F06 | `ReportUnreachableCustomer` | PENDING (proof photo upload) | PENDING | Yes (spec) | Yes | PENDING_SHAPE |
| 16 | `POST /sos` | F08 | `RaiseSos` | `ride_id` (required), `latitude`, `longitude` (optional strings; Q-025) | 201, alert with status open, unspecified | Re-raising is idempotent | No (P-07) | PARTIAL |
| 17 | `GET /reports` | F09 | `ListMyReports` | `page`, `per_page` | Paginated array of reports, `meta` | n/a | Cached read | APPROVED_SHAPE |
| 18 | `POST /reports` | F09 | `ReportCustomer` | `customer_id`, `context_type` (`ride` or `delivery`), `context_id`, `reason` (1 to 100 chars), `description` (optional) | 201, report: `id`, `customer_id`, `context_type`, `context_id`, `reason`, `description`, `status` (`open` or `reviewed`) | Sent | Yes | APPROVED_SHAPE |
| 19 | `POST /devices` | F10 | `RegisterDevice` | `platform` (`ios` or `android`), `token` | 201, success envelope | n/a | Own retry | APPROVED_SHAPE |
| 20 | `DELETE /devices/{token}` | F10 | `RevokeDevice` | path `token` | Success envelope | n/a | Own retry | APPROVED_SHAPE |

Counts: APPROVED_SHAPE 16 (rows 1, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 14, 17, 18, 19, 20), PARTIAL 3 (rows 2, 12, 16), PENDING_SHAPE 1 (row 15).

## 3. State transitions the server enforces

| Job | Allowed steps (the app offers only the next one) |
| --- | --- |
| Ride | `assigned` to `on_the_way_to_pickup` to `arrived_at_pickup` to `on_the_way_to_dropoff` to `completed` (via `/complete`). Cancel is never a driver step. |
| Delivery | `assigned` to `on_the_way_to_restaurant` to `picked_up` to `on_the_way_to_customer` to `delivered` (via `/complete`). |

Full diagrams: `../04_STATE_MACHINES/STATE_MACHINES.md`.

## 4. Approved DTOs (owner, December 4, 2026)

The owner approved these shapes for T-04, T-05, T-07 and T-08 (`DECISIONS.md` section 4e, Q-004 to
Q-026). They are the contract until an approved `driver.yaml` differs; a difference is a new question
in `DECISIONS.md`, never a silent change. Conventions: integer ids, ISO-8601 UTC timestamp strings,
integer cents, `null` where a value is absent, success envelope `{ "data": ... }`.

### 4.1 Profile (`GET /profile`)

```json
{
  "id": 12,
  "name": "…",
  "email": "… | null",
  "phone": "+1… | null",
  "licence_number": "…",
  "car": { "make": "…", "model": "…", "colour": "…", "plate": "…" },
  "account_status": "active | deactivated",
  "updated_at": "2026-12-04T15:00:00Z"
}
```

### 4.2 Availability (`GET` and `PATCH /availability`)

```json
{ "status": "online | offline", "changed_at": "2026-12-04T15:00:00Z" }
```

`PATCH` sends `{ "status": "online" | "offline" }`. `409 INVALID_STATE` means the server already holds
that value: show it silently. `409 CONFLICT` means the same key is still running: retry with the same
key. Any other or absent `error_code` on 409 is `ConflictFailure` (O-1 answer).

### 4.3 Job (`GET /active-job` and every job mutation response)

`GET /active-job` returns `{ "data": null }` or `{ "data": <job> }`. `advance`, `complete` and
`confirm-elder-fare` return `{ "data": <job> }` with the changed status.

```json
{
  "id": 42,
  "type": "ride | delivery",
  "status": "…",
  "assigned_at": "2026-12-04T15:00:00Z",
  "driver": {
    "name": "…",
    "car": { "make": "…", "colour": "…", "plate": "…" }
  },
  "ride": null,
  "delivery": null
}
```

`ride` block when `type` is `ride`:

```json
{
  "pickup": { "building_number": "…", "street": "…", "unit": null, "details": null, "instructions": null },
  "dropoff": { "building_number": "…", "street": "…", "unit": null, "details": null, "instructions": null },
  "stops": [],
  "passenger_note": "… | null",
  "contact_phone": "+1…",
  "payment_method": "online | terminal | cash",
  "fare_kind": "regular | elder",
  "fare_cents": 999,
  "tax_cents": 0,
  "total_cents": 999,
  "elder_fare_confirmed_at": "… | null",
  "scheduled_at": "… | null"
}
```

`delivery` block when `type` is `delivery`:

```json
{
  "restaurant": {
    "name": "…",
    "address": { "building_number": "…", "street": "…", "unit": null, "details": null, "instructions": null },
    "phone": "+1…"
  },
  "order_reference": "…",
  "item_count": 3,
  "customer": {
    "id": 7,
    "name": "…",
    "phone": "+1…",
    "building_number": "…",
    "instructions": "… | null"
  },
  "on_the_way_to_customer_at": "… | null",
  "outcome": "handed_to_customer | left_in_safe_place | null",
  "tip_cents": 0
}
```

There are no coordinates: v1 has no map integration (Q-022 answer).

### 4.4 Driver account in the login response (`POST /auth/login`)

```json
{
  "id": 12,
  "name": "…",
  "email": "… | null",
  "phone": "+1… | null",
  "type": "driver",
  "account_status": "active | deactivated"
}
```

### 4.5 Still open

`POST /rides/{ride}/offline-payment` and `POST /sos` responses (Q-004), the delivery `unreachable`
request and response (Q-005), the `GET /auth/sessions` abilities enum, and proof photo limits (Q-015)
keep their PARTIAL or PENDING_SHAPE status.

## 5. Rules for adding or changing a route entry

A route entry changes only through an approved decision. When a shape is approved, update this file first (status, request, response), add the fixture, then follow the TDD order.

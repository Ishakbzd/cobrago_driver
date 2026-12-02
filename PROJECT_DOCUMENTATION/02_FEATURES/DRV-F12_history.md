# Ride and delivery history: feature specification

| Property | Value |
| --- | --- |
| ID | DRV-F12 |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Folder | `lib/features/history/` |
| Related | `../01_ARCHITECTURE/ARCHITECTURE.md`, `../03_API/API_CONTRACT_MAP.md`, `../04_STATE_MACHINES/STATE_MACHINES.md`, `../../DECISIONS.md` |

Anything not supported by an approved source is an OPEN QUESTION. Nothing here invents a business rule.

## 1. Purpose and stories covered
Story D-8: ride and delivery history and "tracked work and pay records".

## 2. Status: BLOCKED
The Driver API has no history route; the OpenAPI declares a "history" tag with no path. The backend treats the append-only availability log as the driver's "work records" (D-033) and keeps job history in Rides and Deliveries, but nothing exposes it to the Driver app. This feature is not implemented until the owner answers Q-008.

## 3. What the owner needs to decide
Whether history is in v1; the routes and fields (job type, date, route or restaurant, fare or tip, status); pay and earnings records are out of v1 (D-166: drivers are salaried and no earnings are built); pagination and filters.

## 4. When approved
The feature will follow the same slice pattern: a read-only paginated list and detail, cached for offline reading, a Bloc with a pagination state, fixtures first. It would also give the report flow a past-job context (Q-028).

## 5. Open questions
Q-008, Q-028.

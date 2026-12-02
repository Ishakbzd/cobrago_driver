# Driver app: overview

| Property | Value |
| --- | --- |
| ID | DRV-OVERVIEW |
| Version | 0.1 |
| Date | November 27, 2026 |
| Status | DRAFT |

## 1. Product context

COBRAGO is a ride booking and food delivery platform for Iqaluit, Nunavut. Drivers are salaried company employees driving company-owned cars. A dispatcher assigns every job by radio; the driver then sees the job on the tablet and advances its steps. The Driver app is a tablet app on a Bell Mobility SIM. Dispatch by radio remains the fallback when the tablet loses signal.

This project is the Driver app only. It is a separate Flutter project: it shares no code, package or repository with the Customer or Restaurant apps.

## 2. What the driver can do

1. Sign in and out, and see their device sessions.
2. See their own profile, including the car (read-only).
3. Go online or offline.
4. See the job the dispatcher assigned (a ride or a delivery). The driver cannot decline it.
5. Ride job: step through on the way to pickup, arrived at pickup, on the way to drop-off, completed. Confirm the elder fare when it applies. Record a terminal or cash payment. Complete the ride, with an optional tip.
6. Delivery job: step through on the way to restaurant, picked up, on the way to customer, delivered, with the outcome and optional tip.
7. Unreachable customer: after 5 minutes, call dispatch, leave the food with a proof photo, and mark it delivered as "left in safe place".
8. Call the customer, call or text dispatch, and use an SOS button.
9. Report a customer.
10. Receive push notifications on the tablet (FCM device registration).
11. Keep working when the connection drops: actions queue locally and sync later.

## 3. What the driver cannot do

Decline, claim or self-assign a job. Activate the account. Edit car or licence data. Take cash for a food delivery. Cancel a ride or delivery (the driver's steps never include cancel). See ratings. Upload documents (deferred).

## 4. User stories covered

| Story | Summary | Feature |
| --- | --- | --- |
| D-1 | Accounts created by admins; log in and out; profile with car | DRV-F01, DRV-F02 (profile is read-only, see I-02) |
| D-2 | Online or offline | DRV-F03 |
| D-3 | A job appears once assigned; cannot decline | DRV-F04 |
| D-4 | Ride job: pickup page, steps, record payment, confirm elder fare | DRV-F05, DRV-F07 |
| D-5 | Delivery job: restaurant pickup, picked up, delivery page, delivered | DRV-F06 |
| D-6 | Customer unreachable: wait 5 minutes, call dispatch, leave food with a photo | DRV-F06 |
| D-7 | Call customer, call or text dispatch, SOS | DRV-F08, DRV-F11 |
| D-8 | Ride and delivery history (pay and earnings records are out of v1, D-166) | DRV-F12 (BLOCKED: no backend route, Q-008) |
| D-9 | Report a customer | DRV-F09 |

Cross-cutting: push registration (DRV-F10) and the offline queue (`OFFLINE_AND_SYNC.md`).

## 5. Out of scope for v1 (inherited)

Live driver map and GPS tracking, WebSockets, automatic assignment, document upload, vehicle and fleet management, French or Inuktitut, transactional SMS.

## 6. Environments and connectivity

Bell Mobility data on the tablet. Weak or lost signal is expected, so every screen has an offline state, and the outbox (queue) is a core feature, not an add-on.

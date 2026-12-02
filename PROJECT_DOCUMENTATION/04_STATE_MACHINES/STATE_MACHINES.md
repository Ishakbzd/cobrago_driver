# Driver app: state machines

| Property | Value |
| --- | --- |
| ID | DRV-STATES |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Related | `../03_API/API_CONTRACT_MAP.md`, `../01_ARCHITECTURE/OFFLINE_AND_SYNC.md` |

Only entities with a lifecycle are drawn. The server owns every transition; the app offers only the next legal step and treats the server answer as final. Status values are stable strings from the backend, never translated text.

## 1. Ride (server states, driver steps)

```
assigned -> on_the_way_to_pickup -> arrived_at_pickup -> on_the_way_to_dropoff -> completed
   |                |                      |                      |
   '----------------'----------------------'----------------------'--> cancelled (server only)
```

| From | Driver action | To | Route |
| --- | --- | --- | --- |
| assigned | "On the way to pickup" | on_the_way_to_pickup | `advance` |
| on_the_way_to_pickup | "Arrived at pickup" | arrived_at_pickup | `advance` |
| arrived_at_pickup | "On the way to drop-off" | on_the_way_to_dropoff | `advance` |
| on_the_way_to_dropoff | "Complete ride" | completed | `complete` |

Side actions during a ride: confirm elder fare (at pickup, Q-007), record terminal or cash payment (after assignment, before completion is the natural place; the server allows it after assignment), SOS (Q-009 for deliveries). Completing with a terminal or cash payment needs the payment record to exist first for the settlement to be correct (BR-070); whether the server enforces the order is not stated, so the app guides the driver to record it before completing and does not rely on it.

## 2. Delivery (server states, driver steps)

```
assigned -> on_the_way_to_restaurant -> picked_up -> on_the_way_to_customer -> delivered
   '------------------------------------------------------------------------> cancelled (server only)
```

| From | Driver action | To | Route |
| --- | --- | --- | --- |
| assigned | "On the way to restaurant" | on_the_way_to_restaurant | `advance` |
| on_the_way_to_restaurant | "Order picked up" | picked_up | `advance` |
| picked_up | "On the way to customer" | on_the_way_to_customer | `advance` |
| on_the_way_to_customer | "Delivered" with outcome | delivered | `complete` |

Outcome values: `handed_to_customer`, `left_in_safe_place`. The unreachable path: while `on_the_way_to_customer`, after 5 minutes, the driver calls dispatch, takes a proof photo and sends it (`unreachable`), then completes with `left_in_safe_place`. Whether the unreachable report itself changes the status is not fixed by the spec ("or stays in progress pending admin review"); the app assumes the delivery stays `on_the_way_to_customer` until `complete` (Q-005).

## 3. Availability and work status

Availability (set by the driver): `online`, `offline`. Account status (set by an admin): `activated`, `deactivated`. Work status is derived by the server and never stored or sent by the app: free, on the way to pickup, in ride, on the way to restaurant, in delivery.

```
offline <-> online      (driver toggle; refused with 403 if deactivated, 409 if unchanged)
```

A deactivated driver is forced offline by the server.

## 4. App session

```
signed_out -> signed_in_activated -> session_expired -> signed_in_activated
                    |                       ^
                    '-> signed_in_deactivated (403) -> signed_out
signed_in_* -> signed_out (sign out; warns if unsent actions exist)
```

## 5. Outbox action

```
pending -> sending -> done
              |-> pending (retry) | superseded | rejected -> (dependents) blocked
```

Rules and outcomes: `../01_ARCHITECTURE/OFFLINE_AND_SYNC.md` sections 4, 5 and 7.

## 6. Job screen view state (client only)

`loading`, `no_job`, `job_loaded(confirmedState, pendingOverlay)`, `refresh_failed(lastKnown)`, `offline(lastKnown)`. The view state never invents a server status: the overlay only adds pending steps that are visibly marked.

## 7. SOS

```
idle -> locating -> sending -> raised
                      |-> failed (no connection: show dispatch shortcut, retry while the screen is open)
```

`raised` is shown until the driver leaves the screen; the app does not poll for "handled" because no driver route returns it.

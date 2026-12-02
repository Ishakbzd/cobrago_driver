# Driver app: offline behavior and sync

| Property | Value |
| --- | --- |
| ID | DRV-OFFLINE |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Related | `ARCHITECTURE.md` section 6, `../03_API/ERROR_MAP.md`, ADR-021 and D-062 (inherited decision I-12) |

## 1. Goal

The tablet is on Bell Mobility data and will lose signal. A driver who taps a step must never lose that tap, and the server must never apply it twice. Dispatch by radio stays the fallback, and a dispatcher can set a job status manually (BR-057), so the app must accept that the server may be ahead of it.

## 2. What is queued and what is not

| Action | Queued when offline? | Why |
| --- | --- | --- |
| Ride advance, ride complete | Yes | Core steps |
| Confirm elder fare | Yes | Part of the ride flow |
| Record terminal or cash payment | Yes | The decision names it (D-062) |
| Delivery advance, delivery complete | Yes | Core steps |
| Unreachable customer with proof photo | Yes | The photo is stored locally until sent |
| Report a customer | Yes | Low urgency |
| Sign in, sign out, sessions | No | Need the server |
| Availability change | No (proposal P-04) | A late "online" is misleading |
| SOS | No (proposal P-07) | A delayed emergency is worse than a clear failure; see the SOS feature |
| Device registration | Own retry on reconnect | Not a driver action |
| Reads (profile, availability, active job) | n/a | Served from the cache with an "offline" marker |

## 3. Outbox record

One row per action. Fields (concept level; exact schema in task T-06):

| Field | Meaning |
| --- | --- |
| id | Local unique id |
| driver id | The signed-in driver who created it |
| job type and job id | Ride or delivery, and its id |
| action type | One of the queueable actions |
| payload | The exact request body or multipart reference, frozen at creation |
| media path | For the proof photo: file in the app-private directory |
| idempotency key | Created once, reused on every retry |
| status | See section 4 |
| attempts, next attempt time | Backoff bookkeeping |
| created at (device clock) | For display and ordering only, never for business rules |
| last failure | The failure type, no message text |

The payload and the key never change after creation: the same key with a different body is refused with 422 IDEMPOTENCY_MISMATCH.

## 4. Action lifecycle

```
pending -> sending -> done (row removed)
              |-> pending (retry later: no network, timeout, 5xx, 429)
              |-> superseded (server already past the target; removed quietly)
              |-> rejected (server refused it: needs the driver's attention)
              '-> blocked (an earlier action on the same job was rejected)
```

## 5. Ordering and concurrency

- Strict first-in-first-out per job. A later action on a job is not sent before the earlier one is resolved.
- One request in flight at a time for the whole outbox (simple and safe on a weak link).
- If an action is `rejected`, the later actions on that job become `blocked` until the driver resolves it (see section 8).

## 6. When the worker runs

On every enqueue; when connectivity returns; when the app resumes; when the session becomes valid again; on a timer while rows exist. A connectivity hint is not proof of reachability: the first request after a hint decides.

## 7. Outcomes of a send attempt

| Outcome | Action |
| --- | --- |
| 2xx | Remove the row. Refresh the active job. |
| No response, timeout, 5xx | Keep the row, retry with exponential backoff and jitter, same key |
| 429 | Keep the row, wait for the indicated time, then retry |
| 401 | Pause the whole outbox. Signal session expired. Rows are preserved |
| 403 FORBIDDEN | Pause the outbox. Refresh the profile and job. If the driver is deactivated show that screen; if the job is not theirs mark the row `rejected` |
| 404 NOT_FOUND | Mark `rejected`: the job is no longer the driver's (for example reassigned) |
| 409 INVALID_STATE | Refresh the active job. If the server state is already at or past the target mark `superseded` and remove it. Otherwise mark `rejected` |
| 409 CONFLICT | The same request is still running on the server: wait and retry with the same key (I-22) |
| 422 VALIDATION_ERROR | Mark `rejected`: a correction is needed (for example the 5-minute wait has not elapsed) |
| 422 IDEMPOTENCY_MISMATCH | Mark `rejected`, log as an app defect. Never rewrite the payload |

"Already at or past the target" is decided by a small pure function per action type, in the domain layer, and is unit tested (T-OFF-03).

## 8. What the driver sees

- The screen shows the confirmed server job plus a clearly marked overlay of pending actions ("waiting to sync"). The driver can keep working on the overlay state.
- A persistent, calm indicator shows offline status and the number of pending actions.
- A `rejected` action opens a clear message: what failed (from the localized failure), what the job looks like now, and one action: refresh, or for a photo, retry later. The driver can always call dispatch.
- A `superseded` action is silent; the job simply shows the newer state.
- The app never claims a step is confirmed until the server said so.

## 9. Read cache

The last good `GET /profile`, `GET /availability` and `GET /active-job` responses are stored locally with the time they were fetched. When offline the screens show them with an "offline, last updated" marker. A cached job is never used to enable an action the server has not allowed; the offline overlay only offers the legal next step from the last known state.

## 10. Photos

The proof photo is copied into an app-private directory when taken and referenced by its outbox row. It is deleted once the upload is confirmed or the row is removed. Size and type limits come from Q-015.

## 11. Sessions and accounts

Outbox rows belong to the driver who created them. If a different driver signs in on the same tablet, the previous driver's rows are not sent and are shown to the new driver only as "pending actions from another account" with the option to keep or discard (proposal; owner decision needed at T-06). On sign-out the app warns when unsent actions exist.

## 12. Known limits and risks (for the owner)

1. **Timestamps.** The server stamps each step with its own receive time. A step taken offline is stamped when it syncs, so recorded times can be late. If dispatch or settlement needs the real time, the API would need a client "occurred at" field (Q-023).
2. **The 5-minute rule.** The server measures the wait from its own step time. A delayed `on_the_way_to_customer` sync can make the unreachable action fail until 5 minutes after that sync (Q-014, Q-023).
3. **A dispatcher can act in the meantime.** Reassignment (BR-056) or a manual status (BR-057) while the tablet is offline produces 404 or 409 on sync. The design above handles it, but the driver must be told clearly.
4. **Cash accuracy.** A queued cash record reaches the weekly handover check late but intact; the amount is frozen at creation.
5. **No background sync.** v1 syncs while the app is running. Whether to add background execution is OPEN (not needed unless drivers close the app).

## 13. Tests (named in `TDD_STRATEGY.md`)

T-OFF-01 to T-OFF-04, T-IDEM-01, T-IDEM-02, T-SEC-02, plus: restart persistence, backoff with `fakeAsync`, ordering across two jobs, photo cleanup, account switch.

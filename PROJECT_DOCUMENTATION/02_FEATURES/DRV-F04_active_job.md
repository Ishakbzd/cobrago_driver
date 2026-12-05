# Active job: feature specification

| Property | Value |
| --- | --- |
| ID | DRV-F04 |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Folder | `lib/features/active_job/` |
| Related | `../01_ARCHITECTURE/ARCHITECTURE.md`, `../03_API/API_CONTRACT_MAP.md`, `../04_STATE_MACHINES/STATE_MACHINES.md`, `../../DECISIONS.md` |

Anything not supported by an approved source is an OPEN QUESTION. Nothing here invents a business rule.

## 1. Purpose and stories covered
Story D-3. A job appears on the tablet once the dispatcher assigns it by radio. The driver cannot decline it.

## 2. Actors and rules
Driver only. One active job at most (BR-051). Assignment is manual (BR-050): the app never shows offers and has no accept or decline control (T-RULE-01). The job may change under the driver: reassignment (BR-056), manual status (BR-057), cancellation by an admin.

## 3. Screens and flow
- **No job:** a calm screen "Dispatch will assign your next job by radio".
- **Job present:** the home screen switches to the ride or delivery flow (DRV-F05, DRV-F06) driven by the job type.
- **Job taken away:** a short notice "This job is no longer assigned to you" and return to the no-job screen.
- **Offline:** the last known job with an offline marker.
An audible or repeating alert on assignment is not used in v1: the push plays the system notification sound and the screen changes (Q-017 answer). The `driver_job_assigned` push (I-24) triggers an immediate refresh; the job shown always comes from the server.

## 4. Routes used
Row 8, APPROVED_SHAPE (section 4.3 of the API contract map). `data` is null when there is no job.

## 5. Domain
Entities: `ActiveJob` (type ride or delivery, id, status, driver snapshot, plus the fields in `API_CONTRACT_MAP.md` section 4), `JobType`. Contract `ActiveJobRepository`. Use cases `GetActiveJob`, `WatchActiveJob` (polling stream), `CacheActiveJob`. Other features depend on the `ActiveJob` entity only (ARCHITECTURE section 11).

## 6. Presentation
`ActiveJobBloc`, the single owner of "what job do I hold": `ActiveJobStarted`, `ActiveJobRefreshRequested`, `ActiveJobPolled`, `ActiveJobStopped`; states no-job, job (confirmed plus pending overlay), refresh-failed (last known), offline.

## 7. Offline behavior
Cache read as in `OFFLINE_AND_SYNC.md` section 9. Polling pauses without a network and resumes on reconnect.

## 8. Errors
401 session logic; 403 deactivated; network keeps the last known job and shows the marker.

## 9. Tests
Entity derivations; use cases; polling with `fakeAsync` (interval from Q-002, pause and resume, refresh after a step); repository cache; Bloc detects "job taken away"; no accept, decline or claim control anywhere (T-RULE-01).

## 10. Acceptance criteria
- Given no job, when the dispatcher assigns one, then the job shows within one polling interval.
- Given a job on screen, when the dispatcher reassigns it, then the next refresh shows the notice and the no-job screen.
- Given no connection, when the app is open, then the last known job shows with an offline marker and only legal next steps.

## 11. Open questions
None. Q-002 was answered on December 1, 2026; Q-004 and Q-017 on December 4, 2026 (`DECISIONS.md` sections 4a and 4e).

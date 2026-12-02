# Driver app: business rules (extract)

| Property | Value |
| --- | --- |
| ID | DRV-BR |
| Version | 0.1 |
| Date | November 27, 2026 |
| Status | DRAFT |

An extract of the backend rules the Driver app must respect. The rule number is the backend's (see `SOURCES.md`). The client enforces a rule only to guide the driver; the server always decides.

| Rule | What it means for the app |
| --- | --- |
| BR-010, BR-013 | Driver name, car make, colour and plate are copied onto the job when assigned. The app shows what the job carries. |
| BR-021, BR-050 | Only a dispatcher assigns, only to an activated, online, free driver. The system never assigns by itself. |
| BR-024 | Ride steps in order. "Arrived" notifies the customer on the server. |
| BR-027 | Elder fare 9.49 CAD, confirmed by the driver. |
| BR-028 | Extra stops cost an extra fare; stops are ordered waypoints, not driver steps. |
| BR-036 | Delivery steps in order. Delivered completes the order. |
| BR-037 | Unreachable customer procedure with a proof photo. |
| BR-038, BR-070 | No cash for Eats. Terminal or cash is for rides; the driver records method and amount. |
| BR-051 | One active job per driver. |
| BR-052 | No decline, claim or self-assign. |
| BR-053 | Driver accounts are created and activated by admins; the driver cannot edit car or licence. |
| BR-054 | Availability is set by the driver; account status by an admin; work status is derived. |
| BR-056, BR-057 | A dispatcher may change the driver or set a job status manually. The app must therefore accept that the job changed under it (409, refreshed state). |
| BR-059 | SOS carries the job and last known coordinates; dispatch sees it until handled. |
| BR-065 | Tips: fixed dollars (500, 1000, 1500 cents) or custom cents, at completion. |
| BR-069, BR-070 | Online rides capture at completion. Terminal or cash rides settle through the offline record; completion with zero capture is allowed. |
| BR-076 | Idempotency key required on state-changing calls. |
| BR-082 | Cash is handed over weekly and checked against recorded cash transactions, so a recorded amount must be accurate. |
| BR-091 | The Driver token carries the `driver` ability only. |
| BR-094 | Real operations are audit-logged on the server. Driver self-service steps are not audited (component specs). |
| BR-098 | Proof photos are private on the server and served by signed URLs. |
| BR-099 | The backend returns English only. |
| D-166, D-167 | No earnings or pay records exist; licence data and driver documents are not shown. |
| D-150 | Online ride payments are captured at completion only; the offline payment record is allowed any time after assignment. |

# Driver app: glossary

| Property | Value |
| --- | --- |
| ID | DRV-GLOSSARY |
| Version | 0.1 |
| Date | November 27, 2026 |
| Status | DRAFT |

| Term | Meaning |
| --- | --- |
| Job | A ride or a delivery assigned to the driver. |
| Ride | A taxi trip. Created when the dispatcher assigns a driver to a ride request. |
| Delivery | A food delivery. Created when the dispatcher assigns a driver to a delivery request after the restaurant presses Ready. |
| Active job | The one job the driver currently holds. At most one at a time. |
| Availability | Online or offline, set by the driver. |
| Account status | Activated or deactivated, set by an admin. |
| Work status | Derived from the active job: free, on the way to pickup, in ride, on the way to restaurant, in delivery. Never stored, never sent by the app. |
| Step | One forward move in a job's lifecycle. |
| Elder fare | A fixed lower ride fare (9.49 CAD) confirmed by the driver at pickup. |
| Terminal payment | A card payment taken on the driver's payment terminal. |
| Offline payment record | The driver's record of a terminal or cash payment for a ride. "Offline" here means outside the app's payment flow; it is unrelated to network connectivity. |
| Proof photo | A photo taken when food is left because the customer was unreachable. |
| Outbox | The local persisted queue of actions waiting to be sent to the server. |
| Idempotency key | A unique value sent with a mutating call so a repeat is not applied twice. |
| Dispatcher | An admin who assigns jobs from the admin panel and talks to drivers by radio. |
| SOS | An emergency alert raised by the driver, seen by dispatchers with sound. |
| error_code | The stable code the backend returns on an error. The app maps it to its own text. |

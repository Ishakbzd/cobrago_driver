# Report a customer: feature specification

| Property | Value |
| --- | --- |
| ID | DRV-F09 |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Folder | `lib/features/customer_report/` |
| Related | `../01_ARCHITECTURE/ARCHITECTURE.md`, `../03_API/API_CONTRACT_MAP.md`, `../04_STATE_MACHINES/STATE_MACHINES.md`, `../../DECISIONS.md` |

Anything not supported by an approved source is an OPEN QUESTION. Nothing here invents a business rule.

## 1. Purpose and stories covered
Story D-9. The driver reports a customer from a job; they can see their own reports.

## 2. Actors and rules
Driver. The context must be a ride or delivery assigned to this driver and to the reported customer; the server answers 404 otherwise. Free-text reason (1 to 100 characters), optional description, no fixed reason list (D-171). An audit entry is written on the server. A driver sees only their own reports.

## 3. Screens and flow
From the job screen: "Report customer": reason, optional description, send. A "My reports" list with reason, date and status (`open`, `reviewed`). Until history exists, only the active job can be the context (Q-028).

## 4. Routes used
Rows 17 and 18 (APPROVED_SHAPE). The customer id comes from the approved job DTO (`API_CONTRACT_MAP.md` section 4.3).

## 5. Domain
Entities `CustomerReport`, `ReportStatus`. Contract `ReportRepository`. Use cases `ReportCustomer`, `ListMyReports` (paginated).

## 6. Presentation
`ReportFormBloc` and `MyReportsBloc`; the list uses the pagination `meta`.

## 7. Offline behavior
Report creation is queueable. The list is cached.

## 8. Errors
404 foreign context: "This job is not available for a report". 422 field errors on reason length.

## 9. Tests
Model parse from the approved fixtures; use cases; repository pagination; reason length 1 to 100 enforced in the form; queue on network failure; Bloc states.

## 10. Acceptance criteria
- Given a job, when the driver sends a reason of 40 characters, then a report is created and appears in "My reports" as open.
- Given a reason of 101 characters, when the driver sends, then the form shows a field error and nothing is sent.

## 11. Open questions
Q-028.

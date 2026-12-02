# Driver app: source documents

| Property | Value |
| --- | --- |
| ID | DRV-SOURCES |
| Version | 0.1 |
| Date | November 27, 2026 |
| Status | DRAFT |

This project is self-contained. Its documents quote what they need from the sources below, with the rule or decision number. The sources are owned elsewhere and are read-only for this project. If a source changes, update the affected files here through a decision entry.

| Source | Snapshot | Used for |
| --- | --- | --- |
| COBRAGO User Story Document v1 (Driver stories D-1 to D-9, section 4.3, section 12) | v1 | Scope, screens, driver behavior |
| COBRAGO Software Design Document (backend) | v1.0, November 11, 2026 | Architecture context, API boundaries |
| Backend documentation set: `BUSINESS_RULES`, `ACTORS`, `API_CONVENTIONS`, ADRs (016, 017, 020, 021), `driver.yaml`, `_common.yaml`, module and component specs for Drivers, Deliveries, Rides, Dispatch, Payments, Notifications, Support | Files dated up to November 25, 2026 | Rules, contracts, state machines |
| Backend `DECISIONS.md` and `STATUS.md` | Up to November 27, 2026 | Decision numbers (D-xxx) cited in this project |
| Driver app route table (20 routes, generated November 27, 2026 from `route:list`) | November 27, 2026 | The route list and which routes lack an approved OpenAPI shape |
| Pre-Code Phases guide (internal) | Current | Documentation approach |

Rule on conflicts: the live route table says what exists; the approved OpenAPI and approved Level 3 specs say what a route accepts and returns; where they disagree, record the conflict in `DECISIONS.md` and do not choose.

# Driver app: implementation order

| Property | Value |
| --- | --- |
| ID | DRV-PLAN |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Related | `../../STATUS.md`, `../../DECISIONS.md`, `../03_API/API_CONTRACT_MAP.md` |

## 1. Principle

Build one vertical slice end to end before widening, and respect the contract gaps: a task that needs a PENDING_SHAPE route builds domain, use case and Bloc first and waits for the owner for the data layer.

## 2. Gates before any code

1. The owner approves the architecture, `TECH_STACK.md` (P-01) and this plan.
2. Q-001 (devices and orientation) is answered for T-00 and T-03.
3. Each feature spec is approved before its task starts (agents may not implement DRAFT specs).

## 3. Tasks

| Task | Content | Needs approved | Can start before the shape questions? |
| --- | --- | --- | --- |
| T-00 | Project skeleton, folder layout, lints, formatting, CI gate commands, build-time environments | Stack, Q-001 | Yes |
| T-01 | Core: Dio factory, envelope parser, error mapper (`ERROR_MAP.md`), `Result`, `Clock`, `Money`, logging with redaction | Architecture | Yes |
| T-02 | Secure token store; sign-in, sign-out, sessions (F01) | F01 | Yes: ignore the `account` object until Q-012 |
| T-03 | App shell: router with guard, theme, localization setup (English ARB), tablet layout rules | F01 | Yes |
| T-04 | Profile (F02) and availability (F03) | F02, F03 | Read side yes; `PATCH /availability` waits for Q-006 |
| T-05 | Active job read, polling, cache (F04) | F04 | Domain and Bloc yes; model waits for Q-004 |
| T-06 | Outbox core: local database, queue, worker, outcomes, registry | `OFFLINE_AND_SYNC.md` | Yes: independent of route shapes |
| T-07 | Delivery flow (F06): steps, complete | F06 | Domain, use cases and Bloc yes; data layer waits for Q-005 |
| T-08 | Ride flow and elder fare (F05) | F05 | Steps and complete once Q-004 and Q-024 are answered; elder fare waits for Q-007 |
| T-09 | Record terminal or cash payment (F07) | F07 | Request side yes; response waits for Q-004 |
| T-10 | Unreachable customer and proof photo (F06 part) | F06 | Domain, countdown and photo capture yes; upload waits for Q-005 and Q-015 |
| T-11 | SOS (F08) | F08 | Waits for Q-025 |
| T-12 | Customer report (F09) | F09 | Yes: APPROVED_SHAPE; needs the customer id from the job (Q-004) |
| T-13 | Push device registration (F10) | F10 | Yes: APPROVED_SHAPE |
| T-14 | Contact shortcuts (F11) | F11 | Waits for Q-010 |
| T-15 | Device testing on tablets over Bell Mobility, release readiness | All above | n/a |
| T-16 | History (F12) | Q-008 | BLOCKED |

## 4. Slices

| Slice | Contents | Proves |
| --- | --- | --- |
| S0 Foundation | T-00 to T-03, T-06 | Architecture, network, errors, auth, outbox |
| S1 Delivery | T-04, T-05, T-07, T-10, T-12, T-13 | Sign in, go online, receive a delivery, finish it, handle unreachable customers, offline |
| S2 Rides | T-08, T-09, T-11, T-14 | Ride steps, fares, payment record, SOS |
| S3 Release | T-15 (and T-16 if unblocked) | Field readiness |

Order follows the backend: the Eats delivery slice first (P-05).

## 5. Per-task rule

Every task has its own task file listing the stories and acceptance criteria it covers, the tests to write first, the files it may touch, and the protected files it must not edit. The `plan-task` skill produces it; the owner approves it before `implement-task` starts.

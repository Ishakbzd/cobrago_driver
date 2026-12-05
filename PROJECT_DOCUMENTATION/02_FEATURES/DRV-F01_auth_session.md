# Sign-in and session: feature specification

| Property | Value |
| --- | --- |
| ID | DRV-F01 |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Folder | `lib/features/auth_session/` |
| Related | `../01_ARCHITECTURE/ARCHITECTURE.md`, `../03_API/API_CONTRACT_MAP.md`, `../04_STATE_MACHINES/STATE_MACHINES.md`, `../../DECISIONS.md` |

Anything not supported by an approved source is an OPEN QUESTION. Nothing here invents a business rule.

## 1. Purpose and stories covered
Story D-1 (log in and out). The driver signs in with an email or E.164 phone and a password, signs out of this device or all devices, sees device sessions, and is handled correctly when the session expires or the account is deactivated.

## 2. Actors and rules
Driver only. Accounts are created by admins (BR-053), so there is no sign-up. The driver token carries the `driver` ability only (BR-091). A deactivated driver may sign in; the Driver endpoints then answer 403 (I-18). No password-recovery route exists in the Driver API; the screen tells the driver to contact dispatch or an admin.

## 3. Screens and flow
1. **Sign-in:** identifier, password, one primary button. Field errors under the fields. Throttling is shown as a calm "try again in a moment".
2. **Sessions (in settings):** list of this account's device sessions with name, created and last used; actions "Sign out this device" and "Sign out everywhere", each with a confirmation.
3. **Deactivated:** a full-screen message and sign-out as the only action (Q-021).
4. **Session expired:** returns to sign-in with a short explanation; unsent actions are kept (T-SEC-02).

## 4. Routes used
Rows 1 to 4 of the contract map. `device_name` is optional and omitted in v1 (O-3).

## 5. Domain
- Entities: `AuthState` (signedOut, signedInActivated, signedInDeactivated, sessionExpired), `DeviceSession`.
- Contract: `AuthRepository`. The token itself never enters the domain; it stays behind `core/storage`.
- Use cases: `SignIn`, `SignOut`, `SignOutEverywhere`, `ListSessions`, `RestoreSession`, `ObserveAuthState`.

## 6. Presentation
`AuthBloc`: events `AppStarted`, `SignInSubmitted`, `SignOutRequested`, `SignOutEverywhereRequested`, `SessionExpiredSignalled`, `DeactivatedSignalled`. States mirror `AuthState` plus `Submitting` and failure with a `Failure`. `SessionsBloc` for the list. The router guard reads `AuthBloc` only.

## 7. Offline behavior
Sign-in needs a connection and says so. Sign-out always succeeds locally; the server revocation is attempted and, if it fails, retried once on reconnect (best effort). The sign-out confirmation warns when unsent actions exist.

## 8. Errors
422 field errors; 401 on sign-in means wrong details and shows "Check your sign-in details" without saying which part was wrong; 429 shows the try-again message; network shows the offline message. On any other screen a 401 means session expired.

## 9. Tests (TDD order)
Use cases with a fake repository; `SignIn` stores nothing itself; model parse of the sign-in fixture (token read; `account` parsed to the approved driver shape when a task needs the driver id, `DECISIONS.md` section 4e); repository maps 401, 422, 429; token store contract test; `AuthBloc` sequences, including expiry keeping the outbox (T-SEC-02), deactivation (T-SEC-03), no token in logs (T-SEC-01); sign-in page widget states.

## 10. Acceptance criteria
- Given valid details, when the driver signs in, then the token is stored securely and the home screen shows.
- Given a deactivated driver, when any Driver endpoint answers 403 after sign-in, then only the deactivated screen is reachable.
- Given an expired session with unsent actions, when the driver signs in again as the same driver, then the actions are still queued.
- Given sign-out with no connection, when the driver confirms, then the local session is cleared at once.

## 11. Open questions
Q-021 (deactivated screen; O-16 fixed the shape). Q-012 (account shape) was answered on December 4, 2026 (`DECISIONS.md` section 4e). The token lives 30 days with no refresh (I-23).

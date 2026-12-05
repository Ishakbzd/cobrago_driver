# Driver profile: feature specification

| Property | Value |
| --- | --- |
| ID | DRV-F02 |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |
| Folder | `lib/features/profile/` |
| Related | `../01_ARCHITECTURE/ARCHITECTURE.md`, `../03_API/API_CONTRACT_MAP.md`, `../04_STATE_MACHINES/STATE_MACHINES.md`, `../../DECISIONS.md` |

Anything not supported by an approved source is an OPEN QUESTION. Nothing here invents a business rule.

## 1. Purpose and stories covered
Story D-1, profile part. The driver sees their own profile including the car. It is read-only.

## 2. Actors and rules
Driver only. The driver cannot edit car or licence (BR-053, I-02). Car details are what dispatch sees on a job (BR-013).

## 3. Screens and flow
One page: name, contact, car make, model, colour, plate, account status. No edit control anywhere (T-RULE-04). Pull to refresh.

## 4. Routes used
Row 5, APPROVED_SHAPE (section 4.1 of the API contract map).

## 5. Domain
Entity `DriverProfile`; contract `ProfileRepository`; use case `GetProfile`.

## 6. Presentation
`ProfileBloc`: `ProfileRequested`, `ProfileRefreshed`; states loading, loaded, loaded-from-cache with timestamp, failure.

## 7. Offline behavior
Served from the cache with an "offline, last updated" marker.

## 8. Errors
403 shows the deactivated screen through the session logic, not locally. Others use the standard map.

## 9. Tests
Use case; fixture parse; repository caches the last good value; Bloc cache and offline states; widget has no editable fields.

## 10. Acceptance criteria
- Given a signed-in driver, when the profile opens, then name, car and plate show and none is editable.
- Given no connection, when the profile opens, then the last profile shows with an offline marker.

## 11. Open questions
None. Q-004 was answered on December 4, 2026 (`DECISIONS.md` section 4e).

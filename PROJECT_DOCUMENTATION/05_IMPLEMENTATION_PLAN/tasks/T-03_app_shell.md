# T-03: app shell, router guard, theme, localization, F01 pages

| Property | Value |
| --- | --- |
| ID | T-03 |
| Version | 0.1 |
| Date | December 2, 2026 |
| Owner | Tech Lead |
| Status | approved |
| Mode | plan-task output, then implement-task in the same session (owner instruction: "draft, approve, use proposal for OQ, execute", December 2, 2026) |
| Sources | `02_FEATURES/DRV-F01_auth_session.md`, `01_ARCHITECTURE/ARCHITECTURE.md` sections 3, 4, 6, 7, 10, 14, 15, `01_ARCHITECTURE/DESIGN_SYSTEM.md`, `01_ARCHITECTURE/TDD_STRATEGY.md`, `01_ARCHITECTURE/TECH_STACK.md` section 2, `04_STATE_MACHINES/STATE_MACHINES.md` section 4, `03_API/API_CONTRACT_MAP.md` rows 1 to 4, `DECISIONS.md` I-19, I-23, Q-001, Q-021, Q-029, section 4b (O-7), `05_IMPLEMENTATION_PLAN/IMPLEMENTATION_ORDER.md` row T-03 |
| Depends on | T-00 (config, lints, gate), T-01 (`Dio`, `Result`, failures, logging), T-02 (`AuthBloc`, `SessionsBloc`, token store, session signals, DI) |
| Blocks | T-04 onward (every screen needs the shell), T-06 (expiry keeps the outbox: the sign-in re-entry path), T-13 (signed-in signal) |

## 1. Preconditions and approvals

- Every document used here is **DRAFT**; the owner's approval of this plan in conversation is the
  authorization, recorded in `DECISIONS.md` section 4c, exactly as sections 4a and 4b did for T-00,
  T-01 and T-02.
- T-02 merged the whole `auth_session` feature **behind the UI**. This task mounts it: the sign-in,
  sessions and deactivated pages, plus the router guard.
- **Q-029 is answered** (owner, December 1, 2026): neutral Material 3 theme until design inputs
  arrive; brand colours, dark theme and dynamic colour stay open. No colour or brand value is
  invented here; the seed is a documented placeholder inside `core/theme`.
- **Q-001 stays open** (tablets, OS, minimum versions, orientation). T-03 does not answer it and does
  not need to: no manifest, Gradle or Xcode file is touched, no orientation is locked, and the
  layout adapts to both orientations through width classes. T-00 splits B, C and D remain blocked as
  before.
- **Protected-file notice.** `pubspec.yaml` is protected; this plan adds only `TECH_STACK.md`
  packages (`go_router`, `flutter_localizations`, `intl`, `timezone`), so approving the plan is the
  owner review of that `pubspec.yaml` change. No other protected file changes.

## 2. Scope

In scope:

- `core/theme`: the neutral Material 3 theme (placeholder seed, component sizing, contrast), and the
  window size classes (compact below 600, medium 600 to 839, expanded 840 and above).
- `core/l10n`: `l10n.yaml`, the English ARB file, the generated `AppLocalizations`, the `context.l10n`
  accessor and the failure-to-message mapping.
- `core/time`: `IqaluitTime`, formatting UTC instants in `America/Iqaluit` for the sessions list.
- The app shell: `MaterialApp.router`, the route table, the guard, the stream-to-`Listenable`
  bridge, and a splash route while `AuthUnknown`.
- The three F01 pages from `DRV-F01` section 3 that T-02 deferred (O-7): sign-in, sessions (in
  settings) and deactivated. A minimal home placeholder until T-05 builds the real home.
- `SessionsBloc` is already built; the sessions page mounts it.
- Tests 1 to 46 below, all written first.

Out of scope, on purpose:

- Any job, profile, availability, outbox or push screen (T-04 onward). The home is a placeholder.
- Dark theme, dynamic colour, Material 3 Expressive and a brand palette (Q-029 still open).
- Manifest, Gradle, Xcode, orientation lock, minimum OS and CI (T-00 B/C/D, Q-001, no CI provider).
- The OS app-switcher privacy flag (`ARCHITECTURE.md` section 14, proposed for T-03). T-03 shows no
  customer phone number or address, so the flag moves to the first screen that does (T-04/T-05).
- Password recovery (no route exists; the sign-in page shows the contact-dispatch note).
- Editing or deleting a session; the routes do not exist.

## 3. Stories and acceptance criteria

`DRV-F01` section 10, the part T-02 could not finish:

| ID | Acceptance criterion | Proven by |
| --- | --- | --- |
| T03-AC-1 | Given valid details, when the driver signs in, then the token is stored securely (T-02) and the home screen shows. | Tests 20, 44 |
| T03-AC-2 | Given a deactivated driver, when sign-in or any Driver endpoint answers 403, then only the deactivated screen is reachable and its only action signs out. | Tests 13, 21, 34, 35 |
| T03-AC-3 | Given an expired session, when a protected route answers 401, then the app returns to sign-in with a short explanation and the outbox is untouched. | Tests 14, 22, 30 |
| T03-AC-4 | Given sign-in with wrong details, a 422, a 429 or no connection, then the page shows the calm localized message and never the backend text. | Tests 26 to 29 |
| T03-AC-5 | Given the sessions screen, then the driver sees name, created and last used (Iqaluit) and can sign out this device or everywhere, each with confirmation. | Tests 36 to 42 |
| T03-AC-6 | Given an offline "sign out everywhere", then the session is kept and the failure is shown (O-5). | Test 42 |
| T03-AC-7 | No user-visible string is hard-coded; every string comes from the ARB, English only (T-L10N-01, I-19). | Tests 4, 5 |
| T03-AC-8 | The shell is Material 3, neutral, accessible (contrast, 48dp targets, 200% text) and bounded at every width class (T-UI-01, 02, 04, 05, 06). | Tests 1 to 3, 6, 31 to 33 |

## 4. Placement and naming resolutions

1. **Router location.** `ARCHITECTURE.md` section 4 lists `core/router`, but section 3 forbids `core`
   from depending on any feature: a route table imports pages. Resolved by O-8: the route table and
   the guard live in `lib/app/router.dart` (the composition root, next to `app.dart`), while
   `core/router` is not created. The stream-to-`Listenable` bridge is small and lives beside them.
   This also keeps `app.dart` honest to its description ("MaterialApp.router, theme, localization,
   global listeners").
2. **Guard and failures.** `AuthFailed` and `AuthSubmitting` must not redirect (O-10). An offline
   "sign out everywhere" emits `AuthFailed` while the session is still valid (O-5); a guard that
   treated it as signed out would throw the driver back to sign-in and contradict O-5.
3. **Home placeholder.** Until T-05, `/` is a minimal page in `lib/app/pages/home_page.dart` (O-9):
   app title, signed-in text and a settings action. It is not a feature and holds no business state.
4. **Session dates.** `IqaluitTime` (O-11) formats UTC in `America/Iqaluit` with `intl`; formatting
   stays at the widget edge (`ARCHITECTURE.md` section 13).
5. **Generated localization.** `TECH_STACK.md` section 4 leaves committing generated code undecided;
   the default is therefore not to commit it (O-13). `flutter gen-l10n` writes into
   `lib/core/l10n/generated/`, which is gitignored; `flutter pub get` regenerates it because
   `generate: true` is set, and the gate runs `flutter gen-l10n` explicitly.
6. **Deactivated screen.** Built from the Q-021 proposal: the message and sign-out as the only
   action (O-16), the shape the owner already narrowed and approved for T-02's signal half.

## 5. Tests to write first, in order

Every test is written before its code and run to see it fail for the right reason, then the least
code, then refactor (`TDD_STRATEGY.md` sections 1 and 2). The order is foundations, router, shell,
pages, because the pages use the theme and the ARB.

### Foundations

**`test/core/theme/app_theme_test.dart`**

1. `"the theme is Material 3, light, and gives the primary button a 56 pixel minimum height"`
   (Q-029 neutral; `DESIGN_SYSTEM.md` section 5)
2. `"every colour pair that carries text or an icon meets the 4.5 to 1 contrast floor"` (T-UI-01)

**`test/core/theme/no_raw_style_test.dart`**

3. `"no raw Color( literal or hard-coded font size lives outside core/theme"` (T-UI-02, a source scan
   over `lib/`)

**`test/core/l10n/app_localizations_test.dart`**

4. `"the app ships English only and the delegate supports it"` (I-19)
5. `"no widget hard-codes a user-visible string"` (T-L10N-01, a source scan for literal `Text`,
   `labelText`, `hintText`, `helperText`, `tooltip` and `semanticLabel` values in `lib/`)

**`test/core/layout/window_size_class_test.dart`**

6. `"the width classes switch at 600 and 840 logical pixels"` (T-UI-06)

**`test/core/time/iqaluit_time_test.dart`**

7. `"a UTC instant is shown on the Iqaluit wall clock"`
8. `"summer and winter use the Iqaluit daylight-saving offsets"` (proves it is not a fixed -5)

### Router and shell

**`test/app/router_test.dart`** (guard is a pure function; no widget needed)

9. `"the guard keeps an unknown session on the splash route"`
10. `"the guard sends a signed-out driver to sign-in"`
11. `"the guard sends an activated driver from an auth route to home"`
12. `"the guard leaves an activated driver on the current signed-in route"`
13. `"the guard sends a deactivated driver to the deactivated screen"`
14. `"the guard sends an expired session to sign-in"`
15. `"submitting and failed states do not redirect"` (O-10)
16. `"the router refresh bridge forwards every bloc state"` (stream to `Listenable`)

**`test/app_test.dart`** (whole shell with a fake repository)

17. `"the shell shows the splash while restore is still pending"`
18. `"a signed-out restore shows the sign-in page"`
19. `"an activated restore shows the home placeholder"`
20. `"signing in from the page shows the home placeholder"`
21. `"a deactivated restore shows only the deactivated screen"`
22. `"an expiry signal returns to sign-in with the short explanation"`
23. `"the debug banner is shown in dev and hidden in prod"` (kept from T-00)
24. `"the settings action opens the sessions page"`
25. `"signing out from the sessions page returns to sign-in"`

### Presentation, sign-in page

**`test/features/auth_session/presentation/pages/sign_in_page_test.dart`**

26. `"the button is disabled until both fields have text"`
27. `"submitting shows progress and disables the button"`
28. `"a wrong sign-in shows one calm message and never the backend text"`
29. `"a 422 shows an error under the offending field"`
30. `"a 429 shows the try-again message"`
31. `"an offline sign-in shows the offline message"`
32. `"an expired session shows the explanation above the form"`
33. `"the page survives text scale 2.0 without overflow"` (T-UI-04)
34. `"the form stays bounded at compact, medium and expanded widths"` (T-UI-06)
35. `"the primary button is at least 48 logical pixels tall"` (T-UI-03)

### Presentation, deactivated page

**`test/features/auth_session/presentation/pages/deactivated_page_test.dart`**

36. `"the page shows the message and sign-out as its only action"` (T-SEC-03, screen half)
37. `"tapping sign out asks the bloc to sign out"`

### Presentation, sessions page

**`test/features/auth_session/presentation/pages/sessions_page_test.dart`**

38. `"the page shows progress while the list loads"`
39. `"the list shows each name with its created and last-used time in Iqaluit, and never for an unused one"`
40. `"a failed load shows the message and retry loads again"`
41. `"both sign-out actions ask for confirmation and cancel changes nothing"`
42. `"confirming sign out this device asks the bloc to sign out"`
43. `"confirming sign out everywhere asks the bloc to sign out everywhere"`
44. `"an offline sign out everywhere keeps the page and shows the failure"` (O-5)

### Presentation, home placeholder

**`test/app/pages/home_page_test.dart`**

45. `"the placeholder shows the app title and the signed-in text and labels the settings action"`
46. `"the settings action points at the sessions route"` (route constant, no navigation)

## 6. Design fixed by this plan

| Item | Value used | Source |
| --- | --- | --- |
| Theme | One neutral light Material 3 theme; `ColorScheme.fromSeed` with a placeholder seed in `core/theme`; no dark theme, no dynamic colour, no Expressive (Q-029) | Q-029 answer (section 4a), `DESIGN_SYSTEM.md` sections 2 and 7 |
| Component sizing | `FilledButton` and `OutlinedButton` minimum 64 by 56; text buttons 64 by 48; M3 padded tap targets everywhere | `DESIGN_SYSTEM.md` sections 4 and 5 |
| Width classes | Compact below 600, medium 600 to 839, expanded 840 and above; pages keep content bounded and centred | `DESIGN_SYSTEM.md` section 2 |
| Routes | `/splash`, `/sign-in`, `/` (home), `/sessions`, `/deactivated`; `initialLocation: /` | `ARCHITECTURE.md` section 10, F01 section 3 |
| Guard | Reads `AuthBloc` only: unknown to splash, signed out and expired to sign-in, deactivated to the deactivated screen, activated to home from an auth route, submitting and failed stay put | `ARCHITECTURE.md` sections 6 and 10, O-8, O-10 |
| Session expired | Returns to sign-in and shows `sessionExpiredMessage`; the outbox is untouched (T-06 owns its preservation) | F01 section 3.4, I-23 |
| Sign-in | Identifier and password fields, one primary button, server-driven field errors, generic wrong-details message, 429 message, offline message, contact-dispatch note, no client-side format validation | F01 sections 2, 3.1 and 8 |
| Deactivated | Full-screen message and sign-out as the only action | F01 section 3.3, Q-021 proposal |
| Sessions | Name, created and last used (Iqaluit, "Never used" when null); sign out this device and sign out everywhere, each with a confirmation; failures localized | F01 section 3.2, O-5 |
| Failure text | `AppFailure` mapped to ARB keys; the backend `message` is never shown; validation errors show a localized "check this field", not the server text | I-16, `ARCHITECTURE.md` section 9 |
| Localization | `gen_l10n`, English only, no fragment concatenation, `context.l10n` accessor; generated output not committed | `ARCHITECTURE.md` section 6, I-19, O-13 |
| Time | `IqaluitTime` uses `timezone` + `intl`, formatting only at the widget edge | `ARCHITECTURE.md` section 13 |
| DI | `IqaluitTime` singleton added; the shell receives the `AuthBloc`, a `SessionsBloc` factory and `IqaluitTime` from `main.dart`; no new global state | `ARCHITECTURE.md` section 15 |

## 7. Files

Create:

```text
l10n.yaml
lib/core/l10n/arb/app_en.arb
lib/core/l10n/generated/app_localizations.dart        (generated, gitignored)
lib/core/l10n/generated/app_localizations_en.dart     (generated, gitignored)
lib/core/l10n/l10n.dart
lib/core/l10n/failure_messages.dart
lib/core/theme/app_theme.dart
lib/core/layout/window_size_class.dart
lib/core/time/iqaluit_time.dart
lib/app/router.dart
lib/app/pages/home_page.dart
lib/app/pages/splash_page.dart
lib/features/auth_session/presentation/pages/sign_in_page.dart
lib/features/auth_session/presentation/pages/deactivated_page.dart
lib/features/auth_session/presentation/pages/sessions_page.dart
lib/features/auth_session/presentation/widgets/sign_out_confirmation.dart
test/core/theme/app_theme_test.dart
test/core/theme/no_raw_style_test.dart
test/core/l10n/app_localizations_test.dart
test/core/layout/window_size_class_test.dart
test/core/time/iqaluit_time_test.dart
test/app/router_test.dart
test/app/pages/home_page_test.dart
test/features/auth_session/presentation/pages/sign_in_page_test.dart
test/features/auth_session/presentation/pages/deactivated_page_test.dart
test/features/auth_session/presentation/pages/sessions_page_test.dart
test/helpers/test_auth_bloc.dart
test/helpers/pump_localized.dart
```

Change:

- `pubspec.yaml` **(protected)** and `pubspec.lock`: add `go_router`, `flutter_localizations` (SDK),
  `intl` and `timezone`; all are `TECH_STACK.md` entries; add `generate: true` to the `flutter`
  section. No other package, no version upgrade.
- `lib/app.dart`: replace the placeholder `MaterialApp` with `MaterialApp.router` (theme,
  localization delegates, localized `onGenerateTitle`, router, `AuthBloc` provider, one
  `AppStarted` dispatch).
- `lib/main.dart`: pass the blocs and `IqaluitTime` from the container to the shell.
- `lib/core/di/injector.dart`: register `IqaluitTime`.
- `.gitignore`: ignore the generated localization directory.
- `test/app_test.dart`: rewritten for the shell (tests 17 to 25).
- `test/core/di/injector_test.dart`: assert `IqaluitTime` is registered.

Protected files that must not change: `AGENTS.md`, `.agents/skills/**`, `lib/core/network/**` (the
whole folder, including the auth interceptor), `lib/core/error/**`, `lib/core/storage/**`,
`lib/core/sync/**`, `analysis_options.yaml`, CI files, all APPROVED documents, `DECISIONS.md` (this
plan records approvals in section 4c). `pubspec.yaml` changes only as listed and is covered by the
plan approval.

## 8. Commands that prove done

```powershell
flutter gen-l10n
dart format --set-exit-if-changed .
flutter analyze
flutter test --coverage
```

Expected: generation clean; format clean; analyze "No issues found!"; every T-03 test green
alongside the 129 existing ones; `coverage/lcov.info` written. The coverage floor is still not
enforceable (T-00 open question).

## 9. API contract impact

No route is added, changed or called. The three pages use the four auth routes already implemented
in T-02: sign-in (row 1), sessions list (row 2), sign out (row 4) and sign out everywhere (row 3).
No model, data source or repository changes; no PENDING_SHAPE route is touched; no new error code.

## 10. Risks

1. **Guard and failure states.** Treating `AuthFailed` as signed out would break O-5; test 15 and
   test 44 pin the behaviour. If a later Bloc carries the session state alongside the failure, the
   guard simplifies.
2. **Localized error mapping drift.** Every new `AppFailure` must get an ARB key; the mapper is
   exhaustive over the sealed type, so a new failure breaks compilation (safe failure mode).
3. **Generated localization.** Not committed (O-13); a fresh clone, CI and the gate must run
   `flutter gen-l10n` (the gate does; CI is still deferred). If the owner later decides generated
   code is committed, only `.gitignore` changes.
4. **Placeholder seed and home.** Q-029 is still open and T-05 owns the real home; both are
   deliberately minimal and isolated, so no screen depends on a brand value or on the placeholder.
5. **Q-001.** The shell is orientation- and platform-neutral; a later Q-001 answer may lock
   orientation or narrow platforms, which touches T-00's manifest work, not the pages.
6. **Timezone data.** `timezone` ships the IANA database in the app; `IqaluitTime` initializes it
   once per instance. Tests 7 and 8 prove the offsets so a later dependency change cannot silently
   fall back to device local time.
7. **Route table in `app/`.** A deviation from the folder list in `ARCHITECTURE.md` section 4,
   forced by the dependency rule in section 3; recorded as O-8 with the plan approval.

## 11. Open questions and the proposed answers

Numbering continues `DECISIONS.md` section 6 (O-1) and section 4b (O-2 to O-7). The owner chose the
proposals below with the plan approval; they are recorded in section 4c.

| ID | Question | Blocks | Proposal (chosen) |
| --- | --- | --- | --- |
| O-8 | `ARCHITECTURE.md` puts the route table in `core/router`, but `core` may not depend on features. Where do the table and guard live? | The shell's shape | `lib/app/router.dart`: the composition root may import features; no `core/router` folder. |
| O-9 | What shows at `/` before T-05 builds the home? | Tests 19, 20, 24, 25, 45 | A minimal app-level placeholder (title, signed-in text, settings action), replaced by the real home in T-05. |
| O-10 | What does the guard do on `AuthSubmitting` and `AuthFailed`? | Tests 15, 44 | Stay on the current route: a failure is not a sign-out (O-5). |
| O-11 | How are session timestamps displayed? | Tests 7, 8, 39 | `IqaluitTime` in `core/time` using the approved `timezone` and `intl` packages; the device zone is never used. |
| O-12 | Which seed does the neutral theme use until Q-029 is answered? | Test 1 | A single documented placeholder seed inside `core/theme`; every screen reads roles, never the seed. |
| O-13 | Is generated localization committed? | The gate and `.gitignore` | No (the `TECH_STACK.md` default): generated output is gitignored and regenerated by `flutter gen-l10n`. |
| O-14 | Which F01 pages does T-03 include? | The scope | Sign-in, sessions and deactivated, plus the shell; no other feature screen. |
| O-15 | Does the sign-in page carry the "no password recovery" note? | Test copy | Yes, one calm line under the form (F01 section 2). |
| O-16 | Is the Q-021 deactivated screen shape final? | Tests 36, 37 | Yes: message plus sign-out as the only action. |

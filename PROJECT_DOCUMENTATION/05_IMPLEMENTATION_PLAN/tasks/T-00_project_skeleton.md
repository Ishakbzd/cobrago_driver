# T-00: project skeleton, lints, CI gate commands, build-time environments

| Property | Value |
| --- | --- |
| ID | T-00 |
| Version | 0.1 |
| Date | December 1, 2026 |
| Owner | Tech Lead |
| Status | DRAFT (plan for approval; implementation not started) |
| Mode | plan-task output. No application code written. |
| Sources | `AGENTS.md`, `01_ARCHITECTURE/ARCHITECTURE.md` sections 3, 4, 6, 15, `TECH_STACK.md` sections 1, 3, 4, 5, `TDD_STRATEGY.md` sections 1, 6, 8, `DESIGN_SYSTEM.md` (no UI work here), `05_IMPLEMENTATION_PLAN/IMPLEMENTATION_ORDER.md` (T-00 row) |
| Depends on | Nothing in code. |
| Blocks | T-01 (config, lints, approved packages), T-02, T-03, and every later task. |

## 1. Preconditions that the repository does not meet yet

These are reported, not resolved. `plan-task` step 1 says to stop when a source is DRAFT; the plan is written because the owner asked for it, but **implement-task may not start** until they are settled.

1. Every document used here is **Status: DRAFT** (`ARCHITECTURE.md`, `TECH_STACK.md`, `TDD_STRATEGY.md`, `DESIGN_SYSTEM.md`, `IMPLEMENTATION_ORDER.md`, `00_INDEX.md`). `IMPLEMENTATION_ORDER.md` gate 1 requires owner approval of the architecture, `TECH_STACK.md` (P-01) and the plan before any code.
2. `DECISIONS.md` still lists P-01 (adopt the package set) as **proposed**, not approved. The owner's approval in the planning conversation is not recorded in the repository.
3. **Q-001 is still unanswered.** The answer supplied for this plan is the literal placeholder `[target devices and OS, orientation]`. No platform, minimum OS version or orientation is chosen.
4. There is **no git repository** in the working directory (`git status` returns `fatal: not a git repository`). The write-ahead, commit-per-file-group and `git status` gate rules cannot be followed, and a CI workflow has nothing to run in.
5. No host/URL value exists anywhere for `dev`, `staging` or `prod` (see split D below).
6. `TECH_STACK.md` section 4 leaves one T-00 decision OPEN: whether generated files are committed. Nothing in T-00/T-01 generates code, but `.gitignore` and the gate depend on the answer.

## 2. Scope

In scope: dependency and lint baseline; the folder skeleton for the modules that exist; the build-time environment mechanism; the gate command set; replacing the Flutter counter sample.

Out of scope: router, theme, localization, DI container registration, interceptors, any feature folder, any route, `integration_test/` (arrives with the first vertical slice), release signing (T-15).

## 3. Stories and acceptance criteria

No product story covers the foundation (stories start at DRV-F01). The criteria are structural.

| ID | Acceptance criterion | Proven by |
| --- | --- | --- |
| T00-AC-1 | `lib/` matches `ARCHITECTURE.md` section 4 for the modules that exist; no empty feature folders, no folder for a later task. | File listing in the final report |
| T00-AC-2 | Lints are `very_good_analysis`; `flutter analyze` reports no issue and `dart format --set-exit-if-changed .` is clean. | Gate commands |
| T00-AC-3 | The Flutter counter sample and its test are gone; the app boots from `lib/main.dart` with `lib/app.dart` as a text-free placeholder that T-03 replaces. | `test/app_test.dart` |
| T00-AC-4 | The app reads its environment and API base URL only from build-time defines; a missing environment, an unknown environment or a non-HTTPS base URL fails at start-up instead of silently shipping a wrong host. | `test/core/config/app_config_test.dart` |
| T00-AC-5 | The gate commands are written down once and are the same four commands the `quality-gate` skill names. | `README.md` |
| T00-AC-6 | Only approved packages are present in `pubspec.yaml`; no package beyond `TECH_STACK.md`. | `pubspec.yaml` diff |
| T00-AC-7 | No protected file changes except `pubspec.yaml`, which the owner approves as part of this plan. No CI file is created before the provider is known. | `git status` (once the repository exists) |

## 4. Decisions used (owner, December 1, 2026)

| Input | Used for | Still needed in the repository |
| --- | --- | --- |
| Package stack in `TECH_STACK.md` is approved | Dependency list | Record the approval in `TECH_STACK.md` and P-01 |
| Neutral Material 3 theme | Nothing in T-00 (no UI); noted for T-03 | Record under Q-029 |
| Polling every 15 seconds | Nothing in T-00; noted for T-05 | Record under Q-002 |
| Target devices and orientation | **Not answered** (placeholder text) | Q-001 |

## 5. Work split

### A. Unblocked once the documents are APPROVED

| Step | Work | Files |
| --- | --- | --- |
| A1 | Replace `flutter_lints` with `very_good_analysis` (dev); remove the unused `cupertino_icons`; fix the description. No runtime package is added here: T-01 adds `dio`, `logger` and `equatable` with its own protected change, so each task has one dependency story. Versions: latest stable compatible set, pinned by `pubspec.lock`. | `pubspec.yaml` (protected), `pubspec.lock`, `analysis_options.yaml` |
| A2 | Environment model and parser: `AppEnvironment` (`dev`, `staging`, `prod`), `AppConfig` with `fromMap` (testable) and `fromEnvironment()` (compile-time defines), the `/api/v1/driver` prefix, HTTPS enforcement, one `ConfigException`. | `lib/core/config/app_config.dart`, `test/core/config/app_config_test.dart` |
| A3 | Delete the counter sample; `main.dart` becomes bootstrap only; `app.dart` becomes a text-free placeholder that consumes `AppConfig` (used for the debug banner). | `lib/main.dart`, `lib/app.dart`, `test/app_test.dart`, delete `test/widget_test.dart` |
| A4 | Document the environment keys, the `--dart-define-from-file` invocation and the gate commands. | `README.md` |
| A5 | Create only the folders used by A2, A3 and T-01: `lib/core/config`, `test/core/config`. T-01 creates its own. | folders |

`test/widget_test.dart` is deleted because the code it tests (`MyApp`, the counter) is deleted. This is not editing a test to make a gate pass; the plan names it explicitly.

### B. Blocked: Q-001 (devices, minimum OS, orientation)

| Work | Why blocked |
| --- | --- |
| `android/app/build.gradle.kts` minimum SDK and target SDK | The document only says "tablets, Android and iOS". Leaving `flutter.minSdkVersion` is a choice, not an answer. |
| `ios/Runner` deployment target (`ios/Flutter/AppFrameworkInfo.plist`) | Same. |
| Orientation lock (`SystemChrome.setPreferredOrientations` + `android:screenOrientation` + iOS plist keys) | Orientation is part of Q-001. |
| `android/app` application id and iOS bundle id confirmation | The generated values are `com.cobrago.cobrago_driver`; nobody has approved them. |

These can be finished in a follow-up commit; A1–A5 do not depend on them.

### C. Blocked: CI provider and repository

`IMPLEMENTATION_ORDER.md` names "CI gate commands" but no provider, repository or remote exists. `AGENTS.md` makes CI files protected. The plan delivers the commands and the documentation only. The workflow file (`.github/workflows/…` or equivalent) waits for: provider name, repository, whether code generation runs in CI, and the signing story.

### D. Blocked: environment values

No document contains a `dev`, `staging` or `prod` base URL. The plan builds the mechanism and refuses to invent hosts, so no `config/*.json` file is created. Required keys, to be supplied by the owner: `APP_ENV`, `API_BASE_URL` (https origin only, no path).

## 6. Tests to write first, in order

Written before the corresponding code, failing for the right reason (a missing file or missing member), then the minimum code.

### Layer 1 — pure Dart (fastest, no Flutter binding)

`test/core/config/app_config_test.dart`

1. `"reads dev, staging and prod from the defines map"`
2. `"refuses a missing APP_ENV"`
3. `"refuses an unknown APP_ENV"`
4. `"refuses a missing API_BASE_URL"`
5. `"refuses an API_BASE_URL that is not HTTPS"`
6. `"normalises a trailing slash in API_BASE_URL"`
7. `"exposes the /api/v1/driver prefix exactly once"`

### Layer 2 — widget (Flutter binding)

`test/app_test.dart`

8. `"the app builds for a dev configuration without throwing"`
9. `"the debug banner is shown in dev and hidden in prod"`

No test may read `String.fromEnvironment`. `AppConfig.fromEnvironment()` is a one-line delegate to `fromMap`; it is exercised by `flutter run` with a defines file, not by a unit test. Risk noted in section 10.

### Checks that are commands, not tests

Format, analyze, test and coverage are gate commands (section 8). No script and no CI file are added in this task.

## 7. Files

Create:

- `lib/app.dart` (placeholder, no user-facing text; replaced by T-03)
- `lib/core/config/app_config.dart`
- `test/core/config/app_config_test.dart`
- `test/app_test.dart`

Change:

- `lib/main.dart` (bootstrap only)
- `pubspec.yaml` **(protected)**, `pubspec.lock`
- `analysis_options.yaml`
- `README.md`
- `delete test/widget_test.dart`

Blocked files, not touched in A:

- `android/app/build.gradle.kts`, `ios/Flutter/AppFrameworkInfo.plist`, `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist` (B)
- `.github/…` or any CI file (C, protected)
- `config/*.json` (D)

Protected files that must not change: `AGENTS.md`, `.agents/skills/**`, `lib/core/network/**`, `lib/core/error/**`, `lib/core/sync/**`, `lib/core/storage/**`, `DECISIONS.md` (agent may propose, never edit an APPROVED entry), all APPROVED documents.

## 8. Commands that prove done

```powershell
flutter pub get
dart format --set-exit-if-changed .
flutter analyze
flutter test --coverage
```

Expected: format makes no change; analyze "No issues found!"; tests green; `coverage/lcov.info` written.

Not runnable yet, and therefore not claimed: `flutter build apk`/`flutter build ios` with a defines file (blocked by D and B), and any CI run (C). The coverage floor is **not enforced** in this task: `TECH_STACK.md` section 5 asks T-00 to set it, but no approved tool parses `lcov.info` and no per-layer code exists yet to measure. See open question O-4.

## 9. API contract impact

None. T-00 touches no route. `API_CONTRACT_MAP.md` shape statuses are unaffected.

## 10. Risks

1. `AppConfig.fromEnvironment()` cannot be unit-tested, so a wrong define key would only fail at run time. Mitigation: the keys are documented in `README.md` and the error message names the key.
2. Strict lints will flag the existing sample code; the sample is deleted in the same task, so the gate is green at the end, not in the middle.
3. Changing `pubspec.yaml` is a protected-file change; without explicit owner approval of this plan, T-00 cannot start.
4. No git repository means there is no write-ahead commit trail and no `git status` gate; the final report must say so instead of pretending.
5. A placeholder `app.dart` is a temporary artefact. T-03 replaces it; nobody may build on it as if it were the app shell.

## 11. Open questions that block parts of this task

| ID | Question | Blocks | Proposal (not chosen) |
| --- | --- | --- | --- |
| O-1 | Q-001 is unanswered in the repository and was supplied as a placeholder: which tablets, which minimum Android/iOS versions, which orientation, and are both platforms in v1? | B | None; owner answer required. |
| O-2 | Which CI provider, which repository and remote, and does CI run code generation? No repository exists here. | C | None. |
| O-3 | What are the `dev`, `staging` and `prod` API base URLs, and are there non-secret keys a build must carry (for example a dispatch phone number)? | D | None. |
| O-4 | How is the coverage floor enforced, and what are the values? `TECH_STACK.md` proposes domain and Bloc 90 %, data 85 %, "set at T-00", but no approved tool reads `lcov.info`. | Final gate of every task | Run `--coverage` now, record the number, enforce with an approved tool once the owner picks one. |
| O-5 | Are generated files committed? (`TECH_STACK.md` section 4, "decide at T-00".) | A1, `.gitignore`, CI | None; it changes how CI and review work. |
| O-6 | Are the documents APPROVED, and is P-01 approved, so implement-task may start? Every file used here is DRAFT. | All of A | None. |
| O-7 | Is `PROJECT_DOCUMENTATION/05_IMPLEMENTATION_PLAN/tasks/` the agreed location for task files? No document names one. | File placement only | Keep it; move if the owner prefers. |

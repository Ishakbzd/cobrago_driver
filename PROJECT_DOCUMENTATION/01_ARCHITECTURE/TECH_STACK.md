# Driver app: technology stack

| Property | Value |
| --- | --- |
| ID | DRV-STACK |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT (every choice below is PROPOSED until the owner approves it, decision P-01) |

An agent may not add or upgrade a dependency that is not APPROVED here. Versions are not fixed in this document: at T-00 the latest stable versions compatible with each other are chosen and pinned by the lockfile. Updates need an owner label.

## 1. Platform

| Item | Choice | Status |
| --- | --- | --- |
| Language and framework | Dart and Flutter (stable channel) | Decided by the owner |
| Target devices | Tablets, Android and iOS; orientation and minimum versions | OPEN (Q-001) |
| Environments | `dev`, `staging`, `prod` through build-time defines (`--dart-define-from-file`), no flavor package | PROPOSED |

## 2. Packages

| Need | Package | Why | Considered, not chosen |
| --- | --- | --- | --- |
| State management | `flutter_bloc`, `bloc`, `bloc_concurrency`, `equatable` | Decided by the owner. `bloc_concurrency` gives droppable handlers for submit buttons. | |
| Navigation | `go_router` | Declarative routes and an auth guard | `auto_route` (more codegen) |
| Dependency injection | `get_it` | Simple, no codegen, easy to fake in tests | `injectable` (codegen), `provider` |
| HTTP | `dio` | Interceptors for auth, idempotency and envelope; multipart upload for the proof photo | `http` (no interceptors) |
| JSON | `json_annotation`, `json_serializable`, `build_runner` | Models are plain classes with generated parsing; entities stay hand-written | `freezed` (more generated code to maintain) |
| Local database | `drift` (with `sqlite3_flutter_libs`) | Typed queries; in-memory database for fast tests; used for the outbox and job cache | `sqflite` (untyped), `hive` (weak for ordered queues with state) |
| Secure storage | `flutter_secure_storage` | Token and driver id | |
| Preferences | `shared_preferences` | Non-secret UI preferences only | |
| Connectivity | `connectivity_plus` | Network interface changes as a hint; real reachability is proven by an API call | |
| Push | `firebase_core`, `firebase_messaging` | FCM is the decided provider (ADR-020) | |
| Foreground alerts | `flutter_local_notifications` | Only if an audible or visible in-app alert is wanted (Q-017) | |
| Camera | `image_picker` | Proof photo capture | `camera` (more code than needed) |
| Image compression | `flutter_image_compress` | Only if photo limits require it (Q-015) | |
| Location | `geolocator` | One position read at SOS time; no background location | |
| Permissions | `permission_handler` | Explain and request camera and location at the moment of use | |
| Phone and SMS links | `url_launcher` | `tel:` and `sms:` shortcuts | |
| Localization | `flutter_localizations`, `intl` (gen_l10n with ARB) | Official tooling; all text in ARB even though only English ships | |
| Time zones | `timezone` | Display in America/Iqaluit | |
| Unique ids | `uuid` | Idempotency keys and outbox ids | |
| Logging | `logger` (with a redacting output) | Levels and filters | `print` |

## 3. Development and test packages

| Need | Package |
| --- | --- |
| Unit and widget tests | `flutter_test` |
| Bloc tests | `bloc_test` |
| Mocks | `mocktail` |
| Dio stubbing | `http_mock_adapter` |
| Integration tests | `integration_test` |
| In-memory database for tests | `drift` with an in-memory executor |
| Lints | `very_good_analysis` (strict) |
| Code generation | `build_runner`, `json_serializable`, `drift_dev` |

## 4. Rules

- Generated files are committed only if the owner decides so (OPEN, decide at T-00); either way they are never edited by hand.
- No package that needs a server of our own, no analytics package, and no crash reporter until Q-018 is answered.
- No package that tracks location in the background.
- Any new package needs a short entry here: need, why, alternatives, license check.

## 5. Quality gate commands

`dart format --set-exit-if-changed .`, `flutter analyze` (no warnings), `flutter test --coverage`, and `flutter test integration_test` on a device or emulator before a release candidate. The coverage floor is proposed at T-00 (starting point: domain and Bloc 90 percent, data 85 percent).

## 6. UI toolkit

Material 3 is built into Flutter, so no UI kit package is added. `dynamic_color` (Material You wallpaper colors) is not adopted because the brand leads (Q-029). Design rules: `DESIGN_SYSTEM.md`.

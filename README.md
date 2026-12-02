# COBRAGO Driver

Tablet app for salaried COBRAGO drivers in Iqaluit. Flutter, Bloc, clean architecture, TDD.
The Laravel backend lives in another repository; its shape rules are in
`PROJECT_DOCUMENTATION/03_API/API_CONTRACT_MAP.md`.

Read `AGENTS.md` first, then `PROJECT_DOCUMENTATION/00_INDEX.md`.

## Build-time environments

Configuration is read only from compile-time defines. There is no flavor package.

Required keys:

| Key | Value |
| --- | --- |
| `APP_ENV` | `dev`, `staging` or `prod` |
| `API_BASE_URL` | an `https` origin only, with no path |

The app refuses to start when a key is missing, the environment is unknown or the URL
is not HTTPS. The API prefix `/api/v1/driver` is appended by `AppConfig`.

```powershell
flutter run --dart-define-from-file=config/dev.json
```

Environment files (`config/dev.json`, `config/staging.json`, `config/prod.json`) are not
in the repository yet: the host values are still undecided (T-00 split D). Create the
file locally with the two keys above until the owner supplies them.

## Quality gate

Run all four before reporting a task done:

```powershell
dart format --set-exit-if-changed .
flutter analyze
flutter test --coverage
```

The coverage floor is not enforced yet; see T-00 open question O-4.

## Layout

`lib/main.dart` is the bootstrap only. `lib/app.dart` is the app root (a placeholder
until T-03 adds the router, theme and localization). Shared code lives in `lib/core/`;
each feature is a vertical slice under `lib/features/`, created by its own task.
`test/` mirrors `lib/`.

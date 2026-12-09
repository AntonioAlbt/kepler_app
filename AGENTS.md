# AGENTS.md

Guidance for coding agents (and humans using them) working on this repository. It applies to all contributors.

## Project overview

The Kepler-App is the overview app for pupils, teachers and parents at the Johannes-Kepler-Gymnasium (JKG) in Chemnitz. It is a Flutter app for **Android and iOS only** (other platforms show "Gerät nicht unterstützt."). It is published on Google Play, the App Store, F-Droid and GitHub Releases, and is licensed under the GPLv3 (see `LICENSE`).

Main features: substitution and timetable plans (Indiware, `lib/tabs/hourtable/`), LernSax integration (mails, tasks, notifications and files, `lib/tabs/lernsax/`), school news and calendar (`lib/tabs/school/`), custom events, the meal ordering link, the Foucault pendulum page, the Android home screen widget, and settings.

The app UI is **German**. All user-facing text must be in German.

## Tooling and commands

- Use the **current stable Flutter**. The CI workflows pin versions, but they are updated to follow stable, not the other way round. Keep code compatible with the SDK constraint in `pubspec.yaml`.
- `flutter pub get` installs dependencies.
- `flutter analyze` must pass with no issues. CI runs it on every push and PR to `main`.
- `flutter run` runs a debug build. Build constants are passed with `--dart-define=<name>=<value>` (see below).

### Build constants (`lib/build_vars.dart`)

| Name | Meaning | Default |
| --- | --- | --- |
| `beta` | Shows "BETA-VERSION" on the loading screen | `kDebugMode` |
| `debug_features` | Enables debug UI (e.g. intro skipping, debug buttons on home) | `kDebugMode` |
| `creds_debug` | Logs changes to stored credentials (lengths only, never values) | `false` |
| `logup_host` | Host for VLANT-LogUp log upload; `null` disables upload | none |
| `dynamic_data_host` | Host for dynamic data (`lib/libs/dynamic_data.dart`); `null` disables it | none |

Gate any debug-only UI or behavior behind `kDebugFeatures`. Do not hard-code values for `logup_host` or `dynamic_data_host`.

## Repository layout

- `lib/main.dart`: entry point, startup sequence, `MultiProvider` setup, the global scaffold key
- `lib/navigation.dart`: all navigation entries (`NavEntryData`) and page ID classes (`PageIDs`, `StuPlanPageIDs`, `LernSaxPageIDs`, ...)
- `lib/libs/`: shared logic, including API clients (`lernsax.dart`, `indiware.dart`), persistence (`state.dart`, `preferences.dart`, `filesystem.dart`), `logging.dart`, `notifications.dart`, background `tasks.dart`, `snack.dart`, `proxy.dart`, `dynamic_data.dart`, `custom_events.dart`, and shared `widgets.dart`
- `lib/tabs/`: one file or folder per top-level page; bigger areas have their own `*_data.dart` state class and a `pages/` folder
- `lib/changelog.dart`: in-app "Neue Funktionen!" dialog entries
- `android/app/src/main/kotlin/.../widgets/`: native Android home screen widget (fed through the `home_widget` package)
- `ios/Runner/AppDelegate.swift`: iOS background fetch setup; `ios/ci_scripts/` is used by Xcode Cloud
- `xmlbeispiele/`: example Indiware XML responses, useful as reference data
- `lernsax_data/`: documentation and an example for the `Kepler-App-Daten.json` files that the app reads from LernSax
- `metadata/`: F-Droid store metadata (maintainers only)

## Architecture

### Startup

1. `main()` initializes logging and the Flutter error handler, then calls `preInitApp()`. That loads `SharedPreferences` and the user `Preferences`, so the loading screen can use the correct theme.
2. A global `HttpOverrides` applies the system proxy. This is required on school iPads on the school Wi-Fi.
3. `initializeApp()` runs during the loading screen. It loads all persisted state, registers the background task, fetches news, cleans up old caches and logs, updates the home widgets, and initializes dynamic data.
4. `calcUT()` in `main.dart` determines the `UserType` (pupil, teacher, parent, nobody) by validating the LernSax and Indiware credentials. The result is cached for about 23 hours, so the app also works offline.

### State and persistence

State classes are `ChangeNotifier`s provided app-wide through `provider`. Most extend `SerializableObject` from `enough_serialization` and store values in `attributes[...]` under string keys. Setters typically call a `_setSaveNotify(key, value)` helper that updates, notifies and saves.

| Class | Location | Persisted in |
| --- | --- | --- |
| `Preferences` | `lib/libs/preferences.dart` | SharedPreferences (JSON) |
| `InternalState` | `lib/libs/state.dart` | SharedPreferences (JSON) |
| `CredentialStore` | `lib/libs/state.dart` | `flutter_secure_storage` |
| `AppState` | `lib/libs/state.dart` | not persisted (RAM only) |
| `NewsCache` | `lib/tabs/school/news_data.dart` | file in the cache directory |
| `StuPlanData` | `lib/tabs/hourtable/ht_data.dart` | file |
| `LernSaxData` | `lib/tabs/lernsax/ls_data.dart` | file, writes guarded by a `Lock` |
| `CustomEventManager` | `lib/libs/custom_events.dart` | file |

The data persists on users' devices across app updates. You may rename or remove keys, or change stored structures, **only if you also migrate existing data** so that users upgrading from older versions keep working.

Credentials belong only in `CredentialStore`. Never log credential values.

### Navigation

Pages are defined as a tree of `NavEntryData` in `lib/navigation.dart`. The current location is `AppState.selectedNavPageIDs`, a path such as `["lernsax", "notifications"]`. Page IDs must contain **only lowercase letters**; a test checks this. Add new IDs to the matching `*PageIDs` class.

### UI helpers and conventions

- Show snackbars with `showSnackBar(...)` from `lib/libs/snack.dart`.
- `globalScaffoldContext` / `globalScaffoldState` exist for places without a suitable `BuildContext`. Keep their use to a minimum and prefer the local context.
- Log with `logDebug`, `logInfo`, `logWarn`, `logError` and `logCatch` from `lib/libs/logging.dart`, using a short sub-tag. Logs are stored on the device and users can upload them.
- **Form of address (Sie/Du):** the user picks their preferred form (`Preferences.preferredPronoun`). Whenever a text addresses the user directly, it must support both forms. Use `PronounBuilder((sie) => ...)` for widgets, `textGen: (sie) => ...` for snackbars and `descGen` for changelog entries. Neutral text without direct address needs no variant.

### Background work and platforms

- Android: `workmanager` registers a periodic task (`fetchTaskName`, `taskCallbackDispatcher` in `lib/libs/tasks.dart`).
- iOS: the OS schedules background fetch; the interval is configured in `AppDelegate.swift`.
- Not every feature has to be supported on both platforms. But the **Flutter-side architecture must not diverge** between platforms: if a feature exists on both, it must use the same Dart API, with platform differences hidden behind it.

### LernSax demo mode

If the LernSax login is `lernSaxDemoModeMail` (`jkgappdemo@jkgc.lernsax.de`, see `lib/libs/state.dart`), the LernSax functions in `lib/libs/lernsax.dart` return fake data instead of calling the API. Every new or changed LernSax feature **must behave sensibly in demo mode** (return plausible fake data, or disable the action with a hint).

## Code conventions

- Follow `flutter_lints` (`analysis_options.yaml`).
- **Comments:** write new explanatory comments in **German**, and only where the code is not self-explanatory. Leave existing English comments in place.
- **License header:** every new Dart file starts with the bilingual GPL header used in existing files (copy it from `lib/main.dart`). Put the actual author of the file in the copyright line, with the current year.
- **Dependencies:** you may add new, well-maintained packages from pub.dev when they are needed. Upgrade existing dependencies only after asking the maintainer.

## Verification

- Always run `flutter analyze` before finishing a change.
- Agents usually cannot run the app on a device. For important changes (UI flows, background tasks, notifications, widgets, platform-specific code, persistence or migrations), **ask the developer to test on a phone or emulator** and say what to check.

## Versioning and changelog

- The version is in `pubspec.yaml` (`version: <name>+<build>`).
- Do not bump the version unasked. **At the end of a larger change, suggest** a version bump to the developer.
- If the version is bumped for an important, user-visible change, add an entry to `versionChanges` in `lib/changelog.dart`, keyed by the new **build number**. Keep entries short and use `descGen` if the text addresses the user.

## Git workflow

- Never commit directly to `main`. Work on a feature branch and open a PR against `main`. The PR CI runs `flutter analyze` and builds a debug APK.
- Use Conventional Commits in English, e.g. `feat: add room filter to free rooms page`, `fix: crash when LernSax token expired`.

## External services

- You may contact the real services (LernSax, Indiware at `plan.kepler-chemnitz.de`, the school website and RSS) for **normal usage**, e.g. to inspect a response format. Do not spam them, run load tests or scrape them. The LernSax API only works with authentication.
- Never commit, print or paste credentials or tokens.

## Off-limits for agents

These are maintainer-only. Do not change them unless the maintainer explicitly asks:

- Release builds and store releases (Play Store, App Store, F-Droid, GitHub Releases)
- Android signing: `android/app/signing/` (`key.properties`, keystores). Never read or commit these files.
- Values for `logup_host` and `dynamic_data_host`
- The release parts of `.github/workflows/flutter.yml`, and the F-Droid `metadata/`

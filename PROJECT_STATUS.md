# Project status — Bare React Native iOS preparation

## Preserved application modules

- Home, Training, AI Coach, Analytics and Profile tabs
- Profile onboarding and editing
- Hero Pool and training schedule
- Situation Trainer, answer evaluation and error repetition
- Item Builder and Draft Trainer
- Training Dashboard and Pro Analytics
- OpenDota player/match integration and local cache
- MMR history and performance recommendations
- SQLite schema migration sequence v1–v4

## Native migration

| Area | Current setup |
|---|---|
| Runtime | React Native 0.88.1 |
| React | 19.3.0 |
| TypeScript | 5.9.2 |
| Navigation | React Navigation 7 |
| SQLite | OP-SQLite 19.0.6 behind the existing data API |
| Build | React Native Community CLI 20 + CocoaPods + Xcode |
| EAS / Expo | Removed from the app and build configuration |
| Bundle ID | `com.dotaprolab.mobile` |
| CI output | Unsigned iOS IPA |

## Build support

- `.github/workflows/ios-ipa.yml` is the active unsigned iOS IPA workflow and is included in the ZIP.
- `docs/github/ios-ipa.yml` is an identical reference copy of the active workflow.
- `scripts/prepare-ios-native.sh` creates a Bare React Native native iOS shell on macOS. It does not invoke Expo or EAS.
- `scripts/validate-sql-migrations.py` executes migrations v1–v4 against a temporary SQLite database and checks expected tables and per-account match isolation.
- `.gitignore` excludes the generated `ios/` and `android/` directories, dependencies, signing material and local build output.

## Checks performed in this preparation environment

- Package manifest JSON parsing: pass.
- Native generation script Bash syntax: pass.
- SQL migrations v1–v4: pass with the included Python/SQLite verifier (18 expected tables and account-scoped match key).
- Asset file types and dimensions: pass (both app icon and splash artwork are 1024×1024 PNG files).
- Workflow YAML structure and embedded shell syntax: checked before repacking.
- ZIP integrity: checked after archive creation.

## Not verified here

- A complete npm dependency installation and TypeScript check against the installed package declarations. The attempt to install dependencies in this environment timed out, so no successful `tsc --noEmit` result is claimed.
- Native iOS project generation on macOS.
- CocoaPods installation or Xcode archive.
- IPA creation on a GitHub macOS runner or launch on a physical iPhone.

The first successful GitHub macOS Actions run is the first end-to-end native build verification. If it fails, the workflow uploads per-step logs so the failing command can be identified instead of guessing from the final exit code.

## Database upgrade note

The v1–v4 schema and database filename are retained. Expo SQLite and OP-SQLite can resolve their database file paths differently; migration of data from an already-installed Expo binary is not guaranteed by filename alone. Back up any existing on-device database before installing a Bare React Native build over it.

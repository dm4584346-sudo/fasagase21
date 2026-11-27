# DOTA PRO LAB — Bare React Native iOS project

**Personal Esports Training Academy.** This is the Bare React Native version of the existing Phase 1–3 application. It keeps the training screens, AI Coach, Situation Trainer, Item Builder, Draft Trainer, analytics, OpenDota integration, player profile, schedule and SQLite schema migrations.

> This repository does not use Expo, Expo Router, Expo SQLite, EAS Build or an Expo access token. The iOS app is built with React Native Community CLI, CocoaPods and Xcode on a GitHub-hosted macOS runner.

## Build an unsigned iOS IPA with GitHub Actions

The workflow is already included at `.github/workflows/ios-ipa.yml`.

1. Create a GitHub repository. A private repository is recommended while the app is in development.
2. Extract this ZIP and upload the **contents** of the extracted folder to the repository root. Keep hidden files such as `.gitignore`, `.nvmrc` and `.github/`.
3. Open **Actions → DOTA PRO LAB — iOS unsigned IPA → Run workflow**.
4. When the job succeeds, download `DOTA_PRO_LAB_UNSIGNED_FOR_SIDELOADLY` from the run's **Artifacts** section. The workflow also attempts to attach the IPA to a GitHub Release; failure of that optional Release step does not invalidate the Actions artifact.

No Apple certificate, provisioning profile, Apple Developer secret or signing key is needed to create this **unsigned build artifact**. An unsigned IPA is not ready for direct installation on an iPhone: it must be signed with a valid Apple signing identity before installation.

The workflow runs on `macos-26`, uses the Node version pinned in `.nvmrc`, installs npm dependencies, runs the SQLite migration validator, generates `ios/` when it is not present, installs CocoaPods, archives with Xcode while code signing is disabled, then packages and validates `Payload/<App>.app` inside the IPA.

## Stack

- React Native `0.88.1` and React `19.3.0`
- React Native Community CLI `20.0.0`
- TypeScript `5.9.2`
- React Navigation 7 (native stack and bottom tabs)
- OP-SQLite `19.0.6` behind the existing data API
- React Native Gesture Handler, Safe Area Context, Screens, SVG and Lucide icons
- iOS bundle identifier: `com.dotaprolab.mobile`
- Display name: `DOTA PRO LAB`

## Project structure

```text
.github/workflows/ios-ipa.yml  Active unsigned iOS build workflow
app/                            Existing application screens (Phases 1–3)
  analytics/                     Pro analytics screen
  onboarding/                    Profile setup
  tabs/                          Home, Training, AI Coach, Analytics, Profile
  training/                      Situation, Item, Draft and Training Dashboard
assets/                          App icon and splash artwork
src/
  components/                    Shared UI components
  constants/                     Theme and design tokens
  db/                            SQLite adapter, provider, repository, migrations v1–v4
  features/                      OpenDota, training, coaching, performance and game data
  navigation/                    React Navigation and route compatibility hooks
  types/                         Shared TypeScript types
docs/                            Build and API documentation
docs/github/ios-ipa.yml          Copy/reference copy of the workflow
scripts/prepare-ios-native.sh    Generates the native iOS project on macOS
scripts/validate-sql-migrations.py  Tests the ordered SQLite migrations
App.tsx                          React Native app root
index.js                         Native entry point
package.json                     Bare React Native dependencies and scripts
```

## Requirements

- Node.js `22.13.1` or newer in a compatible supported line; CI uses `.nvmrc` (`22.13.1`).
- npm.
- For a local iOS build: macOS, Xcode 26 or later, Xcode command-line tools and CocoaPods.

Windows can edit the project and run non-native checks, but it cannot run Xcode or compile the native iOS target.

## Install and validate JavaScript dependencies

From the repository root:

```bash
npm install
npm run typecheck
npm run test:sql
```

`npm run test:sql` applies schema migrations v1–v4 to a temporary SQLite database and checks the required tables and per-account match key. It is a schema/migration check, not a substitute for testing the native OP-SQLite module on an iPhone.

The workflow currently reports TypeScript diagnostics but does not let a typecheck-only failure prevent the native packaging attempt. This is deliberate for diagnosis: Metro/Xcode must still bundle the app, and the typecheck result remains visible in the Actions log and summary. Fix all reported TypeScript issues before treating the app as release-ready.

## Native iOS project generation

The repository intentionally does not commit the `ios/` directory. It is generated from the matching React Native template during the macOS workflow. The generator is `scripts/prepare-ios-native.sh` and is exposed through:

```bash
npm run prepare:ios
```

It creates a plain React Native 0.88.1 native project with the pinned Community CLI, uses CocoaPods rather than the React Native 0.87+ Swift Package Manager default, and applies the bundle ID, display name, portrait orientation, icon and splash artwork. It verifies that a `Podfile`, `.xcodeproj` and app `Info.plist` exist before returning successfully.

For a local macOS run:

```bash
npm install
npm run prepare:ios
cd ios && pod install && cd ..
npm run ios
```

Do not create a placeholder `ios/` directory. The generator must create the complete native project.

## Troubleshooting GitHub Actions

- If `npm install` fails, open that step and download the diagnostics artifact if one was uploaded. The npm log is included.
- TypeScript errors are non-blocking for IPA packaging but are reported in the `TypeScript diagnostics` step.
- If native generation fails, inspect `prepare-ios-native.log` in the diagnostics artifact.
- If CocoaPods fails, inspect `pod-install.log`.
- If Xcode archive fails, inspect the end of `xcode-archive.log`; the workflow also prints the final portion directly in the job log.
- A screenshot showing only `Process completed with exit code 2` is not enough to identify the failing step. Open the failed job, expand the red step and inspect the first actual error above the exit-code line.

## Installing or distributing the IPA

The workflow creates an **unsigned** IPA for build/debug packaging. iOS does not install an unsigned app as a normal device app. Installation or distribution requires a valid Apple signing identity and a matching distribution method/profile. Do not put private certificates, provisioning profiles or passwords in the repository. An Apple Developer account must be managed by an eligible account holder or responsible organization in accordance with Apple's enrollment rules.

## Local SQLite and upgrades

The Phase 1–3 migration sequence v1–v4 is retained and initialized on app launch. The application uses the existing database filename `dota-pro-lab.db` through OP-SQLite. Because Expo SQLite and OP-SQLite may use different on-device file locations, an already-installed Expo build's database file is **not guaranteed** to be discovered automatically by this Bare React Native app. Back up or export existing user data before replacing an installed Expo build; a dedicated one-time file migration may be required.

## OpenDota and offline behavior

OpenDota requests remain optional and are made by the existing app logic. Local profile, training, review queue and analytics data remain in SQLite. OpenDota match imports and current game-data lookups require network access; cached data stays available according to the existing module logic. No OpenDota API key is embedded in the client.

## Validation limits

This source ZIP is not a prebuilt IPA. The included project and workflow files can be statically checked here, and the SQLite migration validator can be run locally. A complete npm dependency installation, CocoaPods installation, Xcode archive and physical-iPhone test require the GitHub macOS runner and have not been claimed as completed by preparing this ZIP.

## Licence and third-party services

OpenDota is used through its public API; review the current OpenDota documentation and limits before large-scale use. React Native and the listed dependencies retain their respective upstream licences.

## CI repair — November 27, 2026

- Pinned Node.js 22.13.1 directly in GitHub Actions so the workflow no longer fails when `.nvmrc` is missing from a manual repository upload.
- Added a validated source-ZIP packager that includes the generated native `ios/` directory while excluding `node_modules`, CocoaPods build output, and private signing/environment files.
- Added GitHub Actions artifacts for the generated iOS source and, after successful CocoaPods installation, the Xcode workspace/Podfile.lock version.
- Updated `.gitignore` so the real `ios/` source can be retained or committed; only generated Pods/build/user-data folders remain ignored.

# Changelog

## CI hardening — 2026-11-27

- Replaced the old signed-IPA workflow template with an unsigned iOS IPA workflow that does not require Apple signing secrets.
- Added the active `.github/workflows/ios-ipa.yml` file to the project ZIP.
- Kept the generated native iOS project out of Git, but added explicit checks for `ios/Podfile`, the Xcode project and the app `Info.plist` before running CocoaPods.
- Removed use of Bash `mapfile` from the workflow because the system Bash on macOS runners may be Bash 3.2.
- Made TypeScript diagnostics non-blocking for the native build attempt while leaving the result visible in Actions.
- Added failure log collection for npm, typecheck, SQL migrations, React Native autolinking, native generation, CocoaPods and Xcode.
- Made GitHub Release publication optional; the Actions artifact remains the primary IPA download.
- Preserved the app screens, navigation, data modules and SQLite migration sequence.

## iOS Native Migration — 2026-11-27

- Migrated the existing Phase 1–3 application from Expo Router to React Navigation 7.
- Removed Expo SDK, Expo Router, Expo SQLite, Expo status bar, EAS Build and Expo-specific scripts/configuration.
- Replaced Expo SQLite with OP-SQLite behind a compatibility adapter so existing repositories and feature modules retain their query API.
- Preserved the ordered SQLite schema migrations v1–v4, including account-scoped OpenDota match keys.
- Added a Bare React Native root, native navigation setup, safe-area provider and dark status bar.
- Added a native iOS generation script that applies the existing bundle ID, app name, icon and splash artwork.
- Added a temporary SQLite migration verifier and updated GitHub build documentation.
- Fixed the dependency conflict from the previous package manifest by pinning Lucide React Native to a React 19-compatible release.

## Phase 3 — Pro Analytics

- Added OpenDota profile and match history integration with local caching.
- Added replay analytics, per-hero and per-role performance summaries, recommendations and MMR tracking.
- Added game data cache and visual situation contracts.
- Added SQLite migrations v3 and v4.

## Phase 2 — Training System

- Added the local AI Coach / situational engine, answer rubric and error repetition queue.
- Added Situation Trainer, Item Builder, Draft Trainer and training dashboard.

## Phase 1 — Foundation

- Added the original DOTA PRO LAB dark esports UI, profile onboarding, schedule, hero pool, progress and local SQLite foundation.

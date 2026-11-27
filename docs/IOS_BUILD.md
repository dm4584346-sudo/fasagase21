# Native iOS build (Bare React Native, no Expo / no EAS)

DOTA PRO LAB is a Bare React Native 0.88.1 application. Expo Router, Expo SQLite, Expo SDK and EAS Build are not part of the runtime or native build pipeline.

## Why the starter ZIP has no `ios/` directory

The uploaded starter archive does not contain a generated Xcode project. A real Bare React Native `ios/` directory is a complete native project (including `Podfile`, `.xcodeproj`, app delegate, plist files and Xcode resources), not an empty folder. This environment cannot download the pinned React Native template from npm or execute Xcode, so it would be unsafe to fabricate that directory. The macOS workflow generates it from the official matching React Native template and exports a separate ZIP artifact containing the real generated folder.

## Native shell generation

The repository deliberately does not commit the generated native `ios/` shell. The GitHub workflow creates it from the matching React Native template using the pinned React Native Community CLI 20.0.0. The generator applies:

- Bundle ID `com.dotaprolab.mobile`
- Display name `DOTA PRO LAB`
- Dark appearance and portrait orientation
- Existing 1024×1024 app icon and splash artwork
- CocoaPods integration (the CLI's Swift Package Manager default is disabled)

The generation command is:

```bash
npm install
npm run prepare:ios
```

A complete native project must contain `ios/Podfile`, one top-level `.xcodeproj`, and the app `Info.plist`. The workflow verifies these before invoking CocoaPods. After generation, the workflow packages the full source plus the actual `ios/` directory into `DOTA_PRO_LAB_SOURCE_WITH_IOS`. This artifact is uploaded before CocoaPods, so it remains available even if a later native step fails. After successful CocoaPods installation, a second ZIP artifact (`DOTA_PRO_LAB_SOURCE_WITH_IOS_WORKSPACE`) includes the workspace and `Podfile.lock`.

## GitHub Actions unsigned IPA

The active workflow is `.github/workflows/ios-ipa.yml`. It runs on `macos-26`, installs the explicitly pinned Node.js 22.13.1 (the workflow does not depend on `.nvmrc` being present in GitHub), installs npm packages, runs the SQLite migration validator, generates the iOS project if it is absent, installs CocoaPods, discovers the workspace/scheme, and builds an unsigned Release archive with Xcode.

The source ZIP artifacts are uploaded independently from the IPA build. The app bundle is then packaged into an IPA with the required `Payload/<App>.app` structure. The resulting `DOTA_PRO_LAB_UNSIGNED.ipa` is uploaded as the `DOTA_PRO_LAB_UNSIGNED_FOR_SIDELOADLY` Actions artifact. Publishing a GitHub Release is a separate optional step.

No Apple signing secrets are required to create this unsigned artifact. An unsigned IPA is not ready for direct installation on an iPhone; signing with a valid Apple signing identity and an appropriate distribution profile is required before installation.

## Local macOS build

```bash
npm install
npm run prepare:ios
cd ios && pod install && cd ..
npm run ios
```

Requirements: Node.js 22.13.1 or later in a supported line, Xcode 26 or later, Xcode command-line tools and CocoaPods.

## Diagnostics

The workflow preserves logs for npm installation, typecheck, SQL migrations, React Native autolinking, native-project generation, CocoaPods and Xcode. If a job fails, it uploads the available logs as `DOTA_PRO_LAB_IOS_DIAGNOSTICS_<run>_<attempt>`. Open the first failed step in the Actions job and identify the first actual error; the final exit code alone does not identify the failing command.

The TypeScript check is intentionally non-blocking so a typecheck-only issue does not prevent the workflow from attempting a native build. It remains visible as a failed diagnostic step and must be corrected before considering the app release-ready. The SQL migration check remains blocking.

## Data note

Migrations v1–v4 remain in `src/db/schema.ts`. OP-SQLite uses the same logical database filename, but a previous Expo SQLite install may have stored its database file at a different path. Back up existing on-device data before replacing an installed Expo version.

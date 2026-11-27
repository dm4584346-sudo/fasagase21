# GitHub upload — unsigned iOS IPA (Windows, no local Xcode)

You do not need Xcode, Expo or EAS on your Windows computer. GitHub Actions runs the native build on a macOS runner.

## 1. Create a repository

1. On GitHub, create a repository. Choose Private while the app is unreleased.
2. You can leave the repository empty, or use the repository you already created.

## 2. Upload the extracted project contents

1. Download and extract this ZIP on Windows.
2. In File Explorer, enable **View → Show → Hidden items**. This makes `.gitignore` and `.github/` visible. `.nvmrc` is optional; the workflow pins Node directly.
3. Upload the **contents** of the extracted project folder to the repository root. Do not upload the ZIP as a single file and do not add an extra parent folder.
4. Confirm that the repository root contains `App.tsx`, `index.js`, `package.json`, `app/`, `src/`, `assets/`, `scripts/` and `.github/workflows/ios-ipa.yml`.
5. The starter ZIP does not contain the generated `ios/` project. The workflow generates the real Bare React Native iOS project on macOS. After generation it uploads a separate `DOTA_PRO_LAB_SOURCE_WITH_IOS` artifact that is a ZIP of the complete project with the actual `ios/` folder. After CocoaPods succeeds it also uploads `DOTA_PRO_LAB_SOURCE_WITH_IOS_WORKSPACE`, which additionally contains the generated Xcode workspace and `Podfile.lock`.

## 3. Run the workflow

1. Open the repository's **Actions** tab.
2. Select **DOTA PRO LAB — iOS unsigned IPA**.
3. Press **Run workflow**, choose the branch (normally `main`) and start it.
4. Open the run to see the individual steps. Do not use the summary's generic `exit code 2` line to guess the cause; expand the failed step and read its first actual error.

## 4. Download the output

After a run reaches native-project generation, open the run's **Artifacts** section.

- Download `DOTA_PRO_LAB_SOURCE_WITH_IOS` to get a ZIP containing the full source and real `ios/` folder, even if a later CocoaPods/Xcode step fails.
- Download `DOTA_PRO_LAB_SOURCE_WITH_IOS_WORKSPACE` if available; it also includes the CocoaPods-generated workspace and `Podfile.lock`.
- Download `DOTA_PRO_LAB_UNSIGNED_FOR_SIDELOADLY` after a successful build to get the unsigned IPA.

The workflow may also publish the IPA as a GitHub Release asset. That step is optional; the Actions artifact is the primary output.

## 5. Important signing note

The workflow deliberately disables Xcode code signing and produces an **unsigned** IPA. No Apple certificate or provisioning-profile secrets are needed for this build. An unsigned IPA is not directly installable on an iPhone; a valid Apple signing identity and appropriate provisioning method are required before device installation. Never commit private certificates, provisioning profiles or passwords to the repository.

## 6. If a run fails

The workflow uploads a diagnostics artifact when a job fails. It contains available logs such as:

- `npm-install.log`
- `typecheck.log`
- `sql-migrations.log`
- `prepare-ios-native.log`
- `pod-install.log`
- `xcode-archive.log`

Use the first actual error in the failing step or its matching log, not only the final `Process completed with exit code ...` message.

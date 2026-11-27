#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK_ROOT="${RUNNER_TEMP:-${TMPDIR:-/tmp}}"
SCAFFOLD_DIR="$WORK_ROOT/dota-pro-lab-native-scaffold"
IOS_DIR="$ROOT_DIR/ios"
LOG_FILE="$WORK_ROOT/prepare-ios-native.log"
BUNDLE_ID="com.dotaprolab.mobile"

mkdir -p "$WORK_ROOT"
: > "$LOG_FILE"

fail() {
  echo "::error::$*" | tee -a "$LOG_FILE" >&2
  echo "---- Native generation log (last 100 lines) ----" >&2
  tail -n 100 "$LOG_FILE" >&2 || true
  exit 1
}

trap 'status=$?; echo "::error::prepare-ios-native.sh failed at line ${LINENO} (exit ${status}): ${BASH_COMMAND}" >&2; tail -n 100 "$LOG_FILE" >&2 || true; exit "$status"' ERR

cd "$ROOT_DIR"

[[ "$(uname -s)" == "Darwin" ]] || fail "Native iOS project generation must run on macOS."
command -v xcodebuild >/dev/null 2>&1 || fail "xcodebuild is not available on this runner."
command -v node >/dev/null 2>&1 || fail "Node.js is not available."
[[ -f package.json ]] || fail "package.json is missing from $ROOT_DIR."
[[ -d node_modules/react-native ]] || fail "React Native is not installed. Run npm install before prepare:ios."

RN_VERSION="$(node -p "require('./package.json').dependencies['react-native'] || ''")"
CLI_VERSION="$(node -p "require('./package.json').devDependencies['@react-native-community/cli'] || ''")"
[[ -n "$RN_VERSION" ]] || fail "react-native is not pinned in package.json."
[[ -n "$CLI_VERSION" ]] || fail "@react-native-community/cli is not pinned in devDependencies."

# Never destroy a complete native project. The workflow calls this script only
# when ios/ is absent, but this also makes manual/local invocations safer.
if [[ -d "$IOS_DIR" ]]; then
  EXISTING_PROJECT="$(find "$IOS_DIR" -maxdepth 1 -type d -name '*.xcodeproj' -print -quit)"
  if [[ -f "$IOS_DIR/Podfile" && -n "$EXISTING_PROJECT" && -f "$EXISTING_PROJECT/project.pbxproj" ]]; then
    echo "A valid native iOS project already exists at $IOS_DIR; leaving it unchanged." | tee -a "$LOG_FILE"
    exit 0
  fi
  if [[ "${CI:-}" == "true" ]]; then
    echo "Removing an incomplete generated ios/ directory in CI." | tee -a "$LOG_FILE"
    rm -rf "$IOS_DIR"
  else
    fail "ios/ exists but is incomplete. Back it up or remove it deliberately, then rerun."
  fi
fi

rm -rf "$SCAFFOLD_DIR"
mkdir -p "$WORK_ROOT"

echo "Project root: $ROOT_DIR" | tee -a "$LOG_FILE"
echo "React Native version: $RN_VERSION" | tee -a "$LOG_FILE"
echo "React Native Community CLI version: $CLI_VERSION" | tee -a "$LOG_FILE"
echo "Generating a Bare React Native iOS shell (Expo/EAS are not used)." | tee -a "$LOG_FILE"

# RN 0.87+ defaults to Swift Package Manager on macOS. This project explicitly
# uses CocoaPods, so --skip-spm is required and --install-pods false postpones
# pod installation to the dedicated workflow step.
if ! CI=true npx --yes "@react-native-community/cli@${CLI_VERSION}" init DotaProLab \
  --version "$RN_VERSION" \
  --directory "$SCAFFOLD_DIR" \
  --package-name "$BUNDLE_ID" \
  --title "DOTA PRO LAB" \
  --skip-install \
  --skip-git-init \
  --skip-spm \
  --install-pods false \
  --pm npm 2>&1 | tee -a "$LOG_FILE"; then
  fail "React Native Community CLI failed to generate the native scaffold."
fi

[[ -d "$SCAFFOLD_DIR/ios" ]] || fail "CLI completed without creating $SCAFFOLD_DIR/ios."
[[ -f "$SCAFFOLD_DIR/ios/Podfile" ]] || fail "Generated native scaffold has no ios/Podfile."
SCAFFOLD_XCODEPROJ="$(find "$SCAFFOLD_DIR/ios" -maxdepth 1 -type d -name '*.xcodeproj' -print -quit)"
[[ -n "$SCAFFOLD_XCODEPROJ" ]] || fail "Generated native scaffold has no top-level .xcodeproj."
[[ -f "$SCAFFOLD_XCODEPROJ/project.pbxproj" ]] || fail "Generated Xcode project is missing project.pbxproj."

cp -R "$SCAFFOLD_DIR/ios" "$IOS_DIR"

APP_DIR="$IOS_DIR/DotaProLab"
[[ -d "$APP_DIR" ]] || fail "Expected generated app directory $APP_DIR was not found."

INFO_PLIST="$APP_DIR/Info.plist"
if [[ ! -f "$INFO_PLIST" ]]; then
  INFO_PLIST="$(find "$APP_DIR" -maxdepth 4 -type f -name Info.plist -print -quit)"
fi
[[ -n "$INFO_PLIST" && -f "$INFO_PLIST" ]] || fail "Could not locate the generated app Info.plist."

/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID" "$INFO_PLIST" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string $BUNDLE_ID" "$INFO_PLIST"
/usr/libexec/PlistBuddy -c 'Set :CFBundleDisplayName DOTA PRO LAB' "$INFO_PLIST" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c 'Add :CFBundleDisplayName string DOTA PRO LAB' "$INFO_PLIST"
/usr/libexec/PlistBuddy -c 'Set :UIUserInterfaceStyle Dark' "$INFO_PLIST" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c 'Add :UIUserInterfaceStyle string Dark' "$INFO_PLIST"

/usr/libexec/PlistBuddy -c 'Delete :UISupportedInterfaceOrientations' "$INFO_PLIST" 2>/dev/null || true
/usr/libexec/PlistBuddy -c 'Add :UISupportedInterfaceOrientations array' "$INFO_PLIST"
/usr/libexec/PlistBuddy -c 'Add :UISupportedInterfaceOrientations:0 string UIInterfaceOrientationPortrait' "$INFO_PLIST"

ASSET_CATALOG="$APP_DIR/Images.xcassets"
mkdir -p "$ASSET_CATALOG/AppIcon.appiconset" "$ASSET_CATALOG/SplashLogo.imageset"
[[ -f "$ROOT_DIR/assets/icon.png" ]] || fail "assets/icon.png is missing."
[[ -f "$ROOT_DIR/assets/splash.png" ]] || fail "assets/splash.png is missing."
cp "$ROOT_DIR/assets/icon.png" "$ASSET_CATALOG/AppIcon.appiconset/icon.png"
cp "$ROOT_DIR/assets/splash.png" "$ASSET_CATALOG/SplashLogo.imageset/splash.png"

cat > "$ASSET_CATALOG/AppIcon.appiconset/Contents.json" <<'JSON'
{
  "images": [
    {
      "filename": "icon.png",
      "idiom": "universal",
      "platform": "ios",
      "size": "1024x1024"
    }
  ],
  "info": { "author": "xcode", "version": 1 }
}
JSON

cat > "$ASSET_CATALOG/SplashLogo.imageset/Contents.json" <<'JSON'
{
  "images": [
    { "filename": "splash.png", "idiom": "universal" }
  ],
  "info": { "author": "xcode", "version": 1 }
}
JSON

LAUNCH_STORYBOARD="$(find "$APP_DIR" -maxdepth 5 -type f -name LaunchScreen.storyboard -print -quit)"
if [[ -n "$LAUNCH_STORYBOARD" && -f "$LAUNCH_STORYBOARD" ]]; then
  cat > "$LAUNCH_STORYBOARD" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<document type="com.apple.InterfaceBuilder3.CocoaTouch.Storyboard.XIB" version="3.0" toolsVersion="23094" targetRuntime="iOS.CocoaTouch" propertyAccessControl="none" useAutolayout="YES" launchScreen="YES" initialViewController="launchViewController">
    <device id="retina6_12" orientation="portrait" appearance="dark"/>
    <dependencies>
        <deployment identifier="iOS"/>
        <plugIn identifier="com.apple.InterfaceBuilder.IBCocoaTouchPlugin" version="23084"/>
        <capability name="Safe area layout guides" minToolsVersion="9.0"/>
    </dependencies>
    <scenes>
        <scene sceneID="launchScene">
            <objects>
                <viewController id="launchViewController" sceneMemberID="viewController">
                    <view key="view" contentMode="scaleToFill" id="launchRootView">
                        <rect key="frame" x="0.0" y="0.0" width="393" height="852"/>
                        <autoresizingMask key="autoresizingMask" widthSizable="YES" heightSizable="YES"/>
                        <subviews>
                            <imageView clipsSubviews="YES" userInteractionEnabled="NO" contentMode="scaleAspectFit" image="SplashLogo" translatesAutoresizingMaskIntoConstraints="NO" id="launchLogo"/>
                        </subviews>
                        <viewLayoutGuide key="safeArea" id="launchSafeArea"/>
                        <color key="backgroundColor" red="0.020" green="0.020" blue="0.031" alpha="1" colorSpace="custom" customColorSpace="sRGB"/>
                        <constraints>
                            <constraint firstItem="launchLogo" firstAttribute="centerX" secondItem="launchRootView" secondAttribute="centerX" id="logo-center-x"/>
                            <constraint firstItem="launchLogo" firstAttribute="centerY" secondItem="launchRootView" secondAttribute="centerY" id="logo-center-y"/>
                            <constraint firstItem="launchLogo" firstAttribute="width" constant="320" id="logo-width"/>
                            <constraint firstItem="launchLogo" firstAttribute="height" constant="320" id="logo-height"/>
                        </constraints>
                    </view>
                </viewController>
                <placeholder placeholderIdentifier="IBFirstResponder" id="launchFirstResponder" userLabel="First Responder" sceneMemberID="firstResponder"/>
            </objects>
        </scene>
    </scenes>
    <resources>
        <image name="SplashLogo" width="1024" height="1024"/>
    </resources>
</document>
XML
fi

FINAL_XCODEPROJ="$(find "$IOS_DIR" -maxdepth 1 -type d -name '*.xcodeproj' -print -quit)"
[[ -f "$IOS_DIR/Podfile" ]] || fail "Final ios/Podfile is missing after copying the scaffold."
[[ -n "$FINAL_XCODEPROJ" && -f "$FINAL_XCODEPROJ/project.pbxproj" ]] || fail "Final .xcodeproj is missing after copying the scaffold."

GENERATED_BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$INFO_PLIST")"
[[ "$GENERATED_BUNDLE_ID" == "$BUNDLE_ID" ]] || fail "Unexpected generated bundle ID: $GENERATED_BUNDLE_ID."

echo "Native iOS project generated successfully at $IOS_DIR" | tee -a "$LOG_FILE"
echo "Podfile: $IOS_DIR/Podfile" | tee -a "$LOG_FILE"
echo "Xcode project: $FINAL_XCODEPROJ" | tee -a "$LOG_FILE"
echo "Bundle identifier: $BUNDLE_ID" | tee -a "$LOG_FILE"
echo "App display name: DOTA PRO LAB" | tee -a "$LOG_FILE"

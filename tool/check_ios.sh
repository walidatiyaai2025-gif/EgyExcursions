#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
test "$(uname -s)" = Darwin || { echo "Run on macOS with Xcode and CocoaPods."; exit 1; }
xcodebuild -version
sdk="$(xcrun --sdk iphoneos --show-sdk-version)"
test "${sdk%%.*}" -ge 26 || { echo "Install the iOS 26 SDK or newer."; exit 1; }
pod --version
flutter --version
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub
for path in ios/Runner/{Info.plist,PrivacyInfo.xcprivacy,Runner.entitlements} ios/Runner.xcodeproj/project.pbxproj; do
  plutil -lint "$path"
done
(cd ios && pod install)
flutter build ios --release --no-codesign --no-pub
app=build/ios/iphoneos/Runner.app
test -f "$app/PrivacyInfo.xcprivacy"
test -f "$app/Assets.car"
plutil -lint "$app/PrivacyInfo.xcprivacy"
plutil -extract CFBundleIdentifier raw "$app/Info.plist"
plutil -extract CFBundleShortVersionString raw "$app/Info.plist"
plutil -extract CFBundleVersion raw "$app/Info.plist"
echo "Unsigned device build passed. Signing and App Store validation are separate."

#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Use two dedicated simulator UDIDs to avoid capturing personal data.
phone="${1:?Pass the UDID of a 6.9 inch iPhone simulator}"
tablet="${2:?Pass the UDID of a 13 inch iPad simulator}"
flutter pub get --enforce-lockfile
flutter build ios --simulator --debug --no-pub
mkdir -p build/store-screenshots
capture() {
  local device="$1" label="$2" path="build/store-screenshots/$2.png"
  xcrun simctl bootstatus "$device" -b
  xcrun simctl install "$device" build/ios/iphonesimulator/Runner.app
  xcrun simctl launch "$device" com.egyexcursions.app
  open -a Simulator
  read -r -p "On $label, wait for tours to load, confirm no personal data is visible and press Return. " confirm
  xcrun simctl io "$device" screenshot "$path"
  sips -g pixelWidth -g pixelHeight "$path"
}
capture "$phone" iPhone
capture "$tablet" iPad

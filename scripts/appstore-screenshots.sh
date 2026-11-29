#!/bin/sh
# Regenerates the 6.9" App Store screenshots in docs/appstore/ from made-up data, on a throwaway simulator.
set -eu
cd "$(dirname "$0")/.."

bundle=fr.famelart.nosmoketracker
udid=$(xcrun simctl create nosmoke-store "iPhone 18 Pro Max")
trap 'xcrun simctl shutdown "$udid" >/dev/null 2>&1; xcrun simctl delete "$udid"' EXIT

xcodegen generate >/dev/null
xcodebuild -project NoSmoke.xcodeproj -scheme NoSmoke -destination "id=$udid" \
    -derivedDataPath build/screenshots CODE_SIGN_IDENTITY=- build -quiet
xcrun simctl bootstatus "$udid" -b >/dev/null
xcrun simctl install "$udid" build/screenshots/Build/Products/Debug-iphonesimulator/NoSmoke.app
xcrun simctl status_bar "$udid" override --time 9:41 --batteryState charged --batteryLevel 100

state=build/screenshots/state.json
python3 scripts/demo-state.py > "$state"
for dir in "$(xcrun simctl get_app_container "$udid" $bundle data)/Documents" \
           "$(xcrun simctl get_app_container "$udid" $bundle group.$bundle)"; do
    cp "$state" "$dir/state.json"
done

i=0
for name in today cravings journal plan; do
    xcrun simctl launch --terminate-running-process "$udid" $bundle -tab $i -screenshots YES -AppleLanguages "(fr)" -AppleLocale fr_FR >/dev/null
    sleep 10
    xcrun simctl io "$udid" screenshot "docs/appstore/$((i + 1))-$name.png"
    i=$((i + 1))
done

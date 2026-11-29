#!/bin/sh
# usage: release.sh [upload|export]   (export, the default, is the dry run: nothing is sent)
set -eu
cd "$(dirname "$0")/.."

mode=${1:-export}
case "$mode" in upload|export) ;; *) echo "mode must be upload or export" >&2; exit 2 ;; esac

out=build/release
rm -rf "$out" && mkdir -p "$out"

auth="-allowProvisioningUpdates"
if [ -n "${ASC_KEY_PATH:-}" ]; then
    auth="$auth -authenticationKeyPath $ASC_KEY_PATH -authenticationKeyID $ASC_KEY_ID -authenticationKeyIssuerID $ASC_ISSUER_ID"
fi

# shellcheck disable=SC2086
xcodebuild archive -project NoSmoke.xcodeproj -scheme NoSmoke -configuration Release \
    -destination generic/platform=iOS -archivePath "$out/NoSmoke.xcarchive" -derivedDataPath "$out/derived" \
    $auth ${DEVELOPMENT_TEAM:+DEVELOPMENT_TEAM=$DEVELOPMENT_TEAM} ${MARKETING_VERSION:+MARKETING_VERSION=$MARKETING_VERSION} ${BUILD_NUMBER:+CURRENT_PROJECT_VERSION=$BUILD_NUMBER}

cat > "$out/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key><string>app-store-connect</string>
    <key>destination</key><string>$mode</string>
    <key>signingStyle</key><string>automatic</string>
    <key>manageAppVersionAndBuildNumber</key><false/>
    <key>uploadSymbols</key><true/>
</dict>
</plist>
PLIST

# shellcheck disable=SC2086
xcodebuild -exportArchive -archivePath "$out/NoSmoke.xcarchive" -exportOptionsPlist "$out/ExportOptions.plist" \
    -exportPath "$out/export" $auth

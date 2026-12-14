#!/bin/bash
# Build Crate for iPhone and upload it to TestFlight. Run on a Mac with Xcode.
#
# One-time setup:
#   1. App Store Connect → Apps → + → New App, bundle id com.brianvia.crate.
#   2. App Store Connect → Users and Access → Integrations → App Store Connect API → new key (App Manager).
#      Save the .p8 file somewhere private.
#   3. Export these (e.g. in ~/.zshrc on the build Mac):
#        TEAM_ID=XXXXXXXXXX ASC_KEY_ID=XXXXXXXXXX ASC_ISSUER_ID=xxxxxxxx-... ASC_KEY_PATH=~/keys/AuthKey_XXXX.p8
#
# Then: ./testflight.sh   (each run gets a new build number from the clock)
set -euo pipefail
cd "$(dirname "$0")"
: "${TEAM_ID:?set TEAM_ID}" "${ASC_KEY_ID:?set ASC_KEY_ID}" "${ASC_ISSUER_ID:?set ASC_ISSUER_ID}" "${ASC_KEY_PATH:?set ASC_KEY_PATH}"

build=$(date +%Y%m%d%H%M)
out=build/testflight
auth=(-allowProvisioningUpdates -authenticationKeyPath "$ASC_KEY_PATH" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")
rm -rf "$out" && mkdir -p "$out"

xcodebuild archive -project Crate.xcodeproj -scheme Crate -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$out/Crate.xcarchive" \
  DEVELOPMENT_TEAM="$TEAM_ID" CURRENT_PROJECT_VERSION="$build" "${auth[@]}"

cat > "$out/ExportOptions.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>teamID</key><string>$TEAM_ID</string>
  <key>signingStyle</key><string>automatic</string>
</dict></plist>
EOF

xcodebuild -exportArchive -archivePath "$out/Crate.xcarchive" -exportOptionsPlist "$out/ExportOptions.plist" \
  -exportPath "$out" "${auth[@]}"
echo "Uploaded build $build. It shows up in TestFlight after Apple finishes processing (usually 5–15 min)."

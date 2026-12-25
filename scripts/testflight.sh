#!/bin/sh
# Builds Hushtap for iPhone and uploads it to TestFlight.
#   scripts/testflight.sh
#
# Uses the team's App Store Connect API key in ~/.appstoreconnect/mealbuddy.env
# (ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH): an Admin key, so Xcode can create
# the App IDs and profiles it needs. The build number is the date and time
# (yymmddHHMM), so it always goes up and nothing needs committing.
set -e
cd "$(dirname "$0")/.."

. "$HOME/.appstoreconnect/mealbuddy.env"
: "${ASC_KEY_ID:?}" "${ASC_ISSUER_ID:?}" "${ASC_KEY_PATH:?}"

out=$(mktemp -d)
build=$(date +%y%m%d%H%M)
auth="-allowProvisioningUpdates -authenticationKeyPath $ASC_KEY_PATH -authenticationKeyID $ASC_KEY_ID -authenticationKeyIssuerID $ASC_ISSUER_ID"

cat > "$out/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>teamID</key><string>46G83V99D9</string>
  <key>signingStyle</key><string>automatic</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
PLIST

echo "Archiving build $build (log: $out/archive.log)"
xcodebuild archive -project foqos.xcodeproj -scheme foqos -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$out/Hushtap.xcarchive" \
  CURRENT_PROJECT_VERSION="$build" $auth > "$out/archive.log" 2>&1 \
  || { grep -E 'error:|BUILD FAILED|ARCHIVE FAILED' "$out/archive.log" | head -40; exit 1; }

echo "Uploading (log: $out/export.log)"
xcodebuild -exportArchive -archivePath "$out/Hushtap.xcarchive" \
  -exportOptionsPlist "$out/ExportOptions.plist" -exportPath "$out/export" $auth \
  > "$out/export.log" 2>&1 || { grep -iE 'error' "$out/export.log" | head -40; exit 1; }

echo "Build $build uploaded. It shows in TestFlight once Apple has processed it (usually 5-15 minutes)."

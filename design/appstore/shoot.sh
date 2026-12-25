#!/bin/sh
# App Store screenshots off the Simulator, in the app's screenshot mode
# (Foqos/Utils/ShotMode.swift): demo profiles and a month of sessions, opened
# straight onto each screen. Writes design/appstore/raw/<n>-<name>.png at the
# 6.9" size (iPhone 17 Pro Max, 1320x2868); then run make_screenshots.sh.
#
#     sh design/appstore/shoot.sh            # build, install, shoot
#     sh design/appstore/shoot.sh --no-build
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
DEVICE=${DEVICE:-"iPhone 17 Pro Max"}
SIM=$(xcrun simctl list devices available | grep "    $DEVICE (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
BID=com.js.hushtap
DERIVED="${TMPDIR:-/tmp}/hushtap-shots"
OUT="$HERE/raw"
mkdir -p "$OUT"

xcrun simctl boot "$SIM" 2>/dev/null || true
open -a Simulator
xcrun simctl status_bar "$SIM" override --time 9:41 --batteryState discharging --batteryLevel 100 \
  --wifiBars 3 --cellularMode active --cellularBars 4 --dataNetwork wifi

if [ "$1" != "--no-build" ]; then
  (cd "$REPO" && xcodebuild -project foqos.xcodeproj -scheme foqos -configuration Debug \
    -destination "id=$SIM" -derivedDataPath "$DERIVED" build -quiet)
  xcrun simctl uninstall "$SIM" "$BID" || true
  xcrun simctl install "$SIM" "$DERIVED/Build/Products/Debug-iphonesimulator/foqos.app"
fi

# Intro already seen.
PREFS="$(xcrun simctl get_app_container "$SIM" "$BID" data)/Library/Preferences/$BID"
xcrun simctl spawn "$SIM" defaults write "$PREFS" showIntroScreen -bool NO

n=1
for screen in home strategy insights edit domains; do
  xcrun simctl terminate "$SIM" "$BID" 2>/dev/null || true
  xcrun simctl launch "$SIM" "$BID" -HushtapShot "$screen" >/dev/null
  sleep 5
  xcrun simctl io "$SIM" screenshot --type=png "$OUT/$n-$screen.png" >/dev/null 2>&1
  echo "shot $n-$screen"
  n=$((n + 1))
done
xcrun simctl terminate "$SIM" "$BID" 2>/dev/null || true

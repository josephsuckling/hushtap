#!/bin/sh
# App Store screenshots in the MealBuddy style: a caption over a soft gradient,
# the real screenshot below it in a rounded phone frame, at Apple's 6.9" size
# (1320x2868). Reads design/appstore/raw/<n>-<name>.png (from shoot.sh), writes
# design/appstore/out/<n>-<name>.png. Renders with headless Chrome: no installs.
#
#     sh design/appstore/make_screenshots.sh
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
OUT="$HERE/out"; TMP=$(mktemp -d)
mkdir -p "$OUT"

page() { # $1 raw file, $2 title (use <br>), $3 subtitle
  cat > "$TMP/page.html" <<HTML
<!DOCTYPE html><html><head><meta charset="utf-8"><style>
  html, body { margin: 0; width: 1320px; height: 2868px; overflow: hidden; }
  body { background: linear-gradient(180deg, #E9DDF2 0%, #F2F7EB 100%);
         font-family: "SF Pro Rounded", -apple-system, BlinkMacSystemFont, sans-serif; text-align: center; }
  h1 { margin: 150px 70px 0; font-size: 112px; line-height: 1.12; font-weight: 800; color: #2A1F33; letter-spacing: -1px; }
  p { margin: 40px 70px 0; font-size: 50px; font-weight: 600; color: #6E6577; }
  .phone { position: absolute; top: 640px; left: 50%; transform: translateX(-50%);
           width: 1010px; padding: 22px; background: #2A1F33; border-radius: 142px;
           box-shadow: 0 40px 90px rgba(137, 79, 163, .25); }
  .phone img { display: block; width: 1010px; border-radius: 120px; }
</style></head><body>
  <h1>$2</h1><p>$3</p>
  <div class="phone"><img src="file://$1"></div>
</body></html>
HTML
  name=$(basename "$1")
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
    --allow-file-access-from-files --window-size=1320,2868 \
    --screenshot="$OUT/$name" "file://$TMP/page.html" >/dev/null 2>&1
  echo "made $name"
}

page "$HERE/raw/1-home.png" "Tap to block.<br>Tap to breathe." "Lock distracting apps with an NFC tag"
page "$HERE/raw/2-strategy.png" "Block apps<br>on your terms" "NFC tags, QR codes, timers or manual"
page "$HERE/raw/3-insights.png" "Watch your<br>focus grow" "Every session, kept on your phone"
page "$HERE/raw/4-edit.png" "Set it up<br>your way" "Breaks, schedules and emergency unblocks"
page "$HERE/raw/5-domains.png" "Block websites<br>too" "Up to 50 sites alongside your apps"
rm -rf "$TMP"

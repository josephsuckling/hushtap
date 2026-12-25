# Hushtap: Tap to Block

A free, open-source physical app blocker for iPhone. Tap an NFC tag or scan a QR code to lock
distracting apps and websites, and tap again to unlock.

- Website: https://hushtap.app
- Privacy policy: https://hushtap.app/privacy/
- Support: https://hushtap.app/support/

## Features

- Start and stop sessions with NFC tags, QR codes or barcodes, a timer, or manually
- Schedules, timed breaks and emergency unblocks
- Block up to 50 websites alongside apps
- Focus calendar and per-profile insights
- Widgets, Live Activities, Control Center controls and Shortcuts
- Optional Mac app that blocks the same websites
- No account, no ads, no tracking

## Building

Open `foqos.xcodeproj` in Xcode, choose your team under Signing & Capabilities for each target,
and run the `foqos` scheme on a real iPhone (Screen Time blocking doesn't work in the Simulator).

Internal names (targets, folders, Swift types) still say "foqos". Users never see them, and
renaming them would break the Xcode project.

## Branding

The visible name, bundle IDs, App Group, link domain and Team ID all come from `brand.json`.
To change them, edit `brand.json` and run:

    python3 scripts/rebrand.py

Icons are rendered from `design/hushtap-glyph.svg` with `python3 design/make_icons.py`.

## Website

The `site/` folder is published to GitHub Pages by `.github/workflows/pages.yml`. It includes
`/.well-known/apple-app-site-association`, which lets NFC tags and QR codes open the app.

## Credits

Hushtap is a fork of [Foqos](https://github.com/foqos-community/foqos) by Ali Waseem and
contributors, used under the MIT License. Hushtap is not affiliated with Foqos.

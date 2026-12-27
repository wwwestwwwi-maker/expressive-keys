#!/bin/bash
# Build an unsigned IPA on a Mac. Requires Xcode + XcodeGen (brew install xcodegen).
set -euo pipefail
cd "$(dirname "$0")"

python3 tools/generate_icon.py
xcodegen generate

xcodebuild -project ExpressiveKeys.xcodeproj \
  -scheme ExpressiveKeys \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  build

APP="build/Build/Products/Release-iphoneos/ExpressiveKeys.app"
test -d "$APP/PlugIns/ExpressiveKeyboard.appex"

# Embed entitlements via ad-hoc signing so the signer (AltStore/SideStore/
# TrollStore) can preserve the App Group. Inside-out: extension first.
codesign --force --sign - \
  --entitlements ExpressiveKeyboard/ExpressiveKeyboard.entitlements \
  "$APP/PlugIns/ExpressiveKeyboard.appex"
codesign --force --sign - \
  --entitlements ExpressiveKeys/ExpressiveKeys.entitlements \
  "$APP"

rm -rf Payload ExpressiveKeys-unsigned.ipa
mkdir -p Payload
cp -R "$APP" Payload/
zip -r ExpressiveKeys-unsigned.ipa Payload
rm -rf Payload

echo "Done: ExpressiveKeys-unsigned.ipa"
echo "Sign and install it with AltStore / SideStore / TrollStore."

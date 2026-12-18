#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=$(sed -n 's/^let blinkVersion = "\(.*\)"$/\1/p' Sources/Version.swift)
DMG="build/Blink-$VERSION.dmg"
STAGING="build/dmg"

./scripts/build-app.sh >/dev/null

rm -rf "$STAGING" "$DMG"
mkdir -p "$STAGING"
cp -R build/Blink.app "$STAGING/"
ln -s /Applications "$STAGING/Applications"
hdiutil create -volname "Blink" -srcfolder "$STAGING" -fs HFS+ -format UDZO -ov "$DMG" >/dev/null
rm -rf "$STAGING"

echo "$DMG"

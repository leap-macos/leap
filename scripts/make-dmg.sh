#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=$(sed -n 's/^let leapVersion = "\(.*\)"$/\1/p' Sources/App/Version.swift)
DMG="build/Leap-$VERSION.dmg"
STAGING="build/dmg"

./scripts/build-app.sh >/dev/null

rm -rf "$STAGING" "$DMG"
mkdir -p "$STAGING"
cp -R build/Leap.app "$STAGING/"
ln -s /Applications "$STAGING/Applications"
hdiutil create -volname "Leap" -srcfolder "$STAGING" -fs HFS+ -format UDZO -ov "$DMG" >/dev/null
rm -rf "$STAGING"

echo "$DMG"

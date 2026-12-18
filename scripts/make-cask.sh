#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

OWNER="${1:?usage: make-cask.sh <github-owner>}"
VERSION=$(sed -n 's/^let leapVersion = "\(.*\)"$/\1/p' Sources/App/Version.swift)
DMG="build/Leap-$VERSION.dmg"
CASK="build/leap.rb"

if [ ! -f "$DMG" ]; then
    echo "missing $DMG; run scripts/make-dmg.sh first" >&2
    exit 1
fi

SHA256=$(shasum -a 256 "$DMG" | cut -d ' ' -f 1)

sed -e "s/@VERSION@/$VERSION/g" -e "s/@SHA256@/$SHA256/g" -e "s/@OWNER@/$OWNER/g" \
    scripts/leap.rb.in > "$CASK"

echo "$CASK"

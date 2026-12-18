#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

VERSION=$(sed -n 's/^let blinkVersion = "\(.*\)"$/\1/p' Sources/Version.swift)
APP="build/Blink.app"
RESOURCES="$APP/Contents/Resources"
DEPLOYMENT_TARGET="26.0"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$RESOURCES"

swiftc Sources/*.swift -O -target "arm64-apple-macos$DEPLOYMENT_TARGET" -o "$APP/Contents/MacOS/Blink" \
    -F /System/Library/PrivateFrameworks -framework SkyLight

sed "s/@VERSION@/$VERSION/g" scripts/Info.plist.in > "$APP/Contents/Info.plist"
plutil -lint "$APP/Contents/Info.plist" >/dev/null

xcrun actool assets/AppIcon.icon --compile "$RESOURCES" --app-icon AppIcon \
    --platform macosx --target-device mac --minimum-deployment-target "$DEPLOYMENT_TARGET" \
    --output-partial-info-plist build/actool-partial.plist >/dev/null

for variant in light dark; do
    sips -z 256 256 "assets/AppIcon-$variant.png" --out "$RESOURCES/AppIcon-$variant.png" >/dev/null
done

IDENTITY="${BLINK_SIGN_IDENTITY:-$(security find-identity -v -p codesigning | sed -n 's/.*"\(Apple Development: .*\)"$/\1/p' | head -n 1)}"
codesign --force --sign "${IDENTITY:--}" "$APP"
echo "signed with: ${IDENTITY:-ad-hoc}"

echo "$APP"

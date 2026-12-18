#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

VERSION=$(sed -n 's/^let blinkVersion = "\(.*\)"$/\1/p' Sources/Version.swift)
NAME="Blink"
BUNDLE_ID="io.github.blink-macos.blink"
if [ "${1:-}" = "--dev" ]; then
    NAME="Blink Dev"
    BUNDLE_ID="$BUNDLE_ID.dev"
fi
APP="build/$NAME.app"
RESOURCES="$APP/Contents/Resources"
FRAMEWORKS="$APP/Contents/Frameworks"
DEPLOYMENT_TARGET="26.0"
SPARKLE=$(scripts/fetch-sparkle.sh)

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$RESOURCES" "$FRAMEWORKS"

swiftc Sources/*.swift -O -target "arm64-apple-macos$DEPLOYMENT_TARGET" -o "$APP/Contents/MacOS/Blink" \
    -F /System/Library/PrivateFrameworks -framework SkyLight \
    -F "$SPARKLE" -framework Sparkle -Xlinker -rpath -Xlinker @executable_path/../Frameworks

SPARKLE_FRAMEWORK="$FRAMEWORKS/Sparkle.framework"
ditto "$SPARKLE/Sparkle.framework" "$SPARKLE_FRAMEWORK"
rm -rf "$SPARKLE_FRAMEWORK/XPCServices" "$SPARKLE_FRAMEWORK/Versions/B/XPCServices"
cp "$SPARKLE/LICENSE" "$RESOURCES/Sparkle-LICENSE.txt"

sed -e "s/@VERSION@/$VERSION/g" -e "s/@BUNDLE_ID@/$BUNDLE_ID/g" -e "s/@NAME@/$NAME/g" \
    scripts/Info.plist.in > "$APP/Contents/Info.plist"
if [ "$NAME" = "Blink Dev" ]; then
    plutil -remove SUFeedURL "$APP/Contents/Info.plist"
    plutil -replace SUEnableAutomaticChecks -bool NO "$APP/Contents/Info.plist"
    plutil -replace SUAutomaticallyUpdate -bool NO "$APP/Contents/Info.plist"
fi
plutil -lint "$APP/Contents/Info.plist" >/dev/null

xcrun actool assets/AppIcon.icon --compile "$RESOURCES" --app-icon AppIcon \
    --platform macosx --target-device mac --minimum-deployment-target "$DEPLOYMENT_TARGET" \
    --output-partial-info-plist build/actool-partial.plist >/dev/null

for variant in light dark; do
    sips -z 256 256 "assets/AppIcon-$variant.png" --out "$RESOURCES/AppIcon-$variant.png" >/dev/null
done

IDENTITY="${BLINK_SIGN_IDENTITY:-$(security find-identity -v -p codesigning | sed -n 's/.*"\(Apple Development: .*\)"$/\1/p' | head -n 1)}"
for code in "$SPARKLE_FRAMEWORK/Versions/B/Autoupdate" "$SPARKLE_FRAMEWORK/Versions/B/Updater.app" \
    "$SPARKLE_FRAMEWORK" "$APP"; do
    codesign --force --sign "${IDENTITY:--}" "$code"
done
echo "signed with: ${IDENTITY:-ad-hoc}"

echo "$APP"

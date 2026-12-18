#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

: "${SPARKLE_PRIVATE_KEY:?}"
OWNER="${1:?usage: make-appcast.sh <github-owner>}"

VERSION=$(sed -n 's/^let blinkVersion = "\(.*\)"$/\1/p' Sources/Version.swift)
DMG="build/Blink-$VERSION.dmg"
APPCAST="build/appcast.xml"
SPARKLE=$(scripts/fetch-sparkle.sh)
MINIMUM_SYSTEM=$(plutil -extract LSMinimumSystemVersion raw scripts/Info.plist.in)
RELEASES="https://github.com/$OWNER/blink/releases"

SIGNATURE=$(printf '%s' "$SPARKLE_PRIVATE_KEY" | "$SPARKLE/bin/sign_update" --ed-key-file - "$DMG")
PUB_DATE=$(LC_ALL=C date -u "+%a, %d %b %Y %H:%M:%S +0000")

cat > "$APPCAST" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Blink</title>
    <link>$RELEASES</link>
    <item>
      <title>Blink $VERSION</title>
      <pubDate>$PUB_DATE</pubDate>
      <sparkle:version>$VERSION</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>$MINIMUM_SYSTEM</sparkle:minimumSystemVersion>
      <sparkle:fullReleaseNotesLink>$RELEASES/tag/v$VERSION</sparkle:fullReleaseNotesLink>
      <enclosure url="$RELEASES/download/v$VERSION/Blink-$VERSION.dmg" type="application/octet-stream" $SIGNATURE />
    </item>
  </channel>
</rss>
EOF

xmllint --noout "$APPCAST"
echo "$APPCAST"

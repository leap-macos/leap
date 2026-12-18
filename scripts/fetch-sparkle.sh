#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

SPARKLE_VERSION="2.11.0"
SPARKLE_SHA256="34940e60a4f8a0b1c3bcbb8a6ecc15a0708b55d0b667e9a3bfc732df354bb89e"
DEST="build/sparkle-$SPARKLE_VERSION"

if [ -d "$DEST/Sparkle.framework" ]; then
    echo "$DEST"
    exit 0
fi

ARCHIVE="build/Sparkle-$SPARKLE_VERSION.tar.xz"
mkdir -p build
curl -fsSL -o "$ARCHIVE" \
    "https://github.com/sparkle-project/Sparkle/releases/download/$SPARKLE_VERSION/Sparkle-$SPARKLE_VERSION.tar.xz"
echo "$SPARKLE_SHA256  $ARCHIVE" | shasum -a 256 -c - >/dev/null

rm -rf "$DEST.partial"
mkdir -p "$DEST.partial"
tar -xJf "$ARCHIVE" -C "$DEST.partial"
mv "$DEST.partial" "$DEST"
rm "$ARCHIVE"

echo "$DEST"

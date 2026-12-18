#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

APP="${1:-build/Blink.app}"

codesign --verify --strict --deep "$APP"
REQUIREMENT=$(codesign -d -r- "$APP" 2>&1 | sed -n 's/^designated => //p')
echo "designated requirement: $REQUIREMENT"

if [[ -z "$REQUIREMENT" || "$REQUIREMENT" == *cdhash* ]]; then
    echo "the requirement depends on this exact build; Accessibility would not survive updates" >&2
    exit 1
fi

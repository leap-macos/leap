#!/bin/bash
set -euo pipefail

: "${SIGNING_CERTIFICATE_P12:?}"
: "${SIGNING_CERTIFICATE_PASSWORD:?}"
: "${RUNNER_TEMP:?}"

IDENTITY="Blink Release Signing"
KEYCHAIN="$RUNNER_TEMP/signing.keychain-db"
KEYCHAIN_PASSWORD=$(uuidgen)
P12="$RUNNER_TEMP/signing.p12"
CERTIFICATE="$RUNNER_TEMP/signing.pem"

printf '%s' "$SIGNING_CERTIFICATE_P12" | base64 --decode > "$P12"

security create-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
security set-keychain-settings -lut 3600 "$KEYCHAIN"
security unlock-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
security import "$P12" -k "$KEYCHAIN" -P "$SIGNING_CERTIFICATE_PASSWORD" -T /usr/bin/codesign >/dev/null
security set-key-partition-list -S apple-tool:,apple: -s -k "$KEYCHAIN_PASSWORD" "$KEYCHAIN" >/dev/null

security find-certificate -c "$IDENTITY" -p "$KEYCHAIN" > "$CERTIFICATE"
sudo security add-trusted-cert -d -r trustRoot -p codeSign -k "$KEYCHAIN" "$CERTIFICATE"

read -r -a SEARCH_LIST <<< "$(security list-keychains -d user | tr -d '"' | xargs)"
security list-keychains -d user -s "$KEYCHAIN" "${SEARCH_LIST[@]}"

rm -f "$P12" "$CERTIFICATE"
echo "BLINK_SIGN_IDENTITY=$IDENTITY" >> "${GITHUB_ENV:-/dev/null}"

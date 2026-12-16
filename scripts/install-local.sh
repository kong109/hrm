#!/bin/bash
# Build HRM for this Mac, sign it, and install it to /Applications.
# It signs with a self-signed certificate kept in its own keychain, created on
# first run. The signature's identity stays the same across rebuilds, so the
# Accessibility permission granted once keeps working.
set -euo pipefail

APP_NAME="HRM"
PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STAGE="$PROJECT_ROOT/.build/local-app"
SIGN_DIR="$HOME/Library/Application Support/HRM-local-signing"
KEYCHAIN="$SIGN_DIR/signing.keychain-db"
IDENTITY="HRM Local Signing"
cd "$PROJECT_ROOT"

if [ ! -f "$KEYCHAIN" ]; then
    mkdir -p "$SIGN_DIR" && chmod 700 "$SIGN_DIR"
    (umask 077; openssl rand -hex 24 > "$SIGN_DIR/keychain-password")
    TMP="$(mktemp -d)"
    openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -subj "/CN=$IDENTITY" \
        -addext "keyUsage=critical,digitalSignature" -addext "extendedKeyUsage=critical,codeSigning" \
        -keyout "$TMP/key.pem" -out "$TMP/cert.pem" 2>/dev/null
    openssl pkcs12 -export -legacy -inkey "$TMP/key.pem" -in "$TMP/cert.pem" \
        -out "$TMP/id.p12" -passout pass:hrm 2>/dev/null \
      || openssl pkcs12 -export -inkey "$TMP/key.pem" -in "$TMP/cert.pem" -out "$TMP/id.p12" -passout pass:hrm
    security create-keychain -p "$(cat "$SIGN_DIR/keychain-password")" "$KEYCHAIN"
    security unlock-keychain -p "$(cat "$SIGN_DIR/keychain-password")" "$KEYCHAIN"
    security import "$TMP/id.p12" -k "$KEYCHAIN" -P hrm -T /usr/bin/codesign >/dev/null
    security set-key-partition-list -S apple-tool:,apple:,codesign: -s \
        -k "$(cat "$SIGN_DIR/keychain-password")" "$KEYCHAIN" >/dev/null
    rm -rf "$TMP"
fi
security unlock-keychain -p "$(cat "$SIGN_DIR/keychain-password")" "$KEYCHAIN"

swift build -c release

rm -rf "$STAGE"
mkdir -p "$STAGE/${APP_NAME}.app/Contents/MacOS" "$STAGE/${APP_NAME}.app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/${APP_NAME}" "$STAGE/${APP_NAME}.app/Contents/MacOS/${APP_NAME}"
cp Info.plist "$STAGE/${APP_NAME}.app/Contents/Info.plist"
cp Resources/AppIcon.icns "$STAGE/${APP_NAME}.app/Contents/Resources/AppIcon.icns"
codesign --force --options runtime --entitlements "${APP_NAME}.entitlements" \
    --keychain "$KEYCHAIN" --sign "$IDENTITY" "$STAGE/${APP_NAME}.app"

pkill -x "$APP_NAME" || true
sleep 1
rm -rf "/Applications/${APP_NAME}.app"
ditto "$STAGE/${APP_NAME}.app" "/Applications/${APP_NAME}.app"
open "/Applications/${APP_NAME}.app"
echo "Installed /Applications/${APP_NAME}.app"

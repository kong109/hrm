#!/bin/bash
# Build HRM for this Mac, ad-hoc sign it, and install it to /Applications.
# Ad-hoc signatures change on every build, so macOS asks for Accessibility
# permission again after each install.
set -euo pipefail

APP_NAME="HRM"
PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STAGE="$PROJECT_ROOT/.build/local-app"
cd "$PROJECT_ROOT"

swift build -c release

rm -rf "$STAGE"
mkdir -p "$STAGE/${APP_NAME}.app/Contents/MacOS" "$STAGE/${APP_NAME}.app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/${APP_NAME}" "$STAGE/${APP_NAME}.app/Contents/MacOS/${APP_NAME}"
cp Info.plist "$STAGE/${APP_NAME}.app/Contents/Info.plist"
cp Resources/AppIcon.icns "$STAGE/${APP_NAME}.app/Contents/Resources/AppIcon.icns"
codesign --force --options runtime --entitlements "${APP_NAME}.entitlements" \
    --sign - "$STAGE/${APP_NAME}.app"

pkill -x "$APP_NAME" || true
sleep 1
rm -rf "/Applications/${APP_NAME}.app"
ditto "$STAGE/${APP_NAME}.app" "/Applications/${APP_NAME}.app"
open "/Applications/${APP_NAME}.app"
echo "Installed /Applications/${APP_NAME}.app"

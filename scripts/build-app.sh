#!/bin/bash
# Builds build/MiddleScroll.app from the SwiftPM executable and signs it.
set -euo pipefail
cd "$(dirname "$0")/.."

APP=build/MiddleScroll.app
IDENTITY="MiddleScroll Dev"

if swift build -c release --product MiddleScroll --arch arm64 --arch x86_64; then
    BIN=$(swift build -c release --product MiddleScroll --arch arm64 --arch x86_64 --show-bin-path)
else
    echo "NOTE: universal build failed (Command Line Tools only?); falling back to the native arch." >&2
    swift build -c release --product MiddleScroll
    BIN=$(swift build -c release --product MiddleScroll --show-bin-path)
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/MiddleScroll" "$APP/Contents/MacOS/MiddleScroll"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

if security find-identity -p codesigning | grep -q "\"$IDENTITY\""; then
    SIGN="$IDENTITY"
else
    SIGN="-"
    echo "WARNING: identity '$IDENTITY' not found; signing AD-HOC." >&2
    echo "WARNING: Accessibility access RESETS on every rebuild until you run scripts/make-signing-cert.sh." >&2
fi
codesign --force --options runtime -s "$SIGN" "$APP"
codesign --verify --deep --strict "$APP"
echo "Built and signed ($SIGN): $PWD/$APP"

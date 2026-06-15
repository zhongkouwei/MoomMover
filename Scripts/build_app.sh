#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$ROOT_DIR/.build/release/MoomMover.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

cd "$ROOT_DIR"
python3 "$ROOT_DIR/Scripts/generate_icon.py" >/dev/null

mkdir -p "$ROOT_DIR/.build/release"
xcrun clang \
    -fobjc-arc \
    -O2 \
    "$ROOT_DIR/Sources/MoomMover/main.m" \
    -o "$ROOT_DIR/.build/release/MoomMover" \
    -framework AppKit \
    -framework ApplicationServices \
    -framework Carbon

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$ROOT_DIR/.build/release/MoomMover" "$MACOS_DIR/MoomMover"
cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
cp "$ROOT_DIR/Resources/MoomMover.icns" "$RESOURCES_DIR/MoomMover.icns"
cp "$ROOT_DIR/Resources/StatusIconTemplate.png" "$RESOURCES_DIR/StatusIconTemplate.png"

if command -v xattr >/dev/null 2>&1; then
    xattr -cr "$APP_DIR"
    xattr -d com.apple.FinderInfo "$APP_DIR" 2>/dev/null || true
    xattr -d 'com.apple.fileprovider.fpfs#P' "$APP_DIR" 2>/dev/null || true
fi

if command -v codesign >/dev/null 2>&1; then
    codesign --force --deep --sign - "$APP_DIR" >/dev/null
fi

if command -v xattr >/dev/null 2>&1; then
    for _ in 1 2 3 4 5; do
        xattr -d com.apple.FinderInfo "$APP_DIR" 2>/dev/null || true
        xattr -d 'com.apple.fileprovider.fpfs#P' "$APP_DIR" 2>/dev/null || true
        if ! command -v codesign >/dev/null 2>&1 || codesign --verify --deep --strict "$APP_DIR" >/dev/null 2>&1; then
            break
        fi
        sleep 0.2
    done
fi

if command -v codesign >/dev/null 2>&1; then
    codesign --verify --deep --strict "$APP_DIR" >/dev/null
fi

echo "$APP_DIR"

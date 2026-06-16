#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$ROOT_DIR/.build/release/MoomMover.app"
ROOT_APP_DIR="$ROOT_DIR/MoomMover.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

clean_bundle_metadata() {
    local bundle_path="$1"
    if command -v xattr >/dev/null 2>&1; then
        xattr -cr "$bundle_path"
        xattr -d com.apple.FinderInfo "$bundle_path" 2>/dev/null || true
        xattr -d 'com.apple.fileprovider.fpfs#P' "$bundle_path" 2>/dev/null || true
    fi
}

verify_bundle() {
    local bundle_path="$1"
    if command -v codesign >/dev/null 2>&1; then
        codesign --verify --deep --strict "$bundle_path" >/dev/null
    fi
}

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

clean_bundle_metadata "$APP_DIR"

if command -v codesign >/dev/null 2>&1; then
    for _ in 1 2 3 4 5; do
        rm -rf "$CONTENTS_DIR/_CodeSignature"
        clean_bundle_metadata "$APP_DIR"
        if codesign --force --deep --sign - "$APP_DIR" >/dev/null 2>&1; then
            break
        fi
        sleep 0.2
    done
fi

if command -v xattr >/dev/null 2>&1; then
    for _ in 1 2 3 4 5 6 7 8; do
        clean_bundle_metadata "$APP_DIR"
        if verify_bundle "$APP_DIR" 2>/dev/null; then
            break
        fi
        sleep 0.2
    done
fi

verify_bundle "$APP_DIR"

rm -rf "$ROOT_APP_DIR"
if command -v ditto >/dev/null 2>&1; then
    ditto --noextattr --norsrc "$APP_DIR" "$ROOT_APP_DIR"
else
    cp -R "$APP_DIR" "$ROOT_APP_DIR"
fi
for _ in 1 2 3 4 5 6 7 8; do
    clean_bundle_metadata "$ROOT_APP_DIR"
    if verify_bundle "$ROOT_APP_DIR" 2>/dev/null; then
        break
    fi
    sleep 0.2
done
verify_bundle "$ROOT_APP_DIR"

echo "$APP_DIR"

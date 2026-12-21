#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

echo "Building HaiIsle release binary..."
swift build -c release ${SWIFT_BUILD_FLAGS:-}

BIN_PATH="$ROOT_DIR/.build/release/HaiIsle"
APP_DIR="$ROOT_DIR/build/HaiIsle.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$BIN_PATH" "$MACOS_DIR/HaiIsle"
chmod +x "$MACOS_DIR/HaiIsle"

if [ -d "$ROOT_DIR/Sources/AITrafficLightApp/Resources" ]; then
    cp -R "$ROOT_DIR/Sources/AITrafficLightApp/Resources/." "$RESOURCES_DIR/"
fi
for bundle in "$ROOT_DIR/.build/release"/*.bundle; do
    if [ -d "$bundle" ]; then
        cp -R "$bundle" "$RESOURCES_DIR/"
    fi
done

cat > "$CONTENTS_DIR/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleExecutable</key>
    <string>HaiIsle</string>
    <key>CFBundleIdentifier</key>
    <string>com.haiyu.haiisle</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>HaiIsle</string>
    <key>CFBundleDisplayName</key>
    <string>海屿</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSAppSleepDisabled</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

echo "Signing app bundle (ad-hoc)..."
codesign --force --deep --sign - "$APP_DIR"

echo "Done: $APP_DIR"

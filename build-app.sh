#!/bin/sh
# Builds "UT61 Viewer.app" (universal: Apple silicon + Intel) next to this script.
# Optional env: VERSION (e.g. 1.2.0), BUILD_NUMBER (e.g. 42).
set -eu
cd "$(dirname "$0")"

VERSION="${VERSION:-1.0.0}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
ARCHS="--arch arm64 --arch x86_64"

swift build -c release $ARCHS
BIN="$(swift build -c release $ARCHS --show-bin-path)/UT61Viewer"
APP="UT61 Viewer.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/UT61Viewer"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp -R Resources/Localization/*.lproj "$APP/Contents/Resources/"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>UT61 Viewer</string>
    <key>CFBundleDisplayName</key><string>UT61 Viewer</string>
    <key>CFBundleIdentifier</key><string>io.github.maydaycaio.ut61viewer</string>
    <key>CFBundleExecutable</key><string>UT61Viewer</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleLocalizations</key>
    <array><string>en</string><string>es</string><string>pt-BR</string></array>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$BUILD_NUMBER</string>
    <key>NSHumanReadableCopyright</key><string>© 2026 MayDayCaio · MIT License</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"
echo "Built: $(pwd)/$APP"

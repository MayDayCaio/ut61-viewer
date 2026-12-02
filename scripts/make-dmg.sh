#!/bin/sh
# Packages "UT61 Viewer.app" into a drag-to-install disk image.
# Usage: scripts/make-dmg.sh [output.dmg]   (run ./build-app.sh first)
set -eu
cd "$(dirname "$0")/.."

APP="UT61 Viewer.app"
OUT="${1:-UT61-Viewer.dmg}"

if [ ! -d "$APP" ]; then
    echo "error: $APP not found. Run ./build-app.sh first." >&2
    exit 1
fi

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

rm -f "$OUT"
hdiutil create -volname "UT61 Viewer" -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov "$OUT" >/dev/null
echo "Built: $(pwd)/$OUT"

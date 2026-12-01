#!/bin/bash
# Builds WeighPad.app into ./build.
#   ./build.sh            build only
#   ./build.sh --run      build and launch from ./build
#   ./build.sh --install  build, copy to /Applications, and launch
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release
BIN_DIR=$(swift build -c release --show-bin-path)

# The icon is drawn in code; make the .icns from it if it's missing.
if [ ! -f Resources/AppIcon.icns ]; then
  ICONSET="$(mktemp -d)/AppIcon.iconset"
  "$BIN_DIR/WeighPad" --iconset "$ICONSET" >/dev/null
  iconutil -c icns "$ICONSET" -o Resources/AppIcon.icns
fi

APP=build/WeighPad.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/WeighPad" "$APP/Contents/MacOS/WeighPad"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - --options runtime \
  --entitlements Resources/WeighPad.entitlements "$APP" >/dev/null
echo "Built $APP"

case "${1:-}" in
  --run)
    pkill -x WeighPad 2>/dev/null || true
    open "$APP"
    ;;
  --install)
    pkill -x WeighPad 2>/dev/null || true
    sleep 1
    rm -rf /Applications/WeighPad.app
    cp -R "$APP" /Applications/WeighPad.app
    echo "Installed /Applications/WeighPad.app"
    open /Applications/WeighPad.app
    ;;
esac

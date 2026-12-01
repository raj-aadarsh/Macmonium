#!/bin/bash
# Builds Macmonium.app into ./build.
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
  "$BIN_DIR/Macmonium" --iconset "$ICONSET" >/dev/null
  iconutil -c icns "$ICONSET" -o Resources/AppIcon.icns
fi

APP=build/Macmonium.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Macmonium" "$APP/Contents/MacOS/Macmonium"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - --options runtime \
  --entitlements Resources/Macmonium.entitlements "$APP" >/dev/null
echo "Built $APP"

case "${1:-}" in
  --run)
    pkill -x Macmonium 2>/dev/null || true
    open "$APP"
    ;;
  --install)
    pkill -x Macmonium 2>/dev/null || true
    rm -rf /Applications/Macmonium.app
    cp -R "$APP" /Applications/Macmonium.app
    echo "Installed /Applications/Macmonium.app"
    open /Applications/Macmonium.app
    ;;
esac

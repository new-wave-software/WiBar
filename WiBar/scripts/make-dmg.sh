#!/bin/bash
# Builds WiBar in Release and packages it as a drag-to-Applications DMG.
#
# Usage (from the repo root, WiBar/):
#   ./scripts/make-dmg.sh                 # build + package -> dist/WiBar-<version>.dmg
#   ./scripts/make-dmg.sh --skip-build    # package the app already in dist/WiBar.app
#   APP=/path/to/WiBar.app ./scripts/make-dmg.sh --skip-build
#
# Optional signing / notarization (unset => ad-hoc signed, see note at the end):
#   SIGN_ID="Developer ID Application: Your Name (TEAMID)" \
#   NOTARY_PROFILE=my-keychain-profile \
#   ./scripts/make-dmg.sh
#
# Both can also live in the git-ignored Config/Local.env (plain SIGN_ID=… and
# NOTARY_PROFILE=… lines); the environment overrides that file.

set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$PWD"
APP_NAME="WiBar"
VOL_NAME="WiBar"
DIST="$ROOT/dist"
BUILD_DIR="$ROOT/build/dmg"
WINDOW_W=620
WINDOW_H=400
ICON_SIZE=128

# Per-project signing defaults (git-ignored). Values already set in the
# environment win over the file.
LOCAL_ENV="$ROOT/Config/Local.env"
if [[ -f "$LOCAL_ENV" ]]; then
  ENV_SIGN_ID="${SIGN_ID:-}"
  ENV_NOTARY_PROFILE="${NOTARY_PROFILE:-}"
  # shellcheck disable=SC1090
  source "$LOCAL_ENV"
  [[ -n "$ENV_SIGN_ID" ]] && SIGN_ID="$ENV_SIGN_ID"
  [[ -n "$ENV_NOTARY_PROFILE" ]] && NOTARY_PROFILE="$ENV_NOTARY_PROFILE"
fi

SKIP_BUILD=0
[[ "${1:-}" == "--skip-build" ]] && SKIP_BUILD=1

# ---------------------------------------------------------------- build
if [[ $SKIP_BUILD -eq 0 ]]; then
  echo "==> Building $APP_NAME (Release)"
  rm -rf "$BUILD_DIR"
  xcodebuild -project "$ROOT/$APP_NAME.xcodeproj" -scheme "$APP_NAME" \
    -configuration Release -derivedDataPath "$BUILD_DIR" build -quiet
  APP="$BUILD_DIR/Build/Products/Release/$APP_NAME.app"
else
  APP="${APP:-$DIST/$APP_NAME.app}"
fi

[[ -d "$APP" ]] || { echo "error: app not found at $APP" >&2; exit 1; }
echo "==> App: $APP"

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP/Contents/Info.plist")
DMG="$DIST/$APP_NAME-$VERSION.dmg"
mkdir -p "$DIST"

# ---------------------------------------------------------------- sign
if [[ -n "${SIGN_ID:-}" ]]; then
  echo "==> Codesigning with: $SIGN_ID"
  codesign --force --deep --options runtime --timestamp \
    --sign "$SIGN_ID" "$APP"
  codesign --verify --strict --verbose=2 "$APP"
fi

# ---------------------------------------------------------------- stage
# Every path the trap touches must exist before it is installed (set -u), and
# cleanup detaches only the device this run attached.
STAGE=$(mktemp -d "${TMPDIR:-/tmp}/wibar-dmg.XXXXXX")
TMP_DMG=""
MOUNT_DIR=""
DEVICE=""
cleanup() {
  [[ -n "$DEVICE" ]] && hdiutil detach "$DEVICE" -force >/dev/null 2>&1
  [[ -n "$MOUNT_DIR" ]] && rmdir "$MOUNT_DIR" 2>/dev/null
  rm -rf "$STAGE" ${TMP_DMG:+"$TMP_DMG"} 2>/dev/null
  return 0
}
trap cleanup EXIT

echo "==> Staging disk image contents"
ditto "$APP" "$STAGE/$APP_NAME.app"
ln -s /Applications "$STAGE/Applications"

mkdir -p "$STAGE/.background"
swift "$ROOT/scripts/generate-dmg-background.swift" "$STAGE/.background" >/dev/null
tiffutil -cathidpicheck "$STAGE/.background/background.png" \
                        "$STAGE/.background/background@2x.png" \
         -out "$STAGE/.background/background.tiff" >/dev/null
rm -f "$STAGE/.background/background.png" "$STAGE/.background/background@2x.png"

# Use the app's own icon as the volume icon.
if [[ -f "$APP/Contents/Resources/AppIcon.icns" ]]; then
  cp "$APP/Contents/Resources/AppIcon.icns" "$STAGE/.VolumeIcon.icns"
  SetFile -a C "$STAGE" 2>/dev/null || true
fi

# ---------------------------------------------------------------- image
TMP_DMG="$STAGE.rw.dmg"
rm -f "$TMP_DMG" "$DMG"

echo "==> Creating read/write image"
SIZE_KB=$(( $(du -sk "$STAGE" | cut -f1) + 20000 ))
hdiutil create -srcfolder "$STAGE" -volname "$VOL_NAME" -fs HFS+ \
  -fsargs "-c c=64,a=16,e=16" -format UDRW -size "${SIZE_KB}k" "$TMP_DMG" >/dev/null

# Mount at a private mountpoint rather than letting the image land on
# /Volumes/$VOL_NAME: that path may already be taken by another volume, in
# which case the image attaches elsewhere and every step below (Finder layout,
# recursive chmod) would target the wrong disk.
MOUNT_DIR="$STAGE.mnt"
mkdir -p "$MOUNT_DIR"
DEVICE=$(hdiutil attach -readwrite -noverify -noautoopen \
           -mountpoint "$MOUNT_DIR" "$TMP_DMG" |
         egrep '^/dev/' | sed 1q | awk '{print $1}')
[[ -n "$DEVICE" ]] || { echo "error: could not attach $TMP_DMG" >&2; exit 1; }
sleep 2

echo "==> Arranging Finder window"
osascript <<APPLESCRIPT || echo "   (Finder layout skipped — DMG is still usable)"
tell application "Finder"
  tell folder (POSIX file "$MOUNT_DIR" as alias)
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {200, 140, 200 + ${WINDOW_W}, 140 + ${WINDOW_H}}
    set opts to the icon view options of container window
    set arrangement of opts to not arranged
    set icon size of opts to $ICON_SIZE
    set text size of opts to 12
    set background picture of opts to file ".background:background.tiff"
    set position of item "$APP_NAME.app" of container window to {160, 200}
    set position of item "Applications" of container window to {460, 200}
    -- Re-assert bounds: Finder likes to grow the window while items are moved.
    set the bounds of container window to {200, 140, 200 + ${WINDOW_W}, 140 + ${WINDOW_H}}
    update without registering applications
    delay 2
    close
  end tell
end tell
APPLESCRIPT

chmod -Rf go-w "$MOUNT_DIR" 2>/dev/null || true
sync
hdiutil detach "$DEVICE" >/dev/null
DEVICE=""
rmdir "$MOUNT_DIR" 2>/dev/null || true
MOUNT_DIR=""

echo "==> Compressing"
hdiutil convert "$TMP_DMG" -format UDZO -imagekey zlib-level=9 -o "$DMG" >/dev/null
rm -f "$TMP_DMG"
TMP_DMG=""

# ---------------------------------------------------------------- notarize
if [[ -n "${SIGN_ID:-}" ]]; then
  codesign --force --sign "$SIGN_ID" --timestamp "$DMG"
fi
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  echo "==> Notarizing (this can take a few minutes)"
  xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$DMG"
fi

echo
echo "Done: $DMG"
ls -lh "$DMG" | awk '{print "     size:", $5}'
if [[ -z "${SIGN_ID:-}" ]]; then
  cat <<'NOTE'

Note: built without a Developer ID, so the app is ad-hoc signed and Gatekeeper
will block it on other Macs. Users must right-click WiBar.app > Open (once), or
run:  xattr -dr com.apple.quarantine /Applications/WiBar.app
To ship publicly, re-run with SIGN_ID and NOTARY_PROFILE set.
NOTE
fi

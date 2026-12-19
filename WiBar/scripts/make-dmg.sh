#!/bin/bash
# Builds WiBar in Release and packages it as a drag-to-Applications DMG.
#
# Usage (from the Xcode project directory, WiBar/):
#   ./scripts/make-dmg.sh                 # release -> dist/WiBar-<version>.dmg
#   ./scripts/make-dmg.sh --dev           # local use only -> dist/WiBar-<version>-dev.dmg
#   ./scripts/make-dmg.sh --skip-build    # package the app already in dist/WiBar.app
#   APP=/path/to/WiBar.app ./scripts/make-dmg.sh --skip-build
#
# A release is signed with a Developer ID and notarized, or it is not made at
# all. It needs both of:
#   SIGN_ID          a "Developer ID Application" identity (name or SHA-1 hash)
#   NOTARY_PROFILE   a notarytool keychain profile
#                    (xcrun notarytool store-credentials <profile>)
# Both are checked before anything is built, and dist/WiBar-<version>.dmg
# appears only after Apple has accepted the image and the ticket is stapled.
# They can live in the git-ignored Config/Local.env (plain SIGN_ID=… and
# NOTARY_PROFILE=… lines); the environment overrides that file.
#
# --dev needs neither and ignores both: the app stays as Xcode signed it (ad
# hoc on a fresh clone) and nothing is notarized, so Gatekeeper blocks the
# result on other Macs. The "-dev" in its name keeps it apart from a release.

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
DEV=0
for arg in "$@"; do
  case "$arg" in
    --skip-build) SKIP_BUILD=1 ;;
    --dev)        DEV=1 ;;
    *) echo "error: unknown option: $arg (expected --dev, --skip-build)" >&2; exit 2 ;;
  esac
done

die() { echo "error: $*" >&2; exit 1; }

# What "signed with a Developer ID" means to codesign: Apple's Developer ID
# intermediate and a Developer ID Application leaf certificate.
DEVELOPER_ID_REQ='anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists and certificate leaf[field.1.2.840.113635.100.6.1.13] exists'

# ---------------------------------------------------------------- preflight
# A release that cannot be signed and notarized is refused here, before the
# build, rather than failing an hour later with a half-signed image in dist/.
if [[ $DEV -eq 0 ]]; then
  echo "==> Checking the release signing setup"
  HINT="For a DMG to use on this Mac only, run: ./scripts/make-dmg.sh --dev"
  [[ -n "${SIGN_ID:-}" ]] ||
    die "SIGN_ID is not set; a release needs a \"Developer ID Application\" identity. $HINT"
  [[ -n "${NOTARY_PROFILE:-}" ]] ||
    die "NOTARY_PROFILE is not set; a release needs a notarytool keychain profile. $HINT"

  IDENTITIES=$(security find-identity -v -p codesigning |
               grep -E '^ *[0-9]+\) [0-9A-F]{40} "' || true)
  MATCHES=$(grep -iF -- "$SIGN_ID" <<<"$IDENTITIES" || true)
  [[ -n "$MATCHES" ]] ||
    die "SIGN_ID matches no valid code-signing identity in the keychain. $HINT"
  [[ $(grep -c . <<<"$MATCHES") -eq 1 ]] ||
    die "SIGN_ID matches more than one identity; use the certificate's SHA-1 hash."
  KIND=$(sed -E 's/^[^"]*"([^:"]*).*/\1/' <<<"$MATCHES")
  [[ "$KIND" == "Developer ID Application" ]] ||
    die "SIGN_ID selects a certificate of type \"$KIND\"; a release needs \"Developer ID Application\". $HINT"

  # Asks Apple for the profile's submission history: proves that the profile
  # exists and that its credentials still work.
  NOTARY_ERR=$(xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" 2>&1 >/dev/null) ||
    die "the notarytool profile in NOTARY_PROFILE does not work: $NOTARY_ERR"
fi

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
if [[ $DEV -eq 0 ]]; then
  DMG="$DIST/$APP_NAME-$VERSION.dmg"
else
  DMG="$DIST/$APP_NAME-$VERSION-dev.dmg"
fi
mkdir -p "$DIST"
# The image is assembled outside dist/ and moved in as the very last step, so a
# run that fails from here on leaves no DMG under this name, old or new.
rm -f "$DMG"

# ---------------------------------------------------------------- sign
if [[ $DEV -eq 0 ]]; then
  echo "==> Codesigning with: $SIGN_ID"
  codesign --force --deep --options runtime --timestamp \
    --sign "$SIGN_ID" "$APP"
  codesign --verify --strict --deep --verbose=2 -R="$DEVELOPER_ID_REQ" "$APP"
fi

# ---------------------------------------------------------------- stage
# Every path the trap touches must exist before it is installed (set -u), and
# cleanup detaches only the device this run attached.
STAGE=$(mktemp -d "${TMPDIR:-/tmp}/wibar-dmg.XXXXXX")
TMP_DMG=""
OUT_DMG=""
MOUNT_DIR=""
DEVICE=""
cleanup() {
  [[ -n "$DEVICE" ]] && hdiutil detach "$DEVICE" -force >/dev/null 2>&1
  [[ -n "$MOUNT_DIR" ]] && rmdir "$MOUNT_DIR" 2>/dev/null
  rm -rf "$STAGE" ${TMP_DMG:+"$TMP_DMG"} ${OUT_DMG:+"$OUT_DMG"} 2>/dev/null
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
rm -f "$TMP_DMG"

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
OUT_DMG="$STAGE.out.dmg"
hdiutil convert "$TMP_DMG" -format UDZO -imagekey zlib-level=9 -o "$OUT_DMG" >/dev/null
rm -f "$TMP_DMG"
TMP_DMG=""

# ---------------------------------------------------------------- notarize
if [[ $DEV -eq 0 ]]; then
  echo "==> Signing the disk image"
  codesign --force --sign "$SIGN_ID" --timestamp "$OUT_DMG"

  echo "==> Notarizing (this can take a few minutes)"
  # notarytool exits 0 for a rejected submission too; only the status counts.
  NOTARY_LOG=$(xcrun notarytool submit "$OUT_DMG" \
                 --keychain-profile "$NOTARY_PROFILE" --wait 2>&1 | tee /dev/stderr)
  grep -q 'status: Accepted' <<<"$NOTARY_LOG" ||
    die "Apple did not accept the image; see: xcrun notarytool log <id> --keychain-profile <profile>"
  xcrun stapler staple "$OUT_DMG"

  echo "==> Verifying the signature and the notarization ticket"
  codesign --verify --strict -R="$DEVELOPER_ID_REQ" "$OUT_DMG"
  xcrun stapler validate "$OUT_DMG"
fi

mv -f "$OUT_DMG" "$DMG"
OUT_DMG=""

echo
echo "Done: $DMG"
ls -lh "$DMG" | awk '{print "     size:", $5}'
if [[ $DEV -eq 1 ]]; then
  cat <<'NOTE'

Note: a --dev image, not a release. It is not signed with a Developer ID and
not notarized, so Gatekeeper blocks it on other Macs: there, right-click
WiBar.app > Open (once), or run
  xattr -dr com.apple.quarantine /Applications/WiBar.app
To ship publicly, run without --dev, with SIGN_ID and NOTARY_PROFILE set.
NOTE
fi

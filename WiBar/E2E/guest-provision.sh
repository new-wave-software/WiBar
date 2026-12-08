#!/bin/bash
# Runs inside the VM while scripts/e2e-image.sh builds the test image: turns a
# plain macOS install into a machine that can run the UI tests unattended.
# Safe to run twice.

set -euo pipefail

KEYCHAIN="$HOME/Library/Keychains/wibar-e2e.keychain-db"
IDENTITY="WiBar E2E"

echo "--- Xcode (the host's copy, so both sides use one toolchain)"
[[ -d /Applications/Xcode.app ]] || { echo "Xcode was not copied in" >&2; exit 1; }
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -license accept
sudo xcodebuild -runFirstLaunch

echo "--- UI testing without password prompts"
sudo /usr/sbin/DevToolsSecurity -enable >/dev/null
sudo dseditgroup -o edit -a "$USER" -t user _developer
# Asks for the account password on the terminal; expect(1) answers.
/usr/bin/expect <<'EXPECT' >/dev/null
set timeout 30
spawn sudo /usr/bin/automationmodetool enable-automationmode-without-authentication
expect {
  -re "(P|p)assword" { send "admin\r"; exp_continue }
  eof
}
EXPECT
/usr/bin/automationmodetool | sed 's/^/    /'

echo "--- A quiet, predictable desktop"
# Hidden Dock: the bar is one piece, and WiBar has nothing to change on its
# first start (the tests also tell it not to try).
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock autohide-delay -float 0.5
defaults write com.apple.dock show-recents -bool false
defaults write com.apple.dock tilesize -int 48
killall Dock 2>/dev/null || true
# No windows restored from an earlier session, no crash-report dialogs.
defaults write NSGlobalDomain NSQuitAlwaysKeepsWindows -bool false
defaults write com.apple.loginwindow TALLogoutSavesState -bool false
defaults write com.apple.CrashReporter DialogType -string none
# Keep the display awake for as long as a run takes.
sudo pmset -a displaysleep 0 sleep 0 >/dev/null

echo "--- Signing certificate for the builds under test"
# A self-signed certificate that never leaves this image. macOS ties an
# Accessibility grant to who signed the app; signing every build with this
# one certificate lets the grant made below outlive rebuilds.
if ! security find-certificate -c "$IDENTITY" "$KEYCHAIN" >/dev/null 2>&1; then
  tmp="$(mktemp -d)"
  openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -subj "/CN=$IDENTITY" \
    -keyout "$tmp/key.pem" -out "$tmp/cert.pem" \
    -addext "keyUsage=critical,digitalSignature" \
    -addext "extendedKeyUsage=critical,codeSigning" \
    -addext "basicConstraints=critical,CA:false" 2>/dev/null
  openssl pkcs12 -export -inkey "$tmp/key.pem" -in "$tmp/cert.pem" \
    -out "$tmp/identity.p12" -passout pass:e2e -name "$IDENTITY"
  security delete-keychain "$KEYCHAIN" 2>/dev/null || true
  security create-keychain -p e2e "$KEYCHAIN"
  security set-keychain-settings "$KEYCHAIN"
  security unlock-keychain -p e2e "$KEYCHAIN"
  security import "$tmp/identity.p12" -k "$KEYCHAIN" -P e2e -T /usr/bin/codesign >/dev/null
  security set-key-partition-list -S apple-tool:,apple: -s -k e2e "$KEYCHAIN" >/dev/null
  rm -rf "$tmp"
fi
echo "    $(security find-certificate -c "$IDENTITY" -Z "$KEYCHAIN" | grep SHA-1)"

# Shared by scripts/e2e.sh and scripts/e2e-image.sh; sourced, not run.
#
# Names and helpers for the test VMs. Everything here runs on the host.

E2E_DIR="$ROOT/E2E"
BUILD="$ROOT/build/e2e"
STAGE="$BUILD/stage"

# The image the tests run in: built once by e2e-image.sh, cloned for each run.
E2E_IMAGE="${E2E_IMAGE:-wibar-e2e}"
# What that image is made from: a plain macOS install that logs in
# automatically and accepts SSH as admin/admin.
E2E_BASE_IMAGE="${E2E_BASE_IMAGE:-ghcr.io/cirruslabs/macos-golden-gate-vanilla:27.2}"
E2E_USER=admin
E2E_PASSWORD=admin
# Where the staging folder appears inside the guest.
GUEST_SHARE="/Volumes/My Shared Files/e2e"

export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

say() { printf '\033[1m==> %s\033[0m\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

require_tart() {
  command -v tart >/dev/null || die "Tart is not installed — brew install openai/tools/tart"
}

vm_exists() { tart list --quiet 2>/dev/null | grep -qx "$1"; }

# SSH with the image's well-known password and no trace in known_hosts: a
# clone gets a new address and host key on every run.
ASKPASS=""
vm_ssh() {
  local vm="$1"; shift
  if [[ -z "$ASKPASS" ]]; then
    ASKPASS="$(mktemp -t wibar-e2e-askpass)"
    printf '#!/bin/sh\necho %s\n' "$E2E_PASSWORD" > "$ASKPASS"
    chmod 700 "$ASKPASS"
  fi
  SSH_ASKPASS="$ASKPASS" SSH_ASKPASS_REQUIRE=force DISPLAY=none \
    ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o LogLevel=ERROR -o PubkeyAuthentication=no -o ConnectTimeout=5 \
        "$E2E_USER@$(tart ip "$vm")" "$@"
}

# Boots `vm` in the background with the staging folder shared into it and
# waits until it answers SSH with a user logged in at the screen.
# Extra arguments go to `tart run` (--no-graphics, …).
vm_boot() {
  local vm="$1"; shift
  mkdir -p "$STAGE"
  tart run "$vm" --dir="e2e:$STAGE" "$@" >"$BUILD/$vm.log" 2>&1 &
  local waited=0
  until tart ip "$vm" >/dev/null 2>&1 && vm_ssh "$vm" true 2>/dev/null; do
    sleep 2; waited=$((waited + 2))
    kill -0 $! 2>/dev/null || die "VM $vm stopped while booting — see $BUILD/$vm.log"
    (( waited < 300 )) || die "VM $vm did not come up within 5 minutes"
  done
  # UI tests need the desktop, not just a shell.
  waited=0
  until vm_ssh "$vm" 'pgrep -xq Dock && test -d "'"$GUEST_SHARE"'"' 2>/dev/null; do
    sleep 2; waited=$((waited + 2))
    (( waited < 180 )) || die "VM $vm: no desktop session or shared folder after 3 minutes"
  done
}

vm_stop() {
  tart stop "$1" >/dev/null 2>&1 || true
}

# Builds WiBar and the UI test bundle, compiles the fixture apps and lays
# everything out in the staging folder the guest sees.
#
# Signed ad hoc on purpose: the guest re-signs with its own certificate, and
# nothing carrying the developer's real identity enters the VM.
build_and_stage() {
  say "Building WiBar and the UI tests"
  xcodebuild build-for-testing -project "$ROOT/WiBar.xcodeproj" -scheme WiBarE2E \
    -configuration Debug -derivedDataPath "$BUILD/derived" \
    -destination 'platform=macOS,arch=arm64' \
    CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= -quiet

  say "Staging products and fixture apps"
  # Emptied, never removed: a running VM shares this very folder, and a
  # replaced folder leaves the guest holding a dead mount.
  mkdir -p "$STAGE"
  find "$STAGE" -mindepth 1 -maxdepth 1 -exec rm -rf {} +
  mkdir -p "$STAGE/Debug" "$STAGE/results"
  local products="$BUILD/derived/Build/Products"
  ditto "$products/Debug/WiBar.app" "$STAGE/Debug/WiBar.app"
  ditto "$products/Debug/WiBarUITests-Runner.app" "$STAGE/Debug/WiBarUITests-Runner.app"
  cp "$products"/*.xctestrun "$STAGE/WiBarE2E.xctestrun"

  local binary="$BUILD/WindowFixture"
  xcrun swiftc -O -target arm64-apple-macos26.2 "$E2E_DIR/WindowFixture/main.swift" -o "$binary"
  local id app
  for id in A B C; do
    app="$STAGE/Debug/Fixture$id.app"
    mkdir -p "$app/Contents/MacOS"
    cp "$binary" "$app/Contents/MacOS/Fixture$id"
    cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleExecutable</key><string>Fixture$id</string>
	<key>CFBundleIdentifier</key><string>com.new-wave-software.e2e.Fixture$id</string>
	<key>CFBundleName</key><string>Fixture$id</string>
	<key>CFBundlePackageType</key><string>APPL</string>
	<key>CFBundleShortVersionString</key><string>1.0</string>
	<key>CFBundleVersion</key><string>1</string>
	<key>LSMinimumSystemVersion</key><string>26.2</string>
	<key>NSHighResolutionCapable</key><true/>
	<key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST
    codesign --force --sign - "$app" 2>/dev/null
  done
  # The stand-in for a second monitor (see E2E/VirtualDisplay/main.m).
  xcrun clang -fobjc-arc -target arm64-apple-macos26.2 -framework Foundation -framework CoreGraphics \
    "$E2E_DIR/VirtualDisplay/main.m" -o "$STAGE/Debug/VirtualDisplay"
  codesign --force --sign - "$STAGE/Debug/VirtualDisplay" 2>/dev/null

  cp "$E2E_DIR"/guest-*.sh "$E2E_DIR/runner.entitlements" "$STAGE/"
}

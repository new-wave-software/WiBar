#!/bin/bash
# Runs inside the test VM (started by scripts/e2e.sh over SSH): installs the
# staged build, runs the UI tests and hands the results back to the host.
#
#   guest-run.sh [xcodebuild test arguments, e.g. -only-testing:WiBarUITests/ClickBehaviorTests]

set -uo pipefail

SHARE="/Volumes/My Shared Files/e2e"
WORK="$HOME/e2e"
KEYCHAIN="$HOME/Library/Keychains/wibar-e2e.keychain-db"
IDENTITY="WiBar E2E"

# Work on the VM's own disk: code signatures and extended attributes do not
# survive the shared folder.
rm -rf "$WORK"
mkdir -p "$WORK"
ditto "$SHARE/Debug" "$WORK/Debug"
cp "$SHARE/WiBarE2E.xctestrun" "$WORK/"

# Keep one copy of the build as it came — signed ad hoc, so not covered by
# the image's Accessibility grant — for the tests of the first-run
# permission window.
ditto "$WORK/Debug/WiBar.app" "$WORK/Debug/WiBar-untrusted.app"

# The copy under test gets the image's own certificate. The grant made when
# the image was built is tied to that certificate, not to one build, so it
# holds for every build signed here.
#
# Signed without the hardened runtime the shipping app has: a debug build
# keeps its code in dylibs beside the executable, and the runtime's library
# validation only accepts those from the same Apple team — a self-signed
# certificate has none.
security unlock-keychain -p e2e "$KEYCHAIN"
find "$WORK/Debug/WiBar.app" -name '*.dylib' -exec \
  codesign --force --sign "$IDENTITY" --keychain "$KEYCHAIN" {} \; || exit 70
codesign --force --sign "$IDENTITY" --keychain "$KEYCHAIN" "$WORK/Debug/WiBar.app" || exit 70

# Xcode sandboxes the UI test runner. These tests start apps with arguments,
# write WiBar's preferences and talk to the fixtures, none of which a sandbox
# allows, so the runner is re-signed without one.
RUNNER="$WORK/Debug/WiBarUITests-Runner.app"
codesign --force --sign - "$RUNNER/Contents/PlugIns/WiBarUITests.xctest" || exit 70
codesign --force --sign - --entitlements "$SHARE/runner.entitlements" "$RUNNER" || exit 70

# TEST_RUNNER_-prefixed variables reach the test process without the prefix;
# WIBAR_E2E_ROOT is what tells the tests they are in the VM.
export TEST_RUNNER_WIBAR_E2E_ROOT="$WORK/Debug"
[[ -n "${WIBAR_E2E_PROVISION:-}" ]] && export TEST_RUNNER_WIBAR_E2E_PROVISION="$WIBAR_E2E_PROVISION"

rm -rf "$WORK/result.xcresult"
xcodebuild test-without-building \
  -xctestrun "$WORK/WiBarE2E.xctestrun" \
  -destination 'platform=macOS,arch=arm64' \
  -resultBundlePath "$WORK/result.xcresult" \
  "$@" 2>&1 | tee "$WORK/xcodebuild.log"
status=${PIPESTATUS[0]}

rm -rf "$SHARE/results/result.xcresult"
ditto "$WORK/result.xcresult" "$SHARE/results/result.xcresult" 2>/dev/null
cp "$WORK/xcodebuild.log" "$SHARE/results/" 2>/dev/null
exit "$status"

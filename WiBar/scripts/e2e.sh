#!/bin/bash
# Runs the end-to-end tests (WiBarUITests) in a throwaway macOS VM.
#
# Usage (from the Xcode project directory, WiBar/):
#   ./scripts/e2e.sh                          # build, run every test
#   ./scripts/e2e.sh ClickBehaviorTests       # one suite
#   ./scripts/e2e.sh ClickBehaviorTests/testClickFocusesABackgroundWindow
#   ./scripts/e2e.sh --gui                    # show the VM's screen while it runs
#   ./scripts/e2e.sh --keep                   # leave the VM running afterwards
#   ./scripts/e2e.sh --skip-build             # reuse the last build
#
# Each run clones the image made by ./scripts/e2e-image.sh, so every run
# starts from the same machine and nothing a test does survives it. The host
# only builds; WiBar is never started here.
#
# Results land in build/e2e/results/: result.xcresult (open it in Xcode for
# the failure screenshots) and xcodebuild.log.
#
# Environment: E2E_IMAGE picks another image (default wibar-e2e).

set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$PWD"
# shellcheck source=../E2E/lib.sh
source "$ROOT/E2E/lib.sh"

GUI=0 KEEP=0 SKIP_BUILD=0
FILTERS=()
for arg in "$@"; do
  case "$arg" in
    --gui) GUI=1 ;;
    --keep) KEEP=1 ;;
    --skip-build) SKIP_BUILD=1 ;;
    -h|--help) sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) die "unknown option $arg" ;;
    *) FILTERS+=("-only-testing:WiBarUITests/$arg") ;;
  esac
done

require_tart
vm_exists "$E2E_IMAGE" || die "no VM image named $E2E_IMAGE — build it once with ./scripts/e2e-image.sh"

if [[ $SKIP_BUILD -eq 0 ]]; then
  build_and_stage
else
  [[ -d "$STAGE/Debug/WiBar.app" ]] || die "nothing staged yet — run without --skip-build first"
  mkdir -p "$STAGE/results"
  cp "$E2E_DIR"/guest-*.sh "$E2E_DIR/runner.entitlements" "$STAGE/"
fi

VM="wibar-e2e-run-$$"
cleanup() {
  if [[ $KEEP -eq 1 ]]; then
    echo "VM $VM left running — ssh $E2E_USER@$(tart ip "$VM" 2>/dev/null) (password $E2E_PASSWORD);"
    echo "remove it with: tart stop $VM; tart delete $VM"
  else
    vm_stop "$VM"
    tart delete "$VM" >/dev/null 2>&1 || true
  fi
  [[ -n "$ASKPASS" ]] && rm -f "$ASKPASS"
}
trap cleanup EXIT

say "Cloning $E2E_IMAGE"
tart clone "$E2E_IMAGE" "$VM"
say "Booting the VM"
if [[ $GUI -eq 1 ]]; then vm_boot "$VM"; else vm_boot "$VM" --no-graphics; fi

say "Running the tests"
status=0
vm_ssh "$VM" bash "'$GUEST_SHARE/guest-run.sh'" ${FILTERS[@]+"${FILTERS[@]}"} || status=$?

RESULTS="$BUILD/results"
rm -rf "$RESULTS"
mkdir -p "$RESULTS"
if [[ -d "$STAGE/results/result.xcresult" ]]; then
  ditto "$STAGE/results/result.xcresult" "$RESULTS/result.xcresult"
fi
[[ -f "$STAGE/results/xcodebuild.log" ]] && cp "$STAGE/results/xcodebuild.log" "$RESULTS/"

echo
if [[ $status -eq 0 ]]; then
  say "End-to-end tests passed"
else
  say "End-to-end tests FAILED (exit $status) — see $RESULTS/result.xcresult"
fi
exit "$status"

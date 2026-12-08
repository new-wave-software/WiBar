#!/bin/bash
# Builds the VM image the end-to-end tests run in. Run it once, and again
# after updating Xcode or to move to a newer macOS.
#
# Usage (from the Xcode project directory, WiBar/):
#   ./scripts/e2e-image.sh              # build the image "wibar-e2e"
#   ./scripts/e2e-image.sh --force      # replace an existing one
#   ./scripts/e2e-image.sh --gui        # watch the VM's screen meanwhile
#
# What it does:
#   1. clones a plain macOS VM (E2E_BASE_IMAGE; a ~30 GB download the first time),
#   2. copies this Mac's Xcode into it, so tests built here run there,
#   3. sets the VM up for unattended UI testing (E2E/guest-provision.sh),
#   4. creates a signing certificate inside the VM and grants Accessibility
#      to a WiBar build signed with it — the one step that needs the screen,
#      done by a UI test (ProvisioningTests) driving System Settings,
#   5. runs one real test as proof and shuts the VM down.
#
# Environment:
#   E2E_IMAGE       name of the image to build (default wibar-e2e)
#   E2E_BASE_IMAGE  what to build it from (default: macOS 27.2, see E2E/lib.sh)

set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$PWD"
# shellcheck source=../E2E/lib.sh
source "$ROOT/E2E/lib.sh"

FORCE=0 GUI=0
for arg in "$@"; do
  case "$arg" in
    --force) FORCE=1 ;;
    --gui) GUI=1 ;;
    -h|--help) sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option $arg" ;;
  esac
done

require_tart
XCODE_APP="$(cd "$DEVELOPER_DIR/../.." && pwd)"
[[ -d "$XCODE_APP/Contents/Developer" ]] || die "no Xcode at $XCODE_APP"

if vm_exists "$E2E_IMAGE"; then
  [[ $FORCE -eq 1 ]] || die "image $E2E_IMAGE already exists — pass --force to rebuild it"
  vm_stop "$E2E_IMAGE"
  tart delete "$E2E_IMAGE"
fi

build_and_stage

say "Cloning $E2E_BASE_IMAGE"
tart clone "$E2E_BASE_IMAGE" "$E2E_IMAGE"
# Xcode alone is about 10 GB unpacked; the base image leaves less than that free.
tart set "$E2E_IMAGE" --cpu 4 --memory 8192 --display 1440x900 --disk-size 80

trap '[[ -n "$ASKPASS" ]] && rm -f "$ASKPASS"; vm_stop "$E2E_IMAGE"' EXIT

say "Booting the VM"
GRAPHICS=(--no-graphics)
[[ $GUI -eq 1 ]] && GRAPHICS=()
vm_boot "$E2E_IMAGE" ${GRAPHICS[@]+"${GRAPHICS[@]}"}

say "Copying Xcode into the VM (about 10 GB)"
# As a tar stream over SSH: a copy through the shared folder loses every
# symlink, which breaks the frameworks' signatures ("Xcode is damaged").
if ! vm_ssh "$E2E_IMAGE" test -d /Applications/Xcode.app; then
  tar -cf - -C "$(dirname "$XCODE_APP")" "$(basename "$XCODE_APP")" \
    | vm_ssh "$E2E_IMAGE" 'sudo tar -xpf - -C /Applications'
  if [[ "$(basename "$XCODE_APP")" != Xcode.app ]]; then
    vm_ssh "$E2E_IMAGE" "sudo mv '/Applications/$(basename "$XCODE_APP")' /Applications/Xcode.app"
  fi
fi

say "Provisioning (Xcode, UI-test permissions, desktop, signing certificate)"
vm_ssh "$E2E_IMAGE" bash "'$GUEST_SHARE/guest-provision.sh'"

say "Granting Accessibility to WiBar"
vm_ssh "$E2E_IMAGE" WIBAR_E2E_PROVISION=1 bash "'$GUEST_SHARE/guest-run.sh'" \
  -only-testing:WiBarUITests/ProvisioningTests \
  || die "could not grant Accessibility — see $STAGE/results/result.xcresult, or rerun with --gui and flip the WiBar switch in System Settings → Privacy & Security → Accessibility yourself"

say "Proving the image works"
vm_ssh "$E2E_IMAGE" bash "'$GUEST_SHARE/guest-run.sh'" \
  -only-testing:WiBarUITests/WindowTrackingTests/testOpenWindowsAppearAsTabsInOpeningOrder \
  || die "the smoke test failed in the new image — see $STAGE/results/result.xcresult"

say "Shutting down"
vm_ssh "$E2E_IMAGE" 'rm -rf ~/e2e; sudo shutdown -h now' || true
for _ in $(seq 60); do
  tart list 2>/dev/null | grep -E "[[:space:]]$E2E_IMAGE[[:space:]]" | grep -q running || break
  sleep 2
done
trap - EXIT
[[ -n "$ASKPASS" ]] && rm -f "$ASKPASS"

say "Image $E2E_IMAGE is ready — run the tests with ./scripts/e2e.sh"

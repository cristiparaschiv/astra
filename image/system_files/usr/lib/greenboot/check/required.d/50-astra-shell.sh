#!/bin/bash
# Astra health check (greenboot, required): the desktop must be able to start.
# A failure here makes greenboot reboot; after GREENBOOT_MAX_BOOT_ATTEMPTS GRUB
# falls back to the previous deployment (see astra-boot-counting.service).
set -uo pipefail

fail() { echo "astra-health: $*" >&2; exit 1; }

command -v qs >/dev/null 2>&1 || fail "desktop shell binary (qs) is missing"
qs --version >/dev/null 2>&1  || fail "desktop shell binary (qs) does not run"

# Fedora 45 KDE uses Plasma Login Manager, older releases SDDM: check whatever
# display-manager.service points to, instead of naming one.
dm="$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null || true)"
[ -n "$dm" ] && [ -e "$dm" ] || fail "no display manager configured (display-manager.service)"

echo "astra-health: OK (display manager: $(basename "$dm"))"

#!/bin/bash
# Switch an existing Fedora Kinoite system to Astra (PRD §6.1).
#   bash switch-to-astra.sh            check, explain, ask, switch
#   bash switch-to-astra.sh --check    only run the checks
# Your files and personal settings are kept. The current system stays in the boot menu, and
# switch-back.sh returns to stock Kinoite.
set -uo pipefail

IMAGE="${ASTRA_IMAGE:-ghcr.io/cristiparaschiv/astra:latest}"
FEDORA_SUPPORTED=45
MIN_FREE_GB=12
check_only=0; [ "${1:-}" = "--check" ] && check_only=1

ok()   { printf '  \e[32m✓\e[0m %s\n' "$*"; }
warn() { printf '  \e[33m!\e[0m %s\n' "$*"; warnings=$((warnings+1)); }
fail() { printf '  \e[31m✗\e[0m %s\n' "$*"; failures=$((failures+1)); }
warnings=0; failures=0

echo "Checking this computer for Astra…"
. /etc/os-release 2>/dev/null || true
if [ ! -e /run/ostree-booted ]; then fail "This isn't a Fedora Atomic system (no /run/ostree-booted)."
else ok "Fedora Atomic system"; fi
if [ "${VARIANT_ID:-}" = "kinoite" ] || grep -q 'astra' /usr/share/astra/image-info 2>/dev/null; then ok "Variant: ${VARIANT:-Kinoite}"
else warn "Variant is '${VARIANT_ID:-unknown}', Astra is tested on Fedora Kinoite."; fi
if [ "${VERSION_ID:-0}" = "$FEDORA_SUPPORTED" ]; then ok "Fedora $VERSION_ID"
else fail "Fedora ${VERSION_ID:-?} — Astra currently needs Fedora $FEDORA_SUPPORTED."; fi
case "$(uname -m)" in x86_64|aarch64) ok "Architecture $(uname -m)";; *) fail "Architecture $(uname -m) is not supported (x86_64, aarch64).";; esac
command -v bootc >/dev/null && ok "bootc available" || fail "bootc is missing."
free_gb=$(df -BG --output=avail /var 2>/dev/null | tail -1 | tr -dc 0-9)
if [ "${free_gb:-0}" -ge "$MIN_FREE_GB" ]; then ok "${free_gb} GB free (needs $MIN_FREE_GB)"
else fail "Only ${free_gb:-?} GB free on /var; Astra needs about $MIN_FREE_GB GB for the download."; fi
if [ -f /usr/share/astra/image-info ]; then
    warn "Astra is already installed ($(grep ASTRA_VERSION /usr/share/astra/image-info | cut -d= -f2)). Updates arrive automatically."
fi
status=$(rpm-ostree status --json 2>/dev/null)
if echo "$status" | grep -q '"staged" *: *true'; then
    warn "An update is already waiting for a restart; it will be replaced by Astra."
fi
layered=$(echo "$status" | python3 -c 'import json,sys; d=[x for x in json.load(sys.stdin)["deployments"] if x.get("booted")][0]; print(" ".join(d.get("requested-packages",[])))' 2>/dev/null)
if [ -n "$layered" ]; then warn "Extra packages added with rpm-ostree ($layered) will be kept on top of Astra."; fi
if command -v nvidia-smi >/dev/null 2>&1 || lspci 2>/dev/null | grep -qi 'nvidia'; then
    warn "NVIDIA graphics found: Astra doesn't include NVIDIA's own driver yet (the open 'nouveau' driver is used)."
fi

echo
if [ "$failures" -gt 0 ]; then echo "This computer can't switch to Astra yet ($failures problem(s) above)."; exit 1; fi
[ "$check_only" = 1 ] && { echo "Checks passed$([ "$warnings" -gt 0 ] && echo " with $warnings note(s)")."; exit 0; }

cat <<MSG
What happens next:
  • Astra ($IMAGE) is downloaded and prepared next to your current system (about 3 GB).
  • Nothing changes until you restart. After the restart, pick "Astra" on the login screen.
  • Your files and personal settings are kept. On first login Astra asks before changing how your apps look.
  • Your current system stays in the boot menu. To go back: bash switch-back.sh
MSG
read -r -p "Switch to Astra now? [y/N] " answer
case "$answer" in y|Y|yes|Yes) ;; *) echo "Nothing was changed."; exit 0;; esac
sudo bootc switch "$IMAGE" && echo "Done. Restart when you're ready: systemctl reboot"

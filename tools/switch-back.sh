#!/bin/bash
# Return from Astra to stock Fedora Kinoite (PRD §6.1). Your files are kept.
# Removes Astra's boot-counting block from GRUB, then switches back:
#   - if the previous (non-Astra) system is still installed: rpm-ostree rollback
#   - otherwise: bootc switch to the Fedora Kinoite image (downloads ~3 GB)
set -euo pipefail
KINOITE="${KINOITE_IMAGE:-quay.io/fedora-ostree-desktops/kinoite:45}"
[ -f /usr/share/astra/image-info ] || { echo "This system isn't running Astra; nothing to do."; exit 0; }

prev=$(rpm-ostree status --json | python3 -c '
import json,sys
for d in json.load(sys.stdin)["deployments"]:
    if not d.get("booted") and "astra" not in (d.get("container-image-reference") or d.get("origin") or ""):
        print(d.get("version","")); break')
cat <<MSG
Switching back to Fedora Kinoite:
  • Astra's addition to the boot menu (automatic recovery counting) is removed.
  • $( [ -n "$prev" ] && echo "Your previous system ($prev) becomes the default again." || echo "Fedora Kinoite ($KINOITE) is downloaded (about 3 GB).")
  • Your files are kept. Restart afterwards. Astra's look settings stay in your account; the next
    login uses Plasma's own look unless you changed it yourself.
MSG
read -r -p "Continue? [y/N] " answer
case "$answer" in y|Y|yes|Yes) ;; *) echo "Nothing was changed."; exit 0;; esac

# Remove the managed block from /boot/grub2/custom.cfg (see /usr/libexec/astra/ensure-boot-counting)
if sudo test -f /boot/grub2/custom.cfg; then
    remount=0; findmnt -n -o OPTIONS /boot | tr , '\n' | grep -qx ro && { sudo mount -o remount,rw /boot; remount=1; }
    sudo sed -i '/^### BEGIN astra-boot-counting/,/^### END astra-boot-counting ###$/d' /boot/grub2/custom.cfg
    sudo test -s /boot/grub2/custom.cfg || sudo rm -f /boot/grub2/custom.cfg
    [ "$remount" = 1 ] && sudo mount -o remount,ro /boot
    echo "Removed Astra's boot-counting block."
fi
if [ -n "$prev" ]; then sudo rpm-ostree rollback; else sudo bootc switch "$KINOITE"; fi
echo "Done. Restart to finish: systemctl reboot"

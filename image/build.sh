#!/bin/bash
# Astra image build, run as ONE layer (see Containerfile): every extra RUN/COPY layer
# makes podman diff the whole ~8 GB tree, which took ~5 min per layer in the dev VM.
# Inputs (build args): FEDORA_VERSION, ASTRA_VERSION, ASTRA_BREAK, BOOTC_LINT.
# Repository at /src, Astra RPMs at /rpms (from the builder stage).
set -euo pipefail

: "${FEDORA_VERSION:?}" "${ASTRA_VERSION:=dev}" "${ASTRA_BREAK:=0}" "${BOOTC_LINT:=1}"

# --- Packages ---------------------------------------------------------------------
# /rpms: Astra-built RPMs from the builder stage (quickshell, ...), built against this base.
# greenboot: boot health checks + automatic rollback (PRD H1).
shopt -s nullglob
astra_rpms=(/rpms/*/*.rpm)
for want in quickshell astra-shell astra-shell-bridge astra-update-agent astra-branding whitesur-icon-theme whitesur-kde-theme whitesur-gtk-theme; do
    ls /rpms/*/"$want"-[0-9]*.rpm >/dev/null 2>&1 || { echo "missing Astra RPM: $want" >&2; exit 1; }
done
for i in 1 2 3; do
    # zchunk off: Fedora mirrors occasionally serve mismatched .zck metadata.
    dnf -y --setopt=zchunk=False --setopt=install_weak_deps=False install \
        "${astra_rpms[@]}" fastfetch greenboot greenboot-default-health-checks && break
    echo "dnf attempt $i failed, retrying"; dnf clean all; sleep 10
    [ "$i" = 3 ] && exit 1
done
# One OS updater: astra-update-agent. Discover keeps handling apps (Flatpak).
dnf -y remove plasma-discover-rpm-ostree
dnf clean all

# --- Files ------------------------------------------------------------------------
# --no-preserve=ownership: files must be root-owned, not the build user's uid
cp -a --no-preserve=ownership /src/image/system_files/. /
sed -i "s/@ASTRA_VERSION@/${ASTRA_VERSION}/; s/@FEDORA_VERSION@/${FEDORA_VERSION}/" \
    /usr/share/astra/image-info

# --- Branding that touches other packages' files ---------------------------------------
# Papirus: red folders (what papirus-folders does: re-point blue folder links to red variants).
for dir in /usr/share/icons/Papirus/*/places; do
    for link in "$dir"/*.svg; do
        [ -L "$link" ] || continue
        tgt="$(readlink "$link")"
        case "$tgt" in *-blue*) red="${tgt/-blue/-red}"; [ -e "$dir/$red" ] && ln -sfn "$red" "$link" ;; esac
    done
done
gtk-update-icon-cache -q -f /usr/share/icons/Papirus || true
gtk-update-icon-cache -q -f /usr/share/icons/Papirus-Dark || true
fc-cache -f >/dev/null

# Konsole: /etc/xdg/konsolerc belongs to konsole-part, so add Astra's default profile to it
# instead of shipping the file (keeps Konsole's own defaults, e.g. no menu bar).
kwriteconfig6 --file /etc/xdg/konsolerc --group "Desktop Entry" --key DefaultProfile Astra.profile
# KDE Connect: don't start at every login (it announces this computer on every network it joins). Astra's
# /etc/xdg/autostart/astra-kdeconnect.desktop starts it only once a device is paired; opening the app starts it
# on demand. The original autostart entry belongs to kdeconnectd, so hide it here rather than ship a copy.
kwriteconfig6 --file /etc/xdg/autostart/org.kde.kdeconnect.daemon.desktop --group "Desktop Entry" --key Hidden true
# Discover's update notifier: Astra updates the OS and apps automatically (astra-update-agent, per-user timer)
# and says so in the shell, so the notifier's "updates available" messages would be duplicates.
kwriteconfig6 --file /etc/xdg/autostart/org.kde.discover.notifier.desktop --group "Desktop Entry" --key Hidden true

# Boot splash: Astra Plymouth theme, baked into the initramfs (bootc: regenerate it in the image).
plymouth-set-default-theme astra
kver="$(cd /usr/lib/modules && ls | head -1)"
# /root links to /var/roothome, which only exists on an installed system; dracut tries to copy /root and logs a
# (harmless) error without it. Create it for this step only (/var must stay empty in the image).
roothome_created=0; [ -e /var/roothome ] || { mkdir -p /var/roothome; roothome_created=1; }
dracut --no-hostonly --reproducible --force --kver "$kver" "/usr/lib/modules/$kver/initramfs.img"
[ "$roothome_created" = 1 ] && rmdir /var/roothome

# --- Services ---------------------------------------------------------------------
# greenboot isn't enabled by preset; enabling the health check also enables the rollback
# trigger (Also=). astra-boot-counting puts GRUB boot counting in place (see its script).
systemctl enable greenboot-healthcheck.service astra-boot-message.service astra-boot-counting.service astra-update-agent.service astra-flathub.service astra-greeter-defaults.service
# App style (ADR 0012): Astra's Kvantum themes = WhiteSur's style (whitesur-kde-theme) + Astra's colours
# (maps from design/generate.py, in astra-branding). Built here because both packages are needed.
for map in /usr/share/astra/kvantum/AstraEmber*.json; do
    /usr/libexec/astra/kvantum-theme "$map" --templates /usr/share/Kvantum/WhiteSur --out /usr/share/Kvantum --link-svg \
        --aurorae-templates /usr/share/aurorae/themes --aurorae-out /usr/share/aurorae/themes
done
ls -d /usr/share/Kvantum/AstraEmber{,Light,HighContrast} /usr/share/aurorae/themes/AstraEmber{,Light,HighContrast}
# GTK: Astra's GTK themes = WhiteSur GTK (solid, whitesur-gtk-theme) recoloured (same maps)
for map in /usr/share/astra/kvantum/AstraEmber*.json; do
    /usr/libexec/astra/gtk-theme "$map" --source /usr/share/themes --out /usr/share/themes
done
ls -d /usr/share/themes/AstraEmber{,Light,HighContrast}

# Signed updates (PRD §7.3): Astra images must be signed with Astra's key. bootc enforces this for systems
# installed with --enforce-container-sigpolicy (tools/switch-to-astra.sh, the installer). Skipped until the
# key exists (tools/setup-signing.sh).
if [ -f /etc/pki/containers/astra.pub ]; then
    python3 - <<'PY'
import json, os
# Signed Astra images (ADR 0010/PRD 7.3). rpm-ostree/bootc enforce signatures only if the policy's top-level
# default is not "accept anything", so: default reject, every transport explicitly accepted (podman, Toolbx and
# Flatpak keep working with any registry), and Astra's own images require Astra's signature.
path = "/etc/containers/policy.json"
policy = json.load(open(path if os.path.exists(path) else "/usr/share/containers/policy.json"))
policy["default"] = [{"type": "reject"}]
transports = policy.setdefault("transports", {})
for t in ["docker", "atomic", "containers-storage", "dir", "docker-archive", "docker-daemon",
          "oci", "oci-archive", "sif", "tarball"]:
    transports.setdefault(t, {}).setdefault("", [{"type": "insecureAcceptAnything"}])
transports["docker"]["ghcr.io/cristiparaschiv/astra"] = [{
    "type": "sigstoreSigned",
    "keyPath": "/etc/pki/containers/astra.pub",
    "signedIdentity": {"type": "matchRepository"},
}]
json.dump(policy, open(path, "w"), indent=4)
PY
else
    echo "WARNING: no /etc/pki/containers/astra.pub - image signature policy not installed"
fi

# Privacy (PRD §7.3: no telemetry without opt-in): turn off Fedora's weekly anonymous "countme" ping.
systemctl mask rpm-ostree-countme.timer rpm-ostree-countme.service

# --- TEST ONLY (spike step 4) ---------------------------------------------------------
# ASTRA_BREAK=1 simulates an update that breaks the desktop shell. Never for real builds.
if [ "$ASTRA_BREAK" = 1 ]; then
    rm -f /usr/bin/qs /usr/bin/quickshell
    echo "ASTRA_BROKEN=1" >> /usr/share/astra/image-info
fi

# --- Clean up package-manager state (bootc lint: /run, /var/log, /var must be clean) ---
rm -rf /run/dnf /var/log/dnf5.log* /var/cache/libdnf5 /var/lib/dnf /var/cache/ldconfig/aux-cache

# --- Lint -------------------------------------------------------------------------
# BOOTC_LINT=0 only for local builds under CPU emulation (linter needs syscalls that
# user-mode emulators lack). Native builds (VM, CI) lint.
if [ "$BOOTC_LINT" = 1 ]; then bootc container lint; else echo "bootc lint skipped"; fi

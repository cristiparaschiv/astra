#!/bin/bash
# Astra image build, run as ONE layer (see Containerfile): every extra RUN/COPY layer
# makes podman diff the whole ~8 GB tree, which took ~5 min per layer in the dev VM.
# Inputs (build args): FEDORA_VERSION, ASTRA_VERSION, ASTRA_BREAK, BOOTC_LINT. Context at /ctx.
set -euo pipefail

: "${FEDORA_VERSION:?}" "${ASTRA_VERSION:=dev}" "${ASTRA_BREAK:=0}" "${BOOTC_LINT:=1}"

# --- Packages ---------------------------------------------------------------------
# quickshell: Astra shell runtime. Spike: COPR errornointernet/quickshell (Fedora's own
#   repo has an older snapshot). Repo file removed afterwards so hosts don't keep it.
# greenboot: boot health checks + automatic rollback (PRD H1).
curl -fsSL --retry 3 -o /etc/yum.repos.d/_copr-quickshell.repo \
  "https://copr.fedorainfracloud.org/coprs/errornointernet/quickshell/repo/fedora-${FEDORA_VERSION}/errornointernet-quickshell-fedora-${FEDORA_VERSION}.repo"
for i in 1 2 3; do
    # zchunk off: Fedora mirrors occasionally serve mismatched .zck metadata.
    dnf -y --setopt=zchunk=False install \
        fastfetch quickshell greenboot greenboot-default-health-checks && break
    echo "dnf attempt $i failed, retrying"; dnf clean all; sleep 10
    [ "$i" = 3 ] && exit 1
done
rm -f /etc/yum.repos.d/_copr-quickshell.repo
dnf clean all

# --- Files ------------------------------------------------------------------------
# --no-preserve=ownership: files must be root-owned, not the build user's uid
cp -a --no-preserve=ownership /ctx/system_files/. /
sed -i "s/@ASTRA_VERSION@/${ASTRA_VERSION}/; s/@FEDORA_VERSION@/${FEDORA_VERSION}/" \
    /usr/share/astra/image-info

# --- Services ---------------------------------------------------------------------
# greenboot isn't enabled by preset; enabling the health check also enables the rollback
# trigger (Also=). astra-boot-counting puts GRUB boot counting in place (see its script).
systemctl enable greenboot-healthcheck.service astra-boot-counting.service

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

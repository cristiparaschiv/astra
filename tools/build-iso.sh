#!/bin/bash
# Build Astra's installer ISO with bootc-image-builder (anaconda-iso), for the architecture of this machine.
#   sudo tools/build-iso.sh [image-ref] [--unattended]
#     image-ref     default ghcr.io/cristiparaschiv/astra:testing (pulled into root podman storage)
#     --unattended  CI install-test variant (erases the first disk, creates user astratest)
# Output: build/iso/bootiso/install.iso  (+ a SHA256SUMS file)
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
image="ghcr.io/cristiparaschiv/astra:testing"
config="$root/image/iso/installer.toml"
for a in "$@"; do
    case "$a" in
        --unattended) config="$root/tests/iso/unattended.toml" ;;
        *) image="$a" ;;
    esac
done
out="$root/build/iso"
rm -rf "$out"; mkdir -p "$out"
[ "$(id -u)" = 0 ] || { echo "run with sudo (bootc-image-builder needs root podman)" >&2; exit 1; }

case "$image" in localhost/*) ;; *) podman pull -q "$image" >/dev/null ;; esac
podman run --rm --privileged --pull=newer \
    --security-opt label=type:unconfined_t \
    -v /var/lib/containers/storage:/var/lib/containers/storage \
    -v "$config:/config.toml:ro" \
    -v "$out:/output" \
    quay.io/centos-bootc/bootc-image-builder:latest \
    --type anaconda-iso --rootfs btrfs "$image"
iso="$out/bootiso/install.iso"
[ -f "$iso" ] || { echo "no ISO produced" >&2; exit 1; }
( cd "$(dirname "$iso")" && sha256sum install.iso > SHA256SUMS )
ls -la "$iso"; cat "$(dirname "$iso")/SHA256SUMS"

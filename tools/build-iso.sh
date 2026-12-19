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
# The installed system follows the channel the ISO was built from (a :testing ISO follows :testing), so it
# never "updates" to an older image right after installing.
channel="${image%@*}"
case "$channel" in localhost/*) channel="ghcr.io/cristiparaschiv/astra:testing" ;; esac
rendered=$(mktemp); trap 'rm -f "$rendered"' EXIT
sed "s|@ASTRA_CHANNEL@|$channel|g" "$config" > "$rendered"; chmod 644 "$rendered"
config="$rendered"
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

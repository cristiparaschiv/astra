#!/bin/bash
# Boot test (CI, x86_64 with KVM): turn a built Astra image into a disk with bootc-image-builder, boot it in
# QEMU, and pass only if greenboot's health checks pass and the login manager starts.
#   sudo tools/test/boot-test.sh <image-ref-in-root-podman-storage> [timeout-seconds]
# Output: tests/boot/out/serial.log (full console log, kept as a CI artifact).
set -euo pipefail
image="${1:?image reference (in root podman storage)}"
timeout="${2:-900}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
out="$root/tests/boot/out"
rm -rf "$out"; mkdir -p "$out"
[ -e /dev/kvm ] || { echo "no /dev/kvm: the boot test needs hardware virtualisation" >&2; exit 2; }

echo "== Disk image (bootc-image-builder)"
podman run --rm --privileged --pull=newer \
    --security-opt label=type:unconfined_t \
    -v /var/lib/containers/storage:/var/lib/containers/storage \
    -v "$root/tests/boot/bib-config.toml:/config.toml:ro" \
    -v "$out:/output" \
    quay.io/centos-bootc/bootc-image-builder:latest \
    --type qcow2 --rootfs btrfs "$image"
disk=$(find "$out" -name '*.qcow2' | head -1)
[ -n "$disk" ] || { echo "no qcow2 produced" >&2; exit 1; }
ls -la "$disk"

echo "== Boot (QEMU/KVM, up to ${timeout}s)"
log="$out/serial.log"; : > "$log"
qemu-system-x86_64 -enable-kvm -cpu host -smp 4 -m 6144 -machine q35 \
    -drive "file=$disk,if=virtio,format=qcow2" \
    -device virtio-vga -display none \
    -nic user,model=virtio-net-pci \
    -serial "file:$log" -monitor none -daemonize -pidfile "$out/qemu.pid"
trap 'kill "$(cat "$out/qemu.pid")" 2>/dev/null || true' EXIT

pass_health="astra-health: OK"
pass_dm="Started plasmalogin.service"
deadline=$(( $(date +%s) + timeout ))
while [ "$(date +%s)" -lt "$deadline" ]; do
    # astra-health prints "astra-health: OK (...)" or "astra-health: <what is wrong>"
    if grep -E "astra-health: " "$log" | grep -q -v "astra-health: OK" \
       || grep -q -E "Failed to start greenboot-healthcheck|greenboot-healthcheck.service: Failed|Boot Status is RED" "$log"; then
        echo "FAIL: health checks failed"; grep -E "greenboot|astra-health" "$log" | tail -20; exit 1
    fi
    if grep -q "$pass_health" "$log" && grep -q "$pass_dm" "$log"; then
        echo "PASS: health checks OK and login manager started after $(( timeout - (deadline - $(date +%s)) ))s"
        grep -E "astra-health|plasmalogin.service|greenboot" "$log" | head -10
        exit 0
    fi
    sleep 10
done
echo "FAIL: timed out after ${timeout}s"; tail -40 "$log"; exit 1

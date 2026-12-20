#!/bin/bash
# Boot test (CI, x86_64 with KVM): turn a built Astra image into a disk with bootc-image-builder, boot it in
# QEMU, and pass only if greenboot's health checks pass and the login manager starts.
#   sudo tools/test/boot-test.sh <image-ref-in-root-podman-storage> [timeout-seconds]
#   sudo tools/test/boot-test.sh --disk <qcow2> [timeout-seconds]   (boot an existing disk, e.g. after an install)
# BOOT_TEST_UEFI_VARS=<OVMF vars file>: boot with UEFI firmware (as installed by the ISO) instead of BIOS.
# Output: tests/boot/out/serial.log (full console log, kept as a CI artifact).
set -euo pipefail
disk=""
if [ "${1:-}" = "--disk" ]; then disk="${2:?qcow2 path}"; shift 2; else image="${1:?image reference (in root podman storage)}"; shift; fi
timeout="${1:-900}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
out="$root/tests/boot/out"
mkdir -p "$out"
[ -e /dev/kvm ] || { echo "no /dev/kvm: the boot test needs hardware virtualisation" >&2; exit 2; }

if [ -z "$disk" ]; then
echo "== Disk image (bootc-image-builder)"
rm -rf "$out/qcow2"
podman run --rm --privileged --pull=newer \
    --security-opt label=type:unconfined_t \
    -v /var/lib/containers/storage:/var/lib/containers/storage \
    -v "$root/tests/boot/bib-config.toml:/config.toml:ro" \
    -v "$out:/output" \
    quay.io/centos-bootc/bootc-image-builder:latest \
    --type qcow2 --rootfs btrfs "$image"
disk=$(find "$out" -name '*.qcow2' | head -1)
[ -n "$disk" ] || { echo "no qcow2 produced" >&2; exit 1; }
fi
ls -la "$disk"

echo "== Boot (QEMU/KVM, up to ${timeout}s)"
log="$out/serial.log"; : > "$log"
firmware=()
if [ -n "${BOOT_TEST_UEFI_VARS:-}" ]; then
    firmware=(-drive "if=pflash,format=raw,readonly=on,file=${OVMF_CODE:-/usr/share/OVMF/OVMF_CODE_4M.fd}"
              -drive "if=pflash,format=raw,file=$BOOT_TEST_UEFI_VARS")
fi
qemu-system-x86_64 -enable-kvm -cpu host -smp 4 -m 6144 -machine q35 "${firmware[@]}" \
    -drive "file=$disk,if=virtio,format=qcow2" \
    -device virtio-vga -display none \
    -nic user,model=virtio-net-pci \
    -serial "file:$log" -monitor none -daemonize -pidfile "$out/qemu.pid"
trap 'kill "$(cat "$out/qemu.pid")" 2>/dev/null || true' EXIT

# greenboot reaches greenboot-success.target only when all required health checks passed; that line survives
# a busy serial console better than greenboot's own log line.
pass_health="Reached target greenboot-success.target"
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
        # (display only; || true: head closing the pipe early must not fail a passed test under pipefail)
        grep -E "astra-health|plasmalogin.service|greenboot" "$log" | head -10 || true
        exit 0
    fi
    sleep 10
done
echo "FAIL: timed out after ${timeout}s"; tail -40 "$log"; exit 1

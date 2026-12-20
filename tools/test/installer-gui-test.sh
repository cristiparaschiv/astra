#!/bin/bash
# Installer test (x86_64 or aarch64; KVM if available, else emulation): boot the *interactive* installer ISO the way a person would and check
# that the graphical installer comes up and waits for the user (disk, account), instead of falling back to
# text mode. Collects the installer's own log (Anaconda sends it over a virtio serial port) and screenshots.
#   sudo tools/test/installer-gui-test.sh <install.iso> [seconds]
# Output: tests/installer/out/{anaconda.log,serial.log,screen-*.png}
# INSTALLER_TEST_GPU / INSTALLER_TEST_DISPLAY: e.g. virtio-gpu-gl-pci + egl-headless,rendernode=/dev/dri/renderD128
# to test a 3D (virgl) GPU like UTM's "hardware OpenGL acceleration".
set -uo pipefail
iso="${1:?ISO}"; wait="${2:-420}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
out="$root/tests/installer/out"; rm -rf "$out"; mkdir -p "$out"
qemu-img create -q -f qcow2 "$out/disk.qcow2" 40G
accel=(-accel tcg); [ -w /dev/kvm ] && accel=(-enable-kvm -cpu host)
case "$(uname -m)" in
  x86_64)
    code=$(ls /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/edk2/ovmf/OVMF_CODE.fd 2>/dev/null | head -1)
    vars=$(ls /usr/share/OVMF/OVMF_VARS_4M.fd /usr/share/edk2/ovmf/OVMF_VARS.fd 2>/dev/null | head -1)
    qemu=(qemu-system-x86_64 -machine q35); gpu=${INSTALLER_TEST_GPU:-virtio-vga}
    # shellcheck disable=SC2054  # commas are QEMU option syntax, not array separators
    media=(-drive file="$out/disk.qcow2",if=virtio,format=qcow2 -cdrom "$iso" -boot once=d) ;;
  aarch64)
    code=$(ls /usr/share/AAVMF/AAVMF_CODE.fd /usr/share/edk2/aarch64/QEMU_EFI-silent-pflash.raw 2>/dev/null | head -1)
    vars=$(ls /usr/share/AAVMF/AAVMF_VARS.fd /usr/share/edk2/aarch64/vars-template-pflash.raw 2>/dev/null | head -1)
    qemu=(qemu-system-aarch64 -machine virt); [ "${accel[0]}" = -accel ] && accel=(-accel tcg -cpu max)
    gpu=${INSTALLER_TEST_GPU:-virtio-gpu-pci}
    # no -boot on ARM: boot order per device (installer CD first, empty disk second)
    # shellcheck disable=SC2054  # commas are QEMU option syntax, not array separators
    media=(-device virtio-scsi-pci
           -drive if=none,id=cd,media=cdrom,readonly=on,file="$iso" -device scsi-cd,drive=cd,bootindex=0
           -drive if=none,id=hd,format=qcow2,file="$out/disk.qcow2" -device virtio-blk-pci,drive=hd,bootindex=1) ;;
esac
cp "$vars" "$out/vars.fd"
"${qemu[@]}" "${accel[@]}" -smp 4 -m 6144 \
    -drive if=pflash,format=raw,readonly=on,file="$code" \
    -drive if=pflash,format=raw,file="$out/vars.fd" \
    "${media[@]}" \
    -device "$gpu" -device qemu-xhci -device usb-kbd -display "${INSTALLER_TEST_DISPLAY:-none}" \
    -device virtio-serial-pci \
    -chardev file,id=alog,path="$out/anaconda.log" \
    -device virtserialport,chardev=alog,name=org.fedoraproject.anaconda.log.0 \
    -serial file:"$out/serial.log" \
    -monitor unix:"$out/monitor.sock",server,nowait \
    -nic user,model=virtio-net-pci -daemonize -pidfile "$out/qemu.pid" \
    || { echo "FAIL: QEMU did not start"; exit 2; }
trap 'kill "$(cat "$out/qemu.pid")" 2>/dev/null || true' EXIT
shot() { echo "screendump $out/screen-$1.ppm" | socat - UNIX-CONNECT:"$out/monitor.sock" >/dev/null 2>&1
         sleep 1; [ -f "$out/screen-$1.ppm" ] && convert "$out/screen-$1.ppm" "$out/screen-$1.png" 2>/dev/null && rm -f "$out/screen-$1.ppm"; }
for t in $(seq 60 60 "$wait"); do sleep 60; shot "$t"; echo "t=${t}s: $(grep -c . "$out/anaconda.log" 2>/dev/null) log lines"; done

chmod -R a+r "$out"
echo "== Installer log: interface"
grep -i -E "display mode|text mode|graphical|insufficient|wayland|kiosk|xorg|X server|gui|webui|traceback|error" "$out/anaconda.log" | head -40 || true
if grep -q -i "insufficient" "$out/anaconda.log"; then echo "FAIL: kickstart insufficient"; exit 1; fi
if grep -q -i -E "display mode = t|starting text mode|text mode" "$out/anaconda.log"; then echo "FAIL: installer fell back to text mode"; exit 1; fi
if grep -q -i -E "display mode = g|starting graphical|gui" "$out/anaconda.log"; then echo "PASS: graphical installer is up (see screenshots)"; exit 0; fi
echo "UNKNOWN: check screenshots and anaconda.log"; exit 1

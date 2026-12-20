#!/bin/bash
# Installer test (CI, x86_64 with KVM): boot the *interactive* installer ISO the way a person would and check
# that the graphical installer comes up and waits for the user (disk, account), instead of falling back to
# text mode. Collects the installer's own log (Anaconda sends it over a virtio serial port) and screenshots.
#   sudo tools/test/installer-gui-test.sh <install.iso> [seconds]
# Output: tests/installer/out/{anaconda.log,serial.log,screen-*.png}
set -uo pipefail
iso="${1:?ISO}"; wait="${2:-420}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
out="$root/tests/installer/out"; rm -rf "$out"; mkdir -p "$out"
qemu-img create -q -f qcow2 "$out/disk.qcow2" 40G
cp /usr/share/OVMF/OVMF_VARS_4M.fd "$out/vars.fd"
qemu-system-x86_64 -enable-kvm -cpu host -smp 4 -m 6144 -machine q35 \
    -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
    -drive if=pflash,format=raw,file="$out/vars.fd" \
    -drive file="$out/disk.qcow2",if=virtio,format=qcow2 \
    -cdrom "$iso" -boot once=d \
    -device virtio-vga -display none \
    -device virtio-serial-pci \
    -chardev file,id=alog,path="$out/anaconda.log" \
    -device virtserialport,chardev=alog,name=org.fedoraproject.anaconda.log.0 \
    -serial file:"$out/serial.log" \
    -monitor unix:"$out/monitor.sock",server,nowait \
    -nic user,model=virtio-net-pci -daemonize -pidfile "$out/qemu.pid"
trap 'kill "$(cat "$out/qemu.pid")" 2>/dev/null || true' EXIT
shot() { echo "screendump $out/screen-$1.ppm" | socat - UNIX-CONNECT:"$out/monitor.sock" >/dev/null 2>&1
         sleep 1; [ -f "$out/screen-$1.ppm" ] && convert "$out/screen-$1.ppm" "$out/screen-$1.png" 2>/dev/null && rm -f "$out/screen-$1.ppm"; }
for t in $(seq 60 60 "$wait"); do sleep 60; shot "$t"; echo "t=${t}s: $(grep -c . "$out/anaconda.log" 2>/dev/null) log lines"; done

echo "== Installer log: interface"
grep -i -E "display mode|text mode|graphical|insufficient|wayland|kiosk|xorg|X server|gui|webui|traceback|error" "$out/anaconda.log" | head -40 || true
if grep -q -i "insufficient" "$out/anaconda.log"; then echo "FAIL: kickstart insufficient"; exit 1; fi
if grep -q -i -E "display mode = t|starting text mode|text mode" "$out/anaconda.log"; then echo "FAIL: installer fell back to text mode"; exit 1; fi
if grep -q -i -E "display mode = g|starting graphical|gui" "$out/anaconda.log"; then echo "PASS: graphical installer is up (see screenshots)"; exit 0; fi
echo "UNKNOWN: check screenshots and anaconda.log"; exit 1

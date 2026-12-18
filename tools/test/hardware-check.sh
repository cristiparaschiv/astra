#!/bin/bash
# Hardware report for a real machine running Astra. Collects what's detected and working and flags known
# problems; leaves out serial numbers, MAC addresses and network names, so the report can be shared.
#   bash hardware-check.sh            (as your user, in the Astra session; asks for sudo once)
# Writes ~/astra-hardware-report.txt and prints a summary.
set -uo pipefail
out="$HOME/astra-hardware-report.txt"
warn=0
section() { printf '\n== %s\n' "$*"; }
ok()   { printf '  ok    %s\n' "$*"; }
note() { printf '  note  %s\n' "$*"; }
bad()  { printf '  CHECK %s\n' "$*"; warn=$((warn+1)); }
# remove serials, MACs, UUIDs
scrub() { sed -E 's/([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}/<mac>/g; s/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/<uuid>/g; s/(serial|Serial|SERIAL)[^,]*/\1 <removed>/g'; }

# Root is needed for a few checks (boot log, input devices); without it those are skipped.
if sudo -v 2>/dev/null; then S() { sudo "$@"; }; else S() { sudo -n "$@" 2>/dev/null; }; fi
{
echo "Astra hardware report — $(date -u +%F)"

section "System"
. /etc/os-release; echo "  $PRETTY_NAME"
grep -E 'ASTRA_VERSION' /usr/share/astra/image-info 2>/dev/null | sed 's/^/  /'
echo "  model: $(cat /sys/class/dmi/id/sys_vendor 2>/dev/null) $(cat /sys/class/dmi/id/product_name 2>/dev/null)"
echo "  firmware: BIOS $(cat /sys/class/dmi/id/bios_version 2>/dev/null) ($(cat /sys/class/dmi/id/bios_date 2>/dev/null))"
echo "  kernel: $(uname -r)   cpu: $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | xargs)"
echo "  memory: $(free -h | awk '/Mem:/{print $2}')"

section "Boot and updates"
sb=$(timeout 10 mokutil --sb-state 2>/dev/null | head -1); [ -n "$sb" ] && echo "  secure boot: $sb" || note "secure boot: unknown (mokutil missing)"
[ -d /sys/firmware/efi ] && ok "UEFI boot" || note "legacy BIOS boot"
S bootc status --format=humanreadable 2>/dev/null | grep -E 'Booted image|Staged|Rollback|Version' | sed 's/^/  /' | scrub
st=$(systemctl is-active greenboot-healthcheck.service); [ "$st" = active ] && ok "health checks passed this boot" || bad "greenboot health check: $st"
S grep -q astra-boot-counting /boot/grub2/custom.cfg 2>/dev/null && ok "automatic recovery (boot counting) installed" || bad "boot counting block missing in /boot/grub2/custom.cfg"

section "Graphics and displays"
lspci -nnk 2>/dev/null | grep -A3 -E 'VGA|3D|Display' | grep -E 'VGA|3D|Display|driver in use' | sed 's/^/  /'
lsmod | grep -q '^amdgpu' && ok "amdgpu driver loaded" || note "amdgpu not loaded"
command -v glxinfo >/dev/null && timeout 10 glxinfo -B 2>/dev/null | grep -E 'OpenGL renderer' | sed 's/^/  /'
XDG_RUNTIME_DIR=/run/user/$(id -u) timeout 10 kscreen-doctor -o 2>/dev/null | sed 's/\x1b\[[0-9;]*m//g' | grep -E '^Output|Modes|Scale' | cut -c1-110 | scrub | sed 's/^/  /'
backlights=(/sys/class/backlight/*)
if [ -e "${backlights[0]}" ]; then ok "backlight control: ${backlights[*]##*/}"; else bad "no backlight control (brightness keys won't work)"; fi

section "Network"
timeout 10 nmcli -t -f DEVICE,TYPE,STATE device 2>/dev/null | grep -v -E 'loopback|bridge|tun' | sed 's/^/  /'
lspci -nnk 2>/dev/null | grep -A3 -i 'network' | grep -E 'Network|driver in use' | sed 's/^/  /'
timeout 10 nmcli -t -f TYPE device 2>/dev/null | grep -qx wifi && ok "Wi-Fi device present" || bad "no Wi-Fi device"
rfkill list 2>/dev/null | grep -B1 -E 'blocked: yes' | sed 's/^/  blocked: /' || true

section "Bluetooth, audio, camera, input"
timeout 10 bluetoothctl show 2>/dev/null | grep -E 'Powered|Name' | sed 's/^/  /' | scrub || true
timeout 10 bluetoothctl show >/dev/null 2>&1 && ok "Bluetooth adapter present" || bad "no Bluetooth adapter"
timeout 10 wpctl status 2>/dev/null | sed -n '/Sinks:/,/Sources:/p' | grep -E '[0-9]+\.' | cut -c1-90 | sed 's/^/  sink /'
timeout 10 wpctl status 2>/dev/null | grep -q -E 'Sinks:' && ok "audio (PipeWire) running" || bad "no audio sinks"
ls /dev/video* >/dev/null 2>&1 && ok "camera device(s): $(ls /dev/video* | wc -l)" || note "no camera found"
S libinput list-devices 2>/dev/null | grep -E '^Device:' | grep -i -E 'touchpad|keyboard|pen|touch' | sed 's/^/  /'
command -v fprintd-list >/dev/null && lsusb 2>/dev/null | grep -i -E 'fingerprint|goodix|synaptics.*fp' | sed 's/^/  fingerprint: /' | scrub

section "Power"
timeout 10 upower -e 2>/dev/null | grep -q battery && timeout 10 upower -i "$(timeout 10 upower -e | grep battery | head -1)" | grep -E 'state|percentage|capacity|energy-full:|energy-full-design' | sed 's/^/  /'
echo "  sleep modes: $(cat /sys/power/mem_sleep 2>/dev/null)"
grep -q '\[s2idle\]' /sys/power/mem_sleep 2>/dev/null && note "sleep uses s2idle (modern standby): check battery drain overnight"
timeout 10 powerprofilesctl list 2>/dev/null | grep -E '^\*|^ ' | grep -E 'performance|balanced|power-saver' | sed 's/^/  /' | tr -s ' '

section "Firmware and errors"
missing=$(S journalctl -k -b --no-pager -o cat 2>/dev/null | grep -i -E 'firmware.*(failed|not found|missing)|Direct firmware load.*failed' | sort -u)
[ -z "$missing" ] && ok "no missing firmware" || { bad "missing firmware:"; echo "$missing" | sed 's/^/    /'; }
errs=$(S journalctl -b -p err --no-pager -o cat 2>/dev/null | sort | uniq -c | sort -rn | head -12)
[ -z "$errs" ] && ok "no errors in this boot's log" || { note "errors in this boot's log (most frequent):"; echo "$errs" | cut -c1-150 | scrub | sed 's/^/    /'; }
timeout 10 fwupdmgr get-devices --no-unreported-check 2>/dev/null | grep -E '^[├└]|Current version' | grep -v 'Unknown Device' | head -20 | scrub | sed 's/^/  firmware: /' || true

section "Summary"
echo "  items to check: $warn"
} 2>&1 | tee "$out"
echo; echo "Report saved: $out"

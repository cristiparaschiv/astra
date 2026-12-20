#!/bin/bash
# Fast development loop for the Astra shell (PRD §9.3): no image rebuild.
# Syncs shell/ from this machine to the dev VM; Quickshell hot-reloads on change.
#
# Usage (from the Mac):
#   tools/dev/shell-sync.sh            # sync once
#   tools/dev/shell-sync.sh --start    # sync, then (re)start the dev shell unit in the VM session
#   tools/dev/shell-sync.sh --logs     # follow the dev shell's log
#   tools/dev/shell-sync.sh --shot F   # take a screenshot of the VM session into file F
#   tools/dev/shell-sync.sh --install-shortcut   # Alt+F1 → launcher (dev desktop file)
#
# Note: live reload updates the UI, but IpcHandler functions that already existed keep their
# old code (new ones are picked up). After changing an IPC function, use --start.
# Host alias: ASTRA_DEV_HOST (default astra-dev, see docs/spike/00-vm-setup.md).
set -euo pipefail

host="${ASTRA_DEV_HOST:-astra-dev}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
entry="${ASTRA_SHELL_ENTRY:-shell/shell.qml}"
[ -f "$root/$entry" ] || entry="shell/spike/shell.qml"   # until M1 creates shell/shell.qml

session_env='export XDG_RUNTIME_DIR=/run/user/$(id -u) DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u)/bus; export WAYLAND_DISPLAY=$(basename $(ls $XDG_RUNTIME_DIR/wayland-[0-9] 2>/dev/null | head -1))'

rsync -a --delete "$root/shell/" "$host:astra/shell/"
echo "synced shell/ → $host:~/astra/shell"

case "${1:-}" in
  --start)
    # In the Astra session the packaged shell (astra-shell.service) runs; the dev shell replaces it until logout.
    ssh "$host" "$session_env; systemctl --user stop astra-shell 2>/dev/null; systemctl --user stop astra-dev-shell 2>/dev/null; systemctl --user reset-failed astra-dev-shell 2>/dev/null;
      systemd-run --user --unit=astra-dev-shell -p Restart=on-failure -E QT_QPA_PLATFORM=wayland -E WAYLAND_DISPLAY=\$WAYLAND_DISPLAY \
        -E QML_IMPORT_PATH=\$HOME/astra/build/bridge/qml -E ASTRA_WALLPAPER_DIR=\$HOME/astra/branding/wallpapers -E ASTRA_LIBEXEC=\$HOME/astra/branding/libexec -E ASTRA_KVANTUM_MAPS=\$HOME/astra/branding/kvantum -E ASTRA_KVANTUM_TEMPLATES=\$HOME/.config/Kvantum/WhiteSur -E ASTRA_AURORAE_TEMPLATES=\$HOME/.local/share/aurorae/themes -E ASTRA_GTK_SOURCE=\$HOME/wsgtk \
        qs -p \$HOME/astra/$entry >/dev/null && echo 'dev shell started ($entry)'" ;;
  --logs)
    ssh "$host" "journalctl --user -u astra-dev-shell -f -o cat" ;;
  --install-shortcut)
    ssh "$host" "$session_env; mkdir -p ~/.local/share/applications && cp ~/astra/shell/dev/astra-launcher.desktop ~/.local/share/applications/ && kbuildsycoca6 >/dev/null 2>&1; echo 'shortcut installed (may need a re-login to register)'" ;;
  --shot)
    out="${2:?file}"
    # remove the previous shot first: if spectacle fails, scp must fail too (not copy a stale image)
    ssh "$host" "$session_env; rm -f /tmp/astra-shot.png; timeout 20 spectacle -b -n -f -o /tmp/astra-shot.png >/dev/null 2>&1" && scp -q "$host:/tmp/astra-shot.png" "$out" && echo "screenshot → $out" ;;
esac

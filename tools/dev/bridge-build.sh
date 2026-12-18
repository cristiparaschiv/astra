#!/bin/bash
# Build Astra.Bridge in the dev VM, without an image rebuild (PRD §9.3).
# Output: ~/astra/build/bridge/qml/Astra/Bridge (the dev shell adds ~/astra/build/bridge/qml to QML_IMPORT_PATH).
# Usage (from the Mac): tools/dev/bridge-build.sh
set -euo pipefail
host="${ASTRA_DEV_HOST:-astra-dev}"
root="$(cd "$(dirname "$0")/../.." && pwd)"

rsync -a --delete "$root/bridge/" "$host:astra/bridge/"
rsync -a "$root/tools/dev/bridge-dev.Containerfile" "$host:astra/tools/dev/"
ssh "$host" 'set -e
  cd ~/astra
  podman image exists astra-bridge-dev || podman build -q -t astra-bridge-dev -f tools/dev/bridge-dev.Containerfile tools/dev >/dev/null
  host_qt=$(rpm -q --qf "%{VERSION}" qt6-qtbase); box_qt=$(podman run --rm astra-bridge-dev rpm -q --qf "%{VERSION}" qt6-qtbase)
  [ "${host_qt%.*}" = "${box_qt%.*}" ] || echo "WARNING: Qt mismatch: OS $host_qt, build container $box_qt (rebuild astra-bridge-dev)"
  podman run --rm -v "$HOME/astra:/src:z" -w /src astra-bridge-dev sh -c "
    cmake -S bridge -B build/bridge -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo >/dev/null &&
    cmake --build build/bridge 2>&1 | grep -E \"error|warning|Linking\" || true"
  ls build/bridge/qml/Astra/Bridge/'

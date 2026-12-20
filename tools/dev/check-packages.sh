#!/bin/bash
# Fast pre-check before an image build: build every Astra package (not Quickshell) in a small
# Fedora container, running %build/%install/%files for real. Catches spec mistakes in ~1–2 min
# instead of failing a 15-minute image build. Run in the dev VM: tools/dev/check-packages.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
podman run --rm --security-opt label=disable -v "$PWD:/src:ro" registry.fedoraproject.org/fedora:45 bash -c '
  set -e
  dnf -q -y --setopt=zchunk=False install rpm-build dnf5-plugins >/dev/null 2>&1
  cp -r /src/packaging /tmp/packaging
  # build-rpms.sh expects /src/packaging; run it against the read-only repo, output to /rpms
  mkdir -p /rpms
  /src/packaging/build-rpms.sh astra-shell astra-shell-bridge astra-update-agent astra-branding whitesur-icon-theme whitesur-kde-theme whitesur-gtk-theme 2>&1 \
    | grep -E "^(error|Built:)|Bad exit|^astra-.*\.rpm$|line [0-9]+:" || true
  ls /rpms'

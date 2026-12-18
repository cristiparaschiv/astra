#!/bin/bash
# Build astra-update-agent in the dev VM (no image rebuild). Output: ~/astra/build/agent/release/astra-update-agent
# Usage (from the Mac): tools/dev/agent-build.sh
set -euo pipefail
host="${ASTRA_DEV_HOST:-astra-dev}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
rsync -a --delete --exclude target "$root/services/" "$host:astra/services/"
rsync -a "$root/tools/dev/agent-dev.Containerfile" "$host:astra/tools/dev/"
ssh "$host" 'set -e
  cd ~/astra
  podman image exists astra-agent-dev || podman build -q -t astra-agent-dev -f tools/dev/agent-dev.Containerfile tools/dev >/dev/null
  mkdir -p build/agent build/cargo-home
  podman run --rm -v "$HOME/astra:/src:z" -w /src/services/update-agent -e CARGO_TARGET_DIR=/src/build/agent -e CARGO_HOME=/src/build/cargo-home astra-agent-dev \
    cargo build --release 2>&1 | grep -E "^(error|warning)|Finished|-->" || true
  ls -la build/agent/release/astra-update-agent'

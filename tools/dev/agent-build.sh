#!/bin/bash
# Build astra-update-agent in the dev VM (no image rebuild). Output: ~/astra/build/agent/release/astra-update-agent
# Usage (from the Mac): tools/dev/agent-build.sh [--test]   (--test: run the unit tests instead)
set -euo pipefail
host="${ASTRA_DEV_HOST:-astra-dev}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
cmd="cargo build --release --locked"
[ "${1:-}" = "--test" ] && cmd="cargo test --locked"
rsync -a --delete --exclude target "$root/services/" "$host:astra/services/"
rsync -a "$root/tools/dev/agent-dev.Containerfile" "$host:astra/tools/dev/"
ssh "$host" "CMD='$cmd' bash -s" <<'REMOTE'
set -e
  cd ~/astra
  podman image exists astra-agent-dev || podman build -q -t astra-agent-dev -f tools/dev/agent-dev.Containerfile tools/dev >/dev/null
  mkdir -p build/agent build/cargo-home
  podman run --rm -v "$HOME/astra:/src:z" -w /src/services/update-agent -e CARGO_TARGET_DIR=/src/build/agent -e CARGO_HOME=/src/build/cargo-home astra-agent-dev \
    $CMD 2>&1 | grep -E "^(error|warning)|Finished|-->|^test |test result" || true
  [ "${CMD#cargo test}" != "$CMD" ] || ls -la build/agent/release/astra-update-agent
REMOTE

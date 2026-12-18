#!/bin/bash
# Build the Astra image locally (dev VM or any host with podman), with correct caching.
#
# Content hashes as build args make cache invalidation explicit and visible (recent buildah also
# hashes bind-mount contents; the Containerfile mounts only what each step reads). We pass content hashes as build
# args instead: quickshell rebuilds only when its packaging changes, Astra's packages when
# shell/, bridge/ or packaging/ change, and the final stage when any of those or image/ change.
#
# Usage: tools/dev/build-image.sh [tag] [extra podman build args...]
#   e.g. tools/dev/build-image.sh localhost/astra:dev
#        tools/dev/build-image.sh localhost/astra:broken --build-arg ASTRA_BREAK=1
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root"
tag="${1:-localhost/astra:dev}"; shift || true

hash_dir() { find "$@" -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -c1-12; }
qs_hash="$(hash_dir packaging/quickshell packaging/build-rpms.sh)"
astra_hash="$(hash_dir packaging shell bridge)"
source_hash="$(hash_dir packaging shell bridge image)"
version="45.dev.$(date +%Y%m%d).${source_hash:0:8}"

echo "quickshell=$qs_hash astra=$astra_hash source=$source_hash version=$version tag=$tag"
start=$(date +%s)
# Build and tag the builder stages first, so `podman image prune` (disk cleanup) keeps their cache.
for stage in qs-builder astra-builder; do
    sudo podman build -q -f image/Containerfile --target "$stage" \
        --build-arg QS_HASH="$qs_hash" --build-arg ASTRA_HASH="$astra_hash" \
        -t "localhost/astra-cache:$stage" . >/dev/null
done
sudo podman build -f image/Containerfile \
    --build-arg QS_HASH="$qs_hash" \
    --build-arg ASTRA_HASH="$astra_hash" \
    --build-arg SOURCE_HASH="$source_hash" \
    --build-arg ASTRA_VERSION="$version" \
    -t "$tag" "$@" .
echo "built $tag in $(( $(date +%s) - start ))s"
# Free space: drop layers of earlier builds (tagged images and the cached builder stages are kept).
sudo podman image prune -f >/dev/null && echo "pruned old build layers ($(sudo podman system df --format '{{.Size}}' | head -1) in images)"

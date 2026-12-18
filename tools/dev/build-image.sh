#!/bin/bash
# Build the Astra image locally (dev VM or any host with podman), with correct caching.
#
# podman does not include files read through RUN --mount in its cache key, so an edit to
# build.sh or a spec could silently reuse an old layer. We pass content hashes as build
# args instead: the builder stage reruns only when packaging/ changes, the final stage
# only when image/ or packaging/ changes.
#
# Usage: tools/dev/build-image.sh [tag] [extra podman build args...]
#   e.g. tools/dev/build-image.sh localhost/astra:dev
#        tools/dev/build-image.sh localhost/astra:broken --build-arg ASTRA_BREAK=1
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root"
tag="${1:-localhost/astra:dev}"; shift || true

hash_dir() { find "$@" -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -c1-12; }
packaging_hash="$(hash_dir packaging)"
source_hash="$(hash_dir packaging image)"
version="45.dev.$(date +%Y%m%d).${source_hash:0:8}"

echo "packaging=$packaging_hash source=$source_hash version=$version tag=$tag"
start=$(date +%s)
sudo podman build -f image/Containerfile \
    --build-arg PACKAGING_HASH="$packaging_hash" \
    --build-arg SOURCE_HASH="$source_hash" \
    --build-arg ASTRA_VERSION="$version" \
    -t "$tag" "$@" .
echo "built $tag in $(( $(date +%s) - start ))s"

#!/bin/bash
# Move Astra to the newest Fedora base (PRD §9: base bump). Resolves the current multi-arch digests of the
# pinned tags and rewrites BASE_IMAGE / BUILD_IMAGE in image/Containerfile. Review the diff, then build and test
# in the dev VM (tools/dev/check-packages.sh, tools/dev/build-image.sh) before committing.
#   tools/bump-base.sh            (needs skopeo; from the Mac it runs skopeo in the dev VM)
#   tools/bump-base.sh --check    only report whether a newer base exists (exit 10 if so)
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cf="$root/image/Containerfile"
check=0; [ "${1:-}" = "--check" ] && check=1

digest() {   # multi-arch (manifest list) digest of an image tag
    if command -v skopeo >/dev/null; then skopeo inspect --raw "docker://$1" | sha256sum | cut -d' ' -f1
    else ssh -o ControlPath=none "${ASTRA_DEV_HOST:-astra-dev}" "skopeo inspect --raw docker://$1 | sha256sum | cut -d' ' -f1"; fi
}
changed=0
for arg in BASE_IMAGE BUILD_IMAGE; do
    line=$(grep -E "^ARG $arg=" "$cf")
    ref=${line#*=}; tag=${ref%@*}; old=${ref#*@sha256:}
    new=$(digest "$tag")
    [ ${#new} -eq 64 ] || { echo "$arg: could not resolve $tag" >&2; exit 1; }
    if [ "$new" = "$old" ]; then echo "$arg: $tag is current"; continue; fi
    echo "$arg: $tag  ${old:0:12} -> ${new:0:12}"
    changed=1
    if [ "$check" = 0 ]; then
        sed -i.bak "s|^ARG $arg=.*|ARG $arg=$tag@sha256:$new|" "$cf"; rm -f "$cf.bak"
    fi
done
if [ "$changed" = 1 ] && [ "$check" = 1 ]; then exit 10; fi
[ "$changed" = 0 ] || echo "Updated image/Containerfile. Next: check-packages.sh, build-image.sh, boot it, then commit."

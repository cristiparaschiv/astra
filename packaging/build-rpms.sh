#!/bin/bash
# Build all Astra RPMs inside the pinned base image (Containerfile "builder" stage),
# so binaries match the exact libraries the final image ships (ADR-0003).
#
#   /src  = repository root (read-only bind mount)
#   /rpms = output directory
#
# Guard: installing build dependencies must not change any package that is already in
# the base image. If it would, the Fedora repos are ahead of the pinned base; the fix is
# to bump the base digest, not to build against libraries the image doesn't have.
set -euo pipefail

SRC=/src/packaging
OUT=/rpms
TOP=/tmp/rpmbuild
mkdir -p "$OUT" "$TOP"/{SOURCES,SPECS,BUILD,RPMS,SRPMS}

retry() { for i in 1 2 3; do "$@" && return 0; echo "attempt $i failed: $*"; sleep 10; done; return 1; }
DNF=(dnf -y --setopt=zchunk=False --setopt=install_weak_deps=False)

rpm -qa --qf '%{NAME}.%{ARCH} %{EVR}\n' | sort > /tmp/pkgs-base

retry "${DNF[@]}" install rpm-build dnf5-plugins

specs=("$SRC"/*/*.spec)
for spec in "${specs[@]}"; do
    dir="$(dirname "$spec")"
    # sources: "<sha256>  <url>  <filename>", comments allowed
    if [ -f "$dir/sources" ]; then
        grep -v -E '^\s*(#|$)' "$dir/sources" | while read -r sum url file; do
            retry curl -fsSL -o "$TOP/SOURCES/$file" "$url"
            echo "$sum  $TOP/SOURCES/$file" | sha256sum -c -
        done
    fi
    find "$dir" -maxdepth 1 -type f ! -name sources ! -name '*.spec' -exec cp {} "$TOP/SOURCES/" \;
    retry "${DNF[@]}" builddep "$spec"
done

# Guard: no package from the base may have changed.
rpm -qa --qf '%{NAME}.%{ARCH} %{EVR}\n' | sort > /tmp/pkgs-after
changed="$(join /tmp/pkgs-base /tmp/pkgs-after | awk '$2 != $3')"
if [ -n "$changed" ]; then
    echo "ERROR: build dependencies changed packages from the base image:" >&2
    echo "$changed" | sed 's/^/  /' >&2
    echo "The Fedora repos are ahead of the pinned base. Bump the base digest in image/Containerfile." >&2
    exit 1
fi

for spec in "${specs[@]}"; do
    rpmbuild -bb --define "_topdir $TOP" "$spec"
done

find "$TOP/RPMS" -name '*.rpm' ! -name '*-debuginfo-*' ! -name '*-debugsource-*' -exec cp {} "$OUT/" \;
echo "Built:"; ls -1 "$OUT"

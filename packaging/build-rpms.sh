#!/bin/bash
# Build Astra RPMs inside a Containerfile builder stage.
#
#   build-rpms.sh [--guard] <package-dir-name>...
#   /src  = repository root (read-only bind mount)
#   /rpms = output directory
#
# Sources: packaging/<pkg>/sources ("<sha256> <url> <file>", downloaded and verified) and/or
#          packaging/<pkg>/local-source (repo paths, packed as <name>-<version>.tar.gz).
# --guard: fail if installing build dependencies changes the Qt packages of the base image. Used in the
#          builder that runs FROM the OS base image: Quickshell uses Qt's private API and must be built
#          against exactly the image's Qt (ADR 0003). Other packages may drift (the repos are often a day
#          ahead of the Kinoite image, e.g. a CUPS update pulled in by qt6-qtbase-devel); that is reported
#          but doesn't stop the build.
set -euo pipefail

guard=0
[ "${1:-}" = "--guard" ] && { guard=1; shift; }
[ "$#" -gt 0 ] || { echo "usage: $0 [--guard] <pkg>..." >&2; exit 2; }

SRC=/src/packaging
OUT=/rpms
TOP=/tmp/rpmbuild
mkdir -p "$OUT" "$TOP"/{SOURCES,SPECS,BUILD,RPMS,SRPMS}

retry() { for i in 1 2 3; do "$@" && return 0; echo "attempt $i failed: $*"; sleep 10; done; return 1; }
DNF=(dnf -y --setopt=zchunk=False --setopt=install_weak_deps=False)

rpm -qa --qf '%{NAME}.%{ARCH} %{EVR}\n' | sort > /tmp/pkgs-before
retry "${DNF[@]}" install rpm-build dnf5-plugins systemd-rpm-macros

specs=()
for pkg in "$@"; do
    dir="$SRC/$pkg"
    spec="$(ls "$dir"/*.spec)"
    specs+=("$spec")
    if [ -f "$dir/sources" ]; then
        grep -v -E '^\s*(#|$)' "$dir/sources" | while read -r sum url file; do
            retry curl -fsSL -o "$TOP/SOURCES/$file" "$url"
            echo "$sum  $TOP/SOURCES/$file" | sha256sum -c -
        done
    fi
    if [ -f "$dir/local-source" ]; then
        # local-source: one repository path (e.g. "shell" or "services/update-agent"), packed as
        # <name>-<version>/ with its contents.
        name="$(rpmspec -q --srpm --qf '%{name}' "$spec")"
        version="$(rpmspec -q --srpm --qf '%{version}' "$spec")"
        rel="$(grep -v -E '^\s*(#|$)' "$dir/local-source" | head -1)"
        tar -C "/src/$(dirname "$rel")" --exclude='.DS_Store' --exclude='target' \
            -czf "$TOP/SOURCES/$name-$version.tar.gz" \
            --transform "s|^$(basename "$rel")|$name-$version|" "$(basename "$rel")"
    fi
    find "$dir" -maxdepth 1 -type f ! -name sources ! -name local-source ! -name '*.spec' -exec cp {} "$TOP/SOURCES/" \;
    retry "${DNF[@]}" builddep "$spec"
done

if [ "$guard" = 1 ]; then
    rpm -qa --qf '%{NAME}.%{ARCH} %{EVR}\n' | sort > /tmp/pkgs-after
    changed="$(join /tmp/pkgs-before /tmp/pkgs-after | awk '$2 != $3')"
    qt_changed="$(echo "$changed" | grep -E '^qt6-' || true)"
    if [ -n "$qt_changed" ]; then
        echo "ERROR: build dependencies changed Qt from the base image:" >&2
        echo "$qt_changed" | sed 's/^/  /' >&2
        echo "Fedora's repos have a newer Qt than the base. Bump BASE_IMAGE (tools/bump-base.sh) once" >&2
        echo "Kinoite publishes an image with it." >&2
        exit 1
    fi
    if [ -n "$changed" ]; then
        echo "Note: build dependencies are newer than the base for (not Qt, not used by Quickshell's ABI):"
        echo "$changed" | sed 's/^/  /'
    fi
fi

for spec in "${specs[@]}"; do
    rpmbuild -bb --define "_topdir $TOP" "$spec"
done

find "$TOP/RPMS" -name '*.rpm' ! -name '*-debuginfo-*' ! -name '*-debugsource-*' -exec cp {} "$OUT/" \;
echo "Built:"; ls -1 "$OUT"

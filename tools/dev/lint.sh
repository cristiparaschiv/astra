#!/bin/bash
# Static checks for everything that isn't compiled: shell scripts (ShellCheck), generated theme files in sync
# with design/themes.json, desktop entries. Runs in a container: locally in the dev VM, or directly in CI.
#   tools/dev/lint.sh            (from the Mac: runs in the VM)
#   tools/dev/lint.sh --here     (inside the lint container / CI)
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
if [ "${1:-}" != "--here" ]; then
    host="${ASTRA_DEV_HOST:-astra-dev}"
    rsync -a --delete --exclude .git --exclude /build "$root/" "$host:astra/"
    exec ssh "$host" 'cd ~/astra && podman build -q -t astra-lint -f tools/dev/lint.Containerfile tools/dev >/dev/null &&
        podman run --rm --security-opt label=disable -v "$PWD:/src:ro" -w /src astra-lint tools/dev/lint.sh --here'
fi
cd "$root"
fail=0

echo "== ShellCheck"
mapfile -t scripts < <( { find . -name '*.sh' -not -path './build/*' -not -path './.git/*';
    grep -rlE '^#!/(usr/)?bin/(env )?(ba)?sh' image/system_files/usr/libexec image/system_files/usr/lib/greenboot branding/libexec 2>/dev/null; } | sort -u)
if shellcheck -S warning "${scripts[@]}"; then echo "ok: ${#scripts[@]} scripts"; else fail=1; fi

echo "== Generated theme files match design/themes.json"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cp -a design shell branding "$tmp/"
( cd "$tmp" && python3 design/generate.py >/dev/null )
if diff -r -q shell/style/Themes.qml "$tmp/shell/style/Themes.qml" >/dev/null \
   && diff -r -q branding/color-schemes "$tmp/branding/color-schemes" >/dev/null \
   && diff -r -q branding/konsole "$tmp/branding/konsole" >/dev/null; then
    echo "ok"
else
    echo "out of date: run python3 design/generate.py and commit the result"; fail=1
fi

echo "== Desktop entries"
# (shell/session/astra.desktop is a login-session file, not an app entry: different keys, not checked here)
entries=()
for f in shell/session/*.desktop branding/xdg/autostart/*.desktop; do
    [ "$(basename "$f")" = astra.desktop ] || entries+=("$f")
done
if desktop-file-validate --no-hints "${entries[@]}"; then echo "ok"; else fail=1; fi

exit $fail

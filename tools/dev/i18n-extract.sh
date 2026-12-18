#!/bin/bash
# Extract all translatable shell strings (qsTr) into shell/translations/astra.ts (the template for
# translators). Translations go in shell/translations/astra_<lang>.ts; the package build turns them
# into .qm files. Runs lupdate in the bridge dev container in the VM.
# Usage (from the Mac): tools/dev/i18n-extract.sh
set -euo pipefail
host="${ASTRA_DEV_HOST:-astra-dev}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
rsync -a --delete "$root/shell/" "$host:astra/shell/"
rsync -a "$root/tools/dev/bridge-dev.Containerfile" "$host:astra/tools/dev/"
ssh "$host" 'set -e; cd ~/astra
  podman build -q -t astra-bridge-dev -f tools/dev/bridge-dev.Containerfile tools/dev >/dev/null
  mkdir -p shell/translations
  podman run --rm -v "$HOME/astra:/src:z" -w /src astra-bridge-dev sh -c "
    /usr/lib64/qt6/bin/lupdate -silent -extensions qml -no-obsolete shell/shell.qml shell/services shell/style shell/surfaces -ts shell/translations/astra.ts"
  echo "strings: $(grep -c "<source>" shell/translations/astra.ts)"'
scp -q "$host:astra/shell/translations/astra.ts" "$root/shell/translations/astra.ts"

#!/bin/bash
# One-time: create Astra's image-signing key pair (cosign) and give the private half to GitHub Actions.
#   - private key + password: ~/.astra-signing/ (keep a backup somewhere safe, e.g. a password manager)
#     and GitHub secrets COSIGN_PRIVATE_KEY / COSIGN_PASSWORD (used by build-image.yml to sign)
#   - public key: image/system_files/etc/pki/containers/astra.pub (shipped in the image; computers accept
#     Astra updates only if signed with the private half)
# Runs cosign in a container (Docker or Podman). Run it yourself, from the repository root:
#   tools/setup-signing.sh
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
repo="${ASTRA_REPO:-cristiparaschiv/astra}"
dir="$HOME/.astra-signing"
pub="$root/image/system_files/etc/pki/containers/astra.pub"
runtime=$(command -v docker || command -v podman) || { echo "needs docker or podman" >&2; exit 1; }
command -v gh >/dev/null || { echo "needs the GitHub CLI (gh), logged in" >&2; exit 1; }

if [ -e "$dir/cosign.key" ]; then
    echo "A key already exists in $dir; not overwriting. Delete it first to make a new one." >&2; exit 1
fi
mkdir -p "$dir"; chmod 700 "$dir"
COSIGN_PASSWORD=$(openssl rand -base64 32); export COSIGN_PASSWORD
umask 077
printf '%s' "$COSIGN_PASSWORD" > "$dir/cosign.password"
"$runtime" run --rm -e COSIGN_PASSWORD -v "$dir:/k" -w /k gcr.io/projectsigstore/cosign:v2.4.1 \
    generate-key-pair >/dev/null
gh secret set COSIGN_PRIVATE_KEY -R "$repo" < "$dir/cosign.key"
gh secret set COSIGN_PASSWORD -R "$repo" < "$dir/cosign.password"
mkdir -p "$(dirname "$pub")"
install -m 644 "$dir/cosign.pub" "$pub"
echo
echo "Done."
echo "  private key + password: $dir   (back these up; never commit them)"
echo "  GitHub secrets set:     COSIGN_PRIVATE_KEY, COSIGN_PASSWORD on $repo"
echo "  public key:             ${pub#"$root"/}   (commit this)"

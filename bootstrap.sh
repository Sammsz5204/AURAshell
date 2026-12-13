#!/usr/bin/env bash
# Run from a reviewed copy. Optional argument is an unpacked release bundle.
set -euo pipefail
fail() { printf 'Aura: %s\n' "$*" >&2; exit 1; }
(( EUID != 0 )) || fail 'Run as the desktop user.'
[[ $(uname -sm) == 'Linux x86_64' ]] || fail 'Requires Linux x86_64.'
(( $# <= 1 )) || fail 'Usage: bash bootstrap.sh [bundle-directory]'
name=aura-linux-x86_64
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
if (( $# )); then
    cp -- "$1/$name" "$1/SHA256SUMS" "$tmp/"
else
    repo=Sammsz5204/AURAshell
    fetch() { curl --proto '=https' --proto-redir '=https' -fsSL --retry 2 "$1" -o "$2"; }
    fetch "https://api.github.com/repos/$repo/releases/latest" "$tmp/meta" ||
        fail 'No accessible published release. Use a verified local bundle.'
    for asset in "$name" SHA256SUMS; do
        url=$(python3 -IB - "$tmp/meta" "$asset" "$repo" <<'PY'
import json, sys
path, name, repo = sys.argv[1:]
with open(path) as stream:
    matches = [a['browser_download_url'] for a in json.load(stream)['assets'] if a['name'] == name]
if len(matches) != 1 or not matches[0].startswith(f'https://github.com/{repo}/releases/download/'):
    sys.exit('Missing or unexpected release asset: ' + name)
print(matches[0])
PY
)
        fetch "$url" "$tmp/$asset"
    done
fi
(cd "$tmp"; grep -E "^[a-f0-9]{64}  $name$" SHA256SUMS | sha256sum --check --strict -) ||
    fail 'Invalid checksum. Nothing installed.'
bin=$HOME/.local/bin
mkdir -p "$bin"
dest=$bin/aura
[[ ! -L $dest ]] || fail "Refusing symlink $dest"
if [[ -e $dest ]]; then
    [[ -f $dest && -x $dest ]] && cmp -s "$dest" "$tmp/$name" || fail "Review existing $dest before replacing it."
else
    stage=$(mktemp "$bin/.aura.XXXXXXXX")
    trap 'rm -f -- "$stage"; rm -rf -- "$tmp"' EXIT
    install -m 755 "$tmp/$name" "$stage"
    ln "$stage" "$dest"
fi
printf 'Aura CLI installed. Run %s doctor\n' "$dest"

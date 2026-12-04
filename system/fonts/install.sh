#!/bin/sh
# Installs Google Sans Flex, casquinha's UI font, for every user (the
# greeter runs as its own user and can't see ~/.local/share/fonts). Not in
# the Arch repos: taken from Google Fonts' repository (OFL) and checked
# against the hash below. Run with sudo; re-run with a new hash to update.
set -eu

[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 1; }

base=https://raw.githubusercontent.com/google/fonts/main/ofl/googlesansflex
file='GoogleSansFlex[ROND,opsz,slnt,wdth,wght].ttf'
sha256=a9ac770798857d5e8ac593ced42b22e40a7c08cec98319f92b0eccc2783a77ba
dest=/usr/local/share/fonts/google-sans-flex

# Already there with this hash: nothing to download
if echo "$sha256  $dest/$file" | sha256sum -c --quiet - 2>/dev/null; then
    echo "already installed"
    exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL -o "$tmp/font.ttf" "$base/GoogleSansFlex%5BROND,opsz,slnt,wdth,wght%5D.ttf"
curl -fsSL -o "$tmp/OFL.txt" "$base/OFL.txt"
echo "$sha256  $tmp/font.ttf" | sha256sum -c --quiet -

install -Dm644 "$tmp/font.ttf" "$dest/$file"
install -Dm644 "$tmp/OFL.txt" "$dest/OFL.txt"
fc-cache -f "$dest"
echo "installed to $dest"

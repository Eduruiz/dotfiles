#!/bin/sh
# Installs the pacman hook that keeps pkglist.txt (at the dotfiles' root)
# up to date. Run with sudo from anywhere; re-run after changing the hook.
# The script goes to a root-owned place: the hook runs it as root.
set -eu

[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 1; }
user=${SUDO_USER:?run with sudo from your user}
here=$(dirname "$(readlink -f "$0")")
dotfiles=$(dirname "$(dirname "$here")")

install -Dm644 "$here/pkglist.hook" /etc/pacman.d/hooks/pkglist.hook
install -Dm755 "$here/pkglist-sync.sh" /etc/pacman.d/hooks.bin/pkglist-sync
sed -i -e "s|@USER@|$user|" -e "s|@LIST@|$dotfiles/pkglist.txt|" /etc/pacman.d/hooks.bin/pkglist-sync

/etc/pacman.d/hooks.bin/pkglist-sync
echo "installed; $dotfiles/pkglist.txt is current"

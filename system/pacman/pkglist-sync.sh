#!/bin/sh
# Writes the packages installed on purpose from the official repos
# (pacman -Qqen: no dependencies, nothing foreign) to the dotfiles'
# pkglist.txt, which a reinstall feeds back:
#   sudo pacman -S --needed - < pkglist.txt
# Runs as root from pkglist.hook; the file is written as its owner, so a
# link put in its place can't point root at another file.
# @USER@ and @LIST@ are filled in by install.sh.
user=@USER@
list=@LIST@

[ -d "$(dirname "$list")" ] || exit 0
runuser -u "$user" -- sh -c 'pacman -Qqen > "$1.tmp" && mv -f "$1.tmp" "$1"' sh "$list"

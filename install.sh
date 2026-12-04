#!/bin/sh
# One-line install on a fresh Arch (archinstall: user, network, bootloader):
#
#   curl -fsSL https://duruiz.com.br/setup | sh
#
# (that address serves this file; so does
# https://raw.githubusercontent.com/Eduruiz/dotfiles/main/install.sh)
#
# Installs git, clones the repo to ~/.dotfiles (or updates it if it's there)
# and runs bootstrap.sh. Everything sits in main(), called on the last line:
# a download cut short runs nothing.

main() {
    set -eu
    # DOTFILES_REPO: clone from elsewhere (a test VM, a fork)
    repo="${DOTFILES_REPO:-https://github.com/Eduruiz/dotfiles.git}"
    dir="$HOME/.dotfiles"

    [ "$(id -u)" -ne 0 ] || { echo "run as your user, not root" >&2; exit 1; }
    # Piped into sh, stdin is the script: questions (sudo, pacman, chsh) go
    # to the terminal
    [ -r /dev/tty ] || { echo "needs a terminal (sudo asks for your password)" >&2; exit 1; }

    command -v git >/dev/null || sudo pacman -S --needed --noconfirm git </dev/tty
    if [ -d "$dir/.git" ]; then
        git -C "$dir" pull --ff-only
    else
        git clone "$repo" "$dir"
    fi
    exec "$dir/bootstrap.sh" "$@" </dev/tty
}

main "$@"

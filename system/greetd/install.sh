#!/bin/sh
# Installs the login screen (greetd + casquinha-greeter). Run with sudo from
# anywhere; re-run after changing the greeter, its Hyprland config or the
# session's monitor rules. Doesn't enable greetd; once, as root:
#   systemctl disable <current display manager> && systemctl enable greetd.service
# Login lid handling (docked laptop): ../logind/lid.conf goes to
# /etc/systemd/logind.conf.d/lid.conf.
set -eu

[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 1; }
user=${SUDO_USER:?run with sudo from your user}
home=$(getent passwd "$user" | cut -d: -f6)
here=$(dirname "$(readlink -f "$0")")
dotfiles=$(dirname "$(dirname "$here")")
dest=/etc/greetd/casquinha

install -Dm644 "$here/config.toml" /etc/greetd/config.toml
sed -i "s/@USER@/$user/" /etc/greetd/config.toml
install -Dm644 "$here/hyprland.lua" "$dest/hyprland.lua"
install -Dm755 "$here/session.sh" "$dest/session.sh"
install -Dm755 "$here/session-locked.sh" "$dest/session-locked.sh"
install -Dm755 "$here/greeter.sh" "$dest/greeter.sh"
install -Dm644 "$dotfiles/hypr/.config/hypr/conf/monitors.lua" "$dest/conf/monitors.lua"

rm -rf "$dest/greeter"
install -d "$dest/greeter"
install -m644 "$dotfiles/quickshell/.config/quickshell/casquinha-greeter/"*.qml "$dest/greeter/"

cursor="$home/.local/share/icons/Bibata-Modern-Classic"
if [ -d "$cursor" ]; then
    rm -rf "$dest/icons"
    install -d "$dest/icons"
    cp -rL "$cursor" "$dest/icons/"
    chmod -R a+rX "$dest/icons"
fi

# Shared data, written by casquinha (GreeterSync) and read by the greeter
install -d -m755 -o "$user" -g "$(id -gn "$user")" /var/lib/casquinha-greeter

echo "installed to $dest"

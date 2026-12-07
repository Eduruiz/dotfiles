#!/bin/sh
# Sets a machine up from these dotfiles: Arch packages, config links (stow),
# the system pieces (pacman hook, UI font, greeter, logind, iwd for Wi-Fi), services,
# Flatpak apps, mise tools, icon theme and cursor, desktop defaults.
#
# Run it as your user from a base Arch install (archinstall: user, network,
# bootloader), with the repo cloned to ~/.dotfiles; it asks for sudo when it
# needs it. Safe to run again: each step skips or redoes what is there.
#
# After the reboot, `bootstrap.sh --finish` (the login notification's
# "Finish setup" opens it) does what needs the Hyprland session or an
# account: the Hyprland plugin, Tailscale, GitHub, the git identity, the
# ntfy topic.
set -eu

dotfiles=$(dirname "$(readlink -f "$0")")
[ "$(id -u)" -ne 0 ] || { echo "run as your user, not root" >&2; exit 1; }
# The pacman hook and the Flatpak list write back into ~/.dotfiles
[ "$dotfiles" = "$HOME/.dotfiles" ] || { echo "clone the repo to ~/.dotfiles" >&2; exit 1; }
cd "$dotfiles"

# Config packages linked into ~. systemd goes file by file (--no-folding):
# `systemctl --user enable` writes into ~/.config/systemd/user, which must
# not end up a link into the repo.
stow_packages="ctags fcitx5 fontconfig git gtk hypr icons kitty local mise nvim p10k profile qt6ct quickshell scripts tmux yazi zathura zsh"
stow_unfolded="systemd"

system_services="NetworkManager bluetooth systemd-resolved systemd-timesyncd tailscaled paccache.timer greetd"
user_services="hyprpolkitagent gnome-keyring-daemon.socket gcr-ssh-agent.socket flatpak-list.path"

# Icon theme the Casquinha theme sits on (github.com/vinceliuice/Tela-icon-theme),
# pinned to a reviewed commit
tela_repo=https://github.com/vinceliuice/Tela-icon-theme
tela_commit=a1fffc5bfab716bd022dd228ee96fe3965cdb33d

# Cursor (github.com/ful1e5/Bibata_Cursor); the greeter copies it too
bibata_url=https://github.com/ful1e5/Bibata_Cursor/releases/download/v2.0.7/Bibata-Modern-Classic.tar.xz
bibata_sha256=7d3495864e5bbef02f5e77de760b2905903b63c71495a78ef6306d19a3b556d8

# Reverse tethering for Android over adb (github.com/Genymobile/gnirehtet);
# not packaged, last release 2021
gnirehtet_url=https://github.com/Genymobile/gnirehtet/releases/download/v2.5.1/gnirehtet-rust-linux64-v2.5.1.zip
gnirehtet_sha256=dee55499ca4fef00ce2559c767d2d8130163736d43fdbce753e923e75309c275

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

# Left for the session: Hyprland shows a notification at login while this
# file is there (hypr/conf/execs.lua); --finish deletes it once all is done
next_steps="${XDG_STATE_HOME:-$HOME/.local/state}/bootstrap-next-steps.txt"
plugin_url=https://github.com/yayuuu/hyprland-scroll-overview

# What --finish does, each checked the same way here and at the end of a
# run (which lists only what's left, or nothing). The keyring lookup has a
# timeout: from a console it can't ask to unlock.
has_plugin() { hyprpm list 2>/dev/null | grep -q scrolloverview; }
has_tailscale() { tailscale status >/dev/null 2>&1; }
has_identity() { [ -n "$(git config --global user.email)" ]; }
has_github() { gh auth status >/dev/null 2>&1; }
has_ntfy() { timeout 5 secret-tool lookup service ntfy key topic >/dev/null 2>&1; }

# [Y/n]: Enter or anything but n/N says yes
ask() {
    printf '%s [Y/n] ' "$1"
    read -r reply || return 1
    case "$reply" in [nN]*) return 1 ;; esac
}

finish() {
    # hyprpm fetches the headers of the running Hyprland
    [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || { echo "run it from Hyprland" >&2; exit 1; }
    left=""
    # Each step left asks first, and "n" skips it: skipping with Ctrl+C at a
    # sudo prompt (hyprpm, tailscale) counts as failed attempts, and three
    # lock the account for 10 minutes (faillock). sudo can't be asked once
    # up front: hyprpm drops its timestamp (sudo -k) after each command.
    # Ctrl+C still stops the step running and moves on; a skipped step counts
    # as left and a later --finish offers it again.
    trap 'echo' INT

    step "Hyprland plugin (scrolloverview, workspace overview)"
    if has_plugin; then
        echo "already installed"
    elif ! ask "Install it now (asks for sudo)?"; then
        left="$left plugin"
    elif hyprpm update && hyprpm add "$plugin_url" && hyprpm enable scrolloverview &&
        hyprpm reload && hyprctl reload >/dev/null; then
        :
    else
        left="$left plugin"
    fi

    step "Tailscale"
    if has_tailscale; then
        echo "already signed in"
    elif ! ask "Sign in now (asks for sudo)?" || ! sudo tailscale up; then
        left="$left tailscale"
    fi

    step "git identity and GitHub"
    if has_identity; then
        echo "identity already set"
    elif ! ask "Set the git identity now?" || ! {
        printf 'Name for commits: ' && read -r name && [ -n "$name" ] &&
            printf 'E-mail for commits: ' && read -r email && [ -n "$email" ] &&
            git config --global user.name "$name" && git config --global user.email "$email"
    }; then
        left="$left git-identity"
    fi
    if has_github; then
        echo "GitHub already signed in"
    elif ! ask "Sign in to GitHub now?" || ! { gh auth login && gh auth setup-git; }; then
        left="$left github"
    fi

    step "ntfy topic (keyring; the shell reads it as NTFY_TOPIC)"
    if has_ntfy; then
        echo "already stored"
    elif ask "Store it now?"; then
        echo "Paste the topic (the input is hidden):"
        secret-tool store --label="NTFY Topic" service ntfy key topic || left="$left ntfy"
    else
        left="$left ntfy"
    fi

    if [ -z "$left" ]; then
        rm -f "$next_steps"
        step "All done; the login reminder is gone. (Dropbox asks for its sign-in by itself.)"
    else
        step "Still left:$left. Run it again: ~/.dotfiles/bootstrap.sh --finish"
    fi
}

if [ "${1:-}" = --finish ]; then
    finish
    exit 0
fi

step "Packages (pkglist.txt)"
# Repos besides the official ones (sunshine comes from LizardByte's)
grep -q '^\[lizardbyte\]' /etc/pacman.conf ||
    { printf '\n'; cat system/pacman/lizardbyte.conf; } | sudo tee -a /etc/pacman.conf >/dev/null
sudo pacman -Syu --needed - <pkglist.txt

step "Config links (stow)"
# A file already in ~ where a link should go stops stow with a list of them:
# move those away (or delete them) and run again.
stow --restow $stow_packages
stow --restow --no-folding $stow_unfolded

step "zsh: oh-my-zsh and powerlevel10k"
# Neither is in the Arch repos; both update themselves through git
# (omz update; git pull in the theme). The plugins come from pacman.
[ -d "$HOME/.oh-my-zsh/.git" ] || git clone -q --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
p10k_dir="$HOME/.oh-my-zsh/custom/themes/powerlevel10k"
[ -d "$p10k_dir/.git" ] || git clone -q --depth 1 https://github.com/romkatv/powerlevel10k.git "$p10k_dir"

step "Icon theme (Tela $tela_commit)"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
tela_src="$HOME/.local/src/Tela-icon-theme"
if [ "$(cat "$data/icons/Tela-dark/.bootstrap-commit" 2>/dev/null)" != "$tela_commit" ]; then
    [ -d "$tela_src/.git" ] || git clone -q "$tela_repo" "$tela_src"
    git -C "$tela_src" cat-file -e "$tela_commit^{commit}" 2>/dev/null || git -C "$tela_src" fetch -q origin
    git -C "$tela_src" -c advice.detachedHead=false checkout -q "$tela_commit"
    (cd "$tela_src" && ./install.sh standard)
    echo "$tela_commit" >"$data/icons/Tela-dark/.bootstrap-commit"
else
    echo "already installed"
fi

step "Wallpapers (Wallpapers/ into ~/Wallpapers)"
# Copied, not linked: ~/Wallpapers is your own folder. casquinha starts with
# default.* (or the first one) until you pick another.
mkdir -p "$HOME/Wallpapers"
cp --update=none Wallpapers/* "$HOME/Wallpapers/"

step "Cursor (Bibata-Modern-Classic)"
if [ ! -d "$data/icons/Bibata-Modern-Classic" ]; then
    tmp=$(mktemp -d)
    curl -fsSL -o "$tmp/cursor.tar.xz" "$bibata_url"
    echo "$bibata_sha256  $tmp/cursor.tar.xz" | sha256sum -c --quiet -
    mkdir -p "$data/icons"
    tar -xJf "$tmp/cursor.tar.xz" -C "$data/icons"
    rm -rf "$tmp"
else
    echo "already installed"
fi

step "System pieces (sudo)"
sudo system/pacman/install.sh
sudo system/fonts/install.sh
sudo system/greetd/install.sh
sudo install -Dm644 system/logind/lid.conf /etc/systemd/logind.conf.d/lid.conf
sudo install -Dm644 system/networkmanager/wifi_backend.conf /etc/NetworkManager/conf.d/wifi_backend.conf
sudo install -Dm644 system/resolved/no-llmnr.conf /etc/systemd/resolved.conf.d/no-llmnr.conf
# DNS through systemd-resolved: it must be running before resolv.conf points
# at it, and NetworkManager only hands it the DNS servers after a restart
if [ "$(readlink /etc/resolv.conf)" != /run/systemd/resolve/stub-resolv.conf ]; then
    sudo systemctl enable --now systemd-resolved
    sudo ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
    sudo systemctl restart NetworkManager
    nm-online -q -t 60 || echo "network not back yet" >&2
fi

step "Services"
# Enabled, not started: they come up on the next boot (greetd would take
# over this console).
sudo systemctl enable $system_services
systemctl --user daemon-reload
systemctl --user enable $user_services

step "Flatpak apps (flatpak.txt)"
sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
xargs -r sudo flatpak install -y --noninteractive flathub <flatpak.txt

step "Dropbox (official headless client)"
# The client updates itself after this; signing in is left for after the
# reboot (it needs a browser). Latest build, so no hash to check: HTTPS from
# dropbox.com, as its install page does it.
if [ ! -x "$HOME/.dropbox-dist/dropboxd" ]; then
    curl -fsSL "https://www.dropbox.com/download?plat=lnx.x86_64" | tar -xzf - -C "$HOME"
else
    echo "already installed"
fi

step "gnirehtet (v2.5.1)"
# The binary finds gnirehtet.apk next to itself; the link in ~/.local/bin
# puts it on PATH
if [ ! -x "$data/gnirehtet/gnirehtet" ]; then
    tmp=$(mktemp -d)
    curl -fsSL -o "$tmp/gnirehtet.zip" "$gnirehtet_url"
    echo "$gnirehtet_sha256  $tmp/gnirehtet.zip" | sha256sum -c --quiet -
    mkdir -p "$data/gnirehtet" "$HOME/.local/bin"
    bsdtar -xf "$tmp/gnirehtet.zip" -C "$data/gnirehtet" --strip-components 1
    ln -sf "$data/gnirehtet/gnirehtet" "$HOME/.local/bin/gnirehtet"
    rm -rf "$tmp"
else
    echo "already installed"
fi

step "mise tools (~/.config/mise/config.toml)"
mise install

step "Desktop defaults"
# gsettings needs a session bus; from a bare console start one for it
run_bus() { if [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then "$@"; else dbus-run-session -- "$@"; fi; }
run_bus sh -c '
    s="gsettings set org.gnome.desktop.interface"
    $s gtk-theme adw-gtk3-dark
    $s color-scheme prefer-dark
    $s icon-theme Casquinha
    $s cursor-theme Bibata-Modern-Classic
    $s cursor-size 24
    $s font-name "Google Sans Flex Medium 11"
    $s document-font-name "Google Sans Flex 11"
    $s monospace-font-name "JetBrainsMono Nerd Font 11"
    # GNOME Text Editor: for reading, not code (nvim is for that); the text
    # area in the colors casquinha generates (a GtkSourceView scheme)
    t="gsettings set org.gnome.TextEditor"
    $t use-system-font false
    $t custom-font "Google Sans Flex 12"
    $t style-scheme casquinha
    # Thunar: each folder keeps its own view (icons, list...)
    xfconf-query -c thunar -p /misc-directory-specific-settings -n -t bool -s true
'
xdg-mime default thunar.desktop inode/directory
xdg-mime default org.pwmt.zathura.desktop application/pdf
xdg-mime default feh.desktop image/png image/jpeg image/gif image/webp
xdg-mime default mpv.desktop video/mp4 video/x-matroska video/webm
xdg-mime default com.google.Chrome.desktop text/html x-scheme-handler/http x-scheme-handler/https

if [ "$(getent passwd "$USER" | cut -d: -f7)" != /usr/bin/zsh ]; then
    step "Login shell (zsh)"
    chsh -s /usr/bin/zsh
fi

# Only what's left goes in the file (none: no file, no login reminder), so a
# run on a machine already set up leaves nothing behind
left=""
has_plugin || left="$left
  - the Hyprland plugin (until then Hyprland lists \"unknown config key
    plugin.scrolloverview...\")"
has_tailscale || left="$left
  - Tailscale sign-in"
has_identity || left="$left
  - the git identity (name and e-mail)"
has_github || left="$left
  - GitHub sign-in"
has_ntfy || left="$left
  - the ntfy topic"
if [ -z "$left" ]; then
    rm -f "$next_steps"
    step "Done. Nothing left to do by hand."
else
    mkdir -p "$(dirname "$next_steps")"
    {
        printf 'Left to do, from Hyprland:%s\n\n' "$left"
        cat <<'EOF'
Click "Finish setup" on the login notification, or run in a terminal:
      ~/.dotfiles/bootstrap.sh --finish
It skips what's done; once all is, it deletes this file and the login
notification stops. Dropbox asks for its sign-in by itself.
EOF
    } >"$next_steps"
    step "Done. Log in to Hyprland (reboot first on a new install), then \"Finish setup\""
    cat "$next_steps"
fi

# Edu's Dotfiles

My Arch Linux setup: Hyprland with **casquinha**, my own [Quickshell](https://quickshell.org) shell (bar, launcher, notifications, lock screen, greeter, settings), themed from the wallpaper through every app. Nothing from the AUR. Configs are linked into `~` with [GNU Stow](https://www.gnu.org/software/stow/).

![Desktop](./images/desktop.png)

## What's here

| Package | What |
|---|---|
| `hypr` | Hyprland (Lua config): keybinds, rules, monitors, autostart |
| `quickshell` | casquinha and its greeter |
| `kitty`, `zsh`, `p10k`, `tmux`, `nvim` | Terminal, shell (oh-my-zsh + powerlevel10k prompt), multiplexer, editor |
| `gtk`, `qt6ct`, `icons`, `fontconfig` | Toolkit settings, the Casquinha icon theme (over Tela), font defaults |
| `zathura`, `yazi` | PDF viewer, terminal file manager (Thunar is the graphical one) |
| `mise` | Global dev tool versions (node, hugo...); projects pin their own |
| `fcitx5`, `git`, `ctags`, `profile`, `local`, `scripts`, `systemd` | Input method, git ignores, login env, personal scripts, user units |
| `system/` | Not stowed: pacman hook, UI font, greeter, logind, installed by `bootstrap.sh` |
| `pkglist.txt`, `flatpak.txt` | Every installed package and Flatpak app, kept current automatically |

The theme follows the wallpaper (matugen) into Hyprland, kitty, Neovim, GTK, Qt and KDE apps, Zathura, yazi and the folder icons.

## Installing on a new machine

1. Install Arch with `archinstall`: user, network, bootloader. No desktop profile needed.
2. Clone and run the bootstrap as your user (it asks for sudo when it needs it):
   ```bash
   sudo pacman -S --needed git
   git clone https://github.com/Eduruiz/dotfiles.git ~/.dotfiles
   ~/.dotfiles/bootstrap.sh
   ```
3. Reboot. The greeter comes up; log in to Hyprland.
4. Finish by hand what the bootstrap lists at the end (see below).

`bootstrap.sh`, in order:

- installs `pkglist.txt` (pacman);
- links the configs (stow);
- clones oh-my-zsh and powerlevel10k;
- installs the Tela icon theme (pinned commit) and the Bibata cursor (hash-checked);
- installs the system pieces: pacman hook, Google Sans Flex for every user, greeter, logind lid settings;
- enables the services;
- installs `flatpak.txt` from Flathub, the Hyprland plugin and the Dropbox client;
- installs the mise tools;
- sets the GTK defaults (theme, icons, cursor, fonts) and the default apps;
- switches the login shell to zsh.

It can be run again at any time: each step skips or redoes what's already there. If stow stops on a file already in `~`, move that file away and run again.

### By hand

- **Hyprland plugin** (workspace overview), only if the bootstrap's hyprpm step failed:
  ```bash
  hyprpm update && { hyprpm list | grep -q scrolloverview || hyprpm add https://github.com/yayuuu/hyprland-scroll-overview; } && hyprpm enable scrolloverview && hyprpm reload && hyprctl reload
  ```
- **Tailscale:** `sudo tailscale up`
- **Dropbox sign-in:** the bootstrap installs the official headless client (it updates itself) and the login starts it. To link the account, restart it in a terminal and open the link it prints; Ctrl+C once it syncs:
  ```bash
  pkill -x dropbox; ~/.dropbox-dist/dropboxd
  ```
- **Manual installs:** apps that aren't in pacman, Flathub or mise. Download each from its official release page and check its sha256:
  - gnirehtet (reverse tethering for Android)

## Keeping it current

- **`pkglist.txt`** is rewritten by a pacman hook after every install or removal (`system/pacman`).
- **`flatpak.txt`** is rewritten by a systemd user unit that watches the Flatpak app dirs (`systemd/`).

Both just need committing now and then.

## Working with stow

Run stow from `~/.dotfiles`; `.stowrc` there sets the options.

- **Add an app's config:** mirror its path under a new package, e.g. `newapp/.config/newapp/config.toml`, then run `stow newapp`. Also add the package to `stow_packages` in `bootstrap.sh`.
- **Re-link** after adding files to a package: `stow --restow <package>`
- **Unlink:** `stow -D <package>`

Edits made through the links in `~` land in the repo directly.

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
| `zathura`, `yazi` | PDF viewer, terminal file manager (Luciole is the graphical one) |
| `mise` | Global dev tool versions (node, hugo...); projects pin their own |
| `fcitx5`, `git`, `ctags`, `profile`, `local`, `scripts`, `systemd` | Input method, git settings and ignores, login env, personal scripts, user units |
| `system/` | Not stowed: pacman hook, UI font, greeter, logind, NetworkManager, resolved (LLMNR off), installed by `bootstrap.sh` |
| `Wallpapers/` | Not stowed: the default wallpaper, copied to `~/Wallpapers` by `bootstrap.sh` |
| `pkglist.txt`, `flatpak.txt` | Every installed package and Flatpak app, kept current automatically |

The theme follows the wallpaper (matugen) into Hyprland, kitty, Neovim, GTK, Qt and KDE apps, Zathura, yazi and the folder icons.

## Installing on a new machine

1. Install Arch with `archinstall`: user, network, bootloader. No desktop profile needed.
2. As your user (it asks for sudo when it needs it):
   ```bash
   curl -fsSL https://duruiz.com.br/setup | sh
   ```
   That's `install.sh`: it installs git, clones this repo to `~/.dotfiles` and runs `bootstrap.sh`. By hand, the same:
   ```bash
   sudo pacman -S --needed git
   git clone https://github.com/Eduruiz/dotfiles.git ~/.dotfiles
   ~/.dotfiles/bootstrap.sh
   ```
3. Reboot. The greeter comes up; log in to Hyprland.
4. Click **Finish setup** on the login notification (see below).

`bootstrap.sh`, in order:

- installs `pkglist.txt` (pacman);
- links the configs (stow);
- clones oh-my-zsh and powerlevel10k;
- installs the Tela icon theme (pinned commit) and the Bibata cursor (hash-checked);
- copies the default wallpaper to `~/Wallpapers`;
- installs the system pieces: pacman hook, Google Sans Flex for every user, greeter, logind lid settings;
- enables the services;
- installs `flatpak.txt` from Flathub, the Dropbox client and gnirehtet (pinned, hash-checked);
- installs the mise tools;
- sets the GTK defaults (theme, icons, cursor, fonts) and the default apps;
- switches the login shell to zsh.

It can be run again at any time, to bring a machine up to date (`~/.dotfiles/bootstrap.sh`, or the `curl` line, which pulls first): each step skips or redoes what's already there, and only what's still left by hand gets the login reminder. It also upgrades the system (`pacman -Syu`) and sets the GTK and default-app settings again, over changes made outside the repo. If stow stops on a file already in `~`, move that file away and run again.

### After the reboot

The login shows a "Setup isn't finished" notification. Its **Finish setup** button opens a terminal running `bootstrap.sh --finish`, which does what needs the Hyprland session or an account, skipping what's done:

- the Hyprland plugin (hyprpm builds it against the running Hyprland);
- Tailscale and GitHub sign-ins;
- the git identity (name and e-mail stay out of this public repo);
- the ntfy topic, stored in the keyring.

Once all is done, the notification stops. Dropbox asks for its own sign-in when it starts.

## Home server (optional)

This machine also serves a few things to my other devices over Tailscale. Their user units are in `systemd/` and get linked, but `bootstrap.sh` doesn't enable them: each needs data or a secret that isn't in this repo.

| Unit | What | Needs |
|---|---|---|
| `calibre-web.service` | Calibre-Web on 127.0.0.1:8083, published on the tailnet with `sudo tailscale serve --bg --https=8083 http://127.0.0.1:8083` | a venv at `~/.local/share/calibre-web/venv` (`pip install calibreweb`) and its `config/app.db` |
| `ps5-saves-ftp.service` | FTP (rclone) for the PS5's save backups, into `~/ps5-backups/garlic` | `~/.config/ps5/garlic-ftp.env` with the rclone FTP user and password |
| `lgtv-devmode-renew.timer` | Weekly renewal of the LG TV's Developer Mode (`local/.local/bin/lgtv-devmode-renew`) | ares-cli (`npm install -g @webos-tools/cli`) with the TV set up as device `lgc1` |

Enable the ones wanted, and let user services run from boot, without a login:

```bash
systemctl --user enable --now calibre-web ps5-saves-ftp lgtv-devmode-renew.timer
sudo loginctl enable-linger "$USER"
```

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

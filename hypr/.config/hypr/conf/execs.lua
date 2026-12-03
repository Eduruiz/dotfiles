-- Autostart.

hl.on("hyprland.start", function()
    -- Session plumbing
    hl.exec_cmd("dbus-update-activation-environment --all")
    hl.exec_cmd("sleep 1 && dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("hyprctl setcursor Bibata-Modern-Classic 24")

    -- Clipboard history (read by casquinha)
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")

    -- Input method
    hl.exec_cmd("fcitx5 -d --replace")

    -- Shell
    hl.exec_cmd("qs -n -c casquinha -d")

    -- Plugins built with hyprpm (scrolloverview)
    hl.exec_cmd("hyprpm reload")

    -- Apps
    -- Dropbox: the official client, self-updating (docs/apps-manuais.md)
    hl.exec_cmd("~/.dropbox-dist/dropboxd")
    -- Thunar stays loaded (icons included): its windows open at once
    hl.exec_cmd("thunar --daemon")

    -- A fresh install (bootstrap.sh) leaves its manual steps in a file
    -- (a click on the notification opens it)
    hl.exec_cmd([[sleep 5; f="${XDG_STATE_HOME:-$HOME/.local/state}/bootstrap-next-steps.txt"; [ -f "$f" ] && [ -n "$(notify-send -a Setup -A default=Open "Setup isn't finished" "Steps left by hand in $f; delete the file when done")" ] && gnome-text-editor "$f"]])
end)

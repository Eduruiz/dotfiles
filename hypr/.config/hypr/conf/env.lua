-- Environment variables.

local home = os.getenv("HOME")

-- Wayland
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")

-- Flatpak apps in launchers
hl.env("XDG_DATA_DIRS", home .. "/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share:/usr/local/share:/usr/share:" .. (os.getenv("XDG_DATA_DIRS") or ""))

-- Theming
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")

-- Input method: fcitx5 (https://fcitx-im.org/wiki/Using_Fcitx_5_on_Wayland).
-- GTK apps use the Wayland text-input protocol, so GTK_IM_MODULE stays unset.
-- XDG_CURRENT_DESKTOP is set by Hyprland itself.
hl.env("QT_IM_MODULE", "fcitx")
hl.env("XMODIFIERS", "@im=fcitx")

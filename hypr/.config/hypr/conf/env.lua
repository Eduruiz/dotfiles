-- Environment variables.

local home = os.getenv("HOME")

-- Wayland
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")

-- Flatpak apps in launchers. Each reload sees the value set last time:
-- without the dedup the list grew by four dirs per `hyprctl reload`, and
-- every GTK app searches its icon themes in each one (slower to open).
local function dataDirs()
    local dirs = { home .. "/.local/share/flatpak/exports/share", "/var/lib/flatpak/exports/share", "/usr/local/share", "/usr/share" }
    for dir in (os.getenv("XDG_DATA_DIRS") or ""):gmatch("[^:]+") do
        table.insert(dirs, dir)
    end
    local seen, out = {}, {}
    for _, dir in ipairs(dirs) do
        if not seen[dir] then
            seen[dir] = true
            table.insert(out, dir)
        end
    end
    return table.concat(out, ":")
end
hl.env("XDG_DATA_DIRS", dataDirs())

-- Theming
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")

-- Input method: fcitx5 (https://fcitx-im.org/wiki/Using_Fcitx_5_on_Wayland).
-- GTK apps use the Wayland text-input protocol, so GTK_IM_MODULE stays unset.
-- XDG_CURRENT_DESKTOP is set by Hyprland itself.
hl.env("QT_IM_MODULE", "fcitx")
hl.env("XMODIFIERS", "@im=fcitx")
